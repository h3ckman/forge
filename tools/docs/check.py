#!/usr/bin/env python3
# SPDX-License-Identifier: MPL-2.0
"""Check a repo's docs against the Forge layout (D-46, forge docs/README.md, docs/plans/docs-check.md).

  check.py [REPO_ROOT] [--staged | --since REF] [--strict] [--max-lines 300] [--exempt GLOB ...]

Fail (exit 1):
  link        a relative Markdown link points at a file that isn't there
  conflict    a doc still has merge markers (<<<<<<< or >>>>>>>)
Warn (exit 0 unless --strict):
  length      a doc under docs/ is over --max-lines (logs, LICENSE, templates and generated docs exempt)
  status      a plan or decision has no status line
  plan-done   a plan's status says it's finished, but it isn't in docs/plans/done/
  outcome     a plan in docs/plans/done/ has no outcome line
  index       a decision or plan is missing from its README, or the README's status differs from the file's
  drift       a doc calls a decision "proposed" after the decision itself says otherwise
  readme      the README has a status line (a README says what the thing is and how to use it; progress
              goes in the roadmap and the log)
With --staged (the pre-commit hook) or --since REF (a pull request), also:
  related     a doc in docs/ or the README mentions a changed file (its path, folder, package or file name) but wasn't changed
  log         code changed but the repo's log didn't

Reads the files git tracks (so build output and ignored files are skipped). Links that leave the repo
(side-by-side repos) and web links are not checked, nor `images/…` links listed in an `images.json` beside
the doc (images a build pulls from another repo, as in docs/pitch). Inside GitHub Actions the findings are also printed
as annotations. Python 3 standard library only.
"""
from __future__ import annotations

import argparse
import fnmatch
import json
import os
import re
import subprocess
import sys
from pathlib import Path

FAIL = {"link", "conflict"}
SKIP_DIRS = {"third_party", "node_modules", "build", ".build", "DerivedData", "Pods", "vendor"}
DEFAULT_EXEMPT = ["docs/log/*", "docs/LICENSE*", "docs/templates/*"]
FROZEN = ("docs/log/", "docs/reports/", "docs/plans/done/", "docs/templates/")
LINK = re.compile(r"!?\[[^\]]*\]\(\s*(<[^>]*>|[^)\s]+)(?:\s+\"[^\"]*\")?\s*\)")
REF_DEF = re.compile(r"^\s{0,3}\[[^\]]+\]:\s*(\S+)")
INLINE_CODE = re.compile(r"(`+)(?:(?!\1).)+?\1")
STATUS = re.compile(r"^\s*(?:\*\*|_)?\s*Status\s*:", re.IGNORECASE)
OUTCOME = re.compile(r"^\s*(?:\*\*|_)?\s*Outcome\s*:", re.IGNORECASE)
FINISHED = re.compile(r"^(done|finished|landed|completed?|superseded|abandoned|dropped)\b", re.IGNORECASE)
GENERATED = re.compile(r"\bgenerated\b", re.IGNORECASE)
CONFLICT = re.compile(r"^(<{7}|>{7})( |$)")
README_STATUS = re.compile(r"^\s*(?:>\s*)?(?:\*\*|_)?\s*Status\b", re.IGNORECASE)
DECISION_ID = re.compile(r"^([A-Z]+-\d+)")
INDEX_FILES = {"README.md", "questions.md"}
# Top folders whose second level is a package or module that docs refer to by name.
PACKAGE_ROOTS = {"Packages", "Sources", "engines", "crates", "Extensions", "Examples", "services", "infra", "tools", "spec", "design"}
# File names too common to say which doc a change belongs to.
COMMON_NAMES = {"Package.swift", "Package.resolved", "Cargo.toml", "Cargo.lock", "main.swift", "Info.plist",
                "project.pbxproj", "LICENSE", "NOTICE.md", ".gitignore", ".gitattributes", "lib.rs", "mod.rs",
                "CHANGELOG.md", "README.md", "AGENTS.md", "CLAUDE.md"}


def git(root: Path, *args: str) -> str:
    return subprocess.run(["git", "-C", str(root), *args], check=True, capture_output=True, text=True).stdout


def markdown_files(root: Path) -> list[Path]:
    try:
        out = git(root, "ls-files", "-z", "--cached", "--others", "--exclude-standard", "--", "*.md")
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


