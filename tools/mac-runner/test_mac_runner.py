# SPDX-License-Identifier: MPL-2.0
"""Tests for the optional Mac runner: python3 -m unittest discover -s tools/mac-runner

GitHub and sudo are faked. gate.sh and one-job.sh run for real, with a stand-in for GitHub's runner,
so nothing is registered, downloaded or installed.
"""
import io, json, os, subprocess, sys, tarfile, tempfile, time, unittest
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import mac_runner

GOOD = """\
name: Apple
on:
  workflow_dispatch:
    inputs:
      core:
        type: boolean
      runner:
        type: string
        default: ""
  workflow_call:
    inputs:
      core:
        type: boolean
jobs:
  core:
    runs-on: ${{ inputs.runner || vars.CORE_RUNNER || 'xcode-27' }}
"""
CI = """\
name: CI
on:
  pull_request:
jobs:
  linux:
    runs-on: ubuntu-latest
"""


class Workflows(unittest.TestCase):
    """No pull request job, as merged, can name this Mac."""

    def problems(self, **files):
        return mac_runner.workflow_problems({k + ".yml": v for k, v in files.items()}, "apple.yml")

    def test_good(self):
        self.assertEqual(self.problems(apple=GOOD, ci=CI), [])

    def test_a_comment_about_pull_requests_is_fine(self):
        self.assertEqual(self.problems(apple="# never on pull_request\n" + GOOD, ci=CI), [])

    def test_the_input_in_a_pull_request_workflow(self):
        for trigger in ("pull_request", "pull_request_target"):
            bad = GOOD.replace("  workflow_dispatch:\n", f"  {trigger}:\n  workflow_dispatch:\n")
            self.assertTrue(self.problems(apple=bad, ci=CI), trigger)

    def test_the_input_offered_to_calling_workflows(self):
        bad = GOOD.replace("  workflow_call:\n    inputs:\n", "  workflow_call:\n    inputs:\n      runner:\n        type: string\n")
        self.assertTrue(self.problems(apple=bad, ci=CI))

    def test_the_input_in_another_workflow(self):
        self.assertTrue(self.problems(apple=GOOD, ci=CI.replace("ubuntu-latest", "${{ inputs.runner }}")))

    def test_labels_written_into_a_workflow(self):
        for label in ("self-hosted", "[self-hosted, macOS]", "forge-mac-0123"):
            self.assertTrue(self.problems(apple=GOOD, ci=CI.replace("ubuntu-latest", label)), label)

    def test_a_workflow_that_ignores_the_input(self):
        self.assertTrue(self.problems(apple=GOOD.replace("inputs.runner || ", ""), ci=CI))

    def test_no_workflows_fails(self):
        self.assertTrue(mac_runner.workflow_problems({}, "apple.yml"))


class FakeGitHub:
    """Answers GitHub's API from a table, and records what was asked, in order."""

    def __init__(self, runs=(), runners=(), variables=(), files=None):
        self.calls, self.runs, self.runners, self.variables = [], list(runs), list(runners), list(variables)
        self.files = files if files is not None else {"apple.yml": GOOD, "ci.yml": CI}

    def __call__(self, method, path, body=None):
        self.calls.append((method, path, body))
        if path.endswith("/dispatches"):
            return {"workflow_run_id": 4242, "html_url": "https://github.com/h3ckman/SlicerKit/actions/runs/4242"}
        if path.endswith("/registration-token"):
            return {"token": "SECRET-TOKEN"}
        if "/git/ref/heads/" in path:
            return {"ref": "refs/heads/main"}
        if "/actions/variables" in path:
            return {"variables": self.variables}
        if method == "DELETE":
            self.runners = [r for r in self.runners if not path.endswith(f"/{r['id']}")]
            return None
        if "/actions/runners" in path:
            return {"runners": self.runners}
        if "/actions/workflows/" in path:
            return {"workflow_runs": self.runs}
        if path.endswith("/actions/runs/4242"):
            return {"status": "completed", "conclusion": "success"}
        if "/contents/.github/workflows?" in path:
            return [{"name": n, "path": f".github/workflows/{n}"} for n in self.files]
        if "/contents/.github/workflows/" in path:
            return {"content": mac_runner.base64.b64encode(self.files[path.split("/")[-1].split("?")[0]].encode()).decode()}
        raise AssertionError(f"unexpected call: {method} {path}")

    def writes(self):
        return [path.split("/")[-1] for method, path, _ in self.calls if method != "GET"]


