# SPDX-License-Identifier: MPL-2.0
"""Offline tests for the weekly run (tools/claude/weekly). Nothing reaches the network: HTTP comes
from fixtures/http.json, and gh and cargo are the stand-ins in bin/ (see outside.py)."""
import contextlib, io, json, os, shutil, sys, tempfile, unittest

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import branches, dependencies, issue, issues, links, report, runs, workflow_yaml  # noqa: E402

FIXTURES = os.path.join(HERE, "fixtures")
NOW = "2026-12-21T06:00:00Z"
SLUG = "h3ckman/example"


def fixture(name):
    with open(os.path.join(FIXTURES, name), encoding="utf-8") as f:
        return json.load(f)


def ok(body):
    return {"status": 200, "body": body}


def weekly_issue(number, state="open"):
    return {"number": number, "title": "Weekly maintenance", "body": "", "labels": ["weekly-maintenance"], "state": state}


class Offline(unittest.TestCase):
    """A temp folder with a repo to fill in, the stand-ins on PATH and a fixed clock."""

    def setUp(self):
        self.tmp = tempfile.mkdtemp(prefix="weekly-test.")
        self.addCleanup(shutil.rmtree, self.tmp)
        self.repo = os.path.join(self.tmp, "repo")
        os.makedirs(self.repo)
        self.state_path = os.path.join(self.tmp, "gh-state.json")
        self.cargo_path = os.path.join(self.tmp, "cargo.json")
        self.routes = {
            f"GET repos/{SLUG}/dependabot/alerts?state=open&per_page=100": ok([]),
            "GET repos/h3ckman/forge/releases?per_page=100": ok(fixture("kit-releases.json")),
            "GET repos/actions/runner-images/contents/images/macos": ok(fixture("runner-images.json")),
        }
        self.cargo = {}
        env = {
            "PATH": os.path.join(HERE, "bin") + os.pathsep + os.environ["PATH"],
            "WEEKLY_FIXTURES": FIXTURES, "WEEKLY_NOW": NOW,
            "WEEKLY_GH_STATE": self.state_path, "WEEKLY_CARGO": self.cargo_path,
        }
        for key in ("GITHUB_SERVER_URL", "GITHUB_REPOSITORY", "GITHUB_RUN_ID", "GITHUB_STEP_SUMMARY"):
            env[key] = ""
        old = {k: os.environ.get(k) for k in env}
        os.environ.update(env)
        self.addCleanup(lambda: [os.environ.pop(k) if v is None else os.environ.__setitem__(k, v) for k, v in old.items()])
        self.write(".claude/kit.json", '{"version": "1.3.0"}')

    def write(self, path, text):
        full = os.path.join(self.repo, path)
        os.makedirs(os.path.dirname(full), exist_ok=True)
        with open(full, "w", encoding="utf-8") as f:
            f.write(text)

    def save(self, labels=None, issues=None, comments=None, **more):
        with open(self.state_path, "w", encoding="utf-8") as f:
            json.dump({"routes": self.routes, "labels": labels or [], "issues": issues or [], "comments": comments or {}, **more}, f)
        with open(self.cargo_path, "w", encoding="utf-8") as f:
            json.dump(self.cargo, f)

    def state(self):
        with open(self.state_path, encoding="utf-8") as f:
            return json.load(f)

    def run_main(self, module, *args, keep=False):
        """Run a script's main with these arguments; keep=True runs on the state saved already."""
        if not keep:
            self.save()
        out = io.StringIO()
        with contextlib.redirect_stdout(out), contextlib.redirect_stderr(io.StringIO()):
            code = module.main(list(args))
        return code, out.getvalue()

    def deps(self):
        self.save()
        with contextlib.redirect_stderr(io.StringIO()):
            return dependencies.check(self.repo, SLUG)


