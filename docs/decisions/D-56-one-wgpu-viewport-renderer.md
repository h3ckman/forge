# D-56 · One wgpu renderer for every 3D view; RealityKit only for AR

**Status:** Decided (Alex, 2026-12-11; spike in [h3ckman/sampo-3d#9](https://github.com/h3ckman/sampo-3d/issues/9)) · **Updated:** 2026-12-19 · Plan: [wgpu-viewport](../plans/wgpu-viewport.md)

**Why:** on the first device test (forge-ios `docs/reports/2026-12-11-first-device-test.md`) the RealityKit plate lagged while the wgpu-ready G-code view was smooth. D-52 and D-53 kept two renderers behind sampo-3d (RealityKit for models, wgpu for G-code), so every feature that touches both, such as a model ghost in the G-code view, lay-flat highlights or a print-bed scene, would be built twice. Android (Filament in D-53) and the web would each need a third model renderer.

**Decision:** one renderer, written once in Rust on wgpu, draws every 3D view on every platform: models, G-code, the bed and its scene, handles and highlights.
- **Where:** sampo-3d `rust/crates/sampo3d-render`, MPL-2.0, in the one Rust workspace D-55 asks for. SlicerKit's `gpu/sk-gcode-render` moves in as the G-code layer (D-55 step 4).
- **What it draws:** scene **layers** in one pass. The layers are the environment (the print bed by default), meshes, G-code, highlights, handles and guides. A screen picks the layers it needs; see the plan for the API.
- **What stays native:** gestures and the camera (sampo-3d's Swift camera, matched on Android by the spec's test vectors), every control and overlay (SwiftUI on Apple, Compose on Android, with standard controls and their accessibility), file and photo pickers, and **AR**: RealityKit and AR Quick Look from sampo-3d's own USDZ writer (VK-10).
- **What moves into Rust:** picking (by drawing object ids, or a BVH on the CPU), the geometry behind the tools (move, turn, scale, lay-flat faces, fit in the volume, measure), and the mesh data itself. Files are read straight into the renderer through sampo-3d's Rust readers, so a 5M-triangle model isn't also held as Swift arrays.
- **Surfaces:** a `CAMetalLayer` (iOS, iPadOS, macOS), an `ANativeWindow` from a `SurfaceView` (Android), a WebGPU `<canvas>` (web), a raw window handle (Windows and Linux desktops, later). Frames are drawn only when something changed.
- **Bindings:** one hand-written C ABI for the hot paths (zero-copy buffers, per-frame matrices), as `sk_gcode_render.h` does. Swift calls it directly and Kotlin goes through JNI. The web uses wasm-bindgen. UniFFI stays for the readers.

**Supersedes:** D-52's "RealityKit for models and a custom Metal renderer for G-code", and D-53's "model rendering stays native (RealityKit on Apple; Filament on Android)" and its "two renderers behind sampo-3d's renderer protocol". D-52's shared camera, gestures, home view and overlays stand. So do D-53's wgpu choice, its benchmark gate and the readers in Rust. VK-8 (Sampo3DRealityKit for the plate) narrows to AR.

**Gate (as in D-53, waived for the plate on 2026-12-13, below):** the wgpu plate replaces RealityKit in the app only when it is no worse on the plate benchmarks on the same devices: first frame, orbit, picking and memory with the small, 1M- and 5M-triangle models. The spike's simulator numbers are in the plan; device numbers come from the sample's Renderer Benchmark screen.

**Update (2026-12-13): wgpu is the plate's default; the gate is waived.** Alex, on his own judgement of performance: "wgpu needs to be the default now, I always wanted that, we're good on performance." forge-ios draws the Prepare plate with wgpu on every install, new or existing (the old Developer picker's stored choice isn't carried over), and keeps RealityKit as a developer fallback behind Settings › Developer › Use RealityKit Plate, to compare the two or to recover ([h3ckman/forge-ios#218](https://github.com/h3ckman/forge-ios/issues/218), [h3ckman/forge#120](https://github.com/h3ckman/forge/issues/120)). The G-code preview already draws with wgpu by default (SlicerKit 0.2.0, Metal as its fallback). Still on RealityKit outside AR and capture: the Quick Look preview extension ([h3ckman/forge-ios#220](https://github.com/h3ckman/forge-ios/issues/220)). Removing the RealityKit plate and the switch: [h3ckman/forge-ios#219](https://github.com/h3ckman/forge-ios/issues/219).

**Alternatives:**
- **Keep RealityKit and fix the lag:** the lag is largely our own per-frame work, but RealityKit stays Apple-only. It would leave three model renderers (RealityKit, Filament, a web one) and no mixed model-plus-G-code view.
- **Filament everywhere:** C++, its own material system, large; G-code would still be a second renderer.
- **Bevy or another engine:** brings its own app loop, ECS and input, and ours are native by design. Bevy's PBR shaders serve as a reference (MIT/Apache-2.0).

**Consequences:**
- We own lighting, materials, shadows and anti-aliasing that RealityKit gave for free. Simple lighting is in the spike; image-based lighting is a later step.
- The app carries wgpu once: about 3.6 MB in a stripped iOS binary in the spike, shared with the G-code renderer after the move.
- Scenes and materials become possible on every platform: print-bed, studio and tabletop scenes, filament material presets, a "printed look" with layer lines.
- Revisit if device numbers fail the gate after the per-frame overhead work. (The toolchain pin that held wgpu at 26 moved to Rust 1.100.1 and wgpu 31 on 2026-12-20: D-55's pin policy, [forge#280](https://github.com/h3ckman/forge/issues/280).)

**Update (2026-12-19):** ViewportKit renamed sampo-3d (Sampo3D).
