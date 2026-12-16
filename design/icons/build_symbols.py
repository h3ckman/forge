#!/usr/bin/env python3
# SPDX-License-Identifier: MPL-2.0
"""Build Thingforge's custom symbols from simple geometry.

Every symbol is drawn once, from scratch, as a function of the stroke width, in a 100 x 100
design box with y pointing down. For each one the script writes:

- `templates/<name>.svg`: an SF Symbols custom-symbol template (template 5.0, the variable
  kind) with three masters, Ultralight-S, Regular-S and Black-S, drawn from the same geometry
  so their paths match point for point. The SF Symbols app and Xcode interpolate them into all
  nine weights and three scales. Its layers carry the hierarchical level (which is also the
  palette slot), the multicolor color, the motion group and, where the symbol has one, the
  variable-color threshold.
- `svg/<name>.svg`: a plain master at Regular weight, for Android and the web: one path per
  layer in `currentColor`, secondary layers at half opacity.

Strokes are outlined here (filled paths, nonzero winding), because symbol templates take
fills only. Shapes may overlap inside a layer.

    python3 design/icons/build_symbols.py                  # templates/ and svg/
    python3 design/icons/build_symbols.py --ios <Symbols.xcassets>   # and the .symbolsets
    python3 design/icons/build_symbols.py --preview <dir>  # and a contact sheet (rsvg-convert, magick)
"""

from __future__ import annotations

import argparse
import json
import math
import shutil
import subprocess
from dataclasses import dataclass, field
from pathlib import Path

HERE = Path(__file__).resolve().parent

# Stroke widths in design units, per master, near the weight of SF Symbols' own outlines at
# the small scale.
WEIGHTS = {"Ultralight": 2.2, "Regular": 7.8, "Black": 14.5}


def detail(w):
    """Inner lines: thinner than the outline, and relatively thinner as the weight grows, so
    heavy weights keep their holes open."""
    return w * (0.78 - 0.016 * w)
# Design units to template units at the small scale, and the room each side of the ink.
SCALE = 0.86
SIDEBEARING = 6.0
# The template's fixed metrics (Apple's 3300 x 2200 artboard, 100 pt).
BASELINE_S = 696.0
CAP_HEIGHT = 70.459
COLUMNS = {"Ultralight": 559.711, "Thin": 856.422, "Light": 1153.13, "Regular": 1449.84, "Medium": 1746.56,
           "Semibold": 2043.27, "Bold": 2339.98, "Heavy": 2636.69, "Black": 2933.4}
MULTICOLOR = {"tintColor": "#007AFF", "systemOrangeColor": "#FF9500", "systemRedColor": "#FF3B30",
              "systemGrayColor": "#8E8E93", "systemYellowColor": "#FFCC00", "white": "#FFFFFF"}
HIERARCHY = {"primary": ("#212121", 1.0), "secondary": ("#8E8E93", 0.5), "tertiary": ("#C7C7CC", 0.3)}

# MARK: - Paths


class Sub:
    """A closed subpath: a start point and segments, the last ending at the start."""

    def __init__(self, start):
        self.start = start
        self.segs: list[tuple] = []  # ("L", p) or ("C", c1, c2, p)

    def line(self, p):
        self.segs.append(("L", p))
        return self

    def cubic(self, c1, c2, p):
        self.segs.append(("C", c1, c2, p))
        return self

    def arc(self, c, r, a0, sweep):
        """An arc from angle a0 (radians, y down) through `sweep`, from the current point."""
        n = max(1, math.ceil(abs(sweep) / (math.pi / 2) - 1e-9))
        step = sweep / n
        k = 4 / 3 * math.tan(step / 4)
        a = a0
        for _ in range(n):
            b = a + step
            p0 = (c[0] + r * math.cos(a), c[1] + r * math.sin(a))
            p1 = (c[0] + r * math.cos(b), c[1] + r * math.sin(b))
            c1 = (p0[0] - k * r * math.sin(a), p0[1] + k * r * math.cos(a))
            c2 = (p1[0] + k * r * math.sin(b), p1[1] - k * r * math.cos(b))
            self.cubic(c1, c2, p1)
            a = b
        return self

    def close(self):
        """Always a segment back to the start, so every master has the same structure."""
        return self.line(self.start)

    def ends(self):
        return [self.start] + [s[-1] for s in self.segs]

    def sampled(self):
        pts = [self.start]
        cur = self.start
        for s in self.segs:
            if s[0] == "L":
                pts.append(s[1])
            else:
                for i in range(1, 9):
                    t = i / 8
                    mt = 1 - t
                    pts.append(tuple(mt**3 * cur[j] + 3 * mt * mt * t * s[1][j] + 3 * mt * t * t * s[2][j] + t**3 * s[3][j]
                                     for j in range(2)))
            cur = s[-1]
        return pts

    def area(self):
        pts = self.sampled()
        return sum(pts[i][0] * pts[i + 1][1] - pts[i + 1][0] * pts[i][1] for i in range(len(pts) - 1)) / 2

    def reversed(self):
        ends = self.ends()
        out = Sub(ends[-1])
        for i in range(len(self.segs) - 1, -1, -1):
            s = self.segs[i]
            if s[0] == "L":
                out.line(ends[i])
            else:
                out.cubic(s[2], s[1], ends[i])
        return out

    def mapped(self, f):
        out = Sub(f(self.start))
        for s in self.segs:
            out.segs.append((s[0],) + tuple(f(p) for p in s[1:]))
        return out

    def points(self):
        pts = [self.start]
        for s in self.segs:
            pts.extend(s[1:])
        return pts


