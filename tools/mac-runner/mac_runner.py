#!/usr/bin/env python3
# SPDX-License-Identifier: MPL-2.0
"""One GitHub job at a time in a throwaway virtual Mac on this Mac: off, until one command starts one (forge D-70).

    tools/mac-runner/mac_runner.py start SlicerKit core [--ref <branch>]
    tools/mac-runner/mac_runner.py stop SlicerKit
    tools/mac-runner/mac_runner.py status SlicerKit
    tools/mac-runner/mac_runner.py check SlicerKit [--ref <branch>]
    tools/mac-runner/mac_runner.py prepare forge-ios

start copies the pinned virtual Mac, checks from inside the copy that it can't reach the home network
or this Mac, starts the repo's Mac workflow by hand for one job with a one-time random label as its
runner input, runs that job in the copy, and deletes the copy, whatever happened. Nothing asks for a
password. GitHub's single-use runner pass is never printed, saved or an argument.
stop deletes what a crash left, or ends a run. status lists what's there. check says whether every job
in the workflows, as merged, asks for a runner it knows, and whether this Mac is ready. prepare builds
the app's main once in a copy and keeps it, so that its jobs start with a warm build cache.
Set-up and the reasons: docs/guides/mac-runner.md.
"""
import argparse, base64, contextlib, json, re, secrets, signal, subprocess, sys
from pathlib import Path

from virtual_mac import Copy, Failed, Mac, copies, delete, leftovers

HERE = Path(__file__).resolve().parent
CONFIG = json.loads((HERE / "config.json").read_text(encoding="utf-8"))
IMAGE = f"{CONFIG['image']['name']}@{CONFIG['image']['digest']}"
OWNER = "h3ckman"
PREFIX = "forge-mac-"
OUR_LABELS = re.compile(r"self-hosted|" + PREFIX)
PREPARED = PREFIX + "prepared-"
IDLE = 10 * 60        # seconds for a job to arrive
LIMIT = 45 * 60       # and for all of it
FROZEN = 5 * 60       # without a sign of life
# The runs-on values a workflow may use: GitHub's own Macs and Linux machines, by name or by variable,
# and, in the Mac workflow, the input a start fills in.
GITHUB_RUNNER = re.compile(r"(ubuntu|macos)-(latest|\d+(\.\d+)?)|xcode-\d+")
BY_VARIABLE = "${{ vars.CORE_RUNNER || 'xcode-27' }}"
BY_INPUT = "${{ inputs.runner || vars.CORE_RUNNER || 'xcode-27' }}"


class Refused(Exception):
    """Nothing was started; the message says why."""


def github(method, path, body=None):
    command = ["gh", "api", "--method", method, "-H", "X-GitHub-Api-Version: 2026-03-10", path]
    if body is not None:
        command += ["--input", "-"]
    try:
        done = subprocess.run(command, input=None if body is None else json.dumps(body), capture_output=True, text=True, timeout=60)
    except subprocess.TimeoutExpired:
        raise Refused(f"GitHub didn't answer {method} {path}") from None
    if done.returncode:
        raise Refused(f"GitHub refused {method} {path}: {done.stderr.strip()}")
    return json.loads(done.stdout) if done.stdout.strip() else None


def settings(repo):
    if repo not in CONFIG["repos"]:
        raise Refused(f"{repo} isn't set up for this Mac; config.json has {', '.join(CONFIG['repos'])}")
    return CONFIG["repos"][repo]


class Unreadable(Exception):
    """A workflow is written in a way this reader doesn't know, so nothing can be said about it."""


def entries(lines, indent):
    """The keys at that indent, each with its value and the lines under it. Our workflows use plain
    keys and two-space steps; anything else (quoted or merged keys, lists, inline maps) is Unreadable."""
    found = {}
    for line in lines:
        if len(line) - len(line.lstrip(" ")) > indent and found:
            found[key][1].append(line)
            continue
        match = re.fullmatch(rf" {{{indent}}}([A-Za-z_][\w-]*):(?: +(.*))?", line)
        if not match or match.group(1) in found:
            raise Unreadable(f"can't read the line '{line.strip()}'")
        key = match.group(1)
        found[key] = ((match.group(2) or "").strip(), [])
    return found


