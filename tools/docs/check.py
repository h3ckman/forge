#!/usr/bin/env python3
# SPDX-License-Identifier: MPL-2.0
"""Check a repo's docs against the Forge layout (D-46, forge docs/README.md).

  check.py [REPO_ROOT] [--strict] [--max-lines 300] [--exempt GLOB ...]

Checks, as warnings (exit 0) unless --strict (exit 1 when there are any):
  link        a relative Markdown link points at a file that isn't there
  length      a doc under docs/ is over --max-lines (logs, LICENSE and generated docs exempt)
  status      a plan (docs/plans/) or decision (docs/decisions/) has no status line
  plan-done   a plan's status says it's finished, but it isn't in docs/plans/done/
  outcome     a plan in docs/plans/done/ has no outcome line

Reads the files git tracks (so build output and ignored files are skipped); without git it walks
the tree. Links that leave the repo (side-by-side repos) and web links are not checked. Inside
GitHub Actions the findings are also printed as annotations. Python 3 standard library only.
"""
from __future__ import annotations

import argparse
import fnmatch
import os
import re
import subprocess
import sys
from pathlib import Path

SKIP_DIRS = {"third_party", "node_modules", "build", ".build", "DerivedData", "Pods", "vendor"}
DEFAULT_EXEMPT = ["docs/log/*", "docs/LICENSE*", "docs/templates/*"]
LINK = re.compile(r"!?\[[^\]]*\]\(\s*(<[^>]*>|[^)\s]+)(?:\s+\"[^\"]*\")?\s*\)")
REF_DEF = re.compile(r"^\s{0,3}\[[^\]]+\]:\s*(\S+)")
INLINE_CODE = re.compile(r"(`+)(?:(?!\1).)+?\1")
STATUS = re.compile(r"^\s*(?:\*\*|_)?\s*Status\s*:", re.IGNORECASE)
OUTCOME = re.compile(r"^\s*(?:\*\*|_)?\s*Outcome\s*:", re.IGNORECASE)
FINISHED = re.compile(r"^(done|finished|landed|completed?|superseded|abandoned|dropped)\b", re.IGNORECASE)
GENERATED = re.compile(r"\bgenerated\b", re.IGNORECASE)
INDEX_FILES = {"README.md", "questions.md"}


def markdown_files(root: Path) -> list[Path]:
    try:
        out = subprocess.run(
            ["git", "-C", str(root), "ls-files", "-z", "--cached", "--others", "--exclude-standard", "--", "*.md"],
            check=True, capture_output=True, text=True,
        ).stdout
        files = [root / p for p in out.split("\0") if p]
    except (OSError, subprocess.CalledProcessError):
        files = list(root.rglob("*.md"))
    keep = []
    for f in files:
        parts = f.relative_to(root).parts[:-1]
        if any(p in SKIP_DIRS or (p.startswith(".") and p != ".github") for p in parts):
            continue
        if f.is_file():
            keep.append(f)
    return sorted(keep)


def strip_code(lines: list[str]) -> list[tuple[int, str]]:
    """Lines outside fenced code blocks, with inline code removed, numbered from 1."""
    result, fence = [], None
    for n, line in enumerate(lines, 1):
        m = re.match(r"^\s*(```+|~~~+)", line)
        if m:
            marker = m.group(1)[0] * 3
            if fence is None:
                fence = marker
            elif marker == fence:
                fence = None
            continue
        if fence is None:
            result.append((n, INLINE_CODE.sub("", line)))
    return result


def check_links(root: Path, path: Path, lines: list[str], report) -> None:
    for n, line in strip_code(lines):
        targets = [m.group(1) for m in LINK.finditer(line)]
        ref = REF_DEF.match(line)
        if ref:
            targets.append(ref.group(1))
        for target in targets:
            target = target.strip("<>").strip()
            if not target or "<" in target or "{" in target:
                continue  # placeholders in templates and examples
            if re.match(r"^[a-z][a-z0-9+.-]*:", target, re.IGNORECASE) or target.startswith(("#", "//")):
                continue  # web links, mailto:, anchors
            file_part = target.split("#", 1)[0].split("?", 1)[0]
            if not file_part:
                continue
            resolved = (root / file_part.lstrip("/")) if file_part.startswith("/") else (path.parent / file_part)
            resolved = Path(os.path.normpath(resolved))
            try:
                resolved.relative_to(root)
            except ValueError:
                continue  # another repo beside this one; not checkable here
            if not resolved.exists():
                report("link", path, n, f"broken link: {target}")


def is_exempt(rel: str, exempt: list[str]) -> bool:
    return any(fnmatch.fnmatch(rel, pattern) for pattern in exempt)


def check_file(root: Path, path: Path, args, report) -> None:
    rel = path.relative_to(root).as_posix()
    text = path.read_text(encoding="utf-8", errors="replace")
    lines = text.splitlines()
    check_links(root, path, lines, report)

    if not rel.startswith("docs/"):
        return
    head = lines[:15]
    if (len(lines) > args.max_lines and not is_exempt(rel, args.exempt)
            and not any(GENERATED.search(line) for line in lines[:6])):
        report("length", path, 1, f"{len(lines)} lines, over {args.max_lines}: split it or move history out")

    parts = rel.split("/")
    is_plan = len(parts) >= 3 and parts[1] == "plans" and path.name not in INDEX_FILES
    is_decision = len(parts) == 3 and parts[1] == "decisions" and path.name not in INDEX_FILES
    if not (is_plan or is_decision):
        return
    status = next(((i + 1, line) for i, line in enumerate(head) if STATUS.match(line)), None)
    if status is None:
        kind = "plan" if is_plan else "decision"
        report("status", path, 1, f"{kind} has no status line near the top (e.g. **Status:** in progress)")
        return
    if is_plan:
        in_done = len(parts) >= 4 and parts[2] == "done"
        value = status[1].split(":", 1)[1].lstrip("*_ \t")
        if not in_done and FINISHED.match(value):
            report("plan-done", path, status[0], "status says finished: add an **Outcome:** line and git mv it to docs/plans/done/")
        if in_done and not any(OUTCOME.match(line) for line in lines[:20]):
            report("outcome", path, 1, "finished plan has no **Outcome:** line near the top")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("root", nargs="?", default=".", help="repo root (default: current directory)")
    parser.add_argument("--strict", action="store_true", help="exit 1 when there are findings")
    parser.add_argument("--max-lines", type=int, default=300)
    parser.add_argument("--exempt", action="append", default=[], metavar="GLOB",
                        help="docs exempt from the length check, relative to the root (repeatable)")
    args = parser.parse_args()
    args.exempt = DEFAULT_EXEMPT + args.exempt
    root = Path(args.root).resolve()

    findings: list[tuple[str, str, int, str]] = []

    def report(kind: str, path: Path, line: int, message: str) -> None:
        findings.append((kind, path.relative_to(root).as_posix(), line, message))

    for path in markdown_files(root):
        check_file(root, path, args, report)

    annotate = os.environ.get("GITHUB_ACTIONS") == "true"
    level = "error" if args.strict else "warning"
    for kind, rel, line, message in findings:
        print(f"{rel}:{line}: [{kind}] {message}")
        if annotate:
            print(f"::{level} file={rel},line={line},title=docs {kind}::{message}")
    summary = f"docs check: {len(findings)} finding(s) in {root.name}"
    print(summary if findings else f"docs check: clean ({root.name})", file=sys.stderr)
    return 1 if (findings and args.strict) else 0


if __name__ == "__main__":
    sys.exit(main())
