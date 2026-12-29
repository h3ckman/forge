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
never printed or saved. check says whether any workflow, as merged, could send a pull request's job here.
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


class Refused(Exception):
    """Nothing was started; the message says why."""


def github(method, path, body=None):
    command = ["gh", "api", "--method", method, "-H", "X-GitHub-Api-Version: 2026-03-10", path]
    if body is not None:
        command += ["--input", "-"]
    done = subprocess.run(command, input=None if body is None else json.dumps(body), capture_output=True, text=True)
    if done.returncode:
        raise Refused(f"GitHub refused {method} {path}: {done.stderr.strip()}")
    return json.loads(done.stdout) if done.stdout.strip() else None


def settings(repo):
    if repo not in CONFIG["repos"]:
        raise Refused(f"{repo} isn't set up for this Mac; config.json has {', '.join(CONFIG['repos'])}")
    return CONFIG["repos"][repo]


def section(text, name, indent):
    """The lines under a YAML key at that indent, up to the next key as shallow. Enough for our own files."""
    match = re.search(rf"^ {{{indent}}}{name}:.*\n((?:(?: {{{indent + 1},}}.*)?\n)*)", text + "\n", re.MULTILINE)
    return match.group(1) if match else ""


def workflow_problems(files, mac_workflow):
    """Why a job of a pull request could reach this Mac, from the workflow files' text; [] when none could."""
    if mac_workflow not in files:
        return [f"{mac_workflow} not found"]
    problems = []
    for name, text in sorted(files.items()):
        text = re.sub(r"(^|\s)#.*", "", text)
        if OUR_LABELS.search(text):
            problems.append(f"{name} names a self-hosted label; only a start's one-time label may reach this Mac")
        if name != mac_workflow:
            if "inputs.runner" in text:
                problems.append(f"{name} reads the runner input; only {mac_workflow} may")
            continue
        if "inputs.runner" not in text:
            problems.append(f"{name} doesn't read the runner input, so its jobs can't run here")
        if "pull_request" in text:
            problems.append(f"{name} reads the runner input and mentions a pull request trigger")
        if re.search(r"^\s*runner:", section(section(text, "on", 0), "workflow_call", 2), re.MULTILINE):
            problems.append(f"{name} offers the runner input to workflows that call it")
    return problems


def check(api, repo, ref):
    base = f"repos/{OWNER}/{repo}"
    listing = api("GET", f"{base}/contents/.github/workflows?ref={ref}")
    files = {f["name"]: base64.b64decode(api("GET", f"{base}/contents/{f['path']}?ref={ref}")["content"]).decode()
             for f in listing if f["name"].endswith((".yml", ".yaml"))}
    problems = workflow_problems(files, settings(repo)["workflow"])
    for variable in api("GET", f"{base}/actions/variables?per_page=30")["variables"]:
        if OUR_LABELS.search(variable["value"]):
            problems.append(f"the repository variable {variable['name']} names a self-hosted label")
    return problems


def our_runners(api, repo):
    runners = api("GET", f"repos/{OWNER}/{repo}/actions/runners?per_page=100")["runners"]
    return [r for r in runners if r["name"].startswith(PREFIX)]


def remove_runners(api, repo, name=None):
    for runner in our_runners(api, repo):
        if name in (None, runner["name"]):
            api("DELETE", f"repos/{OWNER}/{repo}/actions/runners/{runner['id']}")


def outdated_files():
    """The installed files that are missing or differ from this checkout's."""
    return [name for name in ("gate.sh", "one-job.sh", "session.sh", "config.json")
            if not (INSTALLED / name).is_file() or not filecmp.cmp(HERE / name, INSTALLED / name, shallow=False)]


def run_session(arguments, token):
    return subprocess.run(["sudo", str(INSTALLED / "session.sh"), *arguments], input=token + "\n", text=True).returncode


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
    problems = check(api, repo, ref)
    if problems:
        raise Refused("the workflows aren't safe for this Mac: " + "; ".join(problems))
    if our_runners(api, repo):
        raise Refused(f"this Mac is already registered with {repo}: mac_runner.py stop {repo}")
    for run in api("GET", f"{workflow}/runs?branch={ref}&event=workflow_dispatch&per_page=20")["workflow_runs"]:
        if run["status"] != "completed":
            raise Refused(f"a run started by hand on {ref} isn't finished, and this one would cancel it: {run['html_url']}")
    authorize()

    label = PREFIX + secrets.token_hex(16)
    run = api("POST", f"{workflow}/dispatches", {"ref": ref, "inputs": {**repo_settings["jobs"][job], "runner": label}})
    run_id = str(run["workflow_run_id"])
    print(f"{repo}'s {job} job on {ref}, on this Mac: {run['html_url']}", file=out)
    passed = False
    try:
        token = api("POST", f"{base}/actions/runners/registration-token")["token"]
        passed = session([f"{OWNER}/{repo}", run_id, label], token) == 0
    finally:
        remove_runners(api, repo, label)
        if not passed:
            print(f"The job didn't run here. This Mac is off again. To drop the waiting run: gh run cancel {run_id} --repo {OWNER}/{repo}", file=out)
    if not passed:
        return 1
    for _ in range(24):   # GitHub closes the run a few seconds after its last job
        result = api("GET", f"{base}/actions/runs/{run_id}")
        if result["status"] == "completed":
            print(f"Result: {result['conclusion']}. This Mac is off again.", file=out)
            return 0 if result["conclusion"] == "success" else 1
        time.sleep(5)
    print("This Mac is off again. The run isn't finished yet; its page has the result.", file=out)
    return 1


def stop(api, repo, end_session=lambda: subprocess.run(["sudo", str(INSTALLED / "session.sh"), "--end"], check=True), out=sys.stdout):
    settings(repo)
    end_session()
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
        problems = check(github, arguments.repo, arguments.ref)
        print("\n".join(problems) or f"ok: no pull request job in {arguments.repo}'s workflows on {arguments.ref} can reach this Mac")
        return 1 if problems else 0
    except Refused as reason:
        print(f"mac_runner: {reason}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main())