def under(parent, key, indent):
    """The entries under a key that holds nothing else."""
    if key not in parent:
        raise Unreadable(f"has no plain '{key}:'")
    value, lines = parent[key]
    if value:
        raise Unreadable(f"can't read '{key}: {value}'")
    return entries(lines, indent)


def read_workflow(text):
    lines = [re.sub(r"(^|\s)#.*", "", line).rstrip() for line in text.splitlines()]
    return entries([line for line in lines if line], 0)


def trigger_problems(top):
    """The Mac workflow's triggers: by hand, or called by a workflow that can't pass a runner on."""
    triggers = under(top, "on", 2)
    problems = [f"starts on {name}" for name in triggers if name not in ("workflow_dispatch", "workflow_call")]
    if "runner" not in under(under(triggers, "workflow_dispatch", 4), "inputs", 6):
        problems.append("has no runner input on its manual start")
    if "workflow_call" in triggers:
        called = under(triggers, "workflow_call", 4)
        if "inputs" in called and "runner" in under(called, "inputs", 6):
            problems.append("offers the runner input to workflows that call it")
    return problems


def workflow_problems(files, mac_workflow, unread=None):
    """Why a job could ask for this Mac other than by a start, from the workflow files' text; [] when
    every job asks for a runner this knows. Called workflows of other repos are added to unread."""
    if mac_workflow not in files:
        return [f"{mac_workflow} not found"]
    problems = []
    for name, text in sorted(files.items()):
        try:
            top = read_workflow(text)
            if OUR_LABELS.search("\n".join(line for _, lines in top.values() for line in lines)):
                problems.append(f"{name} names a self-hosted label; only a start's one-time label may reach this Mac")
            reads_input = False
            for job in (jobs := under(top, "jobs", 2)):
                keys = under(jobs, job, 4)
                if ("runs-on" in keys) == ("uses" in keys):
                    raise Unreadable(f"job {job} doesn't have one of runs-on and uses")
                if "uses" in keys:
                    called = keys["uses"][0]
                    if not (called.startswith("./.github/workflows/") and called.split("/")[-1] in files) and unread is not None:
                        unread.append(called)
                    continue
                wanted, more = keys["runs-on"]
                if name == mac_workflow and not more and wanted == BY_INPUT:
                    reads_input = True
                elif more or not (GITHUB_RUNNER.fullmatch(wanted.strip("'\"")) or wanted == BY_VARIABLE):
                    problems.append(f"{name}: job {job} runs on '{wanted or 'a list or group'}', which isn't a runner this knows")
            if name == mac_workflow:
                if not reads_input:
                    problems.append(f"{name} doesn't read the runner input, so its jobs can't run here")
                else:
                    problems += [f"{name} {problem}" for problem in trigger_problems(top)]
        except Unreadable as reason:
            problems.append(f"{name}: {reason}")
    return problems


def check(api, repo, ref):
    """(problems, the called workflows it didn't read)."""
    base = f"repos/{OWNER}/{repo}"
    listing = api("GET", f"{base}/contents/.github/workflows?ref={ref}")
    files = {f["name"]: base64.b64decode(api("GET", f"{base}/contents/{f['path']}?ref={ref}")["content"]).decode()
             for f in listing if f["name"].endswith((".yml", ".yaml"))}
    unread = []
    problems = workflow_problems(files, settings(repo)["workflow"], unread)
    variables, page = [], 1
    while True:
        answer = api("GET", f"{base}/actions/variables?per_page=30&page={page}")
        variables += answer["variables"]
        if len(variables) >= answer["total_count"]:
            break
        if not answer["variables"]:
            raise Refused(f"GitHub listed {len(variables)} of {repo}'s {answer['total_count']} variables")
        page += 1
    for variable in variables:
        if OUR_LABELS.search(variable["value"]):
            problems.append(f"the repository variable {variable['name']} names a self-hosted label")
        elif variable["name"] == "CORE_RUNNER" and not GITHUB_RUNNER.fullmatch(variable["value"]):
            problems.append(f"the repository variable CORE_RUNNER is '{variable['value']}', which isn't a runner this knows")
    return problems, sorted(set(unread))


def our_runners(api, repo):
    runners = api("GET", f"repos/{OWNER}/{repo}/actions/runners?per_page=100")["runners"]
    return [r for r in runners if r["name"].startswith(PREFIX)]


