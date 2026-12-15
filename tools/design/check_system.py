#!/usr/bin/env python3
# SPDX-License-Identifier: MPL-2.0
"""Check Thingforge's iOS design system: python3 tools/design/check_system.py [swift] [tokens] [clean]

  swift   every ```swift block in design/systems/ios/ (the rules, guides, symbols and patterns)
          type-checks against the iOS 27.2 SDK; each block is a complete file
  tokens  every token in design/tokens/ios/ has a $type and a $description, its aliases resolve
          (against all of design/tokens/), and every value that isn't an alias names its public
          source in forge.source (the HIG page, or the SDK behaviour)
  clean   nothing from Apple's UI kit is in git: no .sketch files, no @2x renders, no kit-style
          component or colour-variable names (like "<Family>/Light/<...>"), no forge.kit sources

With --only a,b the swift check covers just those files (stems). Exits 1 if anything fails.
"""
from __future__ import annotations

import argparse
import concurrent.futures as cf
import json
import re
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SYSTEM = ROOT / "design/systems/ios"
TOKENS = ROOT / "design/tokens"
SDK_VERSION = "27.2"
SWIFT = re.compile(r"```swift\n(.*?)```", re.S)
ALIAS = re.compile(r"^\{([A-Za-z0-9_.]+)\}$")
# A design kit's naming: a family, an appearance, then more parts ("<Family>/Dark/<Size>/..."). Our own
# Sketch swatches ("Thingforge/<Appearance>/<Role>") are ours and allowed.
KIT_NAME = re.compile(r"\b(?!Thingforge/)[A-Z][A-Za-z ]+/(?:Light|Dark)(?: - [A-Za-z]+)?/[A-Za-z0-9]")


def typecheck(path: Path, sdk: str) -> tuple[str, int, list[str]]:
    blocks = SWIFT.findall(path.read_text())
    if not blocks:
        return path.stem, 0, []
    with tempfile.TemporaryDirectory() as tmp:
        files = []
        for i, block in enumerate(blocks, 1):
            f = Path(tmp) / f"block{i}.swift"
            f.write_text(block)
            files.append(str(f))
        # -disable-sandbox: swiftc runs SwiftUI's macro plugins under sandbox-exec, which can't
        # start inside an already-sandboxed shell. Type-checking runs only the SDK's own macros.
        res = subprocess.run(["xcrun", "-sdk", "iphoneos", "swiftc", "-typecheck", "-disable-sandbox",
                              "-target", f"arm64-apple-ios{SDK_VERSION}", "-sdk", sdk,
                              "-module-name", re.sub(r"\W", "", path.stem.title()) + "Guide", *files],
                             capture_output=True, text=True)
        errors = [re.sub(r"^.*/block(\d+)\.swift:", r"block \1, line ", l) for l in res.stderr.splitlines() if ": error:" in l]
        if res.returncode and not errors:
            errors = res.stderr.strip().splitlines()[-3:]
        return path.stem, len(blocks), errors


def check_swift(only: set[str] | None) -> tuple[int, list[str]]:
    sdk = subprocess.run(["xcrun", "--sdk", "iphoneos", "--show-sdk-path"], capture_output=True, text=True, check=True).stdout.strip()
    if f"iPhoneOS{SDK_VERSION}.sdk" not in sdk:
        return 0, [f"expected iPhoneOS{SDK_VERSION}.sdk, found {sdk}"]
    files = [p for p in sorted(SYSTEM.rglob("*.md")) if not only or p.stem in only]
    passed, errors = 0, []
    with cf.ThreadPoolExecutor(max_workers=6) as pool:
        for name, n, errs in pool.map(lambda p: typecheck(p, sdk), files):
            errors += [f"{name}: {' | '.join(errs[:4])}"] if errs else []
            passed += 0 if errs else n
    return passed, errors


def load_tokens() -> tuple[dict, set]:
    """Every token in design/tokens/ (path -> (node, file)), and the paths of those in ios/."""
    tokens, ios = {}, set()

    def walk(node: dict, path: list[str], inherited: str | None, file: Path) -> None:
        kind = node.get("$type", inherited)
        if "$value" in node:
            tokens[".".join(path)] = (dict(node, **{"$type": kind}), file)
            if "ios" in file.parts:
                ios.add(".".join(path))
            return
        for key, child in node.items():
            if not key.startswith("$") and isinstance(child, dict):
                walk(child, path + [key], kind, file)

    for file in sorted(TOKENS.rglob("*.tokens.json")):
        for key, child in json.loads(file.read_text()).items():
            if not key.startswith("$"):
                walk(child, [key], None, file)
    return tokens, ios


def check_tokens() -> tuple[int, list[str]]:
    tokens, ios = load_tokens()
    passed, errors = 0, []
    for path in sorted(ios):
        node, _ = tokens[path]
        problems = []
        if not node.get("$type"):
            problems.append("no $type")
        if not node.get("$description"):
            problems.append("no $description")
        ext = node.get("$extensions", {})
        alias = ALIAS.match(node["$value"]) if isinstance(node["$value"], str) else None
        if alias:
            seen, target = {path}, alias.group(1)
            while True:
                if target in seen or target not in tokens:
                    problems.append(f"alias {{{target}}} doesn't resolve")
                    break
                seen.add(target)
                nxt = tokens[target][0]["$value"]
                m = ALIAS.match(nxt) if isinstance(nxt, str) else None
                if not m:
                    break
                target = m.group(1)
        elif not ext.get("forge.source"):
            problems.append("a value with no forge.source")
        if node.get("$type") == "color" and not alias and set(ext.get("forge.modes", {})) != {"dark", "lightIncreasedContrast", "darkIncreasedContrast"}:
            problems.append("forge.modes needs dark and both increased-contrast values")
        errors += [f"{path}: {p}" for p in problems]
        passed += not problems
    return passed, errors


def check_clean() -> tuple[int, list[str]]:
    listed = subprocess.run(["git", "-C", str(ROOT), "ls-files", "--cached", "--others", "--exclude-standard"],
                            capture_output=True, text=True, check=True).stdout.split("\n")
    passed, errors = 0, []
    for name in filter(None, listed):
        path = ROOT / name
        if re.search(r"\.sketch$|@2x\.png$", name):
            errors.append(f"{name}: a kit file or render")
            continue
        if not path.is_file() or path.suffix not in {".md", ".json", ".swift", ".py", ".js", ".html", ".txt", ".css"}:
            continue
        text = path.read_text(errors="ignore")
        hit = KIT_NAME.search(text) or re.search(r'"forge\.kit"', text)
        if hit:
            errors.append(f"{name}: {hit.group(0)!r} looks kit-derived")
        else:
            passed += 1
    return passed, errors


def main(argv=None) -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("checks", nargs="*", default=["swift", "tokens", "clean"], help="swift, tokens, clean (default: all)")
    ap.add_argument("--only", help="comma-separated Markdown file stems for the swift check")
    args = ap.parse_args(argv)
    only = set(args.only.split(",")) if args.only else None
    runs = {"swift": lambda: check_swift(only), "tokens": check_tokens, "clean": check_clean}
    for name in args.checks:
        if name not in runs:
            ap.error(f"unknown check {name!r}")
    failed = False
    for name in args.checks:
        passed, errors = runs[name]()
        failed |= bool(errors)
        print(f"{'FAIL' if errors else 'PASS'} {name}: {passed} passed, {len(errors)} failed")
        for e in errors[:50]:
            print(f"  - {e}")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