SOLID, HOLE = 1, -1


def _v(a, b):
    return (b[0] - a[0], b[1] - a[1])


def _unit(v):
    d = math.hypot(*v)
    return (v[0] / d, v[1] / d)


def _add(p, v, s=1.0):
    return (p[0] + v[0] * s, p[1] + v[1] * s)


def rrect(x0, y0, x1, y1, r):
    r = max(0.0, min(r, (x1 - x0) / 2, (y1 - y0) / 2))
    s = Sub((x0 + r, y0)).line((x1 - r, y0))
    s.arc((x1 - r, y0 + r), r, -math.pi / 2, math.pi / 2).line((x1, y1 - r))
    s.arc((x1 - r, y1 - r), r, 0, math.pi / 2).line((x0 + r, y1))
    s.arc((x0 + r, y1 - r), r, math.pi / 2, math.pi / 2).line((x0, y0 + r))
    s.arc((x0 + r, y0 + r), r, math.pi, math.pi / 2)
    return [(s.close(), SOLID)]


def ellipse(c, rx, ry, angle=0.0):
    ca, sa = math.cos(angle), math.sin(angle)

    def rot(p):
        x, y = p[0] - c[0], p[1] - c[1]
        return (c[0] + x * ca - y * sa, c[1] + x * sa + y * ca)

    return [(_ellipse_sub(c, rx, ry).mapped(rot).close(), SOLID)]


def _ellipse_sub(c, rx, ry):
    unit = Sub((1.0, 0.0)).arc((0.0, 0.0), 1.0, 0, 2 * math.pi)
    return unit.mapped(lambda p: (c[0] + p[0] * rx, c[1] + p[1] * ry))


def circle(c, r):
    return ellipse(c, r, r)


def _shrink(a, b, least=0.6):
    if b - a >= least:
        return a, b
    m = (a + b) / 2
    return m - least / 2, m + least / 2


def ring_rrect(x0, y0, x1, y1, r, sw):
    h = sw / 2
    ix0, ix1 = _shrink(x0 + h, x1 - h)
    iy0, iy1 = _shrink(y0 + h, y1 - h)
    return rrect(x0 - h, y0 - h, x1 + h, y1 + h, r + h) + [(rrect(ix0, iy0, ix1, iy1, max(r - h, 0))[0][0], HOLE)]


def ring_ellipse(c, rx, ry, sw, angle=0.0):
    h = sw / 2
    return ellipse(c, rx + h, ry + h, angle) + [(ellipse(c, max(rx - h, 0.3), max(ry - h, 0.3), angle)[0][0], HOLE)]


def ring_circle(c, r, sw):
    return ring_ellipse(c, r, r, sw)


def polygon(points):
    s = Sub(points[0])
    for p in points[1:]:
        s.line(p)
    return [(s.close(), SOLID)]


def _side(pts, h, closed, smooth):
    """The offset on the left of the path: miters inside turns and on nearly straight
    vertices, round joins outside sharper turns. Returns ("P", point) and ("A", c, r, a0, sweep)."""
    n = len(pts)
    count = n if closed else n - 1
    d = [_unit(_v(pts[i], pts[(i + 1) % n])) for i in range(count)]
    nn = [(-v[1], v[0]) for v in d]
    ops = []
    for v in range(n):
        if not closed and v == 0:
            ops.append(("P", _add(pts[0], nn[0], h)))
            continue
        if not closed and v == n - 1:
            ops.append(("P", _add(pts[-1], nn[-1], h)))
            continue
        d1, d2 = d[v - 1], d[v % count]
        n1, n2 = nn[v - 1], nn[v % count]
        turn = math.atan2(d1[0] * d2[1] - d1[1] * d2[0], d1[0] * d2[0] + d1[1] * d2[1])
        if turn > 0 or abs(turn) < smooth:
            m = (n1[0] + n2[0], n1[1] + n2[1])
            k = 2 * h / (m[0] ** 2 + m[1] ** 2)
            ops.append(("P", _add(pts[v], m, k)))
        else:
            ops.append(("A", pts[v], h, math.atan2(n1[1], n1[0]), turn))
    return ops