def remove_runners(api, repo, name=None):
    """How many there were. GitHub refuses to remove one that has a job."""
    ours = [r for r in our_runners(api, repo) if name in (None, r["name"])]
    for runner in ours:
        api("DELETE", f"repos/{OWNER}/{repo}/actions/runners/{runner['id']}")
    return len(ours)


@contextlib.contextmanager
def uninterrupted():
    """Ctrl-C waits: cleaning up halfway would leave a copy behind."""
    kinds = (signal.SIGINT, signal.SIGTERM, signal.SIGHUP)
    before = [signal.signal(kind, signal.SIG_IGN) for kind in kinds]
    try:
        yield
    finally:
        for kind, handler in zip(kinds, before):
            signal.signal(kind, handler)


def new_name():
    return PREFIX + secrets.token_hex(16)


def source_for(mac, repo):
    """The repo's prepared copy, if it was made from the image config.json names; otherwise the image."""
    note = mac.prepared(repo)
    prepared = PREPARED + repo
    return prepared if note and note["image"] == IMAGE and prepared in copies(mac.tart) else IMAGE


def delete_leftovers(mac, out):
    for name in leftovers(mac.tart):
        print(f"Deleting {name}, which an earlier run left.", file=out)
        delete(mac.tart, name)


def had_job(api, base, run_id, label):
    return any(job.get("runner_name") == label for job in api("GET", f"{base}/actions/runs/{run_id}/jobs?per_page=100")["jobs"])


def watch(api, repo, run_id, label, copy, runner):
    """Waits until the runner ends. Raises Failed when the time is up, the copy froze or no job came."""
    clock = copy.clock
    began = asked = seen = clock.now()
    job = False
    while runner.poll() is None:
        now = clock.now()
        if now - began >= LIMIT:
            raise Failed(f"stopped after {LIMIT // 60} minutes")
        if now - asked >= 60:
            asked = now
            if copy.alive():
                seen = clock.now()
            elif clock.now() - seen >= FROZEN:
                raise Failed(f"the virtual Mac froze: no sign of life for {FROZEN // 60} minutes")
            with contextlib.suppress(Refused):   # GitHub out of reach doesn't end a job
                job = job or had_job(api, f"repos/{OWNER}/{repo}", run_id, label)
                # GitHub removes the runner only if it has no job. If one was just handed over, that goes on.
                if not job and now - began >= IDLE and remove_runners(api, repo, label):
                    raise Failed(f"no job came in {IDLE // 60} minutes")
        clock.sleep(2)


def result(api, base, run_id, label, clock):
    """What GitHub says of the run, not what the runner's exit status says; None if it isn't finished in 30 seconds."""
    deadline, run, job = clock.now() + 30, {"status": None}, None
    while True:
        with contextlib.suppress(Refused):
            job = had_job(api, base, run_id, label)
            run = api("GET", f"{base}/actions/runs/{run_id}")
        if (job and run["status"] == "completed") or clock.now() >= deadline:
            break
        clock.sleep(5)
    if job is False:
        raise Failed("the runner ended without having had a job. GitHub may no longer accept its version, "
                     f"{CONFIG['runner']['version']}: put the newest in config.json and run setup.sh")
    return run["conclusion"] if run["status"] == "completed" else None


