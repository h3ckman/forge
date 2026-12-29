#!/usr/bin/env python3
# SPDX-License-Identifier: MPL-2.0
"""This Mac as an optional GitHub runner: off, until one command runs one job on it (forge D-70).

    tools/mac-runner/mac_runner.py start SlicerKit core [--ref <branch>]
    tools/mac-runner/mac_runner.py stop SlicerKit
    tools/mac-runner/mac_runner.py status SlicerKit
    tools/mac-runner/mac_runner.py check SlicerKit [--ref <branch>]

start starts the repo's Mac workflow by hand for one job, with a one-time random label as its runner
input, registers this Mac under that label for one job, and turns it off again when the job ends.
Alex runs start and stop: they ask for his password, and start gets a registration token, which is
never printed or saved. check says whether every job in the workflows, as merged, asks for a runner it knows.
Set-up and the reasons: docs/guides/mac-runner.md.
"""
import argparse, base64, filecmp, json, re, secrets, shutil, subprocess, sys, time
from pathlib import Path

HERE = Path(__file__).resolve().parent
INSTALLED = Path("/usr/local/libexec/forge-mac-runner")
CONFIG = json.loads((HERE / "config.json").read_text(encoding="utf-8"))
OWNER = "h3ckman"
PREFIX = "forge-mac-"
OUR_LABELS = re.compile(r"self-hosted|" + PREFIX)
FREE_GB = 20
CLEAN_UP_FAILED = 5   # session.sh's exit status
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
    for runner in our_runners(api, repo):
        if name in (None, runner["name"]):
            api("DELETE", f"repos/{OWNER}/{repo}/actions/runners/{runner['id']}")


def outdated_files():
    """The installed files that are missing or differ from this checkout's."""
    return [name for name in ("gate.sh", "one-job.sh", "session.sh", "firewall.conf", "config.json")
            if not (INSTALLED / name).is_file() or not filecmp.cmp(HERE / name, INSTALLED / name, shallow=False)]


def run_session(arguments, token):
    process = subprocess.Popen(["sudo", str(INSTALLED / "session.sh"), *arguments], stdin=subprocess.PIPE, text=True)
    try:
        process.stdin.write(token + "\n")
        process.stdin.close()
    except BrokenPipeError:
        pass   # it refused before it read the token, and its exit status says so
    while True:
        try:
            return process.wait()
        except KeyboardInterrupt:
            pass   # Ctrl-C reaches session.sh too, which ends the job; wait until it has cleared up


def end_session():
    if run_session(["--end"], ""):
        raise Refused("not everything was cleared up; the lines above say what's left")


def start(api, repo, job, ref, session=run_session, authorize=lambda: subprocess.run(["sudo", "-v"], check=True),
          installed=outdated_files, free_gb=lambda: shutil.disk_usage(Path.home()).free / 1e9, out=sys.stdout):
    repo_settings = settings(repo)
    if job not in repo_settings["jobs"]:
        raise Refused(f"{job} isn't a job this Mac runs for {repo}; config.json has {', '.join(repo_settings['jobs'])}")
    if not re.fullmatch(r"[A-Za-z0-9][A-Za-z0-9._/-]*", ref) or ".." in ref or ref.startswith(("refs/", "pull/")):
        raise Refused(f"'{ref}' isn't the name of a branch in {repo}")
    if free_gb() < FREE_GB:
        raise Refused(f"a build needs {FREE_GB} GB free, and this Mac has {free_gb():.0f}")
    if installed():
        raise Refused(f"not set up, or older than this checkout ({', '.join(installed())}): run setup.sh (docs/guides/mac-runner.md)")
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
    authorize()
    if session(["--check"], ""):
        raise Refused("this Mac's own checks didn't pass; the lines above say why")

    label = PREFIX + secrets.token_hex(16)
    run = api("POST", f"{workflow}/dispatches", {"ref": ref, "inputs": {**repo_settings["jobs"][job], "runner": label}})
    run_id = str(run["workflow_run_id"])
    print(f"{repo}'s {job} job on {ref}, on this Mac: {run['html_url']}", file=out)
    code, removed = None, False
    try:
        token = api("POST", f"{base}/actions/runners/registration-token")["token"]
        code = session([f"{OWNER}/{repo}", run_id, label], token)
    finally:
        try:
            remove_runners(api, repo, label)
            removed = True
        except Refused as reason:
            print(f"This Mac may still be registered with {repo} ({reason}). Once GitHub answers: ./tools/mac-runner/mac_runner.py stop {repo}", file=out)
        if code == CLEAN_UP_FAILED:
            print(f"Not everything was cleared up on this Mac: ./tools/mac-runner/mac_runner.py stop {repo}", file=out)
        elif code != 0:
            print(f"The job didn't finish here. If its run is still waiting: gh run cancel {run_id} --repo {OWNER}/{repo}", file=out)
    if code != 0 or not removed:
        return 1
    for _ in range(24):   # GitHub closes the run a few seconds after its last job
        result = api("GET", f"{base}/actions/runs/{run_id}")
        if result["status"] == "completed":
            print(f"Result: {result['conclusion']}. This Mac is off again.", file=out)
            return 0 if result["conclusion"] == "success" else 1
        time.sleep(5)
    print("This Mac is off again. The run isn't finished yet; its page has the result.", file=out)
    return 1


def stop(api, repo, end_session=end_session, out=sys.stdout):
    settings(repo)
    try:
        end_session()
    finally:
        remove_runners(api, repo)
    print(f"Off: nothing runs here, and {repo} has no runner on this Mac.", file=out)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("command", choices=("start", "stop", "status", "check"))
    parser.add_argument("repo")
    parser.add_argument("job", nargs="?", help="start only")
    parser.add_argument("--ref", default="main", help="a branch of the repo itself (default: main)")
    arguments = parser.parse_args()
    if (arguments.command == "start") != (arguments.job is not None):
        parser.error("start takes a repo and a job; the others take a repo")
    try:
        if arguments.command == "start":
            return start(github, arguments.repo, arguments.job, arguments.ref)
        if arguments.command == "stop":
            stop(github, arguments.repo)
            return 0
        if arguments.command == "status":
            settings(arguments.repo)
            runners = our_runners(github, arguments.repo)
            print(f"on: {runners[0]['name']} is {runners[0]['status']}" if runners else "off")
            return 0
        problems, unread = check(github, arguments.repo, arguments.ref)
        print("\n".join(problems) or f"ok: every job in {arguments.repo}'s own workflows on {arguments.ref} asks for one of GitHub's "
              "runners, or for the one-time label a start gives it")
        for called in unread:
            print(f"not read, since it's another repo's: {called}")
        return 1 if problems else 0
    except Refused as reason:
        print(f"mac_runner: {reason}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main())
