# Plan: Originals worth printing ([h3ckman/forge#91](https://github.com/h3ckman/forge/issues/91))

**Status:** in progress (started 2026-12-12): fifteen built; the third batch (fit test, Gridfinity, dice tower, condition rings, initiative tracker, planetary fidget) chosen for Alex: varied, D&D-leaning, chunky at 0.20 mm · **Updated:** 2026-12-18 (the geometry core named per D-61)

**Goal:** Discover's Originals row ([`catalog/originals.json`](../../catalog/originals.json)) holds 15 to 25 of our own models people want to print first: useful things, tests that are fun, print-in-place mechanisms, desk organisers, D&D accessories, vases, detail showcases. Each one is our own design (CC BY-NC-SA 4.0, D-23), rebuilt from [`catalog/originals/build.py`](../../catalog/originals/README.md), with a picture and Orca's print time and weight at the reference settings (Ender-3 Pro, 0.4 mm, PLA).

## How they're made
- **One script, on Manifold:** `catalog/originals/build.py` has a function per model, on the same geometry kernel the apps use on the device (the core in sampo-3d, D-61 option A), so a model can later move into the app as a generator's preset or a CSG program and become adjustable. It checks every part is a closed solid on Z = 0 that fits the bed, writes the 3MF and renders the picture, and fills the item's file, size, checksum and picture fields.
- **Numbers from slicing:** `slice.py` slices each one with OrcaSlicer 2.5.3's CLI (Ender-3 Pro preset, Klipper, Generic PLA) and writes `printing.time` and `weight`. Estimates until printed (`printing.tested`).
- **Files like Featured's:** items point at the 3MF and PNG in this repo on GitHub (`encoding`, `image`), so the apps download them the same way they download Featured's NASA models. forge-ios's Originals provider allows downloads for this ([h3ckman/forge-ios#132](https://github.com/h3ckman/forge-ios/issues/132)).
- **With the generators plan** (`docs/plans/generators.md`, in progress in another session): items marked *G* below are natural presets of a generator (text, boxes, lithophanes). Built here first as fixed models; when the generator lands, the item becomes a preset of it.

