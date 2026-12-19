# D-35 · Repos, packages, and the Kits

**Status:** Decided (Alex, 2026-12-09; revised the same day) · **Updated:** 2026-12-19

**When something gets its own repo:** only when all three hold: people outside Forge would want it on its own, it changes on its own schedule, and it's heavy or licensed differently. Until then it's a product inside a package. Extract when a second user appears, not before.

**The repos**
- **`forge`**: the plan for every repo (`docs/`), the Pi setup (`infra/pi`), and later the hub (`services/hub`, with its `api/openapi.yaml`), the Mac helper, slicer profiles, and the catalogue's Featured list.
- **`forge-ios`**: the iPhone and iPad app, and **every Swift package the app uses for now**, portable ones included (`Packages/`: `PrinterKit`, `ProjectFormat`, `ForgeTokens`, `CaptureKit`, and the Apple-only ones), plus the contracts that code implements (`spec/` JSON Schemas, `design/` tokens and domain icons) and the String Catalog. One repo, no version pins between our own packages, while there's one app.
- **`forge-android`**: the Android app; plan docs only until after 1.0 (D-29).
- **SlicerKit**: the slicing library.

**The public libraries ("Kits") a developer would use**
1. **SlicerKit** (now): slice and read G-code on device. Products `SlicerKit`, `GCodeKit`, `GCodeKitUI`, plus an engine (`SlicerKitOrca`; `SlicerKitPrusa` after G2). GCodeKit stays a product here; it gets its own repo only if GCodeKit-only users would be forced to download engine binaries (SlicerKit SK-30).
2. **PrinterKit** (later): talk to Klipper printers through Moonraker. Built inside `forge-ios/Packages/` first; its own repo once its API settles after Phase 1, or when a second app wants it.

Everything else is app-internal.

**Portability doesn't depend on the repo:** the portable packages stay Foundation-only and build on Linux in CI wherever they live (D-29).

**When Android starts** (spike S13) or another consumer appears, the shared packages and `spec/`/`design/` move to `forge` (or their own repos) with their history (`git subtree`/`git filter-repo`), and the apps pin tagged releases. A release then lists the versions it was built with.

**No submodules** (D-21). Local work across repos is `Forge-dev.xcworkspace` in `forge-ios`, with `../SlicerKit` as a local package.

Licenses: D-23.

**Update (2026-12-10, D-39):** PrinterKit is published **early** as its own library, once the connector refactor lands and a second connector passes the printer conformance kit (not "after Phase 1"). Paired with GCodeKit, it makes a set of Swift packages for 3D printing; we found no multi-vendor printer library for Swift.

**Update (2026-12-11, Alex): design lives in forge now.** Android is close, so the platform-neutral design files start in `forge/design/` (tokens, domain icons, component specs) instead of starting in forge-ios and moving later. forge-ios keeps `ForgeTokens` (generated from forge's tokens, the generated Swift committed so builds don't need forge) and `ForgeUI` (its native components).

**Update (2026-12-11, Alex):** a fifth repo, **sampo-3d** (named ViewportKit until 2026-12-19; `h3ckman/sampo-3d`, MPL-2.0, `~/Development/sampo-3d`, a folder still called `ViewportKit` until its rename PR, sampo-3d#39, merges): the shared 3D viewport (D-52), a public library from the start. Dependencies point down: sampo-3d ← SlicerKit (G-code preview) ← forge-ios.

**Update (2026-12-19, Alex):** the placeholder package `ForgeCore` in forge-ios (a LICENSE file nothing imported) is retired. The portable packages are `PrinterKit` and `ProjectFormat`, with SlicerKit's core and GCodeKit.
