#!/usr/bin/env python3
# SPDX-License-Identifier: MPL-2.0
"""Check a repo's docs against the Forge layout (D-46, forge docs/README.md, docs/plans/docs-check.md).

  check.py [REPO_ROOT] [--staged | --since REF] [--strict] [--max-lines 700] [--exempt GLOB ...]

Fail (exit 1):
  link        a relative Markdown link points at a file that isn't there
  conflict    a doc still has merge markers (<<<<<<< or >>>>>>>)
Warn (exit 0 unless --strict):
  length      a doc under docs/ is over --max-lines, 700 by default (the rule's limit is about 1000 lines;
              LICENSE, templates and generated docs exempt)
  status      a plan or decision has no status line
  plan-done   a plan's status says it's finished, but it isn't in docs/plans/done/
  outcome     a plan in docs/plans/done/ has no outcome line
  index       a decision or plan is missing from its README, or the README's status differs from the file's
  drift       a doc calls a decision "proposed" after the decision itself says otherwise
  readme      the README has a status line (a README says what the thing is and how to use it; progress
              goes in the roadmap, issues and release notes)
With --staged (the pre-commit hook) or --since REF (a pull request), also:
  related     a doc in docs/ or the README mentions a changed file (its path, folder, package or file name) but wasn't changed

Reads the files git tracks (so build output and ignored files are skipped). Links that leave the repo
(side-by-side repos) and web links are not checked, nor `images/…` links listed in an `images.json` beside
the doc (images a build pulls from another repo, as in docs/pitch). Inside GitHub Actions the findings are also printed
as annotations. Python 3 standard library only.
"""
from __future__ import annotations

import argparse
import os
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

from checks import core  # noqa: E402
from checks.common import changed_files, markdown_files  # noqa: E402


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("root", nargs="?", default=".", help="repo root (default: current directory)")
    parser.add_argument("--staged", action="store_true", help="also check against the staged changes (pre-commit)")
    parser.add_argument("--since", metavar="REF", help="also check against the changes since REF (a pull request's base)")
    parser.add_argument("--strict", action="store_true", help="exit 1 on warnings too")
    parser.add_argument("--max-lines", type=int, default=700)
    parser.add_argument("--exempt", action="append", default=[], metavar="GLOB",
                        help="docs exempt from the length check, relative to the root (repeatable)")
    args = parser.parse_args()
    args.exempt = core.DEFAULT_EXEMPT + args.exempt
    root = Path(args.root).resolve()

    findings: list[tuple[str, str, int, str]] = []

    def report(kind: str, path: Path, line: int, message: str) -> None:
        findings.append((kind, path.relative_to(root).as_posix(), line, message))

    texts: dict[str, list[str]] = {}
    for path in markdown_files(root):
        lines = path.read_text(encoding="utf-8", errors="replace").splitlines()
        texts[path.relative_to(root).as_posix()] = lines
        core.check_file(root, path, lines, args, report)
    statuses = core.check_indexes(root, texts, report)
    core.check_drift(root, texts, statuses, report)
    core.check_readme(root, texts, report)
    changed = changed_files(root, args.staged, args.since)
    if changed:
        core.check_changes(root, texts, changed, report)

    annotate = os.environ.get("GITHUB_ACTIONS") == "true"
    failed = any(kind in core.FAIL or args.strict for kind, *_ in findings)
    for kind, rel, line, message in findings:
        level = "error" if (kind in core.FAIL or args.strict) else "warning"
        print(f"{rel}:{line}: {level} [{kind}] {message}")
        if annotate:
            print(f"::{level} file={rel},line={line},title=docs {kind}::{message}")
    if findings:
        errors = sum(1 for kind, *_ in findings if kind in core.FAIL or args.strict)
        print(f"docs check: {errors} error(s), {len(findings) - errors} warning(s) in {root.name}", file=sys.stderr)
    else:
        print(f"docs check: clean ({root.name})", file=sys.stderr)
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
