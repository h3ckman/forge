#!/usr/bin/env python3
# SPDX-License-Identifier: MPL-2.0
# /// script
# requires-python = ">=3.11"
# dependencies = [
#   "python-pptx>=1.0,<2",   # MIT
#   "markdown>=3.5,<4",      # BSD-3-Clause
#   "reportlab>=4.0,<5",     # BSD-3-Clause
#   "pypdfium2>=4.20,<6",    # Apache-2.0 or BSD-3-Clause (PDFium: BSD-3-Clause); check.py reads the PDF with it
# ]
# ///
"""Build Thingforge's pitch kit from Markdown (docs/plans/pitch-kit.md, tools/pitch/README.md).

  uv run tools/pitch/build.py [--source DIR] [--out DIR] [--pull] [--only deck|summary] [--no-check]

Reads DIR/deck.md, DIR/executive-summary.md and DIR/images.json (DIR defaults to ../forge-business/docs/pitch) and writes
OUT/Thingforge-deck.pptx (16:9, python-pptx), OUT/Thingforge-executive-summary.pdf (US Letter, ReportLab)
and OUT/NOTICE.md (OUT defaults to DIR), then runs check.py. --pull first fetches every image listed in
images.json into DIR/images/: `forge-ios:<path>` from forge-ios's origin/main, `forge:<path>` from this repo.

Build tools only (nothing here ships in an app); their licences are noted beside each dependency (D-23).
"""
from __future__ import annotations

import argparse
import html
import io
import json
import os
import re
import shutil
import subprocess
import sys
from dataclasses import dataclass, field
from html.parser import HTMLParser
from pathlib import Path

HERE = Path(__file__).resolve().parent
REPO = HERE.parent.parent

DECK_NAME = "Thingforge-deck.pptx"
SUMMARY_NAME = "Thingforge-executive-summary.pdf"
FOOTER_LICENCE = "Text CC BY 4.0 · the Thingforge name and logo are not licensed"
ICON = REPO / "design/brand/icon/export/github/icon-512.png"
ICON_FROM = "forge:design/brand/icon/export/github/icon-512.png"
LAYOUTS = ("title", "statement", "cards", "flow", "layers", "timeline", "split", "closing")
DONE_MARK = "✓"


# --------------------------------------------------------------------------- colours

def _tokens() -> dict[str, tuple[str, str]]:
    """Light and dark hex values of the colour tokens the kit uses (design/tokens/)."""
    out: dict[str, tuple[str, str]] = {}

    def walk(node, path):
        if not isinstance(node, dict):
            return
        val = node.get("$value")
        if isinstance(val, dict) and "hex" in val:
            dark = node.get("$extensions", {}).get("forge.modes", {}).get("dark", {}).get("hex", val["hex"])
            out[path] = (val["hex"].lstrip("#"), dark.lstrip("#"))
        for k, v in node.items():
            if not k.startswith("$"):
                walk(v, f"{path}.{k}" if path else k)

    for name in ("color", "brand"):
        walk(json.loads((REPO / f"design/tokens/{name}.tokens.json").read_text()), "")
    return out


TOK = _tokens()


class C:
    """The kit's palette. Graphite is the icon's background (design/brand/icon/README.md); the rest are tokens."""
    graphite = "171E27"
    graphite_top = "2A3342"
    accent = TOK["color.accent"][0]
    accent_dark = TOK["color.accent"][1]
    accent_text = TOK["color.accentText"][0]
    bronze = TOK["brand.secondary"][0]
    steel = TOK["brand.tertiary"][0]
    steel_dark = TOK["brand.tertiary"][1]
    background = TOK["color.background"][0]
    surface = TOK["color.surface"][0]
    well = TOK["color.surfaceSecondary"][0]
    outline = TOK["color.outline"][0]
    text = TOK["color.text.primary"][0]
    text2 = TOK["color.text.secondary"][0]
    text2_dark = TOK["color.text.secondary"][1]
    white = "FFFFFF"


# --------------------------------------------------------------------------- source format

@dataclass
class Run:
    text: str
    bold: bool = False
    italic: bool = False
    code: bool = False
    link: str | None = None


@dataclass
class Block:
    """A `###` block: a card, column, step, layer or timeline point."""
    title: str
    attrs: dict[str, str]
    items: list = field(default_factory=list)
    done: bool = False
    line: int = 0


@dataclass
class Section:
    """A `##` slide or summary section."""
    title: str
    layout: str
    attrs: dict[str, str]
    items: list                      # body before the first ###: ("p", text) ("bullets", [(level, text)]) ("image", alt, path) ("table", rows)
    blocks: list[Block]
    notes: str
    draws_on: list[str]
    line: int


@dataclass
class Doc:
    path: Path
    meta: dict[str, str]
    lead: list
    sections: list[Section]
    draws_on: list[tuple[str, int]]   # (item, line)
    images: list[tuple[str, int]]     # (path as written, line)


HEADING_ATTRS = re.compile(r"\s*\{([^{}]*)\}\s*$")
COMMENT = re.compile(r"<!--(.*?)-->", re.S)
IMAGE = re.compile(r"!\[([^\]]*)\]\(\s*([^)\s]+)(?:\s+\"[^\"]*\")?\s*\)")
BULLET = re.compile(r"^(\s*)(?:[-*+]|\d+[.)])\s+(.*)$")


def split_attrs(heading: str) -> tuple[str, dict[str, str]]:
    attrs: dict[str, str] = {}
    m = HEADING_ATTRS.search(heading)
    if m:
        heading = heading[: m.start()]
        for tok in m.group(1).split():
            k, _, v = tok.partition("=")
            attrs[k.strip()] = v.strip().strip("\"'") if v else "true"
    return heading.strip(), attrs


def parse_front_matter(text: str) -> tuple[dict[str, str], str, int]:
    if not text.startswith("---"):
        return {}, text, 0
    end = text.find("\n---", 3)
    if end < 0:
        return {}, text, 0
    meta = {}
    for line in text[3:end].strip("\n").splitlines():
        if ":" in line and not line.lstrip().startswith("#"):
            k, _, v = line.partition(":")
            meta[k.strip()] = v.strip().strip("\"'")
    rest = text[end + 4:]
    nl = rest.find("\n")
    rest = rest[nl + 1:] if nl >= 0 else ""
    return meta, rest, text[: end + 4].count("\n") + 1


def parse_body(lines: list[str]) -> list:
    items: list = []
    para: list[str] = []
    in_bullets = False

    def flush():
        if para:
            items.append(("p", " ".join(para)))
            para.clear()

    i = 0
    while i < len(lines):
        raw = lines[i].rstrip()
        st = raw.strip()
        i += 1
        if not st:
            flush()
            in_bullets = False
            continue
        m = IMAGE.fullmatch(st)
        if m:
            flush()
            items.append(("image", m.group(1), m.group(2)))
            continue
        if st.startswith("|"):
            flush()
            rows = [st]
            while i < len(lines) and lines[i].strip().startswith("|"):
                rows.append(lines[i].strip())
                i += 1
            parsed = []
            for r in rows:
                cells = [c.strip() for c in r.strip().strip("|").split("|")]
                if all(re.fullmatch(r":?-{2,}:?", c) for c in cells if c):
                    continue
                parsed.append(cells)
            items.append(("table", parsed))
            continue
        m = BULLET.match(raw)
        if m:
            flush()
            level = 1 if len(m.group(1).replace("\t", "    ")) >= 2 else 0
            if items and items[-1][0] == "bullets" and in_bullets:
                items[-1][1].append((level, m.group(2).strip()))
            else:
                items.append(("bullets", [(level, m.group(2).strip())]))
            in_bullets = True
            continue
        if in_bullets and raw.startswith((" ", "\t")) and items and items[-1][0] == "bullets":
            lvl, t = items[-1][1][-1]
            items[-1][1][-1] = (lvl, f"{t} {st}")
            continue
        in_bullets = False
        para.append(st)
    flush()
    return items


