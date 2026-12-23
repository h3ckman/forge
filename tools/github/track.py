#!/usr/bin/env python3
# SPDX-License-Identifier: MPL-2.0
"""Track a piece of work the Forge way (D-37, docs/guides/github.md), one command per step.

  track.py open  <repo> "<title>" --type task --area pi [--area ci] --size M
                 [--milestone "Forge 0.1 beta"] [--status Next|"In progress"] [--parent forge#50]
                 [--body-file what.md | --what "…" --done "…" --links "…"]
  track.py start <ref>                      # In progress + this week's iteration
  track.py note  <ref> ("<progress text>" | --file note.md)   # a dated progress comment
  track.py close <ref> (--did "…" | --file outcome.md) [--commits "abc123 def456"] [--followups "forge#12"]
                 [--docs "docs/…"] [--not-done "…"]      # work that lands with no PR
  track.py milestone <ref> "<milestone>"                  # e.g. "Kit 1.4"
  track.py goal  <ref> [--set --file done.md]            # print a /goal line from the issue's Done when list;
                                                          # --set replaces that list with the file's lines
  track.py status <ref> Backlog|Next|"In progress"|Done
  track.py dates <ref> --start 2026-12-14 --target 2027-01-10
  track.py land  <pr> [--dry-run]           # after a PR merges into the default branch: close the issues
                                            # it and its slices fix, note the ones they reference
  track.py sync [--apply]                   # fill missing Product and dates on every Project item, and list
                                            # In progress issues with no open PR and at least one PR merged
                                            # into its repo's default branch; --apply closes only those such
                                            # a PR closes (Fixes/Closes/Resolves), unless the issue was
                                            # reopened after that PR merged
  track.py lint [--repo forge-ios ...] [--apply] [--json]   # list open issues that break the rules in
                                            # docs/guides/github.md (issue type, parent, Project item,
                                            # milestone, labels.tsv); --apply fixes what it can infer
  track.py block <ref> --by <ref>           # <ref> waits on --by: GitHub's "blocked by", across repos too

Dates and Product take care of themselves (D-57): open sets Product from the repo, start sets
Start date (if empty), close sets Target date to the day it closed, and sync backfills items that
were closed some other way (a merged PR) from GitHub's own opened and closed dates.
Text with quotes, backticks, $ or line breaks, or more than a sentence, goes through --file.
Initiatives (label `initiative`, the Roadmap's rows) take their Start date and Status from their
sub-issues; every piece of work belongs to one (--parent).

<repo> is one of the family's repos in family.json ({repos}; owner {owner}), or owner/name.
Earlier names still work: {aliases}.
<ref> is forge#8, h3ckman/forge#8, or an issue URL. Prints the issue URL.
"""
import argparse, datetime, json, os, re, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from ghlib import (GhError, OWNER, PRODUCTS, REPO_ALIASES, REPOS, family_repos, full_repo, gh, graphql, labels_for,
                   load_labels, parse_ref, project, item_for, set_field, field_values)

TODAY = datetime.date.today().isoformat()
# Our issue types (docs/guides/github.md), by the name --type takes.
ISSUE_TYPES = {"task": "Task", "bug": "Bug", "feature": "Feature", "research": "Research", "docs": "Docs", "idea": "Idea"}


def body_from(a):
    if a.body_file:
        return open(a.body_file).read()
    parts = [f"**What and why:** {a.what}"]
    if a.done:
        parts.append("**Done when:**\n" + "\n".join(f"- [ ] {x.strip()}" for x in a.done.split(";") if x.strip()))
    if a.links:
        parts.append(f"**Links:** {a.links}")
    return "\n\n".join(parts)


def text_from(ap, a, name, value):
    """The text given inline as `name` or by --file, exactly one of them; a file's last line break is dropped."""
    if (value is None) == (a.file is None):
        ap.error(f"{a.cmd}: give {name} or --file <path>, one of them")
    if a.file is None:
        return value
    with open(a.file) as f:
        return f.read().rstrip("\n")


DONE_HEADING = re.compile(r"^(\*\*Done when:\*\*|#{2,4} Done when)$")
DONE_ITEM = re.compile(r"^\s*[-*] (?:\[([ xX])\] )?(.*\S)\s*$")


