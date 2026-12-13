# SPDX-License-Identifier: MPL-2.0
# /// script
# requires-python = ">=3.12"
# dependencies = ["manifold3d>=4.0", "numpy>=2.0", "scipy>=1.13", "matplotlib>=3.9"]
# ///
"""Build Thingforge's original models: one function per model, on Manifold (the geometry kernel
the apps use on device), so every model is reproducible from this file.

    uv run catalog/originals/build.py            # every model
    uv run catalog/originals/build.py vase-twist # one model

Writes models/<key>.3mf (each part its own object; millimetres, Z up, standing on Z = 0,
centred in X and Y) and images/<key>.png, checks each part is a closed solid that fits the
235 mm bed, and prints its size. It also writes the file, its size and checksum, and the picture
into the model's item in catalog/originals.json; names, notes and printing advice are written by
hand. Print time and weight come from slice.py. The models are CC BY-NC-SA 4.0 (forge D-23,
LICENSE.md); this script is MPL-2.0.
"""

from __future__ import annotations

import math
import sys
from dataclasses import dataclass
from pathlib import Path
from typing import Callable

import numpy as np
from manifold3d import CrossSection, JoinType, Manifold, OpType

HERE = Path(__file__).resolve().parent
CATALOG = HERE.parent / "originals.json"
RAW = "https://raw.githubusercontent.com/h3ckman/forge/main/catalog/originals/"
BED = (235.0, 235.0, 250.0)
EMBER = (0.878, 0.325, 0.106)

Q = 128  # segments in a full circle


@dataclass
class Model:
    key: str
    build: Callable[[], list[Manifold]]
    view: tuple[float, float] = (28, -60)  # elevation, azimuth for the picture
    upright: bool = False  # the picture stands it the way it's used: printed on its side, Y up
    picture: Callable[[], list[Manifold]] | None = None  # what the picture shows, when not the print layout


MODELS: dict[str, Model] = {}


def model(key: str, view: tuple[float, float] = (28, -60), upright: bool = False,
          picture: Callable[[], list[Manifold]] | None = None):
    def register(fn: Callable[[], list[Manifold]]):
        MODELS[key] = Model(key, fn, view, upright, picture)
        return fn

    return register


def rounded(cs: CrossSection, r: float, quality: int = Q) -> CrossSection:
    """Rounds every corner of a profile by r (convex and concave)."""
    q = quality
    return cs.offset(-r, JoinType.Round, quality=q).offset(2 * r, JoinType.Round, quality=q).offset(-r, JoinType.Round, quality=q)


def arrange(parts: list[Manifold], gap: float = 6.0, columns: int | None = None) -> list[Manifold]:
    """Lays parts out in rows on the bed, each standing on Z = 0, the whole set centred."""
    columns = columns or math.ceil(math.sqrt(len(parts)))
    placed, x, y, row_depth = [], 0.0, 0.0, 0.0
    for i, part in enumerate(parts):
        if i and i % columns == 0:
            x, y, row_depth = 0.0, y + row_depth + gap, 0.0
        lo, hi = part.bounding_box()[:3], part.bounding_box()[3:]
        placed.append(part.translate((x - lo[0], y - lo[1], -lo[2])))
        x += hi[0] - lo[0] + gap
        row_depth = max(row_depth, hi[1] - lo[1])
    whole = Manifold.batch_boolean(placed, _union())
    lo, hi = whole.bounding_box()[:3], whole.bounding_box()[3:]
    shift = (-(lo[0] + hi[0]) / 2, -(lo[1] + hi[1]) / 2, 0)
    return [p.translate(shift) for p in placed]


def _union() -> OpType:
    return OpType.Add


# ---------------------------------------------------------------------------------------------
# Cable clips: four stick-on clips for 4, 6, 8 and 10 mm cables. Printed on their side, so the
# ring flexes along the layers instead of across them and doesn't snap.


def cable_clip(cable: float, width: float = 10.0, wall: float = 2.0) -> Manifold:
    r = cable / 2 + 0.2
    ring = CrossSection.circle(r + wall, Q) - CrossSection.circle(r, Q)
    opening = CrossSection.square((cable * 0.72, r + wall + 1)).translate((-cable * 0.36, 0))
    ring = ring - opening.translate((0, r * 0.35))
    pad_w = 2 * (r + wall) + 6
    pad = CrossSection.square((pad_w, 2.4)).translate((-pad_w / 2, -(r + wall) - 1.2))
    neck = CrossSection.square((2 * (r + wall) * 0.6, 2.0)).translate((-(r + wall) * 0.6, -(r + wall) - 0.4))
    profile = rounded(ring + pad + neck, 0.5)
    return profile.extrude(width)


@model("cable-clips", view=(50, -60))
def cable_clips() -> list[Manifold]:
    return arrange([cable_clip(d) for d in (4, 6, 8, 10)], gap=5, columns=2)


# ---------------------------------------------------------------------------------------------
# Twisted vase: seven soft lobes that turn a third of a circle on the way up while the body
# swells and narrows. A solid for vase mode (one wall, no top): the slicer hollows it.


@model("vase-twist", view=(18, -60))
def vase_twist() -> list[Manifold]:
    height, radius, lobes = 160.0, 40.0, 7
    n = 7 * 32
    pts = []
    for i in range(n):
        t = 2 * math.pi * i / n
        r = radius * (1 + 0.11 * math.cos(lobes * t))
        pts.append((r * math.cos(t), r * math.sin(t)))
    body = CrossSection([pts]).extrude(height, n_divisions=160)

    def warp(v):
        z = v[:, 2] / height
        swell = 1 + 0.20 * np.sin(np.pi * (0.15 + 0.85 * z)) - 0.10 * z  # belly low, waist high
        lip = 1 + 0.08 * np.clip((z - 0.88) / 0.12, 0, 1) ** 2  # a slight flare at the rim
        turn = np.radians(120) * z
        s = swell * lip
        x, y = v[:, 0] * s, v[:, 1] * s
        out = v.copy()
        out[:, 0] = x * np.cos(turn) - y * np.sin(turn)
        out[:, 1] = x * np.sin(turn) + y * np.cos(turn)
        return out

    return [body.warp_batch(warp)]