class Start(unittest.TestCase):
    def start(self, github, **kwargs):
        self.sessions, self.out = [], io.StringIO()

        def session(arguments, token):
            self.sessions.append((arguments, token))
            return 0

        options = dict(repo="SlicerKit", job="core", ref="main", session=session, authorize=lambda: None,
                       installed=lambda: [], free_gb=lambda: 60, out=self.out)
        options.update(kwargs)
        return mac_runner.start(github, **options)

    def test_one_job_on_a_one_time_label(self):
        github = FakeGitHub()
        self.assertEqual(self.start(github), 0)
        body = next(b for m, p, b in github.calls if p.endswith("/dispatches"))
        self.assertEqual(body["ref"], "main")
        label = body["inputs"].pop("runner")
        self.assertRegex(label, r"^forge-mac-[0-9a-f]{32}$")
        self.assertEqual({k for k, v in body["inputs"].items() if v == "true"}, {"core"})
        self.assertEqual(self.sessions, [(["h3ckman/SlicerKit", "4242", label], "SECRET-TOKEN")])

    def test_each_start_has_a_new_label(self):
        labels = set()
        for _ in range(3):
            self.start(FakeGitHub())
            labels.add(self.sessions[0][0][2])
        self.assertEqual(len(labels), 3)

    def test_the_token_is_never_printed_or_an_argument(self):
        self.start(FakeGitHub())
        self.assertNotIn("SECRET-TOKEN", self.out.getvalue())
        self.assertNotIn("SECRET-TOKEN", " ".join(self.sessions[0][0]))

    def test_a_failed_job_is_a_failure(self):
        github = FakeGitHub()
        real = github.__call__
        failed = lambda m, p, b=None: {"status": "completed", "conclusion": "failure"} if p.endswith("/runs/4242") else real(m, p, b)
        self.assertEqual(self.start(failed), 1)

    def refused(self, github, **kwargs):
        with self.assertRaises(mac_runner.Refused) as caught:
            self.start(github, **kwargs)
        self.assertEqual(getattr(github, "writes", list)(), [], "nothing may be started after a refusal")
        self.assertEqual(self.sessions, [])
        return str(caught.exception)

    def test_refusals_change_nothing(self):
        self.assertIn("forge-ios", self.refused(FakeGitHub(), repo="forge-ios"))
        self.assertIn("deploy", self.refused(FakeGitHub(), job="deploy"))
        self.assertIn("20 GB", self.refused(FakeGitHub(), free_gb=lambda: 19))
        self.assertIn("setup.sh", self.refused(FakeGitHub(), installed=lambda: ["gate.sh"]))
        self.refused(FakeGitHub(files={"apple.yml": GOOD, "ci.yml": CI.replace("ubuntu-latest", "self-hosted")}))

    def test_refuses_a_ref_that_is_not_a_plain_branch(self):
        for ref in ("refs/pull/7/head", "pull/7/head", "a b", "../main", "", "-x"):
            self.refused(FakeGitHub(), ref=ref)

    def test_refuses_when_a_runner_is_already_registered(self):
        self.refused(FakeGitHub(runners=[{"id": 1, "name": "forge-mac-aa", "status": "online"}]))

    def test_refuses_when_a_variable_names_this_mac(self):
        self.refused(FakeGitHub(variables=[{"name": "CORE_RUNNER", "value": "self-hosted"}]))

    def test_refuses_to_cancel_a_run_in_progress(self):
        # apple.yml cancels an older hand-started run on the same branch.
        message = self.refused(FakeGitHub(runs=[{"id": 9, "status": "in_progress", "html_url": "https://x/9"}]))
        self.assertIn("https://x/9", message)

    def test_a_failed_session_says_how_to_cancel_the_waiting_run(self):
        github = FakeGitHub(runners=[])
        self.start(github, session=lambda arguments, token: 1)
        self.assertIn("gh run cancel 4242 --repo h3ckman/SlicerKit", self.out.getvalue())


class Stop(unittest.TestCase):
    def test_removes_only_our_runners(self):
        github = FakeGitHub(runners=[{"id": 1, "name": "forge-mac-aa", "status": "online"}, {"id": 2, "name": "other", "status": "online"}])
        ended = []
        mac_runner.stop(github, "SlicerKit", end_session=lambda: ended.append(1), out=io.StringIO())
        self.assertEqual([r["id"] for r in github.runners], [2])
        self.assertEqual(ended, [1])


GATE_VARS = {"FORGE_RUN_ID": "4242", "FORGE_REPOSITORY": "h3ckman/SlicerKit"}
JOB = {"GITHUB_RUN_ID": "4242", "GITHUB_REPOSITORY": "h3ckman/SlicerKit", "GITHUB_EVENT_NAME": "workflow_dispatch"}


