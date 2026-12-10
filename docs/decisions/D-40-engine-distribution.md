# D-40 · Engine distribution: one core per platform, one package per platform

**Status:** Decided (Alex, 2026-12-10, accepting P2 and P8 of `reports/2026-12-10-strategy-review.md`) · **Updated:** 2026-12-10

D-28 already decided the base: OrcaCore builds Orca's core per platform and publishes one release per Orca version. This decision adds who publishes what, where developers get it, and in what order.

**Two layers, two kinds of output (nothing moves between repos)**
| Layer | Publishes | Where | For |
|---|---|---|---|
| **OrcaCore** (fork, AGPL) | The **raw core**: libslic3r, its dependencies, headers, and licences, as one archive per platform and slice (`OrcaCore-<version>-<platform>-<slice>.tar.xz`) | GitHub Releases (`core-v<version>-r<n>`), one workflow with a platform matrix | C++ developers, and SlicerKit |
| **SlicerKit** (MPL core, AGPL engine packages) | **Ready-to-use packages:** the engine-neutral API plus each engine (shim + core) behind `sk_engine.h` | **SwiftPM** (Apple; now), **Maven Central** (an Android AAR with a Kotlin API), **npm** (WebAssembly with a JS/TS API) | App developers on each platform |

- **What goes upstream** to OrcaSlicer is the build recipe (core-only options, `deps/deps-<platform>.cmake`, `build_core.sh`, portability fixes) and, if they want it, the release workflow. If OrcaSlicer adopts it and publishes cores itself, SlicerKit's lock points at upstream's releases instead, OrcaCore shrinks to a workshop, and nothing else changes.
- **Pipelines stay simple:** OrcaCore's `core.yml` (a tag builds every platform) → SlicerKit's release watch opens a PR → SlicerKit's engine workflow packages each platform → registries. One recipe and one matrix row per platform.

**Order (brought forward from "after 1.0")**
1. iOS device and simulator (done), then macOS (cheap; Apple developers and the Mac helper).
2. **Android** (arm64-v8a, x86_64; 16 KB pages) and **WebAssembly**, right after G1. Nobody publishes either, and both are recipe work on top of what exists. SlicerKit's core and GCodeKit get built with the Swift SDK for Android at the same time.
3. The Forge *apps* for Android and the web still come after iOS 1.0 (D-29). When they start, only the UI is new.

**`sk_engine.h` becomes a published spec:** versioned, CC BY 4.0 text with the header itself MPL-2.0, its JSON documents' schemas, and `SlicerKitConformance` as the test any engine passes. We invite the other mobile Orca ports (OrcaPad, Orca Slicer Mobile, SliceBeam) to build on the ABI or the packages instead of keeping private bridges. A shared ABI saves them work, and their adoption spreads SlicerKit.

**Licences unchanged (D-23):** OrcaCore archives and engine packages are AGPL-3.0; SlicerKit's core, ABI header, conformance kit and the language bindings' engine-neutral parts are MPL-2.0.
