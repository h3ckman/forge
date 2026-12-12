# Icon direction: Thingforge

_Status: final v1, 2026-12-11. Product name **Thingforge** (App Store: "Thingforge: Make It Real", D-58); **Forge** stays the project and engine-family name. The artwork is in `icon/`; colour roles for the app are in `color-roles.md`._

## What the icon says
- **One-line idea:** the smith's anvil, built from print layers that cool from top to bottom. The newest layer is still hot, and it's being laid right now.
- **Mood:** a well-made workshop tool. Calm and precise, with one spot of heat. Trustworthy rather than flashy.
- **Native first:** a flat glyph, with iOS's Icon Composer adding the Liquid Glass, depth, light and corners. No custom bevels, chrome or baked effects. Light, dark, tinted and clear looks from day one.

## The design
- **Shape** (from the ChatGPT exploration): the face has a small step between the horn and the flat top, the horn tapers to a point on the left, and the right end is cut at an angle. Below it: the body (an inverted trapezoid), the waist (concave sides) and the base (a flared trapezoid). The gaps between layers are the layer lines.
- **Cooling gradient:** the layers run ember, bronze, grey, steel, hottest at the top.
- **Hot line:** a thin pale line along the top edge, ending in a small white-hot dot, with a soft warm glow behind the face.
- **Size:** the anvil spans about 78% of the width, optically centred.

| Part | Light | Dark |
|---|---|---|
| Background | `#F7F3EC` → `#E8E1D6` | `#2A2C31` → `#141517` |
| Glow | `#FF8A3D` at 16% | `#FF6B1A` at 32% |
| Hot layer (face) | `#FFD27A` → `#FF7A1F` → `#E0450C` | same |
| Body (bronze) | `#B8693C` → `#94553A` | `#C9784A` → `#A9643F` |
| Waist (grey) | `#5A5C60` → `#4A4C51` | `#8A8C92` → `#76787E` |
| Base (steel) | `#3E4756` → `#2F3743` | `#6F8299` → `#5C6E84` |
| Hot line, dot | `#FFF1C8`, `#FFF8E6` | same |

## Decisions along the way
- **Name:** Thingforge ([D-58](../../docs/decisions/D-58-thingforge-name.md)). The artwork was drawn under the working name Layersmith; the anvil fits "forge" as well.
- **Palette:** Ember & graphite, then the cooling gradient (ember, bronze, grey, steel). Chosen over "Steel & signal" and "Patina".
- **Kept:** the hot line and glow (the line doubles as the print-progress motif).
- **Tried and dropped:** print layer lines across every layer, and a stair-stepped horn. Both were too busy.
- **Why an anvil isn't a cliché here:** it's built from print layers and coloured by temperature. None of Bambu Handy, OrcaSlicer, PrusaSlicer, Cura, Creality Cloud, Printables, Thingiverse or Mobileraker uses an anvil, layer bands or this palette.

## Rules for any future change
- 1024 × 1024, square, full bleed. No rounded corners, text, shadows, glass or gloss in the artwork.
- Nothing from other brands' marks (no printer shapes, no nozzle, no Apple glyphs).
- Change `icon/src/*.svg`, then run `tools/icons/build.py`; never edit the exports.
- It must still read at 29 pt and in the tinted and clear looks (check `icon/export/preview/preview.png`).

## Ideas for later
- **Alternate icons** people can pick in the app: "Cold steel" (no heat), "Patina", and a D&D variant with a d20 on the anvil. A few could come with the one-time unlock (D-38).
- **The hot line as a motif:** print progress in the Live Activity, the Dynamic Island, widgets and the Printer tab, plus a first-launch animation where the anvil builds itself layer by layer.
- A custom anvil symbol (our own SVG, in SF Symbols style) for the welcome screen and empty states.
