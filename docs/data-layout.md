# Data layout

_Status: proposed (2026-12-09). The format's schemas are in `spec/`; `ProjectFormat` and `ProjectStore` are described in [`architecture.md`](architecture.md); where projects live is D-12._

What Forge writes inside a project, wherever the projects folder lives (for Alex, *Documents › Interests › 3d Printing*). Existing files stay where they are and show up alongside (D-12).
```
<project folder>/                    # existing folder name kept, e.g. "Castle Dice Tower"
  forge.json                         # name, tags, source, iterations (can point at existing files)
  …your existing files and folders, untouched…
  v003 taller arches/                # iterations Forge creates; the label is optional
    model.scad | model.stl | model.3mf
    params.json                      # OpenSCAD parameters, if any
    design.json                      # DesignRequest + summary, if AI-designed
    previews/*.png
    slices/2026-12-08T1530_orca-2.5.3_0.12-detail_pla+/   # engine id + version in every slice folder name
      model.gcode  slice.json  hardware.md   # auto-written hardware snapshot
    prints/2026-12-08T1600/
      photos/  notes.md  outcome.json
  captures/2026-12-09T1010/
    images/  checkpoint/  request.json  preview.usdz  model_raw.usdz  status.json
_printer/<printer>/
  hardware.json  calibration.json    # current snapshot, clearance/flow/PA results
```
- **slice.json:** the plate's title when it was sliced (older records have none; the G-code is named after it when it leaves the app), engine (id, version, binary revision), SlicerKit version, profile names + content hashes, common settings and overrides, estimates, printer, Moonraker filename. Schema in `spec/`.
- **hardware.md:** printer, board/firmware (Klipper version), nozzle, hotend, extruder, bed, material/spool.
- **request.json / status.json:** "detailed reconstruction wanted" and the Mac helper's progress.
- Print projects are user data, never committed to any repo.
