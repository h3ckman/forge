# SPDX-License-Identifier: MPL-2.0
"""track.py against the stand-in gh, offline: python3 -m unittest discover -s tools/github"""
from __future__ import annotations

import json
import os
import tempfile
import unittest

from standin import TODAY, StandIn


class TrackTestCase(unittest.TestCase):
    def setUp(self) -> None:
        self.gh = StandIn()
        self.addCleanup(self.gh.close)

    def run_ok(self, *args: str) -> str:
        code, out, err = self.gh.track(*args)
        self.assertEqual(code, 0, f"track.py {' '.join(args)} failed: {err}")
        return out


class OpenTests(TrackTestCase):
    def test_open_creates_the_issue_sets_its_fields_and_parent(self) -> None:
        self.gh.on("issue create", stdout="https://github.com/h3ckman/forge-ios/issues/12\n")
        self.gh.project()
        self.gh.on("repos/h3ckman/forge/issues/50", stdout="N_parent")
        self.gh.on("repos/h3ckman/forge-ios/issues/12", stdout="N_child")
        self.gh.on("addSubIssue", stdout={"data": {"addSubIssue": {"issue": {"number": 50}}}})
        self.gh.issue_types()
        out = self.run_ok("open", "forge-ios", "A title", "--type", "task", "--area", "pi", "--size", "M",
                          "--status", "In progress", "--what", "Why", "--done", "one; two", "--parent", "forge#50")
        self.assertEqual(out.strip(), "https://github.com/h3ckman/forge-ios/issues/12")
        create = self.gh.calls_with("issue create")[0]["args"]
        self.assertEqual(create[:5], ["issue", "create", "-R", "h3ckman/forge-ios", "--title"])
        body = create[create.index("--body") + 1]
        self.assertEqual(body, "**What and why:** Why\n\n**Done when:**\n- [ ] one\n- [ ] two")
        self.assertFalse(any(x.startswith("type:") for x in create))
        self.assertEqual(create[create.index("--type") + 1], "Task")
        self.assertIn("area:pi", create)
        self.assertEqual(self.gh.field_writes(), [
            ("F_status", '{singleSelectOptionId:"O_inprogress"}'), ("F_size", "{number:3}"),
            ("F_iter", '{iterationId:"I_now"}'), ("F_product", '{singleSelectOptionId:"O_ios"}'),
            ("F_start", '{date:"%s"}' % TODAY)])
        self.assertEqual(len(self.gh.calls_with("addSubIssue", "p=N_parent", "c=N_child")), 1)

    def test_open_in_backlog_sets_no_iteration_or_start_date_and_forge_has_no_product(self) -> None:
        self.gh.on("issue create", stdout="https://github.com/h3ckman/forge/issues/3\n")
        self.gh.project()
        self.gh.issue_types()
        self.run_ok("open", "forge", "T", "--type", "docs", "--body-file", "/dev/null")
        self.assertEqual(self.gh.field_writes(), [("F_status", '{singleSelectOptionId:"O_backlog"}')])

    def test_open_refuses_a_type_the_account_lacks_before_creating_anything(self) -> None:
        self.gh.issue_types(("Task", "Bug", "Feature"))
        code, _, err = self.gh.track("open", "forge", "T", "--type", "research", "--body-file", "/dev/null")
        self.assertEqual(code, 1)
        self.assertIn("has no issue type Research", err)
        self.assertEqual(self.gh.writes(), [])


class StartNoteCloseTests(TrackTestCase):
    def test_start_sets_in_progress_iteration_and_an_empty_start_date(self) -> None:
        self.gh.project(values={})
        self.assertEqual(self.run_ok("start", "forge#8").strip(), "h3ckman/forge#8: In progress")
        self.assertEqual(self.gh.field_writes(), [
            ("F_status", '{singleSelectOptionId:"O_inprogress"}'), ("F_iter", '{iterationId:"I_now"}'),
            ("F_start", '{date:"%s"}' % TODAY)])

    def test_start_keeps_a_start_date_already_there(self) -> None:
        self.gh.project(values={"Start date": "2026-12-01"})
        self.run_ok("start", "forge#8")
        self.assertNotIn("F_start", [f for f, _ in self.gh.field_writes()])

    def test_note_comments_with_the_date(self) -> None:
        self.gh.on("issue comment")
        self.run_ok("note", "ViewportKit#4", "moved on")
        self.assertEqual(self.gh.calls()[0]["args"], [
            "issue", "comment", "4", "-R", "h3ckman/sampo-3d", "--body", f"**Progress ({TODAY}):** moved on"])

    def test_close_an_open_issue_closes_it_with_the_summary(self) -> None:
        self.gh.on("issue view", "--json state", stdout="OPEN\n")
        self.gh.on("issue close")
        self.gh.project(values={"Start date": "2026-12-01"})
        self.run_ok("close", "forge#8", "--did", "Built it", "--commits", "abc def", "--docs", "D-37",
                    "--not-done", "x", "--followups", "forge#9")
        close = self.gh.calls_with("issue close")[0]["args"]
        self.assertEqual(close[:6], ["issue", "close", "8", "-R", "h3ckman/forge", "--reason"])
        self.assertEqual(close[-1], f"**Done ({TODAY}):** Built it\n**Commits:** abc, def\n"
                                    "**Docs and decisions:** D-37\n**Not done:** x\n**Follow-ups:** forge#9")
        self.assertEqual(self.gh.field_writes(), [
            ("F_status", '{singleSelectOptionId:"O_done"}'), ("F_iter", '{iterationId:"I_now"}'),
            ("F_target", '{date:"%s"}' % TODAY)])

    def test_close_an_issue_a_pr_already_closed_only_comments(self) -> None:
        self.gh.on("issue view", "--json state", stdout="CLOSED\n")
        self.gh.on("issue comment")
        self.gh.project(values={})
        self.run_ok("close", "forge#8", "--did", "Done")
        self.assertEqual(self.gh.calls_with("issue close"), [])
        self.assertEqual(self.gh.calls_with("issue comment")[0]["args"][-1], f"**Done ({TODAY}):** Done")

    def test_status_and_dates(self) -> None:
        self.gh.project()
        self.run_ok("status", "forge#8", "Next")
        self.run_ok("dates", "forge#8", "--start", "2026-12-01", "--target", "2026-12-31")
        self.assertEqual(self.gh.field_writes(), [
            ("F_status", '{singleSelectOptionId:"O_next"}'),
            ("F_start", '{date:"2026-12-01"}'), ("F_target", '{date:"2026-12-31"}')])


