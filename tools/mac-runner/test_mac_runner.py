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

    def test_only_known_runs_on_values_pass(self):
        for value in ("${{ inputs['runner'] }}", "${{ github.head_ref }}", "", "\n      group: macs", "\n      - ubuntu-latest",
                      "*mac", "&mac ubuntu-latest", "[ubuntu-latest]", "${{ matrix.os }}", "${{ vars.OTHER || 'xcode-27' }}",
                      "ubuntu-latest-mine", "windows"):
            self.assertTrue(self.problems(apple=GOOD, ci=CI.replace("ubuntu-latest", value)), value)
        for value in ("ubuntu-24.04", "xcode-27", "macos-26", "'ubuntu-latest'", "ubuntu-latest  # Linux"):
            self.assertEqual(self.problems(apple=GOOD, ci=CI.replace("ubuntu-latest", value)), [], value)

    def test_a_job_whose_runner_cannot_be_read(self):
        for bad in (CI.replace("runs-on", '"runs-on"'), CI.replace("runs-on", '"runs\\x2don"'),
                    "on: push\njobs: {linux: {runs-on: self}}\n", CI + "  other: {runs-on: x}\n", CI + "    <<: *job\n",
                    CI.replace("jobs:", '"jobs":'), CI + "jobs:\n  again:\n    runs-on: ubuntu-latest\n",
                    CI + "    runs-on: ubuntu-latest\n", CI + "  'odd':\n    runs-on: x\n"):
            self.assertTrue(self.problems(apple=GOOD, ci=bad), bad)

    def test_the_mac_workflow_triggers_in_any_other_shape(self):
        head = GOOD[GOOD.index("on:"):GOOD.index("jobs:")]
        for on in ('"on":\n' + head[4:], "on: {workflow_dispatch: {}, workflow_call: {inputs: {runner: {type: string}}}}\n",
                   head + "'on':\n  pull_request:\n", head.replace("  workflow_call:", "  'workflow_call':"),
                   head.replace("  workflow_call:\n    inputs:\n", "  workflow_call:\n    inputs:\n      'runner': {type: string}\n"),
                   head.replace("  workflow_call:\n    inputs:\n", "  workflow_call:\n    inputs:\n      \"run\\x6eer\": {type: string}\n"),
                   head + "  schedule:\n    - cron: '1 1 * * 1'\n"):
            self.assertTrue(self.problems(apple=GOOD.replace(head, on), ci=CI), on)

    def test_every_variable_is_read(self):
        many = [{"name": f"V{n}", "value": "x"} for n in range(35)] + [{"name": "LAST", "value": "self-hosted"}]
        self.assertTrue(any("LAST" in p for p in mac_runner.check(FakeGitHub(variables=many), "SlicerKit", "main")[0]))

    def test_the_core_runner_variable_must_be_a_github_runner(self):
        odd = [{"name": "CORE_RUNNER", "value": "my-mac"}]
        self.assertTrue(mac_runner.check(FakeGitHub(variables=odd), "SlicerKit", "main")[0])
        fine = [{"name": "CORE_RUNNER", "value": "macos-26"}]
        self.assertEqual(mac_runner.check(FakeGitHub(variables=fine), "SlicerKit", "main")[0], [])

    def test_it_names_the_workflows_it_did_not_read(self):
        called = CI + "  note:\n    uses: h3ckman/forge/.github/workflows/release-note.yml@kit-v1\n"
        problems, unread = mac_runner.check(FakeGitHub(files={"apple.yml": GOOD, "ci.yml": called}), "SlicerKit", "main")
        self.assertEqual((problems, unread), ([], ["h3ckman/forge/.github/workflows/release-note.yml@kit-v1"]))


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
            query = dict(pair.split("=") for pair in path.split("?")[1].split("&"))
            size = min(int(query.get("per_page", 10)), 30)   # GitHub's own limit for variables
            page = int(query.get("page", 1))
            return {"total_count": len(self.variables), "variables": self.variables[(page - 1) * size:page * size]}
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
        self.assertEqual(self.sessions, [(["--check"], ""), (["h3ckman/SlicerKit", "4242", label], "SECRET-TOKEN")])

    def test_each_start_has_a_new_label(self):
        labels = set()
        for _ in range(3):
            self.start(FakeGitHub())
            labels.add(self.sessions[1][0][2])
        self.assertEqual(len(labels), 3)

    def test_the_token_is_never_printed_or_an_argument(self):
        self.start(FakeGitHub())
        self.assertNotIn("SECRET-TOKEN", self.out.getvalue())
        self.assertNotIn("SECRET-TOKEN", " ".join(self.sessions[1][0]))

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
        self.start(github, session=lambda arguments, token: 0 if arguments == ["--check"] else 1)
        self.assertIn("gh run cancel 4242 --repo h3ckman/SlicerKit", self.out.getvalue())

    def test_failed_checks_on_this_mac_start_nothing(self):
        github = FakeGitHub()
        with self.assertRaises(mac_runner.Refused):
            self.start(github, session=lambda arguments, token: 1)
        self.assertEqual(github.writes(), [])

    def test_a_registration_that_cannot_be_removed_is_said_out_loud(self):
        github = FakeGitHub()
        gone = []

        def offline(method, path, body=None):
            if gone and "/actions/runners" in path:
                raise mac_runner.Refused("no network")
            return github(method, path, body)

        def session(arguments, token):
            if arguments != ["--check"]:
                gone.append(1)
            return 0

        self.assertEqual(self.start(offline, session=session), 1)
        self.assertIn("still be registered", self.out.getvalue())
        self.assertIn("mac_runner.py stop SlicerKit", self.out.getvalue())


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

    def run_session(self, run_sh, idle="20", owner=None, nscurl_seconds="10", repository="h3ckman/SlicerKit", **fakes):
        folder = Path(tempfile.mkdtemp())
        tools = folder / "tools"
        tools.mkdir()
        for name, text in {**self.TOOLS, **fakes}.items():
            (tools / name).write_text(f"#!/bin/bash\n{text}\n")
            (tools / name).chmod(0o755)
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
                                 "/dev/stdin", str(folder / "status"), str(owner or folder / "nobody"), repository,
                                 "4242", "forge-mac-aa", "127.0.0.1:4567", "192.168.0.9:4567"], input="SECRET-TOKEN\n", text=True,
                                capture_output=True, timeout=60,
                                env={"PATH": f"{tools}:/usr/bin:/bin", "HOME": str(home), "FORGE_IDLE_SECONDS": idle, "FORGE_TRY_SECONDS": nscurl_seconds})
        self.status, self.stderr = (folder / "status").read_text().strip(), result.stderr
        return result, home, time.monotonic() - started

    TOOLS = {"launchctl": "echo System", "pbpaste": "exit 1", "nc": 'case "$*" in *github.com*) exit 0;; *) exit 1;; esac',
             "nscurl": 'echo "$*" >> "$HOME/nscurl"; case "$*" in *--background*) exit 1;; *github.com*) echo "User-agent: *";; *) exit 1;; esac'}

    def test_tries_the_blocked_addresses_with_nscurl_both_ways(self):
        result, home, _ = self.run_session('touch "$FORGE_GATE_OPEN"\n')
        self.assertEqual(result.returncode, 0, result.stderr)
        tries = [line for line in (home / "nscurl").read_text().splitlines() if "github.com" not in line]
        for address in ("127.0.0.1:4567", "192.168.0.9:4567"):
            ways = {"--background" in line for line in tries if address in line}
            self.assertEqual(ways, {True, False}, address)

    def test_refuses_when_nscurl_reaches_nothing_so_its_tries_prove_nothing(self):
        self.refuses(nscurl="exit 1")

    def test_background_downloads_are_a_note_not_a_refusal(self):
        for repository in ("check", "h3ckman/SlicerKit"):
            result, home, _ = self.run_session('touch "$FORGE_GATE_OPEN"\n', repository=repository,
                                               nscurl='case "$*" in *github.com*) echo "User-agent: *";; *) exit 1;; esac')
            self.assertEqual((result.returncode, self.status), (0, "0"), result.stderr)
            self.assertIn("one-job: note: macOS carries background downloads", result.stderr)
            self.assertIn("after the job", result.stderr)
            self.assertIn("https://github.com/h3ckman/forge/issues/376", result.stderr)
            self.assertNotIn("refused", result.stderr)
            self.assertEqual((home / "config-arguments").exists(), repository != "check")

    def test_says_so_when_the_background_try_proves_nothing(self):
        result, _, _ = self.run_session('touch "$FORGE_GATE_OPEN"\n',
                                        nscurl='case "$*" in *--background*) exit 1;; *github.com*) echo "User-agent: *";; esac')
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("proves nothing", result.stderr)
        self.assertIn("not tested", result.stderr)

    def test_a_try_that_hangs_is_ended(self):
        result, _, seconds = self.run_session('touch "$FORGE_GATE_OPEN"\n', nscurl_seconds="1",
                                              nscurl='case "$*" in *--background*|*127.0.0.1*) exec sleep 40;; *github.com*) echo "User-agent: *";; esac')
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertLess(seconds, 30)

    def refuses(self, **options):
        result, home, _ = self.run_session("exit 0\n", **options)
        self.assertNotEqual(result.returncode, 0)
        self.assertEqual(self.status, str(result.returncode))
        self.assertFalse((home / "config-arguments").exists(), "nothing may be registered")

    def test_refuses_the_owners_login_session(self):
        self.refuses(launchctl="echo Aqua")
        self.refuses(launchctl="exit 1")

    def test_refuses_when_it_can_read_the_clipboard(self):
        self.refuses(pbpaste="echo copied")

    def test_refuses_when_a_blocked_address_answers(self):
        self.refuses(nc="exit 0")
        self.refuses(nc='case "$*" in *github.com*|*192.168.0.9*) exit 0;; *) exit 1;; esac')

    def test_refuses_when_nothing_answers_so_the_probe_proves_nothing(self):
        self.refuses(nc="exit 1")

    def test_refuses_when_it_can_enter_the_owners_home(self):
        self.refuses(owner=Path(tempfile.mkdtemp()))

    def test_a_check_lists_every_failure_and_registers_nothing(self):
        result, home, _ = self.run_session("exit 0\n", repository="check", owner=Path(tempfile.mkdtemp()), launchctl="echo Aqua",
                                           pbpaste="echo copied", nc="exit 0", nscurl='echo "User-agent: *"')
        self.assertNotEqual(result.returncode, 0)
        for failure in ("read or enter", "Aqua", "clipboard", "127.0.0.1:4567", "192.168.0.9:4567", "after the job"):
            self.assertIn(failure, result.stderr)
        self.assertFalse((home / "config-arguments").exists())
        result, _, _ = self.run_session("exit 0\n", repository="check", launchctl="exit 1", nc="exit 1", nscurl="exit 1")
        self.assertNotEqual(result.returncode, 0)
        for failure in ("which session", "can't be reached", "nscurl can't fetch"):
            self.assertIn(failure, result.stderr)
        self.assertNotIn("didn't carry", result.stderr)   # nscurl reached nothing, so that says nothing

    def test_a_check_passes_without_a_token(self):
        result, home, _ = self.run_session("exit 0\n", repository="check")
        self.assertEqual((result.returncode, self.status), (0, "0"), result.stderr)
        self.assertFalse((home / "config-arguments").exists())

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


