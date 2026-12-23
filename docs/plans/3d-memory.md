# Plan: keeping big models within each device's memory, and what Sampo3D reuses ([h3ckman/forge#329](https://github.com/h3ckman/forge/issues/329))

**Status:** proposed (2026-12-23), for Alex to decide · **Updated:** 2026-12-23

**Goal:** Sampo3D and the apps that use it open, show and make big models without being killed for memory on any device, and refuse or simplify what can't fit with a clear message instead of a crash. They read each device's limits the same way for 3D and for the on-device AI, and reuse maintained Rust libraries where those beat our own code.

The facts are in [`../research/3d-memory-and-reuse.md`](../research/3d-memory-and-reuse.md) (the research, by part: A1 to A5, B6 to B10) and its [candidates table](../research/3d-reuse-candidates.csv); this plan links them rather than repeating numbers. Judgments marked [j] are the plan's. sampo-3d paths are on its `origin/main` at `ef3fa82`, forge-ios paths at `3ee1fd1c`.

**No recommendation changes a decision.** Two options that aren't recommended would: a table of limits by device model (question 1, B) goes against D-51's rule "checked by memory, not by model name", which is itself still *Proposed*; and glyphon in the renderer (question 7, B) changes [D-56](../decisions/D-56-one-wgpu-viewport-renderer.md)'s "every control and overlay" native.