## What people print first
New owners print a calibration cube or a first-layer test, then something small and useful: cable clips, an Allen-key holder, a phone stand, a bag clip. A Benchy-style torture test is a poor first print: long, and it shows problems a beginner can't fix yet. Showcase prints that make people say "a printer made that" are print-in-place mechanisms (gears, hinges, articulated toys), single-wall vases, and fine textures. Gridfinity bins are the most-printed organiser format; the grid is an open standard (42 mm cells, 7 mm height units), so we can make compatible bins with our own geometry. For D&D: bases, terrain, dice towers and trays, and condition markers. Sources: [All3DP, first steps](https://all3dp.com/first-steps-new-3d-printer/), [It's FOSS, first five prints](https://itsfoss.gitlab.io/post/the-first-5-things-i-printed-after-getting-my-3d-printer-and-what-id-skip-now), [Creality, beginner ideas](https://www.creality.com/blog/best-3d-printing-ideas-for-beginner), [Gridfinity specification](https://www.printables.com/model/417152-gridfinity-specification).

## The list
Times and weights for the built ones are Orca's; the rest are estimates at the reference settings (0.12 mm unless noted). Supports: none for all of them, by design.

| # | Model | One line | Why it's good | Time, PLA | How it's built |
|---|---|---|---|---|---|
| 1 | **Flagstone mini bases** ✅ built | Six round bases (4 × 25 mm, 2 × 32 mm), raised flagstone tops, every stone different | D&D, shows off 0.12 mm detail, fast | 1 h 32 min, 10 g | Voronoi stones on a bevelled plinth |
| 2 | **Twisted vase** ✅ built | 16 cm, seven lobes turning a third of a turn, one wall | Vase mode showcase (SlicerKit 0.2.0 fixed vase slicing) | 2 h 16 min at 0.20 vase, 32 g | Lobed profile, twisted and swelled |
| 3 | **Cable clips** ✅ built | Four stick-on clips for 4, 6, 8, 10 mm cables | The classic useful first print | 40 min, 4 g | Extruded profile, printed on its side |
| 4 | **Gridfinity-compatible bins** ✅ built *G (boxes)* | A 1×1 and a 2×1 bin, 3 units tall, with a front scoop, no stacking lip | Most-printed organiser; useful for the printer's own tools | 2 h 10 min for both, 29 g | Open-standard grid, our profile |
| 5 | **Gridfinity-compatible baseplate** ✅ built *G (boxes)* | 3 × 3 cells (126 mm), light frame | Pairs with 4 | 1 h 2 min, 10 g | Same |
| 6 | **Fit test** ✅ built | Five pegs printed in place in holes 0.1 to 0.5 mm looser, clearances engraved | Tells you the clearance your printer needs for print-in-place | 1 h 3 min, 10 g | Plate, pegs, engraved numbers |
| 7 | **Planetary fidget** ✅ built | Sun, three planets and a ring, herringbone, printed in place, 71 mm | The showcase "it came off the bed moving" print | 3 h 2 min, 21 g | Involute gears, 0.40 / 0.50 mm clearance, checked in the build |
| 8 | **Hinged trinket box** | Small box with a print-in-place pin hinge and a snap lid; holds a d20 set | Print-in-place hinge, useful at the table | ≈3 h, 30 g | Box, knuckle hinge |
| 9 | **Dice tower** ✅ built | 16 cm, three 45° baffles, a tray; prints as two halves lying flat, pegged and glued | Big D&D showcase, no supports | 7 h 23 min, 89 g | Built whole, split, laid on its outer walls |
| 10 | **Hex dice tray** ✅ built | 130 mm across the flats, rounded inside edge, flat floor for a felt insert | Quick table accessory | 4 h 20 min at 0.20, 58 g | Hex with a hulled fillet |
| 11 | **Condition rings** ✅ built *G (text)* | Six rings for 25 mm bases with bold raised words (prone, stunned, poisoned, blinded, charmed, frightened) | Fixes a real table annoyance | 1 h 33 min for six, 14 g | Ring with text bent round it |
| 12 | **Initiative tracker** ✅ built *G (text)* | A grooved bar and eight numbered tabs that stand in turn order | D&D organiser | 5 h 55 min, 70 g | Hollow bar, tabs printed flat |
| 13 | **Stone floor tiles** | 2 × 2-inch dungeon floor tiles on the 1-inch grid, flagstone tops, interlocking | Terrain from the same stone generator as 1 | ≈2 h per tile, 25 g | Voronoi stones, clip joints |
| 14 | **Arch bridge** | A little stone bridge that steps overhangs 30° to 70° and bridges up to 40 mm | A calibration test that ends up as terrain | ≈1 h 30 min, 15 g | Arch, stepped overhangs |
| 15 | **Phone and tablet stand** ✅ built | Holds a phone or tablet in its case at 65°, cable slot in the lip | Useful, everyone needs one | 4 h 6 min at 0.20, 44 g | Side profile extruded 62 mm, printed on its side |
| 16 | **Bag clip** ✅ built | 104 mm, ridge and groove jaws, a flexing loop and a hook, printed closed in one piece | Useful, print-in-place, prints flat | 1 h 11 min, 8 g | One profile, 0.45 mm gaps |
| 17 | **Hex key rack** ✅ built | Hexagonal sockets for 1.5 to 6 mm keys, 0.3 mm loose, smallest to largest | A home for the printer's tools | 1 h 58 min at 0.20, 21 g | Block with hex sockets |
| 18 | **Desk hooks** | Three tape-on hooks for headphones, keys and cables | Useful; strong because printed on its side | ≈1 h, 12 g | Extruded profile |
| 19 | **Gyroid sphere** ✅ built | A 50 mm ball of gyroid lattice on a flat foot | Math art that shows clean overhangs and 0.12 mm layers | 4 h 47 min, 17 g | Manifold level set cut by a sphere |
| 20 | **Thingforge test cube** | 20 mm cube with X, Y, Z marked and a fine-detail face (0.4 mm pins, 0.2 mm steps) | A calibration cube you can read, replaces the plain one | ≈35 min, 4 g | Cube with engraved marks |
| 21 | **Name tag** *G (text)* | A keyring tag with a name in raised letters | Personal; a first gift print | ≈30 min, 4 g | Text on a rounded plate |
| 22 | **Lithophane frame** *G (lithophane)* | A stand-up frame for a photo lithophane | Shows what 0.12 mm does with light | ≈4 h, 25 g | From a photo, in the generator |

## Questions for Alex
- **Which ones next?** Left: 8 (hinged box), 13 (stone floor tiles), 14 (arch bridge), 18 (desk hooks), 20 (test cube), 21 (name tag), 22 (lithophane frame).
- **The plain shapes** (cylinder, round spacer, hex prism, cone, pyramid) stay adjustable parts, but they're not things people want to print from Discover. Since 2026-12-21 all seven simple shapes are presets of the geometry core's Basic Shape generator (`generator: basic-shape`, [h3ckman/forge#212](https://github.com/h3ckman/forge/issues/212)), which ships in Sampo3D's next release. Move them to Create's parts once the app reads the presets ([h3ckman/forge-ios#377](https://github.com/h3ckman/forge-ios/issues/377)), and keep only the calibration cube and first-layer square in the row?
- **Files on GitHub or in the app?** Originals with files download from this repo like Featured does, so the app doesn't grow. Bundling them would make them work offline: as 3MF they're 10 KB to 0.8 MB each, the gyroid sphere 3.5 MB.

## Steps, in order
| # | Step | Issue | State |
|---|---|---|---|
| 1 | Build script, slicing script, three examples, forge-ios downloads them | forge#91 | done |
| 2 | Five more: phone stand, bag clip, hex key rack, dice tray, gyroid sphere; 3MF files; build.py writes the generated item fields | forge#91 | done |
| 3 | Third batch: fit test, Gridfinity bins and baseplate, dice tower, condition rings, initiative tracker, planetary fidget; bold text from DejaVu Sans | forge#91 | done |
| 4 | `generator` on the presets: ids in (`fit-test`, `gridfinity-bin`, `gridfinity-baseplate`, `condition-ring`), values empty until each generator's definition names its parameters | forge#91 | ids done; values wait for the definitions |
| 5 | Test-print the first ones on the Ender (with Alex) and mark them `tested` | | not started |

## How we'll know it's done
- `uv run catalog/originals/build.py` rebuilds every model without errors and `tools/spec/check.py` passes.
- Discover's Originals row shows the models with pictures, and **Open** and **Add to Projects** work for each.
