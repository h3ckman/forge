# Plan: generators, models made on the device from a few settings ([h3ckman/forge#90](https://github.com/h3ckman/forge/issues/90))

**Status:** In progress: G0, G1, G2, G4, G7 (its mesh tools) and G8 done; G3 in part (the UI overhaul's [Phase 3](done/ui-overhaul/phase-3.md), step 2, 2026-12-21 to 2026-12-22); no new generators before the overhaul's switch-on, then Alex's order of 2026-12-21 ([`making-after-the-overhaul.md`](making-after-the-overhaul.md)) · **Updated:** 2026-12-22

**Goal:** type a name, pick a font and get a keychain; enter a drawer's size and get Gridfinity bins that fit; pick a photo and get a lithophane: models made on the device from a few settings, checked for printing, ready for the plate. Every generator is code in one geometry core with its settings as data (D-61), so iOS, Android and the web make the same part from the same values.

Decision: [D-61](../decisions/D-61-generators-one-format-built-on-the-device.md) (and [D-55](../decisions/D-55-repo-lines-and-rust.md), sampo-3d's widened job). Research and sources: [`research/generators.md`](../research/generators.md). The settings standard: [`spec/generator.schema.json`](../../spec/generator.schema.json), with [examples](../../spec/examples/generator/); saved values: [`spec/generator-run.schema.json`](../../spec/generator-run.schema.json); conformance vectors: [`spec/examples/generator-vectors/`](../../spec/examples/generator-vectors/README.md).

## In short
1. **One core, settings as data** (option A, Alex, 2026-12-18). Each generator is a Rust function in sampo-3d's geometry core, on Manifold in pure Rust from our fork; its settings are a manifest whose `settings` is a JSON Schema, generated from the code. No recipe and no expression language.
2. **One settings standard, one values object** (§8.2): the form, the AI, presets, saved runs, Discover's Originals and Shortcuts all use the same values, checked against the same schema.
3. **One home for 3D:** sampo-3d reads, makes, fixes and shows 3D (D-55 amended). PartMaker, `ShapeMesh`, the planned DesignKit and, at G7, MeshKit go; there's one mesh type, `ViewportMesh`, at the Swift boundary.
4. **Called Generators in the app** (Alex, 2026-12-18; replaces "Templates"), on Create's home; *Make It* stays a button label and Make a Part becomes a generator.
5. **Build order without a spike** (*Steps*, below; fallbacks in §8.6): G0 decisions → G1 core → G2 parity with today's parts → G3 Generators in the app → G4 Text → G5 the simple wave → G6 pictures (Lithophane, Image Print, and Raised Photo: [`making-after-the-overhaul.md`](making-after-the-overhaul.md#questions-for-alex), question 7) → G7 mesh repair and free-form → G8 one Rust library. One PR per repo.
6. **Every made model remembers its settings** (`generator.json` beside it, like the scan's `mesh-recipe.json`, D-12), reopens editable, and rebuilds the same part, within tolerance.

## 1. What exists today: five formats, four mesh types, three engines
| Piece | Where | What it does | Fate |
|---|---|---|---|
| `PartMaker` | forge-ios `App/Sources/Create/PartMaker.swift` | Spacer, round holder, box with lid, block, lofted by hand in Swift; can't cut a hole through a side | **Retired** once its four shapes are generators (G2) |
| `ShapeRecipe` / `ShapeMesh` | forge-ios `Packages/CatalogKit` | The Originals' seven simple shapes (box, cylinder, tube, hex prism, cone, pyramid), with their own parameter format and mesh builder | **Retired** (G2): one Basic Shape generator; the seven shape Originals become its presets, and the 15 prebuilt Originals stay downloads until a generator makes one (Alex, 2026-12-21) |
| Create templates, format 1 | forge [`design/templates/`](../../design/templates/README.md) (seven: box with lid, wall hook, L bracket, round spacer, cable clip, round holder, knob) | Parameters only, no geometry | **Frozen**; replaced by manifests (G2–G5) and deleted at G5 |
| `generator.schema.json` draft | forge `spec/` | Settings, an expression language and a JSON recipe | **Rewritten** as the settings standard, format 2 (G0); the recipe went |
| `csg-program`, `CSGChecker`, `GeometryKernel`, `BoundsKernel` | forge `spec/`, forge-ios `Packages/ForgeAI` | The AI's part format, evaluated only as bounding boxes | **Kept** as the AI's free-form format, format 2 (G0); the core becomes its real `GeometryKernel` (G7) |
| `MeshKit` | forge-ios `Packages/MeshKit` (Swift, MPL) | Scan to printable: repair, plane cut, scale, decimate, STL and 3MF, `MeshRecipe` | **Moves into the core** after parity (G7); its STL and 3MF writers go to Sampo3DFormats (Alex, 2026-12-21) |
| sampo-3d | its own repo (MPL): Swift camera and gestures, Rust readers and the wgpu renderer | Shows 3D | **Becomes the 3D home** (§8.1) |
| `ModelViewer` | forge-ios `Packages/ModelViewer` (AGPL) | The plate editor | **Stays** the app's plate editor |
| `DesignKit` | forge-ios `Packages/README.md`, planned | Templates on Manifold | **Dropped**: the core and its Swift product take its place |

## 2. What people use, and where it falls short on a phone
Details and sources: [`research/generators.md`](../research/generators.md).
- **MakerWorld's Parametric Model Maker** is the reference: customize a model from its page, OpenSCAD (and Fusion 360) on Bambu's servers, ~1,800 font families. But it's desktop-web, server-rendered with 3–10 s timeouts and outages, limited to the libraries Bambu installed, Bambu-centered, and not confirmed in the Handy app. MakerLab's one-off tools (Make My Sign, Image to Keychain, Make My Lithophane, Chroma Canvas) are the best single-purpose generators and assume an AMS. **Thingiverse's Customizer** has been unreliable for years; **Printables has none.**
- **Popular:** small, quick, useful prints: name keychains and signs, Gridfinity, boxes, cable organizers, funnels; lithophanes and HueForge-style pictures are their own big categories. **On a phone today:** single-purpose lithophane apps, Bambu Handy for Bambu printers, CAD and sculpting apps. **Nobody makes these models on the device and hands them straight to a slicer for any printer.** That's Thingforge's gap: offline, no account, no timeout, sliced and printed in the same app, with the settings kept.

## 3. One idea: templates, Originals and Make a Part are the same thing
A **generator** = **settings** (what people see and the AI fills, a JSON Schema) + **code** in the core that checks them and builds the parts (findings and named meshes, pure functions of the values and the printer's context) + **outputs** + **printing advice**. A Create template becomes a generator for a functional part; an **Original** can be a generator preset with a picture and a license, shown in Discover; a **saved model** is a generator run (id, version, values); Make a Part fills a generator from the camera's measurements. AI-designed parts no generator covers stay `csg-program`s (D-51), evaluated by the same core. In the app they're all **Generators**.

## 4. The catalog
Ranked by value (how much makers print it, how well it fits Thingforge and Alex) against effort (the core ops it needs on top of the basics). Effort **S** = only what the core has after G2; **M** = one new op; **L** = several or hard ones. Clearances come from the printer's `fit_clearance` (default 0.2 mm).

### G1–G3: the core, parity, and Generators in the app
No new generators: the core (G1), today's parts rebuilt on it (G2: Spacer, Round Holder, Box with Lid, Block and Basic Shape, so PartMaker and `ShapeMesh` go), and the screens (G3: the Generators shelf, the generator editor, presets, *Save* with `generator.json`, reopen, *Print…* to the plate, AI fill, Discover's *Customize*). Steps and checks: §8.

### G4 and after: the generators
**Decided 2026-12-13 (Alex delegated): nothing overly complex for now.** The *When* column says which step brings each (§8; the order after parity is Alex's of 2026-12-21, below), and **each first version has only its core settings: no advanced options in v1** (the settings below are the full set over time). Effort: **S** = what the core has after G2; **M** = one new op; **L** = several or hard ones. Clearances come from the printer's `fit_clearance` (default 0.2 mm).
| When | Generator | Settings (main) | Printability rules | Value | Effort |
|---|---|---|---|---|---|
| G4 | **Text**: v1 name plate and keychain; letters, wall signs, stencil, Braille and multi-color later (§5) | Text, font, size, style, base, joints, colors | Stroke ≥0.8 mm (warn), ≥1.5 mm for letters under 10 mm; raised ≥0.6 mm; fits the bed or splits; pegs only where the stroke fits them | Highest (Alex's ask; MakerWorld's top type) | M: text2d, offset, explode, pegs |
| G5 | **Box** (grows from `box-with-lid`) | Inside W×D×H or outside; wall; floor; corner radius; lid (none, lift-off with lip, sliding, snap, magnetic); dividers rows × columns; label recess with text; stackable | Wall ≥1.2 mm (3 perimeters), default 1.6; floor ≥1.2; lid clearance = fit_clearance; sliding grooves 45° so no supports; 0.4 mm bottom chamfer (elephant's foot) | High | S |
| G5 | **Gridfinity**: v1 the bin; baseplate later | Bin: units X × Y, height units (7 mm), dividers, scoop, label tab, magnet holes 6×2, screw holes, stacking lip, half-grid. Baseplate: units or *fit to a drawer* (W × D in mm, centered padding), magnets, weighted, split into pieces | Spec numbers (42 mm grid, 41.5 mm bins, 4.75 mm base profile, 6.5×2.4 magnet holes); baseplates ≤5×5 per piece on a 235 mm bed, joined by printed clips or filament pegs | High (MIT standard, huge following) | M: profile sweep, repeat |
| G5 | **Mini bases** (tabletop) | Size by creature (D&D's 5-foot square = 1 inch: Tiny 20 mm, Small and Medium 25 mm, Large 50, Huge 75, Gargantuan 100) or wargame sizes (25, 28.5, 32, 40, 50, 60 mm); round, oval, square, hex; thickness 3 mm; bevel; magnet pocket sized to the base by default (≤28 mm: 5×2; 32–40: 6×2; 50+: 8×2 or two 6×2; also 3×2, 4×2, 6×3, 8×3, 10×2); name underneath; movement tray n × m | Pocket = magnet + 0.15 mm; ≥0.6 mm floor under it; bevel ≤45° | High for Alex (D&D minis), quick | S |
| G6 | **Lithophane** (flat, curved, cylinder, night-light panel: §6) | Photo, crop, contrast, negative, size, thickest/thinnest, frame, feet or hanger, shape | Thinnest ≥0.6 (default 0.8), thickest 3.0; ≥0.6 mm between them; printed upright; white PLA; 0.12 mm layers; 100% infill | High (gift prints; photos are a phone's strength) | M: heightmap |
| G6 | **Image print** (flat, 2–4 colors by layer: §7) | Photo or drawing, colors (2–4), detail, size, layer bands, base, outline, pieces | Islands ≥1 mm² dropped or merged; features ≥0.8 mm; color bands whole layers; fits the bed or splits | High (keychains, coasters, logos) | L: quantise, trace |
| Later | **Coaster** | Shape, size 90–100 mm, thickness, rim, face: text or image print | Rim ≥1.2 mm; flat face down | Medium | S (reuses Text, Image print) |
| Later | **Stencil** (text or image) | As Text or Image print; thickness 0.6–1.2 mm; bridge width | Every enclosed island bridged (auto) or a stencil font; bridges ≥1.2 mm wide | Medium | M: auto-bridge |
| Later | **Braille label** | Text (Grade 1), with or without printed letters, plate, mounting | ADA 703.3.1 dot sizes; domed dots; vertical printing offered (reads better) | Medium; meaningful | S |
| Later | **QR tag** (Wi-Fi, link, contact) | Content, size, two colors, base, hole | Module ≥2 mm (unverified); raised 0.6–1 mm; color swap at the top of the base | Medium (popular on MakerWorld) | S + a QR encoder (permissive) |
| Later | **Cookie cutter / stamp** (from text or an image outline) | Outline offset, wall 0.8–1.2 mm, height 12–15 mm, handle rim; stamp: mirrored, raised | Wall ≥0.8 mm; food-safety note (PLA isn't food-safe without care) | Medium | S once Image print exists |

Mini base sizes: D&D's grid is one inch per 5-foot square, so creatures take 1, 2, 3 or 4 squares; magnet sizes vary by maker, with 5×2 the usual default and 6×2 common from 32 mm up ([first4magnets](https://www.first4magnets.com/warhammer-magnet-size-guide), [Magnet Baron](https://themagnetbaron.com/blogs/magnet-guide/warhammer-40k-base-size-chart), [base set](https://makerworld.com/en/models/247965)).

### Later
No work planned until the simple generators have shipped and been printed (2026-12-13). The long tail: Holder grid (batteries, hex bits, pens, SD cards; generalizes `round-holder`, S) · lithophane lamp, globe, heart, candle holder (M) · vase and plant pot for spiral mode (M) · phone and tablet stand (S) · funnel (S) · pegboard hooks for 1" pegboard, not Multiboard (S) · hinged print-in-place box (no settled clearances, L) · threaded jar and lid (port from threads-scad, CC0, L) · color (CMYK) lithophane, multi-material printers only (L).

**Filament painting (HueForge-style): later, after G6** (decided 2026-12-13). Sized for when it comes: a photo becomes a relief whose height picks how much of each stacked filament shows; light through thin layers mixes the colors. It reuses the lithophane's height map and the image print's color matching, so it comes after both. New work: a filament library with each filament's color and Transmission Distance (Prusa publishes values; a calibration print for others), a light-transmission model that predicts the color at each height, choosing 3–6 swap heights and the filament order, and a believable live preview (the hard part: if the preview lies, the print disappoints). Rough size: ~2,000 lines in the core (Rust) and ~1,500–2,000 in the app (filament picker, swap sliders, preview shader), about two to three weeks of sessions. On the Ender it's 3–6 manual swaps at 0.08 mm layers, which works but needs someone at the printer. Medium-hard: harder than the image print, easier than a slicer feature.

## 5. The text generator in depth
**First version (G4):** the Name plate and Keychain styles with core settings (text, font, size, plate, raised height, ring hole), one color. The rest of this section is the full design for later.

**Styles** (a picker at the top; each sets sensible defaults and shows only its settings):
| Style | What it makes | Typical defaults |
|---|---|---|
| **Keychain** | Letters on a plate that follows their outline, ring tab | Cap height 14 mm, plate 2.4 mm, raised 1.2 mm, border 2.5 mm, hole 4 mm ([example](../../spec/examples/generator/text-keychain.json)) |
| **Name plate** | Text on a shaped plate: rectangle, rounded, pill, oval, circle, banner, follow-the-letters; raised or cut in | Plate 3 mm, raised or cut 1 mm |
| **Desk sign** | A plate on a wedge that stands at 60–75° | Wedge base 40 mm deep |
| **Letters** | Free-standing letters or a joined word, flat on the bed or standing | Height 40–200 mm, thickness 8–20 mm |
| **Wall sign** | Letters (or a plate) for the wall: keyhole slots, standoffs, filament pegs between pieces | Standoffs 10 mm for a shadow; keyhole for a 4 mm screw head |
| **Stencil** | Text cut through a sheet, islands bridged | Sheet 0.8 mm, bridges 1.2 mm |
| **Stamp** | Mirrored raised text on a block with a knob | Raised 2 mm |
| **Braille label** | Dots (with or without letters above), ADA spacing | §5.4 |
| **Label** | Small labels for Gridfinity tabs, boxes and shelves | Fits the Gridfinity tab |

**Settings** (by group; advanced ones collapsed under *More*):
- **Text:** the text (multi-line where the style allows), font (bundled list, §10), size as cap height *or* "fit to width", alignment, line spacing, letter spacing (tracking), kerning on/off, bold-er (an outline offset of +0.1–0.6 mm that thickens thin fonts), outline only (letters as rings).
- **Each letter** (tap a letter in the preview): size, raise or drop from the baseline, rotation, nudge; lets a big initial capital or a playful bounce happen without a separate model. Stored as a list keyed by character index.
- **Joining:** *weld* (letters closer than x mm merge into one piece), *baseline bar* (a bar under non-joining fonts so the word is one piece), *joined script* (shaping with the font's joining forms; overlaps are unioned).
- **Plate:** shape, margin, thickness, corner radius, chamfer, border (raised rim, optional own color), raised or cut-in text and its depth.
- **Mounting:** ring hole (side, diameter), keyhole slots (count, screw head size), standoffs (count, height, diameter, screw hole), magnet pockets (from a list of sizes), adhesive recess, a stand.
- **Pieces:** one piece · per letter · per word · *fit the bed* (auto). Joints between pieces: filament pegs (1.75 mm), printed pins, dovetails, flat (glue).
- **Colors:** one color · two colors by layer (swap at the top of the plate) · three (border, plate, letters) · separate parts for multi-material printers.

**Printability rules:**
- **Thin strokes:** after offsetting, the core tests each glyph by insetting it by half the minimum stroke (0.4 mm, 0.75 mm for small text); parts that vanish are too thin. The preview marks them red and offers *Thicken* (raises bold-er) or a bigger size. Script hairlines (Great Vibes) are the usual case.
- **Raised text** ≥0.6 mm (warning below), **cut-in text** ≥0.6 mm deep and at most plate − 1.2 mm.
- **Overhangs:** letters standing upright have none if the bottom of each letter is flat; letters with descenders standing up get a flat-bottom cut option (cut at the baseline, or print flat).
- **Splitting to fit the bed:** build area from the printer profile (Ender 3 Pro: 235 × 235 mm, used as 225 × 225 for a 5 mm margin; never hard-coded). First try rotating up to 45° (a 225 mm square fits 318 mm on the diagonal); then split per letter; then cut long letters with planes at their narrowest part (the joins of a script word), never through a counter.
- **Filament pegs:** hole 1.95 mm for a fixed peg, 2.1 mm for one that turns (research: 1.95 is a friction fit), overridden by a `filament_peg_hole` the printer has; depth 6 mm each side (peg = 11 mm of filament); placed where the stroke is ≥ hole + 2 × 1.2 mm (≈4.4 mm), at the cut face's inscribed circles; two pegs per joint when the face is ≥12 mm long (stops rotation), one plus glue otherwise. Holes get a 0.3 mm chamfer at the mouth.
- **Standoffs:** ≥6 mm diameter, screw hole = screw + fit_clearance, ≥1.2 mm wall; joined to the letter by a fillet so they don't snap.

### 5.1 Joined cursive and kerning
- **Shaping** with HarfBuzz gives kerning (GPOS), ligatures and joining forms (scripts that change letter shapes by position), and right-to-left text. stb_truetype can't, so it's ruled out (research).
- **Joining:** in a script font the shaped glyphs overlap at the joins; the core unions them into one outline, then *welds* gaps under 0.2 mm (offset +0.1 then −0.1) so tiny slivers don't leave two pieces. The connected-parts count shows in the preview ("1 piece" or "3 pieces: i-dots").
- **Dots and accents:** an i's dot is a separate piece; options: keep (more pieces), join to the stem with a thin bridge, or drop.
- **Big cursive signs** (Alex's "Heck" eval in `design-pipeline.md`): split at the joins' narrowest cross-section, pegs in the cut faces, piece numbers embossed on the back so they assemble in order.

### 5.2 Multi-color by layer, on one nozzle
- Two colors: the plate prints in color A; at the first layer above the plate the printer pauses for color B. The build returns the swap height with its parts (`printing.colorChanges: computed` in the manifest); the plate turns it into a pause in the slicer's custom layer G-code (OrcaSlicer's "Add pause/color change" equivalent, through SlicerKit) and the print screen shows a **swap list**: "Layer 13 (2.4 mm): swap to white".
- **Why the pause command matters:** to swap filament, the G-code has to tell the printer to stop at that layer, park the head and wait. Marlin printers understand `M600` ("change filament"). Klipper has no built-in `M600`; it has `PAUSE` and `RESUME` macros (Fluidd's standard config includes them), and `M600` only works if someone added a macro by that name. A file with `M600` on a Klipper printer without the macro would print straight through with the wrong color. So Thingforge asks the printer what it has (Moonraker lists its macros; D-39 capabilities) and writes `M600` where it exists, otherwise `PAUSE`; with no printer connected it asks once which the printer uses. Nothing for Alex to set up; the setup assistant (D-48) can offer an `M600` macro that parks the head and unloads, with consent. Thingforge never edits `printer.cfg` on its own.
- Swaps land on whole layers: the generator rounds heights to the plate's layer height, and the plate warns if the slicer's layer height doesn't land on them.

### 5.3 Fonts in the text generator
- Bundled fonts appear with the person's own text as the preview (like Apple's font picker, but from Thingforge's set), grouped: Bold · Rounded · Script (joined) · Slab · Stencil · Display · Mono. Scripts show a "joins letters" badge, thin fonts a "needs bigger sizes" one.
- **Preview before choosing** (Alex): the picker shows the person's own text set in each font, and the 3D preview updates as they move through the list, before they commit.
- **The device's own fonts** (Alex: fine to offer) appear in a second section, *On this iPhone/iPad*: the app reads the font file and the same core shapes it, so it behaves like a bundled font. A model made with one records the font's name and hash and rebuilds only where that font exists (other platforms fall back and say so); shipped presets and Originals use bundled fonts only. Apple's SF fonts are left out: their license covers interface mockups, not other uses (to confirm when built).
- **Importing fonts from Files:** not yet (Alex, 2026-12-12).

### 5.4 Braille
- **Grade 1 first** (Alex): every letter spelled out, one cell per letter, plus numbers and punctuation; a table we write. **Grade 2** uses contractions (one cell for "and", "the", "ing"…), about 25% shorter and what experienced readers and ADA signs expect; it needs liblouis (LGPL, awkward in an iOS app) or our own tables, so it's later. Grade 1 output is called a label, not signage.
- Dots: domed (spherical caps), base 1.5 mm, height 0.8 mm (inside ADA's 0.6–0.9), 2.4 mm apart in a cell, 6.6 mm cell to cell, 10 mm line to line (all mid-range of ADA 703.3.1). Printing upright (vertical) reads better than flat (CHI '24); the generator offers both, default upright with a stand.

## 6. Lithophanes
**The guide** (a help page, D-49: `lithophane` in each app's help, forge-ios `App/Resources/Help/`, opened from the generator's ⓘ and from Search):
> A lithophane is a photo made of plastic thickness. Where the picture is dark the panel is thick and blocks light; where it's light the panel is thin and glows. With nothing behind it, it looks like a plain white relief; hold it to a window or put a light behind it and the photo appears. They were carved in porcelain in the 1800s; a 3D printer makes them from any photo.
> **For a good one:** a photo with clear contrast and a simple background; white or natural PLA (colors and silk scatter light); printed standing up, slowly, at 0.12 mm layers, solid (100% infill); a light 2–5 cm behind it. Try a small one first.

**The generator** ([example](../../spec/examples/generator/lithophane.json)):
- **Photo:** pick from Photos (or the camera); crop on the device; grays with contrast and brightness, a live backlit preview (the panel lit from behind, rendered from thickness). Nothing leaves the device.
- **Shapes:** flat (with feet, a hanger, or none), curved (arc of x°, stands by itself), cylinder (lamp, with a base ring for a tea-light or LED puck), night-light panel (sized to a common frame), heart; more later (globe, candle holder).
- **Settings:** width (height follows the crop), thickest 3.0 mm, thinnest 0.8 mm (0.6 possible; our default leans safe for a Bowden printer), detail 0.2 mm per pixel, frame, negative, mirror.
- **Rules:** thinnest ≥0.6 mm (warning below); ≥0.6 mm between thinnest and thickest; the panel fits the bed standing up (height ≤ printer Z − margin); tall thin panels get a brim suggestion.
- **Print advice it hands the plate:** upright (the generator already stands it up), 0.12 mm layers, 100% infill, slow outer walls (~30 mm/s), brim on flat and arc shapes, white PLA. Advice, not locks.
- **Mesh:** a height-map grid (one vertex per pixel, two triangles per cell, flat back, closed sides), not booleans; a 100 × 75 mm panel at 0.2 mm is 500 × 375 = ~375k triangles, fine for the device; simplified in flat areas.

## 7. The flat image print
A picture as a flat color print (keychain, coaster, badge, logo, sticker-like magnet), on one nozzle.
- **Input:** a photo or a drawing (logos, kids' drawings, pixel art) from Photos or the camera; crop; *remove background* (Vision on iOS; Android's equivalent later; both optional since results differ by platform, the mask is saved as an input so the rebuild is the same).
- **Colors:** reduce to 2–4 colors (k-means in CIELab, deterministic seed), each matched to a filament from the person's spools (or picked); the person can merge or recolor regions by tapping them.
- **Shapes from colors:** each color's region is traced into outlines (VTracer-style, MIT, ported or reimplemented), simplified to the detail setting, islands smaller than ~1 mm² dropped or merged into a neighbour, features under 0.8 mm thickened.
- **Two ways to stack:**
  - **Bands by height (one nozzle, default):** color 1 is the base (all of the shape, 1.2–2 mm), color 2 rises 0.6 mm above in its regions, color 3 another 0.6 mm, and so on; light colors higher or lower by choice. One swap per color, listed by layer.
  - **Side by side (multi-material printers):** each color a separate part in the same 3MF, all flush; for AMS-type printers. Labelled "multi-material printers only".
- **Pieces and size:** width, thickness, outline (an outer border in a chosen color), ring hole or magnet pocket; split into tiles for big pictures (with filament pegs).
- **Not HueForge:** filament painting (many thin layers, light passing through stacked colors, TD per filament) is later. This is the flat, few-color print that works well on an Ender.

## 8. The core, the settings standard, and where the geometry runs
### 8.1 One home for 3D: sampo-3d, widened
**Decided (Alex, 2026-12-18; D-55 amended):** sampo-3d reads, makes, fixes and shows 3D for fabrication. Its Rust workspace holds the readers (`sampo3d-formats`), a shared mesh crate (`sampo3d-mesh`), the geometry (`sampo3d-geometry`: Manifold through our fork, `CrossSection`, extrude, revolve, booleans, offset, hull, plane split, mesh checks, later text, height maps and repair), the generators (one function each), and the wgpu renderer, behind one UniFFI layer and one XCFramework (plus Linux and WebAssembly builds). The Swift products stay separate: `sampo-3d`, `Sampo3DFormats`, `Sampo3DRender` and **`Sampo3DGeometry`**, so a viewer-only user (SlicerKit's G-code preview) links no geometry, and Cargo features keep it out of the renderer's binary.
- **Why one place:** one mesh type and one Rust build; a generator's output reaches the renderer without a trip through Swift; Android and the web get read, make, fix and show from one dependency; it removes DesignKit and three app-side geometry stand-ins. Making and fixing meshes is the same job family as reading and drawing them; slicing (SlicerKit) stays apart.
- **Kept separate:** ModelViewer (the app's plate editor, AGPL) stays in forge-ios; CaptureKit and SlicerKit stay.
- **Not taken:** a new repo such as "ShapeKit" (a fourth Rust workspace, meshes crossing two libraries, a new repo needs Alex); a Rust workspace inside forge-ios (Android and the web wait for a move).
- **The name:** ViewportKit until Alex renamed it sampo-3d (Sampo3D) on 2026-12-19; the rename touches SlicerKit's pin, the release workflows, docs and the app.

### 8.2 The settings standard
Every parametric thing is described by a **manifest**, and its values are a plain JSON object checked against the manifest's **JSON Schema** (2020-12). The schema of a manifest is [`spec/generator.schema.json`](../../spec/generator.schema.json), format 2; the [Name Keychain](../../spec/examples/generator/text-keychain.json) and [Lithophane](../../spec/examples/generator/lithophane.json) are its examples, and the core's own manifests validate against it.
- **Why JSON Schema:** every AI path takes it as it is (Foundation Models builds a `DynamicGenerationSchema` at run time, llama.cpp turns it into a grammar, Claude's tools and OpenAI's structured outputs take it as input), so filling a generator is one constrained call per provider. Validators exist in every language, and form builders (JSONForms, react-jsonschema-form) use the same pattern, which the web app can reuse. It drops our expression language: cross-setting checks are code, and visibility is a schema fragment.
- **The manifest:** `format`, `id`, `version`, `core`, `title`, `summary`, `category`, `keywords`, `settings` (the JSON Schema object), `form.groups`, `outputs`, and optionally `printing`, `presets`, `segments` and `guide`.
- **Kinds:** `number` (with `x-unit`: `mm`, `deg` or `percent`), `integer` (counts), `boolean`, `enum` (snake_case values with `x-enum-titles`; `enum` rather than `oneOf`, because every provider constrains it reliably) and `string`. `x-kind` marks `font`, `image` (a reference to an input by SHA-256, never inline), `color` (a filament color) and `printer-axis`.
- **Units are canonical:** millimeters and degrees in values, always. The form shows inches when Settings › Units says so and converts back; the AI and saved runs never see inches.
- **Context defaults:** `x-default-from` names one of `printer.bed`, `printer.nozzle`, `printer.fit_clearance`, `printer.layer_height` or `preferences.material`, filled from the chosen printer and the default material. With no printer, or a context value that fails the setting's own checks, `default` applies.
- **Visibility and grouping:** `x-visible-when` is a JSON Schema the current values must match (a hidden setting keeps its value, which isn't sent to the AI as context; the AI still sees the setting and its condition, so it can set both); `x-group` and `form.groups` in order, `advanced` collapsing under More; `x-advanced` on one setting.
- **Strictness** (as the core generates it, 2026-12-18): `settings` refuses unknown keys (`additionalProperties: false`, which OpenAI's strict outputs need too); `required` lists the settings marked required and every setting with no default; every string setting has `maxLength`, at most 200.
- **Words:** titles in title case, descriptions one plain sentence (the AI reads them), English in the manifest, American spelling. The app localizes through a String Catalog table generated from the manifests (`Generators.xcstrings`).
- **Versioning:** `version` rises whenever the same values would make a different mesh; `core` is the lowest core that builds it; `format` is the standard's own version.
- **Limits:** at most 48 settings; strings at most 200 characters; images by reference.
- **Where manifests come from: the code.** Each generator's settings are a Rust struct; the manifest is generated from it at build time (schemars plus our own attributes) and committed, and CI fails if the committed copy drifts. Fallback: a hand-written manifest with a round-trip test. Manifests ship inside the core and the app reads them through the Swift API, not from a bundled folder.

**One values object, everywhere:**
| Use | File or field | Holds |
|---|---|---|
| A preset (shipped or the person's own) | `presets[]`, or a `.tfpreset` file to share ([`generator-run.schema.json`](../../spec/generator-run.schema.json)) | `{generator: {id, version}, title, values}` |
| A saved model's record | `generator.json` beside the model, and in the 3MF's metadata (§8.5) | generator id, version and manifest SHA-256; core version; `values`; inputs and fonts by SHA-256; outputs with hash, volume and bounds; app and date |
| Discover's Originals | `catalog-item.schema.json`'s optional `generator: {id, version, values}` | *Customize* opens the generator with these values |
| The AI | [`ai/create.fill-generator.json`](../../ai/create.fill-generator.json) | Picks a generator from the list (id, title, summary, keywords), then produces `values` against its `settings` schema |
| Shortcuts and Siri | App Intents' parameters from a few generators' settings | "Make a name keychain that says Mia" |

### 8.3 A generator in code
```rust
/// A name on a plate that follows the letters, with a ring hole.
#[derive(Deserialize, JsonSchema, Generator)]
#[generator(id = "text-keychain", version = 1, category = "text", title = "Name Keychain")]
pub struct Keychain {
    #[setting(group = "text", default = "Thingforge", length = 1..=24)]
    pub text: String,
    #[setting(group = "text", unit = "mm", range = 6.0..=40.0, step = 0.5, default = 14.0)]
    pub letter_height: f64,
    // …
}

impl Build for Keychain {
    fn check(&self, cx: &Context) -> Vec<Finding> { /* cross-setting rules */ }
    fn build(&self, cx: &Context) -> Result<Parts> { /* CrossSections, extrusions, booleans */ }
}
```
- **The contract:** `check` returns findings, `build` returns named parts; both are pure functions of the values and the context. A **finding** is `{severity: error | warning, key, arguments, settings[]}`: a localized message key, its arguments and the settings it's about. The core's own keys check values against the schema (`values.missing`, `values.below_minimum`, `values.off_step` and the rest), name an unknown generator, and warn when parts are larger than the bed. The **context** is `{printer: {bed: {width, depth, height}, nozzle, fit_clearance, layer_height}, preferences: {material}}`, in millimeters.
- **The Swift side** (`Sampo3DGeometry`): `Generators.all` → manifests; `Generators.check(id, values, context)` → findings; `Generators.build(id, values, context, progress:)` → parts as `ViewportMesh` with volume, bounds and piece count, async, cancellable, off the main actor. Values cross as JSON, so the FFI never changes when a generator is added.
- **The `GeometryKernel` seam** in ForgeAI gets a `CoreKernel` that evaluates `csg-program`s through the same crate (G7). `csg-program` format 2 (in `spec/`, written at G0) takes OpenSCAD's op names, which models know, adds 2D shapes and extrusions, and limits a program to 200 nodes and lengths within ±1000 mm; format 1 still validates.
- **A kernel trait** keeps the geometry behind our own API, so a B-rep kernel could join later without touching a generator.

### 8.4 The same part everywhere: quality bars
- **Same values, same part, within tolerance:** volume within 0.1%, bounds within 1 µm, the same piece count, and a Hausdorff distance under 1 µm, on iOS, Linux and WebAssembly. Byte-identical meshes aren't a goal.
- **Round shapes are 96-segment polygons** (PartMaker's and `ShapeRecipe`'s count), the first vertex on +X, unless a manifest's `segments` says otherwise; the conformance vectors' volumes are the polygon's, not a true circle's.
- **Every output** is watertight and manifold (Manifold guarantees it), fits the bed or says so, and has no pieces under 1 mm³.
- **Speed:** G2's generators rebuild in under 100 ms on an A17 Pro, a lithophane in under 2 s. Text's preview updates within 300 ms of the last keystroke, its wait included ([`3d-memory.md`](3d-memory.md), question 8). The editor debounces, cancels stale builds, and dims the last mesh instead of showing a blank (UI-47).
- **Size:** the added binary is measured at G1 and G8 and reported; no budget until we see the number.
- **Tests:** Rust unit tests per op and per generator; the [conformance vectors](../../spec/examples/generator-vectors/README.md) on every platform's CI; fuzzing the values (random values within the schema only ever produce findings, never a crash); Swift tests for the FFI and the form built from manifests.

**SCAD files later:** no hub yet, and Alex may write a SCAD reader of our own. A clean-room reader of the OpenSCAD language (the language isn't GPL, OpenSCAD's code is) that turns `.scad` into `csg-program`s would let Customizer files and BSD-licensed libraries such as BOSL2 run on the device. Not planned yet.

### 8.5 Saved models, presets and provenance
- **A made model** is saved into its project as a new iteration (D-12, `data-layout.md`): `v004 Mia keychain/` with `Mia Keychain.3mf` (parts, colors, swap heights), `.stl` per part on request, and **`generator.json`** ([`spec/generator-run.schema.json`](../../spec/generator-run.schema.json), [example](../../spec/examples/generator-run/mia-keychain.json)): the generator's id, version and manifest SHA-256; the core's version; every value the build used; inputs (the cropped photo kept as `inputs/photo.heic`, its hash, the preparation); fonts by id and hash; outputs with their hash, volume, bounds and pieces; app and date. `forge.json`'s iteration names `source: generator:text-keychain`. The same record goes into the 3MF's metadata (D-42).
- **Reopening** a generated model opens the generator with those values; a change saves a new iteration. If the generator's version moved on: proposed, for Alex, that the person sees the difference before it rebuilds with the new version (old versions aren't kept as code).
- **Presets:** each generator ships a few; people save their own (*Save as Preset*), kept in the app's settings and synced with iCloud key-value storage, exportable as a small `.tfpreset` file ([example](../../spec/examples/generator-run/bag-tag.tfpreset.json)). A preset holds no photo, only settings.
- **License of outputs:** what a person makes with a generator is theirs to use, share or sell. Generators are MPL-2.0 code; fonts' OFL doesn't restrict the shapes made from them. **Every Original stays CC BY-NC-SA, presets included** (Alex, 2026-12-12; D-23): the Original as listed can't be sold, but what someone makes in the editor is theirs.

### 8.6 Fallbacks, decided ahead (no spike)
- **Manifold in pure Rust, from our fork** (Alex, 2026-12-18): `h3ckman/manifold-rust` (Apache-2.0; `upstream` is larsbrubaker/manifold-rust), with `clipper2-rust` (BSL-1.0) for 2D and its own cancellation, which the editor's stale builds need. sampo-3d takes it as a git dependency pinned by commit in `sampo3d-geometry`, recorded in `NOTICE.md`. The fork's one change first: its `Cargo.toml` names `clipper2-rust` by a sibling path a git dependency can't follow, so it switches to the crates.io version, in a session in the fork's repo, offered upstream where it's general. The fork merges upstream's releases when we take a new version; our own commits stay few and on top. Behind our own API, a move to upstream Manifold's C API (through `manifold-csg`) would touch one crate and no generator, and needs Alex's word.
- **Threading:** single-threaded per build; the app runs builds in parallel if it needs to.
- **Manifests from code:** if the derive gets in the way, manifests are written by hand with a round-trip test.

### 8.7 Pull requests, decisions that change, and risks
**One PR per repo** (Alex, 2026-12-18): (1) **forge**, docs only and first: D-61, D-55, the schemas, the conformance vectors, this plan (h3ckman/forge#262); (2) **sampo-3d**: the whole core, G1, G2 and G4–G7's Rust, a commit per step, CI once at the end, then a release tag; (3) **forge-ios**: G2's switch-over, G3's screens, G4 and G6's pickers, G7's MeshKit swap and G8's combined library, on the release from (2), behind the overhaul switch (D-67); and a small fourth, the fork's dependency fix in manifold-rust. The cost: long reviews and long-lived branches; commits per step keep them readable.

| Decision or doc | Change |
|---|---|
| D-61 | Option A, Generators, the settings standard, tolerances, a kernel trait, MPL code (done at G0) |
| D-55 | sampo-3d reads, makes, fixes and shows 3D (done at G0) |
| forge-ios `Packages/README.md` | DesignKit removed; MeshKit marked for retirement at G7; `Sampo3DGeometry` named (forge-ios's PR) |
| forge `design/templates/` | Frozen; deleted at G5 |
| `ai/create.fill-template.json` | Renamed `create.fill-generator`, reading manifests (done at G0) |

**Risks:** the pure-Rust port is young (we hold a fork and our API in front of it); two Rust binaries until G8 cost size and could clash at link time (G8 can move earlier); generators in an MPL repo are public (fine for D-38; Originals stay presets, not code); fonts add 3–5 MB, each license checked and listed under Licenses; App Review: no downloaded code, every generator compiled in.

## 9. In the app
**Where:** in **Create**, not a new tab. Create's job is "make something new, from the camera, from words, or both" (navigation plan §3); generators are a third way in, from settings. A tab of its own would split making in two and push Search or Printer out of the bar.
- **The typing page** (navigation plan §5): its starter chips (*Spacer · Box · Holder*) are generators; below them a **Generators** row: Text · Box · Gridfinity · Lithophane · Image print · *All*.
- **The camera page:** in *Part*, the Part goal fills a generator with the measured values (as Make a Part does today); after a photo, the photo's menu offers **Make a lithophane** and **Make an image print**. The ＋ menu gets **New from settings…** beside *Import* and *Test cube*.
- **Discover:** Originals that are presets open with **Customize**: a catalog item's optional `generator {id, version, values}` (`spec/catalog-item.schema.json`) sits beside its prebuilt `encoding`, so the STL works offline and before the core exists, and *Customize* appears once it does. When a generator lands, the Originals script's version of that model becomes a check that the generator gives the same mesh. Candidate presets from the Originals plan (forge#91): Gridfinity bins and a 4×4 baseplate, condition rings, initiative sliders, name tag, lithophane frame; a *Make your own* shelf shows a few generators with presets ("Name keychain", "Gridfinity bin 2×1").
- **Search:** generators appear in results ("keychain" → the Text generator's Keychain style) and as a Browse tile.
- **AI:** `create.fill-generator` reads the manifests; "a keychain that says Mia in a joined script" → Name Keychain, `text = "Mia"`, `font = pacifico`. The generator's checks still apply.
- **Shortcuts and Siri:** an App Intent "Make a name keychain" with text and font (D-51's "your assistant drives Thingforge").

**The gallery** (iPhone, compact width):
```
┌─────────────────────────────┐
│ ‹ Create       Generators    │
│ ┌──────┐ ┌──────┐ ┌──────┐  │
│ │ Abc  │ │ ▭▭   │ │ ▦▦   │  │
│ │ Text │ │ Box  │ │Gridf.│  │
│ └──────┘ └──────┘ └──────┘  │
│ ┌──────┐ ┌──────┐ ┌──────┐  │
│ │ ◐    │ │ ◧    │ │ ○    │  │
│ │Litho.│ │Image │ │Bases │  │
│ └──────┘ └──────┘ └──────┘  │
│ Household · Tabletop · Fit  │
│ My presets                  │
│  Mia keychain        ›      │
└─────────────────────────────┘
```
**A generator** (iPhone): the 3D preview on top (sampo-3d, D-56), settings in a sheet with detents like the plate, a status row that is always visible.
```
┌─────────────────────────────┐
│ ‹ Text        ⓘ  Presets  ⋯ │
│                             │
│      ╭───────────────╮      │
│   ◯━━┥  M i a  ✿     │      │  ← preview, live, 1 piece
│      ╰───────────────╯      │
│ ✓ Fits · 1 piece · 18 min · 4 g│
├─────────────────────────────┤
│ Keychain  Plate  Letters  … │  ← style
│ Text      [ Mia           ] │
│ Font      Pacifico        › │
│ Size      ───●────── 14 mm  │
│ Colors   Two, swap at 2.4  │
│ More ›                      │
│ [ Save ]   [ Open on plate ]│
└─────────────────────────────┘
```
**iPad, regular width:** preview fills the left, settings in an inspector column on the right; tapping a letter in the preview opens its own size, raise and rotate in a popover; pieces list under the preview when split.
```
┌──────────────────────────────────────────────┬───────────────────────┐
│ ‹ Create   Text: Wall sign            ⓘ ⋯   │ Style   Wall sign   ▾ │
│                                              │ Text   [ HECK      ]  │
│      ╔═══╗ ╔═══╗ ╔═══╗ ╔══                   │ Font    Lobster     › │
│      ║ H ║ ║ e ║ ║ c ║ ║ k   (tap a letter)  │ Height  ──●── 180 mm  │
│      ╚═══╝ ╚═══╝ ╚═══╝ ╚══                   │ Pieces  Fit the bed ▾ │
│                                              │ Joints  Filament pegs │
│ Pieces: H · e · c · k1 · k2   ✓ each fits    │ Mount   Keyholes (2)  │
│ ⚠ "e" stroke 0.7 mm at small joins: Thicken  │ Colors One           │
│                                              │ [Save]  [Open on plate]│
└──────────────────────────────────────────────┴───────────────────────┘
```
- **Every layout class** (D-25): compact puts settings in the sheet; medium and up use the inspector; compact height (landscape phone) puts the preview left and settings right.
- **Rebuilds** happen as sliders move (debounced, off the main thread); a heavy rebuild (a big lithophane) shows the last mesh dimmed with a progress ring, never a blank.
- **Open on plate** hands the parts, colors and swap heights to the plate (Workspace) for slicing; **Save** writes the iteration and `generator.json` into a project (the navigation plan's *Save to* row).

## 10. Fonts and licenses
**Bundle about 16 fonts**, OFL 1.1 or Apache-2.0 (D-23 check per font, license files in `third_party/fonts/<family>/` and on the Licenses screen; Reserved Font Names respected, fonts never sold alone). The same files on every platform; total ~3–5 MB (subset to Latin, Latin Extended, Greek, Cyrillic for size).
| Group | Fonts | License | Why |
|---|---|---|---|
| Bold sans | Inter (Bold, Black), Archivo Black | OFL | Default; clean at small sizes |
| Legible | Atkinson Hyperlegible | OFL | Signs, labels, accessibility |
| Rounded | Fredoka, Nunito (Black), Titan One | OFL | Keychains and kids' names; strong single pieces |
| Joined script | Pacifico, Lobster, Leckerli One, Dancing Script (Bold), Yellowtail | OFL; Yellowtail Apache-2.0 | Joined names in one piece; Pacifico is the safest |
| Slab | Roboto Slab (Bold) | Apache-2.0 | Desk signs |
| Stencil | Allerta Stencil, Big Shoulders Stencil | OFL | Stencils bridge by design |
| Display | Bungee, Black Ops One | OFL | Bold signs |
| Mono | JetBrains Mono | OFL | Labels, numbers |
| Thin script | Great Vibes | OFL | Beautiful, needs ≥40 mm or *Thicken* (kept, Alex: the 16 are fine) |

**Outline to geometry:** font bytes → HarfBuzz shaping (kerning, ligatures, joins, direction) → glyph outlines (HarfBuzz's draw API, or ttf-parser in Rust) → adaptive flattening of quadratic and cubic Béziers to a chord error of 0.02 mm → contours with the non-zero fill rule → Manifold `CrossSection` → offset (bold-er, outline, plate border) → extrude. Core Text isn't used for geometry, so iPhone, Android and web match.

**Other third-party pieces:** rustybuzz and ttf-parser, manifold-rust and clipper2-rust were checked at G0 (D-23, 2026-12-18); to check before they land: a QR encoder (permissive, for example the `qrcode` Rust crate, MIT/Apache-2.0, to verify); VTracer (MIT) if ported. Never: OpenSCAD, Potrace, NopSCADlib, boxes.py, gridfinity_extended, text2stl.

## Steps, in order
Each step is a commit series inside its repo's one PR, with its checks green before the next. G0 → G1 → G2 run in order; G3 runs alongside G2 on a Swift protocol, with PartMaker behind it until G2 lands, so Phase 2's Create doesn't wait. G7 and G8 can slide.

| Step | What lands | Repo | Exit check | State |
|---|---|---|---|---|
| G0 Decisions | D-61 and D-55 amended; `generator.schema.json` format 2, `generator-run.schema.json`, `csg-program` format 2; conformance vectors for G2; this plan; licenses checked against D-23; `design/templates/` frozen; `create.fill-generator` | forge (h3ckman/forge#262) | Alex's OK on the plan; the spec and docs checks pass | done (2026-12-18, h3ckman/forge#262) |
| G1 The core's foundation | The fork's dependency fix; `sampo3d-mesh`, `sampo3d-geometry`, the `Generator` trait and derive, manifest generation with its drift check, `Sampo3DGeometry`, one XCFramework, CI on macOS (iOS device and simulator), Linux (tests) and WebAssembly (build only) | sampo-3d, manifold-rust | A box minus a cylinder is watertight with the right volume on iOS and Linux; manifests regenerate unchanged | done (Sampo3D 0.3.0, 2026-12-19, h3ckman/sampo-3d#38) |
| G2 Parity, then retire | Spacer, Round Holder, Box with Lid, Block, Basic Shape; the conformance vectors pass; forge-ios switches Make a Part and the Originals to the core; PartMaker and `ShapeMesh` deleted | sampo-3d, then forge-ios | Today's parts rebuild within tolerance; `CreateTests` and `CatalogKitTests` pass; the files are gone | done: the core in Sampo3D 0.5.0 (h3ckman/sampo-3d#56, 2026-12-21); Make a Part and the Originals on it, PartMaker and `ShapeMesh` deleted, in h3ckman/forge-ios#404 (2026-12-22) |
| G3 Generators in the app | The Generators shelf; the generator editor (preview, the form from the manifest, findings beside the preview, presets, *Save* with `generator.json`, *Print…* to the plate); reopening a saved model with its values; the typing page's picker; the camera's Part filling a generator; AI fill through each provider's constrained output; Discover's *Customize*; Search results; the localization table | forge-ios | Snapshot suites at every layout class and AX5; a saved model reopens and rebuilds; AI fills a spacer from "a spacer for an M5 bolt, 10 mm tall" | in part (h3ckman/forge-ios#382, 2026-12-20): the shelf, the editor built from the manifest with its findings, the font picker, *Save* with `generator.json` and *Print…* to the plate; presets, reopening, the typing page's picker, the camera's Part, AI fill, *Customize* and Search results wait until after the overhaul's switch-on |
| G4 Text | Fonts (the 16, and the device's own), shaping and outlines, Name Keychain and Name Plate (core settings only) | sampo-3d, forge-ios (font picker) | "Mia" in Pacifico is one watertight piece; the thin-stroke check fires on Great Vibes at 8 mm | done, first version (Name Keychain and Name Plate in Sampo3D 0.3.0; the font picker in h3ckman/forge-ios#382) |
| G5 The simple wave | Box (grown from Box with Lid), Gridfinity Bin, Mini Bases; the wall hook, L bracket, cable clip and knob from format 1; `design/templates/` deleted | sampo-3d, forge | Each prints on the Ender; Gridfinity bins match the spec's numbers | not started |
| G6 Pictures | Lithophane (flat, curved, cylinder; a height map straight to a mesh), Image Print (2–4 colors by layer) and Raised Photo (a relief from on-device depth) | sampo-3d, forge-ios (crop, backlit preview) | A 100 × 75 mm lithophane builds in under 2 s on an A17 Pro; its swap list reaches the G-code | not started |
| G7 Fix and free-form | MeshKit's repair, plane cut, decimate and scale in the core; `MeshRecipe` replayed by the core; Swift MeshKit retired; `CoreKernel` for `csg-program` format 2 | sampo-3d, forge-ios | Recorded scans give the same repaired volumes within tolerance; `MeshKitTests`' cases pass on the core | done but the `CoreKernel`: the mesh tools and `MeshRecipe` replay in Sampo3D 0.5.0 (h3ckman/sampo-3d#56); the scan on them and MeshKit retired in h3ckman/forge-ios#406 (2026-12-22); the `CoreKernel` waits (Phase 3 ruling 2) |
| G8 One Rust library | D-55's step 5: the app links one combined Rust library; app size before and after | forge-ios | One Rust runtime in the app; size reported | done (2026-12-22): the app and both Quick Look extensions take all their Rust code from `libsampo3d_ffi.a`, one Rust standard library each, checked from the link maps at forge-ios `3ee1fd1c`; 45.8 MB download, 86.5 MB worst case (Phase 3's step 2d) |
| Later | The text extras, baseplates, coaster, stencil, Braille, QR, cookie cutter, the long tail, filament painting (§4); Android and the web get the core with their apps (D-29) | | | later |

## How we'll know it's done
- G2: today's spacer, holder, box and block, and the seven Originals shapes, rebuild on the core within the conformance vectors' tolerances, on iPhone and Linux.
- G4: typing "Mia", picking Pacifico and tapping *Print…* gives a one-piece keychain, sliced, in under a minute, offline.
- G6: a lithophane from a photo prints upright and shows the picture with a light behind it.
- Later: a 300 mm "HECK" in Lobster splits into pieces that each fit 225 × 225 mm, with filament-peg holes that take 1.75 mm filament snugly after the fit test.
- A saved model reopens with its settings; changing one saves a new iteration.

## Alex's answers
**2026-12-12:** Wave 1 = Create's screens, wave 2 = every generator. Mini bases: researched (§4). Fonts: the 16, with previews, plus the device's own; no importing yet. `M600` vs `PAUSE`: explained in §5.2, Thingforge detects it. Braille: Grade 1. Core: Rust. SCAD: maybe, perhaps our own reader. Filament painting: wanted, sized in §4. Originals, presets included, keep CC BY-NC-SA. (The name was Templates then; Generators since 2026-12-18.)

**2026-12-13 (delegated to the coordinating session):** nothing overly complex for now; filament painting moves to later; each first version keeps to its core settings.

**2026-12-18:** option A, generators as code with settings as data; no spike; combine the kits (PartMaker phased out, all 3D work in ViewportKit, now sampo-3d, a rename maybe later); standardize the settings file; the name is Generators; pure Rust from the fork; one PR per repo; started now, alongside the overhaul, under a Manager · Generators session, whose forge-ios engineer owns the generator editor while the overhaul owns Create's Generators shelf and the typing page's picker. **Still open:** the order after parity. Proposed: Text first; then Fit Test, Box, Gridfinity and Mini Bases, then Lithophane and Image Print, or does Lithophane move up?

**2026-12-20:** "Yes, retire them": PartMaker, CatalogKit's `ShapeRecipe`/`ShapeMesh`, the prebuilt Originals' path and MeshKit retire once the core has parity, reversing the 2026-12-18 scope change that kept them (h3ckman/forge-ios#377); and move the app fully onto Sampo3D's native Rust core now ("this for sure needs to happen, soon actually"). The Generators effort folds into the UI overhaul's [Phase 3](done/ui-overhaul/phase-3.md).

**2026-12-21 ("Go as planned", on Phase 3's plan):** the STL and 3MF writers move into Sampo3DFormats; the seven shape Originals become Basic Shape presets and the 15 prebuilt ones stay downloads; no new generators before the overhaul's switch-on. **The order after it** (Alex, 2026-12-21): the rest of G3 with AI fill, with SCAD S0–S2 alongside in sampo-3d; then G6; then SCAD in the app; then a smaller G5. The Fit Test leaves G5 ("Drop it"); the Fit test Original stays a prebuilt download (Phase 3's decision 3). The tracks and the open questions: [`making-after-the-overhaul.md`](making-after-the-overhaul.md).
