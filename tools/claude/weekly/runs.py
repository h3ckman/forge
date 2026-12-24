#!/usr/bin/env python3
# SPDX-License-Identifier: MPL-2.0
"""The weekly run's runs job (docs/guides/weekly-run.md): deletes the repo's old workflow runs on
branches that no longer exist.

  runs.py --slug <owner/name> (--issue N | --dry-run) [--days 14] [--limit 300] [--summary FILE]

A run is deleted when it has finished, finished more than --days days ago, ran in this repo (not a
fork's pull request), and its head branch is neither a branch nor a tag here now. Oldest first, at
most --limit a week, one second apart (GitHub's advice for many deletes), so the run's token stays
under its 1,000 calls an hour. With --dry-run it lists them and deletes nothing. A failed delete is
a line in the report, never a failure; a refusal (401 or 403) stops the deletes, since the rest
would be refused too. Prints the report and appends it to --summary; with --issue, also writes it
into that weekly-maintenance issue. Exits 0 unless listing the runs, branches or tags fails.
"""
import argparse, collections, datetime, os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import outside, report  # noqa: E402

JOB = "runs"
PAGE = 100
# GitHub returns at most 1,000 runs for a search with the created filter.
MAX_PAGES = 10
SHOWN_BRANCHES = 20


def finished_at(run):
    return datetime.datetime.fromisoformat(run["updated_at"].replace("Z", "+00:00"))


def old_runs(slug, cutoff):
    """Completed runs created on or before cutoff's day, through every page GitHub serves."""
    found = []
    for page in range(1, MAX_PAGES + 1):
        answer = outside.gh_api(f"repos/{slug}/actions/runs?created=%3C%3D{cutoff.date().isoformat()}&per_page={PAGE}&page={page}")
        runs = answer["workflow_runs"]
        found += runs
        if len(runs) < PAGE:
            break
    return found


def to_delete(slug, days):
    """(cutoff, runs to delete, oldest first)."""
    cutoff = outside.now() - datetime.timedelta(days=days)
    refs = {b["name"] for b in outside.gh_list(f"repos/{slug}/branches")}
    refs |= {t["name"] for t in outside.gh_list(f"repos/{slug}/tags")}
    gone = [r for r in old_runs(slug, cutoff)
            if r["status"] == "completed" and finished_at(r) < cutoff and r.get("head_branch")
            and (r.get("head_repository") or {}).get("full_name") == slug and r["head_branch"] not in refs]
    return cutoff, sorted(gone, key=lambda r: (finished_at(r), r["id"]))


def plural(n, word, words=None):
    return f"{n} {word}" if n == 1 else f"{n} {words or word + 's'}"


def delete(slug, runs):
    """Delete each run, one second apart. Returns (deleted runs, report lines for the failures)."""
    deleted, problems = [], []
    for i, run in enumerate(runs):
        if i:
            outside.pause(1)
        try:
            outside.gh_api(f"repos/{slug}/actions/runs/{run['id']}", "DELETE")
        except outside.OutsideError as e:
            if e.status in (401, 403):
                problems.append(f"**Not deleted:** the token was refused ({e}); the caller's weekly job needs `actions: write`.")
                break
            problems.append(f"**Not deleted:** run {run['id']} on `{run['head_branch']}`: {e}")
            continue
        deleted.append(run)
    return deleted, problems


def lines(runs, cutoff, verb, note=""):
    branches = collections.Counter(r["head_branch"] for r in runs)
    out = [f"**{verb}:** {plural(len(runs), 'run')} on {plural(len(branches), 'deleted branch', 'deleted branches')}, "
           f"each finished before {cutoff.date().isoformat()}{note}."]
    for name, count in sorted(branches.items(), key=lambda b: (-b[1], b[0]))[:SHOWN_BRANCHES]:
        out.append(f"`{name}`: {plural(count, 'run')}")
    if len(branches) > SHOWN_BRANCHES:
        out.append(f"and {len(branches) - SHOWN_BRANCHES} more branches")
    return out


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("--slug", required=True, help="owner/name")
    parser.add_argument("--days", type=int, default=14, help="days since a run finished before it's deleted")
    parser.add_argument("--limit", type=int, default=300, help="the most runs to delete in one week")
    report.add_target(parser)
    args = parser.parse_args(argv)
    report.check_target(parser, args)
    cutoff, runs = to_delete(args.slug, args.days)
    if args.dry_run:
        found = lines(runs, cutoff, "To delete", " (dry run: nothing deleted)")
    else:
        deleted, problems = delete(args.slug, runs[:args.limit])
        found = lines(deleted, cutoff, "Deleted") + problems
        if len(runs) > args.limit:
            found.append(f"**Left for next week:** {plural(len(runs) - args.limit, 'run')}, over this run's limit of {args.limit}.")
    found = found if runs else []
    text = report.body(JOB, f"Old runs: on deleted branches, finished more than {args.days} days ago", found)
    print(text)
    report.summarize(text, args.summary)
    if not args.dry_run:
        print("Report:", report.post(args.slug, args.issue, JOB, text))
    return 0


if __name__ == "__main__":
    sys.exit(main())