class Toolchains(Offline):
    def test_two_releases_behind_is_a_line_not_a_failure(self):
        self.write("rust/rust-toolchain.toml", '[toolchain]\nchannel = "1.98.0"\n')
        f = self.deps()
        self.assertIn("**Toolchain:** `rust/rust-toolchain.toml` pins 1.98.0, 2 releases behind stable 1.100.1.", f.lines)
        self.assertEqual(f.failures, [])

    def test_one_release_behind_says_nothing(self):
        self.write("rust-toolchain.toml", '[toolchain]\nchannel = "1.99"\n')
        self.assertEqual(self.deps().lines, [])

    def test_four_releases_behind_fails(self):
        self.write("engines/native/rust-toolchain.toml", '[toolchain]\nchannel = "1.96.1"\n')
        f = self.deps()
        self.assertTrue(any("4 releases behind" in line and "Fails the run" in line for line in f.lines), f.lines)
        self.assertEqual(len(f.failures), 1)


class Dependencies(Offline):
    def capped_workspace(self):
        self.write("rust/Cargo.toml", '[workspace]\nmembers = ["crates/*"]\n[workspace.package]\nrust-version = "1.98"\n'
                   '[workspace.dependencies]\nwgpu = "=26.0.1"\nserde = { version = "1", features = ["derive"] }\n')
        self.write("rust/crates/core/Cargo.toml", '[package]\nname = "core"\nversion = "0.1.0"\n'
                   '[dependencies]\nwgpu = { workspace = true }\nzip = ">=2.6, <3"\nlocal = { path = "../local" }\n'
                   '[dev-dependencies]\ntextwrap = "0.16"\n')
        self.cargo["rust:fallback"] = "    Updating crates.io index\n     Locking 1 package to Rust 1.98 compatible versions\n    Updating textwrap v0.16.1 -> v0.16.2\n"
        self.cargo["rust:allow"] = ("    Updating crates.io index\n     Locking 3 packages to latest compatible versions\n"
                                    "    Updating textwrap v0.16.1 -> v0.16.4\n    Updating zopfli v0.8.1 -> v0.8.4\n"
                                    "      Adding simd-adler32 v0.3.8\n")

    def test_capped_dependency(self):
        self.capped_workspace()
        f = self.deps()
        self.assertIn("**Held back by rust-version 1.98:** `rust/` `textwrap` would take v0.16.4 past it (v0.16.2 under it).", f.lines)
        self.assertIn("**Held back by rust-version 1.98:** `rust/` `zopfli` would take v0.8.4 past it (v0.8.1 under it).", f.lines)
        self.assertIn("**Held back by rust-version 1.98:** `rust/` `simd-adler32` v0.3.8 is added past it.", f.lines)
        self.assertFalse(any("vNone" in line for line in f.lines), f.lines)
        self.assertIn("**Capped by hand:** `rust/crates/core/Cargo.toml` holds `zip` at `>=2.6, <3`; the rule asks for an issue link beside it.", f.lines)
        self.assertIn("**Major version behind:** `rust/Cargo.toml` asks for `wgpu` `=26.0.1`; crates.io has 31.0.1.", f.lines)
        self.assertIn("**Major version behind:** `rust/crates/core/Cargo.toml` asks for `zip` `>=2.6, <3`; crates.io has 9.10.0.", f.lines)
        self.assertFalse(any("serde" in line or "`textwrap` `0.16`" in line for line in f.lines), f.lines)
        self.assertEqual(f.failures, [])

    def test_cargo_failing_is_reported_not_hidden(self):
        self.capped_workspace()
        del self.cargo["rust:allow"]
        f = self.deps()
        self.assertTrue(any(line.startswith("**Not checked:** cargo update --dry-run in `rust/`") for line in f.lines), f.lines)

    def test_clean_repo(self):
        self.write("Cargo.toml", '[package]\nname = "tidy"\nversion = "1.0.0"\n[dependencies]\nserde = "1.0"\n')
        self.write("rust-toolchain.toml", '[toolchain]\nchannel = "1.100.1"\n')
        self.write(".github/workflows/ci.yml", "on:\n  pull_request:\njobs:\n  test:\n    runs-on: ubuntu-latest\n    steps:\n      - run: cargo test\n")
        code, out = self.run_main(dependencies, "--repo", self.repo, "--slug", SLUG, "--dry-run")
        self.assertEqual(code, 0)
        self.assertIn("Nothing to report.", out)
        self.assertTrue(out.startswith("<!-- weekly-run:dependencies -->\n### Dependencies, 2026-12-21\n"), out)

    def test_kit_behind_the_latest_release(self):
        self.write(".claude/kit.json", '{"version": "1.2.0"}')
        self.assertEqual(self.deps().lines, ["**Kit:** `.claude/kit.json` is 1.2.0; the latest release is "
                                             "[kit-v1.3.0](https://github.com/h3ckman/forge/releases/tag/kit-v1.3.0)."])