def start(api, mac, repo, job, ref, out=sys.stdout):
    repo_settings = settings(repo)
    if job not in repo_settings["jobs"]:
        raise Refused(f"{job} isn't a job this Mac runs for {repo}; config.json has {', '.join(repo_settings['jobs'])}")
    if not re.fullmatch(r"[A-Za-z0-9][A-Za-z0-9._/-]*", ref) or ".." in ref or ref.startswith(("refs/", "pull/")):
        raise Refused(f"'{ref}' isn't the name of a branch in {repo}")
    if mac.problems():
        raise Refused("this Mac isn't ready: " + "; ".join(mac.problems()))
    base = f"repos/{OWNER}/{repo}"
    workflow = f"{base}/actions/workflows/{repo_settings['workflow']}"
    api("GET", f"{base}/git/ref/heads/{ref}")
    problems, _ = check(api, repo, ref)
    if problems:
        raise Refused("the workflows aren't safe for this Mac: " + "; ".join(problems))
    if our_runners(api, repo):
        raise Refused(f"this Mac is already registered with {repo}: mac_runner.py stop {repo}")
    for run in api("GET", f"{workflow}/runs?branch={ref}&event=workflow_dispatch&per_page=20")["workflow_runs"]:
        if run["status"] != "completed":
            raise Refused(f"a run started by hand on {ref} isn't finished, and this one would cancel it: {run['html_url']}")

    with mac.one_at_a_time():
        delete_leftovers(mac, out)
        label = new_name()
        copy = Copy(mac, label, source_for(mac, repo))
        run_id = conclusion = None
        registered, clean = False, True
        try:
            print("Starting a throwaway virtual Mac…", file=out)
            copy.boot()
            copy.install_runner(CONFIG["runner"]["sha256"])
            copy.check_network()
            run = api("POST", f"{workflow}/dispatches", {"ref": ref, "inputs": {**repo_settings["jobs"][job], "runner": label}})
            run_id = str(run["workflow_run_id"])
            log = mac.logs / f"{repo}-{run_id}.log"
            print(f"{repo}'s {job} job on {ref}, in the virtual Mac: {run['html_url']}\nThe runner's log: {log}", file=out)
            registered = True   # from here on, even without an answer, GitHub may know the runner
            runner_pass = api("POST", f"{base}/actions/runners/generate-jitconfig",
                              {"name": label, "runner_group_id": 1, "labels": [label], "work_folder": "_work"})["encoded_jit_config"]
            watch(api, repo, run_id, label, copy, copy.run_job(run_id, f"{OWNER}/{repo}", runner_pass, log))
            conclusion = result(api, base, run_id, label, mac.clock)
            print(f"Result: {conclusion or 'not known yet; the page above will have it'}.", file=out)
        except (Failed, Refused) as reason:
            print(f"Failed: {reason}.", file=out)
        except KeyboardInterrupt:
            print("Stopped by hand.", file=out)
        finally:
            with uninterrupted():
                try:
                    copy.delete()
                except Failed as reason:
                    clean = False
                    print(f"{reason}. To try again: ./tools/mac-runner/mac_runner.py stop {repo}", file=out)
                if registered:
                    try:
                        remove_runners(api, repo, label)
                    except Refused as reason:
                        clean = False
                        print(f"This Mac may still be registered with {repo} ({reason}). Once GitHub answers: ./tools/mac-runner/mac_runner.py stop {repo}", file=out)
                if run_id and not conclusion:
                    print(f"If the run is still waiting: gh run cancel {run_id} --repo {OWNER}/{repo}", file=out)
                if clean:
                    print("The virtual Mac is deleted, and this Mac is off again.", file=out)
    return 0 if conclusion == "success" and clean else 1


def prepare(api, mac, repo, out=sys.stdout):
    """Builds the repo's main in a copy and keeps that, in place of the old one once it's whole."""
    if repo not in CONFIG["prepared"]:
        raise Refused(f"{repo} has no build to prepare; config.json has {', '.join(CONFIG['prepared'])}")
    if mac.problems():
        raise Refused("this Mac isn't ready: " + "; ".join(mac.problems()))
    commit = api("GET", f"repos/{OWNER}/{repo}/git/ref/heads/main")["object"]["sha"]
    with mac.one_at_a_time():
        delete_leftovers(mac, out)
        copy, kept, old = Copy(mac, new_name(), IMAGE), PREPARED + repo, new_name()
        code = 1
        try:
            print(f"Building {repo}'s main at {commit[:7]} in a copy of the virtual Mac…", file=out)
            copy.boot()
            copy.check_network()
            script = f"/private/tmp/prepare-{repo}.sh"
            copy.upload((HERE / f"prepare-{repo}.sh").read_bytes(), script)
            copy.step("building", "prepare", script, commit, seconds=60 * 60)
            copy.shut_down()
            with uninterrupted():
                swap(mac.tart, copy.name, kept, old)
                mac.note_prepared(repo, {"image": IMAGE, "commit": commit, "made": mac.clock.now()})
            print(f"Ready: {repo}'s jobs start from this build.", file=out)
            code = 0
        except Failed as reason:
            print(f"Failed: {reason}. A prepared copy from before stays as it was.", file=out)
        except KeyboardInterrupt:
            print("Stopped by hand. A prepared copy from before stays as it was.", file=out)
        finally:
            with uninterrupted():
                for name, process in ((copy.name, copy.process), (old, None)):
                    if name in copies(mac.tart):
                        delete(mac.tart, name, process)
    return code


