# Design pipeline: from request or scan to a printable model

_Creation and capture are fused: one model from text, photos, LiDAR, measurements and AI, each dimension with its source (D-45)._

_Status: proposed (D-09). The goal is to productize what already works by hand: Claude writes OpenSCAD, renders, looks, fixes; Alex tunes parameters and prints._

**On device first** (D-09, D-24, D-61). Generators, filled in by the on-device model and built by the geometry core on the device, cover the common parts with nothing leaving the device. The Claude + OpenSCAD loop below stays as an opt-in for free-form requests, next to Apple's Private Cloud Compute model.

Design results come back to the app and are saved as new iterations in the project folder (iCloud Drive by default); **slicing happens on the phone** (SlicerKit); the hub's Orca CLI (same engine family) only provides estimates inside the loop. Scans feeding P2/P3 come from the quick on-device path or the Mac `.raw` path (`scanning.md`).

## Pipelines by intent
| Pipeline | Use when | Engine | Output |
|---|---|---|---|
| **P0 Generators (on device, default)** | Common parts: boxes, lids, brackets, hooks, spacers, clips, knobs, signs and keychains, holders, lithophanes | The on-device model (constrained output) → a generator's values → the geometry core (Manifold) on device | Mesh + values, editable with sliders |
| **P1 Parametric (opt-in)** | Free-form functional parts no generator covers (adapters, cases, dice-tower modules) | Claude → OpenSCAD (+BOSL2) → Manifold render on the hub | SCAD + STL + parameter schema |
| **P2 Scan cleanup** | Replicate a scanned object | trimesh/manifold3d repair | Watertight, scaled STL |
| **P3 Scan-to-fit** | Make something that holds, covers, or mates with a scanned object | Scan mesh + P1 (booleans with an offset scan) | SCAD/STL with a pocket or holder |
| **P4 Image-to-3D** (in 1.0, on the device) | Decorative or organic shapes (figurines, minis, ornaments) | One photo → an on-device model behind one seam (backend chosen after research round 5) → repair → scale; opt-in TRELLIS.2 (self-hosted GPU) or Meshy/Tripo API later | STL (not dimensionally exact) |
| **P5 Import & fix** | Downloaded STL/3MF | Repair + orient + slice | STL |

