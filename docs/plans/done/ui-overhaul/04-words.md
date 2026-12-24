# 04 · Words

**Status:** In progress: the String Catalogs per area, the Help page "Words in Thingforge" and the glossary lint over the rebuilt screens landed in Phase 2 (P2.4); forge's [`docs/glossary.md`](../../../glossary.md) came with [Phase 3](phase-3.md)'s docs pass (step 5), and the lint over every screen landed when the rebuilt screens went on for everyone (step 6, h3ckman/forge-ios#430, 2026-12-23), banning Make a Model too; the scan's "Use This Model" button waits for Alex's word · **Part of:** [the UI overhaul](README.md) · **Size:** M · **Updated:** 2026-12-23

**Outcome:** closed with the UI overhaul on 2026-12-24 ([its outcome](https://github.com/h3ckman/forge/issues/212#issuecomment-8021870552)). What this section planned and the overhaul didn't build is tracked in [h3ckman/forge-ios#393](https://github.com/h3ckman/forge-ios/issues/393).

**Goal:** One word for one thing, and it's the word a desktop slicer uses. A beginner who learns Thingforge can then sit down at OrcaSlicer, PrusaSlicer or Bambu Studio and already know the names.

## Today
The audit on 2026-12-14 found the following.

**One thing, several words:**
- **An item on the plate** is an *object*, a *model* or a *part*.
- **A G-code file** is a *print*, a *G-code file* or a *slice*.
- **A measured value** is a *dimension*, a *measurement*, a *size* or a *number*.
- **A parametric design** is *Make it as*, a *template* or *Sizes*.
- **Other pairs:**
  - Machine and printer profile;
  - Filament and Material;
  - Make It, Make a Model and Use this model (*Make It* stays, Alex, 2026-12-18; the other two go);
  - the five words for a failed job: Stopped, Failed, Ended, Print error, and the help page's "OK"/"Healthy" pair for status.

**One word, several things:**
- **Model:** a 3D file, the AI model, or the printer model.
- **Print:** a G-code file (Library's "Prints"), a job, a printed object, or a verb.
- **Plate:** the screen, "Plate 1", the button back to Prepare, or the physical build plate.
- **Part:** Create's goal, an item on the plate, or the object being scanned.
- **Saved:** a Discover bookmark, or files written to Library. Now Discover's only; Library's files are downloaded or imported.
- **Continue:** kept plates in Library, recent projects in Discover, or "next".
- **Import:** makes a project in Library, but opens a plate that isn't saved in Create.
- **Capture:** a Create folder, Apple's Object Capture, or any `.usdz` file.
- **Export:** a hand-off step, or a kind of printer.

**Verbs that don't say what happens:**

| Label | What it actually does |
|---|---|
| **Slice** (project page) | Only opens the plate |
| **Send to printer** | Only uploads. Prusa's "Send to printer" can start a print |
| **Print Again** | Shows on files that were never printed |
| **Open** (with a folder icon) | Opens a model |
| **Open in Thingforge** | Files things away and opens nothing |
| **Keep** | Saves outside Library, and the plate still says "Unsaved" |
| **Add to Library** | Makes a new project on every tap |
| **Open on the Plate** | Is the only way to see a Discover model in 3D, even though our Quick Look extension already shows models |

**Where we clash with desktop slicers:**
- **Project:** on the desktop it's a `.3mf` with plates, objects and settings. Ours is a folder, and we list a `.3mf` as a "model".
- **New Plate:** does what the desktop calls New Project.
- **Part:** on the desktop it's a piece inside an object.
- **"Print settings":** in PrusaSlicer it means the process alone.

**Other leftovers:**
- The old name "Forge" still reaches people (`ProjectsStore.swift:331`).
- There's old wording in Info.plist:118, `getting-started.md` and the store listing.
- The App target has **no String Catalog**, so every rename is an edit in Swift.

## The glossary (proposal)
| Word | Means | Desktop equivalent | Never call it |
|---|---|---|---|
| **Model** | A 3D file you can look at or print: STL, 3MF, OBJ (STEP and others listed, opened where we can) | model or object | part, capture, print |
| **Project** | A folder for one thing you're making. It holds the models, plates, G-code, scans, prints and versions | Fusion's project. A desktop `.3mf` is a **plate file** inside it (below) | — |
| **Version** | A numbered state of a project's design (v1, v2…), each saying what changed | iteration | — |
| **Plate** | The build plate, with the objects arranged on it, ready to slice. The screen is **Prepare** before slicing and **Preview** after | plate; the Prepare and Preview tabs | workspace, page |
| **Plate file** | A saved plate (a 3MF with settings) that opens in OrcaSlicer or Bambu Studio | project (.3mf) | kept plate |
| **Object** | One item on a plate | object | model, part |
| **Slice** | Turning a plate into G-code (a verb only) | slice | a noun for G-code |
| **G-code** | The file a printer runs, made by slicing (`.gcode`, `.bgcode`) | G-code | print, slice |
| **Print** | A job on a printer, and its record: time, filament, result, photo, notes. Also the verb | print, job | a G-code file |
| **Printer profile · Filament · Process** | The slicer's three profiles. Together they are the **print settings** | printer, filament and process presets | machine, material (in the slicer) |
| **Scan** | A model made from photos of a real object | scan | capture |
| **Draft** | Unfinished work in Create (measurements, photos, notes, scan photos), which you can come back to | — | capture, save for later |
| **Measurement** | A value you measured or typed, with where it came from (LiDAR ±, calipers, typed, AI) | — | number, dimension, size |
| **Generator** | A design you set sizes for; Thingforge builds it on the device (D-61). Thingforge Originals become presets of generators | parametric model, OpenSCAD Customizer | template |
| **Library** | Every project and file Thingforge reads, on this device and in folders you add | — | — |
| **Location** | A folder you added to Library (the Files app's word) | — | group, unsorted |
| **Saved** | A Discover item kept for later, on the Saved shelf. No files are written until you **Download** it | like, collection | bookmark |
| **Printer health** | The checks over a printer's logs and history | — | doctor |

Decisions inside the glossary:
- **"Generator"** for the things you set sizes for: decided (Alex, 2026-12-18, [D-61](../../../decisions/D-61-generators-one-format-built-on-the-device.md)), replacing *Template*.
- **Saved** for Discover's kept items, with a bookmark icon (Alex, 2026-12-23: "I'm ok with that word"), replacing the earlier Bookmarks or Want to Print.

## Verbs: one per action
| Where | Today | Becomes | Does |
|---|---|---|---|
| A model (Discover, Library, model page) | Open on the Plate | **Print…** | Opens Prepare with this model on a new plate, using your printer's profiles |
| A model page | (missing) | **View in AR** | AR Quick Look at real size |
| Discover | Add to Library | **Download** (then **Show in Library**, once it's in Library) | Saves files, source and licence to a new project, once |
| Discover | Save / Saved | **Save / Saved** (Alex, 2026-12-23) | Keeps it on the Saved shelf; Library's files are never "saved" |
| A project page | Slice | **Print…** | Says what it does (**Open** is never a button label, below) |
| Plate | Slice / Slice Again | **Slice** | Unchanged |
| Plate, after slicing | Print… / Export… | **Print…** · **Export G-code** | Hand-off |
| Hand-off | Upload and print… → Start print | **Print** (preflight, then start) | |
| Hand-off | Send to printer / Upload without starting | **Upload Only** | Never "send" |
| Closing a plate | Keep / Discard | Plates **save themselves** into their project, or into Recent as "Untitled plate" until you choose **Save to Library** | iOS document behaviour; no prompt |
| Create | Make It / Make a Model / Use this model | **Make It** stays (Alex, 2026-12-18: "Make It is fine"); a generator's page: **Save to Library** and **Print…**. Scan: **Build Model** | |
| Create | Save / Save for Later | **Save Draft** (or automatic) | |
| Create | Type a number / Questions | **Enter a size** / **Guide me** | |
| Library | Print Again | Only on G-code that has printed | |
| Share sheet | Open in Thingforge | **Save to Thingforge** | Says where it went: "Saved to Library › Hook" with Open |
| Search | Your library › Prints | **G-code** | |

### Looking and printing (Alex, 2026-12-18; [Phase 2](phase-2.md), decision 3)
- **View** (or **View in 3D** where a picture is showing) only looks: it opens the 3D viewer and never changes anything.
- **Print…** always leads somewhere that ends in printing: the plate for a model, the preflight for G-code.
- **Open** is never a button label: it says neither.
- **Where it applies:**
  - **Model page:** Print… is the one filled action; View in 3D is a glass button over the pictures (or a bordered button under the title when there are none); Download (bordered) when the model isn't in Library yet.
  - **Library:** a tap on a model opens its model page; its long-press menu leads with View in 3D, then Print…, Share, Get Info, Show in Files. A tap on G-code opens the G-code viewer, where Print… opens the preflight (Print Again only for G-code that has printed). A project opens its page, led by Print….
  - **Search and Discover:** cards open the model page, never the plate.

## How it lands
1. The glossary becomes a kept-current doc in forge (`docs/glossary.md`), linked from `ui-design.md`. It replaces PR #126's word list.
2. It also becomes an in-app Help page, "Words in Thingforge", with a "For desktop users" column.
3. Add **String Catalogs** to the App target, one table per area (Discover, Create, Library, Printer, Settings, Shared).
   - This makes renames safe, prepares for localisation, and stops parallel sessions colliding in one file.
4. One pass over every string in Swift, the help pages, tips, intents and Shortcuts phrases, Info.plist, the Live Activity, notifications and the store listing.
5. A CI word check fails on banned UI words:
   - Workspace;
   - Save for Later;
   - Keep (plate);
   - Send to printer;
   - "Prints" for files;
   - Machine;
   - Capture, except "Object Capture" in Help;
   - Forge as the product name;
   - Open on the Plate;
   - Add to Library.
   It also warns on synonyms.
6. **AI wording:** say "AI" or "Apple Intelligence", never "model", for AI features. "Download Thingforge AI (1.2 GB)".

## Done when
- [ ] The glossary is agreed, written in forge, and in the app's Help.
- [ ] Every screen uses it. The word check runs in CI.
- [ ] The verbs table is implemented. Each verb does what it says, and nothing opens something other than what its label names.
- [ ] The App target uses String Catalogs, one table per area.