class Alerts(Offline):
    def test_alerts_either_side_of_seven_days(self):
        self.routes[f"GET repos/{SLUG}/dependabot/alerts?state=open&per_page=100"] = ok(fixture("alerts.json"))
        f = self.deps()
        self.assertEqual(len(f.lines), 3, f.lines)
        self.assertTrue(f.lines[0].startswith("**Alert, medium, open 50 days:** `png`"), f.lines[0])
        self.assertNotIn("Fails", f.lines[0])
        self.assertTrue(f.lines[1].startswith("**Alert, high, open 8 days:** `zip`") and f.lines[1].endswith("**Fails the run.**"), f.lines[1])
        self.assertTrue(f.lines[2].startswith("**Alert, critical, open 7 days:** `quick-xml`"), f.lines[2])
        self.assertNotIn("Fails", f.lines[2])
        self.assertEqual(f.failures, ["a high alert open 8 days (zip)"])

    def test_a_failing_week_exits_one_and_still_reports(self):
        self.routes[f"GET repos/{SLUG}/dependabot/alerts?state=open&per_page=100"] = ok(fixture("alerts.json"))
        self.save(labels=["weekly-maintenance"], issues=[weekly_issue(3)])
        code, out = self.run_main(dependencies, "--repo", self.repo, "--slug", SLUG, "--issue", "3", keep=True)
        self.assertEqual(code, 1)
        self.assertIn("**Alert, high, open 8 days:**", self.state()["comments"]["3"][0]["body"])

    def test_unreadable_alerts_are_named(self):
        self.routes[f"GET repos/{SLUG}/dependabot/alerts?state=open&per_page=100"] = {"status": 403, "body": "Resource not accessible by integration"}
        f = self.deps()
        self.assertEqual(f.lines, ["**Not checked:** Dependabot alerts: not readable; the workflow's token needs vulnerability-alerts: read"])
        self.assertEqual(f.failures, [])

    def test_other_alert_errors_are_named(self):
        self.routes[f"GET repos/{SLUG}/dependabot/alerts?state=open&per_page=100"] = {"status": 500, "body": "Server Error"}
        f = self.deps()
        self.assertTrue(f.lines[0].startswith("**Not checked:** Dependabot alerts: gh api --paginate repos/h3ckman/example/dependabot/alerts"), f.lines)
        self.assertIn("HTTP 500", f.lines[0])