# ---------------------------------------------------------------------------------------------
# Flagstone mini bases: round bases with a raised, uneven flagstone top, each one different.
# Four 25 mm and two 32 mm. The stones sit 0.36 to 0.72 mm proud (three to six 0.12 mm layers)
# with 0.7 mm joints, so the texture survives a 0.4 mm nozzle.


def stones(diameter: float, seed: int, spacing: float = 5.2, joint: float = 0.7) -> list[tuple[CrossSection, float]]:
    from scipy.spatial import Voronoi

    rng = np.random.default_rng(seed)
    r = diameter / 2
    pts = []
    step = spacing
    for gx in np.arange(-r - 2 * step, r + 2 * step, step):
        for gy in np.arange(-r - 2 * step, r + 2 * step, step * 0.87):
            off = step / 2 if int(round(gy / (step * 0.87))) % 2 else 0
            pts.append((gx + off + rng.uniform(-0.3, 0.3) * step, gy + rng.uniform(-0.3, 0.3) * step))
    vor = Voronoi(np.array(pts))
    disk = CrossSection.circle(r, Q)
    out = []
    for i, region_index in enumerate(vor.point_region):
        region = vor.regions[region_index]
        if not region or -1 in region:
            continue
        poly = vor.vertices[region]
        x, y = poly[:, 0], poly[:, 1]
        if np.dot(x, np.roll(y, -1)) - np.dot(y, np.roll(x, -1)) < 0:
            poly = poly[::-1]  # counter-clockwise, or Manifold reads the cell as a hole
        if np.hypot(*vor.points[i]) > r + step:
            continue
        cell = CrossSection([[(float(x), float(y)) for x, y in poly]])
        cell = rounded(cell.offset(-joint / 2, JoinType.Miter), 0.5, quality=32) ^ disk.offset(-0.5, quality=Q)
        if cell.area() < 1.0:
            continue
        rise = 0.12 * int(rng.integers(3, 7))
        out.append((cell, rise))
    return out


def flagstone_base(diameter: float, seed: int, height: float = 3.0) -> Manifold:
    r = diameter / 2
    plinth = Manifold.cylinder(height, r, r - 0.8, Q)
    top = [cell.extrude(rise).translate((0, 0, height - 0.01)) for cell, rise in stones(diameter - 1.6, seed)]
    return Manifold.batch_boolean([plinth, *top], _union())


@model("flagstone-bases", view=(40, -55))
def flagstone_bases() -> list[Manifold]:
    parts = [flagstone_base(25, s) for s in (11, 12, 13, 14)] + [flagstone_base(32, s) for s in (21, 22)]
    return arrange(parts, gap=5, columns=3)


# ---------------------------------------------------------------------------------------------
# Phone and tablet stand: a side profile extruded 62 mm, printed on its side so the back rest's
# layers run along its length. Holds a phone or a tablet in a case up to 12 mm thick at 65°,
# with a slot in the lip for the charging cable.


def poly(points: list[tuple[float, float]]) -> CrossSection:
    """A profile from points in either winding."""
    xs, ys = [p[0] for p in points], [p[1] for p in points]
    area = sum(xs[i] * ys[(i + 1) % len(xs)] - xs[(i + 1) % len(xs)] * ys[i] for i in range(len(xs)))
    return CrossSection([points if area > 0 else points[::-1]])


@model("phone-stand", view=(22, -145), upright=True)
def phone_stand() -> list[Manifold]:
    width, angle = 62.0, math.radians(65)
    base = CrossSection.square((92, 4.5))
    lip = CrossSection.square((4.5, 20))
    seat = 18.0  # back of the slot the device stands in
    up = (math.cos(angle), math.sin(angle))
    across = (math.sin(angle), -math.cos(angle))  # the rest's thickness, behind its face
    length, thick = 98.0, 4.5
    rest = poly([(seat, 3), (seat + length * up[0], 3 + length * up[1]),
                 (seat + length * up[0] + thick * across[0], 3 + length * up[1] + thick * across[1]),
                 (seat + thick * across[0], 3 + thick * across[1])])
    brace_top = (seat + 55 * up[0] + thick * across[0], 3 + 55 * up[1] + thick * across[1])
    brace = poly([(88, 2), (92, 2), (brace_top[0] + 2, brace_top[1]), (brace_top[0] - 1.5, brace_top[1] + 1.5)])
    profile = rounded(base + lip + rest + brace, 1.0)
    body = profile.extrude(width)
    cable = Manifold.cube((26, 40, 14)).translate((-3, -2, width / 2 - 7))
    return [body - cable]


# ---------------------------------------------------------------------------------------------
# Bag clip: two jaws joined by a flexing loop and held shut by a hook, printed closed and flat.
# A ridge on one jaw presses the bag into a groove in the other. Every gap is at least 0.45 mm,
# so the parts print free of each other with a 0.4 mm nozzle.


@model("bag-clip", view=(60, -70))
def bag_clip() -> list[Manifold]:
    length, jaw, gap, height = 104.0, 8.0, 0.5, 7.0
    lower = CrossSection.square((length, jaw))
    upper = CrossSection.square((length - 2.0, jaw)).translate((0, jaw + gap))
    ridge = rounded(CrossSection.square((length - 16, 1.4)).translate((8, jaw - 0.3)), 0.5, quality=32)
    groove = CrossSection.square((length - 12, 2.3)).translate((6, jaw + gap - 0.05))
    top = 2 * jaw + gap
    loop = (CrossSection.circle(top / 2, Q) - CrossSection.circle(top / 2 - 1.6, Q)).translate((0, top / 2))
    loop = loop ^ CrossSection.square((top / 2 + 1, top + 2)).translate((-top / 2 - 1, -1))
    post = CrossSection.square((3.2, top + 3.6)).translate((length + 0.5, 0))
    hook = poly([(length - 6.0, top + 0.45), (length + 3.7, top + 0.45), (length + 3.7, top + 3.6),
                 (length - 4.0, top + 3.6), (length - 6.5, top + 1.6)])
    neck = CrossSection.square((1.5, jaw)).translate((length - 0.5, 0))  # ties the post to the lower jaw
    profile = rounded(lower + ridge + neck + post + hook, 0.4) + rounded(upper - groove, 0.4) + loop
    return [profile.extrude(height)]