RULES = """\
block return out quick inet proto tcp from any to <forge_blocked> user = 471
block return out quick inet proto tcp from any to <forge_blocked> user = 242
block return out quick inet proto udp from any to <forge_blocked> user = 471
block return out quick inet proto udp from any to <forge_blocked> user = 242
block return out quick inet6 proto tcp from any to <forge_blocked> user = 242
block return out quick inet6 proto udp from any to <forge_blocked> user = 242
block return out quick inet6 proto tcp all user = 471
block return out quick inet6 proto udp all user = 471"""


class Session(unittest.TestCase):
    """session.sh's functions, with macOS's tools replaced: the real ones need root."""

    def bash(self, script, **env):
        folder = Path(tempfile.mkdtemp())
        (folder / "run").mkdir()
        (folder / "home").mkdir()
        setup = f"""source "{HERE}/session.sh"
run="{folder}/run"; home="{folder}/home"; shared=("{folder}/shared"); mkdir "{folder}/shared"
sleep() {{ :; }}; launchctl() {{ :; }}; crontab() {{ return 1; }}; pkill() {{ :; }}; pgrep() {{ return 1; }}
"""
        result = subprocess.run(["/bin/bash", "-c", setup + script], capture_output=True, text=True, timeout=30,
                                env={"PATH": "/usr/bin:/bin", "FOLDER": str(folder), "RULES": RULES, **env})
        return result

    PF = """pfctl() { echo "$*" >> "$FOLDER/pf"; case "$*" in
      "-s info") echo "Status: ${STATUS:-Enabled} for 0 days";;
      "-s rules") echo "${MAIN-anchor \\"com.apple/*\\" all}";;
      "-a com.apple/forge-mac-runner -s rules") [ ! -e "$FOLDER/off" ] && echo "$RULES"; return 0;;
      "-E") echo "Token : 777" >&2;;
      *"-T test"*) [ -z "${HOLE:-}" ];;
      *"-F rules"*) touch "$FOLDER/off";;
    esac; }
"""

    def test_the_block_is_active(self):
        self.assertEqual(self.bash(self.PF + "firewall_active").returncode, 0)

    def test_the_order_of_the_rules_does_not_matter(self):
        # They all only block, and pfctl orders them its own way.
        self.assertEqual(self.bash(self.PF + "firewall_active", RULES="\n".join(sorted(RULES.split("\n")))).returncode, 0)

    def test_the_block_is_not_active(self):
        for env in ({"STATUS": "Disabled"}, {"MAIN": ""}, {"RULES": ""}, {"RULES": RULES.split("\n")[0]}, {"HOLE": "1"},
                    {"RULES": RULES.replace("471", "472")},
                    {"RULES": "\n".join(rule for rule in RULES.split("\n") if "242" not in rule)},
                    {"RULES": RULES + "\npass out quick all user = 242"}):
            self.assertNotEqual(self.bash(self.PF + "firewall_active", **env).returncode, 0, env)

    def test_the_block_is_taken_away_and_nothing_else(self):
        result = self.bash(self.PF + 'firewall_on && firewall_off; code=$?; cat "$FOLDER/pf"; exit $code')
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("-X 777", result.stdout)
        for line in result.stdout.splitlines():
            if "-F" in line or "-f" in line:
                self.assertTrue(line.startswith("-a com.apple/forge-mac-runner "), line)
            self.assertNotEqual(line, "-d")

    def test_kills_until_nothing_is_left(self):
        count = 'pgrep() { n=$(cat "$FOLDER/n" 2>/dev/null || echo 0); [ "$n" -lt 5 ] && echo 99; }\n' \
                'pkill() { case "$*" in *KILL*-u*) n=$(cat "$FOLDER/n" 2>/dev/null || echo 0); echo $((n + 1)) > "$FOLDER/n";; esac; }\n'
        self.assertEqual(self.bash(count + "end_processes").returncode, 0)
        self.assertNotEqual(self.bash("pgrep() { echo 99; }; end_processes").returncode, 0)

    def test_the_block_stays_while_a_process_is_left(self):
        result = self.bash(self.PF + 'firewall_on; pgrep() { echo 99; }; shutdown; code=$?; [ -e "$FOLDER/off" ] && echo LIFTED; [ -d "$run" ] && echo LOCKED; exit $code')
        self.assertNotEqual(result.returncode, 0)
        self.assertNotIn("LIFTED", result.stdout)
        self.assertIn("LOCKED", result.stdout)   # so the next start refuses

    def test_a_check_deletes_nothing_while_a_process_is_left(self):
        script = 'uid=$(id -u); checking=1; touch "$home/x" "${shared[0]}/x"; %s; clear_before; ls "$home" "${shared[0]}"; echo "failures:$failures"'
        result = self.bash(script % "pgrep() { echo 99; }")
        self.assertEqual(result.stdout.split().count("x"), 2, result.stderr)
        self.assertIn("failures:1", result.stdout)
        result = self.bash(script % ":")
        self.assertEqual(result.stdout.split().count("x"), 0, result.stderr)

    def test_a_job_that_worked_still_shows_the_checks_notes(self):
        log = 'shutdown() { return 0; }; printf "one-job: note: NOTED\\nother output\\n" > "$run/log"; true; finish'
        result = self.bash(log)
        self.assertEqual(result.returncode, 0)
        self.assertIn("NOTED", result.stderr)
        self.assertNotIn("other output", result.stderr)

    def test_removes_the_accounts_files_and_no_one_elses(self):
        script = 'uid=$(id -u); touch "${shared[0]}/mine" "$home/x"; remove_files; ls "${shared[0]}" "$home"; leftovers'
        self.assertNotIn("mine", self.bash(script).stdout)
        other = 'uid=471; touch "${shared[0]}/theirs"; remove_files; ls "${shared[0]}"; leftovers'
        self.assertEqual(self.bash(other).stdout.split(), ["theirs"])

    def test_leftovers_are_named(self):
        self.assertIn("left-behind", self.bash('uid=$(id -u); touch "${shared[0]}/left-behind"; leftovers').stdout)

    # What find says about a folder that macOS keeps even from root.
    CLOSED = 'mkdir -m "${MODE:-700}" "${shared[0]}/closed"; find() { [ "$1" = "${shared[0]}" ] || return 0; echo "find: ${shared[0]}/closed: ${SAYS:-Operation not permitted}" >&2; return 1; }\n'

    # macOS's three answers: described, refused, or some other error.
    STAT = """stat() { case "$*" in
      *refused*) echo "stat: x: stat: Operation not permitted" >&2; return 1;;
      *denied*) echo "stat: x: stat: Permission denied" >&2; return 1;;
      *"%u %Lp"*) echo "0 ${MODE:-700}";; */own*) echo "$uid";; *) echo 0;; esac; }
"""

    def closed(self, name, **env):
        find = f'find() {{ [ "$1" = "${{shared[0]}}" ] || return 0; echo "find: ${{shared[0]}}/{name}: Operation not permitted" >&2; return 1; }}\n'
        return self.bash("uid=471\n" + self.STAT + find + "leftovers 2>&1", **env).stdout

    def test_a_folder_macos_keeps_from_everyone_is_not_a_leftover(self):
        self.assertEqual(self.closed("theirs"), "")
        self.assertEqual(self.closed("refused"), "")
        gone = self.CLOSED + 'rmdir "${shared[0]}/closed"; leftovers 2>&1'
        self.assertEqual(self.bash("uid=471\n" + gone, SAYS="No such file or directory").stdout, "")

    def test_a_folder_that_cannot_be_described_for_another_reason_is_a_leftover(self):
        self.assertIn("denied", self.closed("denied"))
        self.assertIn("theirs", self.closed("theirs", MODE="722"))
        self.assertIn("own", self.closed("own/refused"))   # its parent is the account's

    @unittest.skipUnless(sys.platform == "darwin", "macOS's own stat")
    def test_macos_own_stat_gives_those_answers(self):
        self.assertEqual(self.bash("uid=471\n" + self.CLOSED + "leftovers 2>&1").stdout, "")
        self.assertIn("no", self.bash('refused "$FOLDER/missing" || echo no; refused "$FOLDER" || echo no').stdout)

    # The temporary folder macOS makes for an account, which even root may not be able to delete.
    OWN = """uid=$(id -u); folders="${shared[0]}"; own="$folders/zz/own"; mkdir -p "$own"/{0,C,T,X}
xattr() { echo "${TAG-folders}"; }
find() { command find "$@" | grep -v -e refused -e theirs -e denied -e '/zz$' | grep -v -x -F "$folders"
  [ "$1" = "$folders" ] || return 0
  for item in "$own"/*/refused "$own"/*/denied; do [ ! -e "$item" ] || echo "find: $item: Operation not permitted" >&2; done; }
""" + STAT

    def own(self, script="", **env):
        left = self.bash(self.OWN + script + "\nleftovers 2>&1", **env).stdout
        return left, self.bash(self.OWN + script + "\nkept 2>&1", **env).stdout

    def test_an_accounts_empty_temporary_folder_may_stay(self):
        left, kept = self.own()
        self.assertEqual(left, "")
        self.assertIn("/zz/own", kept)

    def test_folders_macos_protects_in_it_may_stay_and_are_named(self):
        left, kept = self.own('touch "$own/0/refused" "$own/C/refused"')
        self.assertEqual(left, "")
        self.assertIn("/own/0/refused", kept)
        self.assertIn("/own/C/refused", kept)

    def test_anything_else_in_it_is_a_leftover(self):
        for script in ('touch "$own/C/x"', 'touch "$own/T/x"', 'mkdir "$own/Y"', 'touch "$own/T/refused"', 'touch "$own/C/denied"',
                       'touch "$own/C/theirs"', 'touch "$own/refused"', 'rmdir "$own/0"; ln -s /tmp "$own/0"', 'mkdir "$own/C/.hidden"'):
            left, _ = self.own(script)
            self.assertIn("/zz/own", left, script)
        self.assertIn("/zz/own", self.own(TAG="")[0])

    def test_a_failed_delete_says_why(self):
        script = 'find() { case "$*" in *-delete*) echo "find: -delete: rmdir($own): Operation not permitted" >&2;; *) command find "$@";; esac; }; remove_files'
        self.assertIn("rmdir", self.own(script)[1])

    def test_a_search_that_fails_without_a_word_is_a_leftover(self):
        self.assertNotEqual(self.bash("find() { return 1; }; leftovers 2>&1").stdout, "")

    def test_only_status_1_from_pgrep_means_no_process(self):
        broken = "pgrep() { return 3; }; "
        self.assertNotEqual(self.bash(broken + "end_processes").returncode, 0)
        self.assertIn("process", self.bash(broken + "leftovers 2>&1").stdout)
        result = self.bash(self.PF + "firewall_on; " + broken + 'shutdown; [ -e "$FOLDER/off" ] && echo LIFTED')
        self.assertNotIn("LIFTED", result.stdout)

    def test_a_check_goes_on_past_a_failure_and_still_fails(self):
        fakes = "shutdown() { return 0; }; "
        result = self.bash(fakes + 'checking=1; problem "one"; problem "two"; true; finish')
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("one", result.stderr)
        self.assertIn("two", result.stderr)
        result = self.bash(fakes + 'problem "one"; echo WENT-ON')
        self.assertNotEqual(result.returncode, 0)
        self.assertNotIn("WENT-ON", result.stdout)

    def test_a_check_waits_for_the_rest_after_a_request_got_through_or_the_block_went(self):
        late = """n=0; launchctl() { n=$((n + 1)); echo "pid = 5"; [ "$n" -lt 3 ] || { touch "$FOLDER/last"; echo 0 > "$run/status"; }; }
shutdown() { return 0; }; bootstrap_job() { :; }; checking=1; """
        for trouble, says in (('firewall_active() { return 0; }; echo GET > "$run/hits"', "past the network block"),
                              ("firewall_active() { return 1; }", "block")):
            result = self.bash(late + trouble + '; watch_job; [ -e "$FOLDER/last" ] && echo LAST >&2; finish')
            self.assertNotEqual(result.returncode, 0)
            self.assertIn("LAST", result.stderr)
            self.assertEqual(result.stderr.count(says), 1, result.stderr)

    def test_a_closed_folder_the_account_could_have_used_is_a_leftover(self):
        self.assertIn("closed", self.bash("uid=$(id -u)\n" + self.CLOSED + "leftovers 2>&1").stdout)
        self.assertIn("closed", self.bash("uid=471\n" + self.CLOSED + "leftovers 2>&1", MODE="777").stdout)

    def test_any_other_error_while_looking_is_a_leftover(self):
        self.assertIn("Input/output error", self.bash("uid=471\n" + self.CLOSED + "leftovers 2>&1", SAYS="Input/output error").stdout)
        self.assertIn("No such file", self.bash("uid=471\n" + self.CLOSED + "leftovers 2>&1", SAYS="No such file or directory").stdout)

    def test_clears_the_mark_macos_puts_on_an_accounts_temporary_folder(self):
        result = self.bash('find() { echo "$*" >> "$FOLDER/find"; }; remove_files; cat "$FOLDER/find"')
        self.assertIn("chflags -h nouchg,nosunlnk", result.stdout)

    def job(self, launchctl, **env):
        script = self.PF + "firewall_on; bootstrap_job() { :; }; launchctl() { " + launchctl + "; }; watch_job"
        return self.bash(script, **env)

    def test_a_job_has_a_hard_time_limit(self):
        result = self.job('echo "pid = 5"; SECONDS=$((SECONDS + 600))')
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("time limit", result.stderr)

    def test_a_job_ends_when_the_block_is_gone(self):
        result = self.job('echo "pid = 5"; touch "$FOLDER/off"')
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("block", result.stderr)

    def test_a_request_that_got_past_the_block_ends_everything(self):
        result = self.job('echo "pid = 5"; echo GET > "$run/hits"')
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("past the network block", result.stderr)
        result = self.job('echo GET > "$run/hits"; echo 0 > "$run/status"')
        self.assertNotEqual(result.returncode, 0)

    TOKEN = 'mkfifo "$run/token"; token=SECRET; bootstrap_job; '

    def test_no_token_after_a_request_got_past_the_block(self):
        self.assertIn("got:SECRET", self.bash(self.TOKEN + 'echo "got:$(cat "$run/token")"').stdout)
        self.assertIn("got:\n", self.bash(self.TOKEN + 'echo GET > "$run/hits"; echo "got:$(cat "$run/token")"').stdout)

    def test_finishing_ends_the_process_that_holds_the_token(self):
        result = self.bash(self.TOKEN + 'echo "writer:$writer"; shutdown() { kill -0 "$writer" 2>/dev/null && echo ALIVE; return 0; }; finish')
        self.assertRegex(result.stdout, r"writer:\d+")
        self.assertNotIn("ALIVE", result.stdout)

    def test_a_listener_has_to_record_before_it_counts(self):
        fakes = 'route() { echo "interface: en0"; }; ipconfig() { echo 192.168.0.9; }; close() { close_listeners; }\n'
        records = 'nc() { case "$*" in *"-l "*) :;; *-z*) return 0;; *) cat >> "$run/hits";; esac; }\n'
        good = self.bash(fakes + records + 'probes; echo "code:$?"; [ -s "$run/hits" ] && echo DIRTY')
        self.assertIn("code:0", good.stdout)
        self.assertNotIn("DIRTY", good.stdout)   # root's own tries don't count as hits
        for address in ("127.0.0.1", "::1", "192.168.0.9"):
            self.assertIn(address + ":47101", good.stdout)
        deaf = 'nc() { cat > /dev/null < /dev/null; }\n'
        result = self.bash(fakes + deaf + 'probes; echo "code:$?"')
        self.assertNotIn("code:0", result.stdout)
        for address in ("127.0.0.1", "::1", "192.168.0.9"):   # each one is named
            self.assertIn(address, result.stderr)

    def test_a_block_that_stays_says_what_clears_it(self):
        result = self.bash("firewall_off() { return 1; }; shutdown")
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("restart the Mac", result.stderr)

    def test_a_job_result_is_its_status(self):
        self.assertEqual(self.job('echo 0 > "$run/status"').returncode, 0)
        self.assertEqual(self.job('echo 4 > "$run/status"').returncode, 4)
        self.assertNotEqual(self.job(":").returncode, 0)   # it never started

    def test_loading_waits_for_the_last_job_to_unload(self):
        fake = 'launchctl() { n=$(cat "$FOLDER/n" 2>/dev/null || echo 0); echo $((n + 1)) > "$FOLDER/n"; [ "$n" -ge "$BUSY" ]; }; token=; bootstrap_job'
        self.assertEqual(self.bash(fake, BUSY="3").returncode, 0)
        self.assertNotEqual(self.bash(fake, BUSY="99").returncode, 0)

    def test_the_job_is_a_system_one(self):
        import plistlib
        result = self.bash('job_plist /Users/someone a b "c d"')
        job = plistlib.loads(result.stdout.encode())
        self.assertEqual((job["UserName"], job["GroupName"], job["RunAtLoad"]), ("_forgerunner", "_forgerunner", True))
        self.assertNotIn("KeepAlive", job)
        self.assertEqual(job["ProgramArguments"][-3:], ["a", "b", "c d"])