class FileTests(TrackTestCase):
    def text_file(self, text: str) -> str:
        f = tempfile.NamedTemporaryFile("w", suffix=".md", delete=False)
        f.write(text)
        f.close()
        self.addCleanup(os.unlink, f.name)
        return f.name

    def test_note_takes_its_text_from_a_file(self) -> None:
        self.gh.on("issue comment")
        self.run_ok("note", "forge#8", "--file", self.text_file("Quotes \"x\", `ticks`, $HOME\nand a second line\n"))
        self.assertEqual(self.gh.calls()[0]["args"][-1],
                         f"**Progress ({TODAY}):** Quotes \"x\", `ticks`, $HOME\nand a second line")

    def test_close_takes_its_outcome_from_a_file(self) -> None:
        self.gh.on("issue view", "--json state", stdout="OPEN\n")
        self.gh.on("issue close")
        self.gh.project(values={})
        self.run_ok("close", "forge#8", "--file", self.text_file("Built `it`\n"), "--commits", "abc")
        self.assertEqual(self.gh.calls_with("issue close")[0]["args"][-1],
                         f"**Done ({TODAY}):** Built `it`\n**Commits:** abc")

    def test_note_and_close_need_text_one_way(self) -> None:
        for args in (["note", "forge#8"], ["note", "forge#8", "x", "--file", "/dev/null"],
                     ["close", "forge#8"], ["close", "forge#8", "--did", "x", "--file", "/dev/null"]):
            code, _, err = self.gh.track(*args)
            self.assertEqual(code, 2, args)
            self.assertIn("--file", err)
        self.assertEqual(self.gh.calls(), [])


class MilestoneTests(TrackTestCase):
    def test_milestone_sets_the_issues_milestone(self) -> None:
        self.gh.on("issue edit")
        self.assertEqual(self.run_ok("milestone", "forge#8", "Kit 1.4").strip(), "h3ckman/forge#8: milestone Kit 1.4")
        self.assertEqual(self.gh.calls()[0]["args"], ["issue", "edit", "8", "-R", "h3ckman/forge", "--milestone", "Kit 1.4"])

    def test_a_missing_milestone_fails_with_gh_s_reason(self) -> None:
        self.gh.on("issue edit", exit=1, stderr="could not add to milestone 'Kit 9': not found\n")
        code, _, err = self.gh.track("milestone", "forge#8", "Kit 9")
        self.assertNotEqual(code, 0)
        self.assertIn("not found", err)


BODY = """**What and why:** Because.

**Done when:**
- [ ] tests pass
- [x] docs say so

**Links:** forge#1"""

FORM_BODY = """### What and why

Because.

### Done when

- [ ] one
- [ ] two

### Links

_No response_"""