# ---------------------------------------------------------------------------------------------
# Hex key rack: a stand for metric hex keys from 1.5 to 6 mm, long leg down in hexagonal
# sockets 0.3 mm looser than the key, smallest to largest. The holes are vertical, so it prints
# as it stands.


@model("hex-key-rack", view=(38, -60))
def hex_key_rack() -> list[Manifold]:
    sizes = (1.5, 2.0, 2.5, 3.0, 4.0, 5.0, 6.0)
    depth, height, edge = 26.0, 22.0, 6.0
    xs, x = [], edge
    for s in sizes:
        x += s / 2 + 3.5
        xs.append(x)
        x += s / 2 + 3.5
    length = x + edge
    plan = rounded(CrossSection.square((length, depth)), 4.0)
    block = plan.extrude(height)
    bevel = Manifold.hull(Manifold.batch_boolean([
        plan.offset(-1.2, JoinType.Round, quality=Q).extrude(0.01).translate((0, 0, height - 0.01)),
        plan.extrude(0.01).translate((0, 0, height - 1.2 - 0.01))], _union()))
    block = (block.trim_by_plane((0, 0, -1), -(height - 1.2))) + bevel
    holes = []
    for s, hx in zip(sizes, xs):
        across_corners = (s + 0.3) * 2 / math.sqrt(3)
        hexagon = CrossSection.circle(across_corners / 2, 6)
        holes.append(hexagon.extrude(height).translate((hx, depth / 2, 3.0)))
    return [block - Manifold.batch_boolean(holes, _union())]


# ---------------------------------------------------------------------------------------------
# Hex dice tray: 130 mm across the flats, a rounded fillet between floor and wall so dice roll
# out of the corners, and a floor flat enough for a felt insert.


@model("dice-tray-hex", view=(42, -60))
def dice_tray_hex() -> list[Manifold]:
    flats, height, wall, floor, fillet = 130.0, 20.0, 2.4, 2.0, 6.0
    outer = rounded(CrossSection.circle(flats / math.sqrt(3), 6).rotate(30), 8.0)
    body = Manifold.hull(Manifold.batch_boolean([
        outer.offset(-0.6, JoinType.Round, quality=Q).extrude(0.01),
        outer.extrude(height - 0.6).translate((0, 0, 0.6))], _union()))
    rim = outer.offset(-wall, JoinType.Round, quality=Q)
    steps = 12

    def ring(i: int) -> Manifold:  # the cavity's outline i steps up the fillet (the profile is convex)
        z = floor + fillet * i / steps
        inset = fillet - math.sqrt(max(fillet**2 - (fillet - fillet * i / steps) ** 2, 0))
        return rim.offset(-inset, JoinType.Round, quality=Q).extrude(0.01).translate((0, 0, z))

    layers = [Manifold.hull(Manifold.batch_boolean([ring(i), ring(i + 1)], _union())) for i in range(steps)]
    layers.append(rim.extrude(height).translate((0, 0, floor + fillet)))
    return [body - Manifold.batch_boolean(layers, _union())]


# ---------------------------------------------------------------------------------------------
# Gyroid sphere: a 50 mm ball of gyroid lattice (a surface that never needs supports) on a flat
# disc for the bed. Shows clean overhangs and fine layers.


@model("gyroid-sphere", view=(20, -50))
def gyroid_sphere() -> list[Manifold]:
    radius, period, sheet, flat = 25.0, 12.5, 0.32, 3.0
    k = 2 * math.pi / period

    def sdf(x: float, y: float, z: float) -> float:
        g = math.sin(k * x) * math.cos(k * y) + math.sin(k * y) * math.cos(k * z) + math.sin(k * z) * math.cos(k * x)
        return (sheet - abs(g)) / k  # roughly a distance, positive inside the sheet

    r = radius + 1.0
    lattice = Manifold.level_set(sdf, (-r, -r, -r, r, r, r), 0.8)
    ball = lattice ^ Manifold.sphere(radius, 96)
    base_z = -radius + flat
    foot = Manifold.sphere(radius, 96) - Manifold.sphere(radius - 1.2, 96)  # a skin round the bottom
    foot = foot ^ Manifold.cube((2 * r, 2 * r, 5.0)).translate((-r, -r, base_z))
    disc_r = math.sqrt(radius**2 - (radius - flat) ** 2)
    disc = Manifold.cylinder(1.2, disc_r, disc_r, 96).translate((0, 0, base_z))
    whole = Manifold.batch_boolean([ball, foot, disc], _union()).trim_by_plane((0, 0, 1), base_z)
    return [whole.translate((0, 0, -base_z))]


# ---------------------------------------------------------------------------------------------
# Text: bold DejaVu Sans (Bitstream Vera licence, free to use; matplotlib ships it), turned into
# outlines. Even-odd filling, so letters keep their holes.

def text(s: str, cap: float) -> CrossSection:
    """The string's outline with capital letters `cap` mm tall, starting at the origin."""
    from matplotlib.font_manager import FontProperties
    from matplotlib.textpath import TextPath

    path = TextPath((0, 0), s, size=cap / 0.729, prop=FontProperties(family="DejaVu Sans", weight="bold"))
    out = CrossSection()
    for points in path.to_polygons(closed_only=True):
        if len(points) < 3:
            continue
        piece = poly([(float(x), float(y)) for x, y in points[:-1]])
        out = (out - piece) + (piece - out)
    return out


