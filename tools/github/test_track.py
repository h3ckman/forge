# SPDX-License-Identifier: MPL-2.0
"""track.py against the stand-in gh, offline: python3 -m unittest discover -s tools/github"""
from __future__ import annotations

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
        out = self.run_ok("open", "forge-ios", "A title", "--type", "task", "--area", "pi", "--size", "M",
                          "--status", "In progress", "--what", "Why", "--done", "one; two", "--parent", "forge#50")
        self.assertEqual(out.strip(), "https://github.com/h3ckman/forge-ios/issues/12")
        create = self.gh.calls_with("issue create")[0]["args"]
        self.assertEqual(create[:5], ["issue", "create", "-R", "h3ckman/forge-ios", "--title"])
        body = create[create.index("--body") + 1]
        self.assertEqual(body, "**What and why:** Why\n\n**Done when:**\n- [ ] one\n- [ ] two")
        self.assertIn("type:task", create)
        self.assertIn("area:pi", create)
        self.assertEqual(self.gh.field_writes(), [
            ("F_status", '{singleSelectOptionId:"O_inprogress"}'), ("F_size", "{number:3}"),
            ("F_iter", '{iterationId:"I_now"}'), ("F_product", '{singleSelectOptionId:"O_ios"}'),
            ("F_start", '{date:"%s"}' % TODAY)])
        self.assertEqual(len(self.gh.calls_with("addSubIssue", "p=N_parent", "c=N_child")), 1)

    def test_open_in_backlog_sets_no_iteration_or_start_date_and_forge_has_no_product(self) -> None:
        self.gh.on("issue create", stdout="https://github.com/h3ckman/forge/issues/3\n")
        self.gh.project()
        self.run_ok("open", "forge", "T", "--type", "docs", "--body-file", "/dev/null")
        self.assertEqual(self.gh.field_writes(), [("F_status", '{singleSelectOptionId:"O_backlog"}')])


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


def item(item_id, number, repo, state="OPEN", created="2026-12-02T10:00:00Z", closed=None, labels=(), kids=(),
         values=None, prs=()):
    """A Project item as sync's query returns it."""
    vals = [{"field": {"name": k}, **({"date": v} if k.endswith("date") else {"name": v})} for k, v in (values or {}).items()]
    return {"id": item_id, "content": {
        "number": number, "state": state, "createdAt": created, "closedAt": closed, "repository": {"name": repo},
        "labels": {"nodes": [{"name": n} for n in labels]},
        "subIssues": {"nodes": list(kids)},
        "timelineItems": {"nodes": [{"source": {"number": n, "state": s, "url": f"https://github.com/h3ckman/{repo}/pull/{n}"}}
                                    for n, s in prs]}},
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


if __name__ == "__main__":
    unittest.main()
