# D-41 · A public slicing scoreboard, and print records shared by choice

**Status:** Decided (Alex, 2026-12-10, accepting P3 of `reports/2026-12-10-strategy-review.md`) · **Updated:** 2026-12-11

**Scoreboard (SlicerKit):** every SlicerKit release publishes its conformance and golden results per engine and version: the same fixtures, normalised G-code statistics, time and filament against the desktop CLI of the same version, and (once real devices run them) slice time and peak memory per device class. It's a static page built by CI from the test output, in the SlicerKit repo. It does three jobs:
1. It's the oracle for the native engine (D-32): native versus Orca, measured on every commit.
2. It gives contributors a public target to improve against.
3. It backs claims we make in public with numbers anyone can check (D-43).

**Shared print records (Forge, opt-in, D-24):** Forge already joins slice, hardware snapshot and outcome in each iteration. A user who opts in can share an **anonymised** record: engine and version, profile hashes and settings, printer model and hardware snapshot, outcome and rating, and optionally a photo. Never file names, model geometry, location, or account details.
- **What it answers:** "there's one printer" (D-32's biggest unknown), better default profiles, and honest ETAs ("Orca runs 8% over on this printer").
- **Rules:** off by default. Each record can be previewed before it's sent and deleted afterwards. The schema lives in `spec/` (CC BY 4.0), and the aggregate data is published openly. Collection needs a small service, so it comes after the hub's API conventions (`api/openapi.yaml`) and the privacy policy (D-43). It can't be part of the first public beta.

**Update (2026-12-11, Alex): measure from day one, on every platform, against every slicer.** Each run records engine and version, model, profile, printer, platform and device: slice time per stage, peak memory, binary size, the G-code measurements (GCodeKit), and similarity to the other engines' G-code for the same plate; print outcomes join later through opt-in records. Results are data files committed by CI (one per run) and published as a static dashboard, queryable with SQLite or DuckDB; no third-party analytics (D-24). What matters most, in order: prints that succeed, slice time and memory on the weakest supported device, estimate accuracy against real print time, then G-code similarity.