def centred(cs: CrossSection) -> CrossSection:
    lo_x, lo_y, hi_x, hi_y = cs.bounds()
    return cs.translate((-(lo_x + hi_x) / 2, -(lo_y + hi_y) / 2))


def bent(cs: CrossSection, radius: float, at: float = 90.0) -> CrossSection:
    """Bends a horizontal line of text round a circle of `radius`, centred on the angle `at`
    (degrees), reading clockwise along the top as it does on a coin."""
    polys = []
    for contour in cs.to_polygons():
        pts = []
        n = len(contour)
        for i in range(n):  # short steps, so straight strokes follow the curve
            a, b = np.array(contour[i]), np.array(contour[(i + 1) % n])
            steps = max(1, int(np.linalg.norm(b - a) / 0.3))
            pts += [a + (b - a) * t / steps for t in range(steps)]
        warped = []
        for x, y in pts:
            ang = math.radians(at) - x / radius
            warped.append(((radius + y) * math.cos(ang), (radius + y) * math.sin(ang)))
        polys.append(warped)
    return CrossSection(polys)


# ---------------------------------------------------------------------------------------------
# Fit test: five pegs printed in place in holes 0.1 to 0.5 mm looser than the peg all round,
# each marked with its clearance. The smallest gap whose peg pushes out is the clearance to
# use for print-in-place on this printer, at these settings.

@model("fit-test", view=(50, -60))
def fit_test() -> list[Manifold]:
    gaps = (0.1, 0.2, 0.3, 0.4, 0.5)
    peg_d, pitch, plate_h = 8.0, 16.0, 4.0
    width, depth = pitch * len(gaps) + 6, 30.0
    plan = rounded(CrossSection.square((width, depth)), 3.0).translate((-width / 2, -depth / 2))
    plate = Manifold.hull(Manifold.batch_boolean([
        plan.offset(-0.6, JoinType.Round, quality=Q).extrude(0.01),
        plan.extrude(plate_h - 0.6).translate((0, 0, 0.6))], _union()))
    parts, holes = [], []
    for i, g in enumerate(gaps):
        x = (i - (len(gaps) - 1) / 2) * pitch
        holes.append(Manifold.cylinder(plate_h + 2, peg_d / 2 + g, peg_d / 2 + g, Q).translate((x, 5, -1)))
        peg = Manifold.cylinder(plate_h + 3, peg_d / 2, peg_d / 2, Q).translate((x, 5, 0))
        grip = Manifold.cylinder(1.6, peg_d / 2, peg_d / 2 - 1.0, Q).translate((x, 5, plate_h + 3))  # chamfered top
        parts.append(peg + grip)
        label = centred(text(f"{g:.1f}", 4.5)).translate((x, -8))
        holes.append(label.extrude(0.8).translate((0, 0, plate_h - 0.8)))  # engraved, so the face stays flat
    return [plate - Manifold.batch_boolean(holes, _union()), *parts]


# ---------------------------------------------------------------------------------------------
# Gridfinity-compatible bins and baseplate, from the open standard (42 mm grid, 7 mm height
# units) with our own geometry. The foot and the socket share one profile: 45° chamfers with a
# straight 1.8 mm between them.

GRID, UNIT = 42.0, 7.0


def rounded_square(size_x: float, size_y: float, r: float) -> CrossSection:
    return rounded(CrossSection.square((size_x, size_y)), r).translate((-size_x / 2, -size_y / 2))


def stepped(levels: list[tuple[float, float]], size_x: float, size_y: float, r: float) -> Manifold:
    """A convex solid through rounded squares inset by `inset` at height `z`: [(z, inset)…]."""
    rings = [rounded_square(size_x - 2 * i, size_y - 2 * i, max(r - i, 0.3)).extrude(0.001).translate((0, 0, z)) for z, i in levels]
    return Manifold.batch_boolean([Manifold.hull(Manifold.batch_boolean([a, b], _union())) for a, b in zip(rings, rings[1:])], _union())


def bin_foot(x: int, y: int) -> Manifold:
    size = GRID - 0.5
    one = stepped([(0, 2.95), (0.8, 2.15), (2.6, 2.15), (4.75, 0)], size, size, 3.75)
    feet = [one.translate(((i - (x - 1) / 2) * GRID, (j - (y - 1) / 2) * GRID, 0)) for i in range(x) for j in range(y)]
    return Manifold.batch_boolean(feet, _union())


def gridfinity_bin(x: int, y: int, units: int = 3, wall: float = 1.2) -> Manifold:
    sx, sy, top = x * GRID - 0.5, y * GRID - 0.5, units * UNIT
    body = rounded_square(sx, sy, 3.75).extrude(top - 4.75).translate((0, 0, 4.75))
    floor = 4.75 + 1.2
    cavity = rounded_square(sx - 2 * wall, sy - 2 * wall, 3.75 - wall).extrude(top).translate((0, 0, floor))
    scoop = Manifold.hull(Manifold.batch_boolean([
        rounded_square(sx - 2 * wall, 0.01, 0).extrude(0.001).translate((0, -(sy / 2 - wall), floor)),
        rounded_square(sx - 2 * wall, 0.01, 0).extrude(0.001).translate((0, -(sy / 2 - wall) + 8, floor)),
        rounded_square(sx - 2 * wall, 0.01, 0).extrude(0.001).translate((0, -(sy / 2 - wall), floor + 8))], _union()))
    return (body + bin_foot(x, y)) - (cavity - scoop)


@model("gridfinity-bins", view=(35, -60))
def gridfinity_bins() -> list[Manifold]:
    return arrange([gridfinity_bin(1, 1), gridfinity_bin(2, 1)], gap=6, columns=2)


