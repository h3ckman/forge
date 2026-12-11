#!/usr/bin/env python3
# SPDX-License-Identifier: MPL-2.0
"""Track a piece of work the Forge way (D-37, docs/guides/github.md), one command per step.

  track.py open  <repo> "<title>" --type task --area pi [--area ci] --size M
                 [--milestone "Phase 0: Klipper on the Ender"] [--status Next|"In progress"]
                 [--body-file what.md | --what "…" --done "…" --links "…"]
  track.py start <ref>                      # In progress + this week's iteration
  track.py note  <ref> "<progress text>"    # a dated progress comment
  track.py close <ref> --did "…" [--commits "abc123 def456"] [--followups "forge#12"]
                 [--docs "docs/…"] [--not-done "…"]
  track.py status <ref> Backlog|Next|"In progress"|Done
  track.py dates <ref> --start 2026-12-14 --target 2027-01-10

<repo> is forge, forge-ios, forge-android, SlicerKit, ViewportKit, OrcaCore (owner h3ckman), or owner/name.
<ref> is forge#8, h3ckman/forge#8, or an issue URL. Prints the issue URL.
"""
import argparse, datetime, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from ghlib import OWNER, gh, parse_ref, project, item_for, set_field

TODAY = datetime.date.today().isoformat()


def body_from(a):
    if a.body_file:
        return open(a.body_file).read()
    parts = [f"**What and why:** {a.what}"]
    if a.done:
        parts.append("**Done when:**\n" + "\n".join(f"- [ ] {x.strip()}" for x in a.done.split(";") if x.strip()))
    if a.links:
        parts.append(f"**Links:** {a.links}")
    return "\n\n".join(parts)


def fields(repo, number, **values):
    p = project()
    if not p:
        print("  (no Forge project; fields skipped)")
        return
    item = item_for(p, repo, number)
    for k, v in values.items():
        if v is not None:
            set_field(p, item, k, v)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="cmd", required=True)
    o = sub.add_parser("open"); o.add_argument("repo"); o.add_argument("title")
    o.add_argument("--type", required=True, choices=["task", "bug", "feature", "research", "docs", "idea"])
    o.add_argument("--area", action="append", default=[]); o.add_argument("--size", choices=["S", "M", "L"])
    o.add_argument("--milestone"); o.add_argument("--status", default="Backlog")
    o.add_argument("--body-file"); o.add_argument("--what", default=""); o.add_argument("--done", default=""); o.add_argument("--links", default="")
    s = sub.add_parser("start"); s.add_argument("ref")
    n = sub.add_parser("note"); n.add_argument("ref"); n.add_argument("text")
    c = sub.add_parser("close"); c.add_argument("ref"); c.add_argument("--did", required=True)
    c.add_argument("--commits", default=""); c.add_argument("--followups", default=""); c.add_argument("--docs", default="")
    c.add_argument("--not-done", default="")
    st = sub.add_parser("status"); st.add_argument("ref"); st.add_argument("value")
    d = sub.add_parser("dates"); d.add_argument("ref"); d.add_argument("--start"); d.add_argument("--target")
    a = ap.parse_args()

    if a.cmd == "open":
        repo = a.repo if "/" in a.repo else f"{OWNER}/{a.repo}"
        args = ["issue", "create", "-R", repo, "--title", a.title, "--body", body_from(a), "--label", f"type:{a.type}"]
        for x in a.area:
            args += ["--label", f"area:{x}"]
        if a.milestone:
            args += ["--milestone", a.milestone]
        url = gh(*args)
        number = int(url.rstrip("/").split("/")[-1])
        fields(repo, number, Status=a.status, Size=a.size, Iteration="current" if a.status == "In progress" else None)
        print(url)
        return
    repo, number = parse_ref(a.ref)
    ref = f"{repo}#{number}"
    if a.cmd == "start":
        fields(repo, number, Status="In progress", Iteration="current")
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
        fields(repo, number, Status="Done", Iteration="current")
        print(f"{ref}: closed")
    elif a.cmd == "status":
        fields(repo, number, Status=a.value)
        print(f"{ref}: {a.value}")
    elif a.cmd == "dates":
        fields(repo, number, **{"Start date": a.start, "Target date": a.target})
        print(f"{ref}: dates set")


if __name__ == "__main__":
    main()
