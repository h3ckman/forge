#!/usr/bin/env python3
# SPDX-License-Identifier: MPL-2.0
"""The weekly run's branches job (docs/guides/weekly-run.md): lists remote branches to look at,
and deletes nothing.

  branches.py --slug <owner/name> (--issue N | --dry-run) [--days 14] [--summary FILE]

- stale: no open PR and no commit for --days days;
- closed unmerged: its last PR was closed without merging, and none is open.
The default branch is left out. Prints the report and appends it to --summary; with --issue,
also writes it into that weekly-maintenance issue (issue.py finds or opens it). Exits 0 unless a
call fails.
"""
import argparse, datetime, os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import outside, report  # noqa: E402

JOB = "branches"
QUERY = """
query($owner: String!, $name: String!, $cursor: String) {
  repository(owner: $owner, name: $name) {
    defaultBranchRef { name }
    refs(refPrefix: "refs/heads/", first: 100, after: $cursor) {
      pageInfo { hasNextPage endCursor }
      nodes {
        name
        target { ... on Commit { committedDate } }
        associatedPullRequests(first: 20, orderBy: {field: CREATED_AT, direction: DESC}) {
          nodes { number state url }
        }
      }
    }
  }
}
"""


def branches(slug):
    """(default branch, [branch nodes]) through every page of refs."""
    owner, name = slug.split("/", 1)
    cursor, nodes, default = None, [], None
    while True:
        repo = outside.gh_graphql(QUERY, {"owner": owner, "name": name, "cursor": cursor})["repository"]
        default = (repo.get("defaultBranchRef") or {}).get("name")
        refs = repo["refs"]
        nodes += refs["nodes"]
        if not refs["pageInfo"]["hasNextPage"]:
            return default, nodes
        cursor = refs["pageInfo"]["endCursor"]


def check(slug, days):
    default, nodes = branches(slug)
    now = outside.now()
    stale, closed = [], []
    for b in sorted(nodes, key=lambda n: n["name"]):
        if b["name"] == default:
            continue
        prs = b["associatedPullRequests"]["nodes"]
        if any(p["state"] == "OPEN" for p in prs):
            continue
        committed = (b.get("target") or {}).get("committedDate")
        age = (now - datetime.datetime.fromisoformat(committed.replace("Z", "+00:00"))).days if committed else None
        last = prs[0] if prs else None
        if last and last["state"] == "CLOSED":
            closed.append(f"**Closed unmerged:** `{b['name']}`, [PR #{last['number']}]({last['url']}) closed without merging.")
        elif age is not None and age >= days:
            pr = f", its last PR [#{last['number']}]({last['url']}) merged" if last else ", no PR"
            stale.append(f"**Stale:** `{b['name']}`, last commit {age} days ago{pr}.")
    return stale + closed


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("--slug", required=True, help="owner/name")
    parser.add_argument("--days", type=int, default=14, help="days without a commit before a branch is stale")
    report.add_target(parser)
    args = parser.parse_args(argv)
    report.check_target(parser, args)
    lines = check(args.slug, args.days)
    text = report.body(JOB, f"Branches: stale after {args.days} days, or closed unmerged (nothing deleted)", lines)
    print(text)
    report.summarize(text, args.summary)
    if not args.dry_run:
        print("Report:", report.post(args.slug, args.issue, JOB, text))
    return 0


if __name__ == "__main__":
    sys.exit(main())
