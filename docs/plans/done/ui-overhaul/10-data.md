# 10 · Data

**Status:** Deferred (Phase 2 decision 2): the index is h3ckman/forge-ios#376, after the overhaul · **Part of:** [the UI overhaul](README.md) · **Size:** M · **Updated:** 2026-12-21

**Outcome:** closed with the UI overhaul on 2026-12-24 ([its outcome](https://github.com/h3ckman/forge/issues/212#issuecomment-8021870552)). What this section planned and the overhaul didn't build is tracked in [h3ckman/forge-ios#393](https://github.com/h3ckman/forge-ios/issues/393).

**Goal:** A small local database makes Library fast and searchable, keeps print history across printers, and remembers per-printer choices. The project folders stay the truth (D-12), and Android can share the schema.

## Today
- **No database.** There's no SwiftData, Core Data or SQLite anywhere.
- **Where things live now:**
  - UserDefaults: printers (one JSON value), Library bookmarks and view settings, Discover's switches, `ai.*`, `create.*`, `demo.*`, notifications, welcome and tips.
  - The TipKit store.
  - Application Support: kept plates, `Discover/saved.json` (rewritten whole on every save), problem reports, the AI model, demo samples.
  - Caches: catalogue responses, thumbnails, and **Slices**. That's G-code made without a project, which iOS may delete.
  - The project folders.
- **What hurts:**
  - there's no print history across printers;
  - Library re-reads every folder each time it appears (the planned index was never built);
  - the catalogue cache never prunes;
  - a printer's slicer profile has nowhere to live;
  - settings keys mix `forge.`, bare names and camelCase;
  - there are 3 Keychain wrappers.

## The plan
- **The package:** `ProjectIndex`, a new package built on **GRDB** (MIT; SQLite with migrations, observation and FTS5). It needs only Foundation and SQLite, and CI builds it on Linux.
- **The schema** is numbered SQL migrations in forge `spec/db/`, with test vectors. iOS runs them through GRDB. Android runs the same files through SQLDelight, or through this package itself if the Swift-on-Android spike S13 passes.
- **A rebuildable cache, never a sync contract.**
  - Delete it and it rebuilds from the folders.
  - iCloud Drive already syncs the projects, so there's no CloudKit layer.
  - Secrets stay in the Keychain.
  - Settings stay in UserDefaults, with tidy keys.

| Table | What it holds |
|---|---|
| `items` | Every project, model, G-code file, scan and plate file: path, kind, project, name, bytes, size in mm, triangles, units, watertight, source URL, creator, licence, thumbnail key, created, modified, last opened, favourite |
| `prints` | Each print: project, file, printer, profiles, start and end, duration, grams of filament, outcome, notes, photo path, origin (Moonraker history cache or this device) |
| `printers` | Moves out of the UserDefaults JSON: name, connector, home and away addresses, model, nozzle, **chosen profiles**, group. Keys stay in the Keychain |
| `catalog_cache` | Site, query or ID, ETag, expiry, response; **pruned** by age and size. Metadata only, never files |
| `search` | An FTS5 table over items, notes and the catalogue cache |
| `recents`, `collections` | What Library's Recent and smart collections need |

- **Prints are the record of every iteration** ([06](06-library.md)). Outcomes, notes and photos are written into the project folder (`prints/<date>.json` plus the photo). The table indexes them, and caches Moonraker's own history (Moonraker keeps it in its own SQLite).
- **Slices without a project** move from Caches to Application Support. They're kept until you save them or clear them.
- **Spotlight** is fed from the same `items` rows ([08](08-sharing.md)).
- **Settings keys:** a one-time migration to `thingforge.<area>.<name>`.
- **Docs:** `architecture.md` and forge-ios `CLAUDE.md` still say SwiftData; correct them. Write a schema for `forge.json` (there isn't one), and drop `data-layout.md`'s promise of tags and iterations, or implement them.

## Done when
- [ ] `ProjectIndex` and `spec/db/` migrations have tests, and CI builds them on Linux.
- [ ] Library and Search read the index. Opening Library no longer re-reads every folder.
- [ ] Print history spans printers and survives iOS clearing caches. Each printer's profiles are remembered.
- [ ] The catalogue cache prunes itself. Settings keys are migrated, and there's one Keychain wrapper.