@model("gridfinity-baseplate", view=(45, -60))
def gridfinity_baseplate() -> list[Manifold]:
    n = 3
    size = n * GRID
    plate = rounded_square(size, size, 4.0).extrude(4.65)
    socket = stepped([(-0.01, 2.85), (2.15, 0.7), (3.95, 0.7), (4.66, 0)], GRID, GRID, 4.0)
    cells = [socket.translate(((i - (n - 1) / 2) * GRID, (j - (n - 1) / 2) * GRID, 0)) for i in range(n) for j in range(n)]
    return [plate - Manifold.batch_boolean(cells, _union())]


# ---------------------------------------------------------------------------------------------
# Dice tower: three 45° baffles and a ramp out into a tray. Built whole, then split down the
# middle into two halves that lie on their outer walls, so every baffle prints as an upright
# wall and nothing needs supports. Square pegs on one half find sockets in the other; glue them.

def slab(y0: float, z0: float, y1: float, z1: float, thick: float, x0: float, x1: float) -> Manifold:
    """A sloping plate from (y0, z0) down to (y1, z1), `thick` mm thick, spanning x0 to x1."""
    dy, dz = y1 - y0, z1 - z0
    n = math.hypot(dy, dz)
    ny, nz = -dz / n * thick, dy / n * thick  # perpendicular, towards the underside
    if nz > 0:
        ny, nz = -ny, -nz
    side = poly([(y0, z0), (y1, z1), (y1 + ny, z1 + nz), (y0 + ny, z0 + nz)])
    # The profile is drawn in (y, z): extrude along x, then turn so the profile's axes are y and z.
    return side.extrude(x1 - x0).rotate((90, 0, 90)).translate((x0, 0, 0))


def dice_tower_whole() -> Manifold:
    """The tower and tray as they stand on the table."""
    w, d, h = 66.0, 66.0, 160.0  # tower outside: x across, y front (0) to back
    side, end = 3.0, 6.0  # side walls; front and back walls carry the pegs
    tray, rim, floor = 45.0, 18.0, 3.0
    tower = Manifold.cube((w, d, h)) - Manifold.cube((w - 2 * side, d - 2 * end, h + 2)).translate((side, end, floor))
    tower = tower - Manifold.cube((w - 2 * side, end + 2, 42)).translate((side, -1, floor))  # the way out
    inner_front, inner_back, reach = end, d - end, 30.0
    parts = [tower]
    parts.append(slab(inner_back, 148, inner_back - reach, 148 - reach, 3, side - 0.5, w - side + 0.5))
    parts.append(slab(inner_front, 118, inner_front + reach, 118 - reach, 3, side - 0.5, w - side + 0.5))
    parts.append(slab(inner_back, 88, inner_back - reach, 88 - reach, 3, side - 0.5, w - side + 0.5))
    parts.append(slab(inner_back, 40, -1.0, floor, 3, side - 0.5, w - side + 0.5))  # ramp, out over the sill
    walls = Manifold.cube((w, tray + 1, rim)).translate((0, -tray, 0))  # overlaps the front wall
    walls = walls - Manifold.cube((w - 2 * side, tray - side + 1, rim)).translate((side, -tray + side, floor))
    parts.append(walls)
    whole = Manifold.batch_boolean(parts, _union())
    return whole.trim_by_plane((0, 0, -1), -h)  # the ramp's lip stays inside the outline


@model("dice-tower", view=(25, -55), picture=lambda: [dice_tower_whole()])
def dice_tower() -> list[Manifold]:
    whole = dice_tower_whole()
    w, d, end = 66.0, 66.0, 6.0
    half = w / 2
    peg_at = [(end / 2, 70), (end / 2, 150), (d - end / 2, 20), (d - end / 2, 130)]  # (y, z) in the thick walls, above the way out
    left = whole.trim_by_plane((-1, 0, 0), -half)
    right = whole.trim_by_plane((1, 0, 0), half)
    peg = lambda y, z: Manifold.cube((5.0, 3.0, 3.0)).translate((half - 0.01, y - 1.5, z - 1.5))
    socket = lambda y, z: Manifold.cube((5.6, 3.5, 3.5)).translate((half - 5.6 + 0.01, y - 1.75, z - 1.75))
    left = left + Manifold.batch_boolean([peg(y, z) for y, z in peg_at], _union())
    right = right - Manifold.batch_boolean([socket(y, z).mirror((1, 0, 0)).translate((2 * half, 0, 0)) for y, z in peg_at], _union())

    def lay(part: Manifold, flip: bool) -> Manifold:
        # Outer wall down: the left half's x = 0 face, the right half's x = w face.
        part = part.mirror((1, 0, 0)).translate((w, 0, 0)) if flip else part
        part = part.rotate((0, -90, 0))  # x becomes z
        lo = part.bounding_box()
        return part.translate((-lo[0], -lo[1], -lo[2]))

    a, b = lay(left, False), lay(right, True)
    return arrange([a, b], gap=6, columns=1)


# ---------------------------------------------------------------------------------------------
# Condition rings: flat rings that sit round a 25 mm base, each with a raised word on top, twice,
# so it reads from either side of the table. Large bold letters, raised four 0.2 mm layers.

def condition_ring(word: str, inner: float = 25.8, outer: float = 40.0, height: float = 2.4) -> Manifold:
    ring_plan = CrossSection.circle(outer / 2, Q) - CrossSection.circle(inner / 2, Q)
    ring = Manifold.hull(Manifold.batch_boolean([
        CrossSection.circle(outer / 2 - 0.5, Q).extrude(0.01),
        CrossSection.circle(outer / 2, Q).extrude(height - 0.6).translate((0, 0, 0.5)),
        CrossSection.circle(outer / 2 - 0.6, Q).extrude(0.01).translate((0, 0, height - 0.01))], _union()))
    ring = ring - Manifold.cylinder(height + 2, inner / 2, inner / 2, Q).translate((0, 0, -1))
    cap = 4.2
    mid = (inner + outer) / 4
    label = text(word, cap)
    lo_x, _, hi_x, _ = label.bounds()
    room = math.pi * (mid - cap / 2) * 0.9
    if hi_x - lo_x > room:
        label = label.scale(((room) / (hi_x - lo_x), 1))
        lo_x, _, hi_x, _ = label.bounds()
    label = label.translate((-(lo_x + hi_x) / 2, 0))
    words = bent(label, mid - cap / 2, 90) + bent(label, mid - cap / 2, 270)
    return ring + (words ^ ring_plan.offset(-0.6, JoinType.Round, quality=Q)).extrude(0.8).translate((0, 0, height - 0.01))