def parse(path: Path) -> Doc:
    text = path.read_text(encoding="utf-8")
    meta, body, offset = parse_front_matter(text)
    draws: list[tuple[str, int]] = []
    images: list[tuple[str, int]] = []

    lines = body.splitlines()
    chunks: list[tuple[int, list[str]]] = [(offset, [])]
    in_fence = False
    for n, line in enumerate(lines):
        if line.strip().startswith("```"):
            in_fence = not in_fence
        if not in_fence and line.startswith("## "):
            chunks.append((offset + n + 1, [line]))
        else:
            chunks[-1][1].append(line)

    def strip_comments(chunk: list[str], start: int) -> tuple[list[str], list[str]]:
        joined = "\n".join(chunk)
        found = []
        for m in COMMENT.finditer(joined):
            inner = m.group(1).strip()
            if inner.lower().startswith("draws on:"):
                ln = start + joined[: m.start()].count("\n")
                for item in inner[len("draws on:"):].split(","):
                    if item.strip():
                        found.append(item.strip())
                        draws.append((item.strip(), ln))
        cleaned = COMMENT.sub(lambda m: "\n" * m.group(0).count("\n"), joined)
        return cleaned.split("\n"), found

    lead_lines, _ = strip_comments(chunks[0][1], chunks[0][0])
    for k, ln in enumerate(lead_lines):
        for m in IMAGE.finditer(ln):
            images.append((m.group(2), chunks[0][0] + k))
    lead = parse_body(lead_lines)

    sections = []
    for start, chunk in chunks[1:]:
        cl, found = strip_comments(chunk, start)
        for k, ln in enumerate(cl):
            for m in IMAGE.finditer(ln):
                images.append((m.group(2), start + k))
        title, attrs = split_attrs(cl[0][3:])
        layout = attrs.pop("layout", "split")
        rest = cl[1:]
        notes_at = next((k for k, ln in enumerate(rest) if ln.strip().startswith("Notes:")), None)
        notes = ""
        if notes_at is not None:
            notes = "\n".join(rest[notes_at:]).strip()[len("Notes:"):].strip()
            rest = rest[:notes_at]
        parts: list[tuple[int, list[str]]] = [(0, [])]
        for k, ln in enumerate(rest):
            if ln.startswith("### "):
                parts.append((k, [ln]))
            else:
                parts[-1][1].append(ln)
        blocks = []
        for k, part in parts[1:]:
            btitle, battrs = split_attrs(part[0][4:])
            done = btitle.endswith(DONE_MARK)
            if done:
                btitle = btitle[: -len(DONE_MARK)].rstrip()
            blocks.append(Block(btitle, battrs, parse_body(part[1:]), done, start + 1 + k))
        sections.append(Section(title, layout, attrs, parse_body(parts[0][1]), blocks, notes, found, start))
    return Doc(path, meta, lead, sections, draws, images)


# --------------------------------------------------------------------------- inline Markdown

class _Inline(HTMLParser):
    def __init__(self):
        super().__init__(convert_charrefs=True)
        self.runs: list[Run] = []
        self.b = self.i = self.c = 0
        self.link: str | None = None

    def handle_starttag(self, tag, attrs):
        if tag in ("strong", "b"):
            self.b += 1
        elif tag in ("em", "i"):
            self.i += 1
        elif tag == "code":
            self.c += 1
        elif tag == "a":
            self.link = dict(attrs).get("href")
        elif tag == "br":
            self.runs.append(Run(" "))

    def handle_endtag(self, tag):
        if tag in ("strong", "b"):
            self.b -= 1
        elif tag in ("em", "i"):
            self.i -= 1
        elif tag == "code":
            self.c -= 1
        elif tag == "a":
            self.link = None

    def handle_data(self, data):
        data = re.sub(r"\s+", " ", data)
        if data:
            self.runs.append(Run(data, self.b > 0, self.i > 0, self.c > 0, self.link))


def inline(text: str) -> list[Run]:
    """Markdown inline text (bold, italic, code, links) as runs."""
    import markdown

    p = _Inline()
    p.feed(markdown.markdown(text.strip()))
    runs = p.runs
    if runs:
        runs[0].text = runs[0].text.lstrip()
        runs[-1].text = runs[-1].text.rstrip()
    return [r for r in runs if r.text]


def plain(text: str) -> str:
    return "".join(r.text for r in inline(text))


def notes_text(text: str) -> str:
    """Speaker notes as plain text, links written out after their text."""
    out = []
    for para in re.split(r"\n\s*\n", text):
        bits = []
        for r in inline(para.replace("\n", " ")):
            bits.append(f"{r.text} ({r.link})" if r.link and r.link != r.text else r.text)
        out.append("".join(bits))
    return "\n\n".join(out)


# --------------------------------------------------------------------------- measuring text

def text_width(text: str, size: float, bold: bool = False) -> float:
    from reportlab.pdfbase.pdfmetrics import stringWidth

    font = "Helvetica-Bold" if bold else "Helvetica"
    try:
        return stringWidth(text, font, size)
    except Exception:
        return len(text) * size * 0.6


@dataclass
class Para:
    runs: list[Run]
    scale: float = 1.0          # relative to the box's font size
    bold: bool = False
    color: str | None = None
    bullet: int = -1            # -1 none, else level
    align: str = "left"
    after: float = 0.45         # space after, in lines of the box's size


LINE = 1.2       # line height used for measuring, a little above what Keynote and PowerPoint draw
BULLET_IN = 0.28  # bullet indent, inches


def para_lines(p: Para, width_pt: float, size: float) -> int:
    s = size * p.scale
    avail = width_pt - (BULLET_IN * 72 * (p.bullet + 1) if p.bullet >= 0 else 0)
    words: list[tuple[str, bool]] = []
    for r in p.runs:
        for w in re.split(r"(\s+)", r.text):
            if w:
                words.append((w, r.bold or p.bold))
    lines, cur = 1, 0.0
    for w, b in words:
        wd = text_width(w, s, b)
        if w.isspace():
            cur += wd
            continue
        if cur > 0 and cur + wd > avail:
            lines += 1
            cur = wd
            while cur > avail:          # a word longer than the line breaks anywhere
                lines += 1
                cur -= avail
        else:
            cur += wd
    return lines


def paras_height(paras: list[Para], width_in: float, size: float) -> float:
    """Estimated height in inches of paragraphs set at `size` points in a box `width_in` wide."""
    h = 0.0
    for k, p in enumerate(paras):
        s = size * p.scale
        h += para_lines(p, width_in * 72 * 0.97, size) * s * LINE
        if k < len(paras) - 1:
            h += s * p.after
    return h / 72


def fit_size(paras: list[Para], w: float, h: float, hi: float, lo: float) -> tuple[float, float, bool]:
    """The largest size from hi down to lo (half points) whose text fits w × h inches."""
    s = hi
    while s >= lo:
        need = paras_height(paras, w, s)
        if need <= h:
            return s, need, True
        s -= 0.5
    return lo, paras_height(paras, w, lo), False


