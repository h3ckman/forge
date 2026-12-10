# OrcaSlicer CLI notes

_**Exact flag list:** [`orca-cli-flags.md`](orca-cli-flags.md), generated from OrcaSlicer's own source for the version we ship (`tools/orca/cli_reference.py`; 61 options in 2.5.3). Where it and this page disagree, the generated list wins. Printago's reference also lists flags OrcaSlicer 2.5.3 doesn't define (`--export-png`, `--camera-view`, `--skip-useless-pick`, `--import-positions`, `--check-preset`, `--estimate-mode`, `--switch-process`, `--old-to-new-filament-map`); they look inherited from Bambu Studio, whose CLI has them. Orca's code still reads a few of those keys, but its parser has no definition for them, so they're probably rejected (check in spike S1)._

_Reviewed 2026-12-09 from Printago's third-party reference (printago.io/slicer-cli/orca: the index, the long-form guide, and all 71 flag pages). Printago reverse-engineered it from `--help` and the source; it's current to OrcaSlicer 2.5.3. Verify details against the real binary in spike S1 before relying on them._

## Where we use the CLI
| Where | Version | Why |
|---|---|---|
| Hub (Pi, arm64) | 2.5.x (official aarch64 builds start at 2.5) | Estimates in the AI design loop; mesh checks and repair for scans |
| SlicerKitOrca golden tests (Mac, CI) | Same as SlicerKitOrca's engine (2.5.x from 0.1.0) | Expected G-code and resolved settings, so "phone = desktop" can be checked |
| Final G-code | Never the CLI | Always SlicerKit on the phone (whichever engine the plate uses) |

## Version notes that matter
- **2.5.0** added `--strict`, `--export-statistics`, `--repair`, `--inspect-mesh`, `--inspect-paint`, `--ground-largest-face`, `--ground-face-normal`, `--ground-face-point`, and `--align-to-y-axis`, and turned `--allow-rotations` off by default. **None of these exist in 2.4.2.**
- 2.4.0 added `--logfile`; 2.3.2 added `--allow-mix-temp`; 2.5.1 and 2.5.3 changed no flags.
- SlicerKitOrca's first local build uses 2.4.2 (first light only); SlicerKit 0.1.0 ships on 2.5.x, so the device, the hub, and the golden tests share one version (D-06).

## Recipes
**Hub estimate (2.5.x), one temporary job folder per run:**
```bash
mkdir -p "$JOB/datadir" "$JOB/out" "$JOB/tmp"   # Orca won't create these
mkfifo "$JOB/progress"                          # start the reader before Orca, or progress is silently dropped
TMPDIR="$JOB/tmp" orca-slicer \
  --datadir "$JOB/datadir" \
  --load-settings "machine.json;process.json" \
  --load-filaments "filament.json" \
  --mtcpp 2000000 --mstpp 120 \
  --arrange 1 \
  --slice 0 --export-statistics \
  --pipe "$JOB/progress" --logfile "$JOB/orca.log" \
  --outputdir "$JOB/out" model.stl
# → out/plate_1.gcode, out/plate_1.statistics.json, out/result.json. Delete $JOB afterwards:
#   a run can leave 200–500 MB of temp files (check in S1 that TMPDIR catches them).
```

