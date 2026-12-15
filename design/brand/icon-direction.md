# Icon direction: Thingforge

_Status: v2, 2026-12-12 (the spark). Product name **Thingforge** (App Store: "Thingforge: Make It Real", [D-58](../../docs/decisions/D-58-thingforge-name.md)). The artwork and how it's built: `icon/README.md`. Colour roles for the app: `color-roles.md`._

## What the icon says
- **One-line idea:** a steel anvil at the moment of the strike: a spark bursts from its face. Something is being made right now.
- **Mood:** a solid, well-made workshop tool with one burst of heat. Confident and energetic, not flashy.
- **One appearance:** a dark icon, the same in light and dark mode. The `.icon` sets the graphite fill for Dark explicitly, because iOS 27 otherwise swaps in a neutral near-black. iOS makes the tinted and clear looks from the layers, with the spark as the brightest part.

## The design
- **Anvil:** a classic blacksmith's anvil, horn to the left, faceted like machined steel: lighter top faces, darker sides. It spans about 77% of the width, centred, sitting a little below the middle so the spark has room above.
- **Spark:** a many-pointed burst at the strike point on the face, a little right of centre: a near-white core, yellow, then ember-orange rays, with a few flying fragments. It's the first thing the eye hits and still reads as a star at 58 px.
- **Heat:** a soft ember glow behind the spark, and warm light from it falling on the anvil's face and right side.
- **Background:** deep blue graphite, `#2A3342` (top) to `#171E27` (bottom).
- **Glass:** off. The artwork carries its own shading; iOS's Liquid Glass on top would double it.

## Decisions along the way
- **v1, the layered anvil (2026-12-11):** an anvil built from four print layers cooling from ember to steel, with a hot line being laid. Dropped: the bands read as a diagram, and at Home Screen size they became stripes. "Layer" also undersold an app that scans, creates and prints. The artwork is kept in `icon/references/layered-anvil/`.
- **Flat anvil with a spark:** clean and native, but the spark was lost below 87 px; a bigger burst fixed that.
- **Faceted 3D anvil (chosen, Alex, 2026-12-12):** more presence and energy than the flat version. The polished round lightened the steel so its shape holds on the dark background at small sizes.
- **Why an anvil isn't a cliché here:** none of Bambu Handy, OrcaSlicer, PrusaSlicer, Cura, Creality Cloud, Printables, Thingiverse or Mobileraker uses an anvil or a spark, and the anvil ties directly to the name.

## Rules for any future change
- 1024 × 1024, square, full bleed. No rounded corners, text, frames or baked glass in the artwork.
- Nothing from other brands' marks (no printer shapes, no nozzle, no Apple glyphs).
- Change `icon/src/anvil.png` or `icon/src/spark.png` (aligned 1024 layers) or the constants in `tools/icons/build.py`, then rebuild; never edit the exports.
- It must still read at 29 pt and in the tinted and clear looks (check `icon/export/preview/preview.png`).

## Ideas for later
- **The spark as a motif:** "it's done" and "making it" moments: print complete, slice finished, the Live Activity and widgets.
- **Alternate icons** people can pick in the app: "Cold steel" (no spark), a light version, and a D&D variant with a d20 on the anvil. A few could come with the one-time unlock (D-38).
- A simplified anvil-and-spark symbol (our own SVG, in SF Symbols style) for the welcome screen and empty states.
- The icon printed layer by layer on the welcome, and a vector master of the layers: [research](../../docs/research/printed-icon.md).
