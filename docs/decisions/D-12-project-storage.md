# D-12 · Project storage

**Status:** Decided (rev 4); adoption rules Proposed (2026-12-09) · **Updated:** 2026-12-09

Alex is fine with the app reading and writing iCloud Drive (rev 3's "no" meant the code repo on the Mac). His existing **Documents › Interests › 3d Printing** folder already syncs through iCloud (Desktop & Documents) and holds models, G-code, projects, and other files, so Forge works in that folder instead of starting a new one.

**Where projects live, in order:**
1. **A folder Alex picked** (his 3d Printing folder): chosen once with the system folder picker; the app keeps a security-scoped bookmark. No iCloud entitlement needed.
2. **The app's own iCloud folder** (*iCloud Drive › Forge*, public document scope): for a setup without a chosen folder. Needs the iCloud capability (paid Developer Program).
3. **On this iPhone** (*On My iPhone › Forge*): fallback when iCloud is unavailable; the app offers to move projects later.

**Adopting an existing folder, with no up-front mapping:**
- **Nothing moves.** Forge never renames, moves, or deletes Alex's files. It only adds a `forge.json` and its own subfolders to projects it saves into.
- **Projects are inferred.** A folder that directly holds models (STL, 3MF, OBJ, SCAD, STEP) or G-code is a project; a folder that only holds folders is a group, so category folders keep working; loose files at the root show under "Unsorted"; folders with neither are hidden (a "show all" toggle brings them back).
- **Old files work right away:** browse, re-slice a model, reprint a G-code. Forge reads Cura and Orca G-code headers (time, filament, layer height) for display. Marlin-era G-code generally runs on Klipper, but re-slicing is better for anything fiddly.
- **Mapping is optional, per project:** "Organize" suggests grouping old files into iterations from names and dates; nothing changes until Alex confirms. Moving a file out of "Unsorted" is an explicit action.

**Forge's own layout** (for what it creates): readable iteration folders (`v003 taller arches/`, label optional) with `slices/<timestamp>_…/` holding `model.gcode`, `slice.json`, and `hardware.md`; all bookkeeping in one `forge.json` per project. Folders still make sense in Finder and Cura.

Import and export work anywhere through the document picker and share sheet, and files can be opened in place. Iterations, slices, prints, and captures are append-only folders, so iCloud conflicts are rare; `forge.json` is written with file coordination, and a conflict copy is shown in the app, never silently merged. Capture folders are big (hundreds of MB) and count against iCloud storage; the app offers to delete capture images once the Mac's model exists. The Pi stores no projects. Code lives in `~/Development` (D-02).