def done_when(body):
    """The body's Done when list: (lines, first item line, line after the list, [(ticked, text)]), or None."""
    lines = body.split("\n")
    for i, line in enumerate(lines):
        if DONE_HEADING.match(line.strip()):
            first = i + 1
            while first < len(lines) and not lines[first].strip():
                first += 1
            end, items = first, []
            while end < len(lines) and (m := DONE_ITEM.match(lines[end])):
                items.append((m.group(1) in ("x", "X"), m.group(2)))
                end += 1
            return lines, first, end, items
    return None


def goal_line(ref, title, items):
    return f"/goal {ref} {title.rstrip('.')}. Done when: {'; '.join(t for _, t in items)}."


def goal(repo, number, ref, set_file):
    issue = json.loads(gh("issue", "view", str(number), "-R", repo, "--json", "title,body"))
    found = done_when(issue["body"])
    if set_file:
        with open(set_file) as f:
            items = [((m.group(1) or " ") in "xX", m.group(2)) if (m := DONE_ITEM.match(l)) else (False, l.strip())
                     for l in f if l.strip()]
        new = [f"- [{'x' if t else ' '}] {x}" for t, x in items]
        if found:
            lines, first, end, _ = found
            body = "\n".join(lines[:first] + new + lines[end:])
        else:
            body = issue["body"].rstrip("\n") + "\n\n**Done when:**\n" + "\n".join(new)
        gh("issue", "edit", str(number), "-R", repo, "--body-file", "-", input=body)
        print(f"{ref}: Done when list set")
    elif not found or not found[3]:
        sys.exit(f"{ref} has no Done when list; give it one with: track.py goal {ref} --set --file <path>")
    else:
        items = found[3]
    print(goal_line(ref, issue["title"], items))


PR_FIELDS = "number,title,url,body,headRefName,mergedAt"
REF_WORDS = re.compile(r"\b(close[sd]?|fix(?:e[sd])?|resolve[sd]?|refs?)\b:?[ \t]+"
                       r"(https://github\.com/[\w.-]+/[\w.-]+/issues/\d+|(?:[\w.-]+/)?[\w.-]*#\d+)", re.I)


def references(text, repo):
    """{(owner/repo, number): closes} for each Fixes/Closes/Resolves (closes) or Refs line; '#N' is in `repo`."""
    out = {}
    for word, ref in REF_WORDS.findall(text or ""):
        target = (repo, int(ref[1:])) if ref.startswith("#") else parse_ref(ref)
        out[target] = out.get(target, False) or not word.lower().startswith("ref")
    return out


def pr_text(pr, repo):
    """The PR's body and its commit messages; only the body in a fork, whose commits name upstream's issues."""
    commits = [] if REPOS.get(repo.split("/")[1], {}).get("fork") else pr["commits"]
    return "\n".join([pr["body"] or ""] + [f"{c['messageHeadline']}\n{c['messageBody']}" for c in commits])


def landed_prs(repo, top, default):
    """The PR, then every PR merged into its branch and into theirs (an umbrella's slices), once each.

    Left out: a PR from the default branch (a "main into the umbrella" catch-up, which carries every
    commit of main's), and a PR merged after the top one (a later wave on a reused branch name)."""
    prs, seen, numbers, todo = [top], {top["baseRefName"], default}, {top["number"]}, [top["headRefName"]]
    while todo:
        branch = todo.pop(0)
        if branch in seen:
            continue
        seen.add(branch)
        listed = json.loads(gh("pr", "list", "-R", repo, "--base", branch, "--state", "merged", "--limit", "200",
                               "--json", PR_FIELDS))
        if len(listed) >= 200:
            print(f"warning: 200 or more PRs merged into {branch}; only the latest 200 were read", file=sys.stderr)
        for pr in listed:
            if pr["number"] in numbers or pr["headRefName"] == default or pr["mergedAt"] > top["mergedAt"]:
                continue
            numbers.add(pr["number"])
            # Commits one PR at a time: asked for in the list, they overrun GitHub's query limit.
            pr["commits"] = json.loads(gh("pr", "view", str(pr["number"]), "-R", repo, "--json", "commits"))["commits"]
            prs.append(pr)
            todo.append(pr["headRefName"])
    return prs


