# SPDX-License-Identifier: MPL-2.0
"""Tests for the optional Mac runner: python3 -m unittest discover -s tools/mac-runner

GitHub, Tart, this Mac and the clock are faked. gate.sh and guest.sh run for real, with stand-ins for
the network and GitHub's runner, so nothing is registered, downloaded, started or deleted.
"""
import contextlib, io, json, os, re, socket, subprocess, sys, tempfile, time, unittest, unittest.mock
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import mac_runner
import virtual_mac
from virtual_mac import Done, Failed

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


PASS = "SECRET-PASS"
PREPARED = "forge-mac-prepared-forge-ios"
COPY = re.compile(r"forge-mac-[0-9a-f]{32}")
IMAGE = mac_runner.IMAGE


class FakeGitHub:
    """Answers GitHub's API from a table, and records what was asked, in order."""

    def __init__(self, runs=(), runners=(), variables=(), files=None, conclusion="success", takes_job=True, busy=False, newest="2.339.1"):
        self.calls, self.runs, self.runners, self.variables = [], list(runs), list(runners), list(variables)
        self.files = files if files is not None else {"apple.yml": GOOD, "ci.yml": CI}
        self.conclusion, self.takes_job, self.busy, self.newest = conclusion, takes_job, busy, newest
        self.label, self.offline = None, False

    def __call__(self, method, path, body=None):
        self.calls.append((method, path, body))
        if self.offline:
            raise mac_runner.Refused("no network")
        if path.endswith("/dispatches"):
            return {"workflow_run_id": 4242, "html_url": "https://github.com/h3ckman/SlicerKit/actions/runs/4242"}
        if path.endswith("/generate-jitconfig"):
            self.label = body["name"]
            self.runners.append({"id": 77, "name": self.label, "status": "online"})
            return {"runner": {"id": 77, "name": self.label}, "encoded_jit_config": PASS}
        if path.endswith("/runs/4242/jobs?per_page=100"):
            return {"jobs": [{"runner_name": self.label if self.takes_job else ""}]}
        if "/git/ref/heads/" in path:
            return {"ref": "refs/heads/main", "object": {"sha": "c0ffee" + "0" * 34}}
        if "/actions/variables" in path:
            query = dict(pair.split("=") for pair in path.split("?")[1].split("&"))
            size = min(int(query.get("per_page", 10)), 30)   # GitHub's own limit for variables
            page = int(query.get("page", 1))
            return {"total_count": len(self.variables), "variables": self.variables[(page - 1) * size:page * size]}
        if method == "DELETE":
            if self.busy:
                raise mac_runner.Refused("the runner is running a job")
            self.runners = [r for r in self.runners if not path.endswith(f"/{r['id']}")]
            return None
        if "/actions/runners" in path:
            return {"runners": self.runners}
        if "/actions/workflows/" in path:
            return {"workflow_runs": self.runs}
        if path.endswith("/actions/runs/4242"):
            done = self.takes_job
            return {"status": "completed" if done else "queued", "conclusion": self.conclusion if done else None}
        if path == "repos/actions/runner/releases/latest":
            return {"tag_name": "v" + self.newest}
        if "/contents/.github/workflows?" in path:
            return [{"name": n, "path": f".github/workflows/{n}"} for n in self.files]
        if "/contents/.github/workflows/" in path:
            return {"content": mac_runner.base64.b64encode(self.files[path.split("/")[-1].split("?")[0]].encode()).decode()}
        raise AssertionError(f"unexpected call: {method} {path}")

    def writes(self):
        return [path.split("/")[-1] for method, path, _ in self.calls if method != "GET"]


class FakeClock:
    def __init__(self):
        self.time = 1000.0

    def now(self):
        return self.time

    def sleep(self, seconds):
        self.time += seconds


class FakeProcess:
    """A command that ends by itself after some time on the fake clock."""

    def __init__(self, clock, seconds):
        self.clock, self.ends, self.killed = clock, clock.now() + seconds, False

    def poll(self):
        return 0 if self.killed or self.clock.now() >= self.ends else None

    def kill(self):
        self.killed = True


