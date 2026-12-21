# Plan: one wgpu renderer for every 3D view ([h3ckman/sampo-3d#9](https://github.com/h3ckman/sampo-3d/issues/9))

**Status:** in progress (approved by Alex 2026-12-11) · **Updated:** 2026-12-13 · Decision: [D-56](../decisions/D-56-one-wgpu-viewport-renderer.md) · Spike: [h3ckman/sampo-3d#10](https://github.com/h3ckman/sampo-3d/pull/10)

**Goal:** the plate, the G-code preview, Quick Look previews and every later 3D view draw with one Rust wgpu renderer in sampo-3d, on iOS, Android, the web and desktop. Gestures, the camera and every control stay native. RealityKit is used only for AR. Then the plate is fast on large models, model and G-code views can mix, and a feature is built once for every platform.

## What the spike showed
A Rust wgpu plate renderer, hosted in a `CAMetalLayer` inside sampo-3d's `ViewportView` and driven by its Swift camera, draws the same `ModelScene` as the RealityKit view:
- meshes, flat or smooth, with selection, hover and a striped tint outside the volume;
- the bed, its grid and the volume;
- the move, turn and scale handles;
- GPU picking.

It also covers dragging, snapping and the standard overlays. Measured on the iPhone 18 Pro Max simulator in Release, with the sample's Renderer Benchmark screen:

| Triangles | First frame: wgpu (GPU done) / RealityKit | Orbit, median / p95 | Pick: wgpu GPU ids / Swift ray cast | Footprint added: wgpu / RealityKit |
|---|---|---|---|---|
| 20 k | 86 (107) / 109 ms | 16.7 / 16.7 ms, both | 1.6 / 0.2 ms | +1 / +4 MB |
| 1 M | 40 (60) / 201 ms | 16.7 / 16.7 ms, both | 2.7 / 2.6 ms | +8 / +31 MB |
| 5 M | 110 (309) / 547 ms | 16.7 / 16.7 ms, both (wgpu 3 of 240 frames slow) | 4.7 / 12.8 ms | +38 / +153 MB |

- **First launch:** wgpu's device and shaders cost about 1 s once, on first launch after install; later launches 74–86 ms. RealityKit's first scene of a run cost 544 ms.
- **Orbit:** the simulator caps at 60 Hz and draws with the Mac's GPU, so orbit can't tell the renderers apart here. The device lag Alex saw is probably mostly forge-ios's per-frame plate work (the device-test report; session *plate-lag* is on it). That makes the device run decide orbit.
- **Memory:** the simulator may not count wgpu's GPU buffers (about 120 MB at 5 M triangles). RealityKit's +153 MB is its own copy on top of the Swift arrays. Both renderers also hold the Swift mesh today, which step 3 fixes.
- **App size:** the renderer adds about 3.6 MB to a stripped iOS binary (1.5 MB gzipped), with wgpu, naga and the Rust runtime once. It shrinks when it shares the runtime with the other crates (D-55 step 5).
- **Only a device can judge:** orbit and scrub at 120 Hz, thermal and battery behaviour, real memory pressure, wgpu's per-frame overhead (SK-32 measured about 6 ms a frame offscreen on CI), and how it feels. Alex runs the sample's benchmark screen on the iPhone 18 Pro.

**Base:** SlicerKit's `sk-gcode-render` is the right base, and the spike copied its patterns:
- the Context, Target and surface code;
- a C ABI with error codes and caught panics;
- drawing on demand from a display link;
- the wgpu 26.0.1 and Rust 1.85.1 pin of the time (both moved on 2026-12-20: wgpu 31 and Rust 1.100.1, [forge#280](https://github.com/h3ckman/forge/issues/280)).

Its `Target` owns the whole render pass, though, so moving in means splitting it into a G-code *layer* that records into a shared pass.

**Crates (licences checked against D-23):**

| Crate | Licence | Use |
|---|---|---|
| wgpu, naga | MIT/Apache-2.0 | **Used.** The renderer |
| glam | MIT/Apache-2.0 | **Used.** Maths; small, SIMD |
| bytemuck | Zlib/MIT/Apache-2.0 | **Used.** Safe casts for buffers |
| parry3d | Apache-2.0 | **Adopt in step 3:** BVH ray casts for hover and picking without a GPU round trip, convex hulls for an exact fit-in-volume check, closest points for measuring |
| cbindgen | MPL-2.0 (build tool) | **Adopt in step 1:** generates the C header from the Rust ABI instead of writing it by hand |
| transform-gizmo | MIT/Apache-2.0 | **Not used.** Its interaction is built around egui and Bevy, and our handle rules (touch targets, precedence, Pencil) are specified and tested in sampo-3d. Its handle geometry is a reference |
| Bevy (bevy_pbr) | MIT/Apache-2.0 | **Reference only:** its PBR and image-based lighting WGSL for step 8. Its app loop and ECS don't fit native hosts |
| rend3, three-d | MIT/Apache-2.0 | **Not used.** rend3 is unmaintained; three-d owns its window and loop |

## The pieces a screen picks from
Rust owns what's drawn and the geometry behind it, so it's written once. Native code owns input, controls and accessibility, so every platform keeps its standard controls.

| Piece | Side | Why |
|---|---|---|
| **Layers:** environment (print bed by default; later studio, desk, tabletop), meshes, G-code, highlights (selection, hover, lay-flat face, outside the volume, later overhangs), handles, guides (measurements, drop lines, snapping guides) | Rust | Drawn in one pass, the same on every platform; mesh and move data never cross the boundary twice |
| **Picking and tool geometry:** what's under a point, handle hit areas, move along an axis, turn, scale, lay-flat faces, fit in the volume, nudge steps, measure | Rust, with test vectors in sampo-3d's spec | Needs the mesh data, which lives in Rust; the same answers on every platform |
| **Gestures and their rules** (what a drag grabs, Pencil plus fingers, two-finger pan, keyboard), the camera, the home view | Native (UIKit recognisers today; Compose on Android) | Already specified with test vectors (VK-4, VK-5); platform input is the platform's |
| **Controls:** tool picker, nudge buttons, layer range, move scrubber, line-type toggles, colour scheme, legend, view cube, axes, scale bar, home | Native: SwiftUI or Compose | Apple's standard controls, Dynamic Type, VoiceOver, keyboard and menus. Rust only supplies the numbers (layer heights, move counts, legend ranges) |
| **AR** | Native: RealityKit, AR Quick Look | From the USDZ sampo-3d already writes (VK-10) |

What a screen writes in Swift (Kotlin's Compose API mirrors it):

```swift
// The plate
Viewport(camera: $camera) {
    BedLayer(printer.volume)
    MeshLayer(plate.objects, selection: $selection)
} tools: {
    SelectTool()
    TransformTool($transformMode)        // move, rotate, scale handles
    LayFlatTool()
    NudgeTool(step: 1)                   // arrow keys and buttons
} controls: {
    ViewportStandardControls()           // view cube, axes, scale bar, home
    TransformPicker($transformMode)      // a standard segmented Picker
}

// The G-code preview, with the model as a ghost
Viewport(camera: $camera) {
    BedLayer(printer.volume)
    GCodeLayer(preview, layers: $layers, move: $move, lineTypes: $visible, coloring: $coloring)
    MeshLayer(plate.objects, style: .ghost)
} tools: {
    ScrubTool($move)
} controls: {
    ViewportStandardControls()
    LayerRangeSlider($layers, heights: preview.layerHeights)
    MoveScrubber($move, count: preview.moveCount)
    LineTypeMenu($visible, types: preview.lineTypes)
    ColoringPicker($coloring)
}
```

Underneath, both are one Rust scene with layers added and removed (`vkr_scene_add_layer`), one tool active at a time, and native controls bound to state that the layers read each frame.

## Steps, in order
| # | Step | Repo | State |
|---|---|---|---|
| 1 | **The renderer proper**, from the spike: layers in one pass, a render thread if the main thread shows in profiles, generated header (cbindgen), CI on Linux (lavapipe) with snapshot tests, the iOS XCFramework in CI, `opt-level = "s"` measured. Outcome: no render thread (0.75 ms of main-thread encoding a frame at 5 M triangles); `opt-level` stays 3 (`"s"` made the linked iOS code larger, 4.12 against 3.68 MB; `"z"` saved under 1 %); VK-11 | sampo-3d | done ([#10](https://github.com/h3ckman/sampo-3d/pull/10)) |
| 2 | **Move `sk-gcode-render` in as the G-code layer** (D-55 step 4): the move buffer (28 bytes a move) in sampo-3d's spec, parity snapshots and preview benchmarks move with it; SlicerKit's G-code view uses sampo-3d's view; SK-31/SK-32 updated | sampo-3d, SlicerKit | done (2026-12-11). [sampo-3d#12](https://github.com/h3ckman/sampo-3d/pull/12) adds the G-code layer (VK-12), with the move buffer in its spec and `spec/gcode/moves.json`; it ships in sampo-3d 0.1.0. [SlicerKit#54](https://github.com/h3ckman/SlicerKit/pull/54) removes `gpu/`, and GCodeKitUI's opt-in wgpu path uses the layer; Metal stays the default. Parity with Metal: 6/6 frames pixel-identical. CI Mac, 16 minis, Metal vs wgpu: first frame 190 vs 173 ms, scrub median 12.3 vs 21.7 ms, orbit 24.1 vs 31.2 ms. Both renderers now draw at up to 120 Hz. The device run for the gate uses SlicerKit's sample (Preview Benchmark, Metal/wgpu menu). Android and web builds return in steps 6–7 |
| 3 | **Mesh data lives in Rust:** files read by the Rust readers go straight into the scene (one sampo-3d library holds readers and renderer); Swift keeps ids, names and bounds. Picking (GPU ids for taps, parry3d BVH for hover), tool geometry (move, turn, scale, lay-flat, fit with convex hulls, measure) with test vectors | sampo-3d | not started |
| 4 | **The Swift API** above: layers, tools, controls; `ModelSceneView` and `ModelViewer` draw with wgpu; `Sampo3DRealityKit` becomes AR only (USDZ to `ARView` and AR Quick Look); accessibility (below) | sampo-3d | not started |
| 5 | **forge-ios adopts it:** the plate and the preview share one `Viewport`; device benchmarks against the RealityKit plate (D-56's gate); then the RealityKit plate goes; the app's combined Rust library (D-55 step 5) carries the renderer once | forge-ios | in progress: the plate draws with wgpu by default since 2026-12-13; Alex waived the device gate (D-56's update), and RealityKit stays behind Settings › Developer › Use RealityKit Plate until [forge-ios#219](https://github.com/h3ckman/forge-ios/issues/219) removes it ([forge-ios#94](https://github.com/h3ckman/forge-ios/issues/94), [forge-ios#218](https://github.com/h3ckman/forge-ios/issues/218)). The Quick Look preview is still on RealityKit ([forge-ios#220](https://github.com/h3ckman/forge-ios/issues/220)). sampo-3d 0.2.0 adds the plate's tools (gizmo shapes, highlights, bed colours) and `Sampo3DRender`, a Swift API for any host that every app links the renderer through (VK-13); SlicerKit 0.1.3's GCodeKitUI uses it, so the app has one copy and one GPU device. The shared `Viewport` (step 4) and the plate on mesh data in Rust (step 3) are still to come |
| 6 | **Android:** JNI over the same C ABI, a `SurfaceView` (`ANativeWindow`) host, the camera and gestures in Kotlin from the spec's vectors, Compose controls; an AAR | sampo-3d, forge-android | not started |
| 7 | **Web and desktop:** wasm-bindgen with a WebGPU `<canvas>` (no WebGL fallback: G-code needs storage buffers in the vertex stage); macOS shares the Apple host; Windows and Linux through a raw window handle when there's an app for them | sampo-3d | not started |
| 8 | **Scenes and materials:** environments as data (a lighting probe, backdrop, ground, optional glTF props; CC0 assets, downloaded on demand); one physically based material with filament presets (matte, silk, PETG, translucent, wood, metal, glow); a "printed look" with layer lines at the plate's layer height; turntable snapshots and video for sharing | sampo-3d, forge-ios | not started |

Steps 1–2 can run in parallel; 3–4 follow 1; 5 needs 2–4; 6 and 7 need 1–3.

## Accessibility
- The renderer draws pixels only. VoiceOver reads native accessibility elements, one per object, with frames the renderer projects (`vkr_scene_object_screen_rect`), names and actions (select, move by a step, lay flat). This extends sampo-3d's `ViewportAccessibility`.
- Every tool has a keyboard and an accessibility action path through the native controls (nudge buttons, steppers).
- Warnings never rely on colour alone (the outside-volume stripes are already in the spike). Increase Contrast picks stronger highlight colours.
- Reduce Motion stays in the native camera (no coasting). Dynamic Type applies to every control and label, since they're native.

## App size
- Today the renderer adds about 3.6 MB to a stripped iOS binary.
- Moving the G-code renderer in saves its own copy of wgpu, naga and the Rust runtime, so two renderers cost about the same as one.
- The combined Rust library (D-55 step 5) shares the runtime with the engine and the readers.
- Scenes and materials download on demand, so they add nothing to the download.
- forge-ios's app-size job reports the row (`tools/app-size/config.json` matches `wgpu` and the library's modules: `ViewportKit` today, `Sampo3D` once forge-ios moves to the renamed release).

## Risks
- **Device frame times:** wgpu's per-frame overhead on Metal (SK-32) could cost headroom at 120 Hz. Alex waived the gate on 2026-12-13 (D-56); RealityKit stays as a developer fallback while the wgpu plate is used on devices.
- **Toolchain pin:** resolved 2026-12-20. Rust 1.100.1 and wgpu 31 across the family ([forge#280](https://github.com/h3ckman/forge/issues/280)); the pin now follows current stable ([Rust guide](../guides/rust.md)).
- **Owning the look:** lighting, anti-aliasing (4× MSAA today), shadows and image-based lighting were RealityKit's. Simple and good is the bar for step 1; step 8 adds the rest.
- **Picking round trip:** GPU id picking waits for the GPU (1.6–4.7 ms in the spike). That's fine for taps; hover and drags use the BVH from step 3.
- **Two renderers during the move:** Sampo3DRealityKit and the wgpu view coexist until step 5. The shared `ModelScene` keeps behaviour identical.
- **Debugging across the boundary:** Rust panics are caught at the C ABI. GPU captures work through Xcode's Metal debugger, since wgpu draws with Metal.

## How we'll know it's done
- Every 3D view in forge-ios, forge-android and the web app draws with `sampo3d-render`; `grep` finds RealityKit only in AR code.
- The plate benchmarks (first frame, orbit, pick, memory, with 20 k, 1 M and 5 M triangles) and the G-code preview benchmarks are no worse on the same devices; the numbers are on the scoreboard.
- One G-code preview with the model's ghost exists on iOS and Android, from the same code.
- The app-size job shows one copy of wgpu in the app.
