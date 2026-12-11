# D-21 · SlicerKit as its own repo

**Status:** Decided (rev 4, Alex) · **Updated:** 2026-12-09

**Why.** Nothing in the slicing engine is Forge-specific, and it's by far the heaviest build in the project (Boost, TBB, CGAL, libslic3r: about an hour from scratch). As its own package it gets a clean, app-agnostic API, its own tests and releases, and other apps can use it. Forge consumes a prebuilt binary, so Forge builds (and Claude Code sessions in Forge) never touch the C++ toolchain.

**Shape** (details in `SlicerKit/docs/design.md` and `docs/engines.md`; updated rev 7):
- **The core and the engines are separate repos:** SlicerKit (Swift API, engine ABI, GCodeKit, conformance kit) plus one package per engine (SlicerKitOrca, SlicerKitPrusa), each with a prebuilt binary: libslic3r, its static dependencies, and the ABI shim, as one framework per engine that exports a single symbol. Apps never need the C++ build output.
- **Swift 6 API in Apple's Kit style:** a `SlicingSession` modeled on RealityKit's `PhotogrammetrySession` (progress, cancellation, memory estimate), each engine's own profiles loaded through the engine, and GCodeKit's G-code model and SwiftUI preview.
- **Tests live with the packages:** unit tests in the core (against a small C test engine); in each engine package, golden tests against that slicer's desktop version and the shared conformance kit; on-device time/memory runs per engine.
- **Apple-style docs:** DocC catalogs (landing page, Getting Started, articles) plus a universal sample project that imports a model, slices it, previews layers, and shares the G-code.
- **Distribution:** each engine binary is attached to its package's GitHub release (SwiftPM `binaryTarget(url:checksum:)`). SemVer, 0.x until the API settles.

**How Forge uses it (updated rev 7; no submodule):**
- **Day to day:** open `Forge-dev.xcworkspace` (committed in `forge-ios`, D-35), which holds the app project plus the local `../SlicerKit` checkout. A local package with the same name overrides the GitHub dependency, so edits build together immediately. Claude Code: start in the repo you're changing and add the others with `--add-dir`, with `CLAUDE_CODE_ADDITIONAL_DIRECTORIES_CLAUDE_MD=1` (`guides/working-with-claude.md`).
- **What Forge commits:** **published versions** (`upToNextMinor` from 0.1.0) of SlicerKit and each engine package, never `main` (D-31); `Package.resolved` (committed) pins the exact versions; CI resolves strictly from it.
- **Order:** finish the change in the packages, tag them (engine binaries through their CI), then move Forge's versions and commit Forge.
- **Engine binaries are the only heavy release step.** Swift-only changes never need one; engine changes (an upstream update, a patch, an ABI change) go through that engine's CI workflow, which builds the binary and drafts the release for Alex to publish. Each engine folder's `engine.lock.json` plus a CI check stop `main` from pointing at a binary that doesn't match its inputs.

**Why not a submodule:** it pins a commit just like `Package.resolved` does, but adds Git friction (recursive clones, detached HEADs, pushing the submodule before the parent). SwiftPM and Xcode already handle pinning and local overrides. *(2026-12-11: SlicerKit becomes a submodule of `forge` for working in one checkout (D-35 update); the app still builds against published releases, so this paragraph's point about pinning stands.)*

**Cost:** an occasional engine-binary publish. Worth it for the build isolation alone.

**Not extracted (yet):** `PrinterKit` and the other packages stay in Forge until a second app needs them.