class FakeTart:
    """Tart's commands on a table of copies. `hangs` names the commands (or the steps of guest.sh)
    that never answer, `fails` the ones that fail; `events` may change things as time passes."""

    def __init__(self, clock, copies=(IMAGE,), job_seconds=600, hangs=(), fails=(), stuck=False, frozen_at=None):
        self.clock, self.job_seconds, self.hangs, self.fails = clock, job_seconds, set(hangs), set(fails)
        self.stuck, self.frozen_at = stuck, frozen_at
        self.copies = {name: "stopped" for name in copies}
        self.calls, self.processes, self.on_call = [], {}, lambda arguments: None

    def step(self, arguments):
        if arguments[0] != "exec":
            return arguments[0]
        known = [a for a in arguments if a in ("ready", "lock-down", "in-english", "install", "network", "run", "alive", "prepare", "shut-down")]
        return known[0] if known else "upload"

    def call(self, *arguments, seconds, stdin=None):
        self.calls.append(arguments)
        self.on_call(arguments)
        step = self.step(arguments)
        if step == "ready" and "ready" in self.hangs or step in self.hangs or (
                step == "alive" and self.frozen_at is not None and self.clock.now() >= self.frozen_at):
            self.clock.sleep(seconds)
            return Done(None, "")
        if step in self.fails:
            return Done(1, f"{step} went wrong")
        name = arguments[-1]
        if step == "list":
            return Done(0, json.dumps([{"Name": n, "State": s} for n, s in self.copies.items()]))
        if step == "clone":
            self.copies[name] = "stopped"
        if step == "rename":
            self.copies[name] = self.copies.pop(arguments[1])
        if step == "stop" and self.copies.get(arguments[1]) == "running":
            self.copies[arguments[1]] = "stopped"
        if step == "shut-down":
            for n, process in self.processes.items():
                self.copies[n] = "stopped"
                process.kill()
        if step == "delete":
            process = self.processes.get(name)
            if name not in self.copies or self.stuck or (self.copies[name] == "running" and not process.killed):
                return Done(1, "can't delete")
            del self.copies[name]
        return Done(0, "")

    def start(self, *arguments, log, stdin=None, secret=None):
        self.calls.append(arguments)
        self.on_call(arguments)
        if arguments[0] == "run":
            process = FakeProcess(self.clock, 1e9)
            self.copies[arguments[-1]] = "running"
            self.processes[arguments[-1]] = process
            return process
        self.runner_input, self.runner_secret = stdin, secret
        return FakeProcess(self.clock, self.job_seconds)

    def of(self, command):
        return [c for c in self.calls if c[0] == command]

    def left(self):
        return [name for name in self.copies if COPY.fullmatch(name)]


class FakeMac:
    def __init__(self, tart, clock, problems=(), hits=0, home=("192.168.1.1|80",), locked=False, prepared=None):
        self.tart, self.clock, self.found, self.hits, self.home, self.locked = tart, clock, list(problems), hits, list(home), locked
        self.notes = dict(prepared or {})
        self.logs = Path(tempfile.mkdtemp())

    def problems(self):
        return self.found

    def home_addresses(self):
        return self.home

    def own_addresses(self):
        return ["192.168.1.20", "fe80::1"]

    @contextlib.contextmanager
    def listener(self):
        yield 5555, lambda: self.hits

    @contextlib.contextmanager
    def one_at_a_time(self):
        if self.locked:
            raise Failed("another run is going on this Mac")
        yield

    def runner_archive(self):
        return b"archive"

    def prepared(self, repo):
        return self.notes.get(repo)

    def note_prepared(self, repo, note):
        self.notes[repo] = note


class Case(unittest.TestCase):
    def setUp(self):
        self.clock, self.out = FakeClock(), io.StringIO()

    def mac(self, tart=None, **options):
        return FakeMac(tart or FakeTart(self.clock), self.clock, **options)

    def said(self):
        return self.out.getvalue()


