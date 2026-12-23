# Platforms: iOS now, Android and the web later

_Status: proposed (D-29), 2026-12-09; engines brought forward 2026-12-10 (D-40). iPhone and iPad are the only app targets today. The Android and web **engines** ship right after G1 (OrcaCore archives, SlicerKit's AAR on Maven and npm package), so the apps later only add UI. This page is what we do now so that Android and the web later are ports, not rewrites._

## The goal: native everywhere, one experience
Each app should feel like it belongs on its platform: SwiftUI and Liquid Glass on Apple devices, Jetpack Compose and Material 3 on Android, the web's own conventions in a browser. At the same time the things people learn should carry over: the same sections and modes, the same words, the same flows, the same files, the same slicing results. Unique per platform, unified as a product.

Every app follows D-36: each feature works on its own and in any combination, so a platform can ship a subset (for example the web app as catalogue + printer control) without anything breaking.

## What's shared and what's native
| Layer | Shared | Native per platform |
|---|---|---|
| Slicing engines | Each engine's C++ core and shim behind one C interface (SlicerKit's `docs/engines.md`), built per platform from the same engine folder in SlicerKit; later, possibly a native Swift engine compiled for every platform from one codebase (D-32) | Packaging: XCFramework, AAR with `.so` files, WebAssembly module |
| Domain logic | Specs and test vectors; Swift packages kept portable (they may run on Android through the Swift SDK for Android) | Kotlin or TypeScript ports where Swift isn't used |
| Files and contracts | `forge.json`, `slice.json`, hardware snapshots, calibration, design requests, catalogue items (JSON Schemas in `spec/`); the hub's OpenAPI; Moonraker client behavior | — |
| Design | Design tokens (colors, spacing, radii, type roles, motion, G-code feature colors), domain icons, layout classes, terminology | Components, navigation, system materials, fonts, haptics, gestures |
| UX | Information architecture (Discover, Create, Projects, Printer, Search; Settings from a toolbar button; Workspace modes), flows, state machines (slicing, print preflight) | Controls and patterns (an iOS sheet vs a Material bottom sheet, an inspector vs a side sheet) |
| System surfaces | What they show (print progress, alerts, quick actions) | Live Activities ↔ Android 16 progress-centric notifications; widgets ↔ Android widgets; App Intents ↔ App Actions; Control Center ↔ Quick Settings tiles |
| Tests | Fixtures, golden files, recorded Moonraker traffic, the states snapshot tests cover | Test runners |