class Remove(unittest.TestCase):
    """setup.sh --remove, with its steps replaced."""

    def remove(self, script, **env):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        fakes = """dscl() { case "$*" in *-delete*) return 1;; *-list*) :;; *) return 1;; esac; }; id() { return 0; }
rm() { echo "rm $*"; }; end_processes() { echo ended; }; remove_files() { return 1; }; firewall_off() { echo lifted; }
leftovers() { :; }; kept() { :; }; job_running() { return 1; }
"""
        return subprocess.run(["/bin/bash", "-c", f'source "{HERE}/setup.sh"; installed=/nonexistent/i; home=/nonexistent/h; run=/nonexistent/r\n' + fakes + script],
                              capture_output=True, text=True, timeout=20, env={"PATH": "/usr/bin:/bin", "FOLDER": folder.name, **env})

    def test_goes_on_past_a_failed_step_and_lists_what_is_left(self):
        result = self.remove('leftovers() { echo /Users/Shared/x; }; remove')
        self.assertNotEqual(result.returncode, 0)
        for step in ("ended", "lifted", "rm "):
            self.assertIn(step, result.stdout)
        self.assertIn("/Users/Shared/x", result.stderr)

    def test_says_to_stop_first(self):
        result = self.remove("job_running() { return 0; }; remove")
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("mac_runner.py stop", result.stderr)
        self.assertNotIn("rm ", result.stdout)

    ACCOUNT = """touch "$FOLDER/account"
dscl() { case "$*" in
  *-delete*/Users/*) [ -z "$DENIED" ] || { echo "<dscl_cmd> DS Error: -14120 (eDSPermissionError)" >&2; return 40; }; command rm "$FOLDER/account";;
  *-read*/Users/*) [ -e "$FOLDER/account" ] || { echo "<dscl_cmd> DS Error: -14136 (eDSRecordNotFound)" >&2; return 56; };;
  *-read*) echo "<dscl_cmd> DS Error: -14136 (eDSRecordNotFound)" >&2; return 56;; esac; }
"""

    def test_says_why_the_account_stays(self):
        result = self.remove(self.ACCOUNT + "remove", DENIED="1")
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("eDSPermissionError", result.stderr)
        self.assertIn("Allow", result.stderr)

    def test_a_deleted_account_is_gone_even_while_macos_remembers_it(self):
        result = self.remove(self.ACCOUNT + "remove", DENIED="")   # id still finds it
        self.assertEqual(result.returncode, 0, result.stderr)

    def test_what_macos_keeps_is_said_and_is_no_failure(self):
        result = self.remove(self.ACCOUNT + 'kept() { echo "macOS keeps /x"; }; remove', DENIED="")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("macOS keeps /x", result.stdout + result.stderr)

    def test_a_leftover_group_means_remove_first(self):
        group = 'dscl() { case "$*" in *-read*/Groups/*) return 0;; *) echo "DS Error: -14136 (eDSRecordNotFound)" >&2; return 56;; esac; }; '
        result = self.remove(group + "nothing_there")
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("--remove", result.stderr)

    def test_says_first_what_may_stay_on_the_mac(self):
        text = (HERE / "setup.sh").read_text()
        main = text[text.index("main() {"):]
        self.assertLess(main.index("/private/var/folders"), main.index("curl "))

    LOOKUP = """dscl() { echo "$*" >> "$FOLDER/dscl"; }; dscacheutil() { echo x >> "$FOLDER/n"; }; sleep() { :; }
id() { [ "$(wc -l < "$FOLDER/n")" -ge "$SLOW" ] || return 1; case "$1" in -u) echo 471;; *) echo _forgerunner;; esac; }
: > "$FOLDER/n"; make_account
"""

    def test_waits_until_macos_knows_the_account(self):
        self.assertEqual(self.remove(self.LOOKUP, SLOW="4").returncode, 0)
        result = self.remove(self.LOOKUP, SLOW="9999")
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("doesn't know", result.stderr)


class Config(unittest.TestCase):
    def test_the_block_covers_home_and_this_mac(self):
        rules = (HERE / "firewall.conf").read_text()
        for wanted in ("self", "127.0.0.0/8", "10.0.0.0/8", "172.16.0.0/12", "192.168.0.0/16", "169.254.0.0/16", "100.64.0.0/10", "inet6",
                       "self:network", "::1", "fc00::/7", "fe80::/10", "ff00::/8", "242"):
            self.assertIn(wanted, rules)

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
