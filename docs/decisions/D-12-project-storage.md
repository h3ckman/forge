# D-12 · Project storage

**Status:** Decided (rev 4); adoption rules Decided (rev 5, 2026-12-10, from Alex's real folder); where new projects save Decided (rev 6, Alex, 2026-12-12) · **Updated:** 2026-12-12

Alex is fine with the app reading and writing iCloud Drive (rev 3's "no" meant the code repo on the Mac). His existing **Documents › Interests › 3d Printing** folder already syncs through iCloud (Desktop & Documents) and holds models, G-code, projects, and other files, so Forge works in that folder instead of starting a new one.

**Where projects live, in order:**
1. **A folder Alex picked** (his 3d Printing folder): chosen once with the system folder picker; the app keeps a security-scoped bookmark. No iCloud entitlement needed.
2. **The app's own iCloud folder** (*iCloud Drive › Forge*, public document scope): for a setup without a chosen folder. Needs the iCloud capability (paid Developer Program).
3. **On this iPhone** (*On My iPhone › Forge*): fallback when iCloud is unavailable; the app offers to move projects later.

**Adopting an existing folder, with no up-front mapping:**
- **Nothing moves.** Forge never renames, moves, or deletes Alex's files. It only adds a `forge.json` and its own subfolders to projects it saves into.
- **Projects are inferred** (`ProjectFormat.ProjectScanner`, forge-ios#5). Rev 4's rule ("a folder that directly holds models or G-code is a project; a folder of folders is a group") broke on Alex's folder: `Models/` and `Sliced Files/` hold loose files *and* project folders, and `Projects/Heck/` holds only `v1/`, `v2_…/`, `stl/`, `source/`. Rev 5:
  - **A project's parts** stay inside it: subfolders named `v1`, `v003 taller`, `v3a_facedown` (iterations), `stl`, `files`, `source`, `images`, `slices`, `prints`, … or with an `stl`/`3mf` word in the name (`MRIFLE_MECH_PARTS_STL`); and, in a folder that has models, subfolders holding only G-code (slice folders such as `fitkit2_0.4nozzle_PLAplus`).
  - **Project:** a folder with a `forge.json`, or one with models or G-code (directly or in its parts) and no other subfolders that hold any.
  - **Group:** a folder whose other subfolders hold projects, so category folders keep working; its own files show as the group's loose files.
  - **Hidden:** folders with neither, and code checkouts (`.git`, `platformio.ini`, `package.json`, `Package.swift`), so firmware trees don't show up as projects. Loose files at the root show under "Unsorted".
  - On Alex's folder (about 5,000 models and G-code files): 279 projects in about 0.4 s on a Mac, read only.
- **Old files work right away:** browse, re-slice a model, reprint a G-code. Forge reads Cura and Orca G-code headers (time, filament, layer height) for display. Marlin-era G-code generally runs on Klipper, but re-slicing is better for anything fiddly.
- **Mapping is optional, per project:** "Organize" suggests grouping old files into iterations from names and dates; nothing changes until Alex confirms. Moving a file out of "Unsorted" is an explicit action.

**Forge's own layout** (for what it creates): readable iteration folders (`v003 taller arches/`, label optional) with `slices/<timestamp>_…/` holding `model.gcode`, `slice.json`, and `hardware.md`; all bookkeeping in one `forge.json` per project. Folders still make sense in Finder and Cura.

Import and export work anywhere through the document picker and share sheet, and files can be opened in place. Iterations, slices, prints, and captures are append-only folders, so iCloud conflicts are rare; `forge.json` is written with file coordination, and a conflict copy is shown in the app, never silently merged. Capture folders are big (hundreds of MB) and count against iCloud storage; the app offers to delete capture images once the Mac's model exists. The Pi stores no projects. Code lives in `~/Development` (D-02).

**Rev 6 (2026-12-12, Alex): where new projects save is the person's choice, on this iPhone until they choose otherwise, and nothing is asked up front** (forge-ios [#119](https://github.com/h3ckman/forge-ios/issues/119), draft PR [#120](https://github.com/h3ckman/forge-ios/pull/120)).
- **First launch asks nothing, and nothing leaves the device by default:** the welcome loses its *Where projects live* step, and new projects go to *On My iPhone › Thingforge*. iCloud by default was weighed and dropped: it would break the welcome's promise that nothing leaves the device unless the person chooses (D-24), big captures would fill a free 5 GB iCloud plan unnoticed, and it needs a fallback anyway when iCloud Drive is off.
- **iCloud is offered when it matters:** the one-time note after the first save says "Saved on this iPhone. Keep projects in iCloud Drive instead, to see them on your other devices?", and one tap switches; the same choice is in Library's title menu. That choice is the app's own *iCloud Drive › Thingforge* folder once the iCloud container is on (it needs the paid developer account; until then, adding a folder in iCloud Drive). Because *On My iPhone* is deleted with the app, the first-save note and Library's empty state say where projects live.
- **Folders are added, not chosen instead:** *Add a Folder…* (in Library's title menu, its empty state and Settings › Storage) adds a folder such as Alex's *3d Printing*, read with rev 5's rules. Adding one asks once: **Save Here** (it becomes where new projects go) or **Only Show Its Projects**. Library shows projects from every folder; exactly one is the save location at a time.
- **Always visible:** Library's title menu lists *Save new projects to* with a checkmark, every folder, *Add a Folder…* and *Show in Files*; every save shows a *Save to* row; Settings › Storage lists the same.
- Rev 4's order of roots stays for reading old setups: a folder chosen before rev 6 becomes an added folder that is the save location.

