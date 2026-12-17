# Icons: Thingforge's own symbols

Thingforge's domain symbols (nozzle, hot end, spool, layers, bed mesh…) and the flat Thingforge glyph, drawn from scratch in Apple's custom-symbol template format, never modified from Apple's (forge-ios `docs/conventions/ui.md`, UI-37). Apple's own SF Symbols cover everything generic on Apple platforms, used by name; these exist only for what SF Symbols doesn't have. Plan: [`docs/plans/done/ui-overhaul/00-phase-0.md`](../../docs/plans/done/ui-overhaul/00-phase-0.md), "Symbols: Apple's, and ours".

## What's here

| Path | What it is | Who reads it |
|---|---|---|
| `build_symbols.py` | The source. Every symbol is a small Python function that draws it from simple geometry, as a function of the stroke width. Edit this, never the generated files | You |
| `templates/<name>.svg` | An SF Symbols custom-symbol template (template 5.0, the variable kind): three masters (Ultralight, Regular, Black at the small scale) with matching paths, so the SF Symbols app and Xcode interpolate all nine weights and three scales. Each layer carries its hierarchical level (also its palette slot), its multicolor color, its motion group and, where it has one, its variable-color threshold | The SF Symbols app (File › Import), Xcode |
| `svg/<name>.svg` | A plain master at Regular weight: one `<path>` per layer in `currentColor`, secondary layers at half opacity, `data-level` and `data-threshold` on each layer | Android (import as a vector drawable), the web |

The iOS app takes the templates unchanged as `.symbolset`s in forge-ios `Packages/ForgeUI/Sources/ForgeUI/Resources/Symbols.xcassets/`. Xcode compiles them into ForgeUI's bundle like any asset catalog (checked: all nine weights and three scales land in the package's `Assets.car`), and the app draws them with `Image(ForgeSymbol.spool)`, so every SwiftUI symbol modifier works on them: weights, scales, rendering modes, variable color and symbol effects.

## The set

| Name | Symbol | Levels: primary · secondary | Variable color |
|---|---|---|---|
| `forge.nozzle` | Nozzle with a drop of melt | body · melt | |
| `forge.hotend` | Heat sink, heater block and nozzle | body · heat sink and heater | |
| `forge.printhead` | The carriage on its rails, laying a bead | head · rails and bead | |
| `forge.bed` | Heated bed with three heat waves | bed · heat | the waves, left to right |
| `forge.buildplate` | A plate in perspective with a part on it | plate · part | |
| `forge.spool` | A spool; the filament is its own layer | spool · filament | |
| `forge.filament` | A strand of filament and its cut end | strand · cut end | |
| `forge.layers` | Five printed layers | layers | bottom up (print progress) |
| `forge.extruder` | Drive gear and idler gripping the filament | gears · filament | |
| `forge.caliper` | A vernier caliper | caliper · scale | |
| `forge.bedmesh` | A probed mesh, raised in the middle | frame · mesh | |
| `forge.zoffset` | The gap between nozzle and bed | nozzle and bed · gap | |
| `forge.support` | An overhang held up by supports | part · supports | |
| `forge.infill` | A wall around grid infill | wall · infill | |
| `forge.brim` | A part's footprint with brim lines | part · brim | |
| `forge.firstlayer` | The nozzle laying the first line | nozzle and bed · first layer | |
| `forge.gcode` | A document marked G | document · G | |
| `forge.modelfile` | A document with a cube | document · model | |
| `forge.scan` | A frame around a model, crossed by the laser | frame and laser · model | |
| `forge.enclosure` | A cabinet with a window and a status light | cabinet · door and light | |
| `forge.thingforge` | The Thingforge glyph: anvil and spark, flat | anvil · spark | |

Palette rendering colors by level, primary first: `forge.spool` in palette mode takes the spool's color first and the filament's real color second, which is how the apps show a loaded filament. Hierarchical rendering dims the secondary level. Multicolor uses each layer's own color (the melt, heater and bead in orange, the brand glyph's spark in orange on a gray anvil).

## Build

```bash
python3 design/icons/build_symbols.py                     # templates/ and svg/
python3 design/icons/build_symbols.py --ios ../forge-ios/Packages/ForgeUI/Sources/ForgeUI/Resources/Symbols.xcassets
python3 design/icons/build_symbols.py --preview /tmp/symbols   # a contact sheet (needs rsvg-convert and ImageMagick)
```

The script needs only Python 3. It checks that the three masters of every symbol match point for point (they must, to interpolate) and fails if they don't. Commit the script and both generated folders together, and the `.symbolset`s in forge-ios in the same change.

## Import and refine in the SF Symbols app

1. Open the SF Symbols app (from Apple's developer site), choose File › Import, and pick a file in `templates/` (or drag several in). The app validates the template; one that imports opens in Custom Symbols with all nine weights.
2. Check it beside Apple's symbols in the gallery and inspector: weights, the three scales, and each rendering mode (monochrome, hierarchical, palette, multicolor), variable color on `forge.bed` and `forge.layers`, and the animations in the Animation tab.
3. Refine there when a shape needs an eye the script can't give: optical adjustments, Draw on/off guide points, custom annotations. Then export the template (File › Export Template, the latest template version) and either
   - bring the change back into `build_symbols.py`, so the geometry stays the source, or
   - if the refinement can't be expressed in code, say so in the symbol's entry in the script and keep the exported template as that symbol's source from then on.
4. Rebuild with `--ios` and look at the symbol in the forge-ios Gallery: Foundations › Symbols and the `kit.custom-symbols` entry.

Drawing rules, so they sit beside Apple's: one idea per symbol, read at 17 pt; strokes at the weight of SF Symbols' own outlines; round caps and joins; centered on the cap height like a letter; secondary detail in a secondary layer, so hierarchical rendering gives depth and palette gives color. No text except a single letter where the thing is a file type (`forge.gcode`).

## License

- The domain symbols (`forge.nozzle` through `forge.enclosure`), their templates and plain SVGs are **CC BY 4.0**, like the rest of `design/` (D-23): anyone can use them, with credit to the Thingforge authors.
- **`forge.thingforge` is the Thingforge glyph, part of the brand, and not licensed** (all rights reserved, D-23, D-58, [`../brand/NOTICE.md`](../brand/NOTICE.md)). Forks drop it.
- `build_symbols.py` is **MPL-2.0**, like forge's other tools.
- Every symbol is drawn from scratch by the script; none is traced from or modified from Apple's SF Symbols, whose license allows them only as Apple's own (rule 37). The template's guides use our own drawn reference letter, not Apple's.
