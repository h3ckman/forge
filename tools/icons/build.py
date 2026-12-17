#!/usr/bin/env python3
# SPDX-License-Identifier: MPL-2.0
"""Build every Thingforge icon asset from the two source layers.

Source of truth: design/brand/icon/src/anvil.png and src/spark.png (1024 x 1024, transparent,
aligned to each other). Everything else (the background, the glow behind the spark, the warm
light on the anvil, the brightening that keeps the anvil readable at small sizes) is set by the
constants below, so the look can be tuned here and rebuilt in one step.

Outputs, all regenerated (don't edit by hand), under design/brand/icon/export/:
  icon-composer/      the layers for Icon Composer: background, glow, anvil, reflection, spark
  ios-asset-catalog/  AppIcon-1024.png (the full icon) and AppIcon-1024-tinted.png (mono source)
  appstore/           AppStore-1024.png (no transparency, as App Store Connect requires)
  web/                favicons, apple-touch-icon, PWA and maskable icons
  github/             icon-512.png, mark-512.png (the anvil and spark on transparency) and
                      social-preview-1280x640.png (the repos' social preview: the mark on the background)
  mark/               the logo on transparency at the source's pixels (no resampling), centered by its
                      visible bounds: thingforge-mark-1024.png (no glow) and thingforge-mark-glow-1024.png
                      (the glow behind) on the 1024 canvas, thingforge-mark-square.png and
                      thingforge-mark-glow-square.png cropped square with 16 px around, and preview.png
                      (all four on white, gray, graphite and a checkerboard; only these: --mark)
  android/            adaptive-icon foreground, background and monochrome, and the Play Store icon
  preview/           preview.png: the icon at every size, rounded, plus the tinted look
  motion/             the printed mark's toolpath and its four layers at 512 px (motion.py)
  variants/           the Gallery's icon, the Light, Dark and Mono alternates and other variants (variants.py;
                      only these: --variants)

Needs ImageMagick 7 (`magick`): brew install imagemagick. Run from anywhere: python3 tools/icons/build.py
[--variants | --mark]
"""
from __future__ import annotations

import math
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

import motion  # the printed mark's toolpath and layers (tools/icons/motion.py)

ROOT = Path(__file__).resolve().parents[2]
ICON = ROOT / "design/brand/icon"
SRC, EXPORT = ICON / "src", ICON / "export"
SIZE = 1024

# The look. Colours are sRGB hex; strengths are 0 to 1.
BACKGROUND = ("#2A3342", "#171E27")   # top to bottom, deep blue graphite
GLOW = dict(color="#FF7A1F", strength=0.30, diameter=880, x=215, y=10)        # halo behind the spark
REFLECTION = dict(color="#FF9A50", strength=0.32, diameter=560, x=375, y=160)  # warm light on the anvil
ANVIL_LEVEL = "0%,100%"   # raise the top (e.g. 0%,85%) to brighten the steel if a darker anvil is used
ANVIL_GAMMA = "1.0"
CORNER = 0.2237          # iOS-like corner radius, previews only (iOS rounds the real icon itself)


# ImageMagick writes the time into PNGs unless told not to; without it every build is byte for
# byte the same, so CI can rebuild and diff.
PNG_FLAGS = ("-define", "png:exclude-chunks=date,time")


def magick(*args: str | Path) -> None:
    """Runs ImageMagick; a PNG written last gets no time chunks."""
    parts = list(map(str, args))
    if parts and parts[-1].endswith(".png"):
        parts[-1:-1] = PNG_FLAGS
    subprocess.run(["magick", *parts], check=True)