def items_to_paras(items: list, color: str | None = None) -> list[Para]:
    out = []
    for it in items:
        if it[0] == "p":
            out.append(Para(inline(it[1]), color=color))
        elif it[0] == "bullets":
            for k, (lvl, t) in enumerate(it[1]):
                out.append(Para(inline(t), color=color, bullet=lvl, after=0.25 if k < len(it[1]) - 1 else 0.45))
    return out


def images_of(items: list) -> list[tuple[str, str]]:
    return [(it[1], it[2]) for it in items if it[0] == "image"]


def tables_of(items: list) -> list[list[list[str]]]:
    return [it[1] for it in items if it[0] == "table"]


# --------------------------------------------------------------------------- images

def load_manifest(source: Path) -> list[dict]:
    p = source / "images.json"
    if not p.exists():
        return []
    data = json.loads(p.read_text(encoding="utf-8"))
    return data if isinstance(data, list) else data.get("images", [])


def manifest_key(ref: str) -> str:
    """images.json's `file` for an image path written in the sources (`images/x.png` → `x.png`)."""
    ref = ref.split("#")[0].split("?")[0]
    return ref[len("images/"):] if ref.startswith("images/") else ref


def image_size(path: Path) -> tuple[int, int] | None:
    try:
        from PIL import Image

        with Image.open(path) as im:
            return im.size
    except Exception:
        return None


def fit_box(iw: int, ih: int, x: float, y: float, w: float, h: float) -> tuple[float, float, float, float]:
    """Fit an image into a box, keeping its aspect ratio, centred; never stretched or cropped."""
    s = min(w / iw, h / ih)
    fw, fh = iw * s, ih * s
    return x + (w - fw) / 2, y + (h - fh) / 2, fw, fh


def rounded_icon(px: int = 512) -> io.BytesIO | None:
    """The app icon with app-icon corners, so its square background reads as an icon on any page."""
    if not ICON.exists():
        return None
    from PIL import Image, ImageDraw

    with Image.open(ICON) as im:
        im = im.convert("RGBA").resize((px, px))
    scale = 4
    mask = Image.new("L", (px * scale, px * scale), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, px * scale - 1, px * scale - 1], radius=int(px * scale * 0.2235), fill=255)
    im.putalpha(mask.resize((px, px), Image.LANCZOS))
    buf = io.BytesIO()
    im.save(buf, "PNG")
    buf.seek(0)
    return buf


def forge_ios_dir() -> Path | None:
    for cand in (os.environ.get("FORGE_IOS_DIR"), REPO.parent / "forge-ios", Path.home() / "Development/forge-ios"):
        if cand and (Path(cand) / ".git").exists():
            return Path(cand)
    return None


def pull_images(source: Path) -> list[str]:
    """Fetch every images.json entry into source/images/. Returns the problems."""
    problems = []
    dest = source / "images"
    dest.mkdir(parents=True, exist_ok=True)
    ios = forge_ios_dir()
    fetched = False
    for e in load_manifest(source):
        name, frm = e.get("file", ""), e.get("from", "")
        if not name or ":" not in frm:
            problems.append(f"images.json: {name or '?'}: `from` should be forge-ios:<path> or forge:<path>")
            continue
        repo, _, path = frm.partition(":")
        out = dest / name
        if repo == "forge":
            src = REPO / path
            if src.exists():
                if src.resolve() != out.resolve():
                    shutil.copyfile(src, out)
            else:
                problems.append(f"{name}: {path} isn't in this repo")
        elif repo == "forge-ios":
            data = None
            if ios:
                if not fetched:
                    subprocess.run(["git", "-C", str(ios), "fetch", "-q", "origin"], capture_output=True)
                    fetched = True
                r = subprocess.run(["git", "-C", str(ios), "show", f"origin/main:{path}"], capture_output=True)
                data = r.stdout if r.returncode == 0 else None
            if data is None:
                r = subprocess.run(["gh", "api", f"repos/h3ckman/forge-ios/contents/{path}?ref=main",
                                    "-H", "Accept: application/vnd.github.raw"], capture_output=True)
                data = r.stdout if r.returncode == 0 else None
            if data:
                out.write_bytes(data)
            else:
                problems.append(f"{name}: couldn't fetch forge-ios:{path} (git or gh)")
        else:
            problems.append(f"{name}: unknown source repo {repo!r} (forge-ios or forge)")
    return problems


def write_notice(source: Path, out: Path, deck: Doc | None, summary: Doc | None) -> Path:
    entries = load_manifest(source)
    used = set()
    for d in (deck, summary):
        if d:
            used |= {manifest_key(p) for p, _ in d.images}
    lines = [
        "<!-- SPDX-License-Identifier: CC-BY-4.0 -->",
        "# Images in the pitch kit",
        "",
        "Written by `tools/pitch/build.py` from `images.json`; edit that, not this. Every image the deck and the "
        "executive summary use, where it came from, what it is and its licence. Nothing else may appear in them "
        "(`tools/pitch/check.py` fails on an image not listed).",
        "",
        "| File | What | From | Licence |",
        "|---|---|---|---|",
        f"| (built in) `icon-512.png` | The Thingforge app icon with app-icon corners, on the title and closing slides and the summary's header "
        f"| `{ICON_FROM}` | Not licensed: the Thingforge name and logo |",
    ]
    for e in entries:
        cell = lambda v: str(v or "").replace("|", "\\|")
        mark = "" if e.get("file") in used else " (not used)"
        lines.append(f"| `{cell(e.get('file'))}`{mark} | {cell(e.get('what'))} | `{cell(e.get('from'))}` | {cell(e.get('licence'))} |")
    out.mkdir(parents=True, exist_ok=True)
    p = out / "NOTICE.md"
    p.write_text("\n".join(lines) + "\n", encoding="utf-8")
    return p


# --------------------------------------------------------------------------- the deck

W, H = 13.333, 7.5
ML = 0.75
CW = W - 2 * ML
TITLE_Y, TITLE_H = 0.5, 1.0
CONTENT_BOTTOM = 6.75
FOOTER_Y = 7.02
GAP = 0.3
PAD = 0.24
BODY_MAX, BODY_MIN = 18, 14


def is_light(hex_: str) -> bool:
    r, g, b = (int(hex_[i:i + 2], 16) / 255 for i in (0, 2, 4))
    return 0.2126 * r + 0.7152 * g + 0.0722 * b > 0.5