CONDITIONS = ("PRONE", "STUNNED", "POISONED", "BLINDED", "CHARMED", "FRIGHTENED")


@model("condition-rings", view=(60, -70))
def condition_rings() -> list[Manifold]:
    return arrange([condition_ring(w) for w in CONDITIONS], gap=4, columns=3)


# ---------------------------------------------------------------------------------------------
# Initiative tracker: a bar, hollow underneath, with a groove and eight numbered tabs that stand in it in turn
# order. Tabs print flat; write names on them with a dry-wipe pen.

@model("initiative-tracker", view=(40, -60))
def initiative_tracker() -> list[Manifold]:
    length, depth, height = 200.0, 32.0, 18.0
    groove_w, groove_d = 3.0, 9.0
    plan = rounded_square(length, depth, 4.0)
    bar = Manifold.hull(Manifold.batch_boolean([
        plan.extrude(height - 1.5),
        plan.offset(-1.5, JoinType.Round, quality=Q).extrude(0.01).translate((0, 0, height - 0.01))], _union()))
    bar = bar - Manifold.cube((length - 12, groove_w, groove_d + 1)).translate((-(length - 12) / 2, -groove_w / 2, height - groove_d))
    # Hollow underneath: a shallow pocket under the groove, deep ones either side, 3 mm walls.
    under = rounded_square(length - 8, depth - 8, 2.0).extrude(height - groove_d - 3.0)
    side_w = (depth - 6 - groove_w - 6) / 2
    off = groove_w / 2 + 3 + side_w / 2
    sides = [rounded_square(length - 8, side_w, 1.5).extrude(height - 3.0).translate((0, s * off, 0)) for s in (-1, 1)]
    bar = bar - Manifold.batch_boolean([under, *sides], _union()).translate((0, 0, -0.01))
    tab_w, tab_h, tab_t = 22.0, 42.0, 2.4
    tabs = []
    for n in range(1, 9):
        outline = rounded(CrossSection.square((tab_w, tab_h)), 3.0)
        tab = outline.extrude(tab_t)
        number = centred(text(str(n), 16.0)).translate((tab_w / 2, groove_d + (tab_h - groove_d) / 2))
        tabs.append(tab + number.extrude(0.8).translate((0, 0, tab_t - 0.01)))
    row = arrange(tabs, gap=4, columns=8)
    bar = bar.translate((0, (tab_h + 6) / 2, 0))
    row = [t.translate((0, -(depth + 6) / 2, 0)) for t in row]
    return [bar, *row]


# ---------------------------------------------------------------------------------------------
# Planetary gear fidget: a sun, three planets and a ring, printed in place and turning straight
# off the bed. Involute teeth (module 2, 20°) in herringbone, so the gears hold each other in
# without a lid; every flank clears its neighbour by at least 0.35 mm, like the bag clip's gaps.

def involute_gear(teeth: int, module: float, addendum: float, dedendum: float, steps: int = 8) -> CrossSection:
    """An external involute gear's outline, a tooth centred on angle 0."""
    pressure = math.radians(20)
    r = module * teeth / 2
    rb, ra, rf = r * math.cos(pressure), r + addendum, r - dedendum
    inv = lambda a: math.tan(a) - a
    half = math.pi / (2 * teeth) + inv(pressure)  # half the tooth's angle at the base circle

    def flank_angle(rho: float) -> float:
        if rho <= rb:
            return half
        return half - inv(math.acos(rb / rho))

    radii = [max(rb, rf) + (ra - max(rb, rf)) * i / steps for i in range(steps + 1)]
    pitch = 2 * math.pi / teeth
    pts = []
    for k in range(teeth):
        c = k * pitch
        right = [(rho, c - flank_angle(rho)) for rho in radii]
        left = [(rho, c + flank_angle(rho)) for rho in reversed(radii)]
        tooth = ([(rf, c - half)] if rf < rb else []) + right + left + ([(rf, c + half)] if rf < rb else [])
        pts += [(rho * math.cos(a), rho * math.sin(a)) for rho, a in tooth]
        nxt = c + pitch - half  # the root between this tooth and the next
        pts += [(rf * math.cos(a), rf * math.sin(a)) for a in np.linspace(c + half, nxt, 4)[1:-1]]
    return poly(pts)


def herringbone(outline: CrossSection, height: float, twist: float) -> Manifold:
    """Half the height turning one way, half the other: gears that can't slide apart."""
    lower = outline.extrude(height / 2, n_divisions=12, twist_degrees=twist)
    return lower + lower.mirror((0, 0, 1)).translate((0, 0, height))  # the top half mirrors the bottom