class MacJobs(Offline):
    def test_mac_job_on_pull_request(self):
        self.write(".github/workflows/swift.yml", (
            "on:\n  push:\n    branches: [main]\n  pull_request:\njobs:\n"
            "  linux:\n    runs-on: ubuntu-latest\n    steps: [{run: swift test}]\n"
            "  apple:\n    runs-on: macos-26   # Swift 6.3\n    steps:\n      - run: |\n          swift test\n"))
        lines = self.deps().lines
        self.assertIn("**Mac image:** `.github/workflows/swift.yml` job `apple` runs on macos-26; GitHub's newest is xcode-27.", lines)
        self.assertIn("**Mac job on pull_request and push:** `.github/workflows/swift.yml` job `apple` runs on a Mac "
                      "(D-70: releases, the weekly run and dispatch only).", lines)
        self.assertEqual(len(lines), 2, lines)

    def test_a_caller_of_a_mac_workflow_on_pull_request(self):
        self.write(".github/workflows/apple.yml", "on:\n  workflow_call:\n  workflow_dispatch:\njobs:\n  test:\n"
                   "    runs-on: ${{ matrix.os }}\n    strategy:\n      matrix:\n        os: [xcode-27]\n    steps: [{run: make}]\n")
        self.write(".github/workflows/ci.yml", "on: [pull_request]\njobs:\n  apple:\n    uses: ./.github/workflows/apple.yml\n")
        self.assertEqual(self.deps().lines, ["**Mac job on pull_request:** `.github/workflows/ci.yml` job `apple` calls "
                                             "`./.github/workflows/apple.yml`, whose jobs run on a Mac (D-70: releases, the weekly run and dispatch only)."])

    def test_forge_ios_test_job_on_any_branch_is_flagged(self):
        self.write(".github/workflows/apple.yml", (
            "on:\n  pull_request:\n    types: [opened, ready_for_review]\njobs:\n"
            "  test:\n    runs-on: xcode-27\n    steps: [{run: xcodebuild test}]\n"))
        self.routes["GET repos/h3ckman/forge-ios/dependabot/alerts?state=open&per_page=100"] = ok([])
        self.save()
        with contextlib.redirect_stderr(io.StringIO()):
            lines = dependencies.check(self.repo, "h3ckman/forge-ios").lines
        self.assertEqual(len(lines), 1, lines)
        self.assertTrue(lines[0].startswith("**Mac job on pull_request:**"), lines)

    EVERY_PUSH = ("on:\n  pull_request:\n    branches: [main]\n    types: [opened, synchronize, reopened]\n  workflow_dispatch:\njobs:\n"
                  "  test:\n    runs-on: ${{ vars.APP_RUNNER || 'xcode-27' }}\n    steps: [{run: xcodebuild test}]\n")

    def forge_ios_lines(self, slug="h3ckman/forge-ios"):
        self.routes[f"GET repos/{slug}/dependabot/alerts?state=open&per_page=100"] = ok([])
        self.save()
        with contextlib.redirect_stderr(io.StringIO()):
            return dependencies.check(self.repo, slug).lines

    def test_forge_ios_test_job_on_every_pull_request_push(self):
        self.write(".github/workflows/apple.yml", self.EVERY_PUSH)
        self.assertEqual(self.forge_ios_lines(), [])

    def test_the_every_push_exception_is_forge_ios_only(self):
        self.write(".github/workflows/apple.yml", self.EVERY_PUSH)
        lines = self.forge_ios_lines(SLUG)
        self.assertEqual(len(lines), 1, lines)
        self.assertTrue(lines[0].startswith("**Mac job on pull_request:**"), lines)

    def test_forge_ios_test_job_on_push_is_flagged(self):
        self.write(".github/workflows/apple.yml", self.EVERY_PUSH.replace("  workflow_dispatch:", "  push:\n  workflow_dispatch:"))
        lines = self.forge_ios_lines()
        self.assertEqual(len(lines), 1, lines)
        self.assertTrue(lines[0].startswith("**Mac job on pull_request and push:**"), lines)

    def test_forge_ios_old_once_when_ready_shape_is_flagged(self):
        self.write(".github/workflows/apple.yml", (
            "on:\n  pull_request:\n    branches: [main]\n    types: [opened, ready_for_review]\n  workflow_dispatch:\njobs:\n"
            "  test:\n    runs-on: ${{ vars.APP_RUNNER || 'xcode-27' }}\n    steps: [{run: xcodebuild test}]\n"))
        lines = self.forge_ios_lines()
        self.assertEqual(len(lines), 1, lines)
        self.assertTrue(lines[0].startswith("**Mac job on pull_request:**"), lines)

    def test_a_fork_of_forge_ios_gets_no_exception(self):
        self.write(".github/workflows/apple.yml", self.EVERY_PUSH)
        lines = self.forge_ios_lines("someone/forge-ios")
        self.assertEqual(len(lines), 1, lines)

    def guarded(self, condition):
        """forge-ios's apple.yml with its test job allowed and a size job whose if: is this."""
        return self.EVERY_PUSH + "  size:\n    runs-on: xcode-27\n" + condition + "    steps: [{run: make}]\n"

    def test_a_mac_job_guarded_off_pull_requests_isnt_counted(self):
        for condition in ("    if: github.event_name != 'pull_request'\n",
                          "    if: ${{ github.event_name != 'pull_request' && inputs.size }}\n",
                          "    if: >-\n      github.event_name != 'pull_request'\n      && inputs.slicerkit-version != ''\n"):
            with self.subTest(condition=condition):
                self.write(".github/workflows/apple.yml", self.guarded(condition))
                self.assertEqual(self.forge_ios_lines(), [])

    def test_any_other_guard_is_still_flagged(self):
        for condition in ("",
                          "    if: github.event_name == 'workflow_dispatch'\n",
                          "    if: needs.changes.outputs.size == 'true'\n",
                          "    if: github.event_name != 'pull_request' || inputs.size\n",
                          "    if: inputs.size && github.event_name != 'pull_request'\n"):
            with self.subTest(condition=condition):
                self.write(".github/workflows/apple.yml", self.guarded(condition))
                lines = self.forge_ios_lines()
                self.assertEqual(len(lines), 1, lines)
                self.assertIn("job `size`", lines[0])

    def test_the_guard_doesnt_cover_pull_request_target(self):
        self.write(".github/workflows/apple.yml", (
            "on:\n  pull_request_target:\njobs:\n  size:\n    runs-on: xcode-27\n"
            "    if: github.event_name != 'pull_request'\n    steps: [{run: make}]\n"))
        lines = self.forge_ios_lines()
        self.assertEqual(len(lines), 1, lines)
        self.assertTrue(lines[0].startswith("**Mac job on pull_request_target:**"), lines)