class GoalTests(TrackTestCase):
    def issue(self, body: str, title: str = "Track from the record") -> None:
        self.gh.on("issue view", "--json title,body", stdout={"title": title, "body": body})

    def test_goal_prints_a_ready_goal_line(self) -> None:
        self.issue(BODY)
        self.assertEqual(self.run_ok("goal", "forge#8").strip(),
                         "/goal h3ckman/forge#8 Track from the record. Done when: tests pass; docs say so.")
        self.assertEqual(self.gh.writes(), [])

    def test_goal_reads_an_issue_forms_done_when_heading(self) -> None:
        self.issue(FORM_BODY, title="T")
        self.assertEqual(self.run_ok("goal", "forge#8").strip(), "/goal h3ckman/forge#8 T. Done when: one; two.")

    def test_goal_without_a_done_when_list_fails(self) -> None:
        self.issue("**What and why:** x")
        code, _, err = self.gh.track("goal", "forge#8")
        self.assertNotEqual(code, 0)
        self.assertIn("no Done when list", err)

    def test_goal_set_replaces_the_list_and_keeps_the_rest(self) -> None:
        self.issue(BODY)
        self.gh.on("issue edit")
        path = tempfile.NamedTemporaryFile("w", suffix=".md", delete=False)
        path.write("- [ ] tests pass\nnew item\n- [x] shipped\n\n")
        path.close()
        self.addCleanup(os.unlink, path.name)
        out = self.run_ok("goal", "forge#8", "--set", "--file", path.name)
        edit = self.gh.calls_with("issue edit")[0]
        self.assertEqual(edit["args"], ["issue", "edit", "8", "-R", "h3ckman/forge", "--body-file", "-"])
        self.assertEqual(edit["stdin"], BODY.replace("- [ ] tests pass\n- [x] docs say so",
                                                     "- [ ] tests pass\n- [ ] new item\n- [x] shipped"))
        self.assertIn("/goal h3ckman/forge#8 Track from the record. Done when: tests pass; new item; shipped.", out)

    def test_goal_set_adds_a_list_to_an_issue_without_one(self) -> None:
        self.issue("**What and why:** x")
        self.gh.on("issue edit")
        path = tempfile.NamedTemporaryFile("w", suffix=".md", delete=False)
        path.write("a\n")
        path.close()
        self.addCleanup(os.unlink, path.name)
        self.run_ok("goal", "forge#8", "--set", "--file", path.name)
        self.assertEqual(self.gh.calls_with("issue edit")[0]["stdin"], "**What and why:** x\n\n**Done when:**\n- [ ] a")

    def test_goal_set_needs_a_file(self) -> None:
        code, _, err = self.gh.track("goal", "forge#8", "--set")
        self.assertEqual(code, 2)
        self.assertIn("--file", err)


MERGE_SHA = "9f8e7d6c5b4a39281706f5e4d3c2b1a098765432"


def pr(number, *, base="main", head="feat/x", state="MERGED", body="", commits=(), title="Ship it",
       merged="2026-12-20T15:00:00Z"):
    return {"number": number, "title": title, "url": f"https://github.com/h3ckman/forge/pull/{number}", "state": state,
            "mergedAt": merged, "mergeCommit": {"oid": MERGE_SHA}, "baseRefName": base,
            "headRefName": head, "body": body,
            "commits": [{"oid": f"c{i}", "messageHeadline": h, "messageBody": b} for i, (h, b) in enumerate(commits)]}


def issue_json(number, state="open", labels=(), is_pr=False):
    out = {"number": number, "state": state, "title": f"Issue {number}", "labels": [{"name": n} for n in labels]}
    if is_pr:
        out["pull_request"] = {"url": "x"}
    return out


