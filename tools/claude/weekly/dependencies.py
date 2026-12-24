#!/usr/bin/env python3
# SPDX-License-Identifier: MPL-2.0
"""The weekly run's dependencies job (docs/guides/weekly-run.md, docs/plans/done/kit-1-4-0.md part A).

  dependencies.py --repo <checkout> --slug <owner/name> (--issue N | --dry-run) [--summary FILE]

Reports, and changes nothing in the repo:
- open Dependabot alerts, with severity and age;
- each rust-toolchain.toml against current stable Rust, when two or more releases behind;
- per Cargo workspace, what its rust-version holds back (cargo update --dry-run, with the
  resolver allowed past it), and hand-written upper bounds on dependencies;
- direct dependencies a major version behind crates.io;
- .claude/kit.json against the latest kit-v* release;
- workflow jobs on a macOS or xcode-* runner that still run on pull_request or push (D-70; but
  forge-ios's test job on every push to a pull request into main, and jobs guarded off pull
  requests by PR_GUARD's one form), or on an image older than GitHub's newest xcode-* image.

Prints the report and appends it to --summary; with --issue, also writes it into that
weekly-maintenance issue (issue.py finds or opens it). Exits 1 only for a critical or high alert open more than 7
days, or a toolchain 4 or more releases behind.
"""
import argparse, datetime, glob, json, os, re, sys, tomllib

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import outside, report, workflow_yaml  # noqa: E402

JOB = "dependencies"
KIT_REPO = "h3ckman/forge"
RUST_STABLE = "https://static.rust-lang.org/dist/channel-rust-stable.toml"
CRATE = "https://crates.io/api/v1/crates/{}"
RUNNER_IMAGES = "repos/actions/runner-images/contents/images/macos"
FLAG_BEHIND, FAIL_BEHIND = 2, 4
ALERT_DAYS = 7
SKIP_DIRS = {".git", "target", "node_modules", ".build", "build", "third_party"}
DEP_SECTIONS = ("dependencies", "dev-dependencies", "build-dependencies")
PR_TRIGGERS = ("pull_request", "pull_request_target", "push")


class Findings:
    def __init__(self):
        self.lines, self.failures = [], []

    def add(self, line, fails=None):
        if fails:
            line += " **Fails the run.**"
            self.failures.append(fails)
        self.lines.append(line)

    def unchecked(self, what, error):
        print(f"::warning::{what}: {error}", file=sys.stderr)
        self.add(f"**Not checked:** {what}: {error}")


def walk(repo, names):
    """Paths (relative to repo) of files with one of these names, outside build and vendored folders."""
    found = []
    for root, dirs, files in os.walk(repo):
        dirs[:] = sorted(d for d in dirs if d not in SKIP_DIRS and not d.startswith("."))
        found += [os.path.relpath(os.path.join(root, f), repo) for f in sorted(files) if f in names]
    return found


def version_tuple(text):
    m = re.match(r"v?(\d+)(?:\.(\d+))?(?:\.(\d+))?", text)
    return tuple(int(g) if g else 0 for g in m.groups()) if m else None


def compat_key(text):
    """Cargo's compatibility class: 1.4.2 -> (1,0,0), 0.29.1 -> (0,29,0), 0.0.3 -> (0,0,3)."""
    m = re.search(r"(\d+)(?:\.(\d+))?(?:\.(\d+))?", text)
    if not m:
        return None
    major, minor, patch = (int(g) if g else None for g in m.groups())
    if major:
        return (major, 0, 0)
    if minor:
        return (0, minor, 0)
    return (0, 0, patch or 0) if minor is not None else (0, 0, 0)


# ---- Dependabot alerts ----
def alerts(slug, findings):
    try:
        items = outside.gh_list(f"repos/{slug}/dependabot/alerts?state=open")
    except outside.OutsideError as e:
        if e.status == 403:
            findings.unchecked("Dependabot alerts", "not readable; the workflow's token needs vulnerability-alerts: read")
        else:
            findings.unchecked("Dependabot alerts", e)
        return
    now = outside.now()
    for a in sorted(items, key=lambda a: a["created_at"]):
        severity = (a.get("security_advisory") or {}).get("severity") or (a.get("security_vulnerability") or {}).get("severity", "unknown")
        created = datetime.datetime.fromisoformat(a["created_at"].replace("Z", "+00:00"))
        days = (now - created).days
        dep = a.get("dependency") or {}
        name = (dep.get("package") or {}).get("name", "?")
        ghsa = (a.get("security_advisory") or {}).get("ghsa_id", "")
        fails = severity in ("critical", "high") and days > ALERT_DAYS
        findings.add(f"**Alert, {severity}, open {days} days:** `{name}` in `{dep.get('manifest_path', '?')}`, "
                     f"[{ghsa or 'alert'}]({a.get('html_url', '')}).",
                     fails=fails and f"a {severity} alert open {days} days ({name})")