def _emit(s: Sub | None, ops):
    for op in ops:
        if op[0] == "P":
            if s is None:
                s = Sub(op[1])
            else:
                s.line(op[1])
        else:
            _, c, r, a0, sweep = op
            start = (c[0] + r * math.cos(a0), c[1] + r * math.sin(a0))
            if s is None:
                s = Sub(start)
            else:
                s.line(start)
            s.arc(c, r, a0, sweep)
    return s


def stroke(points, sw, closed=False, smooth_degrees=22):
    """Outlines a polyline `sw` wide with round caps and joins."""
    h = sw / 2
    smooth = math.radians(smooth_degrees)
    if closed:
        a = _emit(None, _side(points, h, True, smooth)).close()
        b = _emit(None, _side(points[::-1], h, True, smooth)).close()
        outer, inner = (a, b) if abs(a.area()) >= abs(b.area()) else (b, a)
        return [(outer, SOLID), (inner, HOLE)]
    fwd = _side(points, h, False, smooth)
    back = _side(points[::-1], h, False, smooth)
    # Each cap turns from the left offset to the right one, through the direction of travel.
    d_end = _unit(_v(points[-2], points[-1]))
    d_start = _unit(_v(points[1], points[0]))
    s = _emit(None, fwd)
    s.arc(points[-1], h, math.atan2(d_end[0], -d_end[1]), -math.pi)
    s = _emit(s, back)
    s.arc(points[0], h, math.atan2(d_start[0], -d_start[1]), -math.pi)
    return [(s.close(), SOLID)]


def solid(points, sw):
    """A filled polygon grown by half the stroke, with round corners."""
    return polygon(points) + [stroke(points, sw, closed=True)[0]]


def line(a, b, sw):
    return stroke([a, b], sw)


def bezier(p0, c1, c2, p3, n=24):
    out = []
    for i in range(n + 1):
        t = i / n
        mt = 1 - t
        out.append(tuple(mt**3 * p0[j] + 3 * mt * mt * t * c1[j] + 3 * mt * t * t * c2[j] + t**3 * p3[j] for j in range(2)))
    return out


def arc_points(c, r, a0, a1, n=None):
    n = n or max(4, int(abs(a1 - a0) / math.radians(8)))
    return [(c[0] + r * math.cos(a0 + (a1 - a0) * i / n), c[1] + r * math.sin(a0 + (a1 - a0) * i / n)) for i in range(n + 1)]


def offset(points, distance):
    """The polyline moved sideways by `distance` (to the left of its direction)."""
    out = []
    for i, p in enumerate(points):
        a = points[max(i - 1, 0)]
        b = points[min(i + 1, len(points) - 1)]
        d = _unit(_v(a, b))
        out.append((p[0] - d[1] * distance, p[1] + d[0] * distance))
    return out


# MARK: - Symbols


@dataclass
class Layer:
    name: str
    parts: list
    level: str = "primary"
    color: str = "tintColor"
    threshold: float | None = None
    group: int | None = None


@dataclass
class Symbol:
    name: str
    title: str
    what: str
    draw: object
    layers_note: str = ""
    shapes: dict = field(default_factory=dict)


def _doc(w):
    """A document with its corner folded."""
    outline = stroke([(18, 6), (60, 6), (82, 28), (82, 94), (18, 94)], w, closed=True)
    fold = stroke([(60, 8), (60, 28), (80, 28)], w)
    return outline + fold


def nozzle(w):
    t = detail(w)
    body = ring_rrect(28, 10, 72, 34, 4, w) + line((43, 12), (43, 32), t) + line((57, 12), (57, 32), t)
    cone = solid([(36, 38), (64, 38), (55, 66), (45, 66)], w)
    drop = circle((50, 84), 5 + w * 0.15)
    return [Layer("body", body + cone), Layer("melt", drop, "secondary", "systemOrangeColor")]


def hotend(w):
    t = detail(w)
    fins = line((30, 8), (70, 8), t) + line((30, 19), (70, 19), t) + line((30, 30), (70, 30), t)
    throat = line((50, 8), (50, 44), w)
    block = ring_rrect(22, 44, 78, 68, 4, w)
    tip = solid([(42, 70), (58, 70), (54, 82), (46, 82)], w)
    heater = circle((36, 56), 4 + w * 0.12)
    return [Layer("heatsink", fins, "secondary"), Layer("body", throat + block + tip),
            Layer("heater", heater, "secondary", "systemOrangeColor")]


def printhead(w):
    t = detail(w)
    rails = line((4, 22), (22, 22), w) + line((78, 22), (96, 22), w)
    carriage = ring_rrect(28, 6, 72, 56, 8, w)
    fan = ring_circle((50, 31), 11, t) + circle((50, 31), 2 + w * 0.15)
    tip = solid([(43, 60), (57, 60), (53, 70), (47, 70)], w * 0.8)
    bead = line((26, 86), (74, 86), w)
    return [Layer("rails", rails, "secondary"), Layer("head", carriage + fan + tip),
            Layer("bead", bead, "secondary", "systemOrangeColor")]


