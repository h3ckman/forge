#!/usr/bin/env python3
# SPDX-License-Identifier: MPL-2.0
# /// script
# requires-python = ">=3.11"
# dependencies = [
#   "python-pptx>=1.0,<2",   # MIT
#   "markdown>=3.5,<4",      # BSD-3-Clause
#   "reportlab>=4.0,<5",     # BSD-3-Clause
#   "pypdfium2>=4.20,<6",    # Apache-2.0 or BSD-3-Clause
# ]
# ///
"""Check Thingforge's pitch kit: its sources in the private forge-business repo's docs/pitch and the files built from them (tools/pitch/README.md).

  uv run tools/pitch/check.py [--source DIR] [--out DIR] [--json]

Fails (exit 1) on:
  name      "Forge" as a product name (`\\bForge\\b`; "Thingforge", web addresses and lower-case repo names
            like forge-ios are fine) in the sources or the built deck, notes and summary
  image     an image the sources use that images.json doesn't list, or an images.json entry without
            file, what, licence or from
  draws-on  a `<!-- draws on: … -->` item that doesn't exist (repo-root relative; D-NN is docs/decisions/D-NN-*.md;
            forge-ios:/SlicerKit:/sampo-3d: paths are looked up in the side-by-side checkout when there is one)
  overflow  text estimated not to fit its box on a slide, or a summary longer than its pages (2 unless the
            front matter says `pages: N`)
  size      a built file over 10 MB
Warns on: a cited decision whose status is Open, a missing image file (drawn as a placeholder), an
images.json entry nothing uses, a built file that's missing.
build.py runs this after every build; run it alone to check without building.
"""
from __future__ import annotations

import argparse
import json
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import build  # noqa: E402

REPO = build.REPO
MAX_BYTES = 10 * 1024 * 1024
FORGE = re.compile(r"\bForge\b")
URL = re.compile(r"(?:https?://|www\.)\S+|\b[\w.-]+\.(?:app|com|org|dev)/\S*")
SIBLINGS = {"forge-ios", "forge-android", "SlicerKit", "sampo-3d", "ViewportKit", "OrcaCore"}
# The folders a repo may sit in: sampo-3d's is still ViewportKit until it's moved (forge#269).
FOLDERS = {"sampo-3d": ("ViewportKit", "sampo-3d"), "ViewportKit": ("ViewportKit", "sampo-3d")}


def forge_hits(text: str) -> list[tuple[int, str]]:
    """(line, excerpt) for every "Forge" used as a name, outside web addresses."""
    hits = []
    for n, line in enumerate(text.splitlines(), 1):
        scrubbed = URL.sub(lambda m: " " * len(m.group(0)), line)
        for m in FORGE.finditer(scrubbed):
            hits.append((n, line[max(0, m.start() - 30): m.end() + 30].strip()))
    return hits


def resolve_draws_on(item: str) -> tuple[bool | None, Path | None]:
    """Whether a `draws on` item exists: True, False, or None when it can't be checked here."""
    token = item.split()[0].split("#")[0].strip("`")
    if re.fullmatch(r"D-\d+", token):
        found = sorted((REPO / "docs/decisions").glob(f"{token}-*.md"))
        return (True, found[0]) if found else (False, None)
    repo, sep, path = token.partition(":")
    if sep and repo in SIBLINGS | {"forge"}:
        if repo == "forge":
            p = REPO / path
            return p.exists(), p
        for base in [root / name for name in FOLDERS.get(repo, (repo,)) for root in (REPO.parent, Path.home() / "Development")]:
            if (base / ".git").exists():
                return (base / path).exists(), base / path
        return None, None
    p = REPO / token
    return p.exists(), p


def decision_status(path: Path) -> str:
    for line in path.read_text(encoding="utf-8").splitlines()[:12]:
        m = re.match(r"\s*\*\*Status:\*\*\s*\**\s*(\w+)", line)
        if m:
            return m.group(1)
    return ""


def built_text(out: Path) -> tuple[dict[str, str], dict[str, int]]:
    """The text of the built files, by label, and their slide and page counts."""
    texts, counts = {}, {}
    deck = out / build.DECK_NAME
    if deck.exists():
        from pptx import Presentation

        prs = Presentation(str(deck))
        counts["slides"] = len(prs.slides)
        for i, slide in enumerate(prs.slides, 1):
            bits = []
            for shape in slide.shapes:
                if shape.has_text_frame:
                    bits.append(shape.text_frame.text)
                if getattr(shape, "has_table", False) and shape.has_table:
                    bits += [c.text for row in shape.table.rows for c in row.cells]
            if slide.has_notes_slide:
                bits.append(slide.notes_slide.notes_text_frame.text)
            texts[f"{build.DECK_NAME} slide {i}"] = "\n".join(bits)
    summary = out / build.SUMMARY_NAME
    if summary.exists():
        import pypdfium2 as pdfium

        pdf = pdfium.PdfDocument(str(summary))
        counts["pages"] = len(pdf)
        for i in range(len(pdf)):
            texts[f"{build.SUMMARY_NAME} page {i + 1}"] = pdf[i].get_textpage().get_text_range()
        pdf.close()
    return texts, counts


