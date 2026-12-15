#!/usr/bin/env python3
# SPDX-License-Identifier: MPL-2.0
"""Variants of the app icon: siblings and alternates built from the same layers as Thingforge's icon.

Each row of VARIANTS names a variant and only what differs from Thingforge's icon: the background,
the glow, which layers it has, a code-drawn badge or a code-drawn picture of its own, and a tint
(one color, as iOS's tinted look draws it). Each built variant gets, under
design/brand/icon/export/variants/<name>/:
  icon-composer/    its layers on the 1024 canvas, background first, for Icon Composer
  AppIcon-1024.png  the full icon, flattened
  preview.png       the icon rounded at real sizes, on light and dark
and export/variants/preview.png shows Thingforge's icon and every variant side by side.

`--install <folder>` then writes each variant as a ready Icon Composer document, <document>.icon
(the background as its fill, the layers in one group, as Thingforge.icon), into an app's sources,
and with `--thumbnails <folder>` a 256 px IconPreview-<document>.png of each for its icon picker, plus
IconMark.png (the first variant's picture on transparency, 512 px) for an icon maker:
  python3 tools/icons/variants.py --install ../forge-ios/Gallery/Sources \
      --thumbnails ../forge-ios/Gallery/Sources/Settings/AppIcons

Code-drawn layers (the swatch badge, the nozzle dial) are SVG written here in the brand colors
(design/tokens/brand.tokens.json) and rendered with rsvg-convert, or ImageMagick when it's missing.

Run with the rest: python3 tools/icons/build.py; or only these: python3 tools/icons/build.py --variants
"""
from __future__ import annotations

import argparse
import json
import math
import shutil
import subprocess
import tempfile
from dataclasses import dataclass, field
from pathlib import Path

import build as base

SIZE = base.SIZE

# Brand colors (design/tokens/brand.tokens.json and color.tokens.json, dark-mode values where the
# ground is dark).
EMBER, EMBER_DARK = "#E0531B", "#FF6A2E"
EMBER_GLOW, EMBER_LINE = "#FFD27A", "#FFF1C8"
BRONZE, BRONZE_DARK, BRONZE_DEEP, BRONZE_LIGHT = "#B8693C", "#C9784A", "#9A532C", "#D89A74"
STEEL, STEEL_DARK, STEEL_LIGHT = "#55657A", "#8FA2B8", "#A5B5C8"
GRAY = "#8A8C92"

# The layers a variant can list, back to front. These four come from Thingforge's icon; "shade" (a
# soft shadow under the anvil, for lighter grounds) and the code-drawn ones are made here.
ANVIL_LAYERS = ("glow", "anvil", "reflection", "spark")
SHADED_LAYERS = ("glow", "shade", "anvil", "reflection", "spark")


@dataclass(frozen=True)
class Variant:
    name: str                         # folder under export/variants/
    document: str                     # the Icon Composer document's name, without .icon
    background: tuple[str, str]       # top to bottom
    layers: tuple[str, ...] = ANVIL_LAYERS
    glow: dict = field(default_factory=dict)   # changes to build.GLOW
    anvil_level: str = base.ANVIL_LEVEL
    anvil_gamma: str = base.ANVIL_GAMMA
    badge: str | None = None          # a code-drawn layer on top: "swatches"
    swatch: str = "#F4F6F9"           # the badge's swatches; the last one is always ember
    tint: str | None = None           # draw every layer in this one color
    built: bool = True
    about: str = ""