@model("planetary-fidget", view=(45, -60))
def planetary_fidget() -> list[Manifold]:
    m, zs, zp, zr, n = 2.0, 9, 9, 27, 3
    height, gap, ring_gap, helix = 12.0, 0.22, 0.42, math.radians(25)  # the ring's flanks meet at a flatter angle
    rs, rp, rr = m * zs / 2, m * zp / 2, m * zr / 2
    sun = involute_gear(zs, m, m, 1.25 * m).offset(-gap, JoinType.Round, quality=32)
    planet = involute_gear(zp, m, m, 1.25 * m).offset(-gap, JoinType.Round, quality=32)
    cavity = involute_gear(zr, m, 1.25 * m, m).offset(ring_gap, JoinType.Round, quality=32)  # the ring's tooth spaces
    outer = rr + 1.25 * m + 4.0
    grips = Manifold.batch_boolean([Manifold.cylinder(height, 2.2, 2.2, 32).translate((outer * math.cos(a), outer * math.sin(a), 0))
                                    for a in np.linspace(0, 2 * math.pi, 18, endpoint=False)], _union())
    ring_plan = CrossSection.circle(outer, Q) - cavity

    shift = (height / 2) * math.tan(helix)  # how far a tooth moves round its pitch circle per half
    sun_twist = math.degrees(shift / rs)
    parts = [herringbone(sun, height, sun_twist) - Manifold.cylinder(height + 2, 4.6, 4.6, 6).translate((0, 0, -1))]
    ring = herringbone(ring_plan, height, -math.degrees(shift / rr)) + grips
    parts.append(ring)

    centre = rs + rp
    for i in range(n):
        at = 2 * math.pi * i / n
        x, y = centre * math.cos(at), centre * math.sin(at)
        sun_ring = (CrossSection.circle(outer, Q) - cavity) + sun
        # The turns where the planet clears both sun and ring; take the middle of that range, so
        # the backlash is shared out on both sides of every tooth.
        steps = np.arange(0, 360 / zp, 0.1)
        free = [(placed := planet.rotate(float(a)).translate((x, y))) and (placed ^ sun_ring).area() < 1e-6 for a in steps]
        if not any(free):
            raise SystemExit(f"planetary-fidget: planet {i + 1} can't mesh")
        k = int(np.argmin(free))  # start the scan at a blocked turn, so a clear range isn't split
        order = [(k + j) % len(steps) for j in range(len(steps))]
        runs, run = [], []
        for idx in order:
            if free[idx]:
                run.append(idx)
            elif run:
                runs.append(run)
                run = []
        if run:
            runs.append(run)
        widest = max(runs, key=len)
        best = float(steps[widest[len(widest) // 2]])
        gear = herringbone(planet.rotate(best), height, -math.degrees(shift / rp))
        parts.append(gear.translate((x, y, 0)))
    for i, gear in enumerate(parts[2:], start=1):  # print-in-place: nothing may come closer than this
        closest = min(gear.min_gap(parts[0], 1.0), gear.min_gap(parts[1], 1.0))
        if closest < 0.35:
            raise SystemExit(f"planetary-fidget: planet {i} comes within {closest:.2f} mm of its neighbours")
    return parts


# ---------------------------------------------------------------------------------------------


def mesh_arrays(parts: list[Manifold]) -> tuple[np.ndarray, np.ndarray]:
    whole = Manifold.batch_boolean(parts, _union()) if len(parts) > 1 else parts[0]
    m = whole.to_mesh()
    return np.asarray(m.vert_properties)[:, :3].astype(np.float64), np.asarray(m.tri_verts).astype(np.int64)


def part_arrays(part: Manifold) -> tuple[np.ndarray, np.ndarray]:
    m = part.to_mesh()
    return np.asarray(m.vert_properties)[:, :3].astype(np.float64), np.asarray(m.tri_verts).astype(np.int64)


def write_3mf(path: Path, parts: list[Manifold], key: str) -> None:
    """A 3MF (zipped, so a fifth of an STL's size) with each part as its own object, in place on
    the bed. Fixed timestamps keep the bytes the same from one build to the next."""
    import zipfile

    objects, items = [], []
    for i, part in enumerate(parts, start=1):
        verts, tris = part_arrays(part)
        vs = "".join(f'<vertex x="{x:.4f}" y="{y:.4f}" z="{z:.4f}"/>' for x, y, z in verts)
        ts = "".join(f'<triangle v1="{a}" v2="{b}" v3="{c}"/>' for a, b, c in tris)
        name = key if len(parts) == 1 else f"{key}-{i}"
        objects.append(f'<object id="{i}" type="model" name="{name}"><mesh><vertices>{vs}</vertices><triangles>{ts}</triangles></mesh></object>')
        items.append(f'<item objectid="{i}"/>')
    model = (
        '<?xml version="1.0" encoding="UTF-8"?>\n'
        '<model unit="millimeter" xml:lang="en-US" xmlns="http://schemas.microsoft.com/3dmanufacturing/core/2015/02">'
        f'<metadata name="Title">{key}</metadata><metadata name="Designer">Thingforge</metadata>'
        '<metadata name="LicenseTerms">CC BY-NC-SA 4.0 (https://creativecommons.org/licenses/by-nc-sa/4.0/)</metadata>'
        f'<resources>{"".join(objects)}</resources><build>{"".join(items)}</build></model>'
    )
    files = {
        "[Content_Types].xml": '<?xml version="1.0" encoding="UTF-8"?>\n<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
        '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
        '<Default Extension="model" ContentType="application/vnd.ms-package.3dmanufacturing-3dmodel+xml"/></Types>',
        "_rels/.rels": '<?xml version="1.0" encoding="UTF-8"?>\n<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
        '<Relationship Target="/3D/3dmodel.model" Id="rel0" Type="http://schemas.microsoft.com/3dmanufacturing/2013/01/3dmodel"/></Relationships>',
        "3D/3dmodel.model": model,
    }
    with zipfile.ZipFile(path, "w") as z:
        for name, text in files.items():
            info = zipfile.ZipInfo(name, date_time=(2026, 1, 1, 0, 0, 0))
            info.compress_type = zipfile.ZIP_DEFLATED
            z.writestr(info, text.encode(), compresslevel=9)


def render(path: Path, verts: np.ndarray, tris: np.ndarray, view: tuple[float, float], size: int = 800) -> None:
    """A shaded picture of the mesh: a small z-buffer rasteriser, drawn at twice the size and
    scaled down for smooth edges."""
    from matplotlib.image import imsave

    el, az = np.radians(view[0]), np.radians(view[1])
    eye = np.array([np.cos(el) * np.cos(az), np.cos(el) * np.sin(az), np.sin(el)])
    right = np.cross([0, 0, 1], eye)
    right /= np.linalg.norm(right)
    up = np.cross(eye, right)
    p = np.stack([verts @ right, verts @ up, verts @ eye], axis=1)

    big = size * 2
    lo, hi = p[:, :2].min(0), p[:, :2].max(0)
    scale = big * 0.84 / (hi - lo).max()
    centre = (lo + hi) / 2
    sx = (p[:, 0] - centre[0]) * scale + big / 2
    sy = big / 2 - (p[:, 1] - centre[1]) * scale

    tri = verts[tris]
    n = np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0])
    n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)
    key = eye * 0.6 + right * -0.5 + np.array([0, 0, 0.9])
    key /= np.linalg.norm(key)
    shade = 0.30 + 0.55 * np.clip(n @ key, 0, 1) + 0.25 * np.clip(n @ eye, 0, 1) ** 2
    facing = n @ eye > 0

    depth = np.full((big, big), -np.inf)
    light = np.zeros((big, big))
    X, Y, Z = sx[tris], sy[tris], p[:, 2][tris]
    for i in np.flatnonzero(facing):
        xs, ys, zs = X[i], Y[i], Z[i]
        x0, x1 = max(int(xs.min()), 0), min(int(xs.max()) + 1, big - 1)
        y0, y1 = max(int(ys.min()), 0), min(int(ys.max()) + 1, big - 1)
        if x0 > x1 or y0 > y1:
            continue
        gx, gy = np.meshgrid(np.arange(x0, x1 + 1) + 0.5, np.arange(y0, y1 + 1) + 0.5)
        d = (ys[1] - ys[2]) * (xs[0] - xs[2]) + (xs[2] - xs[1]) * (ys[0] - ys[2])
        if abs(d) < 1e-12:
            continue
        w0 = ((ys[1] - ys[2]) * (gx - xs[2]) + (xs[2] - xs[1]) * (gy - ys[2])) / d
        w1 = ((ys[2] - ys[0]) * (gx - xs[2]) + (xs[0] - xs[2]) * (gy - ys[2])) / d
        w2 = 1 - w0 - w1
        inside = (w0 >= -1e-6) & (w1 >= -1e-6) & (w2 >= -1e-6)
        z = w0 * zs[0] + w1 * zs[1] + w2 * zs[2]
        region = depth[y0 : y1 + 1, x0 : x1 + 1]
        nearer = inside & (z > region)
        region[nearer] = z[nearer]
        light[y0 : y1 + 1, x0 : x1 + 1][nearer] = shade[i]

    background = np.array([0.957, 0.945, 0.925])
    hit = np.isfinite(depth)[..., None]
    rgb = np.where(hit, np.clip(light[..., None] * np.array(EMBER) * 1.15, 0, 1), background)
    rgb = rgb.reshape(size, 2, size, 2, 3).mean(axis=(1, 3))
    imsave(path, rgb)


