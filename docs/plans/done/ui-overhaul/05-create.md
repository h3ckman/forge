# 05 · Create, rebuilt

**Status:** Done, superseded (2026-12-21) · **Part of:** [the UI overhaul](../../ui-overhaul/README.md) · **Size:** XL · **Updated:** 2026-12-21

**Outcome:** Phase 2 (P2.3) and the Generators plan did the work: Create's home with the camera as headliner, the camera as a cover, the scan, Describe, and the Generators shelf and editor (h3ckman/forge-ios#379, #382); Make a Part on the core is [Phase 3](../../ui-overhaul/phase-3.md)'s step 2. Left for after the overhaul: reading a caliper's display, the credit-card scale, Check Fit in AR ([h3ckman/forge-ios#393](https://github.com/h3ckman/forge-ios/issues/393)).

**Goal:** Every way into Create ends in a **3D preview of a real, printable part**, made on the device, within one screen of starting. Inputs combine into one draft, and every input visibly does something.

## Today (audit, 2026-12-14)
- **How we got here:**
  - **#37:** five modes (Measure, Scan, Describe, Hybrid, Custom), each with a guide card over the camera ("Next: Hole diameter · aim at one end and tap +"). That card is the overlay Alex misses.
  - **#72:** it moved into the panel.
  - **#162:** removed it, and Create became Part · Scan.
  - **#190:** made Create camera first again.
  - **#228:** added *Make It*.
- **One view, no structure:** `CreateView.swift` is 1,186 lines with 30 `@State`. It holds both pages, every overlay and every action. A mode is `CaptureGoal { part, scan }` plus about 39 hand-written branches. There's no tool or overlay registry, which is how #162 caused #175.
- **The same input in four places:** the camera's describe bar, the typing page's field, the panel's "What is it?" and the Questions chat.
- **Inputs that do nothing:**
  - Part photos are never used.
  - The AI's picked template is dropped, and its values don't match PartMaker's labels.
  - AI "Lead" changes one line.
  - The Mac request has no reader, and the helper doesn't exist.
- **What *Make It* can build:** four hand-written shapes, saved to STL with an ad-hoc `.part.json` (a fifth parameter format).
  - There's no preview and no "change a size and remake".
  - It can use a reading the screen calls "too uncertain".
- **D-61's shared geometry core hasn't started.** Manifold isn't in the app; it's used only in a Python build script.
- **What's solid:**
  - CaptureKit's engine split and its fakes;
  - honest LiDAR tolerances;
  - the object box with *Use*;
  - lenses, macro and Camera Control;
  - the fused-measurement model;
  - the scan pipeline: the coverage ring, `.reduced` built **on the device**, MeshKit repair, a replayable recipe;
  - the camera's look, which Alex likes.

## The new shape
```
Create (tab) ─ Create home
   ├─ "Describe what you need…"  (text or voice, with an optional photo) ─► suggestions ─► Generator page
   ├─ Measure    (camera: box, points, calipers, photos) ───────────────────────────────► Generator page
   ├─ Scan       (Object Capture walk-around) ─► review ─► Build Model ─► Make printable ─► Model page
   ├─ Generators (gallery: spacer, box with lid, hook, bracket, knob, Gridfinity bin…) ─► Generator page
   ├─ Recent: drafts and parts you made (resume anywhere)
   └─ toolbar: camera (straight into Measure) · Create settings
```
- **Create home** is a calm page:
  - the describe field;
  - **four big tiles**: Measure, Scan, Generators, Describe (domain icons, Ember);
  - *Recent*;
  - a row of popular generators.

  A setting, **Open Create on: Home · Camera**, keeps camera-first for people who want it (decision 3). The camera is one press away from anywhere: Camera Control, the Action button and a Lock Screen control (the LockedCameraCapture extension).
- **The generator page is where every part lands:**
  - **Top:** a live 3D preview (sampo-3d, studio or plate scene) that rebuilds as values change, in under 100 ms for simple generators.
  - **Below,** grouped settings: Size, Fit (clearances and tolerances, with presets such as "M3 screw" and "snug / loose"), and Details.
  - **Each size field:**
    - shows where its value came from (LiDAR ±, calipers, typed, AI);
    - has a **measure** button that opens the camera aimed at *that* field, returning the value ("Measuring: inside width"). This brings back the old guided "Next: X" behaviour.
  - **Notes:** free text that the AI uses to refine ("walls a bit thicker", "fits a 25 mm rail"). This is how text fits everywhere, as an extra input rather than a fourth place to type the same thing.
  - **Actions:**
    - **Save to Library:** a project, v1, with the generator's settings stored as a run (`spec/generator-run.schema.json`) so it can be opened and edited later;
    - **Print…**;
    - **Check fit in AR:** the part at 1:1 next to the real thing.
- **The draft:** a single `CreateDraft` holds everything gathered (measurements, photos, notes, scan photos, the chosen generator).
  - A tray at the bottom of the camera and the generator page shows it ("3 sizes · 4 photos · Box with lid").
  - Drafts save automatically to app storage (no more temporary folders that vanish), show in Recent, and become a project when saved.

## Measure (the camera)
- **One camera, with tools from a registry** (`CameraTool`: overlays, controls each side of the shutter, hints, and what it adds to the draft). The tools:
  - **Box:** the object box and *Use*.
  - **Points:** two-point LiDAR.
  - **Calipers:** point at a digital caliper and read its display with VisionKit's live text. This is exact, and it fixes LiDAR being useless under about 25 mm.
  - **Photo:** reference photos, which feed the AI (Foundation Models takes images from iOS 27) and are kept in the project.
