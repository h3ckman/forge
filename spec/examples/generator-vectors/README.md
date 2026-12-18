# Generator conformance vectors

Values in, the expected volume, bounds and piece count out, for G2's five generators (D-61, [`docs/plans/generators.md`](../../../docs/plans/generators.md)): Spacer, Round Holder, Box with Lid, Block and Basic Shape. One file per generator, in the format of [`generator-vectors.schema.json`](../../generator-vectors.schema.json). Every platform's CI builds each case with the geometry core (ViewportKit) and compares within the file's `tolerance`:

- **Volume** within 0.1% (`0.001`, relative), every output together.
- **Bounds** within 1 µm (`0.001` mm) on each of the six, every output together, as placed.
- **Pieces** exactly: connected pieces, every output together.

Byte-identical meshes aren't expected. The plan's other bar, a Hausdorff distance under 1 µm, is checked between platforms' meshes, not against these files.

## Where the numbers come from
The cases are today's parts, so G2 can show it rebuilds them: PartMaker's four shapes (forge-ios `App/Sources/Create/PartMaker.swift`) and the Originals' simple shapes (forge `catalog/originals.json`, their meshes from forge-ios `Packages/CatalogKit/Sources/CatalogKit/ShapeRecipe.swift`). The expected numbers are worked out by hand from the geometry below, then checked against a copy of those Swift mesh builders (signed-tetrahedron volume and vertex bounds), which agreed to 10⁻⁶ on every case.

Each case gives every value that changes its mesh, so neither the manifest's defaults nor the printer's context (`x-default-from`) matter. The setting names are G2's manifests' (a Ruling on h3ckman/forge#262).

### Round shapes
A round shape is a regular polygon of **96 segments**, its first vertex on the +X axis and the rest counterclockwise seen from above, unless a generator's manifest says otherwise (`generator.schema.json`). That is PartMaker's and `ShapeRecipe`'s count, so expected volumes are the polygonal solid's, not a true circle's. Because 96 is a multiple of four, vertices fall on ±X and ±Y, so a round shape's bounds are ±r on both axes.

With *n* = 96 and circumradius *r*, the polygon's area is

  P(r) = (n / 2) · r² · sin(2π / n) ≈ 3.139350 r²

which is 0.071% less than a circle's. That's inside the 0.1% tolerance on its own, but a core using 64 segments (0.16% less) or a half-step rotation (bounds 0.05% of *r* smaller) would fail, so every vector records its `segments`.

### Each generator
All parts stand on Z = 0 and are centered in X and Y, except the box and lid, which sit side by side.

| Generator | Mesh | Volume | Bounds |
|---|---|---|---|
| `spacer` | A tube: outer radius R = `outer_diameter`/2, hole radius r = `hole_diameter`/2, height h | (P(R) − P(r)) · h | ±R in X and Y; 0 to h |
| `round-holder` | A cup: inside radius r = `holds_diameter`/2 + `clearance`, outside R = r + `wall`, height h, floor `wall` thick | P(R) · h − P(r) · (h − `wall`) | ±R; 0 to h |
| `box-with-lid` | An open box W = w + 2·wall by D = d + 2·wall by H = h + wall (w, d, h the inside), and a lid: a W × D plate `wall` thick with a lip around (w − 2c) × (d − 2c), 1.2 mm thick and min(5, h/2) high, where c is `clearance`. The box's center is at x = −(W + 10)/2, the lid's at +(W + 10)/2 | W·D·H − w·d·h + W·D·wall + [(w−2c)(d−2c) − (w−2c−2.4)(d−2c−2.4)] · min(5, h/2) | X from −(W + 5) to W + 5; ±D/2; 0 to H (the lid is never taller). 2 pieces |
| `block` | A box w × d × h | w · d · h | ±w/2, ±d/2; 0 to h |
| `basic-shape`, `box` | `width` × `depth` × `height` | w · d · h | ±w/2, ±d/2 |
| `basic-shape`, `cylinder` | r = `diameter`/2 | P(r) · h | ±r |
| `basic-shape`, `tube` | As the spacer, from `outer_diameter` and `inner_diameter` | (P(R) − P(r)) · h | ±R |
| `basic-shape`, `hex_prism` | A hexagon with across-flats f: circumradius f/√3, a vertex on +X | (3√3/2) · (f/√3)² · h | ±f/√3 in X, ±f/2 in Y |
| `basic-shape`, `cone` | 96-gon frustum, bottom radius r₁, top r₂ (0: a point) | h/3 · (P(r₁) + P(r₂) + √(P(r₁)·P(r₂))) | ±max(r₁, r₂) |
| `basic-shape`, `pyramid` | A square base b × b, sides facing the axes, to a point | b² · h / 3 | ±b/2 |

Numbers are rounded to 10⁻⁴ mm³ and 10⁻⁶ mm.

## Adding vectors
A new generator, or a new version that changes a mesh, brings its own cases, with its numbers worked out from the geometry (or from an independent build) and explained here, never copied from the core's own output.
