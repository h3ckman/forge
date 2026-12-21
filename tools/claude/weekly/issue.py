#!/usr/bin/env python3
# SPDX-License-Identifier: MPL-2.0
"""The weekly run's first job (docs/guides/weekly-run.md): finds the repo's open weekly-maintenance
issue, or creates it and its label, and hands its number to the report jobs. It is the one place
that opens the issue, so a repo's first run opens exactly one (h3ckman/forge#312).

  issue.py --slug <owner/name> [--output FILE]

Prints the number, and appends `number=<N>` to --output (the step's $GITHUB_OUTPUT).
"""
import argparse, os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import report  # noqa: E402


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("--slug", required=True, help="owner/name")
    parser.add_argument("--output", help="a file to append number=<N> to (the step's $GITHUB_OUTPUT)")
    args = parser.parse_args(argv)
    number = report.find_or_create_issue(args.slug)
    print(f"Weekly maintenance issue: #{number}")
    if args.output:
        with open(args.output, "a", encoding="utf-8") as f:
            f.write(f"number={number}\n")
    return 0


if __name__ == "__main__":
    sys.exit(main())