# The table. Light, Dark and Mono are the Gallery's alternates (Settings › App Icon), so they keep its
# swatch badge; a Thingforge set would be the same rows without it. `document` is the icon's name in
# the app: the primary icon's, or the alternate's in ASSETCATALOG_COMPILER_ALTERNATE_APPICON_NAMES.
VARIANTS: list[Variant] = [
    Variant(
        "gallery", "Gallery", ("#8396AD", "#43536A"), layers=SHADED_LAYERS,
        glow=dict(strength=0.24), badge="swatches",
        about="The Gallery app: Thingforge's anvil on a lighter steel ground, with a 2x2 swatch grid (the kit) "
              "in the free corner, so the two never look alike on a Home Screen."),
    Variant(
        "light", "Gallery-Light", ("#F6F8FB", "#D5DCE5"), layers=SHADED_LAYERS,
        glow=dict(strength=0.42), anvil_gamma="0.78", badge="swatches", swatch=STEEL,
        about="A light ground; the steel a little darker so it holds its edge."),
    Variant(
        "dark", "Gallery-Dark", ("#151A21", "#05070A"),
        glow=dict(strength=0.36), badge="swatches",
        about="A deeper graphite, near black, the glow a little stronger."),
    Variant(
        "mono", "Gallery-Mono", ("#202327", "#0A0B0D"), layers=("anvil", "spark"), badge="swatches",
        tint="#E9EEF4",
        about="One color, as iOS's tinted look draws it: the spark brightest, the steel mid gray."),
    Variant(
        "nozzle-dial", "Gallery-NozzleDial", base.BACKGROUND, layers=("heat", "dial", "nozzle"),
        about="A nozzle seen head-on inside a temperature dial, drawn here in ember, bronze and steel. "
              "Offered as a Gallery alternate (Tune's dial fits a tuning app)."),
    Variant(
        "camera", "Camera", base.BACKGROUND, built=False,
        about="The Camera app's icon: not designed yet."),
]


# Drawing ---------------------------------------------------------------------------------------

def _svg(out: Path, body: str, defs: str = "") -> None:
    src = out.with_suffix(".svg")
    src.write_text(
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{SIZE}" height="{SIZE}" viewBox="0 0 {SIZE} {SIZE}">'
        f"<defs>{defs}</defs>{body}</svg>")
    if shutil.which("rsvg-convert"):
        subprocess.run(["rsvg-convert", "-w", str(SIZE), "-h", str(SIZE), "-o", str(out), str(src)], check=True)
    else:
        base.magick("-background", "none", src, out)
    src.unlink()