class Branches(Offline):
    def test_stale_and_closed_unmerged_branches(self):
        self.routes["POST graphql"] = ok(fixture("branches.json"))
        code, out = self.run_main(branches, "--slug", SLUG, "--dry-run")
        self.assertEqual(code, 0)
        self.assertIn("- **Stale:** `feat/old-idea`, last commit 31 days ago, no PR.", out)
        self.assertIn("- **Stale:** `fix/landed`, last commit 20 days ago, its last PR [#7](https://github.com/h3ckman/example/pull/7) merged.", out)
        self.assertIn("- **Closed unmerged:** `feat/abandoned`, [PR #9](https://github.com/h3ckman/example/pull/9) closed without merging.", out)
        for kept in ("`main`", "feat/slow-review", "feat/new"):
            self.assertNotIn(kept, out)
        self.assertEqual(self.state()["calls"], ["POST graphql"])   # report-only: no issue calls


class Runs(Offline):
    """Old runs on deleted branches: listed, then deleted oldest first, paced, never failing the run."""
    RUNS = f"GET repos/{SLUG}/actions/runs?created=%3C%3D2026-12-07&per_page=100&page=1"

    def setUp(self):
        super().setUp()
        self.routes[self.RUNS] = ok(fixture("runs.json"))
        self.routes[f"GET repos/{SLUG}/branches?per_page=100"] = ok([{"name": "main"}, {"name": "feat/live"}])
        self.routes[f"GET repos/{SLUG}/tags?per_page=100"] = ok([{"name": "kit-v1.4.0"}])

    def deletes(self):
        return [c for c in self.state()["calls"] if c.startswith("DELETE")]

    def test_dry_run_lists_only_old_finished_runs_on_deleted_branches(self):
        code, out = self.run_main(runs, "--slug", SLUG, "--dry-run")
        self.assertEqual(code, 0)
        self.assertIn("- **To delete:** 3 runs on 2 deleted branches, each finished before 2026-12-07 (dry run: nothing deleted).", out)
        self.assertIn("- `feat/gone`: 2 runs", out)
        self.assertIn("- `fix/old`: 1 run", out)
        for kept in ("main", "kit-v1.4.0", "patch-1", "feat/recent-gone"):
            self.assertNotIn(f"`{kept}`", out)
        self.assertEqual(self.deletes(), [])
        self.assertFalse([c for c in self.state()["calls"] if "/issues" in c])

    def test_deletes_oldest_first_and_reports(self):
        for run in (101, 102, 103):
            self.routes[f"DELETE repos/{SLUG}/actions/runs/{run}"] = {"status": 204}
        code, out = self.run_main(runs, "--slug", SLUG, "--issue", "1")
        self.assertEqual(code, 0)
        self.assertEqual(self.deletes(), [f"DELETE repos/{SLUG}/actions/runs/{run}" for run in (101, 102, 103)])
        self.assertIn("- **Deleted:** 3 runs on 2 deleted branches, each finished before 2026-12-07.", out)
        self.assertIn("<!-- weekly-run:runs -->", self.state()["comments"]["1"][0]["body"])

    def test_a_failed_delete_is_a_line_not_a_failure(self):
        self.routes[f"DELETE repos/{SLUG}/actions/runs/101"] = {"status": 204}
        self.routes[f"DELETE repos/{SLUG}/actions/runs/102"] = {"status": 409, "body": "Cannot delete"}
        self.routes[f"DELETE repos/{SLUG}/actions/runs/103"] = {"status": 204}
        code, out = self.run_main(runs, "--slug", SLUG, "--issue", "1")
        self.assertEqual(code, 0)
        self.assertEqual(len(self.deletes()), 3)
        self.assertIn("- **Deleted:** 2 runs on 2 deleted branches, each finished before 2026-12-07.", out)
        self.assertIn("**Not deleted:** run 102", out)

    def test_no_permission_stops_at_the_first_refusal(self):
        self.routes[f"DELETE repos/{SLUG}/actions/runs/101"] = {"status": 403, "body": "Resource not accessible by integration"}
        code, out = self.run_main(runs, "--slug", SLUG, "--issue", "1")
        self.assertEqual(code, 0)
        self.assertEqual(len(self.deletes()), 1)
        self.assertIn("actions: write", out)

    def test_the_limit_leaves_the_rest_for_next_week(self):
        self.routes[f"DELETE repos/{SLUG}/actions/runs/101"] = {"status": 204}
        code, out = self.run_main(runs, "--slug", SLUG, "--issue", "1", "--limit", "1")
        self.assertEqual(code, 0)
        self.assertEqual(self.deletes(), [f"DELETE repos/{SLUG}/actions/runs/101"])
        self.assertIn("**Left for next week:** 2 runs, over this run's limit of 1.", out)


