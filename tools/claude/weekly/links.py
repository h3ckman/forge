#!/usr/bin/env python3
# SPDX-License-Identifier: MPL-2.0
"""The weekly run's links job (docs/guides/weekly-run.md): reports the web links in the repo's docs
that lychee couldn't reach, from lychee's JSON output. It changes nothing and never fails the run:
sites flake and rate-limit, so a broken link is a line for the plan pass, not a red run.

  links.py --lychee FILE --slug <owner/name> (--issue N | --dry-run) [--summary FILE]

FILE is `lychee --format json`'s output: its error_map and timeout_map, each {input file: [{url,
status: {text, code | details}, span: {line, column}}]}. A missing or unreadable file is a "Not
checked" line, since lychee itself failed.
"""
import argparse, json, os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import report  # noqa: E402

JOB = "links"
MAPS = ("error_map", "timeout_map")


def lines(result, root):
    """One line per broken link: where it is, the link, and lychee's reason."""
    out = []
    for kind in MAPS:
        for source, entries in sorted((result.get(kind) or {}).items()):
            where = os.path.relpath(source, root) if root and os.path.isabs(source) else source
            for e in sorted(entries, key=lambda e: ((e.get("span") or {}).get("line") or 0, e["url"])):
                status = e.get("status") or {}
                reason = status.get("text") or "no reason given"
                if status.get("details"):
                    reason += f" ({status['details']})"
                line = (e.get("span") or {}).get("line")
                at = f"{where}:{line}" if line else where
                out.append(f"**Link:** `{at}`, <{e['url']}>: {reason}.")
    return out


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("--lychee", required=True, help="lychee --format json's output")
    parser.add_argument("--root", help="the checkout lychee ran in, to shorten its file paths")
    parser.add_argument("--slug", required=True, help="owner/name")
    report.add_target(parser)
    args = parser.parse_args(argv)
    report.check_target(parser, args)
    try:
        with open(args.lychee, encoding="utf-8") as f:
            result = json.load(f)
    except (OSError, ValueError) as e:
        found = [f"**Not checked:** lychee left no report to read ({e})."]
    else:
        found = lines(result, args.root)
    text = report.body(JOB, "Web links lychee couldn't reach (nothing changed)", found)
    print(text)
    report.summarize(text, args.summary)
    if not args.dry_run:
        print("Report:", report.post(args.slug, args.issue, JOB, text))
    return 0


if __name__ == "__main__":
    sys.exit(main())