def bed(w):
    t = detail(w)
    slab = ring_rrect(8, 60, 92, 74, 4, w) + line((22, 74), (22, 86), w) + line((78, 74), (78, 86), w)
    layers = [Layer("bed", slab)]
    for i, x in enumerate((28, 50, 72)):
        pts = [(x + 5 * math.sin((48 - y) / 34 * 2 * math.pi), y) for y in [48 - 34 * k / 20 for k in range(21)]]
        layers.append(Layer(f"heat-{i + 1}", stroke(pts, t), "secondary", "systemOrangeColor", threshold=i / 3))
    return layers


def buildplate(w):
    plate = stroke([(30, 54), (20, 54), (6, 80), (94, 80), (80, 54), (70, 54)], w)
    part = ring_rrect(41, 32, 59, 66, 3, w)
    return [Layer("plate", plate), Layer("part", part, "secondary")]


def spool(w):
    h = w / 2
    flange = ring_circle((50, 50), 42, w)
    hub = ring_circle((50, 50), 9, w)
    outer, inner = 42 - h - 3.5, 9 + h + 3.5
    filament = circle((50, 50), outer) + [(circle((50, 50), inner)[0][0], HOLE)]
    return [Layer("spool", flange + hub), Layer("filament", filament, "secondary", "systemOrangeColor")]


def filament(w):
    t = detail(w)
    center = bezier((8, 92), (20, 52), (62, 84), (74, 30), 28)
    radius = 9
    sides = stroke(offset(center, radius), w) + stroke(offset(center, -radius), w)
    d = _unit(_v(center[-2], center[-1]))
    end = ring_ellipse(center[-1], 4, radius, t, angle=math.atan2(d[1], d[0]))
    return [Layer("strand", sides), Layer("end", end, "secondary")]


def layers(w):
    th = 0.8 * w + 3.5
    out = []
    for i, (y, width) in enumerate(((84, 84), (67, 74), (50, 64), (33, 52), (16, 38))):
        bar = line((50 - width / 2 + th / 2, y), (50 + width / 2 - th / 2, y), th)
        out.append(Layer(f"layer-{i + 1}", bar, threshold=i / 5, group=i))
    return out


def extruder(w):
    t = detail(w)
    gear = ring_circle((27, 50), 12, w)
    for k in range(8):
        a = k * math.pi / 4 + math.pi / 8
        u = (math.cos(a), math.sin(a))
        gear += line(_add((27, 50), u, 12), _add((27, 50), u, 19), t)
    idler = ring_circle((82, 50), 9, w) + circle((82, 50), 1.5 + w * 0.12)
    strand = line((60, 4), (60, 96), w * 1.1)
    return [Layer("gears", gear + idler), Layer("filament", strand, "secondary", "systemOrangeColor")]


def caliper(w):
    t = detail(w)
    beam = line((6, 28), (94, 28), w)
    fixed = solid([(8, 28), (20, 28), (20, 84), (8, 62)], w * 0.6)
    slider = ring_rrect(40, 18, 62, 38, 3, t) + solid([(44, 38), (56, 38), (56, 62), (44, 84)], w * 0.6)
    ticks = line((70, 9), (70, 16), t) + line((78, 9), (78, 16), t) + line((86, 9), (86, 16), t)
    return [Layer("caliper", beam + fixed + slider), Layer("scale", ticks, "secondary")]


def bedmesh(w):
    t = detail(w)
    fl, fr, br, bl = (6, 82), (94, 82), (78, 30), (22, 30)

    def at(u, v):
        top = (bl[0] + (br[0] - bl[0]) * u, bl[1] + (br[1] - bl[1]) * u)
        bottom = (fl[0] + (fr[0] - fl[0]) * u, fl[1] + (fr[1] - fl[1]) * u)
        bump = 12 * math.sin(math.pi * u) * math.sin(math.pi * v)
        return (top[0] + (bottom[0] - top[0]) * v, top[1] + (bottom[1] - top[1]) * v - bump)

    steps = [i / 4 for i in range(5)]
    border = stroke([at(0, 0), at(1, 0), at(1, 1), at(0, 1)], w, closed=True)
    grid = []
    for s in steps[1:-1]:
        grid += stroke([at(s, v / 12) for v in range(13)], t)
        grid += stroke([at(u / 12, s) for u in range(13)], t)
    return [Layer("frame", border), Layer("mesh", grid, "secondary")]


def zoffset(w):
    t = detail(w)
    tip = solid([(36, 8), (64, 8), (55, 30), (45, 30)], w)
    plate = line((8, 88), (92, 88), w)
    arrow = (line((50, 44), (50, 74), t) + stroke([(42, 52), (50, 44), (58, 52)], t)
             + stroke([(42, 66), (50, 74), (58, 66)], t))
    return [Layer("nozzle-and-bed", tip + plate), Layer("gap", arrow, "secondary", "tintColor")]