class LandTests(TrackTestCase):
    def setUp(self) -> None:
        super().setUp()
        self.gh.on("repo view", "defaultBranchRef", stdout="main\n")

    def landing(self, top, slices=(), issues=(), comments=None, values=None) -> None:
        """Fixtures: the PR, its slices (merged into feat/x), the issues and their earlier comments."""
        self.gh.on(f"pr view {top['number']} ", stdout=top)
        for sl in slices:
            self.gh.on(f"pr view {sl['number']} ", "--json commits", stdout={"commits": sl.pop("commits")})
        self.gh.on("pr list", "--base feat/x ", stdout=list(slices))
        self.gh.on("pr list", stdout=[])
        for repo, data in issues:
            n = data["number"]
            self.gh.on(f"repos/{repo}/issues/{n}/comments", stdout=(comments or {}).get(n, ""))
            self.gh.on(f"repos/{repo}/issues/{n}", stdout=data)
        self.gh.on("issue close")
        self.gh.on("issue comment")
        self.gh.project(values=values or {})

    def test_land_closes_fixed_issues_notes_referenced_ones_and_follows_slices(self) -> None:
        self.landing(
            pr(291, body="Fixes h3ckman/forge#10\nRefs #11\nFixes OrcaSlicer/OrcaSlicer#1",
               commits=[("Do it", "Refs h3ckman/forge-ios#5")]),
            slices=[pr(290, base="feat/x", head="feat/x-a", title="A slice", commits=[("Part", "fixes #12")])],
            issues=[("h3ckman/forge", issue_json(10)), ("h3ckman/forge", issue_json(11)),
                    ("h3ckman/forge-ios", issue_json(5)), ("h3ckman/forge", issue_json(12))])
        out = self.run_ok("land", "https://github.com/h3ckman/forge/pull/291")
        self.assertEqual([c["args"][:3] for c in self.gh.calls_with("issue close")],
                         [["issue", "close", "10"], ["issue", "close", "12"]])
        self.assertEqual([c["args"][:5] for c in self.gh.calls_with("issue comment")],
                         [["issue", "comment", "11", "-R", "h3ckman/forge"], ["issue", "comment", "5", "-R", "h3ckman/forge-ios"]])
        text = self.gh.calls_with("issue close 10")[0]["args"][-1]
        self.assertIn("**Landed (2026-12-20):** Ship it (h3ckman/forge#291, https://github.com/h3ckman/forge/pull/291), "
                      f"merge commit {MERGE_SHA}", text)
        self.assertIn("<!-- track.py land h3ckman/forge#291 -->", text)
        self.assertIn("through h3ckman/forge#290", self.gh.calls_with("issue close 12")[0]["args"][-1])
        self.assertEqual(self.gh.field_writes(), [
            ("F_status", '{singleSelectOptionId:"O_done"}'), ("F_iter", '{iterationId:"I_now"}'),
            ("F_start", '{date:"2026-12-20"}'), ("F_target", '{date:"2026-12-20"}')] * 2)
        self.assertIn("OrcaSlicer/OrcaSlicer#1: skipped, not an h3ckman repo", out)
        self.assertTrue(all("commits" not in c["args"][-1] for c in self.gh.calls_with("pr list")))
        self.assertEqual(self.gh.calls_with("OrcaSlicer/OrcaSlicer"), [])

    def test_land_skips_main_catch_ups_repeats_and_later_slices(self) -> None:
        self.landing(
            pr(291, body="Fixes #10"),
            slices=[pr(280, base="feat/x", head="main", title="main into the umbrella", commits=[("Sync", "Fixes #20")]),
                    pr(290, base="feat/x", head="feat/x-a", title="A slice", commits=[("Part", "Fixes #12")]),
                    pr(290, base="feat/x", head="feat/x-a", title="A slice", commits=[("Part", "Fixes #12")]),
                    pr(299, base="feat/x", head="feat/x-b", title="Next wave", merged="2026-12-21T09:00:00Z",
                       commits=[("Later", "Fixes #30")])],
            issues=[("h3ckman/forge", issue_json(10)), ("h3ckman/forge", issue_json(12))])
        self.run_ok("land", "forge#291")
        self.assertEqual([c["args"][2] for c in self.gh.calls_with("issue close")], ["10", "12"])
        for n in ("20", "30"):
            self.assertEqual(self.gh.calls_with(f"issues/{n}"), [])
        self.assertEqual(len(self.gh.calls_with("pr view 290 ")), 1)
        self.assertEqual(self.gh.calls_with("pr view 280 ") + self.gh.calls_with("pr view 299 "), [])

    def test_land_twice_changes_nothing_the_second_time(self) -> None:
        marker = "<!-- track.py land h3ckman/forge#291 -->"
        self.landing(pr(291, body="Fixes #10\nRefs #11"),
                     issues=[("h3ckman/forge", issue_json(10, state="closed")), ("h3ckman/forge", issue_json(11))],
                     comments={10: f"x\n{marker}\n", 11: f"y\n{marker}\n"}, values={"Status": "Done"})
        out = self.run_ok("land", "forge#291")
        self.assertEqual(self.gh.writes(), [])
        self.assertIn("h3ckman/forge#10: already landed", out)

    def test_a_rerun_finishes_the_fields_a_stopped_run_left(self) -> None:
        marker = "<!-- track.py land h3ckman/forge#291 -->"
        self.landing(pr(291, body="Fixes #10"), issues=[("h3ckman/forge", issue_json(10, state="closed"))],
                     comments={10: f"x\n{marker}\n"}, values={"Status": "In progress"})
        out = self.run_ok("land", "forge#291")
        self.assertEqual(self.gh.calls_with("issue close") + self.gh.calls_with("issue comment"), [])
        self.assertIn(("F_status", '{singleSelectOptionId:"O_done"}'), self.gh.field_writes())
        self.assertIn("h3ckman/forge#10: already landed; set Done", out)

    def test_in_a_fork_only_the_pr_body_counts(self) -> None:
        top = pr(291, body="Refs #10", commits=[("Upstream fix", "Fixes #11")])
        self.gh.on("pr view 291 ", stdout=top)
        self.gh.on("pr list", stdout=[])
        self.gh.on("repos/h3ckman/OrcaCore/issues/10/comments", stdout="")
        self.gh.on("repos/h3ckman/OrcaCore/issues/10", stdout=issue_json(10))
        self.gh.on("issue comment")
        out = self.run_ok("land", "OrcaCore#291")
        self.assertIn("h3ckman/OrcaCore#10: noted", out)
        self.assertEqual(self.gh.calls_with("issues/11"), [])

    def test_an_issue_github_already_closed_gets_the_comment_and_done(self) -> None:
        self.landing(pr(291, body="Fixes #10"), issues=[("h3ckman/forge", issue_json(10, state="closed"))])
        self.run_ok("land", "forge#291")
        self.assertEqual(self.gh.calls_with("issue close"), [])
        self.assertEqual(len(self.gh.calls_with("issue comment 10")), 1)
        self.assertIn(("F_status", '{singleSelectOptionId:"O_done"}'), self.gh.field_writes())

    def test_a_closed_issue_keeps_its_target_date_and_a_closed_refs_only_one_is_left_alone(self) -> None:
        self.landing(pr(291, body="Fixes #10\nRefs #11"),
                     issues=[("h3ckman/forge", issue_json(10, state="closed")),
                             ("h3ckman/forge", issue_json(11, state="closed"))],
                     values={"Start date": "2026-12-01", "Target date": "2026-12-03"})
        out = self.run_ok("land", "forge#291")
        self.assertEqual([c["args"][2] for c in self.gh.calls_with("issue comment")], ["10"])
        self.assertNotIn("F_target", [f for f, _ in self.gh.field_writes()])
        self.assertIn("h3ckman/forge#11: skipped, already closed and only referenced", out)
        self.assertEqual(self.gh.calls_with("issues/11/comments"), [])

    def test_an_initiative_and_a_pull_request_are_never_closed(self) -> None:
        self.landing(pr(291, body="Fixes #10\nFixes #11"),
                     issues=[("h3ckman/forge", issue_json(10, labels=["initiative"])),
                             ("h3ckman/forge", issue_json(11, is_pr=True))])
        out = self.run_ok("land", "forge#291")
        self.assertEqual(self.gh.calls_with("issue close"), [])
        self.assertEqual([c["args"][2] for c in self.gh.calls_with("issue comment")], ["10"])
        self.assertEqual(self.gh.field_writes(), [])
        self.assertIn("h3ckman/forge#11: skipped, a pull request", out)

    def test_a_dry_run_reads_and_writes_nothing(self) -> None:
        self.landing(pr(291, body="Fixes #10\nRefs #11"),
                     issues=[("h3ckman/forge", issue_json(10)), ("h3ckman/forge", issue_json(11))])
        out = self.run_ok("land", "forge#291", "--dry-run")
        self.assertEqual(self.gh.writes(), [])
        self.assertIn("h3ckman/forge#10: would close", out)
        self.assertIn("h3ckman/forge#11: would note", out)

    def test_an_unmerged_pr_or_one_into_another_branch_is_refused(self) -> None:
        for top, reason in ((pr(291, state="OPEN"), "not merged"), (pr(291, base="feat/kit-1.4"), "into feat/kit-1.4")):
            gh = StandIn()
            self.addCleanup(gh.close)
            gh.on("repo view", "defaultBranchRef", stdout="main\n")
            gh.on("pr view", stdout=top)
            code, _, err = gh.track("land", "forge#291")
            self.assertNotEqual(code, 0)
            self.assertIn(reason, err)
            self.assertEqual(gh.writes(), [])