def land(repo, number, dry_run):
    """Close the issues a merged PR and its slices fix, note the ones they reference; skip what's done already."""
    top = json.loads(gh("pr", "view", str(number), "-R", repo, "--json",
                        PR_FIELDS + ",commits,state,mergeCommit,baseRefName"))
    ref = f"{repo}#{number}"
    if top["state"] != "MERGED":
        sys.exit(f"{ref} is {top['state'].lower()}, not merged: land runs after the merge")
    default = gh("repo", "view", repo, "--json", "defaultBranchRef", "-q", ".defaultBranchRef.name")
    if top["baseRefName"] != default:
        sys.exit(f"{ref} merged into {top['baseRefName']}, not {default}: land the PR that reaches {default}")
    day, sha = top["mergedAt"][:10], top["mergeCommit"]["oid"]
    marker = f"<!-- track.py land {ref} -->"
    targets = {}  # (repo, number) → [closes, the PR that names it]
    for pr in landed_prs(repo, top, default):
        for target, closes in references(pr_text(pr, repo), repo).items():
            seen = targets.setdefault(target, [closes, pr])
            seen[0] = seen[0] or closes
    for (trepo, tnum), (closes, via) in targets.items():
        tref = f"{trepo}#{tnum}"
        if trepo.split("/")[0].lower() != OWNER.lower():
            print(f"{tref}: skipped, not an {OWNER} repo")
            continue
        issue = json.loads(gh("api", f"repos/{trepo}/issues/{tnum}"))
        if "pull_request" in issue:
            print(f"{tref}: skipped, a pull request")
            continue
        initiative = "initiative" in {l["name"] for l in issue["labels"]}
        done = closes and not initiative
        if issue["state"] == "closed" and not closes:
            print(f"{tref}: skipped, already closed and only referenced")
            continue
        # An issue closed before keeps its own Target date; one this PR finishes gets the merge day.
        keep = ("Start date", "Target date") if issue["state"] == "closed" else ("Start date",)
        if marker in gh("api", "--paginate", f"repos/{trepo}/issues/{tnum}/comments", "--jq", ".[].body"):
            # A run that stopped after its comment may not have set the fields: finish them.
            p = project() if done and not dry_run else None
            if p and field_values(item_for(p, trepo, tnum)).get("Status") != "Done":
                fields(trepo, tnum, only_if_empty=keep, Status="Done", Iteration="current",
                       **{"Start date": day, "Target date": day})
                print(f"{tref}: already landed; set Done")
            else:
                print(f"{tref}: already landed")
            continue
        lines = [f"**Landed ({day}):** {top['title']} ({ref}, {top['url']}), merge commit {sha}."]
        if via is not top:
            lines.append(f"It came through {repo}#{via['number']}, {via['title']} ({via['url']}).")
        lines.append(marker)
        text = "\n".join(lines)
        verb = "close" if done and issue["state"] == "open" else "note"
        if dry_run:
            print(f"{tref}: would {verb}")
            continue
        if verb == "close":
            gh("issue", "close", str(tnum), "-R", trepo, "--reason", "completed", "--comment", text)
        else:
            gh("issue", "comment", str(tnum), "-R", trepo, "--body", text)
        if done:
            fields(trepo, tnum, only_if_empty=keep, Status="Done", Iteration="current",
                   **{"Start date": day, "Target date": day})
        print(f"{tref}: {'closed' if verb == 'close' else 'done' if done else 'noted'}")


def fields(repo, number, only_if_empty=(), **values):
    """Set project fields by name; names in only_if_empty keep a value that's already there."""
    p = project()
    if not p:
        print("  (no Forge project; fields skipped)")
        return
    item = item_for(p, repo, number)
    have = field_values(item) if only_if_empty else {}
    for k, v in values.items():
        if v is not None and not (k in only_if_empty and have.get(k)):
            set_field(p, item, k, v)