# ---- Rust ----
def stable_rust(agent):
    data = tomllib.loads(outside.fetch(RUST_STABLE, agent).decode("utf-8"))
    return data["pkg"]["rust"]["version"].split()[0]


def toolchains(repo, stable, findings):
    for path in walk(repo, {"rust-toolchain.toml", "rust-toolchain"}):
        with open(os.path.join(repo, path), "rb") as f:
            raw = f.read().decode("utf-8")
        try:
            channel = tomllib.loads(raw).get("toolchain", {}).get("channel")
        except tomllib.TOMLDecodeError:
            channel = raw.strip()   # the old one-line rust-toolchain file
        if not channel or not re.fullmatch(r"\d+\.\d+(\.\d+)?", channel):
            continue   # stable, beta and nightly-<date> aren't pins this job can compare
        pinned, current = version_tuple(channel), version_tuple(stable)
        behind = current[1] - pinned[1] if pinned[0] == current[0] else 100 * (current[0] - pinned[0])
        if behind >= FLAG_BEHIND:
            findings.add(f"**Toolchain:** `{path}` pins {channel}, {behind} releases behind stable {stable}.",
                         fails=behind >= FAIL_BEHIND and f"`{path}` {behind} releases behind")


def workspaces(repo):
    """(root folder, manifests in it) per Cargo workspace, and per package outside any workspace."""
    manifests = walk(repo, {"Cargo.toml"})
    parsed = {}
    for m in manifests:
        with open(os.path.join(repo, m), "rb") as f:
            parsed[m] = tomllib.load(f)
    roots = sorted(os.path.dirname(m) for m, d in parsed.items() if "workspace" in d)
    inside = lambda m, r: r == "" or m.startswith(r + os.sep)
    out = []
    for r in roots:
        nested = [o for o in roots if o != r and inside(o + os.sep + "x", r)]
        mine = [m for m in parsed if inside(m, r) and not any(inside(m, n) for n in nested)]
        out.append((r, {m: parsed[m] for m in mine}))
    for m, d in parsed.items():
        if not any(inside(m, r) for r in roots):
            out.append((os.path.dirname(m), {m: d}))
    return out


def rust_version(root_manifest):
    ws = root_manifest.get("workspace", {}).get("package", {})
    return ws.get("rust-version") or root_manifest.get("package", {}).get("rust-version")


UPDATE = re.compile(r"^\s*(Updating|Adding|Downgrading|Upgrading)\s+(\S+)\s+v(\S+)(?:\s+->\s+v(\S+))?")


def resolution(workspace, mode):
    code, err = outside.cargo_update_dry_run(workspace, mode)
    if code != 0:
        raise outside.OutsideError((err.strip().splitlines() or ["no output"])[-1])
    out = {}
    for line in err.splitlines():
        m = UPDATE.match(line)
        if m:
            verb, name, old, new = m.groups()
            out[name] = (old if new else None, new or old)
    return out


def held_back(repo, root, manifests, findings):
    root_manifest = manifests[os.path.join(root, "Cargo.toml") if root else "Cargo.toml"]
    pin = rust_version(root_manifest)
    if not pin:
        return
    where = f"`{root or '.'}/`"
    try:
        within = resolution(os.path.join(repo, root), "fallback")
        past = resolution(os.path.join(repo, root), "allow")
    except outside.OutsideError as e:
        findings.unchecked(f"cargo update --dry-run in {where}", e)
        return
    for name, (old, new) in sorted(past.items()):
        under = within[name][1] if name in within else old
        if under == new:
            continue
        if under is None:
            findings.add(f"**Held back by rust-version {pin}:** {where} `{name}` v{new} is added past it.")
        else:
            findings.add(f"**Held back by rust-version {pin}:** {where} `{name}` would take v{new} past it (v{under} under it).")