class Start(Case):
    def start(self, github, mac=None, **options):
        self.used = mac or self.mac()
        return mac_runner.start(github, self.used, **{**dict(repo="SlicerKit", job="core", ref="main", out=self.out), **options})

    def after(self, code, github, mac, **options):
        """A start that came as far as a copy: how it ended, and that nothing is left of it."""
        self.assertEqual(self.start(github, mac, **options), code, self.said())
        self.assertEqual(mac.tart.left(), [])
        self.assertIn(IMAGE, mac.tart.copies)

    def test_one_job_on_a_one_time_label(self):
        github, mac = FakeGitHub(), self.mac()
        self.after(0, github, mac)
        body = next(b for m, p, b in github.calls if p.endswith("/dispatches"))
        self.assertEqual(body["ref"], "main")
        label = body["inputs"].pop("runner")
        self.assertRegex(label, r"^forge-mac-[0-9a-f]{32}$")
        self.assertEqual({k for k, v in body["inputs"].items() if v == "true"}, {"core"})
        asked = next(b for m, p, b in github.calls if p.endswith("/generate-jitconfig"))
        self.assertEqual((asked["name"], asked["labels"]), (label, [label]))
        self.assertEqual(mac.tart.of("clone"), [("clone", IMAGE, label)])
        self.assertIn("success", self.said())

    def test_the_copy_is_shut_in(self):
        mac = self.mac()
        self.start(FakeGitHub(), mac)
        run, = mac.tart.of("run")
        for option in ("--no-graphics", "--no-audio", "--no-clipboard", "--net-softnet-block=@host",
                       "--net-softnet-allow=out proto udp @host port 53,out proto tcp @host port 53"):
            self.assertIn(option, run)
        self.assertFalse([o for o in run if o.startswith(("--dir", "--disk", "--vnc", "--net-bridged"))])
        size, = mac.tart.of("set")
        self.assertEqual(size[2:], ("--cpu", "8", "--memory", "16384"))
        steps = [mac.tart.step(c) for c in mac.tart.calls]
        self.assertLess(steps.index("lock-down"), steps.index("network"))
        self.assertLess(steps.index("network"), steps.index("run", steps.index("network")))

    def test_each_start_has_a_new_label(self):
        labels = set()
        for _ in range(3):
            github = FakeGitHub()
            self.start(github)
            labels.add(github.label)
        self.assertEqual(len(labels), 3)

    def test_the_pass_is_never_printed_or_an_argument(self):
        mac = self.mac()
        self.start(FakeGitHub(), mac)
        self.assertNotIn(PASS, self.said())
        self.assertNotIn(PASS, repr(mac.tart.calls))
        self.assertEqual((mac.tart.runner_input, mac.tart.runner_secret), (PASS + "\n", PASS))

    def test_a_failed_job_is_a_failure(self):
        self.after(1, FakeGitHub(conclusion="failure"), self.mac())
        self.assertIn("failure", self.said())

    def refused(self, github, mac=None, **options):
        with self.assertRaises((mac_runner.Refused, Failed)) as caught:
            self.start(github, mac, **options)
        self.assertEqual(github.writes(), [], "nothing may be started after a refusal")
        self.assertEqual([c for c in self.used.tart.calls if c[0] != "list"], [])
        return str(caught.exception)

    def test_refusals_change_nothing(self):
        self.assertIn("forge-ios", self.refused(FakeGitHub(), repo="forge-ios"))
        self.assertIn("deploy", self.refused(FakeGitHub(), job="deploy"))
        self.assertIn("20 GB", self.refused(FakeGitHub(), self.mac(problems=["needs 20 GB free"])))
        self.assertIn("another run", self.refused(FakeGitHub(), self.mac(locked=True)))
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

    # --- The copy is always deleted

    def test_any_step_that_fails_or_hangs_ends_it_before_github_hears_of_it(self):
        for step in ("clone", "set", "ready", "upload", "lock-down", "in-english", "install", "network"):
            for how in ("hangs", "fails"):
                with self.subTest(step=step, how=how):
                    github = FakeGitHub()
                    began = self.clock.now()
                    self.after(1, github, self.mac(FakeTart(self.clock, **{how: [step]})))
                    self.assertEqual(github.writes(), [])
                    self.assertLess(self.clock.now() - began, 15 * 60)

    def test_a_desktop_that_never_comes_ends_after_two_minutes(self):
        self.after(1, FakeGitHub(), self.mac(FakeTart(self.clock, hangs=["ready"])))
        self.assertLess(self.clock.now() - 1000, 200)
        self.assertIn("desktop", self.said())

    def test_a_copy_that_will_not_shut_down_is_forced_off_and_deleted(self):
        for how in ("hangs", "fails"):
            self.after(0, FakeGitHub(), self.mac(FakeTart(self.clock, **{how: ["stop"]})))

    def test_a_delete_that_did_not_work_is_an_error(self):
        mac = self.mac(FakeTart(self.clock, stuck=True))
        github = FakeGitHub()
        self.assertEqual(self.start(github, mac), 1)
        self.assertIn(f"{github.label} is still on this Mac", self.said())
        self.assertIn("mac_runner.py stop SlicerKit", self.said())

    def test_ctrl_c_deletes_the_copy(self):
        for when in ("clone", "ready", "run", "alive"):
            tart = FakeTart(self.clock)

            def interrupt(arguments):
                if tart.step(arguments) == when:
                    tart.on_call = lambda arguments: None
                    raise KeyboardInterrupt
            tart.on_call = interrupt
            github = FakeGitHub()
            self.after(1, github, self.mac(tart))
            self.assertEqual(github.runners, [])

    def test_the_time_limit(self):
        self.after(1, FakeGitHub(), self.mac(FakeTart(self.clock, job_seconds=1e6)))
        self.assertLess(self.clock.now() - 1000, 50 * 60)
        self.assertIn("45 minutes", self.said())
        self.assertIn("gh run cancel 4242 --repo h3ckman/SlicerKit", self.said())

    def test_a_frozen_copy_ends_early(self):
        self.after(1, FakeGitHub(), self.mac(FakeTart(self.clock, job_seconds=1e6, frozen_at=1300)))
        self.assertLess(self.clock.now() - 1300, 8 * 60)
        self.assertIn("froze", self.said())

    def test_a_short_silence_is_not_a_freeze(self):
        tart = FakeTart(self.clock, frozen_at=1100)
        tart.on_call = lambda arguments: setattr(tart, "frozen_at", None if self.clock.now() > 1300 else 1100)
        self.after(0, FakeGitHub(), self.mac(tart))

    def test_what_a_crash_left_is_deleted_first(self):
        old = "forge-mac-" + "a" * 32
        mac = self.mac(FakeTart(self.clock, copies=[IMAGE, old, PREPARED, "someone-elses"]))
        self.after(0, FakeGitHub(), mac)
        self.assertEqual(set(mac.tart.copies), {IMAGE, PREPARED, "someone-elses"})

    # --- The job

    def test_a_job_handed_over_at_the_last_moment_is_not_cut_off(self):
        github = FakeGitHub(takes_job=False, busy=True)
        tart = FakeTart(self.clock, job_seconds=20 * 60)

        def later(arguments):   # GitHub shows the job after 15 minutes, and removes the runner itself after 20
            github.takes_job, github.busy = self.clock.now() > 1000 + 15 * 60, self.clock.now() < 1000 + 20 * 60
        tart.on_call = later
        self.after(0, github, self.mac(tart))
        self.assertGreaterEqual(self.clock.now() - 1000, 20 * 60)

    def test_a_runner_without_a_job_is_taken_back_before_its_copy_goes(self):
        github = FakeGitHub(takes_job=False)
        mac = self.mac(FakeTart(self.clock, job_seconds=1e6))
        there = []
        mac.tart.on_call = lambda arguments: there.append(list(github.runners)) if arguments[0] in ("stop", "delete") else None
        self.after(1, github, mac)
        self.assertEqual([r for r in there if r], [])
        self.assertLess(self.clock.now() - 1000, 15 * 60)
        self.assertIn("no job", self.said())

    def test_a_runner_that_ends_without_a_job_is_a_failure(self):
        self.after(1, FakeGitHub(takes_job=False), self.mac(FakeTart(self.clock, job_seconds=5)))
        self.assertIn("without having had a job", self.said())
        self.assertIn("version", self.said())

    def test_github_out_of_reach_does_not_end_a_job(self):
        github = FakeGitHub()
        tart = FakeTart(self.clock, job_seconds=20 * 60)
        tart.on_call = lambda arguments: setattr(github, "offline", 1100 < self.clock.now() < 1000 + 19 * 60)
        self.after(0, github, self.mac(tart))

    def test_a_runner_that_cannot_be_removed_is_said_out_loud(self):
        github = FakeGitHub()
        tart = FakeTart(self.clock)
        tart.on_call = lambda arguments: setattr(github, "offline", github.offline or arguments[0] == "delete")
        self.after(1, github, self.mac(tart))
        self.assertIn("still be registered", self.said())
        self.assertIn("mac_runner.py stop SlicerKit", self.said())

    # --- The network

    def test_the_network_check_fails_closed(self):
        for mac in (self.mac(hits=1), self.mac(home=[]), self.mac(FakeTart(self.clock, fails=["network"]))):
            github = FakeGitHub()
            self.after(1, github, mac)
            self.assertEqual(github.writes(), [])

    # --- The prepared copy

    def test_a_job_never_writes_to_the_prepared_copy(self):
        with unittest.mock.patch.dict(mac_runner.CONFIG["repos"], {"forge-ios": mac_runner.CONFIG["repos"]["SlicerKit"]}):
            mac = self.mac(FakeTart(self.clock, copies=[IMAGE, PREPARED]), prepared={"forge-ios": {"image": IMAGE, "commit": "c0ffee", "made": 900}})
            self.after(0, FakeGitHub(), mac, repo="forge-ios")
            self.assertEqual([c for c in mac.tart.calls if PREPARED in c], [("clone", PREPARED, mac.tart.of("clone")[0][2])])
            # One made from another image isn't used.
            mac = self.mac(FakeTart(self.clock, copies=[IMAGE, PREPARED]), prepared={"forge-ios": {"image": "old", "commit": "c0ffee", "made": 900}})
            self.after(0, FakeGitHub(), mac, repo="forge-ios")
            self.assertEqual([c for c in mac.tart.calls if PREPARED in c], [])