def sync(apply):
    """Fill missing Product, Start date and Target date on every issue in the Project, and list the open
    In progress issues that no open pull request references and that at least one PR merged into its repo's
    default branch references (a PR closed without merging doesn't count). With apply, close those that such a merged PR closes (Fixes/Closes/Resolves), as land would;
    a PR merged only into an integration branch doesn't count."""
    p = project()
    q = """query($login:String!,$c:String){ user(login:$login){ projectV2(number:%d){ items(first:100, after:$c){
        pageInfo{ hasNextPage endCursor } nodes{ id
        content{ ... on Issue{ number state createdAt closedAt repository{ name } labels(first:20){ nodes{ name } }
          subIssues(first:100){ nodes{ state createdAt closedAt } }
          closedByPullRequestsReferences(first:20, includeClosedPrs:true){ nodes{ url } }
          reopens: timelineItems(itemTypes:[REOPENED_EVENT], last:1){ nodes{ ... on ReopenedEvent{ createdAt } } }
          timelineItems(itemTypes:[CROSS_REFERENCED_EVENT], last:50){ pageInfo{ hasPreviousPage } nodes{ ... on CrossReferencedEvent{
            source{ ... on PullRequest{ number state url mergedAt baseRefName repository{ defaultBranchRef{ name } } } } } } } } }
        fieldValues(first:30){ nodes{
          ... on ProjectV2ItemFieldDateValue{ date field{ ... on ProjectV2FieldCommon{ name } } }
          ... on ProjectV2ItemFieldSingleSelectValue{ name field{ ... on ProjectV2FieldCommon{ name } } } } } } } } } }""" % p["number"]
    cursor, changed, finished, unsure = None, 0, [], []
    while True:
        page = graphql(q, login=OWNER, **({"c": cursor} if cursor else {}))["user"]["projectV2"]["items"]
        for it in page["nodes"]:
            c = it["content"]
            if not c or "number" not in c:
                continue
            have = {v["field"]["name"]: v.get("date") or v.get("name") for v in it["fieldValues"]["nodes"] if v and v.get("field")}
            want = {"Product": PRODUCTS.get(full_repo(c["repository"]["name"]).split("/")[1])}
            status = have.get("Status")
            if c["state"] == "CLOSED" or status in ("In progress", "Done"):
                want["Start date"] = c["createdAt"][:10]
            if c["state"] == "CLOSED" and c["closedAt"]:
                want["Target date"] = c["closedAt"][:10]
            rolled = set()
            if "initiative" in label_names(c):
                kids = c["subIssues"]["nodes"]
                if kids:
                    want["Start date"] = min(k["createdAt"] for k in kids)[:10]
                    rolled.add("Start date")
                if c["state"] == "CLOSED" and kids and all(k["closedAt"] for k in kids):
                    want["Target date"] = max(k["closedAt"] for k in kids)[:10]
                    rolled.add("Target date")
                if c["state"] != "CLOSED":
                    want["Status"] = "In progress" if any(k["state"] == "CLOSED" for k in kids) else "Next"
                    rolled.add("Status")
            for k, v in want.items():
                if v and (not have.get(k) or (k in rolled and have.get(k) != v)):
                    set_field(p, it["id"], k, v)
                    changed += 1
            timeline = c["timelineItems"]
            prs = {n["source"]["url"]: n["source"] for n in timeline["nodes"] if n and (n.get("source") or {}).get("url")}
            # A PR whose repo has no default branch (an empty repo) never counts as landed.
            landed = {u: pr for u, pr in prs.items() if pr["state"] == "MERGED"
                      and pr["baseRefName"] == ((pr["repository"] or {}).get("defaultBranchRef") or {}).get("name")}
            if (c["state"] == "OPEN" and status == "In progress" and "initiative" not in label_names(c)
                    and landed and not any(pr["state"] == "OPEN" for pr in prs.values())):
                closers = {n["url"] for n in c["closedByPullRequestsReferences"]["nodes"]} & set(landed)
                # GitHub closes an issue when its closing PR merges, so an open one was likely reopened on
                # purpose: only a closing PR merged after the last reopen still counts.
                reopened = max((n["createdAt"] for n in c["reopens"]["nodes"] if n), default="")
                closers = {u for u in closers if landed[u]["mergedAt"] > reopened}
                ref = (full_repo(c["repository"]["name"]), c["number"], it["id"], landed, closers, reopened)
                # Only the latest 50 references are read: with more, an older open PR could be missed.
                (unsure if timeline["pageInfo"]["hasPreviousPage"] else finished).append(ref)
        if not page["pageInfo"]["hasNextPage"]:
            break
        cursor = page["pageInfo"]["endCursor"]
    print(f"sync: {changed} field(s) filled")
    for repo, number, *_ in unsure:
        print(f"sync: {repo}#{number} has over 50 references; check it by hand (its latest pull requests have all merged)")
    if not finished:
        print("sync: no In progress issue has all its pull requests merged")
        return
    print(f"sync: {len(finished)} In progress issue(s) with no open pull request and one merged into the default branch:")
    for repo, number, item, prs, closers, reopened in finished:
        if closers:
            how = "closed by " + ", ".join(sorted(closers))
        elif reopened:
            how = f"reopened {reopened[:10]}, after its closing PR merged: left open"
        else:
            how = "only referenced (Refs): close it by hand if it's done"
        print(f"  {repo}#{number}: {', '.join(prs)}; {how}")
    if not apply:
        print("Close them with track.py land <pr> for the PR that finished each, or with sync --apply"
              " (which closes only those a merged PR closes).")
        return
    for repo, number, item, prs, closers, reopened in finished:
        if not closers:
            why = "it was reopened after its closing PR merged" if reopened else "no merged PR closes it"
            print(f"{repo}#{number}: left open, {why}")
            continue
        day = max(prs[u]["mergedAt"] for u in closers)[:10]
        gh("issue", "close", str(number), "-R", repo, "--reason", "completed", "--comment",
           f"**Done ({day}):** closed by {', '.join(sorted(closers))}, merged into the default branch; "
           "no open pull request references it. Closed by track.py sync --apply.")
        set_field(p, item, "Status", "Done")
        set_field(p, item, "Target date", day)
        print(f"{repo}#{number}: closed")


