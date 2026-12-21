# D-53 · wgpu for GPU work shared across platforms

**Status:** Decided (Alex, 2026-12-11) · **Updated:** 2026-12-11

**Decision:** GPU code that every platform needs is written once in Rust on **wgpu** (MIT/Apache-2.0, the Rust WebGPU implementation) with WGSL shaders, running on Metal (iPhone, iPad, Mac), Vulkan (Android) and WebGPU (the web app, D-29). First: SlicerKit's G-code renderer, which replaces the Metal-only renderer (SlicerKit SK-31) once it matches its benchmarks. Later on the same stack: print simulation, analysis heatmaps where they're GPU-heavy, and GPU paths in our engine (D-32).

**What stays native:** the viewport's camera, gestures and overlays (sampo-3d, D-52; SwiftUI and UIKit on Apple, Compose on Android, matched by a spec with test vectors), and model rendering (RealityKit on Apple for its lighting, selection and AR; Filament on Android). So there are two renderers behind sampo-3d's renderer protocol: models (native) and G-code (wgpu, shared).

**Shape:** a Rust crate in SlicerKit beside the native engine (same toolchain, CI and release flow); it owns its drawing surface (a `CAMetalLayer` on Apple, a `SurfaceView` on Android, a canvas on the web) and receives the camera from sampo-3d each frame and GCodeKit's move buffer (28 bytes a move) without copying. Shipped as binaries the same way as engine releases: an XCFramework for SwiftPM, an AAR for Maven, wasm for npm (D-40). No new repo; a general "host any wgpu renderer" layer waits until there's a second wgpu renderer.

**Why:** Android is coming soon and the web after it; a Metal-only renderer would be written two more times. wgpu translates to Metal underneath at close to native speed, and the family already uses Rust (the engine).

**Gate:** the wgpu renderer replaces the Metal one only when it's no worse on SlicerKit's preview benchmarks (first frame, scrub, orbit with every layer) on the same devices; the numbers go on the scoreboard.

**File readers (Alex, 2026-12-11):** sampo-3d's readers (3MF, STL, glTF…) are Rust too, shared with Android through UniFFI. Choosing and opening files stays native on each platform (Files and the document picker on Apple; the system file and photo pickers and share targets on Android); the readers only turn the bytes into a mesh.

**Update (2026-12-11): first renderer landed behind a flag** (SlicerKit#45, SK-32 Proposed): `gpu/sk-gcode-render` on wgpu 26.0.1 (the newest that built on the engine's Rust 1.85.1 then; both moved on 2026-12-20, to wgpu 31 and Rust 1.100.1, [forge#280](https://github.com/h3ckman/forge/issues/280)), a C ABI for Apple and Android and wasm-bindgen for the web; pixel-identical snapshots against Metal; on the CI Mac the first frame is faster (167–188 vs 241–250 ms) but scrub and orbit are about 6 ms a frame slower, mostly per-frame overhead. Metal stays the default until device numbers match (SK-31 stands). Shader bounds checks stay on; an index proof with fuzzing guards untrusted G-code either way.

**Update (2026-12-11): D-56** draws models with wgpu too: one renderer for every 3D view, RealityKit only for AR, no Filament. That replaces "What stays native"'s model rendering and the two renderers in "Shape"; the gate, the readers and the rest stand.