class Prepare(Case):
    def prepare(self, github, mac, repo="forge-ios"):
        return mac_runner.prepare(github, mac, repo, out=self.out)

    def test_it_builds_main_and_keeps_the_result(self):
        for before in ([IMAGE], [IMAGE, PREPARED]):
            github, mac = FakeGitHub(), self.mac(FakeTart(self.clock, copies=before))
            self.assertEqual(self.prepare(github, mac), 0, self.said())
            self.assertEqual(set(mac.tart.copies), {IMAGE, PREPARED})
            self.assertEqual(mac.notes["forge-ios"]["commit"], "c0ffee" + "0" * 34)
            self.assertEqual(mac.notes["forge-ios"]["image"], IMAGE)
            self.assertEqual([p for _, p, _ in github.calls if "/git/ref/" in p], ["repos/h3ckman/forge-ios/git/ref/heads/main"])
            built = next(c for c in mac.tart.calls if mac.tart.step(c) == "prepare")
            self.assertIn("c0ffee" + "0" * 34, built)
            self.assertEqual(github.writes(), [])

    def test_a_failed_one_keeps_the_old_copy(self):
        for how in ("fails", "hangs"):
            for step in ("clone", "ready", "network", "prepare", "shut-down"):
                with self.subTest(step=step, how=how):
                    note = {"forge-ios": {"commit": "old"}}
                    mac = self.mac(FakeTart(self.clock, copies=[IMAGE, PREPARED], **{how: [step]}), prepared=note)
                    self.assertEqual(self.prepare(FakeGitHub(), mac), 1)
                    self.assertEqual(set(mac.tart.copies), {IMAGE, PREPARED})
                    self.assertEqual(mac.notes, note)

    def test_a_failed_swap_puts_the_old_copy_back(self):
        mac = self.mac(FakeTart(self.clock, copies=[IMAGE, PREPARED]))
        renames = []

        def second_fails(arguments):
            if arguments[0] == "rename":
                renames.append(arguments)
                mac.tart.fails = {"rename"} if len(renames) == 2 else set()
        mac.tart.on_call = second_fails
        self.assertEqual(self.prepare(FakeGitHub(), mac), 1)
        self.assertEqual(set(mac.tart.copies), {IMAGE, PREPARED})
        self.assertEqual(renames[2], ("rename", renames[0][2], PREPARED))

    def test_only_for_a_repo_that_has_a_build(self):
        with self.assertRaises(mac_runner.Refused):
            self.prepare(FakeGitHub(), self.mac(), repo="SlicerKit")

    def test_it_takes_no_branch(self):
        for arguments in (["prepare", "forge-ios", "--ref", "other"], ["prepare", "forge-ios", "core"]):
            with self.assertRaises(SystemExit), contextlib.redirect_stderr(io.StringIO()):
                mac_runner.parse(arguments)