def radial(out: Path, tmp: Path, color: str, strength: float, diameter: int, x: int, y: int) -> None:
    """A soft disc of `color` fading to transparent, placed at (x, y) on the 1024 canvas."""
    mask, disc = tmp / f"{out.stem}-mask.png", tmp / f"{out.stem}-disc.png"
    magick("-size", f"{diameter}x{diameter}", "radial-gradient:white-black",
           "-evaluate", "pow", "1.6", "-evaluate", "multiply", str(strength), mask)
    magick("-size", f"{diameter}x{diameter}", f"xc:{color}", mask, "-alpha", "off",
           "-compose", "CopyOpacity", "-composite", disc)
    magick("-size", f"{SIZE}x{SIZE}", "xc:none", disc, "-geometry", f"+{x}+{y}",
           "-compose", "Over", "-composite", out)


def rounded(src: Path, out: Path, px: int) -> None:
    r = round(px * CORNER)
    magick(src, "-alpha", "set", "-resize", f"{px}x{px}", "(", "-size", f"{px}x{px}", "xc:none", "-fill", "white",
           "-draw", f"roundrectangle 0,0,{px - 1},{px - 1},{r},{r}", ")",
           "-compose", "DstIn", "-composite", out)


def build_layers(ic: Path, tmp: Path) -> None:
    """The five Icon Composer layers, back to front: background, glow, anvil, reflection, spark."""
    magick("-size", f"{SIZE}x{SIZE}", f"gradient:{BACKGROUND[0]}-{BACKGROUND[1]}", ic / "background.png")
    radial(ic / "glow.png", tmp, **GLOW)
    magick(SRC / "anvil.png", "-channel", "RGB", "-level", ANVIL_LEVEL, "-gamma", ANVIL_GAMMA, "+channel", ic / "anvil.png")
    radial(tmp / "warm.png", tmp, **REFLECTION)
    magick(tmp / "warm.png", ic / "anvil.png", "-compose", "DstIn", "-composite", ic / "reflection.png")
    shutil.copy(SRC / "spark.png", ic / "spark.png")


# The mark's visible bounds are its pixels more opaque than this. The glow and the spark's haze
# reach the canvas edges faintly, so a plain -trim would keep the whole canvas.
MARK_ALPHA = "3%"
# Labels on the mark's preview sheet: the first font found; with none, the sheet has no labels.
FONTS = ("/System/Library/Fonts/SFNS.ttf", "/System/Library/Fonts/Helvetica.ttc",
         "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf")


# Padding around the visible bounds on each side of the tight square crops.
MARK_PAD = 16


def bounds(src: Path) -> tuple[int, int, int, int]:
    """The visible bounds of `src` (alpha above MARK_ALPHA) as width, height, x, y."""
    box = subprocess.run(["magick", str(src), "-alpha", "extract", "-threshold", MARK_ALPHA, "-format", "%@", "info:"],
                         check=True, capture_output=True, text=True).stdout.strip()  # WxH+X+Y
    size, x, y = box.split("+")
    w, h = map(int, size.split("x"))
    return w, h, int(x), int(y)


def centered(src: Path, out: Path) -> None:
    """Moves `src` so its visible bounds sit centered on the 1024 canvas, at its own resolution."""
    w, h, x, y = bounds(src)
    dx, dy = (SIZE - w) // 2 - x, (SIZE - h) // 2 - y
    magick("-size", f"{SIZE}x{SIZE}", "xc:none", src, "-geometry", f"{dx:+d}{dy:+d}",
           "-compose", "Over", "-composite", out)


def squared(src: Path, out: Path) -> None:
    """Crops `src` to a square around its visible bounds: the longer edge plus MARK_PAD each side."""
    w, h, x, y = bounds(src)
    side = max(w, h) + 2 * MARK_PAD
    left, top = math.floor(x + (w - side) / 2), math.floor(y + (h - side) / 2)
    magick(src, "-crop", f"{side}x{side}{left:+d}{top:+d}", "+repage", out)


