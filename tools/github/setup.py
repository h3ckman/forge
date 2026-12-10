#!/usr/bin/env python3
# SPDX-License-Identifier: MPL-2.0
"""Set up GitHub tracking for the Forge repos (D-37, docs/guides/github.md).

Idempotent: run it again after editing labels.tsv or backlog.json; existing
labels are updated, existing milestones and issues (matched by title) are left alone.

  python3 tools/github/setup.py            # show what it would do (no changes)
  python3 tools/github/setup.py --apply    # do it

Needs the GitHub CLI logged in as h3ckman with the project scope:
  gh auth refresh -h github.com -s project
"""
import json, os, subprocess, sys

HERE = os.path.dirname(os.path.abspath(__file__))
APPLY = "--apply" in sys.argv
OURS = ["h3ckman/forge", "h3ckman/forge-ios", "h3ckman/forge-android", "h3ckman/SlicerKit"]
FORK = "h3ckman/OrcaSlicer"


def gh(*args, input=None, check=True):
    r = subprocess.run(["gh", *args], input=input, capture_output=True, text=True)
    if check and r.returncode:
        raise RuntimeError(f"gh {' '.join(args)}\n{r.stderr.strip()}")
    return r.stdout.strip()


def do(desc, *args, input=None):
    print(("  ✓ " if APPLY else "  would: ") + desc)
    if APPLY:
        try:
            return gh(*args, input=input)
        except RuntimeError as e:
            print(f"    ! {e}".replace("\n", "\n      "))
    return None


data = json.load(open(os.path.join(HERE, "backlog.json")))
labels = [l.split("\t") for l in open(os.path.join(HERE, "labels.tsv")) if l.strip() and not l.startswith("#")]
repos = OURS + [FORK]

print("Checking gh…")
gh("auth", "status")

# ---------------------------------------------------------------- repo settings
for r in repos:
    print(f"\n{r}: settings")
    if r == FORK:
        do("enable Issues in the fork", "repo", "edit", r, "--enable-issues")
    do("wiki off", "repo", "edit", r, "--enable-wiki=false")
    do("secret scanning + push protection", "api", "-X", "PATCH", f"repos/{r}", "--input", "-", input=json.dumps(
        {"security_and_analysis": {"secret_scanning": {"status": "enabled"},
                                   "secret_scanning_push_protection": {"status": "enabled"}}}))
    do("Dependabot alerts", "api", "-X", "PUT", f"repos/{r}/vulnerability-alerts")
    do("Dependabot security updates", "api", "-X", "PUT", f"repos/{r}/automated-security-fixes")
    do("private vulnerability reporting", "api", "-X", "PUT", f"repos/{r}/private-vulnerability-reporting")
    if r in OURS:
        existing = json.loads(gh("api", f"repos/{r}/rulesets") or "[]")
        if not any(x.get("name") == "Protect main" for x in existing):
            do("ruleset 'Protect main' (no deletion, no force-push)", "api", "-X", "POST", f"repos/{r}/rulesets",
               "--input", "-", input=json.dumps({
                   "name": "Protect main", "target": "branch", "enforcement": "active",
                   "conditions": {"ref_name": {"include": ["~DEFAULT_BRANCH"], "exclude": []}},
                   "rules": [{"type": "deletion"}, {"type": "non_fast_forward"}]}))

# ---------------------------------------------------------------- labels
for r in repos:
    print(f"\n{r}: labels")
    for name, color, desc in labels:
        do(f"label {name}", "label", "create", name, "--color", color, "--description", desc, "--force", "-R", r)

# ---------------------------------------------------------------- milestones
for r, ms in data["milestones"].items():
    have = {m["title"] for m in json.loads(gh("api", f"repos/{r}/milestones?state=all&per_page=100") or "[]")}
    print(f"\n{r}: milestones")
    for title, desc in ms:
        if title not in have:
            do(f"milestone '{title}'", "api", "-X", "POST", f"repos/{r}/milestones", "-f", f"title={title}",
               "-f", f"description={desc}")

# ---------------------------------------------------------------- the Project
owner, ptitle = data["owner"], data["project"]
projects = json.loads(gh("project", "list", "--owner", owner, "--format", "json"))["projects"]
proj = next((p for p in projects if p["title"] == ptitle), None)
print(f"\nProject '{ptitle}'")
if proj is None:
    out = do(f"create the Project '{ptitle}'", "project", "create", "--owner", owner, "--title", ptitle, "--format", "json")
    proj = json.loads(out) if out else None
if proj:
    num = str(proj["number"])
    fields = json.loads(gh("project", "field-list", num, "--owner", owner, "--format", "json"))["fields"]
    if not any(f["name"] == "Size" for f in fields):
        do("field Size (S/M/L)", "project", "field-create", num, "--owner", owner, "--name", "Size",
           "--data-type", "SINGLE_SELECT", "--single-select-options", "S,M,L")
    for r in repos:
        do(f"link {r}", "project", "link", num, "--owner", owner, "--repo", r)

# ---------------------------------------------------------------- issues
print("\nIssues")
for it in data["issues"]:
    r, title = it["repo"], it["title"]
    try:
        found = json.loads(gh("issue", "list", "-R", r, "--state", "all", "--limit", "200",
                              "--search", f'in:title "{title}"', "--json", "title,url"))
    except RuntimeError:
        found = []   # issues not enabled yet (the fork, before --apply)
    url = next((f["url"] for f in found if f["title"] == title), None)
    if url:
        print(f"  = {r}: {title}")
        continue
    args = ["issue", "create", "-R", r, "--title", title, "--body", it["body"]]
    for l in it["labels"]:
        args += ["--label", l]
    if it.get("milestone"):
        args += ["--milestone", it["milestone"]]
    url = do(f"{r}: {title} [{it['state']}]", *args)
    if url and it["state"] == "closed":
        gh("issue", "close", url, "--reason", "completed", "--comment", it["close_comment"] or "Done.")
    if url and proj:
        gh("project", "item-add", str(proj["number"]), "--owner", owner, "--url", url, check=False)

print("\nDone." if APPLY else "\nNothing changed. Run with --apply to do it.")
print("By hand, once: in the Project, Workflows › 'Auto-add to project' for each repo, so new issues join it automatically.")
