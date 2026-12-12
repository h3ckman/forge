# Notice: brand assets

_Status: current as of 2026-12-11. List every third-party asset (font, image, icon, sound) used in `design/brand/` here, with its licence (D-23, D-38)._

## Third-party assets
None so far. All the artwork in `design/brand/icon/src/` is original SVG geometry written for this project. It uses no fonts, stock images, icon sets or Apple SF Symbols.

## How the artwork was made
| Item | Made with | Notes |
|---|---|---|
| `icon/src/*.svg` (final artwork) | Hand-written SVG, made with Claude (Anthropic) | Vector geometry and gradients only. No image-generation model produced these files. |
| `icon/references/02-chatgpt-*.png` | ChatGPT image generation (OpenAI), prompted by Alex | Exploration only; they set the anvil's shape. Not shipped. Cleared for use by Alex (2026-12-12). |
| `icon/references/01`, `03`–`05` | Code-drawn SVG sketches rendered to PNG | Exploration only |
| `tools/icons/build.py` | Python; calls librsvg or resvg, and ImageMagick | Build tools only; nothing from them ships in the artwork |

## Licences
- The **Thingforge** name and logo (the anvil icon) are **not** covered by the project's open licences (D-23). All rights reserved.
- Copyright protection for AI-assisted artwork can be limited. The protection that matters for a logo is trademark, so consider registering the name and mark (classes 9 and 42) before the store launch. A first USPTO search found no THINGFORGE marks (D-58).