**Golden expectations (Mac, desktop OrcaSlicer matching SlicerKitOrca's engine):**
```bash
ORCA="/Applications/OrcaSlicer.app/Contents/MacOS/OrcaSlicer"   # verify the executable name
mkdir -p "$T/datadir" "$T/out"
"$ORCA" --datadir "$T/datadir" \
  --load-settings "machine.json;process.json" --load-filaments "filament.json" \
  --slice 0 --export-settings "$T/out/resolved.json" \
  --outputdir "$T/out" cube_20mm.stl
```
- Actions run in command-line order: `--export-settings` after `--slice` includes slicing-time additions; before it, it's a pre-slice snapshot.
- From 2.5.x, add `--export-statistics` (per-layer and per-object figures) and `--strict`.

**Mesh checks and repair (hub):**
- `--info model.stl` (exists before 2.5): per-object size, facet count, manifold yes/no, part count, volume, open edges. Report on stdout, logs on stderr.
- `--inspect-mesh` (2.5+): JSON with bounding boxes and convex-hull faces (normal, area, center), for picking a bed face with `--ground-face-normal` or `--ground-face-point`.
- `--repair` (2.5+): Fix Model (closes holes, turns faces outward, removes self-intersections). A failed repair is only a warning and the object slices anyway, so pair it with `--strict` or check the log. Exporting the repaired mesh as STL isn't documented; test `--export-stl` in S1.
- `--ground-largest-face` (2.5+) lays scans flat. `--orient 1` (scores overhang area, contact area, hull area, contour complexity, and low-angle faces; uses `support_threshold_angle`) runs after other transforms and overrides grounding.

## Profiles
- `--load-settings "machine.json;process.json"`: each file needs `"type"` (`machine` or `process`) and `"from"` (`system`, `user`, or `User`); user presets name their system parent in `inherits`. Two files of one type is an error. Pass the machine first.
- `--load-filaments "f1.json;…"`: one file per slot, `"type": "filament"`; user files inherit unset fields from their system parent.
- **Unknown keys silently fall back to defaults**, so a typo goes unnoticed. Validate keys ourselves (SlicerKit already treats unknown override keys as errors, checked against the engine's schema).
- Priority: command-line flags > `--load-settings`/`--load-filaments` > values embedded in a 3MF.
- `--export-settings` writes the fully merged config (every value as a string, vectors as string arrays, print-host credentials dropped). It can't be fed back into `--load-settings`. Use it to check SlicerKit's `ProfileLibrary` resolution against Orca's.
- `--datadir` holds presets, config, OTA cache, and logs. Headless mode doesn't create its subfolders; an empty datadir means no vendor profiles; parallel runs sharing one datadir can overwrite each other. Use one per job.
- `--normative-check` (on by default) aborts when a 3MF's config has post-processing scripts. Keep post-processing out of profiles we slice headless.

## Outputs and exit codes
- `--slice 0` slices all plates; `N` slices plate N (1-based). STL and plain 3MF files have no plates, so N resets to 0.
- `--outputdir` must already exist. It receives `plate_N.gcode`, `result.json` (always), PNGs, and the export 3MF.
- `--export-3mf` writes a `.gcode.3mf` ZIP (G-code at `Metadata/plate_N.gcode`, `slice_info.config` with time, filament, and layers), not raw G-code. The outputdir is string-prefixed even onto an absolute path. Moonraker wants raw G-code, so use `--outputdir`.
- `result.json` lists warnings (Linux) with stable classes.
- Known exit codes: `-100` warning under `--strict`; `-3` invalid parameters (e.g. `--strict` with `--no-check`, a malformed `--ground-*`); `-25` statistics write failed; `-58` `--mstpp` exceeded. `--export-png` and `--export-stl` can fail and still exit 0.

## Running on the Pi safely
- `--mtcpp <n>` refuses plates over n triangles before slicing (omitted or 0 = no limit); it protects the Pi from huge scans.
- `--mstpp <s>`: wall-clock limit per plate (default 300 s), checked only after a plate finishes. Keep the hub's own subprocess timeout too.
- Progress: `--pipe` works on Linux only. Events are `{plate_index, plate_count, plate_percent, total_percent}` plus `message` or `warning`; lines over 512 bytes are truncated into invalid JSON, so parse tolerantly. Map them to the hub's SSE job events.
- Logging: `--debug 0–5` (default 2, warnings); `--logfile` (2.4+) needs an existing folder.
- Thumbnails need OpenGL and come out blank headless. `--export-png` can render through OSMesa on Linux but must be the only action in its run. The hub's G-code is never printed, and design previews come from OpenSCAD, so neither matters yet.
- `--help` doesn't stop the run: combined with `--slice`, it still slices.

## Flags we ignore for now
Multi-color and print-farm features: `--load-filament-ids`, `--filament-colour`, `--load-defaultfila`, `--load-assemble-list`, `--allow-mix-temp`, `--allow-multicolor-oneplate`, `--avoid-extrusion-cali-region`, `--enable-timelapse`, `--estimate-mode`, `--uptodate*`, `--old-to-new-filament-map`, `--switch-process`, `--import-positions`, `--check-preset`, `--skip-useless-pick` (several are Bambu Studio only), `--downward-*`, `--makerlab-*`, `--metadata-*`, `--clone-objects`, `--repetitions`, `--assemble`, `--skip-objects`.
- `--load-slicedata`/`--export-slicedata` cache slice results keyed on object IDs and config hashes, not geometry, so an edited mesh can silently reuse stale data. Don't use them in the design loop.
- `--convert-unit` guesses units from mesh volume; we convert units explicitly instead (D-15).
- **Worth remembering:** `--load-custom-gcodes` injects per-layer events (pauses, color changes). That's the basis for a later "pause at layer" feature (magnets, nuts).

## Sources
- Printago Orca Slicer CLI reference: https://printago.io/slicer-cli/orca (one page per flag under https://printago.io/slicer-cli/)
- Printago long-form guide: https://printago.io/blog/orca-slicer-cli-reference