def swap(tart, new, kept, old):
    """Gives a new copy the kept name. If that fails, the old one gets its name back."""
    def rename(a, b):
        done = tart.call("rename", a, b, seconds=30)
        if done.code != 0:
            raise Failed(f"couldn't rename {a} to {b}: {done.out.strip() or 'no answer'}")
    had = kept in copies(tart)
    if had:
        rename(kept, old)
    try:
        rename(new, kept)
    except Failed:
        if had:
            rename(old, kept)
        raise


def stop(api, mac, repo, out=sys.stdout):
    settings(repo)
    with uninterrupted():
        try:
            left = []
            for name in leftovers(mac.tart):
                try:
                    delete(mac.tart, name)
                except Failed as reason:
                    left.append(str(reason))
            if left:
                raise Failed("; ".join(left))
        finally:
            remove_runners(api, repo)
    print(f"Off: no run's virtual Mac is here, and {repo} has no runner on this Mac.", file=out)


def status(api, mac, repo, out=sys.stdout):
    settings(repo)
    for runner in our_runners(api, repo):
        print(f"GitHub has the runner {runner['name']}: {runner['status']}", file=out)
    here = {name: state for name, state in copies(mac.tart).items() if name.startswith(PREFIX)}
    for name, state in here.items():
        print(f"{name}: {state}" + (", kept for its build cache" if name.startswith(PREPARED) else ""), file=out)
    if not leftovers(mac.tart):
        print("off: no run's virtual Mac is here", file=out)


def report(api, mac, repo, ref, out=sys.stdout):
    problems, unread = check(api, repo, ref)
    print("\n".join(problems) or f"ok: every job in {repo}'s own workflows on {ref} asks for one of GitHub's "
          "runners, or for the one-time label a start gives it", file=out)
    for called in unread:
        print(f"not read, since it's another repo's: {called}", file=out)
    this_mac = list(mac.problems())
    with contextlib.suppress(Failed):   # a Tart that can't list is in problems() already
        this_mac += [f"{name} is here: a run is going, or one crashed (mac_runner.py stop {repo})" for name in leftovers(mac.tart)]
    print("\n".join(this_mac) or "ok: this Mac is ready", file=out)
    newest = api("GET", "repos/actions/runner/releases/latest")["tag_name"].lstrip("v")
    if newest != CONFIG["runner"]["version"]:
        print(f"note: GitHub's newest runner is {newest}, and config.json has {CONFIG['runner']['version']}. GitHub may refuse "
              "one that's 63 days behind", file=out)
    for name in CONFIG["prepared"]:
        note = mac.prepared(name)
        if note:
            days = int((mac.clock.now() - note["made"]) // 86400)
            stale = "" if note["image"] == IMAGE else ", from another image, so it isn't used: run prepare"
            print(f"{name}'s prepared copy: main at {note['commit'][:7]}, {days} days old{stale}", file=out)
        else:
            print(f"{name} has no prepared copy, so its builds start without a cache", file=out)
    return 1 if problems or this_mac else 0


def parse(arguments=None):
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("command", choices=("start", "stop", "status", "check", "prepare"))
    parser.add_argument("repo")
    parser.add_argument("job", nargs="?", help="start only")
    parser.add_argument("--ref", help="start and check only: a branch of the repo itself (default: main)")
    parsed = parser.parse_args(arguments)
    if (parsed.command == "start") != (parsed.job is not None):
        parser.error("start takes a repo and a job; the others take a repo")
    if parsed.ref is not None and parsed.command not in ("start", "check"):
        parser.error(f"{parsed.command} takes no --ref")
    return parsed


def interrupt(*_):
    raise KeyboardInterrupt


def main():
    arguments = parse()
    # A closed Terminal window or a kill ends a run the way Ctrl-C does.
    for kind in (signal.SIGTERM, signal.SIGHUP):
        signal.signal(kind, interrupt)
    try:
        mac = Mac(CONFIG, IMAGE)
        ref = "main" if arguments.ref is None else arguments.ref
        if arguments.command == "start":
            return start(github, mac, arguments.repo, arguments.job, ref)
        if arguments.command == "prepare":
            return prepare(github, mac, arguments.repo)
        if arguments.command == "check":
            return report(github, mac, arguments.repo, ref)
        {"stop": stop, "status": status}[arguments.command](github, mac, arguments.repo)
        return 0
    except (Refused, Failed) as reason:
        print(f"mac_runner: {reason}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main())
