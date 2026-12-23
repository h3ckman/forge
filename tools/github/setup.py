#!/usr/bin/env python3
# SPDX-License-Identifier: MPL-2.0
"""Set up GitHub tracking for the Forge repos (D-37, docs/guides/github.md).

Idempotent: safe to run again after editing labels.tsv or backlog.json. Existing labels
are updated; milestones, fields, and issues (matched by title) are created only if missing;
Project field values are (re)set from backlog.json.

  python3 tools/github/setup.py            # show what it would do (no changes)
  python3 tools/github/setup.py --apply    # do it

Needs the GitHub CLI logged in as h3ckman with the project scope:
  gh auth refresh -h github.com -s project
"""
import json, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from ghlib import (GhError, OWNER, PROJECT_TITLE, STATUSES, ITERATION_START, PRODUCTS, gh, graphql,
                   family_repos, load_labels, repo_name, project, item_for, set_field)

HERE = os.path.dirname(os.path.abspath(__file__))
APPLY = "--apply" in sys.argv
# The family's repos from family.json. Private ones get labels and the Project only: GitHub Free
# gives private repos no rulesets.
OURS = family_repos(fork=False, private=False)
FORKS = family_repos(fork=True, private=False)
REPOS = OURS + FORKS
PRIVATE = family_repos(private=True)
manual = []


def do(desc, fn, *args, **kw):
    print(("  ✓ " if APPLY else "  would: ") + desc)
    if APPLY:
        try:
            return fn(*args, **kw)
        except GhError as e:
            print(f"    ! {e}")
    return None


data = json.load(open(os.path.join(HERE, "backlog.json")))
labels = load_labels()

print("Checking gh…")
gh("auth", "status")

# ---------------------------------------------------------------- repo settings
for r in REPOS:
    print(f"\n{r}: settings")
    if r in FORKS:
        do("enable Issues in the fork", gh, "repo", "edit", r, "--enable-issues")
    do("wiki off", gh, "repo", "edit", r, "--enable-wiki=false")
    do("secret scanning + push protection", gh, "api", "-X", "PATCH", f"repos/{r}", "--input", "-", input=json.dumps(
        {"security_and_analysis": {"secret_scanning": {"status": "enabled"},
                                   "secret_scanning_push_protection": {"status": "enabled"}}}))
    do("Dependabot alerts", gh, "api", "-X", "PUT", f"repos/{r}/vulnerability-alerts")
    do("Dependabot security updates", gh, "api", "-X", "PUT", f"repos/{r}/automated-security-fixes")
    do("private vulnerability reporting", gh, "api", "-X", "PUT", f"repos/{r}/private-vulnerability-reporting")
    if r in OURS:
        existing = json.loads(gh("api", f"repos/{r}/rulesets") or "[]")
        if not any(x.get("name") == "Protect main" for x in existing):
            do("ruleset 'Protect main' (no deletion, no force-push)", gh, "api", "-X", "POST", f"repos/{r}/rulesets",
               "--input", "-", input=json.dumps({
                   "name": "Protect main", "target": "branch", "enforcement": "active",
                   "conditions": {"ref_name": {"include": ["~DEFAULT_BRANCH"], "exclude": []}},
                   "rules": [{"type": "deletion"}, {"type": "non_fast_forward"}]}))

# ---------------------------------------------------------------- labels
for r in REPOS + PRIVATE:
    print(f"\n{r}: labels")
    for name, color, desc, only in labels:
        if only and repo_name(r.split("/")[1]) not in only:
            continue
        do(f"label {name}", gh, "label", "create", name, "--color", color, "--description", desc, "--force", "-R", r)

# ---------------------------------------------------------------- milestones
for r, ms in data["milestones"].items():
    have = {m["title"] for m in json.loads(gh("api", f"repos/{r}/milestones?state=all&per_page=100") or "[]")}
    print(f"\n{r}: milestones")
    for title, desc in ms:
        if title not in have:
            do(f"milestone '{title}'", gh, "api", "-X", "POST", f"repos/{r}/milestones", "-f", f"title={title}",
               "-f", f"description={desc}")

# ---------------------------------------------------------------- the Project
print(f"\nProject '{PROJECT_TITLE}'")
proj = project()
if proj is None:
    do(f"create the Project '{PROJECT_TITLE}'", gh, "project", "create", "--owner", OWNER, "--title", PROJECT_TITLE)
    proj = project() if APPLY else None