def _swatches(out: Path, swatch: str) -> None:
    """A 2x2 grid of rounded swatches in the free top-left corner, the one nearest the spark ember."""
    x0, y0, tile, gap, radius = 132, 138, 104, 24, 26
    colors = (swatch, swatch, swatch, EMBER)
    defs = ('<filter id="s" x="-30%" y="-30%" width="160%" height="160%">'
            '<feDropShadow dx="0" dy="10" stdDeviation="10" flood-color="#0B1018" flood-opacity="0.45"/></filter>'
            '<linearGradient id="sheen" x1="0" y1="0" x2="0" y2="1">'
            '<stop offset="0" stop-color="#FFFFFF" stop-opacity="0.35"/>'
            '<stop offset="1" stop-color="#FFFFFF" stop-opacity="0"/></linearGradient>')
    tiles = []
    for i, color in enumerate(colors):
        x, y = x0 + (i % 2) * (tile + gap), y0 + (i // 2) * (tile + gap)
        tiles.append(f'<rect x="{x}" y="{y}" width="{tile}" height="{tile}" rx="{radius}" fill="{color}"/>'
                     f'<rect x="{x}" y="{y}" width="{tile}" height="{tile / 2}" rx="{radius}" fill="url(#sheen)"/>')
    _svg(out, f'<g filter="url(#s)">{"".join(tiles)}</g>', defs)


CENTER, DIAL_RADIUS, DIAL_WIDTH = 512, 388, 46
DIAL_START, DIAL_SWEEP, DIAL_VALUE = 135.0, 270.0, 0.74   # degrees clockwise from 3 o'clock


def _point(angle: float, radius: float) -> tuple[float, float]:
    a = math.radians(angle)
    return CENTER + radius * math.cos(a), CENTER + radius * math.sin(a)


def _arc(a0: float, a1: float, radius: float) -> str:
    (x0, y0), (x1, y1) = _point(a0, radius), _point(a1, radius)
    large = 1 if a1 - a0 > 180 else 0
    return f"M{x0:.2f},{y0:.2f} A{radius},{radius} 0 {large} 1 {x1:.2f},{y1:.2f}"


def _mix(c0: str, c1: str, t: float) -> str:
    a, b = (tuple(int(c[i:i + 2], 16) for i in (1, 3, 5)) for c in (c0, c1))
    return "#" + "".join(f"{round(x + (y - x) * t):02X}" for x, y in zip(a, b))


def _temperature(t: float) -> str:
    """brand.temperature on a dark ground: steel, gray, bronze, ember."""
    stops = (STEEL_DARK, GRAY, BRONZE_DARK, EMBER_DARK)
    t = min(max(t, 0.0), 1.0) * (len(stops) - 1)
    i = min(int(t), len(stops) - 2)
    return _mix(stops[i], stops[i + 1], t - i)


def _dial(out: Path) -> None:
    """The ring: a dark track, a value arc warming from steel to ember, ticks, and the knob."""
    end = DIAL_START + DIAL_SWEEP * DIAL_VALUE
    parts = [f'<path d="{_arc(DIAL_START, DIAL_START + DIAL_SWEEP, DIAL_RADIUS)}" fill="none" stroke="#2C3542" '
             f'stroke-width="{DIAL_WIDTH}" stroke-linecap="round"/>']
    steps = 96
    sx, sy = _point(DIAL_START, DIAL_RADIUS)
    parts.append(f'<circle cx="{sx:.2f}" cy="{sy:.2f}" r="{DIAL_WIDTH / 2}" fill="{_temperature(0)}"/>')
    for i in range(steps):
        a0 = DIAL_START + (end - DIAL_START) * i / steps
        a1 = DIAL_START + (end - DIAL_START) * (i + 1) / steps + 0.4
        parts.append(f'<path d="{_arc(a0, min(a1, end), DIAL_RADIUS)}" fill="none" '
                     f'stroke="{_temperature(i / (steps - 1))}" stroke-width="{DIAL_WIDTH}"/>')
    for i in range(28):
        a = DIAL_START + DIAL_SWEEP * i / 27
        major = i % 9 == 0
        (x0, y0), (x1, y1) = _point(a, 334 if major else 344), _point(a, 362)
        lit = a <= end
        parts.append(f'<line x1="{x0:.2f}" y1="{y0:.2f}" x2="{x1:.2f}" y2="{y1:.2f}" '
                     f'stroke="{STEEL_LIGHT if lit else STEEL}" stroke-opacity="{0.9 if lit else 0.6}" '
                     f'stroke-width="{9 if major else 6}" stroke-linecap="round"/>')
    kx, ky = _point(end, DIAL_RADIUS)
    defs = ('<radialGradient id="k" cx="0.4" cy="0.35" r="0.7">'
            f'<stop offset="0" stop-color="{EMBER_LINE}"/><stop offset="0.55" stop-color="{EMBER_GLOW}"/>'
            f'<stop offset="1" stop-color="{EMBER_DARK}"/></radialGradient>'
            '<filter id="kg" x="-100%" y="-100%" width="300%" height="300%">'
            f'<feDropShadow dx="0" dy="0" stdDeviation="14" flood-color="{EMBER_DARK}" flood-opacity="0.8"/></filter>')
    parts.append(f'<circle cx="{kx:.2f}" cy="{ky:.2f}" r="{DIAL_WIDTH / 2 + 10}" fill="url(#k)" '
                 f'stroke="#FFFFFF" stroke-opacity="0.85" stroke-width="5" filter="url(#kg)"/>')
    _svg(out, "".join(parts), defs)


def _nozzle(out: Path) -> None:
    """The nozzle head-on: a hex nut with beveled steel edges, a brass tip, and the hot orifice."""
    outer, inner, light = 252, 206, math.radians(-125)   # light from the top left
    rim = [_point(60 * i, outer) for i in range(6)]
    face = [_point(60 * i, inner) for i in range(6)]
    bevels = []
    for i in range(6):
        j = (i + 1) % 6
        facing = math.cos(math.radians(60 * i + 30) - light)
        shade = _mix("#4A586B", "#E2E9F1", (facing + 1) / 2)
        quad = " ".join(f"{x:.2f},{y:.2f}" for x, y in (rim[i], rim[j], face[j], face[i]))
        bevels.append(f'<polygon points="{quad}" fill="{shade}" stroke="{shade}" stroke-width="1.5" '
                      f'stroke-linejoin="round"/>')
    outline = " ".join(f"{x:.2f},{y:.2f}" for x, y in rim)
    flat = " ".join(f"{x:.2f},{y:.2f}" for x, y in face)
    defs = ('<filter id="d" x="-30%" y="-30%" width="160%" height="160%">'
            '<feDropShadow dx="0" dy="16" stdDeviation="18" flood-color="#05070A" flood-opacity="0.65"/></filter>'
            '<linearGradient id="face" x1="0.2" y1="0" x2="0.8" y2="1">'
            '<stop offset="0" stop-color="#A9B8C9"/><stop offset="1" stop-color="#6A7B90"/></linearGradient>'
            '<radialGradient id="seat" cx="0.5" cy="0.5" r="0.5">'
            '<stop offset="0.8" stop-color="#3A4757"/><stop offset="1" stop-color="#56667B"/></radialGradient>'
            '<radialGradient id="brass" cx="0.36" cy="0.3" r="0.8">'
            f'<stop offset="0" stop-color="#F2C9A4"/><stop offset="0.45" stop-color="{BRONZE_DARK}"/>'
            f'<stop offset="1" stop-color="{BRONZE_DEEP}"/></radialGradient>'
            '<radialGradient id="cone" cx="0.62" cy="0.66" r="0.75">'
            f'<stop offset="0" stop-color="#F4CDA8"/><stop offset="1" stop-color="{BRONZE}"/></radialGradient>'
            '<radialGradient id="hot" cx="0.5" cy="0.5" r="0.5">'
            f'<stop offset="0" stop-color="#FFFFFF"/><stop offset="0.35" stop-color="{EMBER_LINE}"/>'
            f'<stop offset="0.75" stop-color="{EMBER_GLOW}"/>'
            f'<stop offset="1" stop-color="{EMBER_DARK}"/></radialGradient>')
    body = (f'<g filter="url(#d)"><polygon points="{outline}" fill="#56667B"/>{"".join(bevels)}</g>'
            f'<polygon points="{flat}" fill="url(#face)"/>'
            f'<circle cx="{CENTER}" cy="{CENTER}" r="150" fill="url(#seat)"/>'
            f'<circle cx="{CENTER}" cy="{CENTER}" r="132" fill="url(#brass)"/>'
            f'<circle cx="{CENTER}" cy="{CENTER}" r="74" fill="url(#cone)"/>'
            f'<circle cx="{CENTER}" cy="{CENTER}" r="74" fill="none" stroke="{BRONZE_DEEP}" stroke-opacity="0.6" '
            f'stroke-width="4"/>'
            f'<circle cx="{CENTER}" cy="{CENTER}" r="32" fill="#3A1A0B"/>'
            f'<circle cx="{CENTER}" cy="{CENTER}" r="23" fill="url(#hot)"/>')
    _svg(out, body, defs)


def _heat(out: Path, tmp: Path) -> None:
    """The warmth around the nozzle, under everything else."""
    base.radial(out, tmp, color=EMBER_DARK, strength=0.30, diameter=760, x=CENTER - 380, y=CENTER - 380)


# Building --------------------------------------------------------------------------------------

def _layer(name: str, variant: Variant, out: Path, tmp: Path) -> None:
    if name == "glow":
        base.radial(out, tmp, **{**base.GLOW, **variant.glow})
    elif name == "anvil":
        base.magick(base.SRC / "anvil.png", "-channel", "RGB", "-level", variant.anvil_level,
                    "-gamma", variant.anvil_gamma, "+channel", out)
    elif name == "reflection":
        warm = tmp / f"{variant.name}-warm.png"
        base.radial(warm, tmp, **base.REFLECTION)
        anvil = tmp / f"{variant.name}-anvil-for-reflection.png"
        _layer("anvil", variant, anvil, tmp)
        base.magick(warm, anvil, "-compose", "DstIn", "-composite", out)
    elif name == "shade":
        base.magick(base.SRC / "anvil.png", "-fill", "#0B1018", "-colorize", "100", "-channel", "A",
                    "-evaluate", "multiply", "0.55", "+channel", "-blur", "0x18", "-background", "none",
                    "-gravity", "north-west", "-splice", "0x22", "-crop", f"{SIZE}x{SIZE}+0+0", "+repage", out)
    elif name == "spark":
        shutil.copy(base.SRC / "spark.png", out)
    elif name == "swatches":
        _swatches(out, variant.swatch)
    elif name == "dial":
        _dial(out)
    elif name == "nozzle":
        _nozzle(out)
    elif name == "heat":
        _heat(out, tmp)
    else:
        raise ValueError(f"Unknown layer {name!r} in variant {variant.name!r}")


# How each layer is drawn in one color: (gray levels, operator). The spark ends brightest.
_MONO_LEVELS = {
    "shade": ("+level", "0%,0%"),
    "anvil": ("+level", "8%,62%"),
    "spark": ("-level", "0%,60%"),
    "swatches": ("+level", "30%,78%"),
}


def _tint(path: Path, name: str, color: str) -> None:
    op, levels = _MONO_LEVELS.get(name, ("+level", "0%,100%"))
    base.magick(path, "-colorspace", "gray", op, levels, "-colorspace", "sRGB",
                "-channel", "RGB", "+level-colors", f"black,{color}", "+channel", path)


def _srgb(hex_color: str) -> str:
    r, g, b = (int(hex_color[i:i + 2], 16) / 255 for i in (1, 3, 5))
    return f"srgb:{r:.5f},{g:.5f},{b:.5f},1.00000"


def _layer_names(variant: Variant) -> list[str]:
    return list(variant.layers) + ([variant.badge] if variant.badge else [])


def _document(variant: Variant, layers: list[tuple[str, Path]], out: Path) -> None:
    """An Icon Composer document like Thingforge.icon: the background as the fill (with the same fill for
    Dark, so the icon has one appearance), the layers in one group, glass translucency off."""
    if out.exists():
        shutil.rmtree(out)
    assets = out / "Assets"
    assets.mkdir(parents=True)
    for name, path in layers:
        shutil.copy(path, assets / f"{name}.png")
    fill = {"linear-gradient": [_srgb(variant.background[0]), _srgb(variant.background[1])]}
    doc = {
        "fill-specializations": [{"value": fill}, {"appearance": "dark", "value": fill}],
        "groups": [{
            "layers": [{"image-name": f"{name}.png", "name": name} for name, _ in layers],
            "shadow": {"kind": "neutral", "opacity": 0.5},
            "specular": False,
            "translucency": {"enabled": False, "value": 0.3},
        }],
        "supported-platforms": {"squares": "shared"},
    }
    (out / "icon.json").write_text(json.dumps(doc, indent=2) + "\n")


def _preview(full: Path, out: Path, tmp: Path, tag: str) -> None:
    sizes = (360, 180, 120, 87, 58, 40)
    rows = []
    for backdrop, label in (("#F2F2F7", "light"), ("#1C1C1E", "dark")):
        args: list[str | Path] = ["-size", "1180x420", f"xc:{backdrop}"]
        x = 30
        for px in sizes:
            r = tmp / f"{tag}-{label}-{px}.png"
            base.rounded(full, r, px)
            args += [r, "-geometry", f"+{x}+{30 + (360 - px) // 2}", "-composite"]
            x += px + 40
        row = tmp / f"{tag}-row-{label}.png"
        base.magick(*args, row)
        rows.append(row)
    base.magick(*rows, "-append", "-depth", "8", out)


def _sheet(icons: list[Path], out: Path, tmp: Path) -> None:
    """Every icon side by side, at 180 and 60, on light and dark: the first is Thingforge's."""
    rows = []
    width = 40 + len(icons) * 220
    for backdrop, label in (("#F2F2F7", "light"), ("#1C1C1E", "dark")):
        args: list[str | Path] = ["-size", f"{width}x320", f"xc:{backdrop}"]
        for i, icon in enumerate(icons):
            big, small = tmp / f"sheet-{label}-{i}-180.png", tmp / f"sheet-{label}-{i}-60.png"
            base.rounded(icon, big, 180)
            base.rounded(icon, small, 60)
            x = 40 + i * 220
            args += [big, "-geometry", f"+{x}+30", "-composite", small, "-geometry", f"+{x + 60}+230", "-composite"]
        row = tmp / f"sheet-{label}.png"
        base.magick(*args, row)
        rows.append(row)
    base.magick(*rows, "-append", "-depth", "8", out)


def build_variant(variant: Variant, root: Path, tmp: Path) -> Path:
    folder = root / variant.name
    ic = folder / "icon-composer"
    ic.mkdir(parents=True)
    background = ic / "background.png"
    base.magick("-size", f"{SIZE}x{SIZE}", f"gradient:{variant.background[0]}-{variant.background[1]}",
                "-depth", "8", background)
    layers = []
    for name in _layer_names(variant):
        path = ic / f"{name}.png"
        _layer(name, variant, path, tmp)
        if variant.tint:
            _tint(path, name, variant.tint)
        base.magick(path, "-depth", "8", path)
        layers.append((name, path))
    full = folder / "AppIcon-1024.png"
    args: list[str | Path] = [background]
    for _, path in layers:
        args += [path, "-composite"]
    base.magick(*args, "-alpha", "off", "-depth", "8", full)
    _preview(full, folder / "preview.png", tmp, variant.name)
    return full


def build_variants(root: Path) -> int:
    """Builds every variant marked built into `root`, replacing what was there. Returns the file count."""
    if root.exists():
        shutil.rmtree(root)
    root.mkdir(parents=True)
    fulls = []
    with tempfile.TemporaryDirectory() as t:
        tmp = Path(t)
        for variant in VARIANTS:
            if variant.built:
                fulls.append(build_variant(variant, root, tmp))
        thingforge = base.EXPORT / "ios-asset-catalog" / "AppIcon-1024.png"
        _sheet(([thingforge] if thingforge.exists() else []) + fulls, root / "preview.png", tmp)
    return sum(1 for p in root.rglob("*") if p.is_file())


def install(icons: Path, thumbnails: Path | None, root: Path) -> int:
    """Writes each built variant's Icon Composer document into `icons` (and its thumbnail into
    `thumbnails`) from the layers in `root`. Returns the number of icons."""
    built = [v for v in VARIANTS if v.built]
    for variant in built:
        ic = root / variant.name / "icon-composer"
        if not ic.exists():
            raise SystemExit(f"Build the variants first: {ic} is missing")
        _document(variant, [(name, ic / f"{name}.png") for name in _layer_names(variant)],
                  icons / f"{variant.document}.icon")
        if thumbnails:
            thumbnails.mkdir(parents=True, exist_ok=True)
            base.magick(root / variant.name / "AppIcon-1024.png", "-resize", "256x256", "-depth", "8", "-strip",
                        thumbnails / f"IconPreview-{variant.document}.png")
    if thumbnails:
        # The first variant's picture without its ground or badge, for an icon maker to put on grounds of its own.
        first = built[0]
        ic = root / first.name / "icon-composer"
        args: list[str | Path] = ["-size", f"{SIZE}x{SIZE}", "xc:none"]
        for name in first.layers:
            args += [ic / f"{name}.png", "-composite"]
        base.magick(*args, "-resize", "512x512", "-depth", "8", "-strip", thumbnails / "IconMark.png")
    return len(built)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="Build the icon variants, or install them into an app.")
    parser.add_argument("--install", type=Path, help="write each variant's .icon document into this folder")
    parser.add_argument("--thumbnails", type=Path, help="with --install: write 256 px previews into this folder")
    args = parser.parse_args()
    root = base.EXPORT / "variants"
    if args.install:
        print(f"Installed {install(args.install, args.thumbnails, root)} icons into {args.install}.")
    else:
        print(f"Built {build_variants(root)} variant files.")
