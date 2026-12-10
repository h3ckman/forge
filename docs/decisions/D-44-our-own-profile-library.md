# D-44 · Our own profile library, built from the open sources

**Status:** Decided (Alex, 2026-12-10): build our own; the design below Proposed · **Updated:** 2026-12-10

**Why:** the open slicers carry a decade of tuned, real-world profiles (OrcaSlicer ~12,000 files over 72 vendors, PrusaSlicer's 36 vendor bundles, Cura's 706 machine definitions, UltiMaker's public-domain material profiles). Settings mean nearly the same thing across the Slic3r family and map onto Cura's. One engine-neutral library built from all of them lets every engine (Orca, PrusaSlicer, our own) slice from the same profiles, and gives our engine its settings from day one.

**What:**
- **Lives in SlicerKit** (`profiles/`: data CC BY 4.0, tools MPL-2.0), so any app can use it (D-36); Forge consumes it. Plan: SlicerKit `docs/profiles.md`.
- **Facts with provenance:** every value records its sources; agreement raises confidence, disagreement is flagged. Start/end G-code, macros and descriptions are never copied: we write our own templates per firmware.
- **Layers after Cura's container stack:** machine → variant (nozzle) → material → quality → intent (Visual, Engineering, Draft) → user. Keys are SlicerKit's common settings, extended; derived settings are expressions, so our engine knows what a change affects.
- **Exporters** to Orca JSON and PrusaSlicer INI, then our engine's format. Improved over time by test prints, the scoreboard, and opt-in print records (D-41).
- **Order:** materials first (UltiMaker's `fdm_materials` is CC0), then machines, then our own quality and intent presets. Never blocks a SlicerKit release or Forge's beta, which use upstream profiles until it's ready.

**Licensing (D-23):** the sources are AGPL (Orca, Bambu, PrusaSlicer), LGPL (Cura) and CC0 (`fdm_materials`). We take facts, not expression; the EU's database right covers substantial extraction from a database, so **a lawyer reviews the sourcing before the library ships**. Not legal advice.

Cura's lessons for profiles, settings and the engine: SlicerKit `docs/slicers/cura.md`.

**Update (2026-12-10, Alex): learn from what profiles produce.** Slice our own reference models with every engine's CLI across the open and community-shared working profiles, measure the G-code, and sweep one setting at a time, to build an evidence-based settings dictionary, consensus values and our engine's spec; community submissions with outcomes welcome. SlicerKit `docs/profiles.md` › *Settings → G-code*.