class IssuesAndLinks(Offline):
    def test_lint_findings_one_line_per_issue(self):
        code, out = self.run_main(issues, "--lint", os.path.join(FIXTURES, "lint.json"), "--slug", SLUG, "--dry-run")
        self.assertEqual(code, 0)
        self.assertIn("- **Issue:** [#3](https://github.com/h3ckman/example/issues/3): label `wontfix` isn't in labels.tsv.\n"
                      "- **Issue:** [#7](https://github.com/h3ckman/example/issues/7): no `type:` label; "
                      "no parent (an initiative, or the release it ships in).", out)
        self.assertIn("- **Not checked:** Project membership and Status: this token can't see the Forge Project.", out)

    def test_a_failed_lint_is_not_checked_with_its_error(self):
        lint_json = os.path.join(self.tmp, "lint.json")
        lint_err = os.path.join(self.tmp, "lint.err")
        open(lint_json, "w").close()
        with open(lint_err, "w", encoding="utf-8") as f:
            f.write("Traceback (most recent call last):\n  ...\nghlib.GhError: gh api graphql…: HTTP 502\n")
        code, out = self.run_main(issues, "--lint", lint_json, "--lint-errors", lint_err, "--slug", SLUG, "--dry-run")
        self.assertEqual(code, 0)
        self.assertIn("- **Not checked:** lint failed (ghlib.GhError: gh api graphql…: HTTP 502).", out)
        self.assertNotIn("**Issue:**", out)

    def test_broken_links_are_lines_and_never_fail_the_run(self):
        code, out = self.run_main(links, "--lychee", os.path.join(FIXTURES, "lychee.json"), "--root", "/work/repo",
                                  "--slug", SLUG, "--dry-run")
        self.assertEqual(code, 0)
        self.assertIn("- **Link:** `docs/guide.md:12`, <https://example.com/gone>: 404 Not Found.", out)
        self.assertIn("- **Link:** `README.md`, <https://slow.example.com/>: Timeout (Request timed out).", out)

    def test_no_lychee_report_is_not_checked(self):
        code, out = self.run_main(links, "--lychee", os.path.join(self.tmp, "none.json"), "--slug", SLUG, "--dry-run")
        self.assertEqual(code, 0)
        self.assertIn("- **Not checked:** lychee left no report to read", out)


