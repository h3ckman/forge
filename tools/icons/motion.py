#!/usr/bin/env python3
# SPDX-License-Identifier: MPL-2.0
"""Build the printed mark's motion assets from the icon's Icon Composer layers.

The printed reveal (docs/research/printed-icon.md, technique c) draws the icon as if a printer
were printing it: the anvil revealed bead by bead behind a moving hot end, the glow following
the nozzle, the reflection and spark arriving with the strike. The apps draw it from these files,
so iOS, the web and Android print the same path:

  export/motion/toolpath.json   the canvas, the layer height, each layer's top, bottom and
                                segments (serpentine), and the spark's origin (the strike point)
  export/motion/{glow,anvil,reflection,spark}-512.png
                                the four layers at 512 px, without the background
  export/motion/background-512.png
                                the background, for a mark that settles into the app icon's tile

The toolpath is sampled from the anvil layer's alpha at the middle row of each layer, as a slicer
samples a layer at mid-height. Its schema is spec/printed-toolpath.schema.json.

Checks, run on every build: 20 to 60 layers; the beads cover at least 99% of the anvil's alpha
above 50%, spill onto at most 2% more and never leave its bounds; the four layers over the
background match the app icon within 0.5% RMSE at 512 px; the build is deterministic
(`--check` rebuilds into a temporary folder and compares with what's in export/motion/).

`build.py` calls `build()` after it exports the layers. On its own, from anywhere:
  python3 tools/icons/motion.py           rebuild export/motion/ from export/icon-composer/
  python3 tools/icons/motion.py --check   rebuild elsewhere and fail if export/motion/ differs
Needs ImageMagick 7 (`magick`), as build.py does.
"""
from __future__ import annotations

import json
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
ICON = ROOT / "design/brand/icon"
LAYERS_DIR, MOTION_DIR = ICON / "export/icon-composer", ICON / "export/motion"

FORMAT = 1
CANVAS = 1024
# 35 layers on the anvil: about 4 pt a layer at a 120 pt hero, so the lines read without
# blurring into a wipe (docs/research/printed-icon.md, "Tuning").
LAYER_HEIGHT = 12
LAYER_PX = 512
LAYERS = ("glow", "anvil", "reflection", "spark")
TILE = "background"    # what the mark settles onto when it ends as the app icon's tile
SOLID = 128            # alpha above 50% is the subject
MIN_RUN = 3            # runs this short or shorter are antialiasing, not material
SPARK_CORE = 240       # the spark's white-hot core: its mean channel value is above this
LAYER_RANGE = (20, 60)
MIN_COVERAGE = 0.99
MAX_SPILL = 0.02
# Resizing each layer before compositing, rather than the icon after, costs about 0.4%.
MAX_ICON_RMSE = 0.005
# ImageMagick writes the time into PNGs unless told not to; without it the files are reproducible.
PNG_FLAGS = ("-define", "png:exclude-chunks=date,time")


def magick(*args: str | Path) -> bytes:
    return subprocess.run(["magick", *map(str, args)], check=True, capture_output=True).stdout


def alpha(png: Path) -> bytes:
    """The alpha channel, one byte a pixel, row 0 at the top."""
    data = magick(png, "-alpha", "extract", "-depth", "8", "gray:-")
    if len(data) != CANVAS * CANVAS:
        raise ValueError(f"{png.name}: expected a {CANVAS} px square layer")
    return data


def toolpath(mask: bytes, layer_height: int = LAYER_HEIGHT) -> list[dict]:
    """Layers from the bottom up, each with the solid runs of its middle row, alternating direction."""
    def solid(x: int, y: int) -> bool:
        return mask[y * CANVAS + x] > SOLID

    rows = [y for y in range(CANVAS) if any(mask[y * CANVAS + x] > SOLID for x in range(CANVAS))]
    if not rows:
        raise ValueError("the anvil layer has no solid pixels")
    top, bottom = rows[0], rows[-1]
    layers: list[dict] = []
    layer_bottom = bottom + 1
    while layer_bottom > top:
        layer_top = max(top, layer_bottom - layer_height)
        middle = (layer_top + layer_bottom) // 2
        segments: list[list[int]] = []
        x = 0
        while x < CANVAS:
            if solid(x, middle):
                start = x
                while x < CANVAS and solid(x, middle):
                    x += 1
                if x - start > MIN_RUN:
                    segments.append([start, x])
            else:
                x += 1
        if len(layers) % 2 == 1:
            segments = [[end, start] for start, end in reversed(segments)]
        layers.append({"top": layer_top, "bottom": layer_bottom, "segments": segments})
        layer_bottom = layer_top
    return layers


def spark_origin(spark: Path) -> list[int]:
    """The strike point: the center of the spark's white-hot core, where the spark bursts from."""
    rgba = magick(spark, "-depth", "8", "rgba:-")
    sx = sy = n = 0
    for i in range(CANVAS * CANVAS):
        r, g, b, a = rgba[i * 4:i * 4 + 4]
        if a > SOLID and r + g + b > SPARK_CORE * 3:
            sx += i % CANVAS
            sy += i // CANVAS
            n += 1
    if not n:
        raise ValueError("the spark layer has no white-hot core")
    return [round(sx / n), round(sy / n)]


