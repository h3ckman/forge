#!/usr/bin/env python3
# SPDX-License-Identifier: MPL-2.0
# /// script
# requires-python = ">=3.11"
# dependencies = [
#   "python-pptx>=1.0,<2",   # MIT
#   "pypdfium2>=4.20,<6",    # Apache-2.0 or BSD-3-Clause
#   "pillow>=10",            # MIT-CMU (HPND)
# ]
# ///
"""PNG previews of the built pitch kit, to look at before anyone else does (tools/pitch/README.md).

  uv run tools/pitch/preview.py [--out DIR] [--to DIR]

Renders OUT/Thingforge-executive-summary.pdf page by page (PDFium, exact) and draws a rough picture of each
slide of OUT/Thingforge-deck.pptx (shapes, pictures, tables and wrapped text in Helvetica; nothing in the
sandbox renders PPTX, so this only approximates Keynote: no italics, dashes or font fallback). A red frame
marks a text box whose text runs past its bottom. OUT defaults to ../forge-business/docs/pitch, TO to $TMPDIR/pitch-preview.
"""
from __future__ import annotations

import argparse
import io
import os
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import build  # noqa: E402

DPI = 110
A = "{http://schemas.openxmlformats.org/drawingml/2006/main}"
FONTS = [("/System/Library/Fonts/Helvetica.ttc", 0, 1), ("/Library/Fonts/Arial.ttf", 0, 0)]


def font(size_pt: float, bold: bool):
    from PIL import ImageFont

    px = max(1, int(size_pt * DPI / 72))
    for path, regular, bold_index in FONTS:
        if Path(path).exists():
            return ImageFont.truetype(path, px, index=bold_index if bold else regular)
    return ImageFont.load_default(px)


def rgb(colour, default="#000000") -> str:
    try:
        return "#" + str(colour.rgb)
    except Exception:
        return default


def draw_text(d, sh, x, y, w, h):
    lines = []          # (words, size, align, indent, bullet) or (None, space_after)
    for p in sh.text_frame.paragraphs:
        runs = [(r.text, r.font.size.pt if r.font.size else 18, bool(r.font.bold), rgb(r.font.color)) for r in p.runs]
        if not runs:
            continue
        size = runs[0][1]
        pPr = p._p.pPr
        bullet = pPr is not None and pPr.find(f"{A}buChar") is not None
        indent = int(int(pPr.get("marL", 0)) / 914400 * DPI) if bullet else 0
        words = [(wd, s, b, c) for t, s, b, c in runs for wd in t.replace("\n", " ").split(" ")]
        cur, cw, first = [], 0.0, True
        for wd, s, b, c in words:
            f = font(s, b)
            if cur and cw + f.getlength(wd) > w - indent:
                lines.append((cur, size, p.alignment, indent, bullet and first))
                first, cur, cw = False, [], 0.0
            cur.append((wd + " ", f, c))
            cw += f.getlength(wd + " ")
        if cur:
            lines.append((cur, size, p.alignment, indent, bullet and first))
        lines.append((None, p.space_after.pt if p.space_after is not None else 0, None, 0, False))
    lh = lambda ln: ln[1] * (1.08 if ln[0] else 1) * DPI / 72
    total = sum(lh(ln) for ln in lines[:-1])
    anchor = str(sh.text_frame.vertical_anchor)
    ty = y + (h - total) / 2 if "MIDDLE" in anchor else y + h - total if "BOTTOM" in anchor else y
    for ln in lines:
        if ln[0] is not None:
            width = sum(f.getlength(t) for t, f, _ in ln[0])
            align = str(ln[2])
            tx = x + (w - width) / 2 if "CENTER" in align else x + w - width if "RIGHT" in align else x + ln[3]
            if ln[4]:
                d.text((x + ln[3] * 0.3, ty), "•", font=ln[0][0][1], fill=ln[0][0][2])
            for t, f, c in ln[0]:
                d.text((tx, ty), t, font=f, fill=c)
                tx += f.getlength(t)
        ty += lh(ln)
    if ty > y + h + 2:
        d.rectangle([x, y, x + w, y + h], outline="#ff0000", width=3)