def item(item_id, number, repo, state="OPEN", created="2026-12-02T10:00:00Z", closed=None, labels=(), kids=(),
         values=None, prs=(), many=False, closers=(), reopened=None, no_default=False):
    """A Project item as sync's query returns it; a PR is (number, state) into main, or (number, state, base)."""
    prs = [(p + ("main",))[:3] for p in prs]
    vals = [{"field": {"name": k}, **({"date": v} if k.endswith("date") else {"name": v})} for k, v in (values or {}).items()]
    return {"id": item_id, "content": {
        "number": number, "state": state, "createdAt": created, "closedAt": closed, "repository": {"name": repo},
        "labels": {"nodes": [{"name": n} for n in labels]},
        "subIssues": {"nodes": list(kids)},
        "reopens": {"nodes": [{"createdAt": reopened}] if reopened else []},
        "closedByPullRequestsReferences": {"nodes": [{"url": f"https://github.com/h3ckman/{repo}/pull/{n}"} for n in closers]},
        "timelineItems": {"pageInfo": {"hasPreviousPage": many}, "nodes": [{"source": {
            "number": n, "state": s, "url": f"https://github.com/h3ckman/{repo}/pull/{n}", "baseRefName": base,
            "repository": {"defaultBranchRef": None if no_default else {"name": "main"}},
            "mergedAt": f"2026-12-{10 + n % 10:02d}T12:00:00Z" if s == "MERGED" else None}}
            for n, s, base in prs] + [{}]}},
        "fieldValues": {"nodes": vals}}


def page(*items):
    return {"data": {"user": {"projectV2": {"items": {"pageInfo": {"hasNextPage": False, "endCursor": None},
                                                      "nodes": list(items)}}}}}