LINT_QUERY = """query($owner:String!,$name:String!,$c:String){ repository(owner:$owner,name:$name){
  milestones(states:OPEN){ totalCount } issueTypes(first:25){ nodes{ id name } }
  issues(states:OPEN, first:50, after:$c){ pageInfo{ hasNextPage endCursor } nodes{ id number url
    labels(first:30){ nodes{ name } } milestone{ title } parent{ id number repository{ nameWithOwner } }
    issueType{ name } %s } } } }"""
# Asked for only when the token can see the Project: a token that can't may be refused the whole query.
LINT_PROJECT = """projectItems(first:10){ nodes{ project{ id }
      fieldValueByName(name:"Status"){ ... on ProjectV2ItemFieldSingleSelectValue{ name } } } }"""
# Issues the rules don't cover: the weekly run's own report.
LINT_SKIP = {"weekly-maintenance"}
# Issue types that take no milestone (docs/guides/github.md, Milestones), as initiatives take none;
# release work takes its release's.
NO_MILESTONE = {"Research", "Idea"}
# The issue type --apply sets in place of an old `type:` label or a GitHub default label.
LABEL_TYPES = {**{f"type:{k}": v for k, v in ISSUE_TYPES.items()},
               "bug": "Bug", "enhancement": "Feature", "documentation": "Docs"}


def issue_type_ids(repo, types=None):
    """{issue type name: id} the repo offers (its owner's types); `types` is a query's issueTypes, if read."""
    if types is None:
        owner, name = repo.split("/")
        types = graphql("query($owner:String!,$name:String!){ repository(owner:$owner,name:$name){"
                        " issueTypes(first:25){ nodes{ id name } } } }", owner=owner, name=name)["repository"]["issueTypes"]
    return {t["name"]: t["id"] for t in (types or {}).get("nodes") or []}


def missing_types(ids):
    """Our issue types (ISSUE_TYPES) the account doesn't have yet."""
    return [t for t in ISSUE_TYPES.values() if t not in ids]



def lint_issues(repo, with_project):
    """(whether the repo has open milestones, {issue type name: id}, its open issues) for 'owner/name'."""
    owner, name = repo.split("/")
    query = LINT_QUERY % (LINT_PROJECT if with_project else "")
    cursor, issues = None, []
    while True:
        r = graphql(query, owner=owner, name=name, **({"c": cursor} if cursor else {}))["repository"]
        issues += r["issues"]["nodes"]
        if not r["issues"]["pageInfo"]["hasNextPage"]:
            return r["milestones"]["totalCount"] > 0, issue_type_ids(repo, r["issueTypes"]), issues
        cursor = r["issues"]["pageInfo"]["endCursor"]