class Gate(unittest.TestCase):
    """The gate runs before a job's first step. GitHub's runner still runs `if: always()` steps after
    a gate that only fails, so a refusal has to end the worker, the gate's parent."""

    def worker(self, **changes):
        """A stand-in worker: it runs the gate, then a step, whatever the gate returned."""
        folder = Path(tempfile.mkdtemp())
        env = {"PATH": "/usr/bin:/bin", "FORGE_GATE_OPEN": str(folder / "open"), **GATE_VARS, **JOB}
        for key, value in changes.items():
            env.pop(key) if value is None else env.update({key: value})
        step = folder / "step-ran"
        result = subprocess.run(["/bin/bash", "-c", f'/bin/bash "{HERE}/gate.sh"; touch "{step}"'],
                                env=env, capture_output=True, text=True, timeout=20)
        return result.returncode, step.exists(), (folder / "open").exists()

    def test_our_run_passes(self):
        self.assertEqual(self.worker(), (0, True, True))

    def test_everything_else_ends_the_worker_before_a_step(self):
        for changes in ({"GITHUB_EVENT_NAME": "pull_request"}, {"GITHUB_EVENT_NAME": "pull_request_target"},
                        {"GITHUB_EVENT_NAME": "push"}, {"GITHUB_RUN_ID": "4243"}, {"GITHUB_REPOSITORY": "stranger/SlicerKit"},
                        {"GITHUB_RUN_ID": None}, {"FORGE_RUN_ID": None}, {"FORGE_RUN_ID": "", "GITHUB_RUN_ID": ""}):
            code, step_ran, opened = self.worker(**changes)
            self.assertFalse(step_ran, changes)
            self.assertFalse(opened, changes)
            self.assertEqual(code, -9, changes)


class OneJob(unittest.TestCase):
    """one-job.sh registers a throwaway copy of GitHub's runner, runs it once and gives up when idle."""

    def run_session(self, run_sh, idle="20"):
        folder = Path(tempfile.mkdtemp())
        archive = folder / "runner.tar.gz"
        config = '#!/bin/bash\nprintf "%s\\n" "$@" > "$HOME/config-arguments"\nprintf "%s" "$ACTIONS_RUNNER_INPUT_TOKEN" > "$HOME/config-token"\n'
        with tarfile.open(archive, "w:gz") as tar:
            for name, text in (("config.sh", config), ("run.sh", "#!/bin/bash\n" + run_sh)):
                info = tarfile.TarInfo(name)
                info.mode, info.size = 0o755, len(text)
                tar.addfile(info, io.BytesIO(text.encode()))
        home = folder / "home"
        home.mkdir()
        started = time.monotonic()
        result = subprocess.run(["/bin/bash", str(HERE / "one-job.sh"), str(archive), str(HERE / "gate.sh"),
                                 "h3ckman/SlicerKit", "4242", "forge-mac-aa"], input="SECRET-TOKEN\n", text=True,
                                capture_output=True, timeout=60,
                                env={"PATH": "/usr/bin:/bin", "HOME": str(home), "FORGE_IDLE_SECONDS": idle})
        return result, home, time.monotonic() - started

    def test_registration(self):
        result, home, _ = self.run_session('env > "$HOME/run-environment"; touch "$FORGE_GATE_OPEN"\n')
        self.assertEqual(result.returncode, 0, result.stderr)
        arguments = (home / "config-arguments").read_text().split("\n")
        for flag in ("--ephemeral", "--no-default-labels", "--disableupdate", "--unattended"):
            self.assertIn(flag, arguments)
        self.assertEqual(arguments[arguments.index("--labels") + 1], "forge-mac-aa")
        self.assertEqual(arguments[arguments.index("--url") + 1], "https://github.com/h3ckman/SlicerKit")
        self.assertEqual((home / "config-token").read_text(), "SECRET-TOKEN")
        environment = (home / "run-environment").read_text()
        self.assertIn(f"ACTIONS_RUNNER_HOOK_JOB_STARTED={HERE}/gate.sh", environment)
        self.assertIn("FORGE_RUN_ID=4242", environment)
        for text in (environment, "\n".join(arguments), result.stdout, result.stderr):
            self.assertNotIn("SECRET-TOKEN", text)

    def test_an_idle_runner_gives_up(self):
        result, _, seconds = self.run_session("sleep 50\n", idle="1")
        self.assertNotEqual(result.returncode, 0)
        self.assertLess(seconds, 30)


class Config(unittest.TestCase):
    def test_the_runner_is_pinned_and_jobs_name_their_workflow(self):
        config = json.loads((HERE / "config.json").read_text())
        self.assertRegex(config["runner"]["sha256"], r"^[0-9a-f]{64}$")
        self.assertIn(f"/v{config['runner']['version']}/", config["runner"]["url"])
        self.assertNotIn("forge-ios", config["repos"])   # its pull request job reads a runner variable
        for repo in config["repos"].values():
            for inputs in repo["jobs"].values():
                self.assertNotIn("runner", inputs)


if __name__ == "__main__":
    unittest.main()