## Options we looked at
| Approach | What it is | Verdict |
|---|---|---|
| **Native UI per platform, shared specs and engines** | SwiftUI on Apple, Jetpack Compose on Android, a web UI; the engines' C interface, file formats, tokens, and test vectors shared | **Chosen.** It's what "native everywhere" means, and the shared parts are the hard ones |
| Swift SDK for Android | Official since Swift 6.3: Swift packages compiled for Android, called from Kotlin through swift-java/JNI | **Use for portable logic** (PrinterKit, ProjectFormat, GCodeKit, SlicerKit's core) if spike S13 holds up |
| Skip | Free and open source since January 2026: write SwiftUI, get Jetpack Compose on Android | Spike it for simple screens (Settings, Printer). Not for the 3D canvas, which needs a native renderer either way |
| Kotlin Multiplatform + Compose Multiplatform | Kotlin logic (and UI) everywhere; Compose for iOS is stable since 1.8.0, for web in Beta | Not for iOS: it moves logic and UI out of Swift and SwiftUI. A possible choice later for Android and web together |
| Flutter, React Native | One UI codebase in Dart or JavaScript | No: not SwiftUI-native on Apple platforms |
| Rust core with generated bindings | Shared logic in Rust | Not needed: the heavy shared core is already C++ (the engines), and the rest is thin |

## Rules from today, while only iOS exists
1. **Portable packages stay portable.** `PrinterKit`, `ProjectFormat` (the project-folder format, split out of `ProjectStore`), and SlicerKit's core and GCodeKit use Foundation and Swift concurrency only: no SwiftUI, UIKit, Combine, SwiftData, or other Apple-only frameworks. Apple integrations live in their own packages (`ProjectStore` for file coordination and bookmarks, `ForgeUI`, `ModelViewer`, `CaptureKit`, and the Foundation Models provider in `ForgeAIApple`). CI builds the portable packages on Linux, so a slip shows up in the PR.
2. **Contracts are files.** Every format that crosses a boundary has a JSON Schema in `spec/` and example files that every platform's tests read.
3. **Design decisions are tokens.** Colors, spacing, radii, type roles, motion durations, and G-code feature colors live in forge's `design/tokens/*.tokens.json`, in the Design Tokens Community Group format (first stable version 2025.10). Swift code is generated from them now; Compose and CSS are generated from the same files later.
4. **Domain icons are ours.** SF Symbols may only be used in apps for Apple platforms, so the icons for our domain (nozzle, hotend, bed, spool, layers, supports, brim, seam, scan, slicer) are drawn once as SVG and exported as custom SF Symbols, Android vector drawables, and web SVG. Generic chrome uses each platform's own set: SF Symbols on Apple, Material Symbols elsewhere.
5. **Layout by window size class, on Android's breakpoints.** One table of layout classes in density-independent units (points ≈ dp ≈ CSS px) for every platform (`ui-design.md`).
6. **Engine logic stays in the engines.** Settings schemas, profile resolution, and statistics come from the engine's C++ shim, so every platform shows the same settings with the same labels and limits.
7. **Shared vocabulary has no platform names.** Specs and tokens say *sheet*, *inspector*, *canvas*, *progress surface*, never `UISheetPresentationController` or `ModalBottomSheet`.
8. **Strings have one source.** The String Catalog (in `forge-ios` for now, D-35) is the source of truth; a script exports Android and web string files when those apps exist, and the catalog moves to `forge` then.
9. **One repo per app; shared code moves out when it's shared (D-35).** `design/` (tokens, icons, component specs) already lives in `forge` (2026-12-11). The portable packages and `spec/` still live in `forge-ios` with the only app; when Android starts, they move to `forge` (or their own repos) and both apps pin tagged releases. A new platform is a new repo beside the others (D-02). No submodules.

## Android, when it comes
The app's own plan lives in `forge-android` (`docs/app-structure.md`, `docs/architecture.md`); this section stays the shared summary.

**3D viewing on Android:** sampo-3d's interaction rules and camera numbers are a spec with test vectors (sampo-3d `docs/spec.md`, D-52); a Kotlin implementation (Compose input, Filament or SceneView drawing) passes the same vectors, so every 3D view behaves the same on both platforms. Sharing the logic as Rust (UniFFI) or Kotlin Multiplatform stays an option, decided when the Android app starts.
- **UI:** Kotlin and Jetpack Compose with Material 3; the adaptive scaffolds (navigation suite, list-detail, supporting pane) map onto the Workspace's regions. Dynamic color for chrome, brand tokens for content.
- **Engines:** SlicerKit's AAR from Maven Central (D-40): `.so` files per ABI (arm64-v8a, plus x86_64 for the emulator), linked with 16 KB page alignment (Google Play requires it for apps targeting Android 15 and later), with a Kotlin API over `sk_engine.h`.
- **Printers:** the same connectors (D-39), plus USB serial over OTG for printers with no network (tier 2; `usb-serial-for-android`, MIT). Android can keep a print host alive in a foreground service, which iOS can't.
- **Logic:** the portable Swift packages built with the Swift SDK for Android if S13 works; otherwise Kotlin ports that pass the shared test vectors.
- **3D:** a native renderer (Filament or Vulkan) fed by the same preview data and feature-color tokens, with the same camera and gesture spec.
- **Long slices:** the engine in a separate process (`android:process`), so an engine crash or a memory kill doesn't take the UI with it; user-initiated work runs as a foreground service, with a progress-centric notification on Android 16.
- **Device floor (proposed):** flagship-class chips from 2023 on with at least 8 GB of RAM (Snapdragon 8 Gen 2, Tensor G3, Dimensity 9200, and newer). Measured with the shared fixtures before it's final.

## The web, when it comes
- **Hosting:** served by forge-hub on the Pi, the way Fluidd is, over the LAN or `tailscale serve`. Being on the same origin as Moonraker (proxied) avoids the mixed-content and private-network blocks a public HTTPS site would hit when talking to a printer on the LAN.
- **Engines:** SlicerKit's npm package (D-40), built from OrcaCore's WebAssembly archive. Threads need cross-origin isolation (COOP/COEP) for `SharedArrayBuffer`, and memory is capped, so big plates go to the hub's CLI or a phone. Slicing only on the hub is an acceptable first version.
- **UI:** TypeScript with web components, or Compose Multiplatform for web if Android ends up on Compose; decide at kickoff. 3D through WebGPU or WebGL, fed by the same preview data.
- **Logic:** TypeScript ports that pass the shared test vectors, or Swift compiled to WebAssembly (official SDKs since Swift 6.2) for pure logic.

## Performance on every platform
- The same fixtures and budgets everywhere, per engine (SlicerKit's `docs/on-device.md`, benchmark matrix): time, peak memory, thermal state.
- What to expect: Apple devices at or above the floor are the best case. Android flagships are close on CPU but vary more and throttle sooner. Browsers are slower and memory-capped.
- Engines are built with release optimizations and SIMD where each platform has it; thread caps follow thermal state everywhere.

## Model runtimes: native per platform, geometry shared
Machine-learning models run on each platform's own runtime and accelerator: Core ML on iOS (the Neural Engine, else the GPU), LiteRT on Android (the NPU, else the GPU or CPU). The geometry around them is shared in Sampo3D, in Rust. Photo to 3D is the first case: the image model runs natively, and Sampo3D does everything after its triplane ([D-09](decisions/D-09-model-creation.md), update of 2026-12-23; [`design-pipeline.md`](design-pipeline.md#the-seam); the evidence in [`research/photo-to-3d.md`](research/photo-to-3d.md#round-7-2026-12-23-the-rust-spikes-results-and-androids-hardware), round 7).

## Hardware references
Check a GPU feature here before relying on it, in code, plans or decisions:
- [gpuinfo.org](https://vulkan.gpuinfo.org), the public Vulkan device database: which Android and desktop GPUs report a feature, filterable by platform;
- Apple's [Metal feature set tables](https://developer.apple.com/metal/capabilities/): what each Apple GPU family supports;
- wgpu's [`Features`](https://docs.rs/wgpu/latest/wgpu/struct.Features.html) and [`Limits`](https://docs.rs/wgpu/latest/wgpu/struct.Limits.html) docs: what wgpu offers on each backend;
- our memory probe's device profiles, in sampo-3d's `spec/memory/devices/` ([h3ckman/sampo-3d#87](https://github.com/h3ckman/sampo-3d/pull/87)): the per-app memory limit on iOS, with and without the increased-memory-limit entitlement, and Metal's figures, measured on each device we own. Apple publishes no per-device limits, so measure a new device class with the probe before relying on its numbers ([`plans/3d-memory.md`](plans/3d-memory.md#measured-ioss-limit-on-a-12-gb-iphone-2026-12-23));
- [`research/apple-silicon-ml.md`](research/apple-silicon-ml.md): what we know about the Neural Engine, the GPU's matrix units and unified memory on Apple silicon, from our measurements and outside engines. Check it before choosing a compute unit or a tensor shape for a model.

For example, only 42% of Android devices report the rarest of the three features WebGPU's 16-bit-float support needs, and no Adreno GPU has it, so a model that counts on 16-bit math runs at 32-bit there: twice the memory ([`research/photo-to-3d.md`](research/photo-to-3d.md#a-triposr-in-rust-on-wgpu), round 6).

## Spikes before any Android or web work
| ID | Question | When |
|---|---|---|
| S12 | Two engines in one iOS app: symbol isolation, app size, launch time | SlicerKit M2 |
| S13 | Android: an engine `.so` slicing the cube through JNI; Forge's portable packages built with the Swift SDK for Android; one Skip screen | Engine part right after G1 (D-40, SlicerKit); the app part after Forge 1.0 |
| S14 | Web: an engine in WebAssembly slicing the cube in a page served by forge-hub; a WebGPU G-code preview from the shared preview data | After S13 |

## Sources
- [Swift 6.3 released (official Swift SDK for Android)](https://swift.org/blog/swift-6.3-released/) · [Swift SDKs for WebAssembly](https://swift.org/documentation/articles/wasm-getting-started.html)
- [Skip is free and open source (InfoQ)](https://www.infoq.com/news/2026/01/swift-skip-open-sourced)
- [Compose Multiplatform 1.8.0: iOS stable](https://blog.jetbrains.com/kotlin/2025/05/compose-multiplatform-1-8-0-released-compose-multiplatform-for-ios-is-stable-and-production-ready/) · [1.9.0: web Beta](https://blog.jetbrains.com/kotlin/2025/09/compose-multiplatform-1-9-0-compose-for-web-beta/)
- [Design Tokens specification 2025.10](https://w3.org/community/design-tokens/2025/10/28/design-tokens-specification-reaches-first-stable-version/)
- [Android window size classes](https://developer.android.com/develop/adaptive-apps/guides/use-window-size-classes) · [16 KB page sizes](https://developer.android.com/guide/practices/page-sizes) · [Progress-centric notifications (Android 16)](https://developer.android.com/about/versions/16/features/progress-centric-notifications)
- [SF Symbols license (Apple Developer Forums)](https://developer.apple.com/forums/thread/757407)