def support(w):
    t = detail(w)
    part = stroke([(8, 10), (90, 10), (90, 76), (60, 76), (60, 36), (8, 36)], w, closed=True)
    plate = line((4, 90), (96, 90), w)
    top = 36 + w / 2 + 3 + t / 2
    columns = line((17, top), (17, 82), t) + line((32, top), (32, 82), t) + line((47, top), (47, 82), t)
    return [Layer("part", part + plate), Layer("supports", columns, "secondary")]


def infill(w):
    t = detail(w)
    wall = ring_rrect(10, 10, 90, 90, 10, w)
    a = 10 + w / 2 + 2 + t / 2
    b = 100 - a
    hatch = []
    for c in (60, 80, 100, 120, 140):
        x0, x1 = max(a, c - b), min(b, c - a)
        hatch += line((x0, c - x0), (x1, c - x1), t)
    for d in (-40, -20, 0, 20, 40):
        x0, x1 = max(a, a + d), min(b, b + d)
        hatch += line((x0, x0 - d), (x1, x1 - d), t)
    return [Layer("wall", wall), Layer("infill", hatch, "secondary")]


def brim(w):
    part = rrect(36 - 0.3 * w, 36 - 0.3 * w, 64 + 0.3 * w, 64 + 0.3 * w, 6)
    rings = []
    for d in (10, 19, 28):
        rings += ring_rrect(36 - d, 36 - d, 64 + d, 64 + d, 6 + d, 0.55 * w)
    return [Layer("part", part), Layer("brim", rings, "secondary")]


def firstlayer(w):
    plate = line((6, 90), (94, 90), w)
    tip = solid([(52, 14), (80, 14), (71, 54), (61, 54)], w)
    th = 0.9 * w + 3
    bead = line((10, 76), (64, 76), th)
    return [Layer("nozzle-and-bed", plate + tip), Layer("first-layer", bead, "secondary", "systemOrangeColor")]


def gcode(w):
    t = detail(w)
    g = stroke(arc_points((50, 62), 15, math.radians(-40), math.radians(-360)), t) + line((65, 62), (53, 62), t)
    return [Layer("document", _doc(w)), Layer("g", g, "secondary")]


def modelfile(w):
    t = detail(w)
    c, r = (50, 61), 17
    hexagon = [(c[0] + r * math.cos(math.radians(a)), c[1] + r * math.sin(math.radians(a))) for a in range(-90, 270, 60)]
    cube = stroke(hexagon, t, closed=True)
    cube += line(c, hexagon[3], t) + line(c, hexagon[1], t) + line(c, hexagon[5], t)
    return [Layer("document", _doc(w)), Layer("model", cube, "secondary")]


def scan(w):
    t = detail(w)
    corners = (stroke([(8, 28), (8, 8), (28, 8)], w) + stroke([(72, 8), (92, 8), (92, 28)], w)
               + stroke([(92, 72), (92, 92), (72, 92)], w) + stroke([(28, 92), (8, 92), (8, 72)], w))
    model = ring_circle((50, 50), 21, t) + ring_ellipse((50, 50), 9, 21, t)
    laser = line((18, 50), (82, 50), t)
    return [Layer("frame", corners), Layer("model", model, "secondary"), Layer("laser", laser, "primary", "tintColor")]


def enclosure(w):
    t = detail(w)
    cabinet = ring_rrect(10, 6, 90, 94, 6, w) + line((10, 26), (90, 26), w)
    vent = line((52, 16), (78, 16), t)
    window = ring_rrect(22, 38, 78, 82, 4, t)
    light = circle((26, 16), 3 + w * 0.15)
    return [Layer("cabinet", cabinet + vent), Layer("door", window, "secondary"),
            Layer("light", light, "secondary", "systemOrangeColor")]


def thingforge(w):
    s = Sub((2, 42))
    s.cubic((12, 36), (21, 34), (30, 34)).line((96, 34)).line((96, 45))
    s.cubic((83, 46), (73, 51), (71, 59)).line((71, 68))
    s.cubic((72, 72), (78, 74), (83, 75)).line((83, 85)).line((64, 85))
    s.cubic((60, 79), (45, 79), (41, 85)).line((22, 85)).line((22, 75))
    s.cubic((27, 74), (33, 72), (34, 68)).line((34, 58))
    s.cubic((22, 55), (10, 49), (2, 42))
    anvil = [(s.close(), SOLID)]
    # The spark flies up from where the hammer strikes: long rays up, short ones down.
    c = (61, 20)
    spikes = [29, 0, 22, 0, 15, 0, 8, 0, 6, 0, 8, 0, 15, 0, 22, 0]
    inner = 4.6 + 0.2 * w
    star = []
    for i, length in enumerate(spikes):
        a = -math.pi / 2 + i * math.pi / 8
        r = length if i % 2 == 0 else inner
        star.append((c[0] + r * math.cos(a), c[1] + r * math.sin(a)))
    return [Layer("anvil", anvil, "primary", "systemGrayColor"),
            Layer("spark", polygon(star), "secondary", "systemOrangeColor")]


