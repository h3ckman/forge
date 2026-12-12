# Catalogue item: a 3D model from any catalogue

_Format 1, 2026-12-12 ([h3ckman/forge#84](https://github.com/h3ckman/forge/issues/84)). Schema: [`catalog-item.schema.json`](catalog-item.schema.json); examples: [`examples/catalog-item/`](examples/catalog-item/). Licensed CC BY 4.0 (D-23)._

One JSON shape for one model, whatever catalogue it comes from: Thingforge's Featured and Originals, MyMiniFactory, Thingiverse, and any source added later (D-33, D-59). It says who made the model, under what licence, where it lives, how to get it, and what helps print it. There's no standard for 3D-printing catalogues; schema.org's [`3DModel`](https://schema.org/3DModel) (a `CreativeWork` and `MediaObject`) is the closest general one, so field names follow it where they mean the same thing, and Thingforge's own fields cover printing.

## Who uses it
- **The apps.** forge-ios's `CatalogKit` maps every source into `CatalogItem`, which is this shape in Swift; Android and the web read and write the same JSON (D-29). Tests on every platform read the examples.
- **Thingforge's own lists.** `catalog/featured.json` and `catalog/originals.json` (see [below](#thingforges-own-lists)).
- **A thingforge.app catalogue API, if there is one** (Featured and Originals served instead of bundled): it answers with these items, unchanged, so the apps decode bundled and served content with one decoder.
- **Web pages.** A model's page on thingforge.app can carry JSON-LD written from an item by the table below, so search engines see a `3DModel`.

## Rules
- **Required:** `id` (`{source, key}`, unique across sources; `source:key` in text), `name`, `license`. Everything else is optional; leave a field out rather than guess.
- **Millimeters, Z up.** `size` is the whole model; each file's `size` is after its `units`. Files not in millimeters say so in `units` and the apps scale on import.
- **Licences are normalized:** an SPDX id where one exists (`CC-BY-4.0`, `CC0-1.0`), `LicenseRef-<name>` for a site's own licence (`LicenseRef-MyMiniFactory`), `public-domain` for works without copyright, `unknown` when the source gives nothing readable. `terms` keeps the source's own words (NASA's media guidelines, MyMiniFactory's list of rights). `commercial` and `derivatives`, when the source states them, win over what the id implies. The apps treat `unknown` as no commercial use and no derivatives (`docs/content-policy.md`).
- **Files stay at the source.** `encoding[].contentUrl` points there; nothing is re-hosted. Links that expire or need the person's sign-in are resolved by the source's provider at download time and never stored.
- **Printing advice is advice.** `printing.settings` uses SlicerKit's common-setting ids (`layer_height`, `infill_density`, `supports`, `brim_width`…) in SlicerKit's units, never an engine's own setting names; the person's profile decides. `printing.tested` is true only when whoever listed it printed it.
- **Flags drive the content policy:** `adult` and `paid` items are never listed; `remix` marks a model made from another (`isBasedOn` names the parent when known).
- **Readers ignore what they don't know.** The schema is strict so that writers are caught early; a reader skips unknown fields, flags and setting ids, so a newer writer doesn't break an older app. Adding an optional field keeps format 1; renaming or removing one, or changing a meaning, is format 2.

## Field mapping
| Field | schema.org (JSON-LD) | CatalogKit `CatalogItem` | `catalog/*.json` (authoring format 1) |
|---|---|---|---|
| `id {source, key}` | `identifier` (`source:key`) | `id` (`ID`) | `id` (the key; the file is the source) |
| `name` | `name` | `title` | `title` |
| `description` | `description` | `summary` | `summary` |
| `url` | `url` | `pageURL` | `page` |
| `creator {name, url}` | `creator` (`Person` or `Organization`) | `creator` | `creator` |
| `license {id, name, url, terms, commercial, derivatives}` | `license` (the licence URL, else `https://spdx.org/licenses/<id>.html`) | `license` (`CatalogLicense`) | `license` |
| `image[] {contentUrl, thumbnailUrl}` | `image` (`ImageObject`) | `images` (`url`, `thumbnail`) | `images[]` (URLs) |
| `encoding[] {name, contentUrl, encodingFormat, contentSize, units, size}` | `encoding` (`MediaObject`; `encodingFormat` as a media type such as `model/stl`, `model/3mf`; `contentSize` as text) | `files` (`name`, `url`, `format`, `bytes`, `units`, `dimensions`) | `files[]` (`name`, `url`, `format`, `bytes`, `units`, `dimensions [x, y, z]`) |
| `links[] {name, url}` | not written | `links` (`title`, `url`) | `links[]` (`title`, `url`) |
| `keywords[]` | `keywords` | `tags` | `tags` |
| `categories[]` | `genre` | `categories` | `categories` |
| `dateCreated` | `dateCreated` | not yet | not used |
| `datePublished` | `datePublished` | `published` | `added` |
| `isBasedOn[]` | `isBasedOn` | not yet | not used |
| `size {x, y, z}` | `width` (x), `height` (z); y as `additionalProperty` `depth`; `unitCode` `MMT` | `dimensions` | `dimensions [x, y, z]` |
| `printing.tested` | not written | `testPrinted` | `tested` |
| `printing.notes[]` | not written | `notes` | `notes` |
| `printing.material`, `nozzle`, `settings` | not written | not yet | not used |
| `shape {kind, parameters, rules}` | `isResizable: true` | `shape` (`ShapeRecipe`) | `shape`, `parameters`, `rules` at the item's top level |
| `metrics {likes, downloads, makes}` | `interactionStatistic` (`LikeAction`, `DownloadAction`); makes not written | `metrics` | not used |
| `flags[]` | `paid` → `isAccessibleForFree: false`; `adult` → `isFamilyFriendly: false`; `remix` → `isBasedOn` | `flags` | not used |
| `extras {}` | not written | `extras` | not used |

JSON-LD adds `"@context": "https://schema.org"` and `"@type": "3DModel"`; fields marked "not written" are Thingforge's own and stay out of it.

## The sources
| Source | `id.source` | Notes |
|---|---|---|
| Featured | `featured` | Hand-picked (`catalog/featured.json`); licences are SPDX ids or `public-domain` with `terms` |
| Originals | `originals` | Built on the device from `shape`; no files, no `url`; CC BY-NC-SA 4.0, creator Thingforge |
| MyMiniFactory | `myminifactory` | Creative Commons models name their CC licence. MyMiniFactory's own licence is `LicenseRef-MyMiniFactory`, name "MyMiniFactory licence", with its rights list ("Download · Share · Maintain License · Credit · Remix · Commercial") as `terms` and the per-object `licenses[]` flags as `commercial` (`commercial-use`) and `derivatives` (`remix`). `paid` from a price above zero |
| Thingiverse | `thingiverse` | `derivatives` from `allows_derivatives`; `adult` from `is_nsfw`; `remix` from `is_derivative` |
| On a device | `saved`, `recent` | The person's own; never leave the device |

The MyMiniFactory and Thingiverse examples are illustrative, not real listings; the Featured and Original examples are real items, written by `tools/spec/check.py`'s mapping.

## Thingforge's own lists
`catalog/featured.json` and `catalog/originals.json` stay in their authoring format (format 1, `catalog/README.md`) for now: forge-ios's `CatalogContent` decodes that format, and its copy is synced and checked against this repo, so changing the files alone would break the app. Instead, `tools/spec/check.py` maps every item to this format and validates it in CI (`.github/workflows/spec-check.yml`), so the lists can't drift from the contract.

They move over in one change with forge-ios: `CatalogKit` decodes catalogue items in this format (for bundled content and any future API alike), then the lists' `items` become catalogue items (format 2 of the lists; `stories` and `sections` stay as they are) and the mapping in `check.py` goes away. Until then, new fields land here first and in the lists' format when an item needs them.