class Issue(Offline):
    """The run's first job finds or opens the issue; the report jobs only comment on it (forge#312)."""

    def issue_calls(self):
        return [c for c in self.state()["calls"] if c == f"POST repos/{SLUG}/issues"]

    def test_first_run_opens_one_issue_and_both_jobs_comment_on_it(self):
        self.routes["POST graphql"] = ok(fixture("branches.json"))
        self.save()
        output = os.path.join(self.tmp, "github-output")
        code, out = self.run_main(issue, "--slug", SLUG, "--output", output, keep=True)
        self.assertEqual(code, 0)
        with open(output, encoding="utf-8") as f:
            self.assertEqual(f.read(), "number=1\n")
        code, _ = self.run_main(dependencies, "--repo", self.repo, "--slug", SLUG, "--issue", "1", keep=True)
        self.assertEqual(code, 0)
        code, _ = self.run_main(branches, "--slug", SLUG, "--issue", "1", keep=True)
        self.assertEqual(code, 0)
        s = self.state()
        self.assertEqual(s["labels"], ["weekly-maintenance"])
        self.assertEqual([(i["number"], i["title"], i["labels"], i["state"]) for i in s["issues"]],
                         [(1, "Weekly maintenance", ["weekly-maintenance"], "open")])
        self.assertEqual(len(self.issue_calls()), 1)
        thread = s["comments"]["1"]
        self.assertEqual([c["body"].split("\n")[0] for c in thread],
                         ["<!-- weekly-run:dependencies -->", "<!-- weekly-run:branches -->"])

    def test_find_or_create_then_edit_in_place(self):
        self.save()
        number = report.find_or_create_issue(SLUG)
        first = report.post(SLUG, number, "dependencies", report.body("dependencies", "Dependencies", ["one"]))
        self.assertTrue(first.endswith("#issuecomment-1000"))
        self.assertEqual(report.find_or_create_issue(SLUG), number)   # next week: found, not opened
        report.post(SLUG, number, "branches", report.body("branches", "Branches", []))
        second = report.post(SLUG, number, "dependencies", report.body("dependencies", "Dependencies", ["two"]))
        s = self.state()
        self.assertEqual(second, first)
        self.assertEqual(len(s["issues"]), 1)
        thread = s["comments"][str(number)]
        self.assertEqual(len(thread), 2)
        self.assertIn("- two", thread[0]["body"])
        self.assertNotIn("- one", thread[0]["body"])
        self.assertIn("Nothing to report.", thread[1]["body"])
        self.assertIn(f"PATCH repos/{SLUG}/issues/comments/1000", s["calls"])
        self.assertEqual(s["calls"].count(f"POST repos/{SLUG}/labels"), 1)
        self.assertEqual(len(self.issue_calls()), 1)

    def test_an_existing_issue_is_found(self):
        self.save(labels=["weekly-maintenance"], issues=[weekly_issue(12), weekly_issue(15), weekly_issue(4, "closed")])
        self.assertEqual(report.find_or_create_issue(SLUG), 12)   # the oldest open one
        s = self.state()
        self.assertEqual(self.issue_calls(), [])
        self.assertNotIn(f"POST repos/{SLUG}/labels", s["calls"])

    def test_label_made_by_another_run_meanwhile(self):
        self.save(label_race=True)
        report.find_or_create_issue(SLUG)
        s = self.state()
        self.assertEqual(s["labels"], ["weekly-maintenance"])
        self.assertEqual(len(s["issues"]), 1)

    def test_a_report_job_never_opens_an_issue(self):
        self.save(labels=["weekly-maintenance"], issues=[weekly_issue(7)])
        report.post(SLUG, 7, "branches", "<!-- weekly-run:branches -->\nx\n")
        s = self.state()
        self.assertEqual(list(s["comments"]), ["7"])
        self.assertEqual([c for c in s["calls"] if "/labels" in c or c.startswith(f"POST repos/{SLUG}/issues") and "/comments" not in c], [])

    def test_a_report_job_needs_issue_or_dry_run(self):
        for args in ((), ("--issue", "3", "--dry-run"), ("--issue", "0"), ("--issue", "x")):
            with self.subTest(args=args), self.assertRaises(SystemExit) as stop:
                self.run_main(branches, "--slug", SLUG, *args)
            self.assertEqual(stop.exception.code, 2)

    def test_dry_run_writes_nothing(self):
        code, _ = self.run_main(dependencies, "--repo", self.repo, "--slug", SLUG, "--dry-run")
        self.assertEqual(code, 0)
        self.assertFalse([c for c in self.state()["calls"] if "/issues" in c or "/labels" in c])


