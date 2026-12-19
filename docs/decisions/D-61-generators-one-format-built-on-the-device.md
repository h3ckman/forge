# D-61 · Generators: code in one geometry core, settings as data

**Status:** Decided (Alex, 2026-12-18), option A; first proposed 2026-12-12 ([h3ckman/forge#90](https://github.com/h3ckman/forge/issues/90)); amended for SCAD (Alex, 2026-12-19, D-69) · **Updated:** 2026-12-19

**Why:** Alex wants models made on the fly from a few settings (text and signs, boxes, lithophanes, flat image prints and more) that work the same in every Thingforge app (D-29). Five settings formats, four mesh types and three geometry engines already drift apart: Create's templates (`design/templates/`), the draft generator format with its own expression language and JSON recipe, the Originals' `ShapeRecipe` and PartMaker's shapes (forge-ios), and the CSG program the AI writes (D-51). Customizers elsewhere (MakerWorld, Thingiverse) run OpenSCAD on a server, which doesn't fit "on the device and private by default" (D-24) or a store build (D-38: OpenSCAD is GPL). The plan: [`plans/generators.md`](../plans/generators.md); the research: [`research/generators.md`](../research/generators.md).

**Decision:**
- **In the app they're called Generators** (Alex, 2026-12-18; replaces "Templates"), on Create's home. *Make It* stays a button label, and Make a Part becomes a generator.
- **A generator is code plus a settings manifest.** Each generator is a Rust function in one geometry core; its settings are data: a manifest whose settings are a **JSON Schema** (2020-12) object, generated from the code and committed ([`spec/generator.schema.json`](../../spec/generator.schema.json), format 2, the settings standard). A generator's values are one plain JSON object, used by the form, the AI, presets, saved runs, Discover's Originals and Shortcuts. **No JSON recipe and no expression language:** cross-setting checks are code, and visibility is a JSON Schema fragment.
- **One geometry core, in sampo-3d** (D-55 amended): Manifold in pure Rust from our fork `h3ckman/manifold-rust` (Apache-2.0), behind our own `sampo3d-geometry` API; Manifold's C API only as a fallback, with Alex's word. It's written once and linked into iOS, Android and the web (WebAssembly). Its geometry sits behind a **kernel trait**, which leaves room for a B-rep kernel later.
- **The same part on every platform, by tolerance:** the same values give a volume within 0.1%, bounds within 1 µm, the same piece count and a Hausdorff distance under 1 µm, on iOS, Linux and WebAssembly. Byte-identical meshes are dropped. Round shapes are 96-segment polygons unless a manifest says otherwise. Conformance vectors in [`spec/examples/generator-vectors/`](../../spec/examples/generator-vectors/README.md) prove it on each platform's CI.
- **Definitions are code, MPL-2.0** like the rest of the core, compiled in: nothing is downloaded or executed (App Review §2.5.2). forge keeps the standard (`generator.schema.json`, `generator-run.schema.json`) and the conformance vectors, not definitions; there's no `design/generators/`, and `design/templates/` is frozen until it's deleted at G5.
- **The `csg-program` stays the AI's free-form format** (D-51), for parts no generator covers; format 2 takes OpenSCAD's op names and limits, and the core evaluates it (G7).
- **On the device, no network:** generators run entirely on the device (D-24). OpenSCAD on the hub stays an opt-in for `.scad` files and free-form designs (D-09), never needed by a generator.
- **Every made model records how it was made:** the generator, its version and its manifest's SHA-256, the core's version, every value, inputs and fonts by SHA-256, and the outputs with their hash, volume and bounds, in `generator.json` beside the model (like `mesh-recipe.json`, D-12) and in its 3MF's metadata (D-42), so it reopens with its settings and rebuilds the same ([`spec/generator-run.schema.json`](../../spec/generator-run.schema.json)).
- **Fonts are bundled, licensed for embedding and sale** (SIL OFL 1.1 or Apache-2.0, D-23, D-38), the same files on every platform; the device's own fonts are offered too and rebuild only where that font exists; no importing font files yet.
- **What someone makes in the Generators editor is theirs;** every Original as listed, presets included, stays CC BY-NC-SA (Alex, 2026-12-12; D-23). Originals become presets of generators, not code.
- **Order** (Alex, 2026-12-18): decisions, the core, parity with today's parts (PartMaker and `ShapeMesh` retired), then Generators in the app. After that, proposed: Text first; the order after parity is still Alex's (the plan's G0–G8).

**Alternatives:**
- **B. A JSON recipe the core interprets** (the earlier draft): definitions as data, but it needs an expression language, a recipe evaluator and a second way to write geometry, and text, lithophanes and splitting fit it badly.
- **Geometry written per platform** (PartMaker's way): native and quick to start, but implementations drift and the same values stop giving the same model.
- **OpenSCAD everywhere** (native or WebAssembly): reads the huge `.scad` library, but GPL-2.0 blocks the store build and MPL packages, it's slow on a phone, and it needs a code interpreter.
- **Server-side generation** (MakerWorld's model): against D-24, and it needs hosting.

**Consequences:** PartMaker, `ShapeRecipe`'s mesh code and the planned DesignKit go; `design/templates/` (format 1) is replaced by manifests and deleted at G5; `ai/create.fill-template` becomes `ai/create.fill-generator`, reading manifests; MeshKit's repair moves into the core at G7; the core joins the app's one combined Rust library (D-55, G8); Android and the web get every generator the day they get the core.

**Update (2026-12-19): SCAD** ([D-69](D-69-our-own-scad-engine.md); plan [scad-engine](../plans/scad-engine.md)).
- **SCAD generators are a second kind:** a `.scad` with a Customizer, shown in the same form, filled by the same AI step, with presets and provenance. Shipped generators stay Rust code.
- **"Nothing is downloaded or executed" now covers shipped generators only.** SCAD from people, the AI and downloaded libraries runs in the SCAD engine's sandbox, with limits and no I/O.
- **The settings standard grows:**
  - For manifests from SCAD (`x-source: scad`): number-valued enums, fixed-length number lists, strings up to 1,000 characters, and more than 48 settings.
  - For every manifest: `x-fit`, a fitting feature's fit type (press, snug, slide or loose), and `x-measure`, a size bound to a measurement.
  - Under Alex's ruling of 2026-12-18, printing error is the slicer's calibration's to correct, so `printer.fit_clearance` leaves the context.
- **`csg-program` format 2 is frozen:** it compiles into the CSG tree it shares with SCAD (G7's `CoreKernel`). Its future is decided after the AI's SCAD evals.
- **The order:** G5 is paused. SCAD goes ahead of it, as a second track under the generators manager, after G2 (Text) and G3. Which G5 generators still need Rust is decided afterwards.

**Update (2026-12-19):** ViewportKit renamed sampo-3d (Sampo3D).
