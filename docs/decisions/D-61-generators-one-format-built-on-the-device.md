# D-61 · Generators: one parametric format, built on the device by one shared core

**Status:** Proposed (2026-12-12; questions answered 2026-12-13; [h3ckman/forge#90](https://github.com/h3ckman/forge/issues/90)) · **Updated:** 2026-12-13

**Why:** Alex wants models made on the fly from a few settings (text and signs, boxes, lithophanes, flat image prints and more) that work the same in every Thingforge app (D-29). Three parameter formats already exist and drift apart: Create's templates (`design/templates/`, geometry written per app), the CSG program the AI writes (`spec/csg-program.schema.json`, D-51), and the Originals' `ShapeRecipe` (forge-ios `CatalogKit`). Customizers elsewhere (MakerWorld, Thingiverse) run OpenSCAD on a server, which doesn't fit "on the device and private by default" (D-24) or a store build (D-38: OpenSCAD is GPL). The plan and research: [`plans/generators.md`](../plans/generators.md), [`research/generators.md`](../research/generators.md).

**Decision (proposed):**
- **In the app they're called Templates** (Alex, 2026-12-12), found in Create; "generator" is the format's name in the code and specs.
- **One format for every parametric model:** a *generator* is settings people see (typed, ranged, with units, defaults, groups, visibility and checks) plus a **recipe**, a CSG program in the `csg-program` format with generator ops added (2D shapes, offset, text, height maps, patterns, splitting for the bed, pegs). Schema: [`spec/generator.schema.json`](../../spec/generator.schema.json) (draft). Create's templates and the Originals' shapes become generators; the AI fills a generator's values (D-51) or writes a recipe; hand edits write the same steps.
- **One geometry core, everywhere:** a portable library (working name GeneratorKit, MPL-2.0, D-23) evaluates recipes with Manifold (Apache-2.0), shapes text from bundled fonts, turns photos into height maps and colour regions, checks printability, and writes the mesh. It's written once and linked into iOS, Android and the web (WebAssembly), so the same values give the same mesh; a conformance set in `spec/examples/` proves it on each platform. Written in **Rust** (Alex, 2026-12-12, following D-55); a spike settles how to bind Manifold (its C API or the pure-Rust port).
- **On the device, no network:** generators run entirely on the device (D-24). OpenSCAD on the hub stays an opt-in for `.scad` files and free-form designs (D-09), never needed by a generator.
- **Generator definitions are data** in forge `design/generators/` (CC BY 4.0), versioned; a version bump means the same values give a different mesh. Nothing is downloaded or executed.
- **Every made model records how it was made:** the generator, its version, the values, the hashes of photos and fonts used, and the core's version, in the project beside the model (`generator.json`, like `mesh-recipe.json`), so it reopens with its settings and rebuilds the same (D-12, D-42).
- **Fonts are bundled, licensed for embedding and sale** (SIL OFL 1.1 or Apache-2.0, D-23, D-38), the same files on every platform; the device's own fonts are offered too and rebuild only where that font exists; no importing font files yet.
- **Simple first** (decided 2026-12-13, Alex delegated): after wave 1 (Create's Templates screens and the core), wave 2 is Fit test, Text (name plate and keychain), Box, Gridfinity bin and Mini bases, each with core settings only; Lithophane and Image print are wave 3; filament painting and the rest wait until those have shipped and been printed. Building starts after the navigation checkpoint and TestFlight.
- **What someone makes in the Templates editor is theirs;** every Original as listed, presets included, stays CC BY-NC-SA (Alex, 2026-12-12; D-23).

**Alternatives:**
- **Geometry written per platform** (today's template approach): native and quick to start, but three implementations drift and the same values stop giving the same model.
- **OpenSCAD everywhere** (native or WebAssembly): reads the huge `.scad` library, but GPL-2.0 blocks the store build and MPL packages, it's slow on a phone, and it needs a code interpreter the format avoids.
- **Server-side generation** (MakerWorld's model): no device work, but against D-24 and it needs hosting.

**Consequences:** `design/templates/` (format 1) and `ShapeRecipe` migrate to generators; `ai/create.fill-template.json` reads the generator list; csg-program gains format 2 with the generator ops; the core joins the app's combined Rust library (D-55) if the spike picks Rust; Android and the web get every generator the day they get the core.