- **Feedback** (03's rule): *Use* flies the values into the tray as chips, with a haptic and a `Notice` with undo ("Added width 117 mm · depth 80 mm (rough, ±17)").
  - A rough reading is marked, and **never used for a fit** without asking.
  - The coaching line is always visible, and says the next step in words.
- **Honest accuracy:** LiDAR tells you "about how big". For a part that must fit, the page suggests calipers (or the caliper tool).
  - On phones without LiDAR: put a credit card in the frame for scale (ID-1, 85.60 × 53.98 mm).
- **Keep:** the glass capsule, two tools each side of the shutter, swipe between tools, the landscape column, lenses and macro, Camera Control, and the flash and haptic per photo.

## Scan
- **Capture:** guided capture with Apple's `ObjectCaptureView`, which brings its own coaching. It has a flip pass, and an area mode for things you can't walk around.
- **Build on the device:**
  - `PhotogrammetrySession` at `.reduced` (the only detail level iOS offers: under 50k triangles, about 1–2 mm faces on a 10 cm object).
  - Run it in a `BGContinuedProcessingTask`, with system progress and the Live Activity. Use the GPU where iOS offers it (M-series iPads).
  - Until backgrounding is proven, say "keep Thingforge open".
- **Make printable** (a step with a preview):
  - convert to millimetres with Z up;
  - check the scale with one caliper reading;
  - make it watertight (MeshKit, plus Manifold's `LevelSet` remesh from the geometry core in sampo-3d);
  - cut a flat base on the table plane (`TrimByPlane`);
  - simplify;
  - check.

  Then **Save to Library** or **Print…**. Call the result a **shape scan**, so nobody expects it to fit a 0.4 mm tolerance.
- **More detail later** (`after-polish`): a spike that turns Apple's poses and photos into a 2D Gaussian splat, then depth fusion, then `LevelSet` (MetalSplat MIT, gsplat or Brush Apache-2.0). "Full detail on a Mac" stays hidden until the Mac helper exists. **No dead buttons.**

## Describe
- **Type, speak, or add a photo.** Foundation Models runs on the device by default, with `@Generable` choices: the generator and its settings.
  - It shows 1–3 suggestions with preview thumbnails.
  - Picking one opens its generator page, filled in, with each AI value marked and editable.
- **The AI never blocks:** with AI off, the field searches generators by keyword.
- **The local Qwen model** stays an optional download. Cloud AI stays opt-in (D-24, D-51).

## Geometry on the device (the core in sampo-3d, built first in S2)
- **Manifold in pure Rust** (`h3ckman/manifold-rust`, Apache-2.0) in sampo-3d's geometry core, linked into the app ([D-61](../../../decisions/D-61-generators-one-format-built-on-the-device.md) option A, D-55). Each generator's settings are a JSON Schema manifest (`spec/generator.schema.json`). A validator checks every result is watertight, fits the bed and isn't empty.
- **Which generators come first** is [`generators.md`](../../generators.md)'s (Text first; today's basic shapes aren't rebuilt, Alex, 2026-12-18). The list below is the first proposal.
- **The first 8 generators,** each with tests (watertight, volume, limits) and a studio-rendered thumbnail:
  1. spacer / standoff
  2. round holder / cup
  3. box with a lid
  4. block
  5. hook (rail or wall)
  6. L-bracket
  7. knob
  8. Gridfinity bin
- **Retired:** `PartMaker` and the `.part.json` format.
- **Thingforge Originals in Discover become presets of generators** (*Customize* opens the generator's page), so Discover and Create share one engine.

## Bugs fixed along the way
- Rough readings can no longer reach geometry without being confirmed.
- The AI's generator and its value labels now reach the builder.
- Questions ("Guide me") respects the chosen generator.
- Import leaves Create. It moves to Library and the plate.
- "N more sides" no longer appears in Measure. The Part tip no longer mentions scanning.
- Part photos are used (AI and reference) or not taken.

## Code shape
- **Split `CreateView`** into CreateHome, CameraScreen (driven by tools), GeneratorPage, ScanFlow, DescribeView and DraftStore.
- **`CaptureGoal` is replaced** by the tool registry, and the goal branches go.
- **Each tool has tests** with CaptureKit's fakes and recorded frames.
- **Snapshots:** home, every tool, the generator page, the scan steps. Light and dark, compact and expanded.

## Decisions for Alex
1. Create opens on **Home (recommended)** or Camera. A setting keeps the other.
2. The names **Measure · Scan · Generators · Describe**: decided, *Generator* rather than *Template* (Alex, 2026-12-18, D-61; see [04](../../ui-overhaul/04-words.md)).
3. Drafts live in **Create's Recent only (recommended)**, or also in Library.

## Done when
- [ ] Every path (Describe, Measure, Generators, Scan) ends in a 3D preview with Save and Print.
- [ ] Four parts made on the phone (spacer, box with a lid, hook, holder) slice and print.
- [ ] Each input shows visible and haptic feedback within a second. No input is silently ignored.
- [ ] Drafts survive quitting. A saved part reopens on its generator page with its settings.
- [ ] A scan builds on the device and is printable (watertight, flat base, right scale).
- [ ] `CreateView` is gone, and the tool registry has tests.