class StopStatusCheck(Case):
    OLD = "forge-mac-" + "a" * 32

    def test_stop_takes_only_what_is_ours(self):
        github = FakeGitHub(runners=[{"id": 1, "name": "forge-mac-aa", "status": "online"}, {"id": 2, "name": "other", "status": "online"}])
        mac = self.mac(FakeTart(self.clock, copies=[IMAGE, self.OLD, PREPARED, "someone-elses"]))
        mac_runner.stop(github, mac, "SlicerKit", out=self.out)
        self.assertEqual([r["id"] for r in github.runners], [2])
        self.assertEqual(set(mac.tart.copies), {IMAGE, PREPARED, "someone-elses"})

    def test_stop_removes_the_runner_even_when_a_copy_stays(self):
        github = FakeGitHub(runners=[{"id": 1, "name": "forge-mac-aa", "status": "online"}])
        with self.assertRaises(Failed) as caught:
            mac_runner.stop(github, self.mac(FakeTart(self.clock, copies=[self.OLD], stuck=True)), "SlicerKit", out=self.out)
        self.assertIn(self.OLD, str(caught.exception))
        self.assertEqual(github.runners, [])

    def test_status_lists_the_copies_that_exist(self):
        mac = self.mac(FakeTart(self.clock, copies=[IMAGE, self.OLD]))
        mac_runner.status(FakeGitHub(), mac, "SlicerKit", out=self.out)
        self.assertIn(self.OLD, self.said())
        self.assertNotIn(IMAGE, self.said())

    def test_check_reports_this_mac_too(self):
        mac = self.mac(FakeTart(self.clock, copies=[IMAGE, self.OLD, PREPARED]), problems=["Softnet isn't installed"],
                       prepared={"forge-ios": {"image": IMAGE, "commit": "c0ffee1234567", "made": self.clock.now() - 3 * 86400}})
        self.assertEqual(mac_runner.report(FakeGitHub(newest="2.340.0"), mac, "SlicerKit", "main", out=self.out), 1)
        for wanted in ("Softnet isn't installed", self.OLD, "2.340.0", "c0ffee1", "3 days"):
            self.assertIn(wanted, self.said())

    def test_check_passes_when_all_is_well(self):
        self.assertEqual(mac_runner.report(FakeGitHub(), self.mac(), "SlicerKit", "main", out=self.out), 0, self.said())


