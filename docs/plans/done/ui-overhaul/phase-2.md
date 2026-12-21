# Phase 2 · The rest of the app on the design baseline

**Status:** Done (2026-12-20): Library, the model page, Discover, Search, Create and the plate merged as h3ckman/forge-ios#379 (`18767434`); the app-wide pass (P2.4) and Create's Generators shelf as h3ckman/forge-ios#382 (`fa0b85c8`); all behind `overhaul.rebuilt`. The designer pass and the camera as a cover are settled as built (Alex, 2026-12-21) · **Part of:** [the UI overhaul](../../ui-overhaul/README.md) · **Issue:** [h3ckman/forge#212](https://github.com/h3ckman/forge/issues/212) · **Follows:** [Phase 1](phase-1.md) · **Next:** [Phase 3](../../ui-overhaul/phase-3.md) · **Updated:** 2026-12-21

**Outcome:** every area in P2.1–P2.4 is built beside the old views, with its pictures in forge-ios `docs/reports/2026-12-19-overhaul-phase-2.md` and `2026-12-20-overhaul-app-wide.md`. Not done here, and now [Phase 3](../../ui-overhaul/phase-3.md)'s: RealityKit's removal (#219, #220), Make a Part on the core (decision 10, reversed by Alex on 2026-12-20), Alex's area approvals and device pass, the docs pass and the switch-on.

**Goal:** Library, the model page, Discover and Search, Create and the plate, and the app-wide pieces are rebuilt from the kit the way Phase 1 rebuilt the printer and the frame, behind the same switch, with every screen's inspirations written down and pictures for Alex.

## Where things stand (2026-12-18, evening)
- **Phase 1** is nearly built ([its status](phase-1.md)): after S6, the switch is renamed `overhaul.rebuilt`, then the pictures and Phase 1's PR.
- **The baseline is on `main`** (h3ckman/forge-ios#371, `e280579`), with kit 1.2.0. Engineers work in their own worktrees, two building at once at most.
- **CI:** pull requests no longer run the Gallery's snapshot matrix; it runs nightly and on demand (h3ckman/forge-ios#345).
- **Generators:** [D-61](../../../decisions/D-61-generators-one-format-built-on-the-device.md) option A is decided and its plan is [`generators.md`](../../generators.md), run by its own manager session (decision 10).

## What's left after Phase 1
Most of the app by size: **Library** (the project page, Get Info, Print Again, kept plates), **the model page** (shared by Discover and Library), **Discover and Search**, **Create** (camera, typing, scan) and **the plate** (the Workspace and the G-code viewer), plus app-wide pieces: the shell, the share and Quick Look extensions, intents and Spotlight, demo mode, words and String Catalogs, and the old plan's clean-up and docs pass.

**Scale (survey of forge-ios `App/Sources`, 2026-12-18):**

| Area | Files | Lines | Hand-rolled items | Today's worst |
|---|---|---|---|---|
| Library and kept plates | 15 | ~3,450 | 26 | `ProjectsView.swift` holds ~12 types; a hand-built grid; `LibraryCard`; a drawn chevron; 13 hand-made `Binding(get:set:)`; `.shared` in 6 views |
| Model page | 1 | 380 | — | a `List` with literal `.green` and `.orange` fit colors; two `Binding(get:set:)` alerts; `.shared` |
| Discover and Search | 14 | 2,521 | 40 | no error, offline or empty state on Discover (it drops `Catalog.home()`'s failures); a lone spinner; Search's field in the page's drawer at every width (SWIFTUI-49); `BrowseGroup` draws its own dividers |
| Create | 20 | 6,031 | 119 | `CreateView.swift` at 1,194 lines with ~30 `@State`; 15 local copies of kit pieces, three with the kit's own names (`CameraPlaceholder`, `Reticle`, `CoverageRing`); `.toolbar(.hidden, for:)` |
| The plate | 14 | 2,571 | 20 | a hand-made side panel; Close drawn as a labeled button; `NumberRow` instead of `NumberEntry`; RealityKit still in the canvas and Quick Look (#219, #220) |
| App-wide | — | — | — | no String Catalog in the app (~1,400 literal call sites); 34 closure `NavigationLink`s in 14 files; 57 literal colors or font sizes in 26 files; the share extension's `.glassProminent` in content; the store screenshot test taps a "Projects" tab that's now "Library" |

**Rulings carried over from Phase 1 (Alex, 2026-12-18):** the Gallery and ForgeUI stay frozen references; new combinations are built in the app from kit pieces and native controls; every screen's inspirations (Gallery ids, Apple's apps in words, rules) go into forge-ios [`docs/ui/screens.md`](https://github.com/h3ckman/forge-ios/blob/main/docs/ui/screens.md); build straight through; snapshots and screenshots for Alex after the views are built; everything lands on `main` behind the switch until he turns it on (D-67).

## Alex's decisions (2026-12-18)
1. **Your files ([D-12](../../../decisions/D-12-project-storage.md)): kept.** Library offers View, Print…, Share, Get Info and Show in Files; only Thingforge's own plates can be removed. The scene's Rename, Move and Delete are left out.
2. **The index: not in Phase 2, but wanted next.** Print outcomes, favorites, collections, print-time sort and full-text search are h3ckman/forge-ios#376 (after the overhaul, from the old [10](../../ui-overhaul/10-data.md)). Library shows what the files give today.
3. **The words: yes, area by area,** with the banned-words check at the end of Phase 2. **Plus a word for looking without printing** (Alex). The rule:
   - **View** (or **View in 3D** where a picture is showing) only looks: it opens the 3D viewer and never changes anything. **Print…** always leads somewhere that ends in printing: the plate for a model, the preflight for G-code. **Open** is never a button label (it says neither).
   - **Model page:** Print… is the one filled action; View in 3D is a glass button over the pictures (or a bordered button under the title when there are none); Download (bordered) when the model isn't in Library yet.
   - **Library:** a tap on a model opens its model page (looking); its long-press menu leads with View in 3D, then Print…, Share, Get Info, Show in Files. A tap on G-code opens the G-code viewer; Print… there opens the preflight (Print Again only for G-code that has printed). A project opens its page, led by Print….
   - **Search and Discover** cards open the model page, never the plate.
   - The glossary (forge `docs/glossary.md`, to be written) and the Help page "Words in Thingforge" say this once; the banned list adds "Open on the Plate" and "Add to Library" ([04](../../ui-overhaul/04-words.md)).
4. **String Catalogs: yes,** one per area as it's rebuilt, and SWIFT-8's lint over `App/Sources`.
5. **Create opens on a home, with the camera as its headliner** (Alex: "I want the camera option to be a headliner"). The proposal, after the App Store's Today (one big card, then the rest) and Fitness's Summary (a hero card, then half-width cards):
   - **The headliner:** a full-width hero card, "Scan or Measure with the Camera", a short line under it, and a big Open Camera action; the card zooms into the camera (UI-7). Art of the camera's coaching (a reticle over a part), never a live feed: no camera permission until it's chosen ([D-45](../../../decisions/D-45-create-camera-first-fused-capture.md)'s rule). The designer pass below reshapes it into a Camera card with two buttons.
   - **Featured ways, two up:** Describe It (AI, with its mark) and Generators, as half-width cards with art; on iPad, three or four across. The designer pass makes this a Generators shelf led by Describe It.
   - **Everything else as a list** (an inset `List` section, `IconTileRow`s): New Plate, Import a File, Scan an Object (Object Capture), Photos.
   - **Then your work:** Drafts and Plates in progress, as rows or a shelf.
   - A setting, **Open Create on the Camera**, for people who scan first, and Camera Control or the Action button opening it from anywhere.
   - This amends D-45 (camera first becomes camera headlined); its update goes into the decision with the Create area.
6. **The plate: agreed.** The Gallery's plate scene and its floating glass controls, overlays and buttons are inspiration, not the canvas: the plate is built around the real 3D viewport (ModelViewer on sampo-3d, wgpu), with controls that suit 3D (orbit, the view cube or home view, selection and transform on the canvas, the tool palette, the inspector, Undo and Redo, Slice). RealityKit leaves the plate and Quick Look (#219, #220).
7. **The model page: pictures first,** falling back to a render of the model itself:
   - **Photos** (the catalog's, later your own prints) → **the catalog's renders** → **a render of the model file** when it's on the device (Library items and downloaded models: the same render Library's thumbnails and the Quick Look extension already make, or a slowly turning, non-interactive 3D hero from ModelViewer) → **art** for a catalog model that isn't downloaded and has no pictures. View in 3D always opens the full viewer.
   - "Like" waits for the index (#376).
8. **Discover without signing in: not in Phase 2.** Today's sources and sign-in stay.
9. **One switch for the whole overhaul** (Alex: "I'm taking this all in one go"). Phase 1's `overhaul.phase1` is kept for Phase 2 too, renamed `overhaul.rebuilt` once Phase 1's S6 is in. The trade-off, for the record:
   - **For:** one review and one switch-on PR; no mixed states (a rebuilt Library linking to an old model page); simpler code paths.
   - **Against:** nothing ships until everything is approved; old and new views both live on `main` longer (more code, both sets of snapshots); a late problem in one area holds back the rest. The switch-on PR will be large.
   - **Mitigation:** areas still land on `main` as they're done (behind the one switch), each with its own pictures for Alex, so the final switch-on is a review of what he has already seen.
10. **The geometry core: [D-61](../../../decisions/D-61-generators-one-format-built-on-the-device.md) option A** (forge#263): generators are code in sampo-3d's geometry core, with their settings as JSON Schema manifests; the plan is [`generators.md`](../../generators.md) (G0–G8). **Today's basic shapes aren't rebuilt** (Alex): the Generators shelf shows the new generators as they land, Text first. Make a Part keeps PartMaker's four shapes until Alex decides what Make It builds (a proposal pending with the generators' manager). **Reversed (Alex, 2026-12-20):** PartMaker retires once the core has parity; Make a Part is built by the core in [Phase 3](../../ui-overhaul/phase-3.md)'s step 2.

## Designer pass (2026-12-18)
A designer helper reviewed this plan against the Gallery scenes, 17 reference shots across 11 apps, and the rulebooks; the overhaul's lead session cross-checked its citations against the rules. Alex said "start the phase 2 design pass"; the marks below, and the camera as a cover, are settled as built in h3ckman/forge-ios#379 (Alex, 2026-12-21). Each item: **Take**, **Change** or **Drop**.

**Alex's three questions**
- **Scan vs Camera: Take.** One camera, two ways in. The home's hero becomes a Camera card with *Measure a Part* (filled) and *Scan an Object* (bordered); the Scan an Object and Photos rows go (Walk Around and Photos are already Scan's tools). Built as a `GroupBox` card with two real buttons, not a card button (SWIFTUI-36), each its own zoom source. Inspiration: Camera's one viewfinder with modes; Fitness Summary's full-width first card.
- **The camera becomes a `fullScreenCover`: Take.** SWIFTUI-59 and UI-7 already require it; today's camera page inside the tab breaks it. Consequence for Alex: the tab bar hides in the camera (today's #175 layout keeps it). "Open Create on the Camera" opens the cover on arrival, without a zoom.
- **Generators: Take, trimmed.** Named "Generators", each named for what it makes. A shelf under the Camera hero ("Parts made from a few settings"), tiles showing a render of the output, each opening its generator as a full-screen cover (UI-7 already lists the generators as editors). The camera's Part goal and the typing page become ways to fill one in.
  - **Updated (Alex):** today's four shapes aren't rebuilt as generators. The shelf shows the new generators as the core delivers them, and the Create slice builds the shelf and editor around the generator manifest, so each new generator appears without UI work. Only built generators show, no "coming soon".
  - **Trim:** the See All page with category chips waits until there are about eight; day one is a shelf.
  - **Describe It** sits at the head of the shelf with the AI mark (the AI picks a generator and fills it in). Inspiration: Pages' Shapes grid with its Generate pill above.
- **Icons: Take.** UI-36 decides: drawn art for the hero, renders for generators, thumbnails for your work, flat tinted SF Symbols for actions (New Plate, Import a Model), `IconTile`s only for things with identity (printers, sources, settings), sparkles only where AI acts, no icons in section headers. This departs from the Gallery's Create page, whose colored tiles mark actions; the rule wins. The table goes in `docs/ui/screens.md` for every tab. Keep `wand.and.stars` off generators (too close to the AI mark).

**Create home** (iPhone): Camera hero · Generators shelf with Describe It · *Start From* (`RowsCard`: New Plate, Import a Model) · *Continue* (drafts and plates as `MediaRow`s, swipe to discard plates). iPad: hero and shelf side by side, `ViewThatFits` stacking at large type. Typing page: "Make it as" becomes a generator picker; **Make It** stays the button label (Alex, 2026-12-18: "Make It is fine"), so it comes off [04](../../ui-overhaul/04-words.md)'s banned list.

**Camera:** bottom row as Camera's (last capture, Part · Scan switch, Type), one coaching hint at a time: **Take** (it's `scene.capture`). Panel as a persistent dark sheet with detents: **Drop**. Apple's camera panels aren't sheets, it fights UI-15 and the keyboard, and the plan's `.inspector` (a sheet on iPhone) already works.

**Library:** context menu with a View in 3D · Print… · Share `ControlGroup` row over Get Info, Show in Files, Show Project (Files): **Take**. Continue card for the newest plate (Books): **Take**. Get Info as `.inspector` laid out like Files' Get Info, one filled button: **Take**. Folder mosaic of four thumbnails: **Take**. iPad `Table` with sortable columns: **Change**, to after the index (#376), when there's more to sort by than name, size and date. Empty state with Import a Model and Find a Model: **Take**.

**Model page:** a compact Print… joins the toolbar once the big one scrolls away (the App Store's product page), so only one is ever visible: **Take**. Stat strip with Fits in words plus symbol, never color alone (UI-42): **Take**. Download becomes Show in Library once downloaded: **Take**. "More by the designer" shelf: **Take if the catalogs give it**.

**Discover:** the source as each editorial card's eyebrow ("Featured on Printables"; `EditorialCard` requires an eyebrow anyway): **Take**. Categories as two rows of tinted tiles with drawn motifs (the App Store's category tiles; `GeneratedArt`): **Take**, contrast checked under the title (UI-41). A failed source as a footnote with Try Again, never a dropped shelf: **Take**.

**Search:** landing with Suggested, then a Browse grid of the same category tiles (the App Store's Search): **Take**. Results with a top result, then Library, then each site with See All, then Printers and Help; scopes: **Take**.

**The plate:** a floating add `Menu` (From Library, Import a File, Generators…, Test Cube; Keynote's and Shortcuts' floating add): **Take**. View controls as Home · Fit All · a View menu in one glass group: **Take**. Slice turns into Print… once sliced: **Take**. Prepare · Preview on one canvas with the layer scrubber: **Change**, to a stretch goal once sampo-3d's wgpu renderer draws G-code in the plate; the separate G-code viewer first.

**G-code viewer:** reader chrome (close, one tool capsule with Color By, a "Layer 120 of 340" capsule), `LayerScrubber` over Print…: **Take**.

**App-wide:** one app-side `CategoryTile` shared by Discover, Search and Generators: **Take**. iPad sidebar children under Create (Camera, Generators, Plates): **Change**, to Camera and Plates only until Generators has a page.

**Confidence:** 10 of the designer's citations come from the reference index only (`~/Documents/Thingforge/Design/References/INDEX.md`, private: App Store, Camera, Pages, Books, Photos and Journal shots); each slice's researcher opens them before building.

## How each area runs (Phase 1's loop)
1. **Researcher brief:** facts on today's must-keep list, the Gallery model, the kit's API, Apple's apps (in words) and the rules. Phase 2's first round is done (2026-12-18); the design pass opens the shots the designer cited only from the index.
2. **The design pass:** a spec per area (Library; the model page, Discover and Search; Create and the plate), drafted by designer helpers from this plan and the designer pass, then checked and finished by the lead session: files owned per slice, each screen's composition with its Gallery and Apple sources, states, words, the accessibility arrangements, what must not change, checks.
3. **Engineers** build it in `App/Sources` beside the old views, behind the one switch, each in its own worktree, at most two building at once across the family.
4. **Record:** each screen's section in `docs/ui/screens.md`; a dated line in forge's [`ux-landscape.md`](../../../research/ux-landscape.md).
5. **Pictures for Alex:** snapshot suites at compact, expanded and compact at `accessibility3`, every state, dark where a screen draws its own colors; live screenshots in demo mode before and after the switch on iPhone 18 Pro Max, iPad Pro 11 and 13, Light, Dark, AX5, right to left; contact sheets; a report in forge-ios `docs/reports/`.
6. **Review and land:** a reviewer at the head SHA, the local checks, then the PR ready once (D-67's "Ready means ready").

## P2.1 Library (first: the core flow from file to print)
**Today:** `Projects/` (ProjectsView, LibraryBrowser, LibraryColumns, LibraryInfoView, ProjectDetailView, PrintAgainView, SaveLocationViews, LibraryMenus, LibraryOpen, LibraryItems), `Workspace/KeptPlateViews.swift`, the iPad sidebar's Library and Locations rows in `RootView.swift`. Suites: `LibrarySnapshotTests`, `KeptPlateSnapshotTests`.

**Model:** `scene.library` (`CollectionBrowser`, a `HorizontalMenu` of kinds in a `.stickyBar`, `CollectionViewMenu`, `.selectMode`, `ModelCard`, `MediaCard` and `MediaRow` with `RowChip`s, `FilteredEmptyState`, zoom into the page), `kit.collection-browser`, the card entries, `kit.tile-to-page`, `kit.nested-menus`. Apple's apps: Files (Get Info with a filled Open, "Information" rows, Where as a path; the context menu's top row Copy · Move · Share), Photos (one menu for sort, filter and view options), Books (a library grid with progress capsules; Home's Continue card), Notes (list and gallery of the same content).

| Screen | Built from | Keep from today (UI-52) |
|---|---|---|
| **Library root** (`LibraryView`) | `CollectionBrowser` grid or list, kinds in a `HorizontalMenu` (All · Models · G-code · Scans, per decision 3) in `.stickyBar`, `CollectionViewMenu` (Show As, Sort, Folders First, Show Everything Inside, Group by Project), `.searchable` with scopes and the footer's "Search All of Library / Search Everywhere", Continue (the newest kept plate) as a card at the top; `.navigationSubtitle` "N items" | folders and locations; the title menu's save location (D-12 rev 6); Add a Folder, Import, Find a Model; Columns on iPad (app-side, since the kit's browser has grid and list only); pull to refresh |
| **Folder and project pages** | the same browser for a folder; the project page as a `List`: hero, Print… (decision 3), Prints, Scans, Files | every route today: folder → folder page, project → project page, file → plate, G-code viewer or Quick Look (the scene routes everything to a model page; Library keeps its kinds) |
| **Cards and rows** | `ModelCard` (art from `LibraryThumbnails`, source, marks for kind), `MediaCard` for G-code with its thumbnail, `MediaRow` with chips (size, date, material) in the list; a card's context menu with a preview (SWIFTUI-35): View in 3D, Print…, Share, Get Info, Show in Files, Show Project | Get Info, Show in Files, Print Again only for G-code that has printed |
| **Select mode** | `.selectMode` with Share and Show in Files (and Remove for plates) in the bottom bar (UI-12) | — (new per the scene, within D-12) |
| **Get Info** (`.inspector`) | Files' Get Info: thumbnail, name, kind and size, View in 3D or Print… (filled, by kind), Information rows (`LabeledContent`), Where as a path, Prints and Scans | every fact today |
| **Print Again** (sheet) | a task sheet: the file, the printer, Upload and Print → Phase 1's preflight pushed inside, Export (Share, Save to Files) | the connection states and their words |
| **Kept plates** | Continue as a `.buttonStyle(.card)` link; See All as a `List` with swipe to discard and its dialog; the keep prompt as today | today's behavior (plates saving themselves is the old [06](06-library.md)'s, a feature) |
| **Save location** | `FirstSaveNote` as a sheet with stacked buttons (UI-24), no glass in content; `SaveToRow` as a `Picker` | — |
| **iPad sidebar** | kinds and folders as today, with the kit's words | "saving here" |

- **Kit gaps, app-side:** a columns layout; a sectioned browser (folders and files); a folder card (`ArtCardLayout` isn't public); a thumbnail loader; the path menu.
- **Logic:** none new (decision 2).
- **Slices:** L1 root, browser, cards and select (owns the new `Library/` files); L2 pages, Get Info, Print Again, kept plates, save location.
- **Switch:** the one overhaul switch at `RootView`'s Library tab and sidebar rows.

## P2.2 The model page, Discover and Search
**Today:** `Discover/` (DiscoverView, DiscoverHomeContent, DiscoverModel, CatalogCards, CatalogPages, CatalogItemView; DiscoverSettingsView moved to Settings in Phase 1), `Search/` (SearchView in `Discover/`, SearchBrowseView, SearchBrowseState, DiscoverSourcesSheet, and Phase 1's PrinterLists). Suites: `DiscoverSnapshotTests`, `SearchTests`.

**Model:** `scene.discover` (a paging hero `Shelf` of full-bleed `EditorialCard`s, `ShelfSection`s with See All, `RankedRow`s, offline and empty states, zoom into the page), `scene.model-page`, the search page in `SceneShell`, `native.search` (scopes, tokens, suggestions), `kit.shelf`, `kit.shelves-and-headers`, `kit.content-states`, `kit.catalog-sign-ins`. Apple's apps: the App Store (Today's editorial cards, Apps' shelves and charts, the product page with its stat strip, expandable description and More By; Search's landing with Suggested rows and a Browse grid of category tiles), Games (a hero with page dots, scopes as chips), Books' Home, TV, News (search landing tiles, results grouped with See More).

| Screen | Built from | Keep from today |
|---|---|---|
| **Model page** (`ModelPageView`, used by Discover, Library and Search) | the scene: full-bleed paged media under `MediaScrim`, glass View in 3D (a 3D cover), the title fading into the bar (`ToolbarItem(.title)`, `.scrollEdgeEffectStyle(.soft)`), Print… (filled) and Download (bordered), `MetricStrip` (size, fit to the printer, material, layers when known), the license as a card with ↗, `ExpandableText`, Files as a `RowsCard`, Share in the toolbar, Report and Hide in `.secondaryAction` | sizes, fit (in words, not just color), license, instructions, printing notes, files, links, the AI mark, Added to Library → Show in Library, the site menu |
| **Discover home** | `ContentStateView` around it (loading as redacted shelves, offline with Try Again, partial failures as a per-source note, where today they're dropped), the hero `Shelf` of `EditorialCard`s, `ShelfSection`s (Featured, Originals, each site, Bookmarks) with See All by `NavigationStack(path:)`, Continue, Browse by Category as tiles | every shelf and source today, the tips, the "From other sites" link-outs, the date of the Featured list, pull to refresh |
| **Lists and categories** | `CollectionBrowser` grid of `ModelCard`s; errors with Retry; empty with its action | paging as you scroll |
| **Search** | one global field by size class (SWIFTUI-49: on the `TabView` at compact width, in the page's drawer at regular; the Gallery's `ShellSearchField` logic rebuilt in the app); before typing, Suggested rows and recent searches; the system's scopes; results grouped by source with See All; `ContentUnavailableView.search` | every source, the sign-in tip, Your Library, Printer (Phase 1's lists), Help, the debounce |
| **Discover sources sheet** | a `Form` with `CatalogSiteRow`s, `Button(role: .close)` | sign in and out, Show the Sign-In Card Again, Browse in Safari ↗ |

- **Kit gaps, app-side:** the search field's placement helper; category tiles; "fits turned" (`PrinterFit` has fits, tight and too big); an optional eyebrow (`EditorialCard` requires one).
- **Logic:** keep `Catalog.home()`'s failures for the offline and partial states (a small, tested change in `DiscoverModel`).
- **Slices:** D1 the model page (first, since Library links to it); D2 Discover home and lists; D3 Search.
- **Switch:** the one overhaul switch; the model page follows it everywhere it's opened.

## P2.3 Create and the plate (largest; three slices)
**Today:** `Create/` (CreateView, TypingPage, CaptureDetails, CreateGoals, TemplateSuggestion, PartMaker, ObjectCaptureFlow, ScanModelView, ScanReviewView, CameraPieces, PhotoModeControls, sessions), `Workspace/` (WorkspaceView with its three arrangements, WorkspaceModel, PrepareInspector, SliceInspector, SliceHandOff, ObjectList, PreviewPane, GCodeFileView). Suites: `CreateSnapshotTests`, `DepthOverlaySnapshotTests`, `ScanModelTests`, `ScanReviewTests`, `WorkspaceSnapshotTests`.

**Model:** Create's page in `SceneShell` (a `List` of ways in opening covers); `scene.capture` (`CaptureFeed`, `MediaScrim`s, `CaptureTopBar` with `CaptureBadge`s and glass toggles, `CoachingCapsule`, `FloatingModeSwitch`, `CaptureToolTray` with `CaptureShutter` and `LastCaptureButton`, `.captureSurface()`, `.swipesBetweenModes`); the `kit.capture-*` entries; `scene.plate-editor` (`GlassToolPalette`, a `GlassButtonGroup` for zoom, `.bottomBar` Undo and Redo, Slice with `.prominentButton(.glass)`, `.inspector` with `NumberEntry` rows, `.navigationSubtitle` "N parts · fits <printer>"); `kit.layer-scrubber`, `kit.slice-summary`, `kit.transform-handles` (for its readout, not its drawing). Apple's apps: Camera (zoom stops, mode capsule, last photo, controls drawer), Magnifier (a dark glass panel over the camera), Preview's document scanner (X leading, check trailing, a captured-count thumbnail), Keynote and Pages (one grouped glass capsule, a floating add button, a partial-height format sheet over the canvas), Photos' editor (Cancel and Done, a mode capsule, a tool palette with a grabber, Done dim until changed).

| Slice | Screens | Built from | Keep |
|---|---|---|---|
| **C1 Create home and typing** | the home with the camera as headliner (decision 5, reshaped by the designer pass); the Generators shelf and editor, built around the generator manifest (decision 10: today's four shapes aren't rebuilt); the typing page as a `Form` (what to make, dimensions with source badges, a generator picker, AI suggestions with their marks, UI-28), the dimension entry with `NumberEntry`, Describe as a sheet | Create's page in `SceneShell`; `kit.number-entry`; `kit.chip-toggle` | the goals Part and Scan, starter chips, every AI path and its marks, drafts as today, Make a Part until Alex decides what Make It builds |
| **C2 The camera and scan** | the camera page as a full-screen cover, rebuilt on the kit's capture pieces, replacing the 15 local copies (the three same-name types removed); scan review and the reconstruct flow; Object Capture's own screen as Apple's, wrapped with our X and coaching | `scene.capture`; the `kit.capture-*` entries | measuring, the depth overlay, lens and macro (app-side; `ZoomDial` covers stops only), Type a Number, Questions, Photos and Walk Around, full screen, landscape, every device-only path (LiDAR, Object Capture) |
| **C3 The plate and G-code** | the Workspace chrome on the real canvas (decision 6), the inspector's `Form`s with `NumberEntry`, `SliceSummary`, the slice hand-off pushing Phase 1's preflight, the layer preview with `LayerScrubber`, the G-code viewer (dark, `Button(role: .close)`, an error with Retry); the cover zooms from its source (UI-7) | `scene.plate-editor`, `kit.canvas-editor`, `kit.layer-scrubber`, `kit.slice-summary` | the three arrangements by size class, the objects list, profiles, common settings, the slice record, kept plates, AR |

- **Device-only and performance:** LiDAR, Object Capture and the camera show as placeholders in snapshots (`drawsCamera: false`, `drawsCanvas: false`); C2's pictures come from a device pass with Alex. The plate at 120 Hz and the camera's frame rate are checked with Instruments before ready.
- **Splits:** `CreateView.swift` into a home, a camera screen, a typing page and a scan flow, one type per file (SWIFTUI-1).
- **Switch:** the one overhaul switch.

## P2.4 App-wide: words, catalogs, shell, extensions, demo, clean-up
- **Words and catalogs:** the area tables created in P2.1–P2.3; a Shared table; the glossary lint over `App/Sources` (banned: Workspace, Save for Later, Keep, Send to printer, "Prints" for files, Machine, Capture as a label, Forge as the product, Open on the Plate, Add to Library); forge `docs/glossary.md` and the Help page "Words in Thingforge" ([04](../../ui-overhaul/04-words.md)).
- **The shell:** the selected tab in `@SceneStorage` (SWIFTUI-8); the sidebar rows on the kit's words; `forge://` deep links for every new page (library item, model, printer, settings); `RootView`'s `.shared` reads passed in once.
- **Extensions:** the share extension on the kit (no glass in content; the title "Save to Thingforge"; ForgeUI's tokens), Quick Look's preview without a fixed font size (on wgpu once #220 lands); their strings in a catalog.
- **Intents and Spotlight:** project entities with thumbnails; Spotlight skipped in demo mode.
- **Demo mode** (the old [11](11-demo.md)): a "Demo" label with Exit, entry points in the welcome and the empty Printer tab (Phase 1 adds the welcome's), sample history, a draft and a scan: what the pictures and store screenshots need.
- **Store screenshots UI test:** tab names and labels fixed, added to a test plan.
- **Clean-up** (the old [12](../../ui-overhaul/12-cleanup.md)): RealityKit out (#219, #220); duplicates (3 Keychain wrappers, 4 `JSONValue`s) only where the overhaul touches them; dead code; `ScratchS1RenderTests.swift` and other scratch files removed.

## Then Phase 3: docs, and switching on
- **Docs pass** (the old [16](../../ui-overhaul/16-docs-pass.md)): the 9 help pages rewritten for the new screens; new pages (words, the printer's look, appearance and units); tips and Shortcuts phrases; forge-ios `docs/app/*` and `docs/features/*` (Discover's search paragraph and the Workspace's RealityKit paragraph are stale today); `docs/ui/screens.md` complete; this folder's 05–16 moved to `done/` with outcomes.
- **Switching on:** one PR, after Alex approves every area, turns the switch on for everyone and deletes it, the old views and their snapshots (decision 9). Then Ship's remaining checks run on `main`: the full snapshot pass, contrast and the accessibility audit, a device pass.

## Order and waves
| Wave | Work | Engineers | Alongside |
|---|---|---|---|
| P2-W1 | L1, L2 (Library) | two | a researcher refreshing Phase 2's Apple references for Discover |
| P2-W2 | D1 (model page), D2, D3 | three in turn | a reviewer for the Library PR |
| P2-W3 | C1, C3 | two | device pass preparation for C2 |
| P2-W4 | C2 (camera and scan) | one, with a device pass | a reviewer for Discover |
| P2-W5 | P2.4 | two | a verifier on `main` |
| P3 | docs, the switch-on PR | — | — |

## PRs
At least one per area (Library, Discover and the model page, Create, the plate, app-wide), each a draft into `main`, reviewed and checked at its head SHA, marked ready once, with auto-merge (D-67). Each carries its area's snapshot suites and a release note under `Under the hood:` while the switch is off.

## Verification (each PR)
- The build (the app and the Gallery); the `Unit` plan; the PR's snapshot suites; `swift test` for touched packages; `scripts/check.sh`; the docs check.
- `git diff --stat origin/main -- Gallery Packages/ForgeUI TestSupport` is empty.
- The area's behavior tests pass unchanged: `LibraryTests`, `DiscoverSitesTests`, `CreateTests`, `WorkspaceTests`, `SlicingTests`, `PhotoImportTests`, `ScanModelTests`.
- A grep finds no closure links, `.shared` in a view, literal colors or `Binding(get:set:)` in any new file.

## Risks
- **D-45** (Create camera first becomes camera headlined, the camera a cover) is amended with the Create area; D-12 is kept (decision 1).
- **The frozen kit** lacks columns, sections and a folder card for Library, and its plate pieces are drawings: more app-side pieces, each listed for the kit's next release.
- **Create's device-only paths** can't be checked in the simulator: C2 needs Alex's device pass.
- **Generators arrive on the core's schedule** ([`generators.md`](../../generators.md)): C1 builds the shelf and editor around the manifest, so it doesn't wait for any one generator, but the shelf stays empty until the first lands.
- **Size:** ~12,000 lines of views rebuilt; old and new coexist until the switch-on PR.
- **Strings:** ~1,400 literals; a catalog per area keeps the PRs small, but the lint only lands at the end.
- **CI:** five or six ready macOS runs for Phase 2; PRs no longer run the Gallery's matrix, so each is shorter.
