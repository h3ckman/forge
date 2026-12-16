# Plan: generators, models made on the device from a few settings ([h3ckman/forge#90](https://github.com/h3ckman/forge/issues/90))

**Status:** Planned, questions answered (2026-12-13); building waits until after the navigation checkpoint and TestFlight · **Updated:** 2026-12-13

**Goal:** type a name, pick a font and get a keychain; enter a drawer's size and get Gridfinity baseplates that fit the bed; pick a photo and get a lithophane: models made on the device from a few settings, checked for printing, ready for the plate. Every generator is data in one shared format (D-61, draft) built by one geometry core, so iOS, Android and the web make the same model from the same values.

Research and sources: [`research/generators.md`](../research/generators.md). Decision draft: [D-61](../decisions/D-61-generators-one-format-built-on-the-device.md). Format draft: [`spec/generator.schema.json`](../../spec/generator.schema.json) with two examples in [`spec/examples/generator/`](../../spec/examples/generator/).

## In short
1. **Generators are what Create's templates grow into.** One format for templates, generators, the Originals' simple shapes and AI-written parts: settings people see plus a CSG recipe (D-51's format, with generator ops). The 7 templates and 7 Originals move into it.
2. **One core, on the device.** A portable library (working name GeneratorKit, MPL-2.0) runs recipes on Manifold, shapes text with HarfBuzz from bundled OFL fonts, turns photos into height maps, checks printability and splits for the bed. Written once, linked into every app (iOS now; Android JNI and WebAssembly later). OpenSCAD stays out of the apps (GPL); a clean-room SCAD reader of our own is a later option (§8.2).
3. **Wave 1 is Create's screens and the core** (Alex, 2026-12-12): the *Templates* gallery and editor, with today's templates and shapes built for real. **Wave 2, kept simple** (decided 2026-12-13): Fit test → Text (name plate and keychain) → Box → Gridfinity bin → Mini bases, each first version with its core settings only. **Wave 3:** Lithophane and Image print. Everything else, filament painting included, is *later*.
4. **They live in Create**, called **Templates** in the app (Alex, 2026-12-12), beside the camera and the typing page: a *Templates* gallery, the typing page's starter chips, a photo's *Make a lithophane* action, and Discover's Originals as presets with *Customise*.
5. **Every made model remembers its settings** (`generator.json` beside it, like the scan's `mesh-recipe.json`, D-12), reopens editable, and rebuilds the same.

## 1. What exists today
| Piece | Where | What it does | Gap |
|---|---|---|---|
| Create templates (format 1) | forge [`design/templates/`](../../design/templates/README.md): `templates.schema.json`, `create-templates.json` (box with lid, wall hook, L bracket, round spacer, cable clip, round holder, knob) | Shared ids, parameters (number, integer, choice, boolean; min, max, step, unit, group), `less`/`than` rules | No geometry: each app was to write it natively (`DesignKit`, not built). No text, image or font types; no visibility, no derived values |
| Template filling (AI) | forge [`ai/create.fill-template.json`](../../ai/create.fill-template.json); forge-ios `ForgeAI` `FilledTemplate`, `App/Sources/Create/TemplateSuggestion.swift` (Help mode's *Suggest a template*) | The on-device model (Qwen3.5 2B) or the person's Claude picks a template and proposes values; the app clamps and checks them | Nothing builds the part yet: proposals stop at values |
| CSG program | forge [`spec/csg-program.schema.json`](../../spec/csg-program.schema.json) (D-51); forge-ios `CSGProgram.swift`, `CSGChecker` | Primitives, meshes by path and hash, transforms, plane cuts, booleans, named parameters and arithmetic | Evaluated only by a bounding-box stand-in; "the Manifold evaluator is a follow-up". No 2D ops, no fonts, no images, no patterns |
| Originals | forge [`catalog/originals.json`](../../catalog/originals.json); forge-ios `CatalogKit/ShapeRecipe.swift`; `catalog/originals/build.py` (forge#92) | Seven simple shapes built on the device from `shape`; designed Originals as prebuilt STLs from one Python function each on manifold3d 4.0 (seeded, deterministic), sliced by Orca's CLI for time and weight | `shape` is a fourth parameter format; build.py models can't be customised |
| Manifold | Named in D-09, `design-pipeline.md` (P0) and the roadmap (Phase 5: "Geometry kernel on device (Manifold) + template library") | — | **Not in any repo yet** |
| Navigation plan | forge-ios `docs/plans/done/navigation-rework.md` (draft, h3ckman/forge-ios#120) | Create gets two goals (Part · Scan), a typing page until the camera is first used, starter chips | Generators must slot into the typing page and the camera's photo results (§9) |

## 2. What people use, and where it falls short on a phone
Details and sources: [`research/generators.md`](../research/generators.md).
- **MakerWorld's Parametric Model Maker** is the reference: customise a model from its page, OpenSCAD (and Fusion 360) on Bambu's servers, ~1,800 font families. But it's desktop-web, server-rendered with 3–10 s timeouts and outages, limited to the libraries Bambu installed, Bambu-centred, and not confirmed in the Handy app. MakerLab's one-off tools (Make My Sign, Image to Keychain, Make My Lithophane, Chroma Canvas) are the best single-purpose generators and assume an AMS. **Thingiverse's Customizer** has been unreliable for years; **Printables has none.**
- **Popular:** small, quick, useful prints: name keychains and signs, Gridfinity, boxes, cable organisers, funnels; lithophanes and HueForge-style pictures are their own big categories. **On a phone today:** single-purpose lithophane apps, Bambu Handy for Bambu printers, CAD and sculpting apps. **Nobody makes these models on the device and hands them straight to a slicer for any printer.** That's Thingforge's gap: offline, no account, no timeout, sliced and printed in the same app, with the settings kept.

## 3. One idea: templates, generators, Originals and AI parts are the same thing
A **generator** = **settings** (what people see and the AI fills) + **rules** (checks between settings) + a **recipe** (a CSG program the core evaluates) + **outputs** (which parts, which colours) + **printing advice** (orientation, supports, colour swaps). Then a **Create template** is a generator for a functional part (the hook, the bracket); an **Original** can be a generator preset with a picture and a licence, shown in Discover; a **saved model** is a generator run (id, version, values); an **AI-designed part** is a recipe the model wrote, with its parameters as settings; Create's **manual edits** write the same recipe steps (D-51). In the app they're all **Templates**.

## 4. The catalogue
Ranked by value (how much makers print it, how well it fits Thingforge and Alex) against effort (the core ops it needs on top of the basics). Effort **S** = only ops wave 1 already has; **M** = one new op; **L** = several or hard ones. Clearances come from the fit test (`fit_clearance`, default 0.2 mm) where the printer has one.

### Wave 1: Create's Templates, and the core under them
No new generators: the screens and the engine, proven on what exists.
| Piece | What lands |
|---|---|
| The core | The language spike (Rust by default), then recipes on Manifold, expressions and rules, checks, 3MF and STL output (§8) |
| Templates in Create | The gallery, the editor (iPhone and iPad, every layout class), presets, *Save* with `generator.json`, reopen, *Open on plate*, the swap list on the plate (§9) |
| Today's parts, built for real | The 7 templates (box with lid, hook, bracket, spacer, clip, holder, knob) and the 7 Originals shapes moved to the generator format and built by the core; *Suggest a template* ends in a model, not just values |
| Fonts | The font picker with live previews of the person's own text, the 16 bundled fonts and the device's own fonts (§10), ready for Text in wave 2 |

### Wave 2 and after: the generators
**Decided 2026-12-13 (Alex delegated): nothing overly complex for now.** The *When* column says where each lands. Wave 2 runs in this order, Fit test first because it makes every later fit right, and **each first version has only its core settings: no advanced options in v1** (the settings below are the full set over time). Effort: **S** = ops wave 1 has; **M** = one new op; **L** = several or hard ones. Clearances come from the fit test (`fit_clearance`, default 0.2 mm).
| When | Generator | Settings (main) | Printability rules | Value | Effort |
|---|---|---|---|---|---|
| W2·1 | **Fit test** | Hole and peg pairs from −0.1 to +0.4 mm in 0.05 steps; a slide pair; filament-peg holes 1.85–2.15 mm | ~15 min; the person picks the pair that fits; Thingforge saves `fit_clearance` and `filament_peg_hole` for that printer and material | High: every other fit right first time | S |
| W2·2 | **Text**: v1 name plate and keychain; letters, wall signs, stencil, Braille and multi-colour later (§5) | Text, font, size, style, base, joints, colours | Stroke ≥0.8 mm (warn), ≥1.5 mm for letters under 10 mm; raised ≥0.6 mm; fits the bed or splits; pegs only where the stroke fits them | Highest (Alex's ask; MakerWorld's top type) | M: text2d, offset, explode, pegs |
| W2·3 | **Box** (grows from `box-with-lid`) | Inside W×D×H or outside; wall; floor; corner radius; lid (none, lift-off with lip, sliding, snap, magnetic); dividers rows × columns; label recess with text; stackable | Wall ≥1.2 mm (3 perimeters), default 1.6; floor ≥1.2; lid clearance = fit_clearance; sliding grooves 45° so no supports; 0.4 mm bottom chamfer (elephant's foot) | High | S |
| W2·4 | **Gridfinity**: v1 the bin; baseplate later | Bin: units X × Y, height units (7 mm), dividers, scoop, label tab, magnet holes 6×2, screw holes, stacking lip, half-grid. Baseplate: units or *fit to a drawer* (W × D in mm, centred padding), magnets, weighted, split into pieces | Spec numbers (42 mm grid, 41.5 mm bins, 4.75 mm base profile, 6.5×2.4 magnet holes); baseplates ≤5×5 per piece on a 235 mm bed, joined by printed clips or filament pegs | High (MIT standard, huge following) | M: profile sweep, repeat |
| W2·5 | **Mini bases** (tabletop) | Size by creature (D&D's 5-foot square = 1 inch: Tiny 20 mm, Small and Medium 25 mm, Large 50, Huge 75, Gargantuan 100) or wargame sizes (25, 28.5, 32, 40, 50, 60 mm); round, oval, square, hex; thickness 3 mm; bevel; magnet pocket sized to the base by default (≤28 mm: 5×2; 32–40: 6×2; 50+: 8×2 or two 6×2; also 3×2, 4×2, 6×3, 8×3, 10×2); name underneath; movement tray n × m | Pocket = magnet + 0.15 mm; ≥0.6 mm floor under it; bevel ≤45° | High for Alex (D&D minis), quick | S |
| W3 | **Lithophane** (flat, curved, cylinder, night-light panel: §6) | Photo, crop, contrast, negative, size, thickest/thinnest, frame, feet or hanger, shape | Thinnest ≥0.6 (default 0.8), thickest 3.0; ≥0.6 mm between them; printed upright; white PLA; 0.12 mm layers; 100% infill | High (gift prints; photos are a phone's strength) | M: heightmap |
| W3 | **Image print** (flat, 2–4 colours by layer: §7) | Photo or drawing, colours (2–4), detail, size, layer bands, base, outline, pieces | Islands ≥1 mm² dropped or merged; features ≥0.8 mm; colour bands whole layers; fits the bed or splits | High (keychains, coasters, logos) | L: quantise, trace |
| Later | **Coaster** | Shape, size 90–100 mm, thickness, rim, face: text or image print | Rim ≥1.2 mm; flat face down | Medium | S (reuses Text, Image print) |
| Later | **Stencil** (text or image) | As Text or Image print; thickness 0.6–1.2 mm; bridge width | Every enclosed island bridged (auto) or a stencil font; bridges ≥1.2 mm wide | Medium | M: auto-bridge |
| Later | **Braille label** | Text (Grade 1), with or without printed letters, plate, mounting | ADA 703.3.1 dot sizes; domed dots; vertical printing offered (reads better) | Medium; meaningful | S |
| Later | **QR tag** (Wi-Fi, link, contact) | Content, size, two colours, base, hole | Module ≥2 mm (unverified); raised 0.6–1 mm; colour swap at the top of the base | Medium (popular on MakerWorld) | S + a QR encoder (permissive) |
| Later | **Cookie cutter / stamp** (from text or an image outline) | Outline offset, wall 0.8–1.2 mm, height 12–15 mm, handle rim; stamp: mirrored, raised | Wall ≥0.8 mm; food-safety note (PLA isn't food-safe without care) | Medium | S once Image print exists |

Mini base sizes: D&D's grid is one inch per 5-foot square, so creatures take 1, 2, 3 or 4 squares; magnet sizes vary by maker, with 5×2 the usual default and 6×2 common from 32 mm up ([first4magnets](https://www.first4magnets.com/warhammer-magnet-size-guide), [Magnet Baron](https://themagnetbaron.com/blogs/magnet-guide/warhammer-40k-base-size-chart), [base set](https://makerworld.com/en/models/247965)).

### Later
No work planned until the simple generators have shipped and been printed (2026-12-13). The long tail: Holder grid (batteries, hex bits, pens, SD cards; generalises `round-holder`, S) · lithophane lamp, globe, heart, candle holder (M) · vase and plant pot for spiral mode (M) · phone and tablet stand (S) · funnel (S) · pegboard hooks for 1" pegboard, not Multiboard (S) · hinged print-in-place box (no settled clearances, L) · threaded jar and lid (port from threads-scad, CC0, L) · colour (CMYK) lithophane, multi-material printers only (L).

**Filament painting (HueForge-style): later, after wave 3** (decided 2026-12-13). Sized for when it comes: a photo becomes a relief whose height picks how much of each stacked filament shows; light through thin layers mixes the colours. It reuses the lithophane's height map and the image print's colour matching, so it comes after both. New work: a filament library with each filament's colour and Transmission Distance (Prusa publishes values; a calibration print for others), a light-transmission model that predicts the colour at each height, choosing 3–6 swap heights and the filament order, and a believable live preview (the hard part: if the preview lies, the print disappoints). Rough size: ~2,000 lines in the core (Rust) and ~1,500–2,000 in the app (filament picker, swap sliders, preview shader), about two to three weeks of sessions. On the Ender it's 3–6 manual swaps at 0.08 mm layers, which works but needs someone at the printer. Medium-hard: harder than the image print, easier than a slicer feature.

## 5. The text generator in depth
**First version (wave 2):** the Name plate and Keychain styles with core settings (text, font, size, plate, raised height, ring hole), one colour. The rest of this section is the full design for later.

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
- **Plate:** shape, margin, thickness, corner radius, chamfer, border (raised rim, optional own colour), raised or cut-in text and its depth.
- **Mounting:** ring hole (side, diameter), keyhole slots (count, screw head size), standoffs (count, height, diameter, screw hole), magnet pockets (from a list of sizes), adhesive recess, a stand.
- **Pieces:** one piece · per letter · per word · *fit the bed* (auto). Joints between pieces: filament pegs (1.75 mm), printed pins, dovetails, flat (glue).
- **Colours:** one colour · two colours by layer (swap at the top of the plate) · three (border, plate, letters) · separate parts for multi-material printers.

**Printability rules:**
- **Thin strokes:** after offsetting, the core tests each glyph by insetting it by half the minimum stroke (0.4 mm, 0.75 mm for small text); parts that vanish are too thin. The preview marks them red and offers *Thicken* (raises bold-er) or a bigger size. Script hairlines (Great Vibes) are the usual case.
- **Raised text** ≥0.6 mm (warning below), **cut-in text** ≥0.6 mm deep and at most plate − 1.2 mm.
- **Overhangs:** letters standing upright have none if the bottom of each letter is flat; letters with descenders standing up get a flat-bottom cut option (cut at the baseline, or print flat).
- **Splitting to fit the bed:** build area from the printer profile (Ender 3 Pro: 235 × 235 mm, used as 225 × 225 for a 5 mm margin; never hard-coded). First try rotating up to 45° (a 225 mm square fits 318 mm on the diagonal); then split per letter; then cut long letters with planes at their narrowest part (the joins of a script word), never through a counter.
- **Filament pegs:** hole 1.95 mm for a fixed peg, 2.1 mm for one that turns (research: 1.95 is a friction fit), overridden by the fit test's `filament_peg_hole`; depth 6 mm each side (peg = 11 mm of filament); placed where the stroke is ≥ hole + 2 × 1.2 mm (≈4.4 mm), at the cut face's inscribed circles; two pegs per joint when the face is ≥12 mm long (stops rotation), one plus glue otherwise. Holes get a 0.3 mm chamfer at the mouth.
- **Standoffs:** ≥6 mm diameter, screw hole = screw + fit_clearance, ≥1.2 mm wall; joined to the letter by a fillet so they don't snap.

### 5.1 Joined cursive and kerning
- **Shaping** with HarfBuzz gives kerning (GPOS), ligatures and joining forms (scripts that change letter shapes by position), and right-to-left text. stb_truetype can't, so it's ruled out (research).
- **Joining:** in a script font the shaped glyphs overlap at the joins; the core unions them into one outline, then *welds* gaps under 0.2 mm (offset +0.1 then −0.1) so tiny slivers don't leave two pieces. The connected-parts count shows in the preview ("1 piece" or "3 pieces: i-dots").
- **Dots and accents:** an i's dot is a separate piece; options: keep (more pieces), join to the stem with a thin bridge, or drop.
- **Big cursive signs** (Alex's "Heck" eval in `design-pipeline.md`): split at the joins' narrowest cross-section, pegs in the cut faces, piece numbers embossed on the back so they assemble in order.

### 5.2 Multi-colour by layer, on one nozzle
- Two colours: the plate prints in colour A; at the first layer above the plate the printer pauses for colour B. The generator writes the swap height into `printing.colourChanges`; the plate turns it into a pause in the slicer's custom layer G-code (OrcaSlicer's "Add pause/colour change" equivalent, through SlicerKit) and the print screen shows a **swap list**: "Layer 13 (2.4 mm): swap to white".
- **Why the pause command matters:** to swap filament, the G-code has to tell the printer to stop at that layer, park the head and wait. Marlin printers understand `M600` ("change filament"). Klipper has no built-in `M600`; it has `PAUSE` and `RESUME` macros (Fluidd's standard config includes them), and `M600` only works if someone added a macro by that name. A file with `M600` on a Klipper printer without the macro would print straight through with the wrong colour. So Thingforge asks the printer what it has (Moonraker lists its macros; D-39 capabilities) and writes `M600` where it exists, otherwise `PAUSE`; with no printer connected it asks once which the printer uses. Nothing for Alex to set up; the setup assistant (D-48) can offer an `M600` macro that parks the head and unloads, with consent. Thingforge never edits `printer.cfg` on its own.
- Swaps land on whole layers: the generator rounds heights to the plate's layer height, and the plate warns if the slicer's layer height doesn't land on them.

### 5.3 Fonts in the text generator
- Bundled fonts appear with the person's own text as the preview (like Apple's font picker, but from Thingforge's set), grouped: Bold · Rounded · Script (joined) · Slab · Stencil · Display · Mono. Scripts show a "joins letters" badge, thin fonts a "needs bigger sizes" one.
- **Preview before choosing** (Alex): the picker shows the person's own text set in each font, and the 3D preview updates as they move through the list, before they commit.
- **The device's own fonts** (Alex: fine to offer) appear in a second section, *On this iPhone/iPad*: the app reads the font file and the same core shapes it, so it behaves like a bundled font. A model made with one records the font's name and hash and rebuilds only where that font exists (other platforms fall back and say so); shipped presets and Originals use bundled fonts only. Apple's SF fonts are left out: their licence covers interface mockups, not other uses (to confirm when built).
- **Importing fonts from Files:** not yet (Alex, 2026-12-12).

### 5.4 Braille
- **Grade 1 first** (Alex): every letter spelled out, one cell per letter, plus numbers and punctuation; a table we write. **Grade 2** uses contractions (one cell for "and", "the", "ing"…), about 25% shorter and what experienced readers and ADA signs expect; it needs liblouis (LGPL, awkward in an iOS app) or our own tables, so it's later. Grade 1 output is called a label, not signage.
- Dots: domed (spherical caps), base 1.5 mm, height 0.8 mm (inside ADA's 0.6–0.9), 2.4 mm apart in a cell, 6.6 mm cell to cell, 10 mm line to line (all mid-range of ADA 703.3.1). Printing upright (vertical) reads better than flat (CHI '24); the generator offers both, default upright with a stand.

## 6. Lithophanes
**The guide** (a help page, D-49: `lithophane` in each app's help, forge-ios `App/Resources/Help/`, opened from the generator's ⓘ and from Search):
> A lithophane is a photo made of plastic thickness. Where the picture is dark the panel is thick and blocks light; where it's light the panel is thin and glows. With nothing behind it, it looks like a plain white relief; hold it to a window or put a light behind it and the photo appears. They were carved in porcelain in the 1800s; a 3D printer makes them from any photo.
> **For a good one:** a photo with clear contrast and a simple background; white or natural PLA (colours and silk scatter light); printed standing up, slowly, at 0.12 mm layers, solid (100% infill); a light 2–5 cm behind it. Try a small one first.

**The generator** ([example](../../spec/examples/generator/lithophane-flat.json)):
- **Photo:** pick from Photos (or the camera); crop on the device; greys with contrast and brightness, a live backlit preview (the panel lit from behind, rendered from thickness). Nothing leaves the device.
- **Shapes:** flat (with feet, a hanger, or none), curved (arc of x°, stands by itself), cylinder (lamp, with a base ring for a tea-light or LED puck), night-light panel (sized to a common frame), heart; more later (globe, candle holder).
- **Settings:** width (height follows the crop), thickest 3.0 mm, thinnest 0.8 mm (0.6 possible; our default leans safe for a Bowden printer), detail 0.2 mm per pixel, frame, negative, mirror.
- **Rules:** thinnest ≥0.6 mm (warning below); ≥0.6 mm between thinnest and thickest; the panel fits the bed standing up (height ≤ printer Z − margin); tall thin panels get a brim suggestion.
- **Print advice it hands the plate:** upright (the recipe already rotates it), 0.12 mm layers, 100% infill, slow outer walls (~30 mm/s), brim on flat and arc shapes, white PLA. Advice, not locks.
- **Mesh:** a height-map grid (one vertex per pixel, two triangles per cell, flat back, closed sides), not booleans; a 100 × 75 mm panel at 0.2 mm is 500 × 375 = ~375k triangles, fine for the device; simplified in flat areas.

## 7. The flat image print
A picture as a flat colour print (keychain, coaster, badge, logo, sticker-like magnet), on one nozzle.
- **Input:** a photo or a drawing (logos, kids' drawings, pixel art) from Photos or the camera; crop; *remove background* (Vision on iOS; Android's equivalent later; both optional since results differ by platform, the mask is saved as an input so the rebuild is the same).
- **Colours:** reduce to 2–4 colours (k-means in CIELab, deterministic seed), each matched to a filament from the person's spools (or picked); the person can merge or recolour regions by tapping them.
- **Shapes from colours:** each colour's region is traced into outlines (VTracer-style, MIT, ported or reimplemented), simplified to the detail setting, islands smaller than ~1 mm² dropped or merged into a neighbour, features under 0.8 mm thickened.
- **Two ways to stack:**
  - **Bands by height (one nozzle, default):** colour 1 is the base (all of the shape, 1.2–2 mm), colour 2 rises 0.6 mm above in its regions, colour 3 another 0.6 mm, and so on; light colours higher or lower by choice. One swap per colour, listed by layer.
  - **Side by side (multi-material printers):** each colour a separate part in the same 3MF, all flush; for AMS-type printers. Labelled "multi-material printers only".
- **Pieces and size:** width, thickness, outline (an outer border in a chosen colour), ring hole or magnet pocket; split into tiles for big pictures (with filament pegs).
- **Not HueForge:** filament painting (many thin layers, light passing through stacked colours, TD per filament) is wave 3. This is the flat, few-colour print that works well on an Ender.

## 8. One format and where the geometry runs
### 8.1 The generator file
Draft schema: [`spec/generator.schema.json`](../../spec/generator.schema.json); examples: [keychain](../../spec/examples/generator/text-keychain.json), [lithophane](../../spec/examples/generator/lithophane-flat.json).
- **Parameters:** `number`, `integer`, `boolean`, `choice` (values with titles), `text`, `font`, `image`, `colour`; `min`, `max`, `step`, `unit` (mm, deg, percent, count), `group`, `title`, `description` (the AI reads it), `visibleWhen`, `advanced`. A superset of templates format 1, so migrating is mechanical.
- **Derived values and rules:** small expressions (arithmetic, comparisons, `a ? b : c`, `min max abs floor ceil round sqrt sin cos clamp len`, and a node's bounds such as `glyphs.max_x`), evaluated in double precision, with no loops or recursion. Rules are errors (block the build) or warnings, each pointing at the settings to change.
- **Recipe:** a CSG program (`csg-program` format 2) plus the core's recipe level (`kernel: "1.0"`). Format 2 adds, beside today's ops:

  | Group | Ops |
  |---|---|
  | 2D shapes | `rect2d` (with corner radius), `circle2d`, `polygon2d`, `text2d` (font, size, spacing, alignment, per-letter tweaks, shaping), `offset` (round, miter, square), `hull2d` |
  | 2D to 3D | `extrude` of 2D children (with optional twist and scale), `revolve` of 2D children, `heightmap` (image → relief), `imageRegions` (image → coloured 2D regions) |
  | Patterns | `repeat` (count and step, or a grid), `mirror` copies |
  | Making it printable | `chamfer` and `fillet` on extrusions' top and bottom edges, `pegHoles` (along a cut face, with clearance), `splitForBed` (rotate, cut, number the pieces), `explode` (one part per connected piece), `brailleCells` |
  | Control | `when` on any node (skipped when false), `frame` and other named shape helpers kept small |

- **Outputs:** which nodes become files (and with `explode`, one file per piece), their names and colours, conditional on settings.
- **Printing advice:** orientation, supports, layer height, infill, colour changes (heights as expressions), notes.
- **Presets:** named values shipped with the generator; people's own presets use the same shape.
- **Where they live:** generator files in forge `design/generators/<id>.json` (CC BY 4.0, D-23), next to `design/templates/` which they replace; the apps bundle them and their tests read them (D-29).

### 8.2 The same mesh everywhere
| Option | For | Against |
|---|---|---|
| **A. Each app writes geometry natively** (today's template plan) | Quick to start in Swift | Three implementations, three font stacks: the same values stop giving the same model |
| **B. One portable core, linked everywhere** *(recommended)* | One implementation; same fonts, same shaping, same Manifold; conformance tests prove it | A native library to build for each platform; WebAssembly build of C++ |
| C. OpenSCAD everywhere (native or wasm) | Reads `.scad` and the BOSL2 world | GPL-2.0 (no store build, no MPL packages, D-38), slow on a phone, a code interpreter in the app |
| D. Generate on a server | No device work | Against D-24; hosting; offline doesn't work |

**The core (B):** recipe evaluation, expressions and rules; text (HarfBuzz shaping and outlines, adaptive Bézier flattening to 0.02 mm); images (greys, contrast, quantising, tracing, height maps); printability checks (watertight, stroke test, bed fit, overhang estimate); splitting and pegs; mesh output (3MF with parts and colours, STL). Manifold 4.x (Apache-2.0, pinned) does the solid and 2D work. Licence MPL-2.0 like the other portable packages (D-23); no GPL code in it.

**Language: a spike decides** between (1) **Rust** with Manifold's C API (fits D-55, "the app links one combined Rust library", and D-53's shared Rust; rustybuzz and ttf-parser are MIT/Apache Rust ports of HarfBuzz's shaping and outline reading), (2) Rust with the pure-Rust Manifold port (manifold-rust, Apache-2.0; easiest WebAssembly, but young), and (3) **C++** (Manifold and HarfBuzz are C++; Swift and Kotlin via a C API; Cadova + Apus prove the Swift side). Measure: build for iOS, Android (NDK) and WebAssembly; the keychain and lithophane examples' time on an A17 Pro and a mid-range Android; identical meshes across the three. **Rust is the choice** (Alex, matching D-55); the spike only checks how to bind Manifold (its C API or the Rust port) and that WebAssembly and Android builds work.

**SCAD files later:** no hub yet, and Alex may write a SCAD implementation of our own. A clean-room reader of the OpenSCAD language (the language isn't GPL, OpenSCAD's code is) that turns `.scad` into this format's recipes would let Customizer files and BSD-licensed libraries such as BOSL2 run on the device; the recipe ops already mirror OpenSCAD's. Not planned yet.

**Determinism** (the same values give the same mesh, byte for byte where the platform allows; lessons from the Originals script: Manifold 4.0 takes circle quality per call, and polygons must be forced counter-clockwise or they read as holes):
- Same core version, same Manifold version, same font files (by SHA-256), same generator version, and the inputs' hashes (photos after cropping, masks).
- Manifold run single-threaded for generator builds; no fused multiply-add contraction in the core; our own `sin`/`cos` (or a pinned libm) rather than the platform's; quantising and k-means with fixed seeds and orders.
- Output canonicalised: vertices welded and rounded to 1 µm, triangles sorted, so a mesh hash is comparable.
- **Conformance set** in `spec/examples/generator-vectors/`: generator + values → expected mesh hash, volume, bounds and piece count. Every platform's CI runs it, like the slicer conformance kit (D-41). Where float differences can't be avoided (WebAssembly libm), the check falls back to volume, bounds and Hausdorff distance under 1 µm, and says so.

### 8.3 Saved models, presets and provenance
- **A made model** is saved into its project as a new iteration (D-12, `data-layout.md`): `v004 Mia keychain/` with `Mia keychain.3mf` (parts, colours, swap heights), `.stl` per part on request, and **`generator.json`**: generator id, version and SHA-256 of the definition; core version; all values; inputs (the cropped photo kept as `inputs/photo.heic`, its hash, the preparation); fonts by id, version and hash; outputs with their hashes; app and date. `forge.json`'s iteration names `source: generator:text-keychain`. The same record goes into the 3MF's metadata (D-42, spike S17). A schema `spec/generator-run.schema.json` follows this plan.
- **Reopening** a generated model opens the generator with those values; a change saves a new iteration. If the generator's version moved on, the old version rebuilds as it was (generator files are kept per version) or the person upgrades it, seeing the difference.
- **Presets:** each generator ships a few; people save their own (*Save as preset*), kept in the app's settings and synced with iCloud key-value storage (a few kB each), exportable as a small `.tfpreset` (JSON) file to share. A preset holds no photo, only settings.
- **Licence of outputs:** what a person makes with a generator is theirs to use, share or sell. Generator definitions are CC BY 4.0; fonts' OFL doesn't restrict the shapes made from them. **Every Original stays CC BY-NC-SA, presets included** (Alex, 2026-12-12; D-23): the Original as listed, its files and picture, can't be sold. What someone makes in the Templates editor is theirs, whether they started from scratch or from a preset Original's *Customise*.

## 9. In the app
**Where:** in **Create**, not a new tab. Create's job is "make something new, from the camera, from words, or both" (navigation plan §3); generators are a third way in, from settings. A tab of its own would split making in two and push Search or Printer out of the bar.
- **The typing page** (navigation plan §5): its starter chips (*Hook · Box · Bracket*) are templates; below them a **Templates** row: Text · Box · Gridfinity · Lithophane · Image print · *All*.
- **The camera page:** in *Part*, a template match proposes a generator with the measured values (as today's *Suggest a template*); after a photo, the photo's menu offers **Make a lithophane** and **Make an image print**. The ＋ menu gets **New from settings…** beside *Import* and *Test cube*.
- **Discover:** Originals that are presets open with **Customise**: a catalogue item's optional `generator {id, version, values}` (in `spec/catalog-item.schema.json` with this plan) sits beside its prebuilt `encoding`, so the STL works offline and before the core exists, and *Customise* appears once it does. When a generator lands, the Originals script's version of that model becomes a check that the generator gives the same mesh. Candidate presets from the Originals plan (forge#91): Gridfinity bins and a 4×4 baseplate, condition rings, initiative sliders, name tag, lithophane frame; a *Make your own* shelf shows a few generators with presets ("Name keychain", "Gridfinity bin 2×1").
- **Search:** generators appear in results ("keychain" → the Text generator's Keychain style) and as a Browse tile.
- **AI:** `create.fill-template` reads the generator list; "a keychain that says Mia in a joined script" → Text, Keychain, `name = "Mia"`, `font = pacifico`. The generator's checks still apply.
- **Shortcuts and Siri:** an App Intent "Make a name keychain" with text and font (D-51's "your assistant drives Thingforge").

**The gallery** (iPhone, compact width):
```
┌─────────────────────────────┐
│ ‹ Create        Templates    │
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
**A generator** (iPhone): the 3D preview on top (ViewportKit, D-56), settings in a sheet with detents like the plate, a status row that is always visible.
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
│ Colours   Two, swap at 2.4  │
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
│ ⚠ "e" stroke 0.7 mm at small joins: Thicken  │ Colours One           │
│                                              │ [Save]  [Open on plate]│
└──────────────────────────────────────────────┴───────────────────────┘
```
- **Every layout class** (D-25): compact puts settings in the sheet; medium and up use the inspector; compact height (landscape phone) puts the preview left and settings right.
- **Rebuilds** happen as sliders move (debounced, off the main thread); a heavy rebuild (a big lithophane) shows the last mesh dimmed with a progress ring, never a blank.
- **Open on plate** hands the parts, colours and swap heights to the plate (Workspace) for slicing; **Save** writes the iteration and `generator.json` into a project (the navigation plan's *Save to* row).

## 10. Fonts and licences
**Bundle about 16 fonts**, OFL 1.1 or Apache-2.0 (D-23 check per font, licence files in `third_party/fonts/<family>/` and on the Licenses screen; Reserved Font Names respected, fonts never sold alone). The same files on every platform; total ~3–5 MB (subset to Latin, Latin Extended, Greek, Cyrillic for size).
| Group | Fonts | Licence | Why |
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

**Other third-party pieces to check before they land:** HarfBuzz (Old MIT) or rustybuzz/ttf-parser (MIT/Apache-2.0); Manifold (Apache-2.0); a QR encoder (permissive, for example the `qrcode` Rust crate, MIT/Apache-2.0, to verify); VTracer (MIT) if ported. Never: OpenSCAD, Potrace, NopSCADlib, boxes.py, gridfinity_extended, text2stl.

## Steps, in order
| # | Step | Issue | State |
|---|---|---|---|
| 1 | This plan, research and D-61 draft; all questions answered (2026-12-13) | forge#90 | done |
| 2 | Spike: binding Manifold from Rust (C API or the Rust port) for iOS, Android and WebAssembly; keychain and lithophane timed | to open (forge-ios) | not started |
| 3 | Format: `generator.schema.json` final, `csg-program` format 2 (generator ops), `generator-run.schema.json`, conformance vectors | to open (forge) | not started |
| 4 | **Wave 1:** the core (wave-1 ops, checks, 3MF); Templates in Create (gallery, editor on iPhone and iPad, presets, save and reopen, *Open on plate*, swap list); the 7 templates and 7 shapes built for real; the font picker | to open (forge-ios) | not started |
| 5 | AI and Shortcuts read templates; Discover's *Customise* | to open | not started |
| 6 | **Wave 2** (core settings only): Fit test, Text (name plate, keychain), Box, Gridfinity bin, Mini bases | to open | not started |
| 7 | **Wave 3:** Lithophane (with its guide), Image print; then *later* (text extras, baseplates, coaster, stencil, Braille, QR, cookie cutter, the long tail, filament painting) once wave 2 has shipped and been printed | later | not started |
| 8 | Android and web get the core (with the Android app, D-29) | later | not started |

## How we'll know it's done
- Wave 2: typing "Mia", picking Pacifico and tapping *Open on plate* gives a one-piece keychain, sliced, in under a minute, offline.
- Later: a 300 mm "HECK" in Lobster splits into pieces that each fit 225 × 225 mm, with filament-peg holes that take 1.75 mm filament snugly after the fit test.
- Later: a 280 × 200 mm drawer gets baseplates in pieces that fit the bed and bins that drop in.
- Wave 3: a lithophane from a photo prints upright and shows the picture with a light behind it.
- The conformance vectors give identical mesh hashes on iPhone and the Mac (and Android and WebAssembly when they come).
- A saved model reopens with its settings; changing one saves a new iteration.

## Alex's answers (2026-12-12)
Name: **Templates**. Wave 1 = Create's screens, wave 2 = every generator. Mini bases: researched (wave 2 row 5). Fonts: the 16, with previews, plus the device's own; no importing yet. `M600` vs `PAUSE`: explained in §5.2, Thingforge detects it. Braille: Grade 1. Core: Rust. SCAD: maybe, perhaps our own reader. Filament painting: wanted, sized in §4. Originals, presets included, keep CC BY-NC-SA.

## Decided 2026-12-13 (Alex delegated to the coordinating session)
Guideline: nothing overly complex for now. Filament painting moves to *later*, with no work planned until the simple generators have shipped and been printed. Wave 2 order: Fit test → Text (name plate and keychain first; stencils, Braille and multi-colour later) → Box → Gridfinity bin → Mini bases; Lithophane and Image print in wave 3. Each first version keeps to its core settings. Building waits until after the navigation checkpoint and TestFlight. No open questions remain.
