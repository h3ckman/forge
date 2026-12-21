# Catalogue item: a 3D model from any catalogue

_Format 1, 2026-12-12 ([h3ckman/forge#84](https://github.com/h3ckman/forge/issues/84)). Schema: [`catalog-item.schema.json`](catalog-item.schema.json); examples: [`examples/catalog-item/`](examples/catalog-item/). Licensed CC BY 4.0 (D-23)._

One JSON shape for one model, whatever catalogue it comes from: Thingforge's Featured and Originals, MyMiniFactory, Thingiverse, and any source added later (D-33, D-59). It says who made the model, under what licence, where it lives, how to get it, and what helps print it. There's no standard for 3D-printing catalogues; schema.org's [`3DModel`](https://schema.org/3DModel) (a `CreativeWork` and `MediaObject`) is the closest general one, so field names follow it where they mean the same thing, and Thingforge's own fields cover printing.

## Who uses it
- **The apps.** forge-ios's `CatalogKit` maps every source into `CatalogItem`, which is this shape in Swift; Android and the web read and write the same JSON (D-29). Tests on every platform read the examples.
- **Thingforge's own lists.** `catalog/featured.json` and `catalog/originals.json` hold their items in this format (see [below](#thingforges-own-lists)).
- **A thingforge.app catalogue API, if there is one** (Featured and Originals served instead of bundled): it answers with these items, unchanged, so the apps decode bundled and served content with one decoder.
- **Web pages.** A model's page on thingforge.app can carry JSON-LD written from an item by the table below, so search engines see a `3DModel`.

## Rules
- **Required:** `id` (`{source, key}`, unique across sources; `source:key` in text), `name`, `license`. Everything else is optional; leave a field out rather than guess.
- **Millimeters, Z up.** `size` is the whole model; each file's `size` is after its `units`. Files not in millimeters say so in `units` and the apps scale on import.
- **Licences are normalized:** an SPDX id where one exists (`CC-BY-4.0`, `CC0-1.0`), `LicenseRef-<name>` for a site's own licence (`LicenseRef-MyMiniFactory`), `public-domain` for works without copyright, `unknown` when the source gives nothing readable. `terms` keeps the source's own words (NASA's media guidelines, MyMiniFactory's list of rights). `commercial` and `derivatives`, when the source states them, win over what the id implies. The apps treat `unknown` as no commercial use and no derivatives (`docs/content-policy.md`), and a `LicenseRef-` id as granting only what `commercial` and `derivatives` say.
- **Files stay at the source.** `encoding[].contentUrl` points there; nothing is re-hosted. Links that expire or need the person's sign-in are resolved by the source's provider at download time and never stored.
- **Checksums say their algorithm.** `encoding[].checksum` is `algorithm:hex` (`md5:…`, `sha256:…`), lowercase, so a reader never guesses; apps check a download against it and refuse a file that doesn't match. Each source's algorithm is in [the sources table](#the-sources), with how it was confirmed.
- **Archives are unpacked.** A `zip` file holds the model's files; apps download it, open or file the printable files inside, and offer its documents. Documents that come loose (PDF guides) go in `links`.
- **Three dates, three meanings.** `datePublished`: the model first went public. `dateModified`: anything about it last changed, page text included. `encoding[].dateModified`: that one file was uploaded or replaced, so a file newer than `datePublished` is an update.
- **Printing advice is advice.** `printing.settings` uses SlicerKit's common-setting ids (`layer_height`, `infill_density`, `supports`, `brim_width`…) in SlicerKit's units, never an engine's own setting names; the person's profile decides. `printing.tested` is true only when whoever listed it printed it.
- **Flags drive the content policy and printing:** `adult` and `paid` items are never listed; `remix` marks a model made from another (`isBasedOn` names the parent when known); `presupported` means the files carry their own supports; `ai-generated` is shown as a label (whether Discover hides it is the content policy's call); `staff-pick` is the source's own pick, which the apps can show as that site's picks.
- **Printing numbers are for everything:** `printing.time` (minutes) and `weight` (grams of filament) cover all `parts` printed once, on the `printer` named when `tested`.
- **Readers ignore what they don't know.** The schema is strict so that writers are caught early; a reader skips unknown fields, flags and setting ids, so a newer writer doesn't break an older app. Adding an optional field keeps format 1; renaming or removing one, or changing a meaning, is format 2.

## Field mapping
| Field | schema.org (JSON-LD) | CatalogKit `CatalogItem` |
|---|---|---|
| `id {source, key}` | `identifier` (`source:key`) | `id` (`ID`) |
| `name` | `name` | `title` |
| `description` | `description` | `summary` |
| `instructions` | not written | `instructions` |
| `url` | `url` | `pageURL` |
| `creator {name, url, image}` | `creator` (`Person` or `Organization`; `image`) | `creator` (`name`, `url`, `image`) |
| `license {id, name, url, terms, commercial, derivatives}` | `license` (the licence URL, else `https://spdx.org/licenses/<id>.html`) | `license` (`CatalogLicense`) |
| `image[] {contentUrl, thumbnailUrl}` | `image` (`ImageObject`) | `images` (`url`, `thumbnail`) |
| `encoding[] {name, contentUrl, encodingFormat, contentSize, units, size, thumbnailUrl, dateModified, downloads, checksum}` | `encoding` (`MediaObject`; `encodingFormat` as a media type such as `model/stl`, `model/3mf`, `application/zip`; `contentSize` as text; `thumbnailUrl`, `dateModified`; downloads and checksum not written) | `files` (`name`, `url`, `format`, `bytes`, `units`, `dimensions`, `thumbnail`, `modified`, `downloads`, `checksum`) |
| `links[] {name, url}` | not written | `links` (`title`, `url`) |
| `keywords[]` | `keywords` | `tags` |
| `categories[]` | `genre` | `categories` |
| `dateCreated` | `dateCreated` | `created` |
| `datePublished` | `datePublished` | `published` |
| `dateModified` | `dateModified` | `modified` |
| `isBasedOn[]` | `isBasedOn` | `basedOn` (`CatalogReference`: `.page(URL)` or `.item(ID)`) |
| `size {x, y, z}` | `width` (x), `height` (z); y as `additionalProperty` `depth`; `unitCode` `MMT` | `dimensions` |
| `printing.tested` | not written | `testPrinted` |
| `printing.notes[]` | not written | `notes` |
| `printing.material`, `nozzle`, `settings` | not written | `material`, `nozzle`, `printSettings` (`CatalogSettingValue`) |
| `printing.time` (minutes), `weight` (grams), `printer`, `parts` | not written | `printMinutes`, `filamentGrams`, `testPrinter`, `parts` |
| `shape {kind, parameters, rules}` | `isResizable: true` | `shape` (`ShapeRecipe`) |
| `generator {id, version, values}` | `isResizable: true` | not yet (generators, D-61) |
| `metrics {likes, downloads, makes, views, comments, remixes, collects}` | `interactionStatistic` (`LikeAction`, `DownloadAction`, `CommentAction`); makes, views, remixes and collects not written | `metrics` |
| `flags[]` | `paid` → `isAccessibleForFree: false`; `adult` → `isFamilyFriendly: false`; `remix` → `isBasedOn`; `presupported`, `ai-generated` and `staff-pick` not written | `flags` |
| `extras {}` | not written | `extras` |

JSON-LD adds `"@context": "https://schema.org"` and `"@type": "3DModel"`; fields marked "not written" are Thingforge's own and stay out of it.

## The sources
| Source | `id.source` | Notes |
|---|---|---|
| Featured | `featured` | Hand-picked (`catalog/featured.json`); licences are SPDX ids or `public-domain` with `terms` |
| Originals | `originals` | Designed models as files in forge `catalog/originals/` (built by its script), or simple shapes built on the device from `shape` with no files; no `url`; CC BY-NC-SA 4.0, creator Thingforge |
| MyMiniFactory | `myminifactory` | Creative Commons models name their CC licence. MyMiniFactory's own licence is `LicenseRef-MyMiniFactory`, name "MyMiniFactory licence", with its rights list ("Download · Share · Maintain License · Credit · Remix · Commercial") as `terms` and the per-object `licenses[]` flags as `commercial` (`commercial-use`) and `derivatives` (`remix`). `paid` from a price above zero. `metrics.views` from `views`, `makes` from the `prints` listed, `creator.image` from `designer.avatar_thumbnail_url` (else `avatar_url`); `instructions` from `printing_details`; `staff-pick` from `featured`; each file's `thumbnailUrl` from `thumbnail_url`. No modified date, comment count, file date or file hash in its API |
| Thingiverse | `thingiverse` | `derivatives` from `allows_derivatives`; `adult` from `is_nsfw`; `ai-generated` from `is_ai`; `staff-pick` from `is_featured`; `remix` from `is_derivative`; `creator.image` from `creator.thumbnail`; `dateModified` from `modified`; `metrics` from `view_count`, `comment_count`, `remix_count`, `collect_count`; `instructions` from `instructions`. Files: `thumbnailUrl` from `thumbnail`, `dateModified` from `date` (UTC, `yyyy-MM-dd HH:mm:ss`), `downloads` from `download_count`, `checksum` from `hash`, which is **MD5** (see below). `zip_data.files` documents (PDF, text) become `links`. Field names from Thingiverse's OpenAPI spec (`thingiverse.com/swagger/docs/openapi.yaml`, reached through `/developers/swagger`; it loads in a browser, not with curl) |
| Any site | | `presupported` when the title or a tag says presupported (or pre-supported) |
| On a device | `saved`, `recent` | The person's own; never leave the device |

The MyMiniFactory and Thingiverse examples are illustrative, not real listings; the Featured and Original examples are real items from `catalog/`.

## Thingforge's own lists
`catalog/featured.json` and `catalog/originals.json` are format 2 of the lists (`catalog/README.md`): their `items` are catalogue items in this format, and `stories` and `sections` name them by key. `tools/spec/check.py` validates every item and every key in CI (the `spec` job in `.github/workflows/ci.yml`). forge-ios's `CatalogKit` copies them (`sync-catalog.py`) and decodes them with `CatalogItem`'s own decoder, the one it uses for every source; its tests decode and round-trip every example here ([h3ckman/forge#86](https://github.com/h3ckman/forge/issues/86), [h3ckman/forge-ios#125](https://github.com/h3ckman/forge-ios/issues/125)).

## File checksums by source
| Source | Field | Algorithm | How we know |
|---|---|---|---|
| Thingiverse | `files[].hash` | **MD5** (32 hex digits, lowercase) | Its OpenAPI spec says only "the hash of the file". Checked 2026-12-12 against a real download: file 1475623 of thing 763622 (3DBenchy's wheel, 74,484 bytes) has MD5 `15a6feb55745618e878202d862c44b4d`, exactly its `hash`; SHA-1 and SHA-256 don't match |
| MyMiniFactory | none | | No hash in its API |
| Featured, Originals | none yet | sha256 when added | Our own lists; `tools/` can compute it when a file is measured |