class SyncTests(TrackTestCase):
    def test_sync_fills_product_and_dates_and_rolls_initiatives_up(self) -> None:
        self.gh.project()
        full = {"Product": "SlicerKit", "Status": "Backlog"}
        self.gh.on("items(first:100", stdout=page(
            item("A", 1, "forge-ios", state="CLOSED", closed="2026-12-05T09:00:00Z"),
            item("B", 2, "forge", labels=["initiative"], values={"Status": "Next"},
                 kids=[{"state": "CLOSED", "createdAt": "2026-12-01T00:00:00Z", "closedAt": "2026-12-03T00:00:00Z"},
                       {"state": "OPEN", "createdAt": "2026-12-04T00:00:00Z", "closedAt": None}]),
            item("C", 3, "SlicerKit", values=full)))
        out = self.run_ok("sync")
        self.assertEqual(self.gh.field_writes(), [
            ("F_product", '{singleSelectOptionId:"O_ios"}'), ("F_start", '{date:"2026-12-02"}'),
            ("F_target", '{date:"2026-12-05"}'),
            ("F_start", '{date:"2026-12-01"}'), ("F_status", '{singleSelectOptionId:"O_inprogress"}')])
        self.assertIn("sync: 5 field(s) filled", out)
        self.assertIn("sync: no In progress issue has all its pull requests merged", out)

    def stale_page(self) -> None:
        busy = {"Product": "Forge iOS", "Status": "In progress", "Start date": "2026-12-01"}
        self.gh.on("items(first:100", stdout=page(
            item("A", 10, "forge-ios", values=busy, prs=[(21, "MERGED"), (22, "MERGED"), (21, "MERGED")], closers=[22]),
            item("G", 16, "forge-ios", values=busy, prs=[(28, "MERGED", "feat/kit-1.4")], closers=[28]),
            item("H", 17, "forge-ios", values=busy, prs=[(29, "MERGED"), (30, "MERGED", "feat/x")]),
            item("I", 18, "forge-ios", values=busy, prs=[(31, "CLOSED"), (32, "MERGED")], closers=[31, 32]),
            item("J", 19, "forge-ios", values=busy, prs=[(33, "MERGED")], closers=[33], reopened="2026-12-14T08:00:00Z"),
            item("K", 20, "forge-ios", values=busy, prs=[(34, "MERGED")], closers=[34], reopened="2026-12-13T08:00:00Z"),
            item("L", 21, "forge-ios", values=busy, prs=[(35, "MERGED")], closers=[35], no_default=True),
            item("B", 11, "forge-ios", values=busy, prs=[(23, "MERGED"), (24, "OPEN")]),
            item("C", 12, "forge-ios", values=busy),
            item("D", 13, "forge-ios", state="CLOSED", closed="2026-12-05T00:00:00Z",
                 values={**busy, "Target date": "2026-12-05"}, prs=[(25, "MERGED")]),
            item("F", 15, "forge-ios", values=busy, prs=[(27, "MERGED")], many=True),
            item("E", 14, "forge-ios", labels=["initiative"], values={**busy, "Status": "In progress"},
                 kids=[{"state": "CLOSED", "createdAt": "2026-12-01T00:00:00Z", "closedAt": "2026-12-02T00:00:00Z"}],
                 prs=[(26, "MERGED")])))

    def test_sync_reports_in_progress_issues_whose_prs_have_all_merged(self) -> None:
        self.gh.project()
        self.stale_page()
        out = self.run_ok("sync")
        self.assertIn("sync: 5 In progress issue(s) with no open pull request and one merged into the default branch:", out)
        self.assertIn("  h3ckman/forge-ios#10: https://github.com/h3ckman/forge-ios/pull/21, "
                      "https://github.com/h3ckman/forge-ios/pull/22; closed by https://github.com/h3ckman/forge-ios/pull/22", out)
        self.assertIn("  h3ckman/forge-ios#17: https://github.com/h3ckman/forge-ios/pull/29; only referenced", out)
        self.assertNotIn("#11:", out)
        self.assertNotIn("#16", out)
        self.assertNotIn("#21", out)
        self.assertIn("  h3ckman/forge-ios#19: https://github.com/h3ckman/forge-ios/pull/33; "
                      "reopened 2026-12-14, after its closing PR merged: left open", out)
        self.assertIn("h3ckman/forge-ios#15 has over 50 references; check it by hand", out)
        self.assertIn("--apply", out)
        self.assertEqual(self.gh.writes(), [])

    def test_sync_apply_closes_them_with_the_last_merge_date(self) -> None:
        self.gh.project(values={"Start date": "2026-12-01"})
        self.stale_page()
        self.gh.on("issue close")
        out = self.run_ok("sync", "--apply")
        close = self.gh.calls_with("issue close")
        self.assertEqual([c["args"][:5] for c in close], [["issue", "close", "10", "-R", "h3ckman/forge-ios"],
                                                          ["issue", "close", "18", "-R", "h3ckman/forge-ios"],
                                                          ["issue", "close", "20", "-R", "h3ckman/forge-ios"]])
        self.assertIn("closed by https://github.com/h3ckman/forge-ios/pull/22, merged into the default branch",
                      close[0]["args"][-1])
        self.assertIn("h3ckman/forge-ios#17: left open, no merged PR closes it", out)
        self.assertEqual(self.gh.field_writes(), [
            ("F_status", '{singleSelectOptionId:"O_done"}'), ("F_target", '{date:"2026-12-12"}'),
            ("F_status", '{singleSelectOptionId:"O_done"}'), ("F_target", '{date:"2026-12-12"}'),
            ("F_status", '{singleSelectOptionId:"O_done"}'), ("F_target", '{date:"2026-12-14"}')])
        self.assertIn("h3ckman/forge-ios#19: left open, it was reopened after its closing PR merged", out)
        self.assertIn("h3ckman/forge-ios#10: closed", out)


def lint_issue(number, repo="forge-ios", labels=(), kind="Task", milestone=None, parent=True, on_project=True,
               status="Backlog"):
    """One open issue as the lint's query returns it."""
    return {"id": f"I_{number}", "number": number, "url": f"https://github.com/h3ckman/{repo}/issues/{number}",
            "labels": {"nodes": [{"name": n} for n in labels]},
            "milestone": {"title": milestone} if milestone else None,
            "parent": {"id": f"I_{parent}" if parent is not True else "I_parent", "number": 50,
                       "repository": {"nameWithOwner": "h3ckman/forge"}} if parent else None,
            "issueType": {"name": kind} if kind else None,
            "projectItems": {"nodes": [{"project": {"id": "P_forge"}, "fieldValueByName": {"name": status}}]
                             if on_project else []}}


