# 3D memory on each device, and what Sampo3D could reuse

_Researched 2026-12-22 ([h3ckman/forge#329](https://github.com/h3ckman/forge/issues/329)). The one home for per-platform memory limits: [`ai-models.md`](ai-models.md), [`market-gaps.md`](market-gaps.md) and [`../plans/photo-to-3d.md`](../plans/photo-to-3d.md) link here for the current figures. Facts only, no picks. Limits, versions and APIs change; re-check before relying on them, refresh in place and update this date. Several device figures rest on community reports (*Not confirmed*). Marks: [official] the platform's or the project's own docs or code; [secondary] a third party's write-up of someone else's figures; [community] a third-party post or measurement; [inferred] our arithmetic, or our reading of code we didn't run; [unverified] single-source or not opened; (prelim) from a helper's first pass, not re-read; [pinned] wgpu at Sampo3D's pinned commit `5df0d2d` (v31.0.1 plus one commit), read in source. sampo-3d paths are on its `origin/main` at `ef3fa82` unless marked; every web source was read on 2026-12-22. The candidate crates are in [`3d-reuse-candidates.csv`](3d-reuse-candidates.csv)._

## TL;DR
**A. Memory on devices**
1. **iOS publishes no limits; measurements fill the gap.** Without the entitlement, the main app gets about 2 GiB on a 4 GB iPhone, about 3.3 GiB on 8 GB, and about 5 GiB on a 16 GB iPad. With the increased-memory entitlement it gets about 6 GiB and 16 GiB. Extensions have small fixed caps: widgets 30 MB; share 120 MB; Quick Look reported at 100–120 MB, in old reports.
2. **Metal gives an advisory figure only.** `recommendedMaxWorkingSetSize` is about 75% of RAM on Macs; no iPhone value has been published. Metal buffers count toward the iOS footprint.
3. **Android 17 brought real per-app caps.** The cgroup limits are 2/4/5/8/10 GiB for a visible app on 4/6/8/12/16 GB devices. `onTrimMemory`'s old pressure levels stopped arriving in API 34.
4. **Desktop has no per-app cap except Windows' video-memory budget. The web caps one buffer at 256 MiB by default and wasm32 at 4 GiB.** Neither WebGPU nor wgpu can say how much GPU memory is free.
5. **Device map:** RAM, the GPU's name and limits, and Metal GPU families can be asked at runtime. The per-app limit can be asked only on iOS (`os_proc_available_memory`). Nobody keeps a public table of per-model limits.
6. **Shipping apps:** none we could source sets a polygon cap from the device's RAM. Slicers warn at 1M triangles; Autodesk's viewer caps memory by device class; Onshape and Object Capture use fixed levels of detail.
7. **wgpu 31 on Metal ignores `MemoryHints` and has no out-of-memory detection.** Sampo3D's hint and error scope therefore do little on iOS. A mesh buffer over the limit panics inside `create_buffer_init`.

**B. Reuse**

8. **2D text in the renderer:** glyphon is the one wgpu text renderer with full shaping; it's on wgpu 31 on its main branch, with no release yet. wgpu-text and glyph_brush can't shape complex scripts. The app's 2D text today is SwiftUI, and nothing in the code shows a measured slowness.
9. **3D text:** HarfRust 0.16.2 is the maintained successor of rustybuzz. skrifa and read-fonts are active, while ttf-parser has had no release since 2024-11.
10. **Renderer tools:** wgsl_to_wgpu is released on naga and wgpu-types 31; wgpu-profiler is still on 30, with a PR open; wgpu-in-app is on 31 (main branch) and mirrors Sampo3D's `RenderSurfaceView`; rend3 is archived; spas_render wasn't found on crates.io.
11. **Geometry:**
    - **Surface extraction is already chosen.** The photo-meshing engineer wrote Sampo3D's own marching cubes, so no crate is needed ([h3ckman/sampo-3d@9e228ca](https://github.com/h3ckman/sampo-3d/commit/9e228ca)).
    - **meshoptimizer** is now also available as two pure-Rust ports, so no C++ build is needed.
    - **truck** still has had no release since 2024-09-20.
    - **3MF:** four permissive Rust crates exist.
    - **Out-of-core meshes:** no maintained crate found.
12. **Licenses:** every candidate's top-level license is permissive or MPL-2.0. The transitive dependency trees weren't checked.

## A1. The limits each platform sets
**iOS and iPadOS, the main app.** Apple's wording, quoted in [`ai-models.md`](ai-models.md#u4-round-4-2026-12-21-on-the-device-without-a-mac) (U4, round 4) [official]:
- There are no per-device numbers. `os_proc_available_memory` returns the limit minus the footprint.
- The increased-memory-limit entitlement is "only available on some device models"; iOS 15+ ([entitlement](https://developer.apple.com/tutorials/data/documentation/bundleresources/entitlements/com.apple.developer.kernel.increased-memory-limit.json)).
- `extended-virtual-addressing` (iOS 14+) gives a larger address space, aimed at apps that memory-map assets to stream to the GPU. It raises the address space, not the memory limit ([entitlement](https://developer.apple.com/tutorials/data/documentation/bundleresources/entitlements/com.apple.developer.kernel.extended-virtual-addressing.json)).

| Device (RAM) | Without the entitlement | With it | Source |
|---|---|---|---|
| iPhone 16 Pro Max (8 GB) | 3.29 GiB | 5.99 GiB | `ai-models.md` U4 round 4 (nxnative#3506) [community] |
| iPhone 15 Pro Max (8 GB) | ~3.3 GB | ~6 GB | `ai-models.md` (SideStore#1616) [community] |
| iPad Pro 13" M4 (16 GB) | 4.99 GiB | 15.99 GiB | `ai-models.md` (nxnative#3506) [community] |
| iPhone 12 (4 GB) | 2.04 GiB at launch | — | `ai-models.md` (dotnet#136569) [community] |
| iPhone SE 3rd gen (4 GB) | ~1,384 MB (a JetsamEvent report) | — | search summary of rorklab.net, page not opened [community, unverified] |
| 3 GB iPhones | ~2,048 MB (2018 study) or ~900 MB (2026 summary): **the sources disagree** | — | [jianshu](https://www.jianshu.com/p/30f24bb91222) (summary); unnamed summary [unverified] |
| 6 GB iPhone 14 | ~2.8 GB | — | unnamed search summary [unverified] |
| 12 GB iPhones, 8 GB M-series iPads | **not found** | — | — |

**Measured (2026-12-23):** on Alex's iPhone 18 Pro (12 GB, iOS 27.2.1), our own probe found the limit at 3.30 GiB without the entitlement (killed at 3.51 GB) and 6.00 GiB with it (killed at 6.40 GB), and `os_proc_available_memory` plus the footprint at launch matched the kill point within 0.75 % [ours]. The table above stays as it was found; the measurement and what it means are in [`../plans/3d-memory.md`](../plans/3d-memory.md#measured-ioss-limit-on-a-12-gb-iphone-2026-12-23), with the device profiles in [h3ckman/sampo-3d#87](https://github.com/h3ckman/sampo-3d/pull/87). 8 GB iPads remain unmeasured.

**iOS app extensions.** Apple publishes no numbers; its header says only some extensions "have a small memory limit".
- Widgets: 30 MB. An Apple engineer said so, and the crash text reads "limit=30 MB" ([forum 713561](https://developer.apple.com/forums/thread/713561), [forum 650204](https://developer.apple.com/forums/thread/650204)) [community, search summaries].
- Share and action extensions: 120 MB ([forum 115259](https://developer.apple.com/forums/thread/115259); [Kulman](https://blog.kulman.sk/dealing-with-memory-limits-in-app-extensions/), which also gives 24 MB for notification service extensions) [community].
- **Quick Look preview and thumbnail extensions:**
  - "the 120 MB memory limit", iOS 13, 2019; the post doesn't say which of the two ([forum 125020](https://developer.apple.com/forums/thread/125020)) [community].
  - Another report says 100 MB for a 3D preview generator (snippet only).
  - Several thumbnail requests can run at once, one per thread, so their memory adds up ([forum 89400](https://developer.apple.com/forums/thread/89400), summary).
  - **No current figure for iOS 26 or 27.** The app's own caps (100k triangles for thumbnails, 300k for previews, 512 px) were set without one.

**Metal** [official]:
- `recommendedMaxWorkingSetSize` is "an approximation of how much memory… this GPU device can allocate without affecting its runtime performance" (iOS 16+). `currentAllocatedSize` is "the total amount of memory… the GPU device is using for all of its resources" ([docs](https://developer.apple.com/tutorials/data/documentation/metal/mtldevice/recommendedmaxworkingsetsize.json)).
- **Measured on Macs** [community]: about 75% of RAM; M2 Max 32 GiB: 26.8 GB; M5 Pro 48 GB: 40.2 GB, with a 30.15 GB single buffer; it can be raised with `sysctl iogpu.wired_limit_mb` ([stencel.io](https://stencel.io/posts/apple-silicon-limitations-with-usage-on-local-llm%20.html), [llmconfigurator](https://llmconfigurator.com/en/guides/troubleshooting/increase-metal-vram-limit-apple-silicon)).
- **iPhone and iPad values: not found.** The Simulator reports 0. **Measured (2026-12-23):** 8,589,950,976 B on Alex's 12 GB iPhone in every run, 2.4× the process limit without the entitlement and 1.3× with it [ours] ([`../plans/3d-memory.md`](../plans/3d-memory.md#measured-ioss-limit-on-a-12-gb-iphone-2026-12-23)).
- `maxBufferLength` has varied by device since iOS 12 and must be asked at runtime ([Metal Feature Set Tables](https://developer.apple.com/metal/Metal-Feature-Set-Tables.pdf); not reopened).
- **What counts against the iOS limit:**
  - The footprint is dirty plus compressed memory. Clean, mmapped, read-only pages "don't really count" ([WWDC18 416](https://developer.apple.com/videos/play/wwdc2018/416/)) [official].
  - Metal buffers count: on macOS, 200 × 1 MiB added 199.2 MiB to `phys_footprint` ([pure-metal issue 6](https://github.com/imCinq/pure-metal/issues/6)) [community].
  - `.volatile` resources don't count toward the limit ([Reducing the memory footprint of Metal apps](https://developer.apple.com/documentation/metal/reducing-the-memory-footprint-of-metal-apps)) [official].

**Android:**
- `getMemoryClass` is the Java heap only: "baseline… 16", "some devices… 24 or even higher". `getLargeMemoryClass` applies with `largeHeap` ([ActivityManager](https://developer.android.com/reference/android/app/ActivityManager)) [official]. Modern typical values: not found. Whether native or GPU memory counts toward the heap limit isn't stated ([memory overview](https://developer.android.com/topic/performance/memory-overview)).
- **Android 17 (API 37) Memory Limiter:** a cgroup `memory.max` per app, with `memory.high` at 90% of it ([memory limiter](https://source.android.com/docs/core/perf/memory-limiter), checked) [official]. Whether GPU or dmabuf memory is charged: **not stated**.

  | RAM | Visible app | In the background | Swap |
  |---|---|---|---|
  | 4 GB | 2 GiB | 1 GiB | 1 GiB |
  | 6 GB | 4 GiB | 2 GiB | 2 GiB |
  | 8 GB | 5 GiB | 3 GiB | 3 GiB |
  | 12 GB | 8 GiB | 4 GiB | 4 GiB |
  | 16 GB | 10 GiB | 5 GiB | 5 GiB |

  Devices under 3,200 MiB, or with 18,432 MiB and more, get no default limits.
- **Android 17 QPR2** adds `<memory-budget>` in the manifest, `MemoryBudgetManager` and `REASON_MEMORY_LIMITER` ([app memory budgets](https://developer.android.com/topic/performance/memory/app-memory-budgets); summary only).
- **`onTrimMemory`:** `COMPLETE`, `MODERATE` and `RUNNING_MODERATE`, and `onLowMemory`, haven't been delivered since API 34; `UI_HIDDEN` and `BACKGROUND` still are; `RUNNING_LOW` and `RUNNING_CRITICAL` aren't delivered on API 34–37, and in API 38 they come back with a new meaning: pressure against this app's own limit ([ComponentCallbacks2](https://developer.android.com/reference/android/content/ComponentCallbacks2)) [official].
- **`MemoryInfo`:** `totalMem`, `availMem` ("should not be considered absolute"), `threshold`, `lowMemory`, `advertisedMem` (API 34) and `freeMem` (API 37) ([MemoryInfo](https://developer.android.com/reference/android/app/ActivityManager.MemoryInfo)).
- **lmkd** has killed by PSI since Android 10 ([lmkd](https://source.android.com/docs/core/perf/lmkd)).
- **`VK_EXT_memory_budget`** is in 9% of Android Vulkan reports ([gpuinfo.org](https://vulkan.gpuinfo.org/listextensions.php?platform=android)).

**Desktop:**
- **Windows:** `QueryVideoMemoryInfo` gives a per-process budget. Exceeding it means "stuttering… frozen and paged-out" ([QueryVideoMemoryInfo](https://learn.microsoft.com/en-us/windows/win32/api/dxgi1_4/nf-dxgi1_4-idxgiadapter3-queryvideomemoryinfo)) [official].
- **macOS and Linux:** no per-app limit was found. Not researched further: macOS pressure, compression and swap, Linux's OOM killer and cgroups.

**The web:**
- WebGPU defaults: `maxBufferSize` 256 MiB, `maxStorageBufferBindingSize` 128 MiB, `maxTextureDimension2D` 8192. Browsers report limits in tiers ([GPUSupportedLimits](https://developer.mozilla.org/en-US/docs/Web/API/GPUSupportedLimits), [WebGPU](https://www.w3.org/TR/webgpu/)) [official].
- WebGPU has no budget query: [gpuweb issue 5505](https://github.com/gpuweb/gpuweb/issues/5505) and [gpuweb issue 6957](https://github.com/gpuweb/gpuweb/issues/6957) are open.
- wasm32 addresses 4 GiB (standard; not re-sourced). Memory64 shipped in Safari 27.3 on 2026-12-14 ([release notes](https://developer.apple.com/tutorials/data/documentation/safari-release-notes/safari-27_3-release-notes.json)) [official]. Chrome 133 [secondary]. For Firefox the sources disagree.
- Tab memory limits: not found.

## A2. A device hardware map
**What can be asked at runtime:**
- **RAM:** iOS `ProcessInfo.physicalMemory`; the iOS limit through `os_proc_available_memory`, the only per-app limit any platform exposes; Android `MemoryInfo.totalMem` and `advertisedMem`, and the Memory Limiter's tier is matched on `MemTotal`.
- **GPU:** wgpu's `AdapterInfo` (name, vendor, backend) and `Limits` (`max_buffer_size` and others), which Sampo3D already reads (`context.rs:81-86`); Metal's `supportsFamily` (Apple GPU families); wgpu `Features` (for example `SHADER_F16`, `TEXTURE_INT64_ATOMIC`).

**What needs a table by device model, and who keeps one:**
- **The iOS limit with and without the entitlement:** Apple keeps none, and the community figures above are scattered. A table would be ours, filled by asking `os_proc_available_memory` on each device we can reach.
- **GPU features:** Apple's Metal Feature Set Tables and gpuinfo.org (Vulkan), as [`../platforms.md`](../platforms.md#hardware-references) *Hardware references* lists.

**all-smi** (Apache-2.0, prelim): it reads Apple Silicon through IOReport and the SMC, both private macOS interfaces, and runs on Linux, macOS and Windows. Nothing found suggests it applies to iOS, Android or the web.

**One map for two users** (the 3D caps and on-device AI downloads, D-51, D-26):
- Facts both need: physical RAM; the measured per-app limit with and without the entitlement; whether the entitlement is granted; the GPU family and `SHADER_F16` (photo to 3D's 16-bit math; 42% of Android lacks it, [`../platforms.md`](../platforms.md#hardware-references)); `max_buffer_size`; the extension caps (Quick Look) for the 3D side.
- Android adds the Memory Limiter tier and `MemoryBudgetManager` (17 QPR2).

## A3. How shipping apps handle it
- **Slicers warn at 1M triangles.**
  - OrcaSlicer warns on load at 1,000,000 triangles in one volume, with a "Simplify model" link, and asks before a subdivision that would pass 1M faces. Source: the local fork, `src/slic3r/GUI/Gizmos/GLGizmoSimplify.cpp` (`triangles_to_suggest_simplify = 1000000`, around line 122) and `GUI_ObjectList.cpp:6613-6614` (`limit_face_count`), checked.
  - Bambu Studio shows the same text (user posts, [Bambu forum](https://forum.bambulab.com/t/to-simplify-or-not-simplify-the-model/4891)).
  - PrusaSlicer has a Simplify tool, but its help gives no threshold ([Prusa help](https://help.prusa3d.com/article/simplify-mesh_238941)).
- **Autodesk Viewer (web):** a memory limit by device class, desktop 600 MB and mobile 195 MB; developers can change it (`memory.limit`, `?viewermemory=`) and read `getMemoryInfo()` ([viewer release notes](https://aps.autodesk.com/blog/viewer-release-notes-v217)); on iPad it refuses with "too large or too complex" (Autodesk support article).
- **Onshape:** automatic levels of detail (Coarse, Medium and Fine, at 1×, 10× and 100× the data); it unloads hidden parts to boxes and culls parts under 2–10 px ([Onshape help](https://cad.onshape.com/help/Content/Home/graphics_area_display_data.htm)).
- **Apple Object Capture:** a fixed budget per detail level, reduced < 50k triangles with 2K textures, up to raw < 30M; only `.reduced` on iOS ([Request.Detail](https://developer.apple.com/tutorials/data/documentation/realitykit/photogrammetrysession/request/detail.json)).
- **Nomad Sculpt:** no cap; per-device guidance in its manual (1M on nearly all devices; M2 iPad Pro "8 million comfortably"); crashes are out of memory ([manual](https://nomadsculpt.com/manual/tips)).
- **Shapr3D:** no cap; "iPadOS limits how much memory a single app can use"; an import mode that rescues files on low-memory devices; 16 GB recommended for heavy CAD ([Shapr3D](https://www.shapr3d.com/content-library/the-best-ipad-for-cad-how-to-choose-your-device-for-shapr3d)).
- **Google Scene Viewer:** recommends 100k triangles and errors at 15 MB ([Scene Viewer](https://developers.google.com/ar/develop/scene-viewer)).
- **Scaniverse:** simplifies by default, with a setting to turn it off (2021 blog; summary only).
- **Blender:** a Simplify panel with no polygon cap (summary only).
- **The pattern:** caps inferred from RAM: none found. Caps people can change: Autodesk's (developers only). Warnings: the slicers, and Autodesk on iPad. Automatic simplification or levels of detail: Onshape, Object Capture and Scaniverse.

## A4. Cutting peak memory, measured against our numbers
**Our baseline:**
- The reader peaks at about 290 B a triangle ([h3ckman/sampo-3d#69](https://github.com/h3ckman/sampo-3d/issues/69): 281 MB at 1M triangles).
- On the GPU a mesh costs 12 B a vertex of positions, 12 B of normals and 4 B an index (`meshes.rs:30`).
- A binary STL is 84 + 50·T bytes, unindexed ([STL format](https://en.wikipedia.org/wiki/STL_(file_format))).
- An indexed f32 mesh with positions and normals and u32 indices is 24 B a vertex plus 12 B a triangle. That is about 24 B a triangle at V≈T/2 [inferred], so the reader's peak is about 12× the resident mesh.
- An unindexed STL straight to the GPU (V = 3T) is 72 B a triangle of vertices plus 12 B of indices, 84 B a triangle [inferred].

**What counts on iOS:**
- The footprint is dirty plus compressed memory. Clean, read-only memory-mapped file pages "don't really count" ([WWDC18 416](https://developer.apple.com/videos/play/wwdc2018/416/)).
- Metal buffers count. On macOS, 200 × 1 MiB `MTLBuffer`s added 199.2 MiB to `phys_footprint` ([pure-metal issue 6](https://github.com/imCinq/pure-metal/issues/6)) [community].
- So a CPU copy kept beside the GPU copy counts twice under unified memory [inferred].
- Apple's guide: `.volatile` resources don't count toward the limit; also memoryless render targets, heap aliasing and `os_proc_available_memory` ([Reducing the memory footprint of Metal apps](https://developer.apple.com/documentation/metal/reducing-the-memory-footprint-of-metal-apps)).

| Technique | Saving | CPU cost | Quality cost | Source |
|---|---|---|---|---|
| Budgeted or streaming read (sampo-3d#69) | forge-ios's own two-pass vertex-clustering reader over an mmapped STL holds under 60 MB at 1M triangles, against 281 MB | two passes over the file | clustering detail loss | [h3ckman/sampo-3d#69](https://github.com/h3ckman/sampo-3d/issues/69) body |
| Memory-mapped input | file bytes clean, so not in the footprint (≈50 B a triangle of STL off the peak) | none | none | WWDC18 416 |
| Drop the CPU copy after upload | the whole CPU mesh (~24 B a triangle indexed); also the extra `to_vec()` in `meshes.rs:106-108` and wgpu's mapped staging | loses picking and CPU queries unless kept elsewhere | none | Bevy `RenderAssetUsages`; `meshes.rs` |
| Quantize: 16-bit positions (bbox-relative) + octahedral normals | 24 → 12 B a vertex (positions 6 B padded to 8, normal 4 B) [inferred] | quantize on load; scale/offset in the transform | 2×8-bit octahedral: mean 0.35°, max 0.95° normal error; 16-bit positions: bbox/65535 step (≈3 µm on a 200 mm part) [inferred] | [KHR_mesh_quantization](https://raw.githubusercontent.com/KhronosGroup/glTF/main/extensions/2.0/Khronos/KHR_mesh_quantization/README.md) (4-byte alignment; 48 → 20 B example); [octahedral analysis](https://liamtyler.github.io/posts/octahedral_analysis/) |
| 16-bit indices per chunk | 4 → 2 B an index when chunks are ≤ 65,535 vertices | splitting into chunks | none | standard; not sourced further |
| Vertex and index codecs (meshoptimizer) | files and transfers only: vertices 2–4× on quantized data, indices 1–1.2 B a triangle; decoded before upload, so GPU memory is the same | 3–6 GB/s decode | lossless | [meshoptimizer README](https://raw.githubusercontent.com/zeux/meshoptimizer/master/README.md) |
| Simplified preview / LOD | proportional to the reduction | `meshopt_simplify` ≈3M tri/s, `simplifySloppy` ≈20M tri/s on desktop [secondary, older README fork] | shape error, which is bounded and reported | [atteneder/meshoptimizer](https://github.com/atteneder/meshoptimizer) |
| Meshlets / clusters | GPU culling, not memory; Bevy's adds a 4 B a slot cluster buffer and "much greater base overhead" on light scenes | offline clustering | none | [Bevy MeshletPlugin](https://docs.rs/bevy/latest/bevy/pbr/experimental/meshlet/struct.MeshletPlugin.html); needs `TEXTURE_INT64_ATOMIC` (Metal: Apple9+, or Apple8 on macOS, [wgpu `Features`](https://docs.rs/wgpu/31.0.1/wgpu/struct.Features.html)) |
| Instancing | not sourced; helps only repeated parts (a plate of copies) | — | none | not found |
| Snapshot without supersampling, or in strips ([h3ckman/sampo-3d#63](https://github.com/h3ckman/sampo-3d/issues/63)) | 2×2 at 20 B a sample = 80 B an output pixel: 1024² 80 MiB, 2048² 320 MiB [inferred]; 1×1 is a quarter of that | strips: more passes | aliasing without supersampling | prelim; Apple: memoryless / volatile targets |

**Not found:** sourced figures for streaming STL, OBJ or 3MF readers; instancing; Draco's decode speed.

## A5. wgpu 31 and memory
- **Version:** wgpu 31.0.1, released 2026-12-05 ([crates.io](https://crates.io/api/v1/crates/wgpu)). Sampo3D pins commit `5df0d2d`, which is v31.0.1 plus one commit (sampo-3d `rust/Cargo.toml`, `[patch.crates-io]`).
- **`MemoryHints` does nothing on Metal.** The hints become gpu-allocator block sizes only under `#[cfg(any(dx12, vulkan))]`: `MemoryUsage` gives 8–64 MB device blocks, and `Performance` 128–256 MB [pinned `wgpu-hal/src/lib.rs:415,516`]. `wgpu-hal/src/metal/adapter.rs:121` takes the argument as `_memory_hints` and never uses it [pinned]. Metal makes one `MTLBuffer` per resource, with no heap ([metal/device.rs at v31.0.1](https://raw.githubusercontent.com/gfx-rs/wgpu/v31.0.1/wgpu-hal/src/metal/device.rs)). So Sampo3D's `MemoryHints::MemoryUsage` (sampo-3d `rust/crates/sampo3d-render/src/context.rs:94`) helps only on Android, Vulkan and DX12 later, and not on iOS today.
- **No out-of-memory detection on Metal.** `check_if_oom` returns `Ok(())` with "TODO: see gfx-rs/wgpu#7460" [pinned `wgpu-hal/src/metal/device.rs:2374-2377`]. `MemoryBudgetThresholds` (a share of the native budget at which resource creation fails, or the device is lost) works "only [on] D3D12 and (optionally) Vulkan" ([docs](https://docs.rs/wgpu/31.0.1/wgpu/struct.MemoryBudgetThresholds.html)). So on iOS the `OutOfMemory` error scope at `context.rs:168` catches only what Metal itself refuses, and jetsam usually comes first [inferred].
- **No allocator report on Metal.** `generate_allocator_report` returns `None` on Metal (the HAL default; Metal has no override). It returns `Some` on Vulkan and DX12 [pinned `wgpu-hal/src/dx12/device.rs:2752-2753`].
- **A buffer bigger than `max_buffer_size` crashes `create_buffer_init`.** wgpu-core rejects it (`device/resource.rs:1250-1253`, `MaxBufferSize`) and returns an invalid buffer whose map state is `Idle` (`resource.rs:684-701`). `util::DeviceExt::create_buffer_init` then calls `get_mapped_range_mut(..).expect("Failed to get mapped range…")` (`wgpu/src/util/device.rs`, about line 71), which panics [pinned].
  - Sampo3D's mesh layer uploads through `create_buffer_init` with no size check (`layers/meshes.rs:127-141`). Only the G-code layer clamps to `max_buffer_size` (`layers/gcode/mod.rs:234`).
  - In the C FFI path, `guarded` catches the panic with `catch_unwind` (`sampo3d-render/src/ffi/mod.rs:70-71`; `panic = "unwind"` at `rust/Cargo.toml:93`). The mesh then fails rather than crashing the app [inferred from the code; not run].
  - `index_count: indices.len() as u32` truncates without a check (`meshes.rs`, in `Mesh { … }`).
- **Error scopes:** in 31, `push_error_scope` returns a guard whose `.pop()` is a future, and dropping the guard discards its errors. Sampo3D uses this API (`context.rs:166-185`). On wasm32 the errors are dropped unread (`context.rs:182-183`).
- **Device loss:** `set_device_lost_callback` exists. `DeviceLostReason` has only `Unknown` and `Destroyed`, with no memory reason ([docs](https://docs.rs/wgpu/31.0.1/wgpu/enum.DeviceLostReason.html)). Sampo3D registers no device-lost callback (none found in sampo-3d `main`).
- **No budget query:**
  - [gfx-rs/wgpu#2447](https://github.com/gfx-rs/wgpu/issues/2447) has been open since 2022-02-02, with no PR. It suggests `recommendedMaxWorkingSetSize` as Metal's "expected" figure.
  - [gfx-rs/wgpu#7460](https://github.com/gfx-rs/wgpu/issues/7460) is open: D3D12 and Vulkan are done, and Metal would use `currentAllocatedSize` against `recommendedMaxWorkingSetSize`.
  - WebGPU: [gpuweb issue 5505](https://github.com/gpuweb/gpuweb/issues/5505) and [gpuweb issue 6957](https://github.com/gpuweb/gpuweb/issues/6957) are open. A working-group member called available memory ill-defined and pointed to out-of-memory errors plus a library-level allocator.
- **How others cope:**
  - Bevy drops the CPU copy after upload (`RenderAssetUsages::RENDER_WORLD`) and limits uploads to a number of bytes per frame (`RenderAssetBytesPerFrame`, [bevy PR 21732](https://github.com/bevyengine/bevy/pull/21732)). It has no VRAM budget.
  - Rerun's `--memory-limit` caps system RAM only, by default 75% of RAM and 2.5 GB on the web, and drops the oldest data ([Rerun docs](https://rerun.io/docs/howto/visualization/limit-ram)).
  - constructcraft checks each buffer against `max_buffer_size` and `u32` before uploading (`crates/cc_render/src/renderer.rs:454,493,772`) and has a 6M-vertex frame budget (`crates/cc_app/src/paint.rs:189-192`).
  - Autodesk's web viewer sets a memory limit by device class: 600 MB on desktop, 195 MB on mobile ([release notes](https://aps.autodesk.com/blog/viewer-release-notes-v217)).

## B6. Text
- **Renderer-side 2D labels:**
  - **glyphon** 0.12.0 (2026-07-09) is on wgpu 30, and its main branch is on 31.0.1 (commit of 2026-12-07). It uses cosmic-text, which shapes with HarfRust, so complex scripts are covered.
  - **wgpu-text** 30.0.1 is on wgpu 30 and builds on glyph_brush.
  - **glyph_brush** 0.7.12 (2025-02) uses ab_glyph, with no complex shaping; its README warns of cache-overflow crashes (prelim).
  - **cosmic-text** 0.19.0 (2026-04-22) depends on `harfrust ^0.5.0` and `skrifa ^0.40.0`, older than the current 0.16.2 and 0.50.0 (crates.io dependencies API, checked). Taking it beside Sampo3D's own HarfRust would put two HarfRust versions in the build [inferred].
  - **parley** 0.14.0 (2026-12-02) uses HarfRust ^0.16.1 and ICU4X 2.4 with compiled data, which bundles Unicode tables (size not measured).
  - **swash** 0.2.11 rasterizes.
- **Where 2D text runs today:**
  - The viewport's view cube, axes and scale bar are SwiftUI overlays (sampo-3d `Sources/Sampo3D/UI/ViewportOverlays.swift`).
  - The font picker lists font names as plain SwiftUI `Text` and doesn't draw each font (forge-ios `App/Sources/Create/Generators/GeneratorFontPickerView.swift:19,30`).
  - Nothing registers device fonts yet: `registerFont` has no caller in forge-ios `main`, though the picker has an "On This Device" group.
  - So no 2D text path in the code does per-glyph work that would explain slowness.
- **What does do work is the 3D text preview** (forge-ios `App/Sources/Create/Generators/GeneratorEditorModel.swift:165-193`). After a 150 ms pause (`:36`), it runs `Generators.check` and then `Generators.build`. That path:
  - lays out the text twice: the check "lays out the whole text" (`Sampo3DGeometry/Generators.swift:96`);
  - parses the face per layout (`sampo3d-text/src/fonts.rs:81`);
  - flattens outlines;
  - unions glyphs;
  - extrudes through single-threaded Manifold (`rust/Cargo.toml`, `manifold-rust` comment).
  - Fonts are cached once (`sampo3d-catalog/src/font_table.rs:9-11`). There is no glyph-outline cache.
- **No timing of any text step was found.** To measure: the check and the build separately per keystroke, for a short and a long string, on a device; the share of layout against union and extrude; the font picker's first open; the overlays' frame time.
- **3D text:**
  - HarfRust 0.16.2 (2026-11-27, MIT) succeeds rustybuzz 0.20.1 (2024-11-12, archived), [h3ckman/sampo-3d#49](https://github.com/h3ckman/sampo-3d/issues/49).
  - skrifa 0.50.0 and read-fonts 0.47.0 (2026-11-10, MIT/Apache, googlefonts/fontations, active) against ttf-parser 0.25.1 (2024-11-29, no release since). HarfRust itself is built on read-fonts (prelim).

## B7. The renderer's infrastructure
- **wgpu-profiler** 0.28.0 (2026-07-31) is on wgpu 30, with a wgpu 31 PR open since 2026-12-05. It has one publisher. On Apple GPUs it can time whole passes only (prelim; wgpu 31 marks the inside-pass timestamp features "not Apple GPUs").
- **wgsl_to_wgpu** 0.20.0 (2026-12-08, MIT) is on naga and wgpu-types ^31. It has one publisher.
- **wgpu-in-app** (MIT; the repo's main branch is on wgpu 31, last pushed 2026-12-05) uses a `CAMetalLayer` view, a `CADisplayLink` paused in the background, and a C ABI with opaque pointers (prelim). Sampo3D does the same in `Sources/Sampo3DRender/RenderSurfaceView.swift:12-14` (a `CAMetalLayer` view), `:22-73` (a display link paused when idle) and `RenderScene.swift:290-298` (an unretained layer pointer). Its Android half (JNI) is what Sampo3D lacks.
- **rend3** 0.3.0 (2022) is archived (last pushed 2024-07-08), and **spas_render** wasn't found on crates.io. For ideas only.

## B8. Geometry
- **Surface extraction is already done in-house.** Branch `feat/photo-meshing`, [h3ckman/sampo-3d@9e228ca](https://github.com/h3ckman/sampo-3d/commit/9e228ca), adds `rust/crates/sampo3d-mesh/src/isosurface.rs` (466 lines): marching cubes over a padded grid. Its case table is "built from one rule" and isn't copied from anywhere, so the surface closes and is consistently oriented (header, lines 1-13).
- **The crates it didn't use**, for the record: fast-surface-nets 0.2.1 (2025-01, MIT/Apache); isomesh 0.0.15 (2026-11, MIT/Apache, no_std; isomesh-gpu on wgpu 30); mcubes 0.1.7 (MIT; Lux3D's choice); fidget 0.6.0 (2026-12-19, MPL-2.0, implicit surfaces with meshing); transvoxel 2.0.0; dormant: isosurface, marching-cubes, block-mesh.
- **meshoptimizer against `sampo3d-mesh`:**
  - Sampo3D has its own quadric edge-collapse decimation (`decimate.rs`, Garland–Heckbert, a binary heap, 337 lines, cancellable) and repair (`repair.rs`: weld, clean, orient, close).
  - meshoptimizer adds attribute-aware simplify, sloppy simplify (about 20M tri/s), clusterize and cluster LOD, and the codecs.
  - It's available three ways: **meshopt** 0.7.0 (2026-10-17) vendors C++ meshoptimizer 1.3 through `cc`; **meshoptimizer-rs** 0.2.20 (MIT, pure Rust, a "byte-identical" port of 1.3, first released 2026-10-04); **meshopt-pure** 1.3.0 (MIT, one release).
  - No published comparison against Sampo3D's decimator on a 256³ marching-cubes mesh was found; it needs measuring.
- **Lux3D's tools against Sampo3D's** ([`photo-to-3d.md`](photo-to-3d.md#c-lux3ds-models-and-dependency-tree), round 6):

  | Lux3D (Apache-2.0) | Sampo3D | Notes |
  |---|---|---|
  | hole filling | `repair.rs`: fills simple holes | — |
  | dual-contouring remesh | none | Sampo3D has marching cubes, on the photo-meshing branch |
  | hand-written QEM | `decimate.rs` | both are QEM |
  | non-manifold repair, small-part removal | `repair.rs`: drops specks, orients | Sampo3D's non-manifold handling beyond welding wasn't checked |
  | xatlas UVs, texture baking | none | not needed for printing |

- **More of Manifold:** Sampo3D already uses a pure-Rust Manifold fork, single-threaded, pinned at `6cf9935d` (`rust/Cargo.toml`). The C++ binding crates (manifold3d 0.5.1, Apache-2.0; manifold-rs 0.7.0) need a C++ build.
- **STEP:** truck-modeling 0.6.0 and truck-stepio 0.3.0 are both still dated 2024-09-20 on crates.io, with no newer release. The repo is active: last commit 2026-12-21, "cargo upgrade". Everything else is unchanged from [`ai-models.md`](ai-models.md) U7, round 3.
- **3MF:** threemf 0.8.1 (0BSD, 2026-10-20); threemf2 0.6.0 (MIT/Apache, 2026-12-16); lib3mf 0.1.7 (MIT, pure Rust, not the official bindings); lib3mf-core 0.4.0 (BSD-2-Clause, a streaming parser).
- **Out-of-core meshes:** no maintained crate found. Meshlet-DAG crates exist (farthing, deepmonkey-geometry, threers-meshlet) but weren't checked.

## B9. Candidates
The table is [`3d-reuse-candidates.csv`](3d-reuse-candidates.csv), 30 crates with license, D-23 fit, latest version and date, wgpu version, maintenance, iOS and Android, download size, what each would replace in Sampo3D, source, and the date read. Its download-size column is mostly "not measured": no crate documents its compiled size. The app's worst case is **86.6 MB**, not 86.5 (forge-ios `docs/app/size.md:22`, 2026-12-21); Sampo3D's Rust and the rest of the main binary come to 9.9 MB worst case (`size.md:29`).

## B10. constructcraft's patterns (read at `ad78235`, never copied)
| Pattern (constructcraft) | Sampo3D today | Where |
|---|---|---|
| Limits clamped to the adapter (`or_worse_values_from`, `cc_app/src/gpu.rs:91-95`) | Partly. It uses `downlevel_defaults().using_resolution(adapter)` with the adapter's `max_buffer_size`, not `or_worse_values_from`; no tests for weak and strong adapters were found | `context.rs:84-88` |
| `MemoryHints::MemoryUsage` (`gpu.rs:97-107`) | Yes, but Metal ignores it (A5) | `context.rs:94` |
| Out-of-memory error scope | Yes, for mesh uploads; errors are dropped on wasm | `context.rs:166-185`, `meshes.rs:126` |
| Largest buffer checked against `max_buffer_size` and `u32` before upload (`renderer.rs:454,493,772`) | G-code only. The mesh layer doesn't check, so an over-limit buffer panics in wgpu, caught by the FFI | `layers/gcode/mod.rs:234`; `meshes.rs:127-142`; `ffi/mod.rs:70` |
| Vertex budget per frame, refused and flagged (`paint.rs:189-212`) | No. There's a read-time triangle cap of 20M, which refuses the file | `sampo3d-formats/src/lib.rs:153,364` |
| Bounded geometry work | Cancellation, not budgets: decimation and isosurface take a `Stop` | `decimate.rs:141`; `isosurface.rs:301` (branch) |
| Crash marker and backend fallback (`gpu.rs:1-11,74-86`) | No: no device-lost callback or fallback found | — |
| No level of detail, compile-time caps | Same: no level of detail; the 20M cap is a default people can't change in the app | `ViewportMesh.swift:247` |

## Not confirmed, and how sure
- **Low confidence:** the per-iPhone limits for 3 GB, 6 GB and SE devices (search summaries, which disagree); the Quick Look extension limit (2019 reports, 100 or 120 MB); Scaniverse, Polycam, SketchUp and Blender (summaries).
- **Not found:** 12 GB iPhone and 8 GB iPad limits; any iOS `recommendedMaxWorkingSetSize` (both measured for a 12 GB iPhone on 2026-12-23, A1; 8 GB iPads still not); whether Android's cgroup charges GPU memory; typical `getLargeMemoryClass` values; browser tab limits; Draco decode speed; figures for instancing and streaming readers; any timing of text steps; compiled sizes of the candidates.
- **Not checked:** transitive licenses; crates.io owner counts; meshopt's vendored C++ license, which is MIT upstream but wasn't read; macOS and Linux memory policy.
- **High confidence:** the wgpu facts marked [pinned], read in source; the Android 17 table, checked on Android's own page; the OrcaSlicer threshold, read in its source; every sampo-3d and forge-ios path, read on `origin/main`.

## Open questions, for an architect
1. **One device map for the 3D caps and the AI downloads:** should it key on RAM plus `os_proc_available_memory` read at runtime, or on a table we keep by model? No published table exists.
2. **Quick Look extensions have no current published limit.** Should their caps be re-measured on iOS 27 devices before any change?
3. **Metal ignores memory hints and has no out-of-memory detection in wgpu.** Should Sampo3D read `recommendedMaxWorkingSetSize` and `currentAllocatedSize` through Swift or the HAL itself, or wait for [gfx-rs/wgpu#7460](https://github.com/gfx-rs/wgpu/issues/7460)?
4. **Caps:** fixed, from the device, changeable by people, a warning, or automatic levels of detail? The industry patterns are in A3.
5. **Mesh uploads:** guard each one against `max_buffer_size` and `u32` the way the G-code layer does, or split it into chunks?
6. **Simplifiers:** take a meshoptimizer port (pure Rust) for preview levels of detail and photo-to-3D decimation beside `decimate.rs`, or keep one simplifier? This needs a measured comparison on a 256³ mesh.
7. **2D labels in the renderer for Android and the web:** glyphon after its wgpu 31 release, or keep host UIs? Also, cosmic-text's older HarfRust would duplicate Sampo3D's own.
8. **3D text speed:** measure first (B6 lists what to measure). Caching glyph outlines and skipping the second layout are the visible candidates in the code.

## Rulings
- Ruling: B8's isosurface comparison is reported as context only — the photo-meshing engineer already wrote its own marching cubes ([h3ckman/sampo-3d@9e228ca](https://github.com/h3ckman/sampo-3d/commit/9e228ca)) — cost if wrong: none for photo to 3D; the crate rows stay in the CSV.

## What it means for us
- **Photo to 3D** ([`../plans/photo-to-3d.md`](../plans/photo-to-3d.md)): the device map (A2) sets the memory margin for its floor check; A5's Metal gaps mean its peak has to be measured, not caught by wgpu.
- **Sampo3D's big meshes:** A4 sizes the levers for [h3ckman/sampo-3d#69](https://github.com/h3ckman/sampo-3d/issues/69) (the reader) and [h3ckman/sampo-3d#63](https://github.com/h3ckman/sampo-3d/issues/63) (the snapshot); B10 names the missing upload guard.
- **On-device AI downloads** (D-51, D-26): the same map, with the iOS limits in A1.