def build_mark(ic: Path, out: Path, tmp: Path) -> int:
    """The logo on transparency, with and without the glow, on the 1024 canvas and cropped square,
    and a preview of them; returns the count."""
    out.mkdir(parents=True, exist_ok=True)
    magick(ic / "anvil.png", ic / "reflection.png", "-composite", ic / "spark.png", "-composite", tmp / "plain.png")
    magick(ic / "glow.png", ic / "anvil.png", "-composite", ic / "reflection.png", "-composite",
           ic / "spark.png", "-composite", tmp / "glow.png")
    marks = []
    for name in ("thingforge-mark", "thingforge-mark-glow"):
        src = tmp / ("glow.png" if name.endswith("glow") else "plain.png")
        centered(src, out / f"{name}-1024.png")
        squared(out / f"{name}-1024.png", out / f"{name}-square.png")
        marks += [out / f"{name}-1024.png", out / f"{name}-square.png"]

    tile, gap, label = 360, 16, 34
    font = next((f for f in FONTS if Path(f).exists()), None)
    grounds = (("white", ("xc:white",)), ("gray", ("xc:#E5E5EA",)),
               ("graphite", (f"gradient:{BACKGROUND[0]}-{BACKGROUND[1]}",)),
               ("checker", ("pattern:checkerboard", "-fill", "#9A9A9E", "-opaque", "black",
                            "-fill", "#6E6E73", "-opaque", "white")))
    rows = []
    for mark in marks:
        cells = []
        for name, ground in grounds:
            cell = tmp / f"{mark.stem}-{name}.png"
            args: list[str | Path] = ["-size", f"{tile}x{tile}", *ground, "(", mark, "-resize", f"{tile}x{tile}", ")",
                                      "-compose", "Over", "-composite"]
            if font:
                args += ["-background", "white", "(", "-size", f"{tile}x{label}", "-font", font, "-pointsize", "14",
                         "-fill", "#1C1C1E", "-gravity", "center", f"label:{mark.stem} · on {name}", ")", "-append"]
            magick(*args, cell)
            cells.append(cell)
        row = tmp / f"row-{mark.stem}.png"
        magick("-background", "white", *cells, "-splice", f"{gap}x0", "+append", "-gravity", "east",
               "-splice", f"{gap}x0", "-gravity", "north", "-splice", f"0x{gap}", row)
        rows.append(row)
    magick("-background", "white", *rows, "-append", "-gravity", "south", "-splice", f"0x{gap}", "+repage", out / "preview.png")
    return len(marks) + 1