ALL_TYPES = ("Task", "Bug", "Feature", "Research", "Docs", "Idea")


def lint_page(*issues, milestones=1, types=ALL_TYPES):
    return {"data": {"repository": {"milestones": {"totalCount": milestones},
                                    "issueTypes": {"nodes": [{"id": f"IT_{n}", "name": n} for n in types]},
                                    "issues": {"pageInfo": {"hasNextPage": False, "endCursor": None},
                                               "nodes": list(issues)}}}}


class LintTests(TrackTestCase):
    def broken(self, types=ALL_TYPES) -> None:
        self.gh.project()
        self.gh.on("milestones(states:OPEN)", "name=forge-ios", stdout=lint_page(
            lint_issue(1),                                                  # clean
            lint_issue(2, kind=None),                                       # no type
            lint_issue(3, labels=("type:task", "type:bug", "wontfix")),     # two type labels, unknown label
            lint_issue(4, parent=False, milestone="Forge 1.0"),             # no parent; its milestone's is 1
            lint_issue(5, milestone="Forge 1.0"),
            lint_issue(6, on_project=False),                                # not on the Project
            lint_issue(7, status="In progress"),                            # In progress, no milestone
            lint_issue(8, kind="Research", milestone="Forge 1.0"),          # research with a milestone
            lint_issue(9, kind=None, labels=("initiative",), parent=False),  # initiatives need neither
            lint_issue(10, kind=None, labels=("weekly-maintenance",), parent=False, on_project=False),  # skipped
            lint_issue(11, kind=None, labels=("enhancement",)),             # a default label says the type
            lint_issue(12, kind=None, labels=("type:idea",)),               # an old type label
            lint_issue(13, labels=("device-tests", "size")),                # forge-ios's own labels
            lint_issue(14, parent=False, milestone="Forge 0.2 beta"),       # the parent of its milestone's others
            lint_issue(15, parent=14, milestone="Forge 0.2 beta"),
            lint_issue(16, kind="Bug", labels=("type:bug",)),               # type already set: drop the label
            types=types))
        self.gh.issue_types(types)

    def test_lint_lists_what_breaks_the_rules_and_writes_nothing(self) -> None:
        self.broken()
        code, out, err = self.gh.track("lint", "--repo", "forge-ios")
        self.assertEqual(code, 1, err)
        lines = [l for l in out.splitlines() if l.startswith("lint: h3ckman")]
        self.assertEqual(lines, [
            "lint: h3ckman/forge-ios#2: no issue type",
            "lint: h3ckman/forge-ios#3: label `wontfix` isn't in labels.tsv",
            "lint: h3ckman/forge-ios#3: labels `type:bug`, `type:task` disagree with each other or with its issue type (Task)",
            "lint: h3ckman/forge-ios#4: no parent (an initiative, or the release it ships in)",
            "lint: h3ckman/forge-ios#6: not in the Forge Project",
            "lint: h3ckman/forge-ios#7: In progress with no milestone, in a repo with release milestones",
            "lint: h3ckman/forge-ios#8: has milestone Forge 1.0, but a Research issue takes none",
            "lint: h3ckman/forge-ios#11: label `enhancement`: an issue type now (Feature)",
            "lint: h3ckman/forge-ios#12: label `type:idea`: an issue type now (Idea)",
            "lint: h3ckman/forge-ios#14: no parent (an initiative, or the release it ships in)",
            "lint: h3ckman/forge-ios#16: label `type:bug`: an issue type now (Bug)"])
        self.assertIn("lint: 11 finding(s) left", out)
        self.assertEqual(self.gh.writes(), [])

    def test_lint_apply_fixes_what_it_can_infer_and_lists_the_rest(self) -> None:
        self.broken()
        self.gh.on("issue edit")
        self.gh.on("addSubIssue", stdout={"data": {"addSubIssue": {"issue": {"number": 50}}}})
        self.gh.on("projectItems(first:20)", stdout={"data": {"repository": {"issue": {
            "id": "I_6", "url": "", "projectItems": {"nodes": []}}}}})
        self.gh.on("addProjectV2ItemById", stdout={"data": {"addProjectV2ItemById": {"item": {"id": "PVTI_6"}}}})
        code, out, err = self.gh.track("lint", "--repo", "forge-ios", "--apply")
        self.assertEqual(code, 1, err)
        self.assertIn("fixed: h3ckman/forge-ios#4: no parent; set to the one its milestone's issues share (Forge 1.0)", out)
        self.assertIn("fixed: h3ckman/forge-ios#6: not in the Forge Project; added", out)
        self.assertIn("fixed: h3ckman/forge-ios#11: label `enhancement`; issue type set to Feature and the label removed", out)
        self.assertIn("fixed: h3ckman/forge-ios#12: label `type:idea`; issue type set to Idea and the label removed", out)
        self.assertIn("fixed: h3ckman/forge-ios#16: label `type:bug`; issue type set to Bug and the label removed", out)
        self.assertIn("lint: 6 finding(s) left, 5 fixed", out)
        edits = [c["args"] for c in self.gh.calls_with("issue edit")]
        self.assertEqual(edits, [
            ["issue", "edit", "11", "-R", "h3ckman/forge-ios", "--type", "Feature"],
            ["issue", "edit", "11", "-R", "h3ckman/forge-ios", "--remove-label", "enhancement"],
            ["issue", "edit", "12", "-R", "h3ckman/forge-ios", "--type", "Idea"],
            ["issue", "edit", "12", "-R", "h3ckman/forge-ios", "--remove-label", "type:idea"],
            ["issue", "edit", "16", "-R", "h3ckman/forge-ios", "--remove-label", "type:bug"]])
        self.assertEqual(len(self.gh.calls_with("addSubIssue", "p=I_parent", "c=I_4")), 1)
        self.assertEqual(self.gh.calls_with("addSubIssue", "c=I_14"), [])

    def test_lint_apply_keeps_the_label_when_setting_the_type_fails(self) -> None:
        self.broken()
        self.gh.on("issue edit", "12 -R h3ckman/forge-ios --type Idea", exit=1, stderr="type not allowed\n")
        self.gh.on("issue edit")
        self.gh.on("addSubIssue", stdout={"data": {"addSubIssue": {"issue": {"number": 50}}}})
        self.gh.on("projectItems(first:20)", stdout={"data": {"repository": {"issue": {
            "id": "I_6", "url": "", "projectItems": {"nodes": []}}}}})
        self.gh.on("addProjectV2ItemById", stdout={"data": {"addProjectV2ItemById": {"item": {"id": "PVTI_6"}}}})
        code, out, err = self.gh.track("lint", "--repo", "forge-ios", "--apply")
        self.assertEqual(code, 1, err)
        self.assertIn("lint: h3ckman/forge-ios#12: label `type:idea`: setting issue type Idea failed, so the label "
                      "stays (gh issue edit 12 -R…: type not allowed)", out)
        self.assertIn("fixed: h3ckman/forge-ios#11: label `enhancement`; issue type set to Feature and the label removed", out)
        self.assertEqual(self.gh.calls_with("issue edit", "12 -R", "--remove-label"), [])
        self.assertEqual(len(self.gh.calls_with("issue edit", "11 -R", "--remove-label")), 1)

    def test_lint_apply_refuses_while_the_account_lacks_our_types(self) -> None:
        self.broken(types=("Task", "Bug", "Feature"))
        code, out, err = self.gh.track("lint", "--repo", "forge-ios", "--apply")
        self.assertEqual(code, 1)
        self.assertIn("has no issue type Research, Docs, Idea", err)
        self.assertIn("Nothing was changed", err)
        self.assertEqual(self.gh.writes(), [])

    def test_lint_json_and_a_token_that_cant_see_the_project(self) -> None:
        self.gh.on("projectsV2(first:20)", stdout={"data": {"user": {"projectsV2": {"nodes": []}}}})
        self.gh.on("milestones(states:OPEN)", "name=SlicerKit", stdout=lint_page(
            lint_issue(1, repo="SlicerKit", on_project=False, labels=("size",))))
        out = self.run_ok("lint", "--repo", "SlicerKit", "--json")
        result = json.loads(out)
        self.assertEqual(result["notChecked"], ["Project membership and Status: this token can't see the Forge Project"])
        self.assertEqual(result["findings"], [{"repo": "h3ckman/SlicerKit", "number": 1, "fixed": False,
                                               "url": "https://github.com/h3ckman/SlicerKit/issues/1",
                                               "problem": "label `size` isn't in labels.tsv"}])
        self.assertNotIn("projectItems", " ".join(self.gh.calls_with("milestones(states:OPEN)")[0]["args"]))

    def test_block_sets_blocked_by_across_repos(self) -> None:
        self.gh.on("issue edit")
        self.assertEqual(self.run_ok("block", "forge-ios#5", "--by", "SlicerKit#9").strip(),
                         "h3ckman/forge-ios#5: blocked by h3ckman/SlicerKit#9")
        self.assertEqual(self.gh.calls()[0]["args"], ["issue", "edit", "5", "-R", "h3ckman/forge-ios", "--add-blocked-by",
                                                      "https://github.com/h3ckman/SlicerKit/issues/9"])


class LabelTableTests(unittest.TestCase):
    def test_labels_belong_to_every_repo_or_only_their_own(self) -> None:
        from ghlib import labels_for
        self.assertIn("device-tests", labels_for("h3ckman/forge-ios"))
        self.assertNotIn("device-tests", labels_for("SlicerKit"))
        self.assertIn("area:pi", labels_for("ViewportKit"))
        self.assertFalse(any(n.startswith("type:") for n in labels_for("forge")))

    def test_a_bad_row_or_repo_fails_loudly(self) -> None:
        from ghlib import FamilyError, load_labels
        with tempfile.NamedTemporaryFile("w", suffix=".tsv", delete=False) as f:
            f.write("a\tffffff\tdesc\tnot-a-repo\n")
        self.addCleanup(os.unlink, f.name)
        with self.assertRaisesRegex(FamilyError, "not-a-repo"):
            load_labels(f.name)


if __name__ == "__main__":
    unittest.main()
