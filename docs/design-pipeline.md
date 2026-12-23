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
| **P4 Image-to-3D** (in 1.0, on the device) | Decorative or organic shapes (figurines, minis, ornaments) | One photo → an on-device model behind one seam (TripoSR first; Core ML on iOS and LiteRT on Android run the image model, Sampo3D does the rest; [plan](plans/photo-to-3d.md), [the seam](#the-seam), [how it works](#how-photo-to-3d-works)) → repair → scale; opt-in TRELLIS.2 (self-hosted GPU) or Meshy/Tripo API later | STL (not dimensionally exact) |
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
- **In 1.0, on the device (Alex, 2026-12-22; D-51):** rough results allowed and labeled honestly; the last making track after the UI overhaul. Backends sit behind one seam (photo in, mesh out); the backend is chosen (Alex, 2026-12-22): TripoSR first, converted by us from its official weights, with each platform running its image reader and transformer on its own accelerator and Sampo3D doing everything after ([the seam](#the-seam), Alex, 2026-12-23), and TripoSG next on M-series iPads. The plan: [`plans/photo-to-3d.md`](plans/photo-to-3d.md) ([h3ckman/forge#336](https://github.com/h3ckman/forge/issues/336)); order: [`plans/making-after-the-overhaul.md`](plans/making-after-the-overhaul.md), question 6.
- **Opt-in routes, later:**
  - **TRELLIS.2** (MIT) needs a CUDA GPU (not the Pi): a desktop GPU or an Azure GPU VM on demand. Hosted: **Meshy** or **Tripo** APIs. **Hunyuan3D** has a regional license restriction (EU/UK/South Korea).
- Post-process: watertight repair → scale to the requested height → flatten base → optional hollow + drain hole. Fine details may not survive a 0.4 mm nozzle at mini scale; flag it and suggest 0.12 mm layers.

### How photo to 3D works
**In short:** a photo of one object goes in, and a rough 3D mesh comes out in one pass of a neural network: under half a second on a data-center GPU (an A100), and still unmeasured on any phone. The model sees only one side, so it guesses the rest, and its mesh still has to be repaired and scaled before it can print. The worked example here is TripoSR (MIT, 2024), our first backend. Its numbers are from [`research/photo-to-3d.md`](research/photo-to-3d.md), §1 and §3.

**The pipeline.** TripoSR turns one photo into a mesh in a fixed order, each stage feeding the next. "Where it runs" follows [the seam](#the-seam) and the plan ([`plans/photo-to-3d.md`](plans/photo-to-3d.md)): stages 1–2 on each platform's own runtime, everything after in Sampo3D.

| Stage, in plain words | What it does | In TripoSR | Where it runs in our plan | Size or cost |
|---|---|---|---|---|
| 0. Prepare the photo | Cuts the object out of its background, centers it, and shrinks it to 512×512 on gray, the way the model was trained | Object filling 0.85 of the frame on 0.5 gray; no camera given, the model guesses it | Apple's Vision foreground mask, in the app | Built into iOS 17+; no download |
| 1. Read the image | An image reader (an encoder) turns the photo into features: lists of numbers that say what each patch of the picture shows | DINO ViT-B/16: 12 layers, 768 channels (weights Apache-2.0) | Each platform's own runtime: Core ML on iOS (Neural Engine, else GPU); LiteRT on Android later (NPU, else GPU or CPU) | The whole model is 1.68 GB at full precision (fp32, ~419M parameters); stages 1–2 as ported to Core ML: 411 MB at int8, 240 MB at int4 |
| 2. Imagine the 3D shape | A transformer, the model's big "brain", turns the features into a triplane, guessing the sides it can't see | 16 layers, 1024 channels; triplane 32×32×3 tokens, upsampled to 64×64 with 40 channels | As stage 1 | (with stage 1) |
| 3. Ask "how solid is it here?" | A tiny decoder reads the triplane at any point and answers how solid the object is there, and its color | A NeRF MLP, width 64 | Sampo3D, as a wgpu compute shader on the GPU, with a CPU reference path | About 0.1 MB, but asked once per grid point |
| 4. Build the surface | Asks stage 3 at every point of a grid, then wraps a skin of triangles where outside turns into inside | Marching cubes over a 256³ grid (16.8 million points) at density 25; always outside the model, in app code | Sampo3D, in Rust | 256³ queries; finer grids cost far more memory |
| 5. Make it printable | Repairs holes, sets the real height, flattens the base | Output is a unit box with vertex colors | Sampo3D, in Rust | Unmeasured |

#### The seam
Photo to 3D is split in two, on purpose ([D-09](decisions/D-09-model-creation.md), update of 2026-12-23; Alex: "make it clear to everybody that is the seam and why it matters"):
- **Each platform runs the image model** (stages 1–2, photo to triplane) on its own accelerator: **Core ML** on iPhone and iPad (the Neural Engine, else the GPU), **LiteRT** on Android (the phone's NPU through Qualcomm's or MediaTek's accelerator, else the GPU or CPU), and the web's own runtime later.
- **Sampo3D, in Rust, does everything after the triplane, the same on every platform:** the decoder on the GPU (with a CPU reference), closed surface extraction, repair, height and a flat base ([h3ckman/sampo-3d#74](https://github.com/h3ckman/sampo-3d/pull/74)).
- **One conversion pipeline** exports each platform's model from the same cut and checks it against the same golden outputs ([h3ckman/forge-ios#408](https://github.com/h3ckman/forge-ios/issues/408)).

**Why it matters:** Android is many vendors, GPUs and drivers. GPU matrix units exist only on the newest Adreno GPUs and run slower when turned on with Mali; wgpu turns off 16-bit math on every Adreno; the fast Android GPU engines are tuned per vendor; and the phone's NPU through LiteRT ran the image reader's model family about 6.6× faster than LiteRT's own GPU path. On a Mac, running the model ourselves in Rust worked and matched PyTorch, but reached a small share of the GPU's peak, and couldn't use the Neural Engine at all. Each platform's own runtime is the fast, maintained path; the part that really is the same everywhere, one small decoder plus the geometry, is shared. The numbers and sources: [research round 7](research/photo-to-3d.md#round-7-2026-12-23-the-rust-spikes-results-and-androids-hardware).

**Stage 0, preparing the photo.** The model was trained on cut-out objects centered on a flat gray background, so the app cuts the object out first. TripoSR's own script uses rembg, whose default model now needs a paid license for commercial use; our plan uses Apple's Vision foreground mask, which works on any kind of object. *What can go wrong:* a bad cut-out (a hand, a table edge) becomes part of the shape, and whether Apple's mask matches what TripoSR was trained on is untested.

**Stage 1, the image reader (an encoder).** An *encoder* turns raw input into *features*: lists of numbers that describe what each part of the image shows. TripoSR reuses Meta's DINO, a vision model trained on many photos, rather than learning to see from scratch. *What can go wrong:* little on its own; it sees only what the photo shows.

**Stage 2, the transformer and the triplane.** A *transformer* is a network that lets every part of its input weigh every other part; here it turns the photo's features into a *triplane*: three flat grids of features, one per pair of axes ([TripoSR paper](https://arxiv.org/abs/2403.02151)). Any point in 3D space can be described by reading the three grids where the point projects onto them. Picture three sheets of graph paper standing at right angles, like the floor and two walls of a room's corner, with the object inside: each square holds a short list of numbers about the object nearby, and to learn about a point you read the three squares it falls on. TripoSR's sheets are 64×64 squares with 40 numbers each, about 1 MB at 16-bit [j: our arithmetic], far smaller than a full 3D grid, which is why the model can make it in one pass. TripoSR builds on LRM, a 2023 design: a transformer of about 500M parameters, trained on about 1M objects, that makes a NeRF from one image in 5 s ([LRM paper](https://arxiv.org/abs/2311.04400)). This is where the model invents the hidden back of the object, from what similar objects in its training looked like. *What can go wrong:* the back comes out over-smoothed; the 64×64 planes are coarse, so fine detail aliases into a grid-like pattern; lighting gets baked into the colors; reflective objects fail.

**Stage 3, the decoder (a NeRF).** A *NeRF* (neural radiance field) is a tiny network that, given a point's triplane features, returns its *density* (how solid it is there) and its color. Asked everywhere, it describes a *density field*: a fog that is thick inside the object and thin outside. In our plan it runs inside Sampo3D as a GPU compute shader, with a CPU reference path for tests and for machines without a usable GPU. *What can go wrong:* loose blobs of density away from the object, called "floaters" (the paper trains against them, so they occur).

**Stage 4, meshing (marching cubes).** A printer needs a surface, not a fog. *Marching cubes* samples the density at every point of a 3D grid (256 per side, 16.8 million points) and, cube by cube, places triangles where the density crosses a threshold (25 in TripoSR). That surface is an *isosurface*: every point on it has the same density. *Surface nets* is a related method; the plan names either one, over a grid padded with empty space so the surface comes out closed. *What can go wrong:* stair-stepping on smooth slopes; a grid too coarse for thin parts; the right threshold differs between solid objects and hair or branches (testers suggest about 5 and 10 or more). Finer grids help less than you'd hope: a 512 grid used about 21 GB of GPU memory in testers' reports.

**Stage 5, from raw mesh to printable.** This matches the post-process bullet above.
- **The triplane is saved with the part,** as its input, so re-meshing at another grid, threshold or height never reruns the model.
- **Repair.** A community census of 97 TripoSR outputs found none *watertight* and 14.4% *non-manifold* (defined below). Sampo3D's repair today welds near-duplicate vertices (0.001 mm), drops pieces under 1% of the largest, orients the faces consistently, fills holes ("watertight when the holes are simple loops") and can reduce the triangle count. It has no surface extraction yet: stage 4 is new work in the plan.
- **Scale.** The mesh comes out in a unit box, not millimeters, because the camera and the object's size are guessed; the person gives the height.
- **A flat base,** in Z-up millimeters, as every mesh inside Thingforge (D-15).
- **Optional hollowing** with a drain hole, to save material on big pieces.
- **Vertex colors** come with the mesh; a single-color print ignores them.

**Why results look the way they do.**
- **The back is guessed,** from one view, so it comes out over-smoothed and plausible rather than true.
- **Thin parts and fine edges suffer** from the 64×64 triplane and the 256³ grid. At 100 mm tall, one grid step is 100 / 256 ≈ 0.39 mm, about one 0.4 mm nozzle width [j: our arithmetic]: detail smaller than that can't survive.
- **One photo is ambiguous:** a flat picture of a mug can't say how deep it is, or what the handle does behind it.
- **The scale is unknown,** so every size comes from the person.

**How other kinds of model differ.** Speeds are each source's own hardware; licenses are summarized, with the detail in the linked research.

| Family | How it works | Examples | Speed and size | License fit |
|---|---|---|---|---|
| Feed-forward reconstruction | One pass from photo to a 3D field or mesh, as above | TripoSR, Stable Fast 3D, SPAR3D (SPAR3D makes an editable point cloud first) | Under 1 s on a data-center GPU; 1.7–7.3 GB of weights at full precision | TripoSR fits (MIT); Stable Fast 3D and SPAR3D are revenue-capped ([§5](research/photo-to-3d.md#5-the-class-fast-single-image-models-side-by-side)) |
| Generative 3D models | Refine a 3D shape over many steps with a diffusion or flow model, guided by the photo (TripoSG runs 50 steps) | TRELLIS.2, Hunyuan3D, TripoSG | TRELLIS.2: 560.9 s on a 24 GB M5 Mac; 0.6–4B parameters across the three | TRELLIS.2 and TripoSG are MIT, with non-commercial parts to replace; Hunyuan3D excludes the EU, UK and South Korea ([§5](research/photo-to-3d.md#5-the-class-fast-single-image-models-side-by-side), [U4](research/ai-models.md#u4-image-or-text-to-3d-organic-and-decorative-parts)) |
| Multi-view first | Draws several views of the object, then reconstructs a mesh from them | InstantMesh | 32.4 s on an H100; about 3 GB | Apache-2.0, but its pipeline pulls a non-commercial rasterizer ([§5](research/photo-to-3d.md#5-the-class-fast-single-image-models-side-by-side)) |
| Gaussian splats | Makes a cloud of soft colored blobs, not a surface; it needs a meshing step before it can print | Idol, TripoSplat | Idol: 6.7 s on an H100, 158 s and 5.42 GiB on an Android phone; TripoSplat's iPhone port was found infeasible | Idol is Apache-2.0 with DINOv3's banned uses ([§5](research/photo-to-3d.md#5-the-class-fast-single-image-models-side-by-side), [U4](research/ai-models.md#u4-image-or-text-to-3d-organic-and-decorative-parts)) |
| Text to 3D | Usually text → image → one of the above; TRELLIS-text's authors suggest exactly that, since their text model is "less creative and detailed" | TRELLIS-text | One iPhone report: shape only, 50–57 s, 562–703 MB | MIT ([U4](research/ai-models.md#u4-image-or-text-to-3d-organic-and-decorative-parts)) |

**Terms.**

| Term | Means |
|---|---|
| Inference | Running a trained model on new input, as opposed to training it |
| Quantization (int8, int4) | Storing each weight in 8 or 4 bits instead of 32: smaller and faster, at some cost in quality (int4 loses TripoSR's thin parts) |
| Core ML, Neural Engine | Apple's framework for running models on the device, and the chip block in iPhones, iPads and Macs built for it; Core ML spreads work across it, the GPU and the CPU |
| Features, encoder, transformer, triplane, NeRF, density field, marching cubes, surface nets, isosurface | Defined in the stages above |
| Watertight | The surface is closed, with no holes, so it has a clear inside and outside |
| Manifold | Every edge joins exactly two faces; a non-manifold mesh has edges shared by three or more, or faces that touch at a single point |

**Sources:** TripoSR's numbers, the repair facts and the families' figures are in [`research/photo-to-3d.md`](research/photo-to-3d.md); TRELLIS-text's and TripoSplat's iPhone facts, and the wider model landscape, are in [`research/ai-models.md`](research/ai-models.md), U4; the triplane's three planes are from the [TripoSR paper](https://arxiv.org/abs/2403.02151) and LRM's figures from the [LRM paper](https://arxiv.org/abs/2311.04400); where each stage runs is in [`plans/photo-to-3d.md`](plans/photo-to-3d.md); the 0.39 mm and the triplane's 1 MB are our arithmetic.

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