Routing: a generator matches → **P0** on device; no generator fits → offer P1 (Apple's Private Cloud Compute model to draft parameters or a plan, or Claude + OpenSCAD on the hub) only with the user's OK; scan with "replicate" → P2 (repair on device first); "holds this scanned thing" → P3; "decorative/figurine" with photos → P4 on the device.

**On-device P1 (D-51):** P1 gains an on-device path: a larger model (the person's own Claude or OpenAI account, later the hub's local model) writes a `create.csg-program` (forge `spec/csg-program.schema.json`) that the app evaluates with the geometry core on device: no OpenSCAD, no hub, no code executed. Claude + OpenSCAD on the hub stays for what the CSG format can't express. P3 (scan-to-fit) and P2 cleanup can use the same program's `mesh` leaf, `planeCut` and `resize`.

## On device (P0)
- **Generators** are Rust functions in sampo-3d's geometry core (D-61): each declares its settings as a JSON Schema manifest (name, unit, range, default, group; `spec/generator.schema.json`), plus checks in code (minimum wall, fits the bed, overhangs) and a preferred print orientation.
- **Geometry:** Manifold (Apache-2.0, the robust and fast mesh-boolean library OpenSCAD uses, in its pure-Rust port) builds the mesh on device; rebuilding after a slider change takes milliseconds for typical parts.
- **The model's job:** Foundation Models' guided generation turns the description (and photo context, if useful) into a typed value: which generator, which values, and up to three clarifying questions (`ai/create.fill-generator.json`). Values are checked against each setting's range, and the user sees and adjusts every value before slicing.
- **Calibration and printer context** (build volume, nozzle, fit clearances from the coupon test) are generator context (`x-default-from`), not prompt text, so fits don't depend on the model.
- **Limits:** the on-device model is small; it chooses and fills generators well but shouldn't write geometry code. Requests outside the generators go to P1 if the user opts in. Devices without an on-device model (below D-26) get the same generators with manual settings.
- **Later:** OrcaSlicer 2.5's Design-tab kernel (sketch → constraints → solid, recipe in the 3MF) through SlicerKitOrca, so parts stay editable in desktop Orca (roadmap spike S9).


## DesignRequest (schema sketch)
Values below are illustrative; `null` means "ask or measure".
```json
{
  "title": "Bit holder that clips to my drill",
  "category": "holder",
  "description": "Holds six 1/4-inch hex bits on the side of a DeWalt DCD800 ...",
  "photos": ["ph_01.heic", "ph_02.heic"],
  "scanIterationId": null,
  "envelope": { "x": null, "y": null, "z": null, "approximate": true, "units": "mm" },
  "criticalDimensions": [
    { "label": "hex bit across flats", "value": 6.35, "tolerance": "+0.2/-0", "kind": "hex_socket" },
    { "label": "mounting feature on drill", "value": null, "tolerance": null, "kind": "slot" }
  ],
  "fit": { "type": "snug", "clearanceOverrideMm": null },
  "fasteners": [{ "type": "none" }],
  "load": "light",
  "orientation": { "bedFace": "back", "showFace": "front" },
  "material": "PLA+",
  "printerId": "ender3pro",
  "constraints": { "supports": "avoid", "maxPrintHours": 3, "splitAllowed": false },
  "environment": { "heat": false, "outdoor": false, "foodContact": false },
  "style": { "edges": "chamfer", "text": null },
  "quantity": 1,
  "mustHave": "bits must not fall out when the drill is upside down",
  "avoid": "anything that blocks the battery release"
}
```
The hub adds **printer context**: build volume (220×220×250, keep a ~5 mm margin), nozzle 0.4, the calibration results (e.g., slip-fit clearance 0.25 mm for PLA+), and material notes.

## The agent loop (hub, opt-in)
Run it on the Messages API with tool use (or Anthropic's Agent SDK). Tools are hub functions, never raw shell:

| Tool | Does |
|---|---|
| `ask_user(questions[])` | Returns clarifying questions to the app (max ~3 per round) |
| `write_scad(source)` | Saves SCAD for this iteration |
| `render(params?)` | OpenSCAD (Manifold) → STL + 4 PNG views (iso, front, top, right) + optional section view |
| `check_mesh()` | Watertight, bodies, volume, bbox vs bed, overhang %, min-wall estimate, first-layer area |
| `estimate_print(profile)` | Quick Orca CLI slice (same engine family and profiles as SlicerKit) → time, grams, support needed? |
| `finish(summary, orientation, parameters)` | Marks the iteration ready; summary shown to Alex |

Flow: **clarify → plan** (features, orientation, parameters; shown to Alex for approval on complex parts) **→ generate → render → check → critique** (the model looks at the PNGs + report) **→ fix** (≤3 rounds) **→ finish**. Each round's SCAD and renders are kept in the job's history for debugging.

## OpenSCAD style guide (goes in the system prompt)
Starting values for an Ender 3 Pro with a 0.4 mm nozzle; calibration results override them.
- All tunables at the top with **Customizer annotations** and units: `/* [Dimensions] */ width = 40; // [10:1:200] mm`. Group with `/* [Section] */`. Hide internals in `/* [Hidden] */`.
- Millimeters. Moderate resolution (`$fa = 6; $fs = 0.4;`) to keep renders fast.
- **Walls:** ≥1.2 mm structural (3 perimeters), ≥0.8 mm cosmetic.
- **Clearance:** use `fit_clearance` from calibration (default 0.25 mm slip fit; ~0.1 press; ~0.4 loose). Vertical holes +0.1–0.2 mm; horizontal holes print undersized/oval → add ~0.2–0.3 mm or use teardrop shapes.
- **Overhangs** ≤45°, bridges ≤10 mm; chamfer (not fillet) bed-facing edges; 0.4 mm × 45° bottom chamfer against elephant's foot.
- **Text:** stroke ≥0.6 mm, emboss/deboss depth ≥0.6 mm.
- Fit within ~210×210×245 mm; otherwise split into parts with pins or dovetails (`splitAllowed`), as with the "Heck" sign letters.
- Single manifold body per part; overlap unions by 0.01 mm; no coincident faces.
- Design for a stated print orientation with a flat base; no supports unless allowed.
- BOSL2 (`include <BOSL2/std.scad>`) allowed for rounding, threads, and attachments; nothing else outside the job folder.

## Validation (hard gates vs warnings)
- **Gates:** renders without error; watertight; volume > 0; fits the bed envelope; part count as expected.
- **Warnings:** overhang area > ~5% without supports; min wall < 1.2 mm; first-layer contact < ~10% of footprint (tipping risk); estimated time > `maxPrintHours`; tiny features < 0.8 mm.
- Shown to Alex as a checklist with the numbers.

## Parameter schema → native controls
Parse the Customizer annotations into JSON:
```json
[{ "name": "width", "type": "number", "default": 40, "min": 10, "max": 200, "step": 1,
   "unit": "mm", "group": "Dimensions", "description": "Overall width" }]
```
The app renders sliders, steppers, toggles, and pickers by group, for generators (P0) and OpenSCAD designs (P1) alike. Generator changes rebuild on device; an OpenSCAD change calls `POST /v1/render` with the SCAD source + params, so there's no LLM cost, just a fast re-render. The app saves the result as a new iteration and slices it on device. (Later: OpenSCAD on device, so P1 designs re-render without the hub.)

## Scan-to-fit (P3)
1. Cleaned scan (P2) in mm, Z-up.
2. Offset or dilate the scan by `fit_clearance` (manifold3d), or approximate it with primitives the LLM fits (cylinders/boxes) for cleaner results.
3. P1 designs the holder or case; the hub subtracts the offset scan (manifold3d boolean) or uses OpenSCAD `import()` + `difference()`.
4. Validate as usual; preview the scan ghosted inside the part.

## Image-to-3D (P4, in 1.0 on the device)
- **In 1.0, on the device (Alex, 2026-12-22; D-51):** rough results allowed and labeled honestly; the last making track after the UI overhaul. Backends sit behind one seam (photo in, mesh out); the first is chosen after research round 5 ([h3ckman/forge#330](https://github.com/h3ckman/forge/issues/330)). Order, trial and seam: [`plans/making-after-the-overhaul.md`](plans/making-after-the-overhaul.md), question 6.
- **Opt-in routes, later:**
  - **TRELLIS.2** (MIT) needs a CUDA GPU (not the Pi): a desktop GPU or an Azure GPU VM on demand. Hosted: **Meshy** or **Tripo** APIs. **Hunyuan3D** has a regional license restriction (EU/UK/South Korea).
- Post-process: watertight repair → scale to the requested height → flatten base → optional hollow + drain hole. Fine details may not survive a 0.4 mm nozzle at mini scale; flag it and suggest 0.12 mm layers.

## Costs and limits
- Log tokens and dollars per job; enforce `LLM_MONTHLY_BUDGET_USD`; warn at 80%.
- Cache the stable system prompt (style guide + printer context) with prompt caching.
- Use a faster, cheaper model for clarification and validation summaries; a stronger model for SCAD generation and critique.

## Sandboxing
OpenSCAD and the mesh tools run as a non-root user in the worker container: no network, job-folder-only file access, 120 s timeout, memory cap. `include`/`use` are restricted to the vendored library folder (BOSL2).

## Eval set (Alex's real projects)
Run these after every prompt or loop change; record results in `log/`.
1. **Drill bit holder** that attaches to a DeWalt DCD800 (fit-critical, real measurements needed).
2. **Castle-style modular dice tower segment** that a 30 mm d20 tumbles through cleanly (multi-part, decorative + functional).
3. **Cursive "Heck" sign letter** split into pieces with joining features that keep cursive continuity (text, multi-part).
4. **Mini-scanning riser** that sits on the turntable's center cross and lifts minis so the camera sees under the base (parametric, simple).
5. **Box with sliding lid**, 60×40×25 mm interior (baseline sanity).

Score each on: renders · passes gates · prints without failure · fits on print 1 or 2 · rounds used · cost.