def lint_project():
    """(the Forge project, None), or (None, the reason) when this token can't read it: the weekly
    run's token can't see a user's private Project."""
    try:
        p = project()
    except GhError as e:
        return None, f"the Forge Project can't be read with this token ({e})"
    return (p, None) if p else (None, "this token can't see the Forge Project")


def lint(repos, apply):
    """{'findings': [...], 'notChecked': [...]}: every open issue in `repos` that breaks the rules,
    each {'repo', 'number', 'url', 'problem', 'fixed'}; with apply, fixed is True where it was fixed."""
    table = load_labels()
    if apply:
        # Refused before anything is written: moving labels to types needs every type in place.
        for repo in repos:
            missing = missing_types(issue_type_ids(repo))
            if missing:
                sys.exit(f"lint --apply: {repo} has no issue type {', '.join(missing)}; the account's owner adds "
                         "them in github.com/settings › Planning › Issue types, then run it again. Nothing was changed.")
    p, why = lint_project()
    out = {"findings": [], "notChecked": []}
    if why:
        out["notChecked"].append(f"Project membership and Status: {why}")
    for repo in repos:
        has_milestones, _, issues = lint_issues(repo, p is not None)
        known = labels_for(repo, table)
        # A parent --apply can infer: the one parent every other issue in the same milestone shares.
        by_milestone = {}
        for i in issues:
            if i["milestone"] and i["parent"]:
                by_milestone.setdefault(i["milestone"]["title"], set()).add(i["parent"]["id"])
        for i in issues:
            names = {l["name"] for l in i["labels"]["nodes"]}
            if names & LINT_SKIP:
                continue

            def found(problem, fixed=False):
                out["findings"].append({"repo": repo, "number": i["number"], "url": i["url"],
                                        "problem": problem, "fixed": fixed})

            initiative = "initiative" in names
            kind = (i["issueType"] or {}).get("name")
            # Labels that say a type: the old `type:` labels and GitHub's defaults.
            typed = {l: LABEL_TYPES[l] for l in names - known if l in LABEL_TYPES}
            for label in sorted(names - known - set(typed)):
                found(f"label `{label}` isn't in labels.tsv")
            wanted = set(typed.values())
            if typed and len(wanted) == 1 and (kind is None or kind in wanted) and not initiative:
                new = next(iter(wanted))
                labels = ", ".join(f"`{l}`" for l in sorted(typed))
                if apply:
                    # Two calls: gh doesn't order one edit's updates, and the label goes only once the type is set.
                    try:
                        if kind is None:
                            gh("issue", "edit", str(i["number"]), "-R", repo, "--type", new)
                    except GhError as e:
                        found(f"label {labels}: setting issue type {new} failed, so the label stays ({e})")
                    else:
                        kind = new
                        gh("issue", "edit", str(i["number"]), "-R", repo,
                           *[x for l in sorted(typed) for x in ("--remove-label", l)])
                        found(f"label {labels}; issue type set to {new} and the label removed", True)
                else:
                    found(f"label {labels}: an issue type now ({new})")
            elif typed:
                labels = ", ".join(f"`{l}`" for l in sorted(typed))
                found(f"labels {labels} disagree with each other or with its issue type ({kind or 'none'})")
            if kind is None and not initiative and not typed:
                found("no issue type")
            if not i["parent"] and not initiative:
                # Never itself: a big issue whose own sub-issues share its milestone.
                parents = by_milestone.get((i["milestone"] or {}).get("title"), set()) - {i["id"]}
                if apply and len(parents) == 1:
                    graphql("mutation($p:ID!,$c:ID!){ addSubIssue(input:{issueId:$p,subIssueId:$c}){ issue{ number } } }",
                            p=next(iter(parents)), c=i["id"])
                    found(f"no parent; set to the one its milestone's issues share ({i['milestone']['title']})", True)
                else:
                    found("no parent (an initiative, or the release it ships in)")
            no_milestone = initiative or kind in NO_MILESTONE
            if i["milestone"] and no_milestone:
                what = "an initiative" if initiative else f"a {kind} issue"
                found(f"has milestone {i['milestone']['title']}, but {what} takes none")
            if p:
                item = next((it for it in i["projectItems"]["nodes"] if it["project"]["id"] == p["id"]), None)
                if not item:
                    if apply:
                        item_for(p, repo, i["number"])
                    found("not in the Forge Project" + ("; added" if apply else ""), apply)
                status = ((item or {}).get("fieldValueByName") or {}).get("name")
                if status in ("Next", "In progress") and has_milestones and not i["milestone"] and not no_milestone:
                    found(f"{status} with no milestone, in a repo with release milestones")
    return out


