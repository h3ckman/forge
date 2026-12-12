# Plan: Originals worth printing ([h3ckman/forge#91](https://github.com/h3ckman/forge/issues/91))

**Status:** in progress (started 2026-12-12): eight built (the three examples, then five Alex asked for: useful and varied); the rest wait for a pick · **Updated:** 2026-12-12

**Goal:** Discover's Originals row ([`catalog/originals.json`](../../catalog/originals.json)) holds 15 to 25 of our own models people want to print first: useful things, tests that are fun, print-in-place mechanisms, desk organisers, D&D accessories, vases, detail showcases. Each one is our own design (CC BY-NC-SA 4.0, D-23), rebuilt from [`catalog/originals/build.py`](../../catalog/originals/README.md), with a picture and Orca's print time and weight at the reference settings (Ender-3 Pro, 0.4 mm, PLA).

## How they're made
- **One script, on Manifold:** `catalog/originals/build.py` has a function per model, on the same geometry kernel the apps use on the device (DesignKit, D-51), so a model can later move into the app as a template or a CSG program and become adjustable. It checks every part is a closed solid on Z = 0 that fits the bed, writes the 3MF and renders the picture, and fills the item's file, size, checksum and picture fields.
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
| 4 | **Gridfinity-compatible bins** *G (boxes)* | 1×1, 2×1, 2×2 bins in 3 and 6 units, with a label shelf | Most-printed organiser; useful for the printer's own tools | ≈1–3 h each, 15–45 g | Open-standard grid, our profile |
| 5 | **Gridfinity-compatible baseplate** *G (boxes)* | 4 × 4 cells (168 mm), fits the bed | Pairs with 4 | ≈3 h at 0.20, 60 g | Same |
| 6 | **Fit test** | A plate of pegs in holes from 0.1 to 0.5 mm clearance, each loose when it prints | Tells you which clearance your printer needs for print-in-place; fun to snap free | ≈35 min, 6 g | Pegs, holes, number marks |
| 7 | **Planetary fidget** | A print-in-place planetary gear spinner, 50 mm | The showcase "it came off the bed moving" print | ≈2 h, 18 g | Herringbone gears, 0.3 mm clearances |
| 8 | **Hinged trinket box** | Small box with a print-in-place pin hinge and a snap lid; holds a d20 set | Print-in-place hinge, useful at the table | ≈3 h, 30 g | Box, knuckle hinge |
| 9 | **Dice tower** | Three parts that stack without supports or glue, 45° baffles, a tray at the foot | Big D&D showcase | ≈9 h at 0.20, 140 g | Panels with baffles, dovetails |
| 10 | **Hex dice tray** ✅ built | 130 mm across the flats, rounded inside edge, flat floor for a felt insert | Quick table accessory | 4 h 20 min at 0.20, 58 g | Hex with a hulled fillet |
| 11 | **Condition rings** *G (text)* | Rings that slip over a 25 mm base with a raised word (prone, stunned, hidden…) | Fixes a real table annoyance; detail | ≈1 h for eight, 6 g | Ring with embossed text |
| 12 | **Initiative tracker** *G (text)* | A rail with numbered sliding markers that clip on a DM screen | D&D organiser | ≈2 h, 25 g | Rail and sliders, 0.3 mm fit |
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
- **Which ones next?** Suggested batch: 4 and 5 (Gridfinity), 6 (fit test), 7 (planetary fidget), 9 (dice tower), 11 (condition rings), 20 (test cube).
- **The plain shapes** (cylinder, round spacer, hex prism, cone, pyramid) stay adjustable parts, but they're not things people want to print from Discover. Move them to Create's parts once the generators land, and keep only the calibration cube and first-layer square in the row?
- **Files on GitHub or in the app?** Originals with files download from this repo like Featured does, so the app doesn't grow. Bundling them would make them work offline: as 3MF they're 10 KB to 0.8 MB each, the gyroid sphere 3.5 MB.

## Steps, in order
| # | Step | Issue | State |
|---|---|---|---|
| 1 | Build script, slicing script, three examples, forge-ios downloads them | forge#91 | done |
| 2 | Five more: phone stand, bag clip, hex key rack, dice tray, gyroid sphere; 3MF files; build.py writes the generated item fields | forge#91 | done |
| 3 | Alex picks the next batch; build them | forge#91 | waiting |
| 4 | Test-print the first ones on the Ender (with Alex) and mark them `tested` | | not started |

## How we'll know it's done
- `uv run catalog/originals/build.py` rebuilds every model without errors and `tools/spec/check.py` passes.
- Discover's Originals row shows the models with pictures, and **Open** and **Add to Projects** work for each.
