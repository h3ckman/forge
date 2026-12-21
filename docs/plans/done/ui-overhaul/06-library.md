# 06 · Library and the model page

**Status:** Done, with deferrals (2026-12-21) · **Part of:** [the UI overhaul](../../ui-overhaul/README.md) · **Size:** L · **Updated:** 2026-12-21

**Outcome:** built in [Phase 2](phase-2.md) (P2.1 and P2.2, h3ckman/forge-ios#379): Library's root, browser, kinds, context menus and select mode; the project page, Get Info and the print sheet; the model page; a tap opens the model page and View in 3D the viewer. Deferred: Rename, Move, Delete and Duplicate (Phase 2 decision 1); collections, favorites, full-text search, print history, "How did it go?" and the iPad table, with the index (decision 2, h3ckman/forge-ios#376); plates saving themselves as 3MF plate files stays a feature for later. Inch models opening at the right size is [Phase 3](../../ui-overhaul/phase-3.md)'s step 2b.

**Goal:** Library is the Files app that understands 3D printing:
- tapping a file opens it;
- a long press acts on it;
- a project tells the story of a thing you made, version by version and print by print, with real photos.

## Today
- **Browsing:**
  - It browses folders read-only, in Icons, List or Columns (iPad).
  - The kind picker (All · Models · Prints · Captures) is back since #228. Alex finds it "OK for filtering, not what I want".
  - The old categories went in #160 and #212.
  - Recents means kept plates only. There are no favourites or tags.
- **Tap and long press:**
  - A one-file project opens its file. STL, 3MF and OBJ open **on the plate**, G-code in the toolpath viewer, and USDZ in Quick Look.
  - The context menu has no Share, Rename, Move or Delete.
- **Get Info:** no size in mm, no triangle count or units, and no source, creator or licence. They're in `forge.json`, but only `created` is read.
- **No in-app model viewer.** The Quick Look extension's `ModelPreviewView` (turn, zoom, size in mm, triangles) is never used inside the app, though D-36 promises viewing without a printer.
- **Bugs:**
  - Inch models from Discover open **25.4× too small** in Library.
  - "Add to Library" makes a new project on every tap.
  - Demo mode's samples hide your real folders, and things saved during demo mode vanish afterwards.
  - Pictures: thumbnails come through Quick Look, but folders show a plain icon, Continue cards show a folder symbol, and nothing is a photo of a real print.

## The shape
**Root.** iPhone: one scrolling page. iPad: the sidebar, with counts and the current item highlighted.
- **Recent:** the last things you opened, printed, made or downloaded, across all folders, with thumbnails.
- **Projects:** a grid of cards.
- **Collections** (smart, from the index in [10](../../ui-overhaul/10-data.md)). These bring back the categories Alex misses:
  - Favourites
  - Printed
  - From Discover
  - Made in Create
  - Scans
  - G-code
- **Locations:** On This iPhone › Thingforge, iCloud Drive › 3d Printing, and folders you added (the Files app's words).
- **Filter and sort** move into a toolbar **View** menu, the way Files does it: Icons · List · Columns; Sort; Show (All · Models · G-code · Scans). The segmented bar goes.

**Cards:**
- **The picture is real.** A photo of your latest print wins; otherwise a studio render (sampo-3d, P3) for models, the toolpath for G-code, or the first photo for scans.
- **The subtitle says something useful:** "60 × 20 × 35 mm", or "2 h 10 m · 24 g", or "Printed 3× · last Tuesday".
- **A live progress ring** sits on the card that's printing right now.

**Tap:**
- **Model → model page.**
- **G-code → G-code page.**
- **Project → project page.**
- **Scan → model page,** with a scan badge.

**Long press:** a context menu with a live 3D preview and:
- Print…
- Add to Plate (when a plate is open)
- Share
- Favourite
- Rename
- Move
- Duplicate
- Show in Files
- Get Info
- Delete (with confirmation)

**Multiple selection and dragging:** select several and Move, Share or Delete them together. On the iPad, drag between windows and apps.

## The model page
One page wherever a model is opened: Library, Discover, Files ("Open in"), the share sheet, Search and Spotlight.
- **The view:**
  - a full-bleed 3D view (sampo-3d) with a scene picker (Plate · Studio · Desk, from [13](../../ui-overhaul/13-viewport.md));
  - an overlay toggle for dimensions in mm and a scale bar.
- **A units check:** "This looks like inches. Scale ×25.4?" The answer is stored, which fixes the 25.4× bug.
- **Actions:** **Print…**, **View in AR**, **Share**, and ⋯ (Rename, Duplicate, Show in Files, Delete).
- **Info** (an ⓘ button; a sheet on iPhone, the inspector on iPad):
  - size in mm, triangles, watertight, units, file size, dates, location;
  - **source, creator and licence**;
  - the versions it belongs to;
  - **the prints made from it**, with photos and notes.

## The G-code page
- The toolpath viewer, with the slicer's figures: time, filament, layers, and the profiles used.
- **Print…** and **Share** (today it has only Close).
- *Print Again* appears only when it really has been printed.

## The project page: the record of every iteration
- **Hero:** the latest photo of a print, or a render. Then the title and notes.
- **Timeline,** newest first:
  - **versions:** v2 "walls +1 mm, made in Create";
  - **prints:** date, printer, profiles, time, filament, an outcome badge, a photo and a note.
- **Contents:** files (models, plates, G-code, scans), and the source and licence.
- **After a print finishes** (from the notification or the Live Activity), ask **"How did it go?"**: Good, or a problem, plus an optional note and photo. The answer is saved into the project's print record (D-12, `prints/…`). These photos become the thumbnails, Discover's "Your prints", and print cards ([08](08-sharing.md)).

## Plates are documents
- **No "Keep this plate?" prompt.** Plates save themselves, as iOS documents do:
  - a plate opened from a project saves into it as a **plate file** (a 3MF with settings, which opens in OrcaSlicer and Bambu Studio, D-42);
  - a new plate is "Untitled plate" under Recent until you **Save to Library**.
- **Opening a file while a plate is open asks first.** Today it replaces the plate silently.

## Search
- **What it searches:** names, file names, sizes, source, creator, notes and tags, through the index (FTS5, [10](../../ui-overhaul/10-data.md)).
- **Scopes:** this folder, Library, everywhere.

## Fixes
- **Add to Library:** deduplicate by source. "Already in Library, Open".
- **Demo mode:** it gets its own library, and never saves into it by mistake ([11](11-demo.md)).
- **File types:** PLY opens (sampo-3d can read it). STEP, SCAD and AMF say plainly "Thingforge can't open this yet". `.g` is listed. `.bgcode` opens only if SlicerKit can read it.
- **The old "Forge" message** (`ProjectsStore.swift:331`): rewritten, with the action it promises.
- **Get Info:** works for projects too.

## Done when
- [ ] A tap opens the 3D view directly, and a long press offers every action listed above.
- [ ] Share, Rename, Move, Duplicate and Delete work, including on several items at once.
- [ ] Inch models open at the right size, and a source downloaded twice isn't duplicated.
- [ ] The project page shows versions and prints with photos, and "How did it go?" adds to it.
- [ ] Plates save themselves, and a plate file opens in OrcaSlicer.
- [ ] The root has Recent, Projects, Collections and Locations, with the View menu. Snapshots in the matrix.
