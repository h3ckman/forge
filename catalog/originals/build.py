# SPDX-License-Identifier: MPL-2.0
# /// script
# requires-python = ">=3.12"
# dependencies = ["manifold3d>=3.0", "numpy>=2.0", "scipy>=1.13", "matplotlib>=3.9"]
# ///
"""Build Thingforge's original models: one function per model, on Manifold (the geometry kernel
the apps use on device), so every model is reproducible from this file.

    uv run catalog/originals/build.py            # every model
    uv run catalog/originals/build.py vase-twist # one model

Writes models/<key>.stl (millimetres, Z up, standing on Z = 0, centred in X and Y) and
images/<key>.png, checks each mesh is one closed solid per part and fits the 235 mm bed, and
prints its size. The models are CC BY-NC-SA 4.0 (forge D-23, LICENSE.md); this script is
MPL-2.0. Print time and weight come from slice.py.
"""

from __future__ import annotations

import math
import struct
import sys
from dataclasses import dataclass
from pathlib import Path
from typing import Callable

import numpy as np
from manifold3d import CrossSection, JoinType, Manifold, OpType

HERE = Path(__file__).resolve().parent
BED = (235.0, 235.0, 250.0)
EMBER = (0.878, 0.325, 0.106)

Q = 128  # segments in a full circle


@dataclass
class Model:
    key: str
    build: Callable[[], list[Manifold]]
    view: tuple[float, float] = (28, -60)  # elevation, azimuth for the picture


MODELS: dict[str, Model] = {}


def model(key: str, view: tuple[float, float] = (28, -60)):
    def register(fn: Callable[[], list[Manifold]]):
        MODELS[key] = Model(key, fn, view)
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


def mesh_arrays(parts: list[Manifold]) -> tuple[np.ndarray, np.ndarray]:
    whole = Manifold.batch_boolean(parts, _union()) if len(parts) > 1 else parts[0]
    m = whole.to_mesh()
    return np.asarray(m.vert_properties)[:, :3].astype(np.float64), np.asarray(m.tri_verts).astype(np.int64)


def write_stl(path: Path, verts: np.ndarray, tris: np.ndarray, name: str) -> None:
    tri = verts[tris]
    normals = np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0])
    lengths = np.linalg.norm(normals, axis=1, keepdims=True)
    normals = np.divide(normals, lengths, out=np.zeros_like(normals), where=lengths > 0)
    header = f"Thingforge original {name}, CC BY-NC-SA 4.0".encode()[:80].ljust(80, b" ")
    rec = np.zeros(len(tris), dtype=[("n", "<f4", 3), ("v", "<f4", (3, 3)), ("a", "<u2")])
    rec["n"], rec["v"] = normals, tri
    with path.open("wb") as f:
        f.write(header + struct.pack("<I", len(tris)) + rec.tobytes())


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


def main(keys: list[str]) -> None:
    (HERE / "models").mkdir(exist_ok=True)
    (HERE / "images").mkdir(exist_ok=True)
    for key in keys or list(MODELS):
        m = MODELS[key]
        parts = m.build()
        verts, tris = mesh_arrays(parts)
        size = check(key, parts, verts)
        write_stl(HERE / "models" / f"{key}.stl", verts, tris, key)
        render(HERE / "images" / f"{key}.png", verts, tris, m.view)
        print(f"{key}: {len(parts)} part(s), {size[0]} × {size[1]} × {size[2]} mm, {len(tris)} triangles")


if __name__ == "__main__":
    unknown = [k for k in sys.argv[1:] if k not in MODELS]
    if unknown:
        raise SystemExit(f"No model {', '.join(unknown)}; there are: {', '.join(MODELS)}")
    main(sys.argv[1:])