def preview_deck(path: Path, to: Path) -> int:
    from PIL import Image, ImageDraw
    from pptx import Presentation
    from pptx.enum.shapes import MSO_SHAPE_TYPE

    prs = Presentation(str(path))
    px = lambda e: int(e / 914400 * DPI)
    W, H = px(prs.slide_width), px(prs.slide_height)
    for i, slide in enumerate(prs.slides, 1):
        try:
            bg = rgb(slide.background.fill.fore_color, "#ffffff")
        except Exception:
            bg = "#ffffff"
        im = Image.new("RGB", (W, H), bg)
        d = ImageDraw.Draw(im)
        for sh in slide.shapes:
            x, y, w, h = px(sh.left), px(sh.top), px(sh.width), px(sh.height)
            if sh.shape_type == MSO_SHAPE_TYPE.PICTURE:
                pic = Image.open(io.BytesIO(sh.image.blob)).convert("RGBA").resize((max(1, w), max(1, h)))
                im.paste(pic, (x, y), pic)
                continue
            if getattr(sh, "has_table", False) and sh.has_table:
                rows = list(sh.table.rows)
                widths = [px(c.width) for c in sh.table.columns]
                cy, rh = y, h / len(rows)
                for r, row in enumerate(rows):
                    cx = x
                    for c, cell in enumerate(row.cells):
                        d.rectangle([cx, cy, cx + widths[c], cy + rh], fill="#f2f2f7" if r == 0 else "#ffffff",
                                    outline="#c6c6c8")
                        runs = cell.text_frame.paragraphs[0].runs
                        if runs:
                            d.text((cx + 8, cy + 6), cell.text_frame.text,
                                   font=font(runs[0].font.size.pt, bool(runs[0].font.bold)), fill="#000000")
                        cx += widths[c]
                    cy += rh
                continue
            if sh.shape_type == MSO_SHAPE_TYPE.AUTO_SHAPE:
                fill = rgb(sh.fill.fore_color, None) if sh.fill.type == 1 else None
                line = rgb(sh.line.color, None) if sh.line.fill.type == 1 else None
                kind = str(sh.auto_shape_type)
                if "OVAL" in kind:
                    d.ellipse([x, y, x + w, y + h], fill=fill, outline=line, width=2)
                elif "CHEVRON" in kind or "ARROW" in kind:
                    d.polygon([(x, y), (x + w * 0.6, y), (x + w, y + h / 2), (x + w * 0.6, y + h), (x, y + h),
                               (x + w * 0.4, y + h / 2)], fill=fill)
                elif "ROUNDED" in kind:
                    d.rounded_rectangle([x, y, x + w, y + h], radius=int(min(w, h) * sh.adjustments[0]), fill=fill,
                                        outline=line, width=2)
                else:
                    d.rectangle([x, y, x + w, y + h], fill=fill, outline=line)
            if sh.has_text_frame and sh.text_frame.text.strip():
                draw_text(d, sh, x, y, w, h)
        im.save(to / f"deck-{i:02d}.png")
    return len(prs.slides)


def preview_summary(path: Path, to: Path) -> int:
    import pypdfium2 as pdfium

    pdf = pdfium.PdfDocument(str(path))
    for i in range(len(pdf)):
        pdf[i].render(scale=1.6).to_pil().save(to / f"summary-{i + 1}.png")
    n = len(pdf)
    pdf.close()
    return n


def main(argv=None) -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--out", type=Path, default=build.REPO.parent / "forge-business/docs/pitch", help="where the built files are")
    ap.add_argument("--to", type=Path, default=Path(os.environ.get("TMPDIR", "/tmp")) / "pitch-preview")
    a = ap.parse_args(argv)
    a.to.mkdir(parents=True, exist_ok=True)
    deck, summary = a.out / build.DECK_NAME, a.out / build.SUMMARY_NAME
    if deck.exists():
        print(f"{preview_deck(deck, a.to)} slides → {a.to}/deck-NN.png")
    if summary.exists():
        print(f"{preview_summary(summary, a.to)} pages → {a.to}/summary-N.png")
    return 0


if __name__ == "__main__":
    sys.exit(main())