class Deck:
    def __init__(self, doc: Doc, source: Path):
        from pptx import Presentation
        from pptx.util import Inches

        self.doc, self.source = doc, source
        self.prs = Presentation()
        self.prs.slide_width, self.prs.slide_height = Inches(W), Inches(H)
        self.manifest = {e.get("file"): e for e in load_manifest(source)}
        self.problems: list[tuple[str, str]] = []   # (level, message)
        self.slide_no = 0
        self.where = ""

    # ---- primitives

    def problem(self, level: str, msg: str):
        self.problems.append((level, f"deck slide {self.slide_no} ({self.where}): {msg}"))

    def rect(self, slide, x, y, w, h, fill: str | None, line: str | None = None, shape="rect",
             dashed=False, line_w=1.0, radius=0.06):
        from pptx.dml.color import RGBColor
        from pptx.enum.dml import MSO_LINE_DASH_STYLE
        from pptx.enum.shapes import MSO_SHAPE
        from pptx.util import Inches, Pt

        kind = {"rect": MSO_SHAPE.RECTANGLE, "round": MSO_SHAPE.ROUNDED_RECTANGLE, "oval": MSO_SHAPE.OVAL,
                "arrow": MSO_SHAPE.RIGHT_ARROW, "chevron": MSO_SHAPE.CHEVRON}[shape]
        s = slide.shapes.add_shape(kind, Inches(x), Inches(y), Inches(w), Inches(h))
        if shape == "round":
            s.adjustments[0] = min(0.5, radius / max(0.01, min(w, h)))
        if fill:
            s.fill.solid()
            s.fill.fore_color.rgb = RGBColor.from_string(fill)
        else:
            s.fill.background()
        if line:
            s.line.color.rgb = RGBColor.from_string(line)
            s.line.width = Pt(line_w)
            if dashed:
                s.line.dash_style = MSO_LINE_DASH_STYLE.DASH
        else:
            s.line.fill.background()
        s.shadow.inherit = False
        return s

    def text(self, slide, x, y, w, h, paras: list[Para], size: float, color: str, anchor="top", name="text"):
        from lxml import etree
        from pptx.dml.color import RGBColor
        from pptx.enum.text import MSO_ANCHOR, MSO_AUTO_SIZE, PP_ALIGN
        from pptx.oxml.ns import qn
        from pptx.util import Inches, Pt

        tb = slide.shapes.add_textbox(Inches(x), Inches(y), Inches(w), Inches(h))
        tb.name = name
        tf = tb.text_frame
        tf.word_wrap = True
        tf.auto_size = MSO_AUTO_SIZE.NONE
        tf.margin_left = tf.margin_right = tf.margin_top = tf.margin_bottom = 0
        tf.vertical_anchor = {"top": MSO_ANCHOR.TOP, "middle": MSO_ANCHOR.MIDDLE, "bottom": MSO_ANCHOR.BOTTOM}[anchor]
        for k, p in enumerate(paras):
            para = tf.paragraphs[0] if k == 0 else tf.add_paragraph()
            para.alignment = {"left": PP_ALIGN.LEFT, "center": PP_ALIGN.CENTER, "right": PP_ALIGN.RIGHT}[p.align]
            para.line_spacing = 1.08
            if k < len(paras) - 1:
                para.space_after = Pt(size * p.scale * p.after)
            if p.bullet >= 0:
                ind = int(Inches(BULLET_IN))
                pPr = para._p.get_or_add_pPr()
                pPr.set("marL", str(ind * (p.bullet + 1)))
                pPr.set("indent", str(-ind))
                bf = etree.SubElement(pPr, qn("a:buFont"))
                bf.set("typeface", "Arial")
                bc = etree.SubElement(pPr, qn("a:buChar"))
                bc.set("char", "•" if p.bullet == 0 else "–")
            for r in p.runs:
                run = para.add_run()
                run.text = r.text
                f = run.font
                f.name = "Helvetica"
                f.size = Pt(size * p.scale)
                f.bold = r.bold or p.bold
                f.italic = r.italic
                f.color.rgb = RGBColor.from_string(p.color or color)
                if r.link:
                    run.hyperlink.address = r.link
                    f.color.rgb = RGBColor.from_string(C.accent_dark if is_light(p.color or color) else C.accent_text)
        return tb

    def fit_text(self, slide, x, y, w, h, paras, hi, lo, color, what, anchor="top"):
        """Place paragraphs at the largest size that fits; report an overflow if even `lo` doesn't."""
        if not paras:
            return 0.0, hi
        size, need, ok = fit_size(paras, w, h, hi, lo)
        if not ok:
            self.problem("error", f"{what} overflows its box (needs {need:.2f} in at {lo:g} pt, has {h:.2f} in)")
        self.text(slide, x, y, w, h, paras, size, color, anchor, name=what)
        return need, size

    def image(self, slide, ref: str, alt: str, x, y, w, h, dark=False):
        from pptx.util import Inches

        key = manifest_key(ref)
        path = self.source / ref
        size = image_size(path) if path.exists() else None
        if size:
            fx, fy, fw, fh = fit_box(size[0], size[1], x, y, w, h)
            pic = slide.shapes.add_picture(str(path), Inches(fx), Inches(fy), Inches(fw), Inches(fh))
            pic.name = alt or key
            return
        what = (self.manifest.get(key) or {}).get("what") or alt or key
        self.rect(slide, x, y, w, h, C.well if not dark else C.graphite_top, C.outline, dashed=True)
        self.text(slide, x + 0.15, y, w - 0.3, h, [Para([Run(what)], align="center")], 14,
                  C.text2 if not dark else C.text2_dark, anchor="middle", name="placeholder")
        self.problem("warn", f"image {ref} is missing; drew a placeholder (run with --pull?)")

    def new_slide(self, sec: Section, dark: bool):
        from pptx.dml.color import RGBColor

        self.slide_no += 1
        self.where = sec.title
        slide = self.prs.slides.add_slide(self.prs.slide_layouts[6])
        slide.background.fill.solid()
        slide.background.fill.fore_color.rgb = RGBColor.from_string(C.graphite if dark else C.surface)
        self.footer(slide, dark)
        if sec.notes:
            slide.notes_slide.notes_text_frame.text = notes_text(sec.notes)
        return slide

    def footer(self, slide, dark):
        col = C.text2_dark if dark else C.text2
        self.text(slide, ML, FOOTER_Y, 8.5, 0.3, [Para([Run(FOOTER_LICENCE)])], 10, col, name="footer licence")
        as_of = self.doc.meta.get("as-of", "")
        right = f"As of {as_of} · {self.slide_no}" if as_of else str(self.slide_no)
        self.text(slide, W - ML - 3.0, FOOTER_Y, 3.0, 0.3, [Para([Run(right)], align="right")], 10, col,
                  name="footer page")

    def title(self, slide, sec: Section) -> float:
        """The slide title, in the same place on every content slide. Returns where content may start."""
        self.fit_text(slide, ML, TITLE_Y, CW, TITLE_H, [Para(inline(sec.title), bold=True)], 32, 24,
                      C.graphite, "title", anchor="bottom")
        return TITLE_Y + TITLE_H + 0.3

    def lead(self, slide, sec: Section, top: float, max_h=1.1) -> float:
        paras = items_to_paras([it for it in sec.items if it[0] in ("p", "bullets")], C.text2)
        if not paras:
            return top
        size, need, ok = fit_size(paras, CW, max_h, 20, BODY_MIN)
        if not ok:
            self.problem("error", f"lead text overflows (needs {need:.2f} in, has {max_h:.2f} in)")
        self.text(slide, ML, top, CW, min(need, max_h) + 0.05, paras, size, C.text2, name="lead")
        return top + min(need, max_h) + 0.35

    def unsupported(self, sec: Section, kinds: tuple[str, ...]):
        for it in sec.items:
            if it[0] in kinds:
                self.problem("warn", f"a {it[0]} before the first ### isn't shown in layout {sec.layout}")

    # ---- a card (cards, flow, split columns)

    def card(self, slide, b: Block, x, y, w, h, filled=True, hi=BODY_MAX):
        if filled:
            self.rect(slide, x, y, w, h, C.background, shape="round", radius=0.14)
            ix, iy, iw, ih = x + PAD, y + PAD, w - 2 * PAD, h - 2 * PAD
        else:
            ix, iy, iw, ih = x, y, w, h
        tparas = [Para(inline(b.title), bold=True)]
        tsize, tneed, _ = fit_size(tparas, iw, 1.0, 20, 16)
        self.text(slide, ix, iy, iw, tneed + 0.05, tparas, tsize, C.graphite, name=f"{b.title} title")
        cy = iy + tneed + 0.12
        body = items_to_paras(b.items)
        imgs = images_of(b.items)
        avail = iy + ih - cy
        if imgs:
            text_room = avail - 1.4 if body else 0
            if body:
                size, need, ok = fit_size(body, iw, max(text_room, 0.1), hi, BODY_MIN)
                if not ok:
                    self.problem("error", f"card '{b.title}' text overflows (needs {need:.2f} in, has {text_room:.2f} in)")
                self.text(slide, ix, cy, iw, need + 0.05, body, size, C.text, name=f"{b.title} text")
                cy += need + 0.15
            room = iy + ih - cy
            n = len(imgs)
            gw = (iw - 0.15 * (n - 1)) / n
            for k, (alt, ref) in enumerate(imgs):
                self.image(slide, ref, alt, ix + k * (gw + 0.15), cy, gw, room)
        elif body:
            self.fit_text(slide, ix, cy, iw, avail, body, hi, BODY_MIN, C.text, f"card '{b.title}' text")
        for t in tables_of(b.items):
            self.problem("warn", f"a table in '{b.title}' isn't shown (tables go before the first ### on a split slide)")

    def grid(self, n: int, with_images: bool) -> int:
        if n <= 4 or (with_images and n <= 5):
            return max(n, 1)
        return 3 if n <= 6 or n == 9 else 4

    # ---- layouts

    def layout_dark(self, sec: Section, closing: bool):
        from pptx.util import Inches

        slide = self.new_slide(sec, dark=True)
        icon = 2.3 if not closing else 1.7
        ix, iy = ML + 0.15, 1.55 if not closing else 1.0
        icon_png = rounded_icon()
        if icon_png:
            slide.shapes.add_picture(icon_png, Inches(ix), Inches(iy), Inches(icon), Inches(icon)).name = "Thingforge icon"
        tx = ix + icon + 0.6
        tw = W - tx - ML
        title_need, _ = self.fit_text(slide, tx, iy - 0.1, tw, 1.5 if not closing else 1.2,
                                      [Para(inline(sec.title), bold=True)], 54 if not closing else 40, 32, C.white,
                                      "title", anchor="top" if closing else "bottom")
        paras = items_to_paras([it for it in sec.items if it[0] in ("p", "bullets")], C.text2_dark)
        if not closing and paras:
            paras[0].color, paras[0].scale = "E9EBEF", 1.3
        if not paras and not closing and self.doc.meta.get("subtitle"):
            paras = [Para(inline(self.doc.meta["subtitle"]), color="E9EBEF", scale=1.3)]
        top = iy - 0.1 + (1.5 if not closing else min(title_need, 1.2)) + 0.3
        bottom = 5.9 if not closing else (6.0 if not sec.blocks else 3.6)
        if paras:
            self.fit_text(slide, tx, top, tw, bottom - top, paras, 20, BODY_MIN, C.text2_dark, "body")
        if closing and sec.blocks:
            n = len(sec.blocks)
            cols = self.grid(n, False)
            rows = -(-n // cols)
            gw = (W - 2 * ML - GAP * (cols - 1)) / cols
            gy = 3.85
            gh = (CONTENT_BOTTOM - gy - GAP * (rows - 1)) / rows
            for k, b in enumerate(sec.blocks):
                x = ML + (k % cols) * (gw + GAP)
                y = gy + (k // cols) * (gh + GAP)
                tp = [Para(inline(b.title), bold=True, color=C.white)] + items_to_paras(b.items, C.text2_dark)
                self.fit_text(slide, x, y, gw, gh, tp, 18, BODY_MIN, C.text2_dark, f"'{b.title}'")
        meta = self.doc.meta
        line = " · ".join(v for v in (meta.get("author"), f"As of {meta['as-of']}" if meta.get("as-of") else "",
                                      meta.get("milestone") if not closing else "") if v)
        if line and not closing:
            self.fit_text(slide, tx, 6.05, tw, 0.65, [Para(inline(line))], 16, 12, C.text2_dark, "byline")
        self.unsupported(sec, ("image", "table"))

    def layout_statement(self, sec: Section):
        slide = self.new_slide(sec, dark=False)
        top = self.title(slide, sec)
        paras = items_to_paras([it for it in sec.items if it[0] in ("p", "bullets")])
        if paras:
            paras[0].scale, paras[0].color, paras[0].after = 2.0, C.graphite, 0.5
            for p in paras[1:]:
                p.color = C.text2
        self.fit_text(slide, ML, top, CW * 0.85, CONTENT_BOTTOM - top, paras, 20, BODY_MIN, C.text, "statement",
                      anchor="middle")
        self.unsupported(sec, ("image", "table"))
        if sec.blocks:
            self.problem("warn", "### blocks aren't shown in layout statement")

    def layout_cards(self, sec: Section, flow: bool = False):
        slide = self.new_slide(sec, dark=False)
        top = self.lead(slide, sec, self.title(slide, sec))
        self.unsupported(sec, ("image", "table"))
        n = len(sec.blocks)
        if not n:
            self.problem("warn", "no ### blocks to draw")
            return
        with_img = any(images_of(b.items) for b in sec.blocks)
        cols = n if flow else self.grid(n, with_img)
        rows = -(-n // cols)
        arrow = 0.42 if flow else 0
        gap = GAP + arrow if flow else GAP
        cw = (CW - gap * (cols - 1)) / cols
        ch = (CONTENT_BOTTOM - top - GAP * (rows - 1)) / rows
        hi = BODY_MAX if cw > 2.6 else 16
        if not with_img:
            # Cards as tall as the fullest one needs, the grid a little above the middle of the space.
            iw = cw - 2 * PAD
            need = max(paras_height([Para(inline(b.title), bold=True)], iw, 20) + 0.12 +
                       paras_height(items_to_paras(b.items), iw, hi) for b in sec.blocks)
            fitted = min(ch, max(1.6, need + 2 * PAD + 0.3))
            top += (ch - fitted) * rows / 2 * 0.6
            ch = fitted
        for k, b in enumerate(sec.blocks):
            x = ML + (k % cols) * (cw + gap)
            y = top + (k // cols) * (ch + GAP)
            self.card(slide, b, x, y, cw, ch, hi=hi)
            if flow and k < n - 1:
                self.rect(slide, x + cw + (gap - 0.3) / 2, y + ch / 2 - 0.18, 0.3, 0.36, C.steel, shape="chevron")

    def layout_layers(self, sec: Section):
        slide = self.new_slide(sec, dark=False)
        top = self.lead(slide, sec, self.title(slide, sec))
        self.unsupported(sec, ("image", "table"))
        n = len(sec.blocks)
        if not n:
            self.problem("warn", "no ### blocks to draw")
            return
        gap = 0.16
        lh = (CONTENT_BOTTOM - top - gap * (n - 1)) / n
        label_w = 3.1
        for k, b in enumerate(sec.blocks):
            y = top + k * (lh + gap)
            optional = "optional" in b.attrs
            self.rect(slide, ML, y, CW, lh, C.surface if optional else C.background,
                      C.steel if optional else None, shape="round", dashed=optional, line_w=1.25, radius=0.12)
            tparas = [Para(inline(b.title), bold=True)]
            if optional:
                tparas.append(Para([Run("Optional")], scale=0.8, color=C.text2))
            self.fit_text(slide, ML + PAD, y + 0.08, label_w - PAD, lh - 0.16, tparas, 20, 15, C.graphite,
                          f"layer '{b.title}' title", anchor="middle")
            bx, bw = ML + label_w + 0.2, CW - label_w - 0.2 - PAD
            chips = [t for it in b.items if it[0] == "bullets" for lvl, t in it[1]]
            paras = items_to_paras([it for it in b.items if it[0] == "p"])
            chip_h = 0.46
            text_h = lh - 0.16 - (chip_h + 0.1 if chips else 0)
            if paras:
                if text_h < 0.3:
                    self.problem("error", f"layer '{b.title}' has no room for its text beside its chips")
                else:
                    self.fit_text(slide, bx, y + 0.08, bw, text_h, paras, 18, BODY_MIN, C.text,
                                  f"layer '{b.title}' text", anchor="middle" if not chips else "bottom")
            if chips:
                cy = y + lh - 0.08 - chip_h if paras else y + (lh - chip_h) / 2
                cx = bx
                for t in chips:
                    runs = inline(t)
                    tw = sum(text_width(r.text, 14, r.bold) for r in runs) / 72 + 0.36
                    if cx + tw > bx + bw + 0.01:
                        self.problem("error", f"layer '{b.title}': chips don't fit on one line")
                        break
                    self.rect(slide, cx, cy, tw, chip_h, C.surface, C.outline, shape="round", radius=0.23)
                    self.text(slide, cx, cy, tw, chip_h, [Para(runs, align="center")], 14, C.text, anchor="middle",
                              name="chip")
                    cx += tw + 0.14

    def layout_timeline(self, sec: Section):
        slide = self.new_slide(sec, dark=False)
        top = self.lead(slide, sec, self.title(slide, sec))
        self.unsupported(sec, ("image", "table"))
        n = len(sec.blocks)
        if not n:
            self.problem("warn", "no ### points to draw")
            return
        step = CW / n
        dot = 0.42
        tw = step - 0.2
        point_paras = []
        for b in sec.blocks:
            paras = [Para(inline(b.title), bold=True, scale=1.15, color=C.graphite, align="center", after=0.35)]
            paras += [Para(p.runs, color=C.text, align="center", bullet=-1, after=p.after)
                      for p in items_to_paras(b.items)]
            point_paras.append(paras)
        text_h = max(paras_height(ps, tw, 16) for ps in point_paras)
        group = dot + 0.25 + text_h
        ly = top + max(0.35, (CONTENT_BOTTOM - top - group) / 2 - 0.2) + dot / 2
        nxt = next((k for k, b in enumerate(sec.blocks) if not b.done), None)
        for k in range(n - 1):
            x0 = ML + step * (k + 0.5)
            done = sec.blocks[k + 1].done
            self.rect(slide, x0, ly - 0.025, step, 0.05, C.steel if done else C.outline)
        for k, b in enumerate(sec.blocks):
            cx = ML + step * (k + 0.5)
            if b.done:
                self.rect(slide, cx - dot / 2, ly - dot / 2, dot, dot, C.steel, shape="oval")
                self.text(slide, cx - dot / 2, ly - dot / 2, dot, dot, [Para([Run(DONE_MARK)], bold=True, align="center")],
                          16, C.white, anchor="middle", name="done")
            elif k == nxt:
                self.rect(slide, cx - dot / 2, ly - dot / 2, dot, dot, C.accent, shape="oval")
            else:
                self.rect(slide, cx - dot / 2, ly - dot / 2, dot, dot, C.surface, C.steel, shape="oval", line_w=2)
            ty = ly + dot / 2 + 0.25
            self.fit_text(slide, cx - tw / 2, ty, tw, CONTENT_BOTTOM - ty, point_paras[k], 16, BODY_MIN, C.text,
                          f"point '{b.title}'")
            if images_of(b.items):
                self.problem("warn", f"images in timeline point '{b.title}' aren't shown")

    def table(self, slide, rows: list[list[str]], x, y, w, size: float) -> float:
        from pptx.dml.color import RGBColor
        from pptx.util import Inches, Pt

        nrows, ncols = len(rows), max(len(r) for r in rows)
        h = self.table_height(rows, w, size)
        shape = slide.shapes.add_table(nrows, ncols, Inches(x), Inches(y), Inches(w), Inches(h))
        tbl = shape.table
        tbl.first_row = True
        tbl.horz_banding = False
        for r, row in enumerate(rows):
            for c in range(ncols):
                cell = tbl.cell(r, c)
                cell.fill.solid()
                cell.fill.fore_color.rgb = RGBColor.from_string(C.background if r == 0 else C.surface)
                cell.margin_top = cell.margin_bottom = Inches(0.06)
                tf = cell.text_frame
                tf.word_wrap = True
                p = tf.paragraphs[0]
                for run in inline(row[c] if c < len(row) else ""):
                    rr = p.add_run()
                    rr.text = run.text
                    rr.font.name = "Helvetica"
                    rr.font.size = Pt(size)
                    rr.font.bold = run.bold or r == 0
                    rr.font.italic = run.italic
                    rr.font.color.rgb = RGBColor.from_string(C.text)
        return h

    @staticmethod
    def table_height(rows: list[list[str]], w: float, size: float) -> float:
        ncols = max(len(r) for r in rows)
        cw = w / ncols - 0.2
        h = 0.0
        for row in rows:
            lines = max(para_lines(Para(inline(c)), cw * 72, size) for c in row) if row else 1
            h += lines * size * LINE / 72 + 0.14
        return h

    def layout_split(self, sec: Section):
        slide = self.new_slide(sec, dark=False)
        top = self.title(slide, sec)
        imgs = images_of(sec.items)
        text_w = CW * 0.56 if imgs else CW
        bottom = CONTENT_BOTTOM
        # Text and tables in source order; consecutive paragraphs and bullets share a box.
        groups: list[tuple[str, object]] = []
        for it in sec.items:
            if it[0] in ("p", "bullets"):
                if groups and groups[-1][0] == "text":
                    groups[-1][1].append(it)
                else:
                    groups.append(("text", [it]))
            elif it[0] == "table":
                groups.append(("table", it[1]))
        blocks_h = 0.0
        if sec.blocks:
            blocks_h = max(1.6, (bottom - top) * (0.6 if groups else 1.0))
        room = bottom - top - blocks_h - (0.25 if blocks_h else 0)
        gap = 0.3

        def total(size):
            t = 0.0
            for kind, g in groups:
                t += paras_height(items_to_paras(g), text_w, size) if kind == "text" else self.table_height(g, text_w, size)
            return t + gap * max(0, len(groups) - 1)

        size = 20.0
        while size > BODY_MIN and total(size) > room:
            size -= 0.5
        if groups and total(size) > room:
            self.problem("error", f"body text overflows (needs {total(size):.2f} in at {size:g} pt, has {room:.2f} in)")
        y = top
        for kind, g in groups:
            if kind == "text":
                paras = items_to_paras(g)
                need = paras_height(paras, text_w, size)
                self.text(slide, ML, y, text_w, need + 0.05, paras, size, C.text, name="body")
            else:
                need = self.table(slide, g, ML, y, text_w, min(size, 16))
            y += need + gap
        if sec.blocks:
            y = bottom - blocks_h if groups else top
            n = len(sec.blocks)
            gw = (text_w - GAP * (n - 1)) / n
            for k, b in enumerate(sec.blocks):
                self.card(slide, b, ML + k * (gw + GAP), y, gw, bottom - y, filled=False, hi=BODY_MAX if gw > 2.6 else 16)
        if imgs:
            ix = ML + text_w + 0.5
            iw = W - ML - ix
            n = len(imgs)
            gw = (iw - 0.2 * (n - 1)) / n
            for k, (alt, ref) in enumerate(imgs):
                self.image(slide, ref, alt, ix + k * (gw + 0.2), top, gw, bottom - top)

    def build(self) -> list[tuple[str, str]]:
        for sec in self.doc.sections:
            if sec.layout not in LAYOUTS:
                self.slide_no += 1
                self.where = sec.title
                self.problem("error", f"unknown layout {sec.layout!r} (one of {', '.join(LAYOUTS)})")
                self.slide_no -= 1
                sec.layout = "split"
            {"title": lambda s: self.layout_dark(s, False), "closing": lambda s: self.layout_dark(s, True),
             "statement": self.layout_statement, "cards": self.layout_cards,
             "flow": lambda s: self.layout_cards(s, flow=True), "layers": self.layout_layers,
             "timeline": self.layout_timeline, "split": self.layout_split}[sec.layout](sec)
        return self.problems

    def save(self, path: Path):
        self.prs.core_properties.title = self.doc.meta.get("title", "Thingforge")
        self.prs.core_properties.author = self.doc.meta.get("author", "")
        self.prs.save(str(path))


def build_deck(source: Path, out: Path | None) -> list[tuple[str, str]]:
    """Build the deck (or, with out=None, only lay it out). Returns (level, message) problems."""
    doc = parse(source / "deck.md")
    deck = Deck(doc, source)
    problems = deck.build()
    if out is not None:
        deck.save(out / DECK_NAME)
    return problems


# --------------------------------------------------------------------------- the executive summary

def build_summary(source: Path, out: Path | None) -> list[tuple[str, str]]:
    from reportlab.lib import colors
    from reportlab.lib.enums import TA_LEFT
    from reportlab.lib.pagesizes import letter
    from reportlab.lib.styles import ParagraphStyle
    from reportlab.lib.units import inch
    from reportlab.pdfgen import canvas as rl_canvas
    from reportlab.platypus import (Flowable, Image, LayoutError, ListFlowable, ListItem, PageBreak, Paragraph,
                                    SimpleDocTemplate, Spacer, Table, TableStyle)

    doc = parse(source / "executive-summary.md")
    meta = doc.meta
    manifest = {e.get("file"): e for e in load_manifest(source)}
    problems: list[tuple[str, str]] = []
    col = lambda h: colors.HexColor("#" + h)

    PW, PH = letter
    mx, mt, mb = 0.65 * inch, 0.6 * inch, 0.75 * inch
    FW = PW - 2 * mx - 12          # the frame's own padding is 6 pt a side

    base = ParagraphStyle("body", fontName="Helvetica", fontSize=9.5, leading=13, textColor=col(C.text),
                          spaceAfter=5, alignment=TA_LEFT)
    st = {
        "body": base,
        "lead": ParagraphStyle("lead", base, fontSize=11, leading=15, spaceAfter=6),
        "h2": ParagraphStyle("h2", base, fontName="Helvetica-Bold", fontSize=12.5, leading=16, spaceBefore=9,
                             spaceAfter=4, textColor=col(C.graphite), keepWithNext=1),
        "h3": ParagraphStyle("h3", base, fontName="Helvetica-Bold", fontSize=10, leading=13, spaceBefore=3,
                             spaceAfter=2, textColor=col(C.graphite), keepWithNext=1),
        "li": ParagraphStyle("li", base, spaceAfter=2),
        "card_t": ParagraphStyle("card_t", base, fontName="Helvetica-Bold", fontSize=9.5, leading=12, spaceAfter=2,
                                 textColor=col(C.graphite)),
        "card": ParagraphStyle("card", base, fontSize=8.5, leading=11, spaceAfter=0),
        "cell": ParagraphStyle("cell", base, fontSize=8.5, leading=11, spaceAfter=0),
        "cell_h": ParagraphStyle("cell_h", base, fontName="Helvetica-Bold", fontSize=8.5, leading=11, spaceAfter=0),
        "title": ParagraphStyle("title", base, fontName="Helvetica-Bold", fontSize=24, leading=28, spaceAfter=2,
                                textColor=col(C.graphite)),
        "sub": ParagraphStyle("sub", base, fontSize=12.5, leading=16, textColor=col(C.text2), spaceAfter=2),
        "meta": ParagraphStyle("meta", base, fontSize=8.5, leading=11, textColor=col(C.text2), spaceAfter=0),
        "caption": ParagraphStyle("caption", base, fontSize=7.5, leading=9.5, textColor=col(C.text2),
                                  alignment=1, spaceAfter=0),
    }

    def markup(text: str) -> str:
        out = []
        for r in inline(text):
            t = html.escape(r.text, quote=False)
            if r.code:
                t = f'<font name="Courier">{t}</font>'
            if r.bold:
                t = f"<b>{t}</b>"
            if r.italic:
                t = f"<i>{t}</i>"
            if r.link:
                t = f'<a href="{html.escape(r.link)}" color="#{C.accent_text}">{t}</a>'
            out.append(t)
        return "".join(out)

    class Placeholder(Flowable):
        def __init__(self, w, h, text):
            super().__init__()
            self.w, self.h, self.label = w, h, text

        def wrap(self, aw, ah):
            return self.w, self.h

        def draw(self):
            c = self.canv
            c.setFillColor(col(C.well))
            c.setStrokeColor(col(C.outline))
            c.setDash(3, 2)
            c.roundRect(0, 0, self.w, self.h, 6, fill=1, stroke=1)
            p = Paragraph(html.escape(self.label), ParagraphStyle("ph", st["caption"], fontSize=8, leading=10))
            pw, ph = p.wrap(self.w - 12, self.h)
            p.drawOn(c, 6, (self.h - ph) / 2)

    def picture(ref: str, alt: str, w: float, h: float):
        path = source / ref
        size = image_size(path) if path.exists() else None
        if not size:
            problems.append(("warn", f"summary: image {ref} is missing; drew a placeholder (run with --pull?)"))
            what = (manifest.get(manifest_key(ref)) or {}).get("what") or alt or ref
            return Placeholder(min(w, h * 0.5), h, what)
        _, _, fw, fh = fit_box(size[0], size[1], 0, 0, w, h)
        return Image(str(path), width=fw, height=fh)

    def flow_items(items: list, width: float) -> list:
        out = []
        k = 0
        while k < len(items):
            it = items[k]
            if it[0] == "p":
                out.append(Paragraph(markup(it[1]), st["body"]))
            elif it[0] == "bullets":
                out.append(ListFlowable(
                    [ListItem(Paragraph(markup(t), st["li"]), leftIndent=12 + 10 * lvl, bulletColor=col(C.text2))
                     for lvl, t in it[1]],
                    bulletType="bullet", start="•", leftIndent=12, bulletFontSize=8, spaceAfter=3))
            elif it[0] == "table":
                rows = it[1]
                ncols = max(len(r) for r in rows)
                data = [[Paragraph(markup(r[c] if c < len(r) else ""), st["cell_h" if i == 0 else "cell"])
                         for c in range(ncols)] for i, r in enumerate(rows)]
                t = Table(data, colWidths=[width / ncols] * ncols, repeatRows=1)
                t.setStyle(TableStyle([
                    ("BACKGROUND", (0, 0), (-1, 0), col(C.background)),
                    ("LINEBELOW", (0, 0), (-1, -1), 0.5, col(C.outline)),
                    ("VALIGN", (0, 0), (-1, -1), "TOP"),
                    ("TOPPADDING", (0, 0), (-1, -1), 3), ("BOTTOMPADDING", (0, 0), (-1, -1), 3),
                    ("LEFTPADDING", (0, 0), (-1, -1), 4), ("RIGHTPADDING", (0, 0), (-1, -1), 4),
                ]))
                out += [t, Spacer(1, 6)]
            elif it[0] == "image":
                row = []
                while k < len(items) and items[k][0] == "image":
                    row.append(items[k])
                    k += 1
                k -= 1
                n = len(row)
                cw = width / max(n, 3) if n < 3 else width / n
                h = float(meta.get("image-height", 2.0)) * inch
                cells = [[picture(ref, alt, cw - 8, h) for _, alt, ref in row],
                         [Paragraph(html.escape(alt), st["caption"]) for _, alt, _ in row]]
                t = Table(cells, colWidths=[cw] * n, hAlign="CENTER")
                t.setStyle(TableStyle([("ALIGN", (0, 0), (-1, -1), "CENTER"), ("VALIGN", (0, 0), (-1, -1), "BOTTOM"),
                                       ("LEFTPADDING", (0, 0), (-1, -1), 4), ("RIGHTPADDING", (0, 0), (-1, -1), 4),
                                       ("TOPPADDING", (0, 0), (-1, -1), 1), ("BOTTOMPADDING", (0, 0), (-1, -1), 1)]))
                out += [t, Spacer(1, 6)]
            k += 1
        return out

    def cards(blocks: list[Block], cols: int) -> Table:
        cw = FW / cols
        cells = []
        for b in blocks:
            inner = [Paragraph(markup(b.title), st["card_t"])]
            for it in b.items:
                if it[0] == "p":
                    inner.append(Paragraph(markup(it[1]), st["card"]))
                elif it[0] == "bullets":
                    inner += [Paragraph("• " + markup(t), st["card"]) for _, t in it[1]]
                elif it[0] == "image":
                    inner.append(picture(it[2], it[1], cw - 20, 1.4 * inch))
            cells.append(inner)
        while len(cells) % cols:
            cells.append("")
        data = [cells[i:i + cols] for i in range(0, len(cells), cols)]
        t = Table(data, colWidths=[cw] * cols)
        style = [("VALIGN", (0, 0), (-1, -1), "TOP"), ("LEFTPADDING", (0, 0), (-1, -1), 8),
                 ("RIGHTPADDING", (0, 0), (-1, -1), 8), ("TOPPADDING", (0, 0), (-1, -1), 6),
                 ("BOTTOMPADDING", (0, 0), (-1, -1), 7)]
        for i in range(len(blocks)):
            r, c = divmod(i, cols)
            style.append(("BACKGROUND", (c, r), (c, r), col(C.background)))
        style += [("LINEAFTER", (0, 0), (-2, -1), 3, colors.white), ("LINEBELOW", (0, 0), (-1, -2), 3, colors.white)]
        t.setStyle(TableStyle(style))
        return t

    story: list = []
    title_cell = [Paragraph(markup(meta.get("title", "Thingforge")), st["title"])]
    if meta.get("subtitle"):
        title_cell.append(Paragraph(markup(meta["subtitle"]), st["sub"]))
    byline = " · ".join(v for v in (meta.get("author"), f"As of {meta['as-of']}" if meta.get("as-of") else "",
                                    meta.get("milestone")) if v)
    if byline:
        title_cell.append(Paragraph(markup(byline), st["meta"]))
    icon_png = rounded_icon(256)
    icon = Image(icon_png, width=0.78 * inch, height=0.78 * inch, mask="auto") if icon_png else Spacer(1, 1)
    head = Table([[icon, title_cell]], colWidths=[0.98 * inch, FW - 0.98 * inch])
    head.setStyle(TableStyle([("VALIGN", (0, 0), (-1, -1), "MIDDLE"), ("LEFTPADDING", (0, 0), (-1, -1), 0),
                              ("RIGHTPADDING", (0, 0), (-1, -1), 0), ("BOTTOMPADDING", (0, 0), (-1, -1), 0)]))
    story += [head, Spacer(1, 10)]
    for it in doc.lead:
        if it[0] == "p":
            story.append(Paragraph(markup(it[1]), st["lead"]))
        else:
            story += flow_items([it], FW)

    for sec in doc.sections:
        heading = Paragraph(markup(sec.title), st["h2"])
        body = flow_items(sec.items, FW)
        if sec.layout == "cards" and sec.blocks:
            n = len(sec.blocks)
            cols = int(sec.attrs.get("columns", 3 if n in (3, 5, 6, 9) or n > 4 else n))
            body.append(cards(sec.blocks, cols))
        else:
            for b in sec.blocks:
                body.append(Paragraph(markup(b.title + (f" {DONE_MARK}" if b.done else "")), st["h3"]))
                body += flow_items(b.items, FW)
        if "break" in sec.attrs:
            story.append(PageBreak())
        story += [heading] + body

    as_of = meta.get("as-of", "")
    pages = {"n": 0}

    class Numbered(rl_canvas.Canvas):
        def __init__(self, *a, **k):
            super().__init__(*a, **k)
            self._pages = []

        def showPage(self):
            self._pages.append(dict(self.__dict__))
            self._startPage()

        def save(self):
            pages["n"] = len(self._pages)
            for state in self._pages:
                self.__dict__.update(state)
                self.setFont("Helvetica", 7.5)
                self.setFillColor(col(C.text2))
                self.drawString(mx + 6, 0.42 * inch, FOOTER_LICENCE)
                right = f"As of {as_of} · page {self._pageNumber} of {pages['n']}" if as_of else \
                    f"Page {self._pageNumber} of {pages['n']}"
                self.drawRightString(PW - mx - 6, 0.42 * inch, right)
                super().showPage()
            super().save()

    target = (out / SUMMARY_NAME) if out is not None else io.BytesIO()
    pdf = SimpleDocTemplate(str(target) if out is not None else target, pagesize=letter, leftMargin=mx,
                            rightMargin=mx, topMargin=mt, bottomMargin=mb, title=meta.get("title", "Thingforge"),
                            author=meta.get("author", ""), subject="Executive summary")
    try:
        pdf.build(story, canvasmaker=Numbered)
    except LayoutError as e:
        problems.append(("error", f"summary: something is too big for a page: {e}"))
        return problems
    limit = int(meta.get("pages", 2))
    if pages["n"] > limit:
        problems.append(("error", f"summary: {pages['n']} pages, more than the {limit} it may have (overflow)"))
    return problems


# --------------------------------------------------------------------------- command line

def main(argv=None) -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--source", type=Path, default=REPO.parent / "forge-business/docs/pitch")
    ap.add_argument("--out", type=Path)
    ap.add_argument("--pull", action="store_true", help="fetch the images in images.json first")
    ap.add_argument("--only", choices=["deck", "summary"])
    ap.add_argument("--no-check", action="store_true", help="skip check.py")
    a = ap.parse_args(argv)
    source = a.source.resolve()
    out = (a.out or a.source).resolve()
    out.mkdir(parents=True, exist_ok=True)

    if a.pull:
        for p in pull_images(source):
            print(f"pull: {p}", file=sys.stderr)

    problems: list[tuple[str, str]] = []
    deck = summary = None
    if a.only in (None, "deck"):
        problems += build_deck(source, out)
        deck = parse(source / "deck.md")
        print(f"wrote {out / DECK_NAME}")
    if a.only in (None, "summary"):
        problems += build_summary(source, out)
        summary = parse(source / "executive-summary.md")
        print(f"wrote {out / SUMMARY_NAME}")
    print(f"wrote {write_notice(source, out, deck, summary)}")

    if a.no_check:
        for level, msg in problems:
            print(f"{level}: {msg}", file=sys.stderr)
        return 1 if any(l == "error" for l, _ in problems) else 0
    sys.path.insert(0, str(HERE))
    import check

    return check.run(source, out, layout=problems, only=a.only)


if __name__ == "__main__":
    sys.exit(main())