SYMBOLS = [
    Symbol("forge.nozzle", "Nozzle", "A nozzle with a drop of melt", nozzle),
    Symbol("forge.hotend", "Hot End", "Heat sink, heater block and nozzle", hotend),
    Symbol("forge.printhead", "Print Head", "The carriage on its rails, laying a bead", printhead),
    Symbol("forge.bed", "Heated Bed", "The bed with three heat waves (variable color)", bed),
    Symbol("forge.buildplate", "Build Plate", "A plate in perspective with a part on it", buildplate),
    Symbol("forge.spool", "Spool", "A spool; the filament is its own layer (palette)", spool),
    Symbol("forge.filament", "Filament", "A strand of filament and its cut end", filament),
    Symbol("forge.layers", "Layers", "Five printed layers (variable color, bottom up)", layers),
    Symbol("forge.extruder", "Extruder", "Drive gear and idler gripping the filament", extruder),
    Symbol("forge.caliper", "Caliper", "A vernier caliper", caliper),
    Symbol("forge.bedmesh", "Bed Mesh", "A probed mesh, raised in the middle", bedmesh),
    Symbol("forge.zoffset", "Z Offset", "The gap between nozzle and bed", zoffset),
    Symbol("forge.support", "Support", "An overhang held up by supports", support),
    Symbol("forge.infill", "Infill", "A wall around a grid infill", infill),
    Symbol("forge.brim", "Brim", "A part's footprint with brim lines around it", brim),
    Symbol("forge.firstlayer", "First Layer", "The nozzle laying the first line", firstlayer),
    Symbol("forge.gcode", "G-code File", "A document marked G", gcode),
    Symbol("forge.modelfile", "Model File", "A document with a cube", modelfile),
    Symbol("forge.scan", "Scan", "A frame around a model, crossed by the laser", scan),
    Symbol("forge.enclosure", "Enclosure", "A cabinet with a window and a status light", enclosure),
    Symbol("forge.thingforge", "Thingforge", "The anvil and spark, flat (brand: not CC BY)", thingforge),
]

# MARK: - Masters


def build(symbol: Symbol):
    """Draws the three masters and orients every subpath the same way in each (solids
    clockwise on screen, holes the other way), decided on Regular, so they interpolate."""
    masters = {weight: symbol.draw(width) for weight, width in WEIGHTS.items()}
    regular = masters["Regular"]
    for li, layer in enumerate(regular):
        for pi, (sub, role) in enumerate(layer.parts):
            flip = (sub.area() > 0) != (role == SOLID)
            for weight in WEIGHTS:
                other_sub, other_role = masters[weight][li].parts[pi]
                masters[weight][li].parts[pi] = (other_sub.reversed() if flip else other_sub, other_role)
    for weight, ls in masters.items():
        shape = [[(len(s.segs), [x[0] for x in s.segs]) for s, _ in layer.parts] for layer in ls]
        ref = [[(len(s.segs), [x[0] for x in s.segs]) for s, _ in layer.parts] for layer in regular]
        assert shape == ref, f"{symbol.name}: {weight} doesn't match Regular"
    return masters


def bbox(ls):
    pts = [p for layer in ls for sub, _ in layer.parts for p in sub.sampled()]
    xs, ys = [p[0] for p in pts], [p[1] for p in pts]
    return min(xs), min(ys), max(xs), max(ys)


def fmt(v):
    s = f"{v:.3f}".rstrip("0").rstrip(".")
    return "0" if s in ("-0", "") else s


def path_data(subs):
    out = []
    for s in subs:
        out.append(f"M{fmt(s.start[0])} {fmt(s.start[1])}")
        for seg in s.segs:
            if seg[0] == "L":
                out.append(f"L{fmt(seg[1][0])} {fmt(seg[1][1])}")
            else:
                out.append("C" + " ".join(f"{fmt(p[0])} {fmt(p[1])}" for p in seg[1:]))
        out.append("Z")
    return "".join(out)


# MARK: - Writers

TEXT = "stroke:none;fill:black;font-family:sans-serif;font-size:13;"
GUIDE = "fill:none;stroke:#27AAE1;opacity:1;stroke-width:0.5;"
MARGIN = "fill:none;stroke:#00AEEF;stroke-width:0.5;opacity:1.0;"


def _h_reference():
    """Our own plain H for the guides: two stems and a bar, cap height tall."""
    return path_data([rrect(0, -CAP_HEIGHT, 8, 0, 0)[0][0], rrect(40, -CAP_HEIGHT, 48, 0, 0)[0][0],
                      rrect(8, -CAP_HEIGHT / 2 - 3, 40, -CAP_HEIGHT / 2 + 3, 0)[0][0]])