def print_lint(result, apply):
    """Print the findings, one a line; returns the exit code: 1 while any is left."""
    for line in result["notChecked"]:
        print(f"lint: not checked: {line}")
    left = [f for f in result["findings"] if not f["fixed"]]
    for f in result["findings"]:
        print(f"{'fixed' if f['fixed'] else 'lint'}: {f['repo']}#{f['number']}: {f['problem']}")
    print(f"lint: {len(left)} finding(s) left" + (f", {len(result['findings']) - len(left)} fixed" if apply else ""))
    return 1 if left else 0


def block(repo, number, by):
    """Mark repo#number as blocked by `by` (another issue, in any family repo)."""
    brepo, bnum = parse_ref(by)
    gh("issue", "edit", str(number), "-R", repo, "--add-blocked-by", f"https://github.com/{brepo}/issues/{bnum}")
    print(f"{repo}#{number}: blocked by {brepo}#{bnum}")


def label_names(c):
    return {l["name"] for l in c["labels"]["nodes"]}


def main():
    doc = __doc__.format(repos=", ".join(REPOS), owner=OWNER,
                         aliases=", ".join(f"{a} ({n})" for a, n in REPO_ALIASES.items()))
    ap = argparse.ArgumentParser(description=doc, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="cmd", required=True)
    o = sub.add_parser("open"); o.add_argument("repo"); o.add_argument("title")
    o.add_argument("--type", required=True, choices=list(ISSUE_TYPES), help="its issue type")
    o.add_argument("--area", action="append", default=[]); o.add_argument("--size", choices=["S", "M", "L"])
    o.add_argument("--milestone"); o.add_argument("--status", default="Backlog")
    o.add_argument("--parent", help="the initiative this belongs to, e.g. forge#50")
    o.add_argument("--body-file"); o.add_argument("--what", default=""); o.add_argument("--done", default=""); o.add_argument("--links", default="")
    s = sub.add_parser("start"); s.add_argument("ref")
    n = sub.add_parser("note"); n.add_argument("ref"); n.add_argument("text", nargs="?"); n.add_argument("--file")
    c = sub.add_parser("close"); c.add_argument("ref"); c.add_argument("--did"); c.add_argument("--file")
    c.add_argument("--commits", default=""); c.add_argument("--followups", default=""); c.add_argument("--docs", default="")
    c.add_argument("--not-done", default="")
    st = sub.add_parser("status"); st.add_argument("ref"); st.add_argument("value")
    d = sub.add_parser("dates"); d.add_argument("ref"); d.add_argument("--start"); d.add_argument("--target")
    la = sub.add_parser("land"); la.add_argument("pr"); la.add_argument("--dry-run", action="store_true")
    m = sub.add_parser("milestone"); m.add_argument("ref"); m.add_argument("name")
    g = sub.add_parser("goal"); g.add_argument("ref"); g.add_argument("--set", action="store_true"); g.add_argument("--file")
    sy = sub.add_parser("sync"); sy.add_argument("--apply", action="store_true")
    li = sub.add_parser("lint"); li.add_argument("--repo", action="append", default=[],
                                                 help="a family repo (repeatable); every public one by default")
    li.add_argument("--apply", action="store_true"); li.add_argument("--json", action="store_true")
    bl = sub.add_parser("block"); bl.add_argument("ref"); bl.add_argument("--by", required=True)
    a = ap.parse_args()
    if a.cmd == "note":
        a.text = text_from(ap, a, "the text", a.text)
    elif a.cmd == "close":
        a.did = text_from(ap, a, "--did", a.did)
    elif a.cmd == "goal" and a.set != bool(a.file):
        ap.error("goal: --set needs --file <path>, and --file needs --set")

    if a.cmd == "sync":
        sync(a.apply)
        return
    if a.cmd == "lint":
        repos = [full_repo(r) for r in a.repo] or family_repos(private=False)
        result = lint(repos, a.apply)
        if a.json:
            print(json.dumps(result, indent=2))
            return
        sys.exit(print_lint(result, a.apply))

    if a.cmd == "open":
        repo = full_repo(a.repo)
        kind = ISSUE_TYPES[a.type]
        if kind not in issue_type_ids(repo):
            sys.exit(f"open: {repo} has no issue type {kind}; the account's owner adds it in github.com/settings ›"
                     " Planning › Issue types. Nothing was created.")
        args = ["issue", "create", "-R", repo, "--title", a.title, "--body", body_from(a), "--type", kind]
        for x in a.area:
            args += ["--label", f"area:{x}"]
        if a.milestone:
            args += ["--milestone", a.milestone]
        url = gh(*args)
        number = int(url.rstrip("/").split("/")[-1])
        started = a.status == "In progress"
        fields(repo, number, Status=a.status, Size=a.size, Iteration="current" if started else None,
               Product=PRODUCTS.get(repo.split("/")[1]), **{"Start date": TODAY if started else None})
        if a.parent:
            prepo, pnum = parse_ref(a.parent)
            node = lambda r, n: gh("api", f"repos/{r}/issues/{n}", "-q", ".node_id")
            graphql("mutation($p:ID!,$c:ID!){ addSubIssue(input:{issueId:$p,subIssueId:$c}){ issue{ number } } }",
                    p=node(prepo, pnum), c=node(repo, number))
        print(url)
        return
    if a.cmd == "land":
        repo, number = parse_ref(a.pr)
        land(repo, number, a.dry_run)
        return
    repo, number = parse_ref(a.ref)
    ref = f"{repo}#{number}"
    if a.cmd == "start":
        fields(repo, number, only_if_empty=("Start date",), Status="In progress", Iteration="current",
               **{"Start date": TODAY})
        print(f"{ref}: In progress")
    elif a.cmd == "note":
        gh("issue", "comment", str(number), "-R", repo, "--body", f"**Progress ({TODAY}):** {a.text}")
        print(f"{ref}: noted")
    elif a.cmd == "close":
        lines = [f"**Done ({TODAY}):** {a.did}"]
        if a.commits:
            lines.append("**Commits:** " + ", ".join(a.commits.split()))
        if a.docs:
            lines.append(f"**Docs and decisions:** {a.docs}")
        if a.not_done:
            lines.append(f"**Not done:** {a.not_done}")
        if a.followups:
            lines.append(f"**Follow-ups:** {a.followups}")
        # A merged pull request may have closed it already (Fixes … in the PR); then only add the summary.
        if gh("issue", "view", str(number), "-R", repo, "--json", "state", "-q", ".state") == "CLOSED":
            gh("issue", "comment", str(number), "-R", repo, "--body", "\n".join(lines))
        else:
            gh("issue", "close", str(number), "-R", repo, "--reason", "completed", "--comment", "\n".join(lines))
        fields(repo, number, only_if_empty=("Start date",), Status="Done", Iteration="current",
               **{"Start date": TODAY, "Target date": TODAY})
        print(f"{ref}: closed")
    elif a.cmd == "milestone":
        gh("issue", "edit", str(number), "-R", repo, "--milestone", a.name)
        print(f"{ref}: milestone {a.name}")
    elif a.cmd == "goal":
        goal(repo, number, ref, a.file)
    elif a.cmd == "status":
        fields(repo, number, Status=a.value)
        print(f"{ref}: {a.value}")
    elif a.cmd == "block":
        block(repo, number, a.by)
    elif a.cmd == "dates":
        fields(repo, number, **{"Start date": a.start, "Target date": a.target})
        print(f"{ref}: dates set")


if __name__ == "__main__":
    try:
        main()
    except GhError as e:
        sys.exit(f"track.py: {e}")