def changed_files(root: Path, staged: bool, since: str | None) -> list[str] | None:
    if not staged and not since:
        return None
    try:
        out = git(root, "diff", "--cached", "--name-only") if staged else git(root, "diff", "--name-only", f"{since}...HEAD")
    except (OSError, subprocess.CalledProcessError):
        return None
    return [p for p in out.splitlines() if p]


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
            if not resolved.exists() and not pulled_image(path, file_part):
                report("link", path, n, f"broken link: {target}")


def pulled_image(path: Path, target: str) -> bool:
    """An image a build pulls from another repo, listed in an `images.json` beside the doc (docs/pitch)."""
    manifest = path.parent / "images.json"
    if not target.startswith("images/") or not manifest.exists():
        return False
    try:
        entries = json.loads(manifest.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return False
    return any(isinstance(e, dict) and e.get("file") == target.removeprefix("images/") for e in entries)


def status_value(lines: list[str]) -> tuple[int, str] | None:
    for i, line in enumerate(lines[:15]):
        if STATUS.match(line):
            return i + 1, line.split(":", 1)[1].lstrip("*_ \t")
    return None


def first_word(text: str) -> str:
    m = re.match(r"[A-Za-z-]+", text.strip(" *_"))
    return m.group(0).lower() if m else ""


def check_file(root: Path, path: Path, lines: list[str], args, report) -> None:
    rel = path.relative_to(root).as_posix()
    check_links(root, path, lines, report)
    for n, line in strip_code(lines):
        if CONFLICT.match(line):
            report("conflict", path, n, "merge marker left in the file")
            break

    if not rel.startswith("docs/"):
        return
    if (len(lines) > args.max_lines and not any(fnmatch.fnmatch(rel, g) for g in args.exempt)
            and not any(GENERATED.search(line) for line in lines[:6])):
        report("length", path, 1, f"{len(lines)} lines, over {args.max_lines}: split it or move history out")

    parts = rel.split("/")
    is_plan = len(parts) >= 3 and parts[1] == "plans" and path.name not in INDEX_FILES
    is_decision = len(parts) == 3 and parts[1] == "decisions" and path.name not in INDEX_FILES
    if not (is_plan or is_decision):
        return
    status = status_value(lines)
    if status is None:
        report("status", path, 1, f"{'plan' if is_plan else 'decision'} has no status line near the top (e.g. **Status:** in progress)")
        return
    if is_plan:
        in_done = len(parts) >= 4 and parts[2] == "done"
        if not in_done and FINISHED.match(status[1]):
            report("plan-done", path, status[0], "status says finished: add an **Outcome:** line and git mv it to docs/plans/done/")
        if in_done and not any(OUTCOME.match(line) for line in lines[:20]):
            report("outcome", path, 1, "finished plan has no **Outcome:** line near the top")


def check_indexes(root: Path, texts: dict[str, list[str]], report) -> dict[str, str]:
    """Decisions and plans against their READMEs. Returns each decision's status word by id."""
    statuses: dict[str, str] = {}
    index = texts.get("docs/decisions/README.md")
    for rel, lines in texts.items():
        parts = rel.split("/")
        if len(parts) != 3 or parts[1] != "decisions" or parts[2] in INDEX_FILES:
            continue
        m = DECISION_ID.match(parts[2])
        status = status_value(lines)
        if m and status:
            statuses[m.group(1)] = first_word(status[1])
        if index is None:
            continue
        rows = [line for line in index if f"]({parts[2]})" in line]
        if not rows:
            report("index", root / rel, 1, "not listed in docs/decisions/README.md")
        elif status:
            cells = [c.strip() for c in rows[0].split("|")]
            row_status = first_word(cells[-3]) if len(cells) >= 5 else ""
            if row_status and row_status != first_word(status[1]):
                report("index", root / rel, status[0], f"status is '{first_word(status[1])}' here but '{row_status}' in docs/decisions/README.md")
    plans = texts.get("docs/plans/README.md")
    if plans is not None:
        listed = "\n".join(plans)
        for rel in texts:
            parts = rel.split("/")
            if len(parts) == 3 and parts[1] == "plans" and parts[2] not in INDEX_FILES and f"({parts[2]})" not in listed:
                report("index", root / rel, 1, "not listed in docs/plans/README.md")
    return statuses


def check_drift(root: Path, texts: dict[str, list[str]], statuses: dict[str, str], report) -> None:
    settled = [i for i, s in statuses.items() if s and s != "proposed"]
    if not settled:
        return
    pattern = re.compile(r"\b(" + "|".join(map(re.escape, settled)) + r")\b\s*[,(]?\s*proposed\b", re.IGNORECASE)
    for rel, lines in texts.items():
        if rel.startswith(FROZEN):
            continue
        for n, line in strip_code(lines):
            m = pattern.search(line)
            if m:
                report("drift", root / rel, n, f"calls {m.group(1)} proposed; its file says {statuses[m.group(1)]}")


def check_changes(root: Path, texts: dict[str, list[str]], changed: list[str], report) -> None:
    code = [p for p in changed if not p.endswith(".md")]
    if not code:
        return
    touched = set(changed)
    mentions: dict[str, list[str]] = {}
    searchable = {rel: "\n".join(lines) for rel, lines in texts.items()
                  if (rel.startswith("docs/") or rel == "README.md") and not rel.startswith(FROZEN)}
    for path in code:
        parts = path.split("/")
        keys = {path}
        if len(parts) > 2:
            keys.add("/".join(parts[:-1]) + "/")  # its own folder
        if len(parts) > 2 and parts[0] in PACKAGE_ROOTS:
            keys.add("/".join(parts[:2]))  # its package, e.g. Packages/PrinterKit
        if parts[-1] not in COMMON_NAMES and "." in parts[-1]:
            keys.add(parts[-1])
        for rel, text in searchable.items():
            if rel not in touched and any(k in text for k in keys):
                mentions.setdefault(rel, []).append(path)
    for rel, paths in sorted(mentions.items()):
        shown = ", ".join(paths[:3]) + (f" and {len(paths) - 3} more" if len(paths) > 3 else "")
        report("related", root / rel, 1, f"mentions changed {shown}; does it need an update?")

    logs = [rel for rel in texts if rel.startswith("docs/log/") or rel == "docs/session-log.md"]
    if logs and not any(p.startswith("docs/log/") or p == "docs/session-log.md" for p in changed):
        report("log", root / sorted(logs)[-1], 1, "code changed but the log has no new entry")


def check_readme(root: Path, texts: dict[str, list[str]], report) -> None:
    """A README says what the thing is and how to use it, not how far along it is."""
    for n, line in enumerate(texts.get("README.md", []), 1):
        if README_STATUS.match(line):
            report("readme", root / "README.md", n, "status line in the README: progress goes in the roadmap and the log")
            break


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("root", nargs="?", default=".", help="repo root (default: current directory)")
    parser.add_argument("--staged", action="store_true", help="also check against the staged changes (pre-commit)")
    parser.add_argument("--since", metavar="REF", help="also check against the changes since REF (a pull request's base)")
    parser.add_argument("--strict", action="store_true", help="exit 1 on warnings too")
    parser.add_argument("--max-lines", type=int, default=300)
    parser.add_argument("--exempt", action="append", default=[], metavar="GLOB",
                        help="docs exempt from the length check, relative to the root (repeatable)")
    args = parser.parse_args()
    args.exempt = DEFAULT_EXEMPT + args.exempt
    root = Path(args.root).resolve()

    findings: list[tuple[str, str, int, str]] = []

    def report(kind: str, path: Path, line: int, message: str) -> None:
        findings.append((kind, path.relative_to(root).as_posix(), line, message))

    texts: dict[str, list[str]] = {}
    for path in markdown_files(root):
        lines = path.read_text(encoding="utf-8", errors="replace").splitlines()
        texts[path.relative_to(root).as_posix()] = lines
        check_file(root, path, lines, args, report)
    statuses = check_indexes(root, texts, report)
    check_drift(root, texts, statuses, report)
    check_readme(root, texts, report)
    changed = changed_files(root, args.staged, args.since)
    if changed:
        check_changes(root, texts, changed, report)

    annotate = os.environ.get("GITHUB_ACTIONS") == "true"
    failed = any(kind in FAIL or args.strict for kind, *_ in findings)
    for kind, rel, line, message in findings:
        level = "error" if (kind in FAIL or args.strict) else "warning"
        print(f"{rel}:{line}: {level} [{kind}] {message}")
        if annotate:
            print(f"::{level} file={rel},line={line},title=docs {kind}::{message}")
    if findings:
        errors = sum(1 for kind, *_ in findings if kind in FAIL or args.strict)
        print(f"docs check: {errors} error(s), {len(findings) - errors} warning(s) in {root.name}", file=sys.stderr)
    else:
        print(f"docs check: clean ({root.name})", file=sys.stderr)
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