def direct_dependencies(manifests):
    """{(crate, requirement): manifest} for every versioned direct dependency."""
    out = {}
    for path, data in manifests.items():
        tables = [data.get(s, {}) for s in DEP_SECTIONS]
        tables.append(data.get("workspace", {}).get("dependencies", {}))
        for target in data.get("target", {}).values():
            tables += [target.get(s, {}) for s in DEP_SECTIONS]
        for table in tables:
            for key, spec in table.items():
                if isinstance(spec, str):
                    name, req = key, spec
                elif isinstance(spec, dict) and "version" in spec:
                    name, req = spec.get("package", key), spec["version"]
                else:
                    continue   # path, git or workspace = true: nothing on crates.io to compare
                out.setdefault((name, req), path)
    return out


def majors(manifests, agent, cache, findings):
    for (name, req), path in sorted(direct_dependencies(manifests).items()):
        if "<" in req:
            findings.add(f"**Capped by hand:** `{path}` holds `{name}` at `{req}`; the rule asks for an issue link beside it.")
        if name not in cache:
            try:
                crate = json.loads(outside.fetch(CRATE.format(name), agent))["crate"]
                cache[name] = crate.get("max_stable_version") or crate["max_version"]
            except outside.OutsideError as e:
                cache[name] = None
                findings.unchecked(f"`{name}` on crates.io", e)
        latest = cache[name]
        if latest and compat_key(req) and compat_key(latest) > compat_key(req):
            findings.add(f"**Major version behind:** `{path}` asks for `{name}` `{req}`; crates.io has {latest}.")


# ---- The kit ----
def kit(repo, findings):
    path = os.path.join(repo, ".claude", "kit.json")
    if not os.path.exists(path):
        findings.add("**Kit:** no `.claude/kit.json`; the repo hasn't taken a kit release (D-66).")
        return
    with open(path, encoding="utf-8") as f:
        pinned = json.load(f)["version"]
    try:
        releases = outside.gh_api(f"repos/{KIT_REPO}/releases?per_page=100")
    except outside.OutsideError as e:
        findings.unchecked("the latest kit release", e)
        return
    tags = [r["tag_name"][len("kit-v"):] for r in releases
            if r["tag_name"].startswith("kit-v") and not r.get("draft") and not r.get("prerelease")]
    if not tags:
        findings.unchecked("the latest kit release", f"no kit-v* release in {KIT_REPO}")
        return
    latest = max(tags, key=version_tuple)
    if version_tuple(pinned) < version_tuple(latest):
        findings.add(f"**Kit:** `.claude/kit.json` is {pinned}; the latest release is "
                     f"[kit-v{latest}](https://github.com/{KIT_REPO}/releases/tag/kit-v{latest}).")


# ---- Mac jobs (D-70) ----
MAC_LABEL = re.compile(r"\b(macos-[A-Za-z0-9.-]+|xcode-\d+)\b")


def newest_xcode_image():
    names = [i["name"] for i in outside.gh_api(RUNNER_IMAGES)]
    numbers = [int(m.group(1)) for n in names if (m := re.match(r"xcode-(\d+)\b", n))]
    if not numbers:
        raise outside.OutsideError(f"no xcode-* image listed in {RUNNER_IMAGES}")
    return max(numbers)


def strings(value):
    if isinstance(value, str):
        yield value
    elif isinstance(value, dict):
        for v in value.values():
            yield from strings(v)
    elif isinstance(value, list):
        for v in value:
            yield from strings(v)


def mac_labels(job):
    runs_on = list(strings(job.get("runs-on")))
    if any("matrix." in s for s in runs_on):
        runs_on += list(strings((job.get("strategy") or {}).get("matrix")))
    return sorted({m.group(1) for s in runs_on for m in MAC_LABEL.finditer(s)})


def triggers(workflow):
    on = workflow.get("on")
    if isinstance(on, str):
        return {on: None}
    if isinstance(on, list):
        return {t: None for t in on}
    return dict(on or {})


