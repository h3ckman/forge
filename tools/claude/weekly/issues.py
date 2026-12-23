#!/usr/bin/env python3
# SPDX-License-Identifier: MPL-2.0
"""The weekly run's issues job (docs/guides/weekly-run.md): reports the repo's open issues that break
the tracking rules (forge docs/guides/github.md), from `track.py lint --json`. It fixes nothing.

  issues.py --lint FILE [--lint-errors FILE] --slug <owner/name> (--issue N | --dry-run) [--summary FILE]

FILE is `track.py lint --repo <slug> --json`'s output (forge tools/github/track.py). One line per
issue, naming each rule it breaks; what the run's token couldn't read is a "Not checked" line. When
lint left no report, the whole check is one "Not checked" line, with the last line of its stderr.
Exits 0 unless a call fails: the findings are for the plan pass, never a red run.
"""
import argparse, json, os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import report  # noqa: E402

JOB = "issues"


def lines(result):
    """One line per issue with findings, in issue order, then one per part not checked."""
    by_issue = {}
    for f in result["findings"]:
        by_issue.setdefault((f["number"], f["url"]), []).append(f["problem"])
    out = [f"**Issue:** [#{number}]({url}): {'; '.join(problems)}." for (number, url), problems in sorted(by_issue.items())]
    out += [f"**Not checked:** {why}." for why in result["notChecked"]]
    return out


def lint_error(path):
    """The last line track.py lint wrote to stderr (its error), or None when there's none to read."""
    if not path:
        return None
    try:
        with open(path, encoding="utf-8") as f:
            errors = [l.strip() for l in f if l.strip()]
    except OSError:
        return None
    return errors[-1] if errors else None


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("--lint", required=True, help="track.py lint --json's output")
    parser.add_argument("--lint-errors", help="track.py lint's stderr, for the reason when it left no report")
    parser.add_argument("--slug", required=True, help="owner/name")
    report.add_target(parser)
    args = parser.parse_args(argv)
    report.check_target(parser, args)
    try:
        with open(args.lint, encoding="utf-8") as f:
            found = lines(json.load(f))
    except (OSError, ValueError) as e:
        found = [f"**Not checked:** lint failed ({lint_error(args.lint_errors) or e})."]
    text = report.body(JOB, "Issues that break the tracking rules (track.py lint; nothing changed)", found)
    print(text)
    report.summarize(text, args.summary)
    if not args.dry_run:
        print("Report:", report.post(args.slug, args.issue, JOB, text))
    return 0


if __name__ == "__main__":
    sys.exit(main())