def run(source: Path, out: Path | None = None, layout=None, only: str | None = None, as_json=False) -> int:
    source = source.resolve()
    out = (out or source).resolve()
    errors: list[str] = []
    warns: list[str] = []
    rel = lambda p: str(p.relative_to(REPO)) if p.is_relative_to(REPO) else str(p)

    docs = []
    for name in ("deck.md", "executive-summary.md"):
        if only and (only == "deck") != (name == "deck.md"):
            continue
        p = source / name
        if p.exists():
            docs.append(build.parse(p))
        else:
            errors.append(f"{rel(p)}: missing")

    # name
    for d in docs:
        raw = build.COMMENT.sub(lambda m: "\n" * m.group(0).count("\n"), d.path.read_text(encoding="utf-8"))
        for n, ex in forge_hits(raw):
            errors.append(f"name: {rel(d.path)}:{n}: \"Forge\" as a name; say Thingforge (…{ex}…)")
    texts, counts = built_text(out)
    for label, t in texts.items():
        if only and ((only == "deck") != label.startswith(build.DECK_NAME)):
            continue
        for _, ex in forge_hits(t):
            errors.append(f"name: {label}: \"Forge\" as a name (…{ex}…)")

    # image
    manifest = build.load_manifest(source)
    listed = {}
    for k, e in enumerate(manifest):
        missing = [f for f in ("file", "what", "licence", "from") if not str(e.get(f, "")).strip()]
        if missing:
            errors.append(f"image: images.json entry {k + 1} ({e.get('file', '?')}): no {', '.join(missing)}")
        frm = str(e.get("from", ""))
        if frm and not re.match(r"^(forge-ios|forge):\S+", frm):
            errors.append(f"image: images.json {e.get('file')}: `from` should be forge-ios:<path> or forge:<path>")
        if e.get("file"):
            listed[e["file"]] = e
    used = set()
    for d in docs:
        for ref, line in d.images:
            key = build.manifest_key(ref)
            used.add(key)
            if key not in listed:
                errors.append(f"image: {rel(d.path)}:{line}: {ref} isn't listed in images.json")
            elif not (source / ref).exists():
                warns.append(f"image: {rel(d.path)}:{line}: {ref} isn't there (run build.py --pull); drawn as a placeholder")
    if not only:
        for f in listed:
            if f not in used:
                warns.append(f"image: images.json lists {f}, which nothing uses")

    # draws-on, and decisions still open
    for d in docs:
        for item, line in d.draws_on:
            ok, path = resolve_draws_on(item)
            if ok is False:
                errors.append(f"draws-on: {rel(d.path)}:{line}: {item!r} doesn't exist")
            elif ok is None:
                warns.append(f"draws-on: {rel(d.path)}:{line}: {item!r} not checked (its repo isn't checked out beside this one)")
            elif path and path.parent == REPO / "docs/decisions":
                status = decision_status(path)
                if status.lower() == "open":
                    warns.append(f"decision: {rel(d.path)}:{line}: {path.stem[:4].rstrip('-')} is Open; "
                                 "don't describe it as settled")

    # overflow
    if layout is None:
        layout = []
        if only in (None, "deck") and (source / "deck.md").exists():
            layout += build.build_deck(source, None)
        if only in (None, "summary") and (source / "executive-summary.md").exists():
            layout += [p for p in build.build_summary(source, None) if "page" in p[1] or "too big" in p[1]]
    for level, msg in layout:
        if level == "error":
            errors.append(f"overflow: {msg}")
        elif "placeholder" not in msg:
            warns.append(f"layout: {msg}")

    # size
    for name in (build.DECK_NAME, build.SUMMARY_NAME):
        if only and (only == "deck") != (name == build.DECK_NAME):
            continue
        p = out / name
        if not p.exists():
            warns.append(f"size: {rel(p)} hasn't been built")
        elif p.stat().st_size > MAX_BYTES:
            errors.append(f"size: {rel(p)} is {p.stat().st_size / 1e6:.1f} MB, over 10 MB")

    if as_json:
        print(json.dumps({"errors": errors, "warnings": warns, **counts}, indent=1))
    else:
        for w in warns:
            print(f"warn: {w}")
        for e in errors:
            print(f"FAIL: {e}")
        summary = ", ".join(f"{v} {k}" for k, v in counts.items())
        print(f"pitch check: {len(errors)} failures, {len(warns)} warnings" + (f" ({summary})" if summary else ""))
    return 1 if errors else 0


def main(argv=None) -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--source", type=Path, default=REPO.parent / "forge-business/docs/pitch")
    ap.add_argument("--out", type=Path, help="where the built files are (default: --source)")
    ap.add_argument("--only", choices=["deck", "summary"])
    ap.add_argument("--json", action="store_true", help="print the findings and the slide and page counts as JSON")
    a = ap.parse_args(argv)
    return run(a.source, a.out, only=a.only, as_json=a.json)


if __name__ == "__main__":
    sys.exit(main())