def allowed_pr_job(slug, job_id, on):
    """D-70's one exception: forge-ios's test job, on every push to a pull request into main (opened,
    synchronize and reopened, drafts included), as its required check."""
    if slug != "h3ckman/forge-ios" or job_id != "test" or "push" in on or "pull_request_target" in on:
        return False
    pr = on.get("pull_request") or {}
    return pr.get("branches") == ["main"] and set(pr.get("types") or []) == {"opened", "synchronize", "reopened"}


# The one guard that keeps a job off pull requests: an if: that starts with this, alone or followed
# by &&, with or without ${{ }}. Any other wording counts, and so does any ||, which could let the job
# run on a pull request anyway.
PR_GUARD = re.compile(r"github\.event_name\s*!=\s*'pull_request'(\s*&&.*)?")


def off_pull_requests(job):
    """Is the job guarded off pull requests by PR_GUARD's one form?"""
    text = " ".join(str(job.get("if") or "").split())
    if text.startswith("${{") and text.endswith("}}"):
        text = text[3:-2].strip()
    return "||" not in text and PR_GUARD.fullmatch(text) is not None


def mac_jobs(repo, slug, newest, findings):
    folder = os.path.join(repo, ".github", "workflows")
    files = sorted(glob.glob(os.path.join(folder, "*.yml")) + glob.glob(os.path.join(folder, "*.yaml")))
    workflows = {}
    for f in files:
        rel = os.path.relpath(f, repo)
        try:
            with open(f, encoding="utf-8") as fh:
                workflows[rel] = workflow_yaml.loads(fh.read()) or {}
        except workflow_yaml.YamlError as e:
            findings.unchecked(f"`{rel}`", e)
    mac = {rel: {j: mac_labels(job) for j, job in (w.get("jobs") or {}).items() if mac_labels(job)}
           for rel, w in workflows.items()}
    for rel, workflow in workflows.items():
        on = triggers(workflow)
        events = [t for t in PR_TRIGGERS if t in on]
        for job_id, job in (workflow.get("jobs") or {}).items():
            labels = mac.get(rel, {}).get(job_id)
            if labels and newest is not None and not any(
                    (m := re.fullmatch(r"xcode-(\d+)", label)) and int(m.group(1)) >= newest for label in labels):
                findings.add(f"**Mac image:** `{rel}` job `{job_id}` runs on {', '.join(labels)}; "
                             f"GitHub's newest is xcode-{newest}.")
            called = job.get("uses", "")
            called_mac = called.startswith("./") and mac.get(os.path.normpath(called.split("@")[0][2:]))
            on_prs = [e for e in events if not (e == "pull_request" and off_pull_requests(job))]
            if on_prs and (labels or called_mac) and not allowed_pr_job(slug, job_id, on):
                how = "runs on a Mac" if labels else f"calls `{called}`, whose jobs run on a Mac"
                findings.add(f"**Mac job on {' and '.join(on_prs)}:** `{rel}` job `{job_id}` {how} (D-70: "
                             f"releases, the weekly run and dispatch only).")


def check(repo, slug):
    findings, agent, crates = Findings(), outside.user_agent(slug), {}
    alerts(slug, findings)
    try:
        stable = stable_rust(agent)
    except (outside.OutsideError, KeyError, tomllib.TOMLDecodeError) as e:
        stable = None
        if walk(repo, {"rust-toolchain.toml", "rust-toolchain"}):
            findings.unchecked("current stable Rust", e)
    if stable:
        toolchains(repo, stable, findings)
    for root, manifests in workspaces(repo):
        held_back(repo, root, manifests, findings)
        majors(manifests, agent, crates, findings)
    kit(repo, findings)
    try:
        newest = newest_xcode_image()
    except outside.OutsideError as e:
        newest = None
        findings.unchecked("GitHub's newest xcode-* image", e)
    mac_jobs(repo, slug, newest, findings)
    return findings


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("--repo", required=True, help="the repo's checkout")
    parser.add_argument("--slug", required=True, help="owner/name, for its alerts and its issue")
    report.add_target(parser)
    args = parser.parse_args(argv)
    report.check_target(parser, args)
    findings = check(os.path.abspath(args.repo), args.slug)
    text = report.body(JOB, "Dependencies", findings.lines)
    print(text)
    report.summarize(text, args.summary)
    if not args.dry_run:
        print("Report:", report.post(args.slug, args.issue, JOB, text))
    if findings.failures:
        print("::error::The dependencies job fails: " + "; ".join(findings.failures), file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
