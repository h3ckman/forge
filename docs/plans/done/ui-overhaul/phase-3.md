# Phase 3 · Sampo3D everywhere, the device pass, the docs and the switch-on

**Status:** Done (2026-12-24): steps 0 to 3 and 5 to 7 are done, and step 4 wasn't needed. The rebuilt screens are on for everyone (h3ckman/forge-ios#430, 2026-12-23), Ship's checks merged ([h3ckman/forge-ios#445](https://github.com/h3ckman/forge-ios/pull/445)) and passed in [a full Mac run on forge-ios `main`](https://github.com/h3ckman/forge-ios/actions/runs/51505757964), and Alex's device pass found no new bugs (2026-12-24) · **Outcome:** [h3ckman/forge#212's outcome](https://github.com/h3ckman/forge/issues/212#issuecomment-8021870552); the known accessibility findings stay open under [h3ckman/forge-ios#442](https://github.com/h3ckman/forge-ios/issues/442) (Alex, 2026-12-23) · **Part of:** [the UI overhaul](README.md) · **Issue:** [h3ckman/forge#212](https://github.com/h3ckman/forge/issues/212) · **Follows:** [Phase 2](phase-2.md) · **Updated:** 2026-12-24

**Outcome:** the UI overhaul closed on 2026-12-24 ([its outcome](https://github.com/h3ckman/forge/issues/212#issuecomment-8021870552)). Known accessibility findings stay open under [h3ckman/forge-ios#442](https://github.com/h3ckman/forge-ios/issues/442), as Alex ruled on 2026-12-23.

**Goal:** The UI overhaul switched on for everyone, on Sampo3D. The app's 3D runs on Sampo3D's camera, readers, renderer and geometry core, with RealityKit's plate and preview, PartMaker, CatalogKit's `ShapeRecipe`/`ShapeMesh` and MeshKit gone. Alex has run the device pass and approved every area, the docs describe the app as it is, and the switch-on PR is merged into forge-ios `main`.

**The mantra:** "One Thingforge before anything new." **Don'ts:** no new features (the scope freeze); no toolchain, dependency, CI or kit changes (each has its own issue and owner); ForgeUI and the Gallery stay frozen, and kit gaps go on a list for the kit's next release; no generators beyond parity unless Alex orders them in.

## Where it starts (2026-12-21)
- **On forge-ios `main`, behind `OverhaulSwitch.rebuilt`** (Settings › Developer › Rebuilt Screens): Phase 1 (h3ckman/forge-ios#378, `6a01f49d`), Phase 2 (h3ckman/forge-ios#379, `18767434`), the app-wide pass P2.4 (h3ckman/forge-ios#382, `fa0b85c8`), and Sampo3D 0.4.0 with SlicerKit 0.3.0, one renderer (h3ckman/forge-ios#387, `56930436`).
- **Generators** ([`generators.md`](../../generators.md)): G0, G1, G3 and G4 (Name Keychain and Name Plate) are done; G2, G7 and G8 are this phase's step 2.
- **Area approvals:** the printer and the frame (Alex, 2026-12-18). Library, the model page with Discover and Search, Create with the plate, and app-wide waited for the device pass, which Alex accepted on 2026-12-22.

## Steps, in order
Foundations first; each step is one PR into its repo's `main` (D-67) unless it says otherwise. Every child's brief restates the mantra and the don'ts. A merge into `main` waits for Alex's yes on that PR.

| # | Step | Who | Repo | Issue | State |
|---|---|---|---|---|---|
| 0 | This plan pass: status lines, this plan, the Generators table, the issue triage | Manager · forge-ios | forge | h3ckman/forge#212 | done: h3ckman/forge#319 |
| 1 | Release archives build again; a check stops a preview calling Debug-only code | Engineer · Release archive | forge-ios | h3ckman/forge-ios#388 | done: h3ckman/forge-ios#394 |
| 2a | The five parity generators against forge's vectors; repair, plane cut, decimate, scale and `MeshRecipe` replay in the core; STL and 3MF writers in Sampo3DFormats; a Sampo3D release | Engineer · Sampo parity | sampo-3d | h3ckman/sampo-3d#55 | done: Sampo3D 0.5.0 (h3ckman/sampo-3d#56), and 0.6.0 with 3MF build items (h3ckman/sampo-3d#59) |
| 2a′ | The 7 shape Originals become Basic Shape presets in `catalog/originals.json` | an engineer helper of the manager | forge | h3ckman/forge#212 | done: h3ckman/forge#320 |
| 2a″ | SlicerKit moves to Sampo3D 0.6.0 and releases, so the app's one Rust library can move with it (added 2026-12-21, Alex's choice) | Engineer · SlicerKit pin | SlicerKit | h3ckman/SlicerKit#109 | done: SlicerKit 0.4.0 (h3ckman/SlicerKit#110) |
| 2b | ModelViewer onto Sampo3D's camera, input and view; reading through Sampo3DFormats (inch models fixed); View in 3D, thumbnails and Quick Look on Sampo3D's renderer; RealityKit's plate, preview and the Use RealityKit Plate switch gone. Up to three PRs in turn: camera and input, readers, drawing | Engineer · Viewing on Sampo3D | forge-ios | h3ckman/forge-ios#219, h3ckman/forge-ios#220, h3ckman/forge-ios#395 | done: h3ckman/forge-ios#396, #399 and #402 (the app on SlicerKit 0.4.0 and Sampo3D 0.6.0) |
| 2c | On 2a's release: Make a Part and the shape Originals built by the core; PartMaker, `ShapeRecipe`/`ShapeMesh` and MeshKit deleted; the scan's repair, cut, decimate and scale on the core | Engineer · Parts on the core | forge-ios | h3ckman/forge-ios#377 | done: h3ckman/forge-ios#404 and #406 |
| 2d | G8: one Rust runtime per binary, from the link maps; the app's size reported | Verifier · One Rust library | forge-ios | h3ckman/forge-ios#377 | done 2026-12-22, at `3ee1fd1c`: the app and both Quick Look extensions take all their Rust code from `libsampo3d_ffi.a`, one Rust standard library each; 45.8 MB download, 86.5 MB worst case, 101.6 MB install (h3ckman/forge#212) |
| 3 | Alex's device pass on a build of `main` with Rebuilt Screens on: the list in forge-ios `docs/reports/2026-12-20-overhaul-app-wide.md` ("The device pass"), plus the renderer change and step 2's device checks (below); findings on h3ckman/forge#212 | Alex | | h3ckman/forge#212 | done: accepted by Alex on 2026-12-22 ("it went well. I like it a lot"), which approved the four areas that waited on it; his minor UI bugs went to h3ckman/forge-ios#412, for after the switch-on |
| 4 | Fix pass by area: one engineer per area with findings, in turn where files overlap, each PR with its area's snapshot suites | Engineers | forge-ios | per finding | not needed: the device pass found nothing that holds back the switch-on; the minor bugs are h3ckman/forge-ios#412 |
| 5 | The docs pass ([16](16-docs-pass.md)): the help pages, forge-ios `docs/app/*`, `docs/features/*`, `docs/ui/screens.md`, forge's `docs/glossary.md`; this folder's plans; forge-ios's links to the plans moved to `done/ui-overhaul/` on 2026-12-21 (`docs/ui/screens.md`, `docs/plans/gallery-capture.md`, and comments in `OverhaulSwitch.swift`, `ShellAccessoryView.swift` and `DemoContent+Rebuilt.swift`); then a one-page summary for Alex | Engineer · Docs pass, and the manager | forge-ios, forge | h3ckman/forge-ios#415 | done: forge-ios's part in h3ckman/forge-ios#417 (and the Licenses screen, h3ckman/forge-ios#419); forge's part (this folder's plans, `docs/glossary.md`, and the one-page summary for Alex, `docs/reports/2026-12-23-overhaul-docs-summary.md`) in h3ckman/forge#367 |
| 6 | The switch-on: Rebuilt Screens on for everyone; the switch, the old views and their snapshots deleted (Phase 2 decision 9); the glossary lint over every screen | Engineer · Switch-on | forge-ios | h3ckman/forge-ios#428 | done: h3ckman/forge-ios#430, merged as `3490f613` on 2026-12-23 after its Mac run passed (run 51408194550); the plate's keyboard UI test it rewrote fails on the rebuilt plate (h3ckman/forge-ios#431, in step 7) |
| 7 | Ship's checks on `main`: the full snapshot pass, contrast, the accessibility audit, a device pass, with evidence | Engineer · Ship checks, then Verifier · Ship | forge-ios | h3ckman/forge-ios#432 | done (2026-12-24): Ship's checks merged as [h3ckman/forge-ios#445](https://github.com/h3ckman/forge-ios/pull/445), [a full Mac run on forge-ios `main`](https://github.com/h3ckman/forge-ios/actions/runs/51505757964) passed, and Alex's device pass found no new bugs; the accessibility findings are [h3ckman/forge-ios#442](https://github.com/h3ckman/forge-ios/issues/442). How it was planned: the contrast check and the accessibility audit didn't exist, so Engineer · Ship checks builds them first, with a stricter snapshot check (h3ckman/forge-ios#407), steady Gallery entries (h3ckman/forge-ios#381, #345), fixed clocks and the plate's keyboard test (h3ckman/forge-ios#431). Then Verifier · Ship runs the full snapshot pass on the managed Mac runner once it's chosen (h3ckman/forge#376) and the audit, both at one SHA, and Alex does his device pass on that build |

- **Why Sampo3D before the device pass:** Alex checks the app on the renderer it ships with. Step 2b changes the plate with the switch off too, since RealityKit's plate goes.
- **One writer per file:** 2b and 2c both touch `Packages/ModelViewer`, so 2c starts after 2b's last merge. 2b and 2a run side by side; 2b's gaps in Sampo3D's camera, input, view or readers go to 2a through the manager.
- **What stops it:** at most 3 fix rounds per child. If the device pass turns up more than one PR's worth of work in an area, Alex gets the list and an order before anything is built.
- **CI:** about 7 to 11 ready macOS runs in forge-ios, one sampo-3d release, forge PRs docs-only. Each child runs everything locally first and marks its PR ready once. h3ckman/forge-ios#390 (CI in kit 1.4's shape) is Manager · Kit's; children stay out of `.github/` and take it from `main` once it lands.
- **Step 2's device checks, for step 3:**
  - a real Object Capture scan, through repair, cut, scale and saving;
  - a 3 to 4 million triangle model opened on a 4 GB iPhone;
  - Quick Look thumbnails and previews of large binary and ASCII STLs, and the preview extension's memory at 300,000 triangles;
  - Library thumbnails on iPad's large tiles (capped at 512 pixels);
  - the model page picture's memory (about 115 MB while it draws);
  - 3MF object names, now taken from a model's first named part.
- **Left open by step 2:**
  - the app keeps one streaming binary-STL reader for Quick Look, until Sampo3D reads within a memory budget (h3ckman/sampo-3d#69);
  - opening a model takes about 2.8 times the memory it did (292 MB at 1 million triangles, against 103 MB), for the same reason;
  - SwiftPM's manifest cache can serve an old Sampo3D binary after an update (h3ckman/sampo-3d#70).

  Whether h3ckman/sampo-3d#69 lands before step 3 is Alex's call. Every new Sampo3D release also needs a SlicerKit release and a forge-ios pin PR, since SlicerKit pins Sampo3D exactly.

## Alex's decisions (2026-12-21)
On the plan ("Go as planned", with each recommendation as the default):
1. **The plan:** as written above.
2. **File writers:** STL and 3MF writing moves into Sampo3DFormats, in Rust, beside its readers, so MeshKit's `Export.swift` and `ShapeMesh.stl` can go and Android and the web get the same writers.
3. **The Originals:** the 7 simple shapes (calibration cube, first-layer square, cylinder, round spacer, hex prism, cone, pyramid) become Basic Shape presets made on the device. The 15 prebuilt models stay downloads, like any catalog model, until a generator makes one (4 of them name G5 generators). This is how "the prebuilt Originals' path retires with parity" (Alex, 2026-12-20) is carried out.
4. **The designer pass and the camera as a cover** ([Phase 2](phase-2.md)) are settled as built in h3ckman/forge-ios#379.
5. **Generators after parity:** none before the switch-on. Afterwards, in Alex's order of 2026-12-21 ("Do: a", recorded by Manager · AI models on h3ckman/forge#323):
   - the rest of G3 with AI fill, with SCAD S0–S2 alongside in sampo-3d;
   - then G6;
   - then SCAD in the app;
   - then a smaller G5, without the Fit Test ("Drop it"; the Fit test Original stays a download).

   The plan is [`../making-after-the-overhaul.md`](../../making-after-the-overhaul.md).

Earlier, and still in force: D-67's one switch; Phase 2's decisions of 2026-12-18; D-61 option A; Alex's word of 2026-12-20 to move the app fully onto Sampo3D's native Rust core; "Yes, retire them" for PartMaker, `ShapeRecipe`/`ShapeMesh` and MeshKit (h3ckman/forge-ios#377); the device-pass list ("List looks good").

## Rulings (Manager · forge-ios, 2026-12-21; also on h3ckman/forge#212)
1. Ruling: this plan pass runs in the manager's own forge worktree — the plans live in forge, and the app gave the session one — cost if wrong: none.
2. Ruling: G7 here is the mesh tools and `MeshRecipe` replay; its `CoreKernel` for the AI's `csg-program` waits — a new AI capability, not parity — cost if wrong: one more sampo-3d PR later.
3. Ruling: the photo picker on h3ckman/forge-ios#377 belongs to G6 and waits with it — a new feature under the freeze — cost if wrong: none.
4. Ruling: 2a's release takes the version semver gives (likely 0.5.0), and the app's pin moves in 2c's PR, which uses it — the plan's "the pin bump rides in the PR that uses it" — cost if wrong: none.
5. Ruling: 2b may split into up to three PRs, run in turn by one engineer — the camera, the readers and the drawing each change what the plate does — cost if wrong: one or two more macOS runs.
6. Ruling: the sub-plans' promises that Phases 1 and 2 didn't build and no decision deferred (listed in "Left for after the overhaul" below) are after the switch-on, not Phase 3 — Phase 3 is the switch-on of what's built, and the scope freeze forbids new features — cost if wrong: Alex names the ones he wants before the switch-on, and they join step 4.
7. Ruling: no `after-polish` label exists in the family's label list, so work left for after the overhaul goes in issues titled "After the overhaul: …", as h3ckman/forge-ios#251 and #376 already are — cost if wrong: a label added later and applied by a search.
8. Ruling: the conformance vectors in forge stay hand-worked and are copied unchanged into sampo-3d; watertightness is checked in sampo-3d's test code, not added to the vector files, whose schema refuses the field — cost if wrong: a schema change in forge later, when h3ckman/sampo-3d#42 asks for it.
9. Ruling (Alex's choice, "Your engineer, now"): SlicerKit moves its Sampo3D pin and releases under this effort (step 2a″) — the app links one Rust library, so its Sampo3D pin must equal SlicerKit's exact one — cost if wrong: one SlicerKit release and one forge-ios pin PR per Sampo3D release.
10. Ruling: the Quick Look extensions keep the app's streaming binary-STL reader until h3ckman/sampo-3d#69 — Sampo3D 0.6.0's reader peaks at about 290 bytes a triangle, which an extension can't afford — cost if wrong: one app parser of about 60 lines past the switch-on.
11. Ruling: no app-wide triangle limit — it would refuse files that open today — cost if wrong: a very large scan could run out of memory on a 4 GB iPhone until h3ckman/sampo-3d#69.
12. Ruling: step 2c's second PR removes MeshKit from two lines of forge-ios's `ci.yml` and nothing else in CI — a matrix entry for a deleted package is part of deleting it — cost if wrong: one more file for CI's owners to review.
13. Ruling: a scan's preparation runs as its saved recipe, repairing the full scan twice — so every saved recipe rebuilds its model exactly, decimated scans included — cost if wrong: about 0.5 s once per scan at 320,000 triangles.
14. Ruling: the first-layer square's Basic Shape preset keeps "Height 0.1–200 mm" (it was "Thickness 0.1–1 mm") — neither forge's preset schema nor Sampo3D can narrow a field's range yet, and Alex didn't object — cost if wrong: a forge schema change and a Sampo3D release later.

## The open issues, triaged
| Issue | Where it goes |
|---|---|
| h3ckman/forge-ios#326 Phase 0 finish | closed: Alex called the baseline done on 2026-12-18 (`design/baseline`, h3ckman/forge-ios#371) |
| h3ckman/forge-ios#260 conventions review | closed: every area reviewed and its must-fixes merged before the sign-off; its live-only leftovers go to step 7 |
| h3ckman/forge-ios#320 docs wave | closed: the kit sync came by kit releases (D-66), the umbrella went with D-67, `swiftui.md` is split and the `@CONVENTIONS.md` import is gone; the start-up load wasn't measured |
| h3ckman/forge-ios#358 app snapshots draw iOS blue | closed by step 6 (h3ckman/forge-ios#430): the app's references re-recorded with the accent |
| h3ckman/forge-ios#251 nightly snapshot failures | closed 2026-12-23: its five pictures went with the old Discover and Search in step 6, and the ready run's app snapshots passed |
| h3ckman/forge-ios#345 nightly snapshot failures | step 7 (h3ckman/forge-ios#432): what's left is the Gallery's, the alert cases left out on CI and the toolbar dialog's anchoring |
| h3ckman/forge-ios#381 two Gallery system-UI entries flaky | step 7 (h3ckman/forge-ios#432): a stand-in for iOS's own sheet, no reference loosened |
| h3ckman/forge-ios#407 the 2% snapshot tolerance | step 7 (h3ckman/forge-ios#432): a stricter check before the full snapshot pass, so the pass counts as evidence |
| h3ckman/forge-ios#431 the plate's keyboard UI test | step 7 (h3ckman/forge-ios#432): it finds the inspector's "Plate" title before the canvas |
| The scan's "Use This Model" button | needs a word from Alex (the words plan drops it; the build page has no word yet) |
| h3ckman/forge-ios#356 ForgeUI catalog drift | the kit's next-release list (ForgeUI is frozen) |
| h3ckman/forge-ios#250 Slice button height | with the device pass's minor bugs, h3ckman/forge-ios#412, after the switch-on (2026-12-23: no fix pass) |
| h3ckman/forge-ios#164, h3ckman/forge-ios#165 iPad mini | with h3ckman/forge-ios#412, after the switch-on, checked on an iPad mini simulator (2026-12-23: no fix pass) |
| h3ckman/forge-ios#376 Library index | after the overhaul (Phase 2 decision 2) |
| h3ckman/forge-ios#372 timing tests | after the overhaul, on its own (no fix pass ran); never blocks a merge |
| h3ckman/forge-ios#412 the device pass's minor UI bugs | after the switch-on, before 1.0 (Alex, 2026-12-22) |
| h3ckman/forge-ios#428 the switch-on | done: h3ckman/forge-ios#430 |

## Left for after the overhaul
What the 2026-12-14 sub-plans promised that Phases 1 and 2 didn't build, and that no decision deferred (survey of forge-ios `main` at `56930436`, 2026-12-21). Each waits for the switch-on (ruling 6), in one issue, [h3ckman/forge-ios#393](https://github.com/h3ckman/forge-ios/issues/393); the finished sub-plans moved to [`done/ui-overhaul/`](./) with their outcomes:
- [02](02-themes-and-appearance.md): alternate app icons in the app.
- [03](03-type-icons-motion.md): the lock symbol on the welcome.
- [05](05-create.md): reading a caliper's display, the credit-card scale, Check Fit in AR.
- [07](07-discover.md): a Featured list that changes daily from a dated, fetched `featured.json`; an on-device time and weight estimate on model pages; photos marked as photos.
- [08](08-sharing.md): `thingforge://` and universal links, Handoff, print cards, importing a catalog page through the share extension, "Open in" landing in Library.
- [09](09-printers.md): the printer-model catalog and model-first setup, filtered profiles, an away-from-home address, the connector descriptor.
- [11](11-demo.md): a webcam clip, logs for Health, a project with versions and photos, an offline Discover feed.
- [13](13-viewport.md): scenes, filament materials, the printed look, studio renders.
- [15](15-screens-kit.md): the one-command screens kit and the design-brief template.

## How we'll know it's done
- forge-ios `main` has no `OverhaulSwitch`, no RealityKit outside CaptureKit, no `PartMaker.swift`, no `ShapeRecipe`/`ShapeMesh`, and no `Packages/MeshKit` (`rg` finds none).
- h3ckman/forge-ios#377 and #388 are closed with their evidence; a Release archive of `main` builds.
- Each area's approval is on h3ckman/forge#212 in Alex's own words.
- Ship's checks pass on `main`, with a verifier's evidence at one SHA.
- This folder's plans are current; the whole folder moves to `done/` with its outcome.