class RealTart(unittest.TestCase):
    """The Tart class itself, on a stand-in program."""

    def tart(self, script):
        folder = Path(tempfile.mkdtemp())
        program = folder / "tart"
        program.write_text("#!/bin/bash\n" + script)
        program.chmod(0o755)
        return virtual_mac.Tart(program, Path("/softnet-folder")), folder

    def test_a_command_that_hangs_is_killed_with_what_it_started(self):
        tart, folder = self.tart('(sleep 3; touch "$1/late") & sleep 30')
        began = time.monotonic()
        self.assertIsNone(tart.call(str(folder), seconds=0.5).code)
        self.assertLess(time.monotonic() - began, 2.5)
        time.sleep(3)
        self.assertFalse((folder / "late").exists())

    def test_its_surroundings(self):
        with unittest.mock.patch.dict(os.environ, {"GH_TOKEN": "x", "TART_HOME": "/elsewhere"}):
            out = self.tart("env")[0].call("x", seconds=10).out
        self.assertIn("TART_NO_AUTO_PRUNE=1", out)
        self.assertRegex(out, r"(?m)^PATH=/softnet-folder:")
        self.assertNotIn("GH_TOKEN", out)
        self.assertIn(f"TART_HOME={Path.home()}/.tart\n", out)

    def test_the_log_hides_the_pass(self):
        tart, folder = self.tart('read -r pass; echo "got $pass"; echo done')
        process = tart.start("exec", log=folder / "log", stdin=PASS + "\n", secret=PASS)
        while process.poll() is None:
            time.sleep(0.05)
        self.assertEqual((folder / "log").read_text(), "got ***\ndone\n")
        self.assertEqual((folder / "log").stat().st_mode & 0o777, 0o600)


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


