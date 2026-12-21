# Catalogue content

_Thingforge's own catalogue (D-33): what Discover shows before any site is connected. The apps ship a copy (forge-ios `Packages/CatalogKit/Content`, by `sync-catalog.py`; CI checks it against the commit its `SOURCE` names), so opening Discover asks no server._

| File | What it holds |
|---|---|
| [`featured.json`](featured.json) | **Featured** (D-33 stage 3): curated models with links, licences, creators, sizes and printing notes; the today card's stories; the home's rows |
| [`originals.json`](originals.json) | **Thingforge Originals** (D-33 stage 2): our own models. Designed ones come as files built by [`originals/`](originals/README.md) (3MF and picture, print time and weight from slicing); simple shapes the app builds on the device, so they're adjustable and need no download: each is a preset of the geometry core's Basic Shape generator (`generator`: `basic-shape`, its version and values), and keeps its recipe (`shape`: its kind, `parameters` and `rules`) until the apps read the preset ([h3ckman/forge-ios#377](https://github.com/h3ckman/forge-ios/issues/377)) |
| [`categories.json`](categories.json) | The shared category vocabulary. Every source maps its own categories onto these, so browsing works the same across sites |

## Rules for adding an item
- **Licence first (D-23):** only items whose licence lets anyone print them, recorded as an SPDX id (`CC0-1.0`, `CC-BY-4.0`) or `public-domain`, with the licence's URL and any extra `terms` (NASA's media guidelines: no implied endorsement, no NASA insignia). No-Derivatives items are fine to list; the apps keep them out of Design.
- **Files stay where they are:** `encoding[].contentUrl` points at the source; the apps download from there into the person's projects. Nothing is re-hosted.
- **Sizes are measured:** `encoding[].size` in millimetres, from the file itself; `units` when the file isn't in millimetres (the apps scale on import).
- **Notes are honest:** `printing.tested: true` only after we've printed it, and then the notes say with what. Until then the notes stick to facts about the file.
- **Originals** are ours: CC BY-NC-SA 4.0 (D-23), creator Thingforge. Files and pictures live in [`originals/`](originals/README.md), built by its script; the items point at them on GitHub like Featured points at its sources.

## File format (version 2)
`featured.json` and `originals.json` hold `format` (2), `updated`, and `items`: each item is a shared catalogue item, [`spec/catalog-item.schema.json`](../spec/catalog-item.schema.json) ([`catalog-item.md`](../spec/catalog-item.md)), with `id.source` `featured` or `originals` and `id.key` unique in the file. `featured.json` adds `stories[] {id, kicker, title, body, item}` and `sections[] {id, title, subtitle, items[]}`, which name items by their key. Originals carry either files (`encoding`, `image`, `printing`) or, for the simple shapes, no files: a Basic Shape preset (`generator {id: basic-shape, version, values}`, every value written out) beside the `shape {kind, parameters, rules}` the apps read today. `tools/spec/check.py` validates every item and every key a story or section names, in CI. The apps decode the items with the same decoder they use for any source (forge-ios `CatalogKit`'s `CatalogItem`).

Format 1 (to 2026-12-12) wrote items in an authoring shape of their own (`title`, `summary`, `page`, `files[].url`…); [h3ckman/forge#86](https://github.com/h3ckman/forge/issues/86) moved them over.

## The first set (2026-12-12)
Nine models from [NASA 3D Resources](https://github.com/nasa/NASA-3D-Resources) (`3D Printing/`), which NASA describes as free and without copyright; its media guidelines apply. Sizes measured from the STL files; none test-printed yet. Smithsonian Open Access (CC0) is next, through its API (`docs/research/catalogue-apis.md`).