class Yaml(unittest.TestCase):
    def test_workflow_shapes(self):
        doc = workflow_yaml.loads(
            "name: x  # a comment\n'on':\n  push:\n    branches: [main, 'feat/*']\npermissions: {}\n"
            "jobs:\n  a:\n    runs-on: [self-hosted, macos-26]\n    steps:\n      - name: \"Go: now\"\n"
            "        run: |\n          echo '# not a comment'\n          echo two\n      - uses: x@y # v1\n"
            "    env:\n      LIST:\n      - one\n      - two\n")
        self.assertEqual(doc["on"], {"push": {"branches": ["main", "feat/*"]}})
        self.assertEqual(doc["permissions"], {})
        steps = doc["jobs"]["a"]["steps"]
        self.assertEqual(steps[0]["name"], "Go: now")
        self.assertEqual(steps[0]["run"].split("\n"), ["          echo '# not a comment'", "          echo two"])
        self.assertEqual(steps[1], {"uses": "x@y"})
        self.assertEqual(doc["jobs"]["a"]["env"]["LIST"], ["one", "two"])

    def test_the_reports_run_when_lint_or_lychee_fails(self):
        path = os.path.join(HERE, "..", "..", "..", "..", ".github", "workflows", "weekly-run.yml")
        if not os.path.exists(path):
            self.skipTest("weekly-run.yml lives in forge only")
        with open(path, encoding="utf-8") as f:
            jobs = workflow_yaml.loads(f.read())["jobs"]
        lychee = next(s for s in jobs["links"]["steps"] if s.get("name") == "Check web links")
        self.assertEqual(str(lychee.get("continue-on-error")).lower(), "true")
        run = jobs["issues"]["steps"][-1]["run"]
        self.assertIn("2> \"$RUNNER_TEMP/lint.err\" || true", run)
        self.assertIn("--lint-errors \"$RUNNER_TEMP/lint.err\"", run)

    def test_the_caller_grants_every_permission_the_weekly_run_asks(self):
        root = os.path.join(HERE, "..", "..", "..", "..", ".github", "workflows")
        if not os.path.exists(os.path.join(root, "weekly-run.yml")):
            self.skipTest("weekly-run.yml lives in forge only")
        levels = {"none": 0, "read": 1, "write": 2}
        with open(os.path.join(root, "weekly-run.yml"), encoding="utf-8") as f:
            jobs = workflow_yaml.loads(f.read())["jobs"]
        with open(os.path.join(root, "weekly.yml"), encoding="utf-8") as f:
            granted = workflow_yaml.loads(f.read())["jobs"]["weekly"]["permissions"]
        self.assertEqual(jobs["runs"]["permissions"].get("actions"), "write")
        for name, job in jobs.items():
            for scope, level in job.get("permissions", {}).items():
                self.assertGreaterEqual(levels[granted.get(scope, "none")], levels[level], f"{name} asks for {scope}: {level}")

    def test_anchors_are_refused(self):
        with self.assertRaises(workflow_yaml.YamlError):
            workflow_yaml.loads("a: &x 1\nb: *x\n")


if __name__ == "__main__":
    unittest.main()