class RealMac(unittest.TestCase):
    """The Mac class itself, with setup.sh's folders moved to scratch ones."""

    def setUp(self):
        folder = Path(tempfile.mkdtemp())
        for name, value in (("SUPPORT", folder), ("SOFTNET", folder / "softnet")):
            patch = unittest.mock.patch.object(virtual_mac, name, value)
            patch.start()
            self.addCleanup(patch.stop)
        self.mac = virtual_mac.Mac(mac_runner.CONFIG, IMAGE)

    def test_the_listener_counts_every_way_in(self):
        for family, address in ((socket.AF_INET, "127.0.0.1"), (socket.AF_INET6, "::1")):
            for kind in (socket.SOCK_STREAM, socket.SOCK_DGRAM):
                with self.mac.listener() as (port, hits), socket.socket(family, kind) as visitor:
                    self.assertEqual(hits(), 0)
                    visitor.connect((address, port))
                    visitor.send(b"x")
                    time.sleep(0.1)
                    self.assertEqual(hits(), 1)

    def test_one_run_at_a_time(self):
        with self.mac.one_at_a_time():
            with self.assertRaises(Failed), self.mac.one_at_a_time():
                pass
        with self.mac.one_at_a_time():
            pass

    def test_a_mac_without_setup_says_what_is_missing(self):
        said = " ".join(self.mac.problems())
        for wanted in ("GitHub's runner", "Softnet isn't installed", "Tart isn't at"):
            self.assertIn(wanted, said)

    def test_softnet_must_be_the_administrators_and_the_right_one(self):
        virtual_mac.SOFTNET.write_text("x")
        self.mac.archive.parent.mkdir()
        self.mac.archive.write_text("x")
        self.assertIn("administrator rights", " ".join(self.mac.problems()))
        real = os.stat(virtual_mac.SOFTNET)
        as_root = os.stat_result((0o104755, *real[1:4], 0, *real[5:]))
        with unittest.mock.patch.object(type(virtual_mac.SOFTNET), "stat", return_value=as_root):
            self.assertIn("isn't the one config.json names", " ".join(self.mac.problems()))

    def test_only_home_addresses_that_answer_count(self):
        with socket.create_server(("127.0.0.1", 0)) as open_port, socket.create_server(("127.0.0.1", 0)) as closed:
            here, gone = (f"127.0.0.1|{s.getsockname()[1]}" for s in (open_port, closed))
            closed.close()
            (virtual_mac.SUPPORT / "home-addresses").write_text(f"{here}\n{gone}\n")
            with unittest.mock.patch.object(virtual_mac.subprocess, "run", return_value=unittest.mock.Mock(stdout="")):
                self.assertEqual(self.mac.home_addresses(), [here])

    def test_notes_come_back(self):
        self.assertIsNone(self.mac.prepared("forge-ios"))
        self.mac.note_prepared("forge-ios", {"image": IMAGE})
        self.assertEqual(self.mac.prepared("forge-ios"), {"version": 1, "image": IMAGE})