def template(symbol: Symbol, masters) -> str:
    ls = masters["Regular"]
    style = []
    for i, layer in enumerate(ls):
        group = layer.group if layer.group is not None else i
        extra = f"-sfsymbols-variable-threshold:{layer.threshold:.2f};" if layer.threshold is not None else ""
        style.append(f".monochrome-{i} {{{extra}-sfsymbols-motion-group:{group}}}")
    style.append("")
    for i, layer in enumerate(ls):
        extra = f";-sfsymbols-variable-threshold:{layer.threshold:.2f}" if layer.threshold is not None else ""
        style.append(f".multicolor-{i}:{layer.color} {{fill:{MULTICOLOR[layer.color]}{extra}}}")
    style.append("")
    for i, layer in enumerate(ls):
        fill, _ = HIERARCHY[layer.level]
        extra = f";-sfsymbols-variable-threshold:{layer.threshold:.2f}" if layer.threshold is not None else ""
        style.append(f".hierarchical-{i}:{layer.level} {{fill:{fill}{extra}}}")
    style.append("")
    style.append(".SFSymbolsPreviewWireframe {fill:none;opacity:1.0;stroke:black;stroke-width:0.5}")

    out = ['<?xml version="1.0" encoding="UTF-8"?>',
           '<!DOCTYPE svg PUBLIC "-//W3C//DTD SVG 1.1//EN" "http://www.w3.org/Graphics/SVG/1.1/DTD/svg11.dtd">',
           '<svg version="1.1" xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="3300" height="2200">',
           f" <!--{symbol.title}: {symbol.what}. Thingforge custom symbol, generated by design/icons/build_symbols.py; edit the script, not this file.-->",
           " <style>" + "\n".join(style) + "\n</style>",
           ' <g id="Notes">',
           '  <rect height="2200" id="artboard" style="fill:white;opacity:1" width="3300" x="0" y="0"/>',
           f'  <line style="fill:none;stroke:black;opacity:1;stroke-width:0.5;" x1="263" x2="3036" y1="292" y2="292"/>',
           f'  <text style="{TEXT}font-weight:bold;" transform="matrix(1 0 0 1 263 322)">Weight/Scale Variations</text>']
    for name, x in COLUMNS.items():
        out.append(f'  <text style="{TEXT}text-anchor:middle;" transform="matrix(1 0 0 1 {x} 322)">{name}</text>')
    out += [f'  <line style="fill:none;stroke:black;opacity:1;stroke-width:0.5;" x1="263" x2="3036" y1="1903" y2="1903"/>',
            f'  <text style="{TEXT}font-weight:bold;" transform="matrix(1 0 0 1 263 726)">Small</text>',
            f'  <text style="{TEXT}font-weight:bold;" transform="matrix(1 0 0 1 263 1156)">Medium</text>',
            f'  <text style="{TEXT}font-weight:bold;" transform="matrix(1 0 0 1 263 1586)">Large</text>',
            f'  <text id="template-version" style="{TEXT}text-anchor:end;" transform="matrix(1 0 0 1 3036 1933)">Template v.5.0</text>',
            f'  <text style="{TEXT}text-anchor:end;" transform="matrix(1 0 0 1 3036 1951)">Requires Xcode 15 or greater</text>',
            f'  <text id="descriptive-name" style="{TEXT}text-anchor:end;" transform="matrix(1 0 0 1 3036 1969)">Generated from {symbol.name}</text>',
            f'  <text style="{TEXT}text-anchor:end;" transform="matrix(1 0 0 1 3036 1987)">Typeset at 100.0 points</text>',
            " </g>",
            ' <g id="Guides">']
    h = _h_reference()
    for scale, baseline in (("S", BASELINE_S), ("M", 1126.0), ("L", 1556.0)):
        out.append(f'  <g id="H-reference" style="fill:#27AAE1;stroke:none;" transform="matrix(1 0 0 1 339 {fmt(baseline)})">')
        out.append(f'   <path d="{h}"/>')
        out.append("  </g>")
        out.append(f'  <line id="Baseline-{scale}" style="{GUIDE}" x1="263" x2="3036" y1="{fmt(baseline)}" y2="{fmt(baseline)}"/>')
        cap = fmt(baseline - CAP_HEIGHT)
        out.append(f'  <line id="Capline-{scale}" style="{GUIDE}" x1="263" x2="3036" y1="{cap}" y2="{cap}"/>')

    placed = {}
    for weight, ls_w in masters.items():
        x0, y0, x1, y1 = bbox(ls_w)
        width = (x1 - x0) * SCALE + 2 * SIDEBEARING
        left = COLUMNS[weight] - width / 2
        cy = (y0 + y1) / 2

        def to_glyph(p, x0=x0, cy=cy):
            return ((p[0] - x0) * SCALE + SIDEBEARING, (p[1] - cy) * SCALE - CAP_HEIGHT / 2)

        placed[weight] = (left, width, [[s.mapped(to_glyph) for s, _ in layer.parts] for layer in ls_w])
        out.append(f'  <line id="left-margin-{weight}-S" style="{MARGIN}" x1="{fmt(left)}" x2="{fmt(left)}" y1="600.785" y2="720.121"/>')
        out.append(f'  <line id="right-margin-{weight}-S" style="{MARGIN}" x1="{fmt(left + width)}" x2="{fmt(left + width)}" y1="600.785" y2="720.121"/>')
    out.append(" </g>")
    out.append(' <g id="Symbols">')
    for weight in ("Black", "Regular", "Ultralight"):
        left, _, subs = placed[weight]
        out.append(f'  <g id="{weight}-S" transform="matrix(1 0 0 1 {fmt(left)} {fmt(BASELINE_S)})">')
        for i, (layer, layer_subs) in enumerate(zip(masters[weight], subs)):
            cls = f"monochrome-{i} multicolor-{i}:{layer.color} hierarchical-{i}:{layer.level} SFSymbolsPreviewWireframe"
            out.append(f'   <path class="{cls}" d="{path_data(layer_subs)}"/>')
        out.append("  </g>")
    out.append(" </g>")
    out.append("</svg>")
    return "\n".join(out) + "\n"