## Summary
| # | Question | Recommendation | Affects | Lands |
|---|---|---|---|---|
| 1 | One device map | **Read at run time, no table by model:** one `DeviceMemory` snapshot (RAM, the process limit as available plus footprint, the GPU's limits) that both the AI's `MemoryBudget` and the 3D budgets use; measured peaks per feature, not per device | Photo to 3D's floor, Quick Look and the open path (after the switch-on), later Android | The module after the switch-on; the measurement now |
| 2 | Quick Look's limits | **Measure once on iOS 27, then budget at run time** inside the extensions, with today's caps as ceilings and thumbnails built one at a time | Quick Look; the fix pass's pin PR passes today's caps as bytes meanwhile | After the switch-on, with question 1's `DeviceMemory` |
| 3 | Metal's memory figures | **Don't read them to budget:** on iOS the process limit counts Metal buffers and comes first. Sampo3D counts the bytes it allocates; log `recommendedMaxWorkingSetSize` once per device; adopt [gfx-rs/wgpu#7460](https://github.com/gfx-rs/wgpu/issues/7460) when it ships, or contribute its Metal half if the logs show we need it | Later; Android and the web get the byte count too | Byte count after the fix release; logging now |
| 4 | Caps | **Budgets in bytes from the device, no setting:** fits → full model; fits only reduced → the budgeted read, labeled "simplified to show"; neither → refused with what it needs. No triangle caps beyond the parser's | The app's open path, Quick Look, later every platform | After the switch-on, with question 1's `DeviceMemory`; until then the open path keeps today's behavior |
| 5 | Mesh uploads | **The guard as built** ([h3ckman/sampo-3d#75](https://github.com/h3ckman/sampo-3d/issues/75)); chunks with 16-bit indices later, together with quantized vertices, as one upload-format change; splitting by buffer size first only if STL still reaches the GPU unindexed | Later; the web | Guard: the fix release. Chunks: after the switch-on, if Alex takes quantization |
| 6 | Simplifiers | **One in-memory simplifier, chosen by a measured trial** between `decimate.rs` and meshoptimizer-rs on a 256³ photo mesh and 1M and 5M-triangle files; the loser goes | Photo to 3D, scans, previews | Trial after [h3ckman/sampo-3d#74](https://github.com/h3ckman/sampo-3d/pull/74) merges; the swap, if any, after the switch-on |
| 7 | Labels drawn by the renderer | **Keep each platform's UI;** the host places labels with Sampo3D's camera, and the renderer only answers "hidden or not" | Android, the web | Later, with the first label anchored to geometry |
| 8 | 3D text speed | **Measure first** with a sampo-3d benchmark, then remove the repeated layout and face parsing; caches only if that misses the pass mark | Generators' text | Benchmark now; changes after the switch-on |

**Also for Alex, outside the eight:** whether the app asks for the increased-memory-limit entitlement. It roughly doubles what an 8 GB iPhone may use (research A1), which matters most to photo to 3D's floor; forge-ios `docs/features/ai.md` says the app doesn't use it today. The device map records whether it's granted, whichever way Alex decides.

## Given: what the fix pass builds
Manager · forge-ios's memory fix (Engineer · Memory fix, one Sampo3D release, likely 0.7.0) is building these in the fix pass (started 2026-12-22); this plan treats them as given:
- [h3ckman/sampo-3d#69](https://github.com/h3ckman/sampo-3d/issues/69): a budgeted or streaming read, **with the budget a parameter the caller passes** and no device numbers in Sampo3D; a lower cost per triangle for a full read.
- [h3ckman/sampo-3d#63](https://github.com/h3ckman/sampo-3d/issues/63): snapshots without supersampling, or in strips, as an option.
- [h3ckman/sampo-3d#64](https://github.com/h3ckman/sampo-3d/issues/64): uploads off the main actor.
- [h3ckman/sampo-3d#75](https://github.com/h3ckman/sampo-3d/issues/75): a mesh over `max_buffer_size` or `u32` indices fails with a specific error instead of panicking.

It doesn't build a device map, caps, warnings or levels of detail, Quick Look's real limits, GPU byte accounting, quantization or per-frame upload limits; those are this plan's. Quick Look's numbers land in forge-ios's pin PR after that release, when the extensions move onto Sampo3D's reader.

## The memory core (questions 1 to 6)
### One shared shape for every budget
Questions 1 to 4 meet in one flow, so it comes first [j]:
1. **The host reads the device** (question 1): a `DeviceMemory` snapshot.
2. **A feature states its need:** a measured peak (the language model's footprint, photo to 3D's peak) or, for 3D, an estimate from the file's triangle count and the reader's measured bytes a triangle.
3. **The host decides:** fits, fits only reduced, or doesn't fit; and passes Sampo3D a budget in bytes (the fix release's parameter).
4. **Sampo3D stays numberless:** it never asks the OS; it takes the budget, counts what it allocates (question 3), and refuses with a specific error (question 5).

That keeps the outside world behind one seam: tests fake `DeviceMemory`, and Android and the web supply their own.

### Question 1: one device map
**Where we are:** the AI already checks memory at run time. forge-ios `MemoryBudget` (`Packages/ForgeLocalModel/Sources/ForgeLocalModel/MemoryBudget.swift`) reads `os_proc_available_memory` (`:52`) and physical RAM (`:23`), keeps 300 MB of headroom (`:24`), and answers `.fits`, `.notNow` or `.deviceTooSmall` (`:38-47`); it also reads the footprint (`:82`). `LocalModel.packs` gives each pack a RAM floor and `forDevice` picks the largest pack the device meets (`LocalModel.swift:31`, `:70-75`). The 3D side reads nothing: its only limit is the parser's 20M triangles (sampo-3d `rust/crates/sampo3d-formats/src/lib.rs:153`). No one publishes per-model limits (research A2).

| Option | What it is | Costs | Rules out |
|---|---|---|---|
| **A. Read at run time** | One snapshot read when a feature asks: physical RAM; on iOS the process limit as `os_proc_available_memory` plus the footprint (`phys_footprint`), so whether the entitlement is granted shows in the number; the GPU's limits and features from Sampo3D's adapter (`max_buffer_size`, `SHADER_F16`). Features keep their own measured peaks | Small: `MemoryBudget`'s probes move into a module that the app and both Quick Look extensions can link without llama.cpp; the AI's checks keep their behavior | A decision before the app runs (a store listing's "needs 8 GB" still needs the RAM floor, which A keeps) |
| **B. A table we keep, by device model** | Model identifier → measured limits with and without the entitlement, committed as data with a schema, read by both | Measuring every model we support, again each iOS release; unknown models need a fallback anyway; goes against D-51's (proposed) "by memory, not by model name" | Nothing A gives, but it's stale the day iOS changes a limit |
| **C. A, plus measured numbers as test data** | A at run time; our device measurements kept as PerfKit run files and in the research, used to set each feature's floor and margin and as fixtures for `DeviceMemory`'s tests | A's cost plus the measurement below | — |

- **Interfaces:**
  - `DeviceMemory` (a value, Swift; Kotlin later): `physical`, `available` (nil where the platform can't say), `footprint`, and `processLimit` derived from the two. Units are a `Bytes` type, not bare integers.
  - `MemoryProbe`, the seam: `snapshot() -> DeviceMemory`. The real one reads the OS; tests pass fixtures.
  - `GPUFacts`, read from Sampo3D's render context: `maxBufferSize`, `supportsShaderF16`, the adapter's name and backend. Sampo3D already reads the first (`rust/crates/sampo3d-render/src/context.rs:86`).
  - `MemoryBudget.verdict(for need:)` keeps its three answers, for a `MemoryNeed` (a peak in bytes and a physical floor) instead of a `LocalModel` only.
  - **Android, later:** the same snapshot from `MemoryInfo.totalMem` and the Memory Limiter's tier (Google's published table keyed on RAM, research A1). **The web:** no query exists, so a fixed budget [j] under wasm32's 4 GiB.
- **What could go wrong:** the footprint plus available isn't the limit on some device (another process's memory, compressed pages). **How we'd find out:** the measurement below, comparing it with the point where a test allocation is killed.
- **The measurement** (shared with questions 2, 3 and 5): a debug probe in sampo-3d's sample app (new files; the app is frozen until the switch-on) logs physical RAM, available, footprint, `recommendedMaxWorkingSetSize`, `max_buffer_size` and `SHADER_F16` at launch, then allocates in 64 MB steps, writing to every page so each step counts as dirty memory, until iOS kills it. Before each step it appends the footprint to a file, so the last line logged is the limit; it also records the footprint where the first memory warning arrived, as its own figure. The results become a PerfKit run file (D-54). Devices: Alex's 8 GB iPhone and M-series iPad, and a 4 GB iPhone if one is reachable. **Pass mark:** footprint plus available at launch is within 5% [j] of the last footprint logged before the kill.
- **Recommendation: C.** Run-time reading is the only source that stays right when iOS changes, and it's what `MemoryBudget` already does; the measurements set margins and become test fixtures instead of a table nobody can keep current. One module serves the AI, photo to 3D (its floor "checked by memory" is the plan's intent; D-51 is still *Proposed*) and the 3D views.
- **Lands:** the measurement now (sample app); the module after the switch-on, since moving `MemoryBudget` touches the app.
- **Gaps:** whether `os_proc_available_memory` answers inside Quick Look extensions (the measurement checks it, question 2); no 12 GB iPhone or 8 GB iPad figures (research, *Not confirmed*); the entitlement, above.

### Question 2: Quick Look's limits
**Where we are:** the extensions use fixed caps set without a current limit: 100,000 triangles for thumbnails (about 31 MB) and 300,000 for previews (about 70 MB) (forge-ios `Packages/ModelViewer/Sources/ModelViewer/Preview/PreviewModel.swift:34,36`), pictures at 512 pixels (`ModelSnapshot.swift:24`). The only reported limits are 100–120 MB from 2019, and several thumbnail requests can run at once in one process (research A1).

| Option | What it is | Costs | Rules out |
|---|---|---|---|
| **A. Keep today's caps; change only on crash reports** | Nothing new | None now | Knowing whether a 1M-triangle preview would fit; crashes are the signal, and they reach us late |
| **B. Measure on iOS 27, then set new fixed caps** | The measurement below, then caps raised or lowered to fit | The measurement; caps stay fixed per device class | Using more on devices that allow it |
| **C. Measure once, then budget at run time** | The extension reads `DeviceMemory` at each request, passes the budgeted read (fix release) a budget of the smaller of today's cap and available minus a margin, and builds thumbnails one at a time | The measurement plus a few lines in the extensions in the pin PR; thumbnails queue rather than run together | — |

- **Interfaces:** the extensions consume `DeviceMemory` (question 1) and produce a byte budget for Sampo3D's reader and snapshot; today's triangle caps become ceilings converted to bytes with the reader's measured cost a triangle.
- **The measurement:** in the pin PR's build, both extensions log the snapshot at each request and the peak footprint after it. On the devices of question 1, on iOS 27: a preview of a 300,000 and a 1,000,000-triangle binary STL and a large ASCII STL; thumbnails of 20 large files opened together in Files. Record peak footprint and any kill (the JetsamEvent report). **Pass mark [j]:** the worst peak stays under 70% of footprint plus available measured at the extension's first request.
- **What could go wrong:** iOS kills the extension below what `os_proc_available_memory` reported, or the function returns nothing there. **How we'd find out:** the measurement; if it does, option B's fixed caps are the fallback.
- **Recommendation: C.** The measurement is cheap and already on the device pass's list (Phase 3 step 2's checks: "the preview extension's memory at 300,000 triangles"); budgeting at run time then keeps working when iOS changes the limit, with today's caps as ceilings so nothing that works today changes. Building one thumbnail at a time bounds the concurrent case without knowing how many requests iOS sends.
- **Lands:** after the switch-on, with question 1's `DeviceMemory`; both are new run-time behavior and the app is frozen until then. Meanwhile forge-ios's pin PR passes today's caps, converted to bytes, as the reader's budget (Manager · forge-ios's choice, [its comment on this PR](https://github.com/h3ckman/forge/pull/343#issuecomment-7976281798)); Alex's device pass found no Quick Look trouble at today's caps.
- **Gaps:** what iOS 27 actually allows each extension; whether thumbnail requests share one process on every iOS version.

### Question 3: Metal's memory figures
**Where we are:** wgpu 31 ignores memory hints on Metal and can't detect running out of memory there; Sampo3D's hint and error scope do little on iOS (`context.rs:94`, `:167-185`; research A5). On iOS the process limit counts Metal buffers, and jetsam usually comes first (research A1, A4).

| Option | What it is | Costs | Rules out |
|---|---|---|---|
| **A. Read them ourselves** | `recommendedMaxWorkingSetSize` and `currentAllocatedSize` from the `MTLDevice` wgpu uses, through wgpu's HAL access (`as_hal`) in Rust or from Swift | A Metal-only path in Sampo3D, to keep until wgpu has one | Nothing, but Android and the web get nothing from it |
| **B. Wait for [gfx-rs/wgpu#7460](https://github.com/gfx-rs/wgpu/issues/7460)** | Use the budget query when wgpu ships it for Metal | Nothing now | Any GPU-side signal on iOS until then |
| **C. Budget the process, count our own bytes** | The budget comes from question 1; Sampo3D sums the sizes of the buffers and textures it creates and frees, and reports the total; `recommendedMaxWorkingSetSize` is only logged, by the measurement of question 1 | A counter in the render context, the same on every backend | A GPU limit below the process limit going unseen, until the logs show one |

- **Interfaces (C):** Sampo3D's render context produces `allocatedBytes` (read-only, in Rust, the FFI and Swift); the host compares it, with the reader's own peak, against its budget. When wgpu ships a budget query, Sampo3D reports that beside it.
- **What could go wrong:** on a device with the entitlement and a large limit (a 16 GB iPad), the GPU's working set runs out before the process limit. **How we'd find out:** the logged `recommendedMaxWorkingSetSize` against the derived process limit, per device.
- **Recommendation: C, then B; A only through upstream.** On unified memory the process limit is the one that kills the app, and only question 1's snapshot reads it. A byte count is cheap, works on every backend (the web has no other signal), and is the "own accounting" the fix pass's brief already points to. If the logs ever show the working set below the process limit, contribute the Metal half of wgpu#7460 upstream rather than keep a Metal-only path in Sampo3D (reuse before build).
- **Lands:** logging with question 1's measurement now; the counter in the first Sampo3D release after the fix release.
- **Gaps:** no iPhone value of `recommendedMaxWorkingSetSize` exists anywhere (research A1); whether `currentAllocatedSize` on the system device counts wgpu's allocations.

### Question 4: caps
**Where we are:** the parser refuses past 20M triangles (`sampo3d-formats/src/lib.rs:153`, `:364`; `ReadOptions.maximum_triangles` is public, `:138`); Quick Look has its fixed caps (question 2); Phase 3's ruling 11 rejected an app-wide triangle limit because it would refuse files that open today. Shipping apps warn (slicers at 1M triangles), cap by device class (Autodesk), or simplify automatically (Onshape, Object Capture); none we found caps from RAM (research A3).

| Option | What it is | Costs | Rules out |
|---|---|---|---|
| **A. Fixed triangle caps** | Per device class or one number | Small | Big models on big devices; refuses what would fit (ruling 11) |
| **B. Budgets in bytes from the device** | The host estimates a read's peak from its triangle count (or, where the format states none, its file size) and the reader's measured cost; full read if it fits; the budgeted read if only a reduced model fits, labeled; refused with what it needs if neither | The estimate per reader (from the fix release's measurements); one label and one message | — |
| **C. B, plus caps people can change** | A setting to raise the budget | A setting, its help text, and a test path per value | The guarantee that the app never opens itself into a crash |
| **D. B, plus automatic levels of detail** | Several detail levels kept and swapped by size on screen (Onshape) | Large: building and holding levels, swapping without popping | — |

- **Interfaces:** the host consumes `DeviceMemory` and the reader's estimate (`estimatedPeak(for:options:)`, a measured figure per reader from the fix release: from the header's triangle count where the format states one, as binary STL and 3MF do, and from the file's size otherwise, as for ASCII STL and OBJ, with the reader's measured bytes a file byte) and produces one of three outcomes: `.full`, `.reduced(budget:)` (the fix release's budgeted read), `.tooBig(needs:)`. The model page shows "Simplified to show on this device" (one wording for iPhone and iPad, D-25) for `.reduced`; actions that need the full mesh (slicing, editing, export) say it doesn't fit. Desktop uses the same rule with a budget [j] of half its RAM, since no per-app limit was found there; the web uses question 1's fixed budget.
- **What could go wrong:** the estimate is low and a "full" read still gets killed. **How we'd find out:** the fix release's peak measurements at 100,000, 300,000 and 1,000,000 triangles give the bytes a triangle; a test opens a model at the estimate's edge on the 4 GB iPhone (Phase 3's device check of a 3–4 million triangle model).
- **Recommendation: B.** It's the one policy that refuses only what can't fit, which keeps ruling 11, and it reuses the budgeted read the fix pass builds. A setting (C) would only let people choose a crash, and adds a test path; levels of detail (D) are worth it for scenes of many parts, not one printable model. The slicer's own warning at large plates stays SlicerKit's (D-26). The 20M parser limit stays as a sanity bound for `u32` arithmetic, not as a cap.
- **Lands:** after the switch-on, with question 1's `DeviceMemory`: the budget behind the "too large" error, the "simplified to show" label and the messages together. Until then the open path keeps today's behavior, with no new refusals (the pin PR, Manager · forge-ios's choice).
- **Gaps:** the reader's bytes a triangle after the fix release; whether a reduced model may be saved or printed (proposed: never; it's for viewing).

### Question 5: mesh uploads
**Where we are:** the G-code layer refuses an oversize scene: `max_moves` takes the smaller of the storage-binding and buffer limits (`layers/gcode/mod.rs:230`), and `check_scene` returns a specific error above it or above `MAX_MOVES`, which keeps the shader's `u32` arithmetic from wrapping (`layers/gcode/bounds.rs:18`, `:24`). The mesh layer had no check (`layers/meshes.rs:128`, `:142`); the fix release adds one ([h3ckman/sampo-3d#75](https://github.com/h3ckman/sampo-3d/issues/75)).

| Option | What it is | Costs | Rules out |
|---|---|---|---|
| **A. The guard, as built** | Over `max_buffer_size` or `u32` indices → a specific error | Built | Meshes past the limit |
| **B. Chunks with 16-bit indices** | Split each mesh into pieces of at most 65,535 vertices, each with 2-byte indices | Medium: a draw per chunk, picking ids per chunk; indices drop from 4 to 2 bytes (research A4) | — |
| **C. Chunks only by buffer size** | Split only when a buffer passes `max_buffer_size` | Small to medium | — |

- **When the guard would fire [j]:** an indexed mesh's largest buffer is its indices, about 12 bytes a triangle, so the web's default 256 MiB limit holds about 22 million triangles, more than the parser's 20M; an unindexed mesh (three vertices a triangle) fills a 256 MiB positions buffer at about 7 million. Apple's `max_buffer_size` is asked at run time (research A1); question 1's measurement logs it.
- **Interfaces (B):** the mesh layer consumes the same positions, normals and indices, and produces one object id with N chunks inside; picking still returns the object id. Callers don't change.
- **What could go wrong (B):** seams or wrong normals at chunk edges, more draw calls. **How we'd find out:** the renderer's snapshot suite pixel-compares chunked against whole meshes, and the Renderer Benchmark screen times orbit at 1M and 5M triangles.
- **Recommendation: A now; B later, with quantized vertices; C only if meshes arrive unindexed.** If the fix release hands the layer indexed meshes, the guard turns a crash into an error at sizes the parser almost never lets through, so chunking buys little as a size fix. If STL still arrives unindexed, the guard would refuse ordinary 7-million-triangle files on the web; then C (split by buffer size) comes first, before the web build, and B replaces it later. Its real value is memory: 16-bit chunk indices and 12-byte quantized vertices (research A4) change the same upload format and are worth doing together, once, after the switch-on and only if Alex takes quantization. C would be a second upload path for a case that barely happens.
- **Lands:** the guard in the fix release; B with quantization, after the switch-on.
- **Gaps:** Apple devices' real `max_buffer_size`; whether readers hand the layer indexed meshes from STL after the fix release, which settles A against C. That's the memory-fix engineer's call, recorded as a Ruling on [h3ckman/sampo-3d#69](https://github.com/h3ckman/sampo-3d/issues/69).

### Question 6: simplifiers
**Where we are:** Sampo3D has its own quadric decimation (`rust/crates/sampo3d-mesh/src/decimate.rs`; `decimated` and `decimated_until` with a cancel callback, `lib.rs:518`, `:526`), deterministic and untimed. The fix release adds a second kind: the budgeted read reduces while it reads, as forge-ios's reader does by vertex clustering. meshoptimizer is available as two pure-Rust ports (research B8). Photo to 3D's surface step makes about 264,000 triangles at 256³ ([h3ckman/sampo-3d#74](https://github.com/h3ckman/sampo-3d/pull/74)'s figures), so its decimation is small; the big meshes are scans and downloaded files.

| Option | What it is | Costs | Rules out |
|---|---|---|---|
| **A. `decimate.rs` only** | Keep ours | None | meshoptimizer's speed and attribute-aware simplifying |
| **B. A port replaces `decimate.rs`** | meshoptimizer-rs (MIT) for every in-memory simplification | A dependency first released 2026-10-04 with one publisher; its size, linked into the app and both Quick Look extensions (forge-ios `docs/app/size.md`: each binary that draws links its own Rust); `Stop` support to add or wrap | — |
| **C. Both, by job** | `decimate.rs` for printable output, the port for previews | Two simplifiers to keep correct | Alex's "one way to do a thing" |
| **D. The C++ `meshopt` crate** | Bindings to upstream | A C++ build in sampo-3d's pure-Rust workspace, for iOS, Android and wasm | — |

- **The measurement:** a criterion benchmark in sampo-3d (a dev-dependency only, after [h3ckman/sampo-3d#74](https://github.com/h3ckman/sampo-3d/pull/74) merges, since that PR owns `rust/Cargo.toml` now), writing PerfKit's run format. Inputs: photo to 3D's golden 256³ mesh, and 1M and 5M-triangle files from the test corpus (D-54). Targets: 50%, 10% and 1% of the triangles. Metrics: time, peak memory, Hausdorff distance to the input, whether the result is closed after `repair`, and the binary-size cost in a stripped iOS build. On an M-series Mac, then the 8 GB iPhone.
- **Pass mark for B [j]:** at least 3× faster at equal or lower Hausdorff error, still closed after repair, and under 300 KB of worst-case download per binary.
- **Interfaces:** `Mesh::decimated` and `decimated_until` keep their signatures whichever simplifier is behind them, but their output changes. Saved recipes replay exactly today (Phase 3's ruling 13, decimated scans included), and each made model records the core's version (D-61), so a swap bumps that version, and a recipe saved before it either replays through a kept copy of the old result or is marked as rebuilt differently. A replay test of a saved decimated scan runs before the swap lands.
- **What could go wrong:** the port isn't the byte-identical copy it claims, or stops being maintained. **How we'd find out:** the benchmark compares it with the C++ crate's output on the same inputs (D, run once, never shipped); if maintenance stops, its MIT code can be kept in `third_party/` (D-23).
- **Recommendation: one in-memory simplifier, chosen by the measurement:** B if the port meets the pass mark, otherwise A, and the loser is removed. The reader's clustering stays as a different job (reducing while reading, where no whole mesh exists). Not C: two simplifiers for the same job is the drift Alex's rule forbids. Not D: a C++ build for a pure-Rust library.
- **Lands:** the benchmark after #74 merges; a swap, if any, after the switch-on.
- **Gaps:** the port's compiled size; whether its quality holds on scans with holes.

## Text (questions 7 and 8)

### Question 7: 2D labels drawn by the renderer, for Android and the web
**Where we are:** every 2D label in a 3D view is host UI. The view cube, axes and scale bar are SwiftUI overlays (sampo-3d `Sources/Sampo3D/UI/ViewportOverlays.swift`), and [D-56](../decisions/D-56-one-wgpu-viewport-renderer.md) keeps "every control and overlay" native: SwiftUI on Apple, Compose on Android, with standard controls and their accessibility. The research found no measured slowness in 2D text; the slow text is the 3D preview (question 8).

| Option | What it is | Costs | Rules out |
|---|---|---|---|
| **A. Host UI draws labels, placed with Sampo3D's camera** | The camera is already Swift (sampo-3d `Sources/Sampo3D/Camera/ViewportCamera+Matrices.swift:8`, `:22`: view and projection matrices), so the host projects each label's 3D anchor itself and draws the text (SwiftUI today, Compose and the DOM later). The renderer only answers whether an anchor is hidden behind geometry, from the object-id picture it already draws for picking | Small: projection is host code; one "hidden?" query per label when the view settles, not every frame | Thousands of labels at once (a host view per label gets slow somewhere past a few hundred [j]) |
| **B. glyphon in the renderer, after its wgpu 31 release** | glyphon (MIT/Apache-2.0/Zlib) shapes with cosmic-text and draws from a glyph atlas inside the frame | Changes D-56's "every overlay native" for labels, so Alex decides that first. **Two HarfRust copies:** cosmic-text 0.19 depends on HarfRust ^0.5 and skrifa ^0.40, while Sampo3D moves to HarfRust 0.16 ([h3ckman/sampo-3d#49](https://github.com/h3ckman/sampo-3d/issues/49)); Cargo can't unify the two, so both ship until cosmic-text catches up. Every Rust crate is linked into the app and both Quick Look extensions (forge-ios `docs/app/size.md`), so that size counts up to three times against 13.4 MB of headroom, unmeasured. Accessibility (VoiceOver, TalkBack) has to be rebuilt beside the canvas | Nothing; it can sit beside A |
| **C. Our own label drawing** on HarfRust, skrifa and an atlas | The same as B, written by us on the shaping Sampo3D already has for 3D text | The most work, and a glyph atlas and its cache are what glyph_brush's README warns about | — |

- **Interfaces (A):** the host consumes the camera's matrices and its own anchors (an id and a point in model millimeters) and produces view positions; Sampo3D consumes a list of anchors and produces, per anchor, whether it's hidden. The host owns the text, font, color and accessibility label. Android and the web get the same matrices from the camera spec's test vectors (D-52).
- **What could go wrong:** labels lag the model by a frame while the camera moves, or the "hidden?" answer flickers. **How we'd find out:** a label case in the renderer's snapshot suite, plus an orbit with 200 labels timed in the sample app's Renderer Benchmark screen (D-54).
- **Recommendation: A.** It keeps D-56 as decided, costs no download size, gives accessibility on each platform for free, and its one interface works for Android and the web when they come. B's duplicate HarfRust and its size in three binaries are real costs for no measured gain: no 2D text slowness was found (research B6). Revisit B only when a screen needs more labels than host views can carry, or labels that must track geometry within the frame; by then glyphon should be on a released wgpu 31 and cosmic-text on a current HarfRust.
- **Lands:** later, with the first label that's anchored to geometry (measurements on the plate, or Android). Nothing changes in the fix pass.
- **Gaps:** no measurement of how many SwiftUI labels an orbit carries at 60 or 120 Hz; glyphon's and cosmic-text's compiled size.

### Question 8: 3D text speed
**Where we are:** the Generators' text preview waits 150 ms after a keystroke, then runs `Generators.check` and `Generators.build` (forge-ios `App/Sources/Create/Generators/GeneratorEditorModel.swift:36` and `:165-193`). That lays out the text twice (sampo-3d `Sources/Sampo3DGeometry/Generators.swift:96`), parses the font face for each layout (sampo-3d `rust/crates/sampo3d-text/src/fonts.rs:82`), flattens the outlines, unions the glyphs and extrudes them through single-threaded Manifold. Fonts are cached (`sampo3d-catalog/src/font_table.rs:9-11`); glyph outlines aren't. Nothing has been timed.

**The measurement, first** (no option is worth choosing before it):
- **Where:** a criterion benchmark in sampo-3d (new files, so it doesn't touch the fix pass), exporting PerfKit's run format ([D-54](../decisions/D-54-benchmarks-on-existing-tools.md), [`perfkit.md`](perfkit.md)); then the same spans on devices through `tracing`, once the app may change (after the switch-on).
- **What:** for the Keychain and Name Plate generators, per keystroke: the check and the build separately; inside the build, layout and shaping, outline flattening, the glyph union and the extrusion. Strings of 5, 20 and 40 characters, in a Latin font and one with joining forms (an Arabic bundled font, if one is bundled; otherwise the joining-script case waits); typing one character at the end of each.
- **Devices:** an M-series Mac for the benchmark; then Alex's 8 GB iPhone (the D-26 floor) and a 4 GB iPhone if one is reachable.
- **Pass mark [j]:** the preview updates within 100 ms of the debounce ending (so about 250 ms after the last keystroke) at the 95th percentile for 20 characters on the 8 GB iPhone; under that, no work is needed.

**The candidates, in order of what the code suggests, for after the numbers:**

| Option | What | Cost | Risk |
|---|---|---|---|
| **A. Remove repeated work** | The check reuses the build's layout instead of laying out again; the parsed face is cached per font with the font table | Small, in sampo-3d and one call site in forge-ios | None to the output: the same layout, done once |
| **B. Cache glyph outlines and their extrusions** | Keyed by font SHA-256, glyph id, size and the generator's settings that change a glyph's solid; a keystroke then extrudes only new glyphs, and the union joins cached solids | Medium; memory for the cache (bounded by count) | Joining forms and kerning change neighbors' shapes, so the key must be the shaped glyph, not the character |
| **C. Union only what touches** | Glyphs that don't overlap are combined without a boolean; only overlapping ones (script fonts, tight tracking) go through Manifold | Medium, in the text generator | A missed overlap gives a non-manifold part; the conformance vectors catch it (D-61) |

- **Interfaces:** none change for callers. `Generators.check` and `Generators.build` keep their signatures; the cache lives inside `sampo3d-text`.
- **Recommendation: measure first, then A, then B and C only if A misses the pass mark.** A is small and can't change a part; B and C change how parts are built, so the conformance vectors must pass on every platform (D-61) before either lands. Moving to HarfRust ([h3ckman/sampo-3d#49](https://github.com/h3ckman/sampo-3d/issues/49)) is separate and doesn't wait on this.
- **Lands:** the benchmark now (sampo-3d, new files); every change after the switch-on.
- **Gaps:** whether a joining-script font is bundled for the benchmark (D-61's bundled list); how much of the time is Manifold's single thread, which the benchmark shows.

## Steps, in order
Proposed; each becomes an issue once Alex picks. "Now" means before the switch-on, in new files or the fix pass's own PRs, away from the frozen app.

| # | Step | Repo | Needs | State |
|---|---|---|---|---|
| 1 | Alex picks per question | forge | This plan | not started |
| 2 | The device probe in sampo-3d's sample app: questions 1, 3 and 5's measurement, as PerfKit run files | sampo-3d | Alex's devices | not started |
| 3 | The pin PR passes today's Quick Look caps as bytes (the fix pass's, not this plan's); question 2's measurement and run-time budgets wait for step 7 | forge-ios | The fix release | not started |
| 4 | The text benchmark (question 8) | sampo-3d | Nothing | not started |
| 5 | The simplifier trial (question 6) | sampo-3d | [h3ckman/sampo-3d#74](https://github.com/h3ckman/sampo-3d/pull/74) merged | not started |
| 6 | Sampo3D's allocated-bytes counter (question 3) | sampo-3d | The fix release | not started |
| 7 | After the switch-on: `DeviceMemory` shared by the AI and 3D (question 1); Quick Look's measurement and run-time budgets (question 2); budgets on the open path with the "simplified to show" label (question 4); the text fixes (question 8); the simplifier swap, if any (question 6) | forge-ios, sampo-3d | Steps 2 to 6 | not started |
| 8 | Later: chunked 16-bit uploads with quantized vertices (question 5), if Alex takes quantization; host labels anchored to geometry (question 7) | sampo-3d | A screen that needs them | not started |

## How we'll know it's done
- Every question has Alex's pick on [h3ckman/forge#329](https://github.com/h3ckman/forge/issues/329), and each pick has an issue.
- The device probe's run files are in the research, and `DeviceMemory`'s tests use them as fixtures.
- On Alex's 8 GB iPhone and a 4 GB iPhone, a model over the device's budget opens simplified with its label or is refused with what it needs, and is never killed; the Quick Look extensions pass question 2's measurement.
- The simplifier trial's report names one simplifier, and only that one is in `sampo3d-mesh`.
- The text benchmark's numbers meet question 8's pass mark on the 8 GB iPhone.

## Sources
- The research: [`../research/3d-memory-and-reuse.md`](../research/3d-memory-and-reuse.md) and [`../research/3d-reuse-candidates.csv`](../research/3d-reuse-candidates.csv); the device figures it took over from [`../research/ai-models.md`](../research/ai-models.md), U4.
- The plans: [`photo-to-3d.md`](photo-to-3d.md) (the floor checked by memory), [`ui-overhaul/phase-3.md`](ui-overhaul/phase-3.md) (the fix pass, step 2's device checks, rulings 10 and 11), [`perfkit.md`](perfkit.md) (the run format; PerfKit itself isn't built yet).
- The decisions: D-23, D-24, D-25, D-26, D-51 (still *Proposed*), D-52, D-54, D-55, D-56, D-61.
- The fix pass: Manager · forge-ios's answers of 2026-12-23 and [h3ckman/sampo-3d#69](https://github.com/h3ckman/sampo-3d/issues/69), [#63](https://github.com/h3ckman/sampo-3d/issues/63), [#64](https://github.com/h3ckman/sampo-3d/issues/64), [#75](https://github.com/h3ckman/sampo-3d/issues/75).