def check(key: str, parts: list[Manifold], verts: np.ndarray) -> list[float]:
    for i, p in enumerate(parts):
        if p.status().name != "NoError" or p.is_empty():
            raise SystemExit(f"{key}: part {i + 1} isn't a valid solid ({p.status().name})")
        if p.genus() < 0:
            raise SystemExit(f"{key}: part {i + 1} has a broken surface")
    lo, hi = verts.min(0), verts.max(0)
    size = [round(float(v), 1) for v in hi - lo]
    if abs(lo[2]) > 1e-6:
        raise SystemExit(f"{key}: doesn't stand on Z = 0 (lowest point {lo[2]:.3f})")
    if any(s > b for s, b in zip(size, BED)):
        raise SystemExit(f"{key}: {size} mm doesn't fit the {BED} mm bed")
    return size


def update_item(key: str, size: list[float]) -> bool:
    """Writes what the build knows into the item: the file, its size and checksum, the model's
    size and the picture. Names, notes and printing advice stay as written. False when the list
    has no item for this key yet."""
    import hashlib
    import json

    catalog = json.loads(CATALOG.read_text())
    item = next((i for i in catalog["items"] if i["id"]["key"] == key), None)
    if item is None:
        return False
    path = HERE / "models" / f"{key}.3mf"
    dims = {"x": size[0], "y": size[1], "z": size[2]}
    old = (item.get("encoding") or [{}])[0]
    item["image"] = [{"contentUrl": f"{RAW}images/{key}.png"}]
    item["encoding"] = [{
        "name": old.get("name", item["name"]),
        "contentUrl": f"{RAW}models/{key}.3mf",
        "encodingFormat": "3mf",
        "contentSize": path.stat().st_size,
        "checksum": "sha256:" + hashlib.sha256(path.read_bytes()).hexdigest(),
        "size": dims,
    }]
    item["size"] = dims
    CATALOG.write_text(json.dumps(catalog, indent=2, ensure_ascii=False) + "\n")
    return True


def main(keys: list[str]) -> None:
    (HERE / "models").mkdir(exist_ok=True)
    (HERE / "images").mkdir(exist_ok=True)
    for key in keys or list(MODELS):
        m = MODELS[key]
        parts = m.build()
        verts, tris = mesh_arrays(parts)
        size = check(key, parts, verts)
        write_3mf(HERE / "models" / f"{key}.3mf", parts, key)
        shown, shown_tris = mesh_arrays(m.picture()) if m.picture else (verts, tris)
        if m.upright:
            shown = np.stack([shown[:, 0], -shown[:, 2], shown[:, 1]], axis=1)
        render(HERE / "images" / f"{key}.png", shown, shown_tris, m.view)
        listed = update_item(key, size)
        print(f"{key}: {len(parts)} part(s), {size[0]} × {size[1]} × {size[2]} mm, {len(tris)} triangles"
              + ("" if listed else f"; add an item with key {key} to originals.json, then build again"))


if __name__ == "__main__":
    unknown = [k for k in sys.argv[1:] if k not in MODELS]
    if unknown:
        raise SystemExit(f"No model {', '.join(unknown)}; there are: {', '.join(MODELS)}")
    main(sys.argv[1:])