def plain(symbol: Symbol, masters) -> str:
    ls = masters["Regular"]
    x0, y0, x1, y1 = bbox(ls)
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    side = 112
    out = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="{fmt(cx - side / 2)} {fmt(cy - side / 2)} {side} {side}" width="24" height="24">',
           f"  <title>{symbol.title}</title>",
           f"  <!-- Thingforge symbol {symbol.name}, Regular. Generated by design/icons/build_symbols.py. -->"]
    for layer in ls:
        _, opacity = HIERARCHY[layer.level]
        attrs = f' fill-opacity="{opacity}"' if opacity < 1 else ""
        extra = f' data-threshold="{layer.threshold:.2f}"' if layer.threshold is not None else ""
        out.append(f'  <path id="{layer.name}" data-level="{layer.level}"{extra} fill="currentColor"{attrs} '
                   f'd="{path_data([s for s, _ in layer.parts])}"/>')
    out.append("</svg>")
    return "\n".join(out) + "\n"


def symbolset(directory: Path, symbol: Symbol, svg: str):
    folder = directory / f"{symbol.name}.symbolset"
    folder.mkdir(parents=True, exist_ok=True)
    (folder / f"{symbol.name}.svg").write_text(svg)
    contents = {"info": {"author": "xcode", "version": 1},
                "symbols": [{"filename": f"{symbol.name}.svg", "idiom": "universal"}]}
    (folder / "Contents.json").write_text(json.dumps(contents, indent=2) + "\n")


def preview(directory: Path, built):
    directory.mkdir(parents=True, exist_ok=True)
    tiles = []
    for symbol, masters in built:
        for weight in WEIGHTS:
            ls = masters[weight]
            x0, y0, x1, y1 = bbox(ls)
            cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
            paths = "".join(f'<path fill="#1C1C1E" fill-opacity="{HIERARCHY[layer.level][1]}" '
                            f'd="{path_data([s for s, _ in layer.parts])}"/>' for layer in ls)
            svg = (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="{cx - 60} {cy - 60} 120 120" width="160" height="160">'
                   f'<rect x="{cx - 60}" y="{cy - 60}" width="120" height="120" fill="white"/>{paths}</svg>')
            file = directory / f"{symbol.name}-{weight}.svg"
            file.write_text(svg)
            png = file.with_suffix(".png")
            subprocess.run(["rsvg-convert", str(file), "-o", str(png)], check=True)
            tiles.append(str(png))
    rows = []
    for i in range(0, len(tiles), 6):
        row = directory / f"row-{i // 6}.png"
        subprocess.run(["magick", *tiles[i:i + 6], "+append", str(row)], check=True)
        rows.append(str(row))
    subprocess.run(["magick", *rows, "-append", str(directory / "sheet.png")], check=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--ios", type=Path, help="an asset catalog to write .symbolsets into")
    parser.add_argument("--preview", type=Path, help="a folder for a contact sheet (needs rsvg-convert and magick)")
    args = parser.parse_args()

    for folder in ("templates", "svg"):
        shutil.rmtree(HERE / folder, ignore_errors=True)
        (HERE / folder).mkdir()
    built = []
    for symbol in SYMBOLS:
        masters = build(symbol)
        svg = template(symbol, masters)
        (HERE / "templates" / f"{symbol.name}.svg").write_text(svg)
        (HERE / "svg" / f"{symbol.name}.svg").write_text(plain(symbol, masters))
        if args.ios:
            symbolset(args.ios, symbol, svg)
        built.append((symbol, masters))
    if args.preview:
        preview(args.preview, built)
    print(f"{len(SYMBOLS)} symbols")


if __name__ == "__main__":
    main()