def check(path: dict, mask: bytes) -> list[str]:
    """What's wrong with the toolpath, if anything."""
    errors: list[str] = []
    layers = path["layers"]
    if not LAYER_RANGE[0] <= len(layers) <= LAYER_RANGE[1]:
        errors.append(f"{len(layers)} layers; the mark reads as printing with {LAYER_RANGE[0]} to {LAYER_RANGE[1]}")
    solid_total = sum(1 for a in mask if a > SOLID)
    covered = spill = 0
    rows = [y for y in range(CANVAS) if any(mask[y * CANVAS + x] > SOLID for x in range(CANVAS))]
    columns = [x for x in range(CANVAS) if any(mask[y * CANVAS + x] > SOLID for y in rows)]
    for layer in layers:
        spans = [sorted(s) for s in layer["segments"]]
        for start, end in spans:
            if start < columns[0] or end > columns[-1] + 1 or layer["top"] < rows[0] or layer["bottom"] > rows[-1] + 1:
                errors.append(f"a bead at {start}–{end}, rows {layer['top']}–{layer['bottom']}, leaves the anvil's bounds")
        for y in range(layer["top"], layer["bottom"]):
            for start, end in spans:
                for x in range(start, end):
                    if mask[y * CANVAS + x] > SOLID:
                        covered += 1
                    else:
                        spill += 1
    coverage, spilled = covered / solid_total, spill / solid_total
    if coverage < MIN_COVERAGE:
        errors.append(f"the beads cover {coverage:.2%} of the anvil; at least {MIN_COVERAGE:.0%} is needed")
    if spilled > MAX_SPILL:
        errors.append(f"the beads spill onto {spilled:.2%} more than the anvil; at most {MAX_SPILL:.0%}")
    return errors


def build(layers_dir: Path = LAYERS_DIR, out: Path = MOTION_DIR) -> int:
    """Writes the toolpath and the four layers to `out`; returns the number of files written."""
    out.mkdir(parents=True, exist_ok=True)
    mask = alpha(layers_dir / "anvil.png")
    path = {
        "format": FORMAT,
        "canvas": CANVAS,
        "layerHeight": LAYER_HEIGHT,
        "sparkOrigin": spark_origin(layers_dir / "spark.png"),
        "layers": toolpath(mask),
    }
    errors = check(path, mask)
    if errors:
        raise SystemExit("motion: " + "; ".join(errors))
    # One layer a line: small, and a change to the artwork shows as a readable diff.
    body = ",\n".join("    " + json.dumps(layer, sort_keys=True, separators=(",", ":")) for layer in path["layers"])
    head = json.dumps({k: v for k, v in path.items() if k != "layers"}, sort_keys=True, separators=(",", ":"))
    (out / "toolpath.json").write_text(head[:-1] + ',"layers":[\n' + body + "\n]}\n")
    for name in (*LAYERS, TILE):
        magick(layers_dir / f"{name}.png", "-resize", f"{LAYER_PX}x{LAYER_PX}", *PNG_FLAGS, out / f"{name}-{LAYER_PX}.png")
    difference = icon_difference(layers_dir, out)
    if difference > MAX_ICON_RMSE:
        raise SystemExit(f"motion: the layers over the background differ from the app icon by {difference:.2%} RMSE; "
                         f"at most {MAX_ICON_RMSE:.1%}")
    return 2 + len(LAYERS)


def icon_difference(layers_dir: Path, out: Path) -> float:
    """RMSE, 0 to 1, between the four layers over the background and the app icon, at 512 px: the
    printed mark's last frame is these layers, so it lands on the real icon."""
    icon = layers_dir.parent / "ios-asset-catalog/AppIcon-1024.png"
    args: list[str | Path] = [out / f"{TILE}-{LAYER_PX}.png"]
    for name in LAYERS:
        args += [out / f"{name}-{LAYER_PX}.png", "-composite"]
    args += ["(", icon, "-resize", f"{LAYER_PX}x{LAYER_PX}", ")", "-metric", "RMSE", "-compare", "-format", "%[distortion]", "info:"]
    return float(magick(*args))


def main(argv: list[str]) -> int:
    if "--check" in argv:
        with tempfile.TemporaryDirectory() as t:
            fresh = Path(t)
            build(LAYERS_DIR, fresh)
            stale = [f.name for f in sorted(fresh.iterdir())
                     if not (MOTION_DIR / f.name).exists() or (MOTION_DIR / f.name).read_bytes() != f.read_bytes()]
        if stale:
            print(f"motion: out of date or not deterministic: {', '.join(stale)}. Run python3 tools/icons/build.py",
                  file=sys.stderr)
            return 1
        print(f"motion: {MOTION_DIR.relative_to(ROOT)} is up to date.")
        return 0
    count = build()
    print(f"Built {count} motion files in {MOTION_DIR.relative_to(ROOT)}.")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