def main() -> int:
    if not shutil.which("magick"):
        print("Needs ImageMagick 7 (`magick`): brew install imagemagick", file=sys.stderr)
        return 1
    for name in ("anvil.png", "spark.png"):
        if not (SRC / name).exists():
            print(f"Missing source layer: {SRC / name}", file=sys.stderr)
            return 1
    import variants  # imported here: variants.py imports this module
    if "--variants" in sys.argv[1:]:
        print(f"Built {variants.build_variants(EXPORT / 'variants')} variant files.")
        return 0
    if "--mark" in sys.argv[1:]:
        with tempfile.TemporaryDirectory() as t:
            tmp = Path(t)
            (tmp / "layers").mkdir()
            build_layers(tmp / "layers", tmp)
            print(f"Built {build_mark(tmp / 'layers', EXPORT / 'mark', tmp)} mark files.")
        return 0

    if EXPORT.exists():
        shutil.rmtree(EXPORT)
    dirs = {d: EXPORT / d for d in ("icon-composer", "ios-asset-catalog", "appstore", "web", "github", "android", "preview")}
    for d in dirs.values():
        d.mkdir(parents=True)
    ic = dirs["icon-composer"]
    count = 0

    with tempfile.TemporaryDirectory() as t:
        tmp = Path(t)
        build_layers(ic, tmp)
        count += 5

        full = dirs["ios-asset-catalog"] / "AppIcon-1024.png"
        magick(ic / "background.png", ic / "glow.png", "-composite", ic / "anvil.png", "-composite",
               ic / "reflection.png", "-composite", ic / "spark.png", "-composite", full)
        # Mono source for tinted and clear looks: the spark brightest, the steel compressed to mid greys.
        mark = tmp / "mark.png"
        magick(ic / "glow.png", ic / "anvil.png", "-composite", ic / "reflection.png", "-composite",
               ic / "spark.png", "-composite", mark)
        magick("-size", f"{SIZE}x{SIZE}", "xc:black", "(", ic / "anvil.png", "-colorspace", "gray",
               "+level", "8%,62%", ")", "-composite", "(", ic / "spark.png", "-colorspace", "gray",
               "-level", "0%,60%", ")", "-composite", "-colorspace", "gray",
               dirs["ios-asset-catalog"] / "AppIcon-1024-tinted.png")
        magick(full, "-alpha", "off", "-background", BACKGROUND[1], "-flatten", dirs["appstore"] / "AppStore-1024.png")
        count += 3

        web = dirs["web"]
        for name, px in (("apple-touch-icon.png", 180), ("icon-192.png", 192), ("icon-512.png", 512), ("favicon-32.png", 32)):
            magick(full, "-resize", f"{px}x{px}", web / name)
        magick(full, "-define", "icon:auto-resize=48,32,16", web / "favicon.ico")
        # Maskable: content inside the 80% safe zone on the background.
        magick(ic / "background.png", "(", mark, "-resize", "80%", ")", "-gravity", "center", "-composite",
               "-resize", "512x512", web / "icon-maskable-512.png")
        count += 6

        magick(full, "-resize", "512x512", dirs["github"] / "icon-512.png")
        magick(mark, "-trim", "+repage", "-resize", "460x460", "-background", "none", "-gravity", "center",
               "-extent", "512x512", dirs["github"] / "mark-512.png")
        magick("-size", "1280x640", f"gradient:{BACKGROUND[0]}-{BACKGROUND[1]}", "(", mark, "-resize", "560x560", ")",
               "-gravity", "center", "-composite", dirs["github"] / "social-preview-1280x640.png")
        count += 3

        android = dirs["android"]
        # Adaptive icon: 108 dp canvas, the inner 72 dp is always shown, so the mark sits in 2/3.
        magick("-size", "432x432", "xc:none", "(", mark, "-resize", "288x288", ")", "-gravity", "center",
               "-composite", android / "ic_launcher_foreground.png")
        magick(ic / "background.png", "-resize", "432x432", android / "ic_launcher_background.png")
        magick("-size", "432x432", "xc:none", "(", mark, "-resize", "288x288", "-alpha", "extract",
               "-threshold", "35%", "-background", "white", "-alpha", "shape", ")", "-gravity", "center",
               "-composite", android / "ic_launcher_monochrome.png")
        magick(full, "-resize", "512x512", android / "play-store-512.png")
        count += 4

        # Preview sheet: the icon rounded at real sizes, on light and dark backdrops, plus tinted.
        sheet = []
        for backdrop, label in (("#F2F2F7", "light"), ("#1C1C1E", "dark")):
            parts = []
            for px in (360, 180, 120, 87, 58, 40):
                r = tmp / f"{label}-{px}.png"
                rounded(full, r, px)
                parts.append(r)
            tinted = tmp / f"{label}-tinted.png"
            rounded(dirs["ios-asset-catalog"] / "AppIcon-1024-tinted.png", tinted, 180)
            row = tmp / f"row-{label}.png"
            args: list[str | Path] = ["-size", "1440x420", f"xc:{backdrop}"]
            x = 30
            for p, px in zip(parts, (360, 180, 120, 87, 58, 40)):
                args += [p, "-geometry", f"+{x}+{30 + (360 - px) // 2}", "-composite"]
                x += px + 40
            args += [tinted, "-geometry", f"+{x + 20}+{30 + 90}", "-composite", row]
            magick(*args)
            sheet.append(row)
        magick(*sheet, "-append", dirs["preview"] / "preview.png")
        count += 1

        count += build_mark(ic, EXPORT / "mark", tmp)

    count += motion.build(ic, EXPORT / "motion")
    count += variants.build_variants(EXPORT / "variants")
    print(f"Built {count} exports from {SRC.relative_to(ROOT)}.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
