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


MODELS: dict[str, Model] = {}


def model(key: str, view: tuple[float, float] = (28, -60), upright: bool = False):
    def register(fn: Callable[[], list[Manifold]]):
        MODELS[key] = Model(key, fn, view, upright)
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
        shown = np.stack([verts[:, 0], -verts[:, 2], verts[:, 1]], axis=1) if m.upright else verts
        render(HERE / "images" / f"{key}.png", shown, tris, m.view)
        listed = update_item(key, size)
        print(f"{key}: {len(parts)} part(s), {size[0]} × {size[1]} × {size[2]} mm, {len(tris)} triangles"
              + ("" if listed else f"; add an item with key {key} to originals.json, then build again"))


if __name__ == "__main__":
    unknown = [k for k in sys.argv[1:] if k not in MODELS]
    if unknown:
        raise SystemExit(f"No model {', '.join(unknown)}; there are: {', '.join(MODELS)}")
    main(sys.argv[1:])
