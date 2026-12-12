# Notice: brand assets

_Status: current as of 2026-12-12. List every third-party asset (font, image, icon, sound) used in `design/brand/` here, with its licence (D-23, D-38)._

## Third-party assets
None. The icon uses no fonts, stock images, icon sets or Apple SF Symbols.

## How the artwork was made
| Item | Made with | Notes |
|---|---|---|
| `icon/src/anvil.png`, `icon/src/spark.png` (the shipped artwork) | Google Gemini image generation, prompted by Alex (2026-12-12) | Gemini's anvil-only and spark-only layers, matching the polished master (`references/10`). **To confirm (Alex):** Google's current terms allow commercial use of these outputs; note the result here. |
| `icon/references/06`–`10` | Google Gemini, prompted by Alex | The rounds that led to the shipped artwork. Exploration only |
| `icon/references/layered-anvil/*.svg` | Hand-written SVG, made with Claude (Anthropic) | The v1 artwork, kept as a record. Not shipped |
| `icon/references/02-chatgpt-*.png` | ChatGPT image generation (OpenAI), prompted by Alex | v1 exploration only; not shipped. Cleared for use by Alex (2026-12-12) |
| `icon/references/01`, `03`–`05` | Code-drawn SVG sketches rendered to PNG | v1 exploration only |
| `tools/icons/build.py` | Python and ImageMagick | Composes the layers, the background gradient and the glow, and makes every export |

## Licences
- The **Thingforge** name and logo (the anvil and spark icon) are **not** covered by the project's open licences (D-23). All rights reserved.
- Copyright protection for AI-generated artwork can be limited. The protection that matters for a logo is trademark, so consider registering the name and mark (classes 9 and 42) before the store launch. A first USPTO search found no THINGFORGE marks (D-58).