if proj:
    num = str(proj["number"])
    do("private, with description and README", gh, "project", "edit", num, "--owner", OWNER, "--visibility", "PRIVATE",
       "--description", data["project_description"], "--readme", data["project_readme"])
    for r in REPOS + PRIVATE:
        do(f"link {r}", gh, "project", "link", num, "--owner", OWNER, "--repo", r)

    f = proj["fields"]
    want = [s[0] for s in STATUSES]
    if [o["name"] for o in f.get("Status", {}).get("options", [])] != want:
        opts = ",".join('{name:"%s",color:%s,description:"%s"}' % s for s in STATUSES)
        res = do(f"Status options: {' · '.join(want)}", graphql,
           'mutation($f:ID!){ updateProjectV2Field(input:{fieldId:$f, singleSelectOptions:[%s]}){ projectV2Field{ ... on ProjectV2SingleSelectField{ id } } } }' % opts,
           f=f["Status"]["id"])
        if APPLY and res is None:
            manual.append("Status field: options Backlog · Next · In progress · Done (in that order)")
    # Product options are only reported, never rewritten: replacing them would clear every item's Product.
    have_products = {o["name"] for o in f.get("Product", {}).get("options", [])}
    missing = sorted(set(PRODUCTS.values()) - have_products)
    if missing:
        manual.append("Product field: add or rename options to match family.json: " + ", ".join(missing))
    if f.get("Size", {}).get("dataType") == "SINGLE_SELECT":   # an earlier run made Size S/M/L; charts need a number
        do("replace Size (S/M/L) with a number field", gh, "project", "field-delete", "--id", f["Size"]["id"])
        f.pop("Size")
    if "Size" not in f:
        do("field Size (number: S=1, M=3, L=8)", gh, "project", "field-create", num, "--owner", OWNER, "--name", "Size", "--data-type", "NUMBER")
    for name in ("Start date", "Target date"):
        if name not in f:
            do(f"field {name}", gh, "project", "field-create", num, "--owner", OWNER, "--name", name, "--data-type", "DATE")
    if "Iteration" not in f:
        r = do("field Iteration (weekly, from %s)" % ITERATION_START, graphql,
               'mutation($p:ID!){ createProjectV2Field(input:{projectId:$p, dataType:ITERATION, name:"Iteration", iterationConfiguration:{startDate:"%s", duration:7, iterations:[]}}){ projectV2Field{ ... on ProjectV2IterationField{ id } } } }' % ITERATION_START,
               p=proj["id"])
        if APPLY and r is None:
            manual.append("Add a field 'Iteration' (Iteration type), 1 week, starting Monday %s" % ITERATION_START)
    proj = project() if APPLY else proj

# ---------------------------------------------------------------- issues and their Project fields
print("\nIssues")
for it in data["issues"]:
    r, title = it["repo"], it["title"]
    try:
        found = json.loads(gh("issue", "list", "-R", r, "--state", "all", "--limit", "200",
                              "--search", f'in:title "{title}"', "--json", "title,url,number"))
    except GhError:
        found = []
    hit = next((x for x in found if x["title"] == title), None)
    if hit:
        url, number = hit["url"], hit["number"]
        print(f"  = {r}#{number}: {title}")
        continue   # existing issue: its live Project fields belong to the work now, not to backlog.json
    else:
        args = ["issue", "create", "-R", r, "--title", title, "--body", it["body"]]
        for l in it["labels"]:
            # backlog.json predates issue types: its type:x labels become the issue's type.
            args += ["--type", l[5:].capitalize()] if l.startswith("type:") else ["--label", l]
        if it.get("milestone"):
            args += ["--milestone", it["milestone"]]
        url = do(f"{r}: {title} [{it['state']}]", gh, *args)
        if not url:
            continue
        number = int(url.rstrip("/").split("/")[-1])
        if it["state"] == "closed":
            gh("issue", "close", url, "--reason", "completed", "--comment", it["close_comment"] or "Done.")
    if APPLY and proj:
        try:
            item = item_for(proj, r, number)
            set_field(proj, item, "Status", it.get("status", "Backlog"))
            if it.get("size"):
                set_field(proj, item, "Size", it["size"])
            if it.get("status") in ("Done", "In progress"):
                set_field(proj, item, "Iteration", "current")
        except GhError as e:
            print(f"    ! fields for {r}#{number}: {e}")

print("\nDone." if APPLY else "\nNothing changed. Run with --apply to do it.")
print("\nBy hand, once (GitHub has no API for these): see docs/guides/github.md › 'Set up the Project views'.")
for m in manual:
    print("  - " + m)
