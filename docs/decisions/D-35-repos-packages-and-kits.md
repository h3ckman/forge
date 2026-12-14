# D-35 · Repos, packages, and the Kits

**Status:** Decided (Alex, 2026-12-09; revised the same day; submodules decided 2026-12-11). **The repo layout and the 2026-12-11 parent-repo update are superseded by [D-62](D-62-one-repo-for-the-apps.md)** (2026-12-14): the apps move into `forge`, and the libraries stay their own repos without submodules. The rule for when something gets its own repo, the Kits and PrinterKit's plan stand. · **Updated:** 2026-12-14

**When something gets its own repo:** only when all three hold: people outside Forge would want it on its own, it changes on its own schedule, and it's heavy or licensed differently. Until then it's a product inside a package. Extract when a second user appears, not before.

**The repos**
- **`forge`**: the plan for every repo (`docs/`), the Pi setup (`infra/pi`), and later the hub (`services/hub`, with its `api/openapi.yaml`), the Mac helper, slicer profiles, and the catalogue's Featured list.
- **`forge-ios`**: the iPhone and iPad app, and **every Swift package the app uses for now**, portable ones included (`Packages/`: `ForgeCore`, `PrinterKit`, `ProjectFormat`, `ForgeTokens`, `CaptureKit`, and the Apple-only ones), plus the contracts that code implements (`spec/` JSON Schemas, `design/` tokens and domain icons) and the String Catalog. One repo, no version pins between our own packages, while there's one app.
- **`forge-android`**: the Android app; plan docs only until after 1.0 (D-29).
- **SlicerKit**: the slicing library.

**The public libraries ("Kits") a developer would use**
1. **SlicerKit** (now): slice and read G-code on device. Products `SlicerKit`, `GCodeKit`, `GCodeKitUI`, plus an engine (`SlicerKitOrca`; `SlicerKitPrusa` after G2). GCodeKit stays a product here; it gets its own repo only if GCodeKit-only users would be forced to download engine binaries (SlicerKit SK-30).
2. **PrinterKit** (later): talk to Klipper printers through Moonraker. Built inside `forge-ios/Packages/` first; its own repo once its API settles after Phase 1, or when a second app wants it.

Everything else is app-internal.

**Portability doesn't depend on the repo:** the portable packages stay Foundation-only and build on Linux in CI wherever they live (D-29).

**When Android starts** (spike S13) or another consumer appears, the shared packages and `spec/`/`design/` move to `forge` (or their own repos) with their history (`git subtree`/`git filter-repo`), and the apps pin tagged releases. A release then lists the versions it was built with.

~~**No submodules** (D-21).~~ Overturned 2026-12-11: `forge` becomes the parent repo with the others as submodules (update below). Until the move lands, local work across repos is `Forge-dev.xcworkspace` in `forge-ios` with `../SlicerKit` as a local package.

Licenses: D-23.

**Update (2026-12-10, D-39):** PrinterKit is published **early** as its own library, once the connector refactor lands and a second connector passes the printer conformance kit (not "after Phase 1"). Paired with GCodeKit, it makes a set of Swift packages for 3D printing; we found no multi-vendor printer library for Swift.

**Update (2026-12-11, Alex): design lives in forge now.** Android is close, so the platform-neutral design files start in `forge/design/` (tokens, domain icons, component specs) instead of starting in forge-ios and moving later. forge-ios keeps `ForgeTokens` (generated from forge's tokens, the generated Swift committed so builds don't need forge) and `ForgeUI` (its native components).

**Update (2026-12-11, Alex):** a fifth repo, **ViewportKit** (`h3ckman/ViewportKit`, MPL-2.0, `~/Development/ViewportKit`): the shared 3D viewport (D-52), a public library from the start. Dependencies point down: ViewportKit ← SlicerKit (G-code preview) ← forge-ios.

*(Superseded 2026-12-14 by [D-62](D-62-one-repo-for-the-apps.md): the apps move into `forge`, and the libraries stay their own repos without submodules.)*

**Update (2026-12-11, Alex): `forge` is the parent of all things, with the other repos as submodules** ([forge#35](https://github.com/h3ckman/forge/issues/35)). Forge is managed as one product suite: one checkout holds every repo, and settings, docs, design, AI content and tooling live once, at the top.
- **What changes:** `forge` becomes the superproject; `forge-ios`, `forge-android`, SlicerKit and ViewportKit become submodules inside it. One clone (`--recurse-submodules`) gives the whole suite; Claude Code starts in `forge` and sees everything, with one set of settings (sandbox, permissions, skills) instead of one per repo. Docs, design tokens, guides content and AI instruction sets stay in `forge` and are read in place by the apps' sync scripts instead of through `../forge`.
- **What stays:** each repo keeps its own history, issues, CI, licence and releases. That matters: the app is AGPL-3.0, the portable packages and ViewportKit MPL-2.0, and SlicerKit is never sold while the apps may be (D-23, D-38); a public Kit must still be usable on its own. The apps still depend on **published releases** of SlicerKit and ViewportKit through SwiftPM (D-21, D-31): the submodule pointer is where the code sits for working on it, `Package.resolved` is what the app builds against.
- **Why now:** cross-repo work kept hitting per-repo walls: sandbox and permission settings per repo, guides and tokens copied from `../forge` with CI checks, docs passes spread over five repos, and sessions that couldn't write the repo next to them.
- **D-21's objection** (recursive clones, detached heads, pushing the submodule before the parent) is real; the move answers it with tooling: `submodule.recurse`, a script that bumps the pointers after a submodule's PR merges, and CI on the parent that checks the pointers are on each submodule's `main`.
- **Open, for the plan:** the layout (for example `apps/ios`, `apps/android`, `kits/SlicerKit`, `kits/ViewportKit`), whether the OrcaCore fork joins, how relative paths (`../forge`, `../SlicerKit`) and `Forge-dev.xcworkspace` change, where shared Claude settings and skills live, and the order of the move. Plan: `docs/plans/forge-parent-repo.md` (to write), [forge#35](https://github.com/h3ckman/forge/issues/35).