class Guest(unittest.TestCase):
    """guest.sh's steps, run here with stand-ins for the copy's network and GitHub's runner."""

    FAKES = """
nc() { local all="$*" port="${!#}"; echo "$all" >> "$FOLDER/tried"; case "$all" in *"github.com 443") [ -z "$NO_GITHUB" ];; *) [ -n "$OPEN" ] && [[ "$all" == *"$OPEN"* ]];; esac; }
curl() { case "$*" in *broker.actions*) [ -z "$NO_BROKER" ];; *) [ -z "$NO_GITHUB" ];; esac; }
route() { echo "    gateway: 192.168.64.1"; echo "  interface: en0"; }
"""

    def guest(self, script, stdin="", **env):
        self.folder = Path(tempfile.mkdtemp())
        return subprocess.run(["/bin/bash", "-c", f'source "{HERE}/guest.sh"\n{self.FAKES}\n{script}'], input=stdin, capture_output=True, text=True,
                              timeout=30, env={"PATH": "/usr/bin:/bin", "HOME": str(self.folder), "FOLDER": str(self.folder),
                                               "OPEN": "", "NO_GITHUB": "", "NO_BROKER": "", **env})

    NETWORK = "network 5555 '192.168.1.1|80' '192.168.1.20|5555' 'fe80::1|5555'"

    def test_a_shut_in_copy_passes(self):
        result = self.guest(self.NETWORK)
        self.assertEqual(result.returncode, 0, result.stderr)
        tried = (self.folder / "tried").read_text()
        for wanted in ("192.168.1.1 80", "192.168.1.20 5555", "fe80::1%en0 5555", "192.168.64.1 5555"):
            self.assertIn(wanted, tried)

    def test_the_network_fails_closed(self):
        for options, says in (({"OPEN": "192.168.1.1 80"}, "192.168.1.1"), ({"OPEN": "192.168.64.1 5555"}, "192.168.64.1"),
                              ({"OPEN": "fe80::1%en0"}, "fe80::1"), ({"NO_GITHUB": "1"}, "github.com"), ({"NO_BROKER": "1"}, "broker.actions")):
            result = self.guest(self.NETWORK, **options)
            self.assertNotEqual(result.returncode, 0, options)
            self.assertIn(says, result.stderr)
        self.assertNotEqual(self.guest("network 5555").returncode, 0)

    def test_the_runner_gets_the_pass_and_the_gate(self):
        runner = """mkdir -p "$HOME/actions-runner"; cat > "$HOME/actions-runner/run.sh" <<'R'
#!/bin/bash
echo "$* $ACTIONS_RUNNER_INPUT_JITCONFIG $ACTIONS_RUNNER_HOOK_JOB_STARTED $FORGE_RUN_ID $FORGE_REPOSITORY" > "$HOME/got"
R
chmod +x "$HOME/actions-runner/run.sh"; run 4242 h3ckman/SlicerKit"""
        result = self.guest(runner, stdin=PASS + "\n")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual((self.folder / "got").read_text(), f" {PASS} {self.folder}/forge-gate.sh 4242 h3ckman/SlicerKit\n")
        self.assertNotIn(PASS, result.stdout + result.stderr)

    def test_no_pass_no_runner(self):
        self.assertNotEqual(self.guest("run 4242 h3ckman/SlicerKit").returncode, 0)

    def test_the_images_own_runner_is_replaced(self):
        script = """mkdir -p "$HOME/actions-runner" "$HOME/new"; touch "$HOME/actions-runner/old" "$HOME/new/run.sh"
tar -czf "$HOME/archive" -C "$HOME/new" .; shasum() { echo "$SUM  x"; }; touch "$HOME/gate"
install_runner "$HOME/archive" right "$HOME/gate" """
        self.assertEqual(self.guest(script, SUM="right").returncode, 0)
        self.assertEqual([p.name for p in (self.folder / "actions-runner").iterdir()], ["run.sh"])
        self.assertNotEqual(self.guest(script, SUM="wrong").returncode, 0)

    def test_the_copy_and_its_simulators_are_in_english(self):
        fakes = 'defaults() { echo "defaults $*" >> "$FOLDER/did"; }; xcrun() { echo "xcrun $*" >> "$FOLDER/did"; [ -z "$STUCK" ]; }; '
        result = self.guest(fakes + "in_english", STUCK="")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual((self.folder / "did").read_text().splitlines(),
                         ["defaults write -g AppleLanguages -array en", "xcrun simctl shutdown all", "xcrun simctl erase all"])
        self.assertNotEqual(self.guest(fakes + "in_english", STUCK="1").returncode, 0)

    def test_a_remote_login_that_stays_on_is_an_error(self):
        fakes = "sudo() { :; }; sleep() { :; }; "
        self.assertEqual(self.guest(fakes + "lock_down").returncode, 0)
        self.assertNotEqual(self.guest(fakes + "lock_down", OPEN="127.0.0.1 22").returncode, 0)
        self.assertNotEqual(self.guest(fakes + "lock_down", OPEN="127.0.0.1 5900").returncode, 0)


class Config(unittest.TestCase):
    def test_jobs_name_their_workflow(self):
        self.assertNotIn("forge-ios", mac_runner.CONFIG["repos"])   # its pull request job reads a runner variable
        for repo in mac_runner.CONFIG["repos"].values():
            for inputs in repo["jobs"].values():
                self.assertNotIn("runner", inputs)

    def test_every_prepared_build_has_its_script(self):
        for repo in mac_runner.CONFIG["prepared"]:
            self.assertTrue((HERE / f"prepare-{repo}.sh").is_file())


if __name__ == "__main__":
    unittest.main()
