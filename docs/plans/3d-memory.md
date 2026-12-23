# Plan: keeping big models within each device's memory, and what Sampo3D reuses ([h3ckman/forge#329](https://github.com/h3ckman/forge/issues/329))

**Status:** accepted (Alex, 2026-12-22); steps 2, 4, 5, 6 and 7 measured or built, and Sampo3D's part released in [0.8.0](https://github.com/h3ckman/sampo-3d/releases/tag/0.8.0) (2026-12-23); iOS's limit measured on a 12 GB iPhone; Sampo3D's fast preview released in [0.9.0](https://github.com/h3ckman/sampo-3d/releases/tag/0.9.0) (step 7b); next: an iPad's profile, then the app's steps after the switch-on · **Updated:** 2026-12-23

**Goal:** Sampo3D and the apps that use it open, show and make big models without being killed for memory on any device, and refuse or simplify what can't fit with a clear message instead of a crash. They read each device's limits the same way for 3D and for the on-device AI, and reuse maintained Rust libraries where those beat our own code.

The facts are in [`../research/3d-memory-and-reuse.md`](../research/3d-memory-and-reuse.md) (the research, by part: A1 to A5, B6 to B10) and its [candidates table](../research/3d-reuse-candidates.csv); this plan links them rather than repeating numbers. Judgments marked [j] are the plan's. sampo-3d paths are on its `origin/main` at `ef3fa82`, forge-ios paths at `3ee1fd1c`.

**No pick changes a decision.** Alex's overhaul ruling against an app-wide triangle limit (Phase 3's ruling 11) stands: the reader's 20 million triangles stays the ceiling. Two options that weren't picked would have changed one: a table of limits by device model (question 1, B), against D-51's "checked by memory, not by model name" (itself still *Proposed*), and glyphon in the renderer (question 7, B), against [D-56](../decisions/D-56-one-wgpu-viewport-renderer.md)'s native overlays.

## Alex's picks (2026-12-22)
In his words, in two notes on [h3ckman/forge#329](https://github.com/h3ckman/forge/issues/329) ([the first six and the entitlement](https://github.com/h3ckman/forge/issues/329#issuecomment-7979501963), [questions 2, 3 and 4](https://github.com/h3ckman/forge/issues/329#issuecomment-7979896951)). Each question below keeps its options for the record and ends with the pick.

| # | Question | Pick | Affects | Lands |
|---|---|---|---|---|
| 1 | One device map | **C: read at run time; measured device profiles, each dated with its iOS version, become test fixtures.** One `DeviceMemory` snapshot (RAM, `phys_footprint`, `os_proc_available_memory`, the GPU's limits) for the AI's `MemoryBudget` and the 3D side | Photo to 3D's floor, Quick Look, the open path, later Android | The module after the switch-on; the sample app's probe now |
| 2 | Quick Look's limits | **C, measured now:** the app's move to Sampo3D 0.7.0 makes the extensions log their memory; Alex runs the files in his device pass; the caps come from those numbers. Over a cap, a simplified preview through the budgeted read; a file that can't fit even simplified fails fast with "Too large to preview here. Open it in Thingforge." | Quick Look, the fix pass's pin PR | Logging and the measured caps now; run-time budgets after the switch-on |
| 3 | GPU memory | **Rewritten: wgpu's own convention, implemented for Metal in our fork.** `MemoryBudgetThresholds` for Metal (and Metal's memory counters) in [h3ckman/wgpu](https://github.com/h3ckman/wgpu), done the way DX12 and Vulkan do it; Sampo3D sets the thresholds and reads `Device::get_internal_counters`. No counter of Sampo3D's own. Upstreaming is Alex's call | Every Apple device; the same Sampo3D code on Vulkan and DX12 | The fork's work now; Sampo3D's use once Sampo3D can pin the fork |
| 4 | Big models | **B as a hybrid, in one dialog:** fits comfortably → opens; might not fit → Open simplified (default), Try full model, or Cancel; can't fit → Open simplified or Cancel, with why. Measured with Apple's numbers and wgpu's, no estimates of our own beyond the reader's measured bytes a triangle | The app's open path | After the switch-on |
| 5 | Mesh uploads | **A now; B later with quantized vertices; C only if STL arrives unindexed** | Later; the web | Guard: the fix release. Chunks: after the switch-on, if quantization is taken up |
| 6 | Simplifiers | **The measured trial; C dropped** | Photo to 3D, scans, previews | Measured: `decimate.rs` stays, no swap |
| 7 | Labels drawn by the renderer | **A:** each platform's UI, placed with Sampo3D's camera | Android, the web | Later, with the first label anchored to geometry |
| 8 | 3D text speed | **Measured, then D:** a fast preview for every generator (parts drawn separately while editing, the exact part on Save and Print), plus removing the duplicate check | Every generator's preview | Benchmark done; the preview mode in Sampo3D, its use in the app after the switch-on |
| 9 | The increased-memory-limit entitlement | **Take it:** "I love this, yes absolutely do this" | Photo to 3D's floor, big models on 8 GB and larger devices | After the switch-on (an app setting) |

## Given: what the fix pass builds
Manager · forge-ios's memory fix (Engineer · Memory fix, one Sampo3D release, likely 0.7.0) is building these in the fix pass (started 2026-12-22); this plan treats them as given:
- [h3ckman/sampo-3d#69](https://github.com/h3ckman/sampo-3d/issues/69): a budgeted or streaming read, **with the budget a parameter the caller passes** and no device numbers in Sampo3D; a lower cost per triangle for a full read.
- [h3ckman/sampo-3d#63](https://github.com/h3ckman/sampo-3d/issues/63): snapshots without supersampling, or in strips, as an option.
- [h3ckman/sampo-3d#64](https://github.com/h3ckman/sampo-3d/issues/64): uploads off the main actor.
- [h3ckman/sampo-3d#75](https://github.com/h3ckman/sampo-3d/issues/75): a mesh over `max_buffer_size` or `u32` indices fails with a specific error instead of panicking.

It doesn't build a device map, caps, warnings or levels of detail, Quick Look's real limits, GPU memory thresholds or counters, quantization or per-frame upload limits; those are this plan's. Its pin PR (the app's move to the release) is where the Quick Look extensions start logging their memory (question 2).

## Measured: iOS's limit on a 12 GB iPhone (2026-12-23)
Alex's iPhone 18 Pro (iPhone19,2; 12 GB, 12,188,975,104 B physical; iOS 27.2.1; GPU Apple A20 Pro), measured on 2026-12-23 by the sample app's memory probe ([h3ckman/sampo-3d#83](https://github.com/h3ckman/sampo-3d/pull/83), [h3ckman/sampo-3d#81](https://github.com/h3ckman/sampo-3d/issues/81)). The device profiles are in sampo-3d's [`spec/memory/devices/`](https://github.com/h3ckman/sampo-3d/tree/main/spec/memory/devices) ([h3ckman/sampo-3d#87](https://github.com/h3ckman/sampo-3d/pull/87)), checked by a test that each matches the schema; the table and the ruling are on [h3ckman/sampo-3d#78](https://github.com/h3ckman/sampo-3d/issues/78#issuecomment-7983803893).

| Run | Increased-memory-limit entitlement | Killed at | Launch estimate (`os_proc_available_memory` + footprint) | First memory warning |
|---|---|---|---|---|
| 1 | off | 3,514,749,144 B (3.51 GB) | 3,539,992,576 B (3.30 GiB), +0.72 % | 2,831,830,776 B |
| 2 | off | 3,514,880,216 B (3.51 GB) | 3,539,992,576 B, +0.71 % | 2,843,266,808 B |
| 3 | on | 6,402,726,144 B (6.40 GB) | 6,442,450,944 B (6.00 GiB), +0.62 % | 5,155,820,936 B |

In every run Metal's `recommendedMaxWorkingSetSize` was 8,589,950,976 B and `maxBufferLength` 6 GiB; wgpu reported `max_buffer_size` 4,294,967,295 B and `SHADER_F16` supported.

**What they show:**
1. **A 12 GB iPhone gives an app about 3.3 GiB,** about what was assumed for 8 GB phones: extra RAM doesn't reach the app without the entitlement.
2. **The entitlement nearly doubles it** (3.30 → 6.00 GiB), and it signed with Alex's free (personal) team, which Apple's documentation leaves open.
3. **The launch estimate is a sound cap:** it matched the limit within 0.75 % every time, and the two runs without the entitlement agree within 131 KB.
4. **The first memory warning came at about 80 %** of the limit.
5. **Metal's working-set figure is 2.4× the limit** without the entitlement and 1.3× with it, so wgpu's Metal thresholds, taken from it alone, would fire only after iOS has killed the app.

**Ruling (Alex, 2026-12-23):** "Yep do this." On iOS, Sampo3D's GPU memory cap is the smaller of Metal's `recommendedMaxWorkingSetSize` and the launch-time process limit, with 90 % (creation fails) and 96 % (device lost) applied to that. It lives in Sampo3D; the wgpu fork and its upstream PR stay Metal-only. On the Mac, which sets no per-app limit, the cap is Metal's figure. iPads are unmeasured until the probe runs on one. (The 96 % is Alex's earlier "Let's set the upper to 96 instead.")

## The memory core (questions 1 to 6, and 9)
### One shared shape for every budget
Questions 1 to 4 meet in one flow. Alex asked that the byte measuring be "clean and not convoluted", so every number in it is one the platform or wgpu reports, and the one figure of ours is a measured one:
1. **The host reads the device** (question 1): a `DeviceMemory` snapshot of Apple's own numbers, `phys_footprint` (what iOS judges the app by) and `os_proc_available_memory`.
2. **A feature states its need:** a measured peak (the language model's footprint, photo to 3D's peak) or, for 3D, the reader's measured bytes a triangle times the file's triangle count (from its header where the format states one, from its size otherwise).
3. **The host decides** (question 4's dialog), and passes Sampo3D a budget in bytes (the fix release's parameter).
4. **Sampo3D stays numberless:** it never asks the OS. It takes the budget, sets wgpu's `MemoryBudgetThresholds`, reads wgpu's counters (question 3), and fails with a specific error (questions 3 and 5).

That keeps the outside world behind one seam: tests fake `DeviceMemory` with measured device profiles, and Android and the web supply their own.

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
- **Pick: C** (Alex: "Let's do this one"). Run-time reading is the only source that stays right when iOS changes, and it's what `MemoryBudget` already does. One module serves the AI, photo to 3D (its floor "checked by memory" is the plan's intent; D-51 is still *Proposed*) and the 3D views.
- **How the fixtures stay current** (Alex asked how a table would update only when something changes): each measured device profile is a fixture named for its device and dated with its iOS version. The probe runs again on a new major iOS release and on each new device we get; a profile changes only when a run differs from it. Fixtures are never read at run time, so a stale one can fail a test but never mislead a device.
- **Lands:** the probe now (sample app); the module after the switch-on, since moving `MemoryBudget` touches the app.
- **Gaps:** whether `os_proc_available_memory` answers inside Quick Look extensions (question 2's logging shows it); no 8 GB iPad figures. The 12 GB iPhone is measured (*Measured*, above), and the launch estimate matched the kill point within 0.75 %.

### Question 2: Quick Look's limits
**Where we are:** the extensions use fixed caps set without a current limit: 100,000 triangles for thumbnails (about 31 MB) and 300,000 for previews (about 70 MB) (forge-ios `Packages/ModelViewer/Sources/ModelViewer/Preview/PreviewModel.swift:34,36`), pictures at 512 pixels (`ModelSnapshot.swift:24`). The only reported limits are 100–120 MB from 2019, and several thumbnail requests can run at once in one process (research A1).

| Option | What it is | Costs | Rules out |
|---|---|---|---|
| **A. Keep today's caps; change only on crash reports** | Nothing new | None now | Knowing whether a 1M-triangle preview would fit; crashes are the signal, and they reach us late |
| **B. Measure on iOS 27, then set new fixed caps** | The measurement below, then caps raised or lowered to fit | The measurement; caps stay fixed per device class | Using more on devices that allow it |
| **C. Measure once, then budget at run time** | The extension reads `DeviceMemory` at each request, passes the budgeted read (fix release) a budget of the smaller of today's cap and available minus a margin, and builds thumbnails one at a time | The measurement plus a few lines in the extensions in the pin PR; thumbnails queue rather than run together | — |

- **Interfaces:** the extensions pass Sampo3D's budgeted read (the fix release) a byte budget: until the switch-on, the measured cap for that extension; afterwards, the smaller of that cap and `os_proc_available_memory` minus a margin, from `DeviceMemory` (question 1). A file over the budget gets a simplified preview or thumbnail from the same read. When even the reduced model can't fit (the budgeted read fails), the preview shows "Too large to preview here. Open it in Thingforge." at once.
- **The measurement, now:** Manager · forge-ios's app update to Sampo3D 0.7.0 (the pin PR) makes both extensions log `phys_footprint` and `os_proc_available_memory` at each request and the peak footprint after it, and Alex runs the files during his device pass. On his devices, on iOS 27: a preview of a 300,000 and a 1,000,000-triangle binary STL and a large ASCII STL; thumbnails of 20 large files opened together in Files. Record peak footprint and any kill (the JetsamEvent report). **The caps come from those numbers [j]:** each extension's cap is 70% of the smallest limit measured (footprint plus available at its first request), so 20 thumbnails at once still fit.
- **What could go wrong:** iOS kills the extension below what `os_proc_available_memory` reported, or the function returns nothing there. **How we'd find out:** the measurement; if it does, option B's fixed caps are the fallback.
- **Pick: C, with the measurement now** (Alex: "Agreed"; he'd rather measure up front than guess, and a simplified preview beats a refused one: "Limiting the preview could really suck"). Building one thumbnail at a time bounds the concurrent case without knowing how many requests iOS sends.
- **Lands:** the logging in the pin PR, and the measured caps with the simplified preview and the fail-fast message as soon as Alex's numbers are in (Manager · forge-ios places them in the fix pass). The run-time budgets wait for the switch-on, with question 1's `DeviceMemory` ([Manager · forge-ios's comment](https://github.com/h3ckman/forge/pull/343#issuecomment-7976281798)).
- **Gaps:** what iOS 27 actually allows each extension; whether thumbnail requests share one process on every iOS version.

### Question 3: GPU memory
**Where we are:** wgpu 31 ignores memory hints on Metal and can't detect running out of memory there; Sampo3D's hint and error scope do little on iOS (`context.rs:94`, `:167-185`; research A5). On iOS the process limit counts Metal buffers, and jetsam usually comes first (research A1, A4).

**What wgpu already has** (read at Sampo3D's pinned wgpu, `5df0d2d`, 2026-12-22):
- **The convention:** `MemoryBudgetThresholds` (`wgpu-types/src/instance.rs:358`), set in the instance descriptor: `for_resource_creation`, a percent of "the memory budget reported by native APIs" past which creating a buffer or texture returns an out-of-memory error, and `for_device_loss`, past which the device is lost. Each backend checks it in `check_if_oom`: DX12 compares the OS's current usage with its budget (`wgpu-hal/src/dx12/device.rs:2774`), Vulkan does the same through its memory-budget extension (`vulkan/device.rs:3208`), and Metal's is a stub returning `Ok(())` with "TODO: see [gfx-rs/wgpu#7460](https://github.com/gfx-rs/wgpu/issues/7460)" (`metal/device.rs:2374-2377`). Metal's two numbers, `recommendedMaxWorkingSetSize` and `currentAllocatedSize`, are the ones open-source Mac engines also budget by; on a Mac the working set is the real cap, on an iPhone it isn't (*Measured*, above), and what they mean is in [`../research/apple-silicon-ml.md`](../research/apple-silicon-ml.md#memory).
- **Its own counts:** `Device::get_internal_counters` (`wgpu/src/api/device.rs:805`) reports `HalCounters`, including `buffer_memory` and `texture_memory` (`wgpu-types/src/counters.rs:127,129`). Two limits: they exist only with wgpu's `counters` build feature, which its manifest calls counting "for debugging purposes" and which otherwise returns 0 (`wgpu/Cargo.toml:152-155`); and **the Metal backend counts objects, not bytes**: it keeps `buffers` current (`metal/device.rs:537`) but never `buffer_memory` or `texture_memory`, while Vulkan's are at `vulkan/device.rs:1156`, `:1174`, `:1318`. So on Apple the memory counters read 0 even with the feature on.

| Option | What it is | Costs | Rules out |
|---|---|---|---|
| **A. Read Metal's figures in Sampo3D** | `recommendedMaxWorkingSetSize` and `currentAllocatedSize` through wgpu's HAL access | A Metal-only path in Sampo3D | Android and the web get nothing |
| **B. Wait for gfx-rs/wgpu#7460** | Use it when wgpu ships it | Nothing now | Any GPU signal on Apple until then |
| **C. A byte counter of Sampo3D's own** | Sum what Sampo3D allocates | A second count beside wgpu's | — |
| **D. wgpu's convention, implemented for Metal in our fork** | In [h3ckman/wgpu](https://github.com/h3ckman/wgpu): Metal's `check_if_oom` honoring `MemoryBudgetThresholds`, and Metal's `buffer_memory` and `texture_memory` counters, the way DX12 and Vulkan do it; Sampo3D pins the fork, sets the thresholds and reads the counters | A fork to keep in step with wgpu's releases until upstream takes it; the `counters` feature's cost in release builds, to measure | — |

- **Interfaces (D):**
  - **In the fork:** Metal's `check_if_oom` compares the device's `currentAllocatedSize` with `recommendedMaxWorkingSetSize` times the threshold, as gfx-rs/wgpu#7460 describes for Metal; Metal's buffer and texture creation and destruction add to and subtract from the counters by the resource's allocated size, as Vulkan's do. No new public API: the thresholds and counters are wgpu's.
  - **In Sampo3D:** the render context sets `MemoryBudgetThresholds` when it creates the instance and reports `buffer_memory` and `texture_memory` from `get_internal_counters` (read-only, in Rust, the FFI and Swift). An out-of-memory error from a creation reaches the caller through the existing error scope (`context.rs:167`) as `Error::OutOfMemory`. Sampo3D keeps no counter of its own.
  - **In the host:** the app's side stays Apple's numbers (question 1); wgpu's errors and counters cover the GPU side.
- **What could go wrong:** on an iPhone, `recommendedMaxWorkingSetSize` may sit above the process limit, so the GPU threshold never fires before iOS kills the app; the process side is then the host's alone, as before. **How we'd find out:** question 1's probe logs `recommendedMaxWorkingSetSize` beside the process limit on each device. Also: the `counters` feature may cost frame time; **how we'd find out:** the Renderer Benchmark screen's orbit timing with the feature on and off, before Sampo3D turns it on in release builds.
- **Pick: D** (Alex: "I would rather have it now, and ensure we follow the same query convention wgpu uses, follows their rules, etc."). Sampo3D's own counter (C) is dropped. An upstream PR follows wgpu's contribution rules (no fully agentic PRs: the contributor vouches for every change and writes the description, and agent use is disclosed), so whether and when to send one is Alex's call.
- **Lands:** the fork's work now, tracked on [h3ckman/sampo-3d#78](https://github.com/h3ckman/sampo-3d/issues/78), in two changes: the thresholds, and Metal's `buffer_memory` and `texture_memory` counters as a change of its own. Sampo3D's thresholds land in the first Sampo3D release that can pin the fork, after the fix release; **reading wgpu's counters depends on the counter change** and waits for it.
- **Measured (2026-12-23):** on the 12 GB iPhone, `recommendedMaxWorkingSetSize` sits well above the process limit, the case "what could go wrong" names, so the cap on iOS also takes the process limit (*Measured*, above, and its ruling).
- **Gaps:** iPad values of `recommendedMaxWorkingSetSize`; whether `currentAllocatedSize` counts every allocation wgpu makes on that device; the `counters` feature's run-time cost.

### Question 4: big models (caps)
**Where we are:** the parser refuses past 20M triangles (`sampo3d-formats/src/lib.rs:153`, `:364`; `ReadOptions.maximum_triangles` is public, `:138`); Quick Look has its fixed caps (question 2); Phase 3's ruling 11 rejected an app-wide triangle limit because it would refuse files that open today. Shipping apps warn (slicers at 1M triangles), cap by device class (Autodesk), or simplify automatically (Onshape, Object Capture); none we found caps from RAM (research A3).

| Option | What it is | Costs | Rules out |
|---|---|---|---|
| **A. Fixed triangle caps** | Per device class or one number | Small | Big models on big devices; refuses what would fit (ruling 11) |
| **B. Budgets in bytes from the device** | The host estimates a read's peak from its triangle count (or, where the format states none, its file size) and the reader's measured cost; full read if it fits; the budgeted read if only a reduced model fits, labeled; refused with what it needs if neither | The estimate per reader (from the fix release's measurements); one label and one message | — |
| **C. B, plus caps people can change** | A setting to raise the budget | A setting, its help text, and a test path per value | The guarantee that the app never opens itself into a crash |
| **D. B, plus automatic levels of detail** | Several detail levels kept and swapped by size on screen (Onshape) | Large: building and holding levels, swapping without popping | — |

- **The pick: B as a hybrid, in one dialog** (Alex: "Yes i like this. Just make sure the byte measuring we do is clean and not convoluted. Follow best practices if there are any."). Three cases, decided from two of Apple's numbers and one measured figure, nothing else:
  - **The need:** the reader's measured bytes a triangle (from the fix release's peak measurements, per format and options) times the file's triangle count, from its header where the format states one (binary STL, 3MF), from its size otherwise (ASCII STL, OBJ, with the measured bytes a file byte).
  - **Fits comfortably** when the need plus `MemoryBudget`'s headroom (300 MB today) is at most `os_proc_available_memory`: it opens, with no dialog.
  - **Might not fit** when it doesn't fit comfortably but is at most the whole process limit (`os_proc_available_memory` plus `phys_footprint`): the dialog offers **Open simplified** (the default), **Try full model** or **Cancel**. Try full model passes the budgeted read a budget of `os_proc_available_memory` at that moment; if the read passes it, or wgpu returns out of memory (question 3), the read stops cleanly, frees what it built, and the same dialog offers Open simplified.
  - **Can't fit** when the need is over the whole process limit, or the file is over the reader's 20 million triangles: **Open simplified** or **Cancel**, with why ("needs about 4.1 GB; this iPhone allows 3.3 GB", in one wording for iPhone and iPad, D-25).
  - A model opened simplified says so on its page, and actions that need the full mesh (slicing, editing, export) say it isn't loaded.
- **Interfaces:** the host consumes `DeviceMemory` (question 1) and the reader's `measuredBytesPerTriangle(format:options:)` (and bytes a file byte where there's no count), and produces `OpenFit`: `.comfortable`, `.mightNotFit(need:limit:)` or `.cannotFit(need:limit:)`. Sampo3D consumes a byte budget and produces a mesh or `BudgetExceeded`; no device numbers enter it. Desktop uses physical RAM in place of the process limit [j], since no per-app limit was found there; the web uses question 1's fixed budget.
- **What could go wrong:** the measured bytes a triangle is low for some file, and a "comfortable" open is still killed. **How we'd find out:** the fix release's peak measurements at 100,000, 300,000 and 1,000,000 triangles set the figure; a test opens a model at the comfortable edge on the 4 GB iPhone (Phase 3's device check of a 3–4 million triangle model), and Try full model is tested by opening one past the edge.
- **Why not the others:** a fixed cap (A) refuses what would fit, against ruling 11; a setting (C) only lets people choose a crash; levels of detail (D) suit scenes of many parts, not one printable model. The slicer's own warning at large plates stays SlicerKit's (D-26).
- **Lands:** after the switch-on, with question 1's `DeviceMemory`; until then the open path keeps today's behavior, with no new refusals (the pin PR, Manager · forge-ios's choice).
- **Gaps:** the reader's bytes a triangle after the fix release; whether the budgeted read accepts a file over the 20M ceiling for a simplified view; whether a simplified model may be saved or printed (proposed: never; it's for viewing).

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
- **Pick: A now; B later, with quantized vertices; C only if meshes arrive unindexed** (Alex: "Agreed here"). If the fix release hands the layer indexed meshes, the guard turns a crash into an error at sizes the parser almost never lets through, so chunking buys little as a size fix. If STL still arrives unindexed, the guard would refuse ordinary 7-million-triangle files on the web; then C (split by buffer size) comes first, before the web build, and B replaces it later. Its real value is memory: 16-bit chunk indices and 12-byte quantized vertices (research A4) change the same upload format and are worth doing together, once, after the switch-on and only if quantization is taken up. C would be a second upload path for a case that barely happens.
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
- **Pick: the measured trial; C is dropped** (Alex: "I agree with this"; asked why C would ever make sense, the answer was that it doesn't). B if the port meets the pass mark, otherwise A, and the loser is removed. The reader's clustering stays as a different job (reducing while reading, where no whole mesh exists). Not D: a C++ build for a pure-Rust library.
- **Lands:** the benchmark after #74 merges; a swap, if any, after the switch-on.
- **Result (2026-12-23, [h3ckman/sampo-3d#79](https://github.com/h3ckman/sampo-3d/issues/79)):** `decimate.rs` stays, and the port isn't added. The port was 6.5–23× faster and small enough, but its error was higher in 8 of 9 cases and 5 of its 9 results kept non-manifold edges that repair couldn't fix. One finding for question 4: `decimate.rs` needs at least 2.6–2.8 GB more memory and 15–50 s on an M3 Max for a 5.2M-triangle mesh, so a phone's "Open simplified" uses the reader's reduce-while-reading, never simplifying after a full load.
- **Gaps:** whether its quality holds on scans with holes.

### Question 9: the increased-memory-limit entitlement
**Where we are:** the app doesn't ask for `com.apple.developer.kernel.increased-memory-limit`; the language model fits without it (forge-ios `docs/features/ai.md:26`). Apple says it's "only available on some device models"; measured, it raises an 8 GB iPhone's limit from about 3.3 GiB to about 6 GiB, and a 16 GB iPad's from about 5 GiB to about 16 GiB (research A1).

- **Pick: take it** (Alex: "I love this, yes absolutely do this").
- **Interfaces:** none new. `DeviceMemory` derives the process limit from `os_proc_available_memory` plus `phys_footprint` (question 1), so a granted entitlement shows up in the number without code knowing about it; question 4's dialog and photo to 3D's floor then see the larger limit.
- **What could go wrong:** a device that isn't granted it behaves as today, and Quick Look extensions may not get it at all. **How we'd find out:** question 1's probe, run in a build with the entitlement, on each device; question 2's logging in the extensions.
- **Lands:** after the switch-on, as an app setting in forge-ios (the entitlement on the app target, and the capability on its App ID, which is Alex's to turn on).
- **Measured (2026-12-23):** on Alex's 12 GB iPhone it raised the limit from 3.30 to 6.00 GiB, and a build with it signed with his free (personal) team, so no paid membership is needed to use it in development (*Measured*, above).
- **Gaps:** whether it applies to app extensions; which other device models grant it.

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
- **Pick: A** (Alex: "Agree, this one"). It keeps D-56 as decided, costs no download size, gives accessibility on each platform for free, and its one interface works for Android and the web when they come. B's duplicate HarfRust and its size in three binaries are real costs for no measured gain: no 2D text slowness was found (research B6). Revisit B only when a screen needs more labels than host views can carry, or labels that must track geometry within the frame; by then glyphon should be on a released wgpu 31 and cosmic-text on a current HarfRust.
- **Lands:** later, with the first label that's anchored to geometry (measurements on the plate, or Android). Nothing changes in the fix pass.
- **Gaps:** no measurement of how many SwiftUI labels an orbit carries at 60 or 120 Hz; glyphon's and cosmic-text's compiled size.

### Question 8: 3D text speed
**Where we are:** the Generators' text preview waits 150 ms after a keystroke, then runs `Generators.check` and `Generators.build` (forge-ios `App/Sources/Create/Generators/GeneratorEditorModel.swift:36` and `:165-193`). That lays out the text twice (sampo-3d `Sources/Sampo3DGeometry/Generators.swift:96`), parses the font face for each layout (sampo-3d `rust/crates/sampo3d-text/src/fonts.rs:82`), flattens the outlines, unions the glyphs and extrudes them through single-threaded Manifold. Fonts are cached (`sampo3d-catalog/src/font_table.rs:9-11`); glyph outlines aren't. Nothing has been timed.

**The measurement, first** (no option is worth choosing before it):
- **Where, repeatably:** a criterion benchmark committed in sampo-3d (new files, so it doesn't touch the fix pass), on fixed inputs committed beside it (the strings and the bundled fonts' SHA-256s), run by one command, writing PerfKit's run format ([D-54](../decisions/D-54-benchmarks-on-existing-tools.md), [`perfkit.md`](perfkit.md)); then the same spans on devices through `tracing`, once the app may change (after the switch-on).
- **What:** for the Keychain and Name Plate generators, per keystroke: the check and the build separately; inside the build, layout and shaping, outline flattening, the glyph union and the extrusion. Strings of 5, 20 and 40 characters, in a Latin font and one with joining forms (an Arabic bundled font, if one is bundled; otherwise the joining-script case waits); typing one character at the end of each.
- **Devices:** an M-series Mac for the benchmark; then Alex's 8 GB iPhone (the D-26 floor) and a 4 GB iPhone if one is reachable.
- **Pass mark (Alex, 2026-12-23: "Do this"):** the preview updates within 300 ms of the last keystroke, at the 95th percentile for 20 characters on the 8 GB iPhone, in both fonts the benchmark covers (Fredoka, and Pacifico for script); under that, no work is needed.
  - **It's the total you feel, not the work alone:** with today's 150 ms wait, the work has 150 ms. The app may shorten the wait and give the work more time, as long as the total holds.
  - **The old preview stays on screen until the new one is ready,** so a late update never flashes blank. The editor does this today: it replaces its preview only when a build finishes (forge-ios `GeneratorEditorModel.swift:197-200`), and the adoption keeps it.
  - **The first mark was 100 ms of work after the wait,** about 250 ms in all, picked as a judgment. It moved because the letters appear in the text field at once either way: only the 3D view trails, and a preview that follows typing needs less than something dragged with a finger.

**The candidates, in order of what the code suggests, for after the numbers:**

| Option | What | Cost | Risk |
|---|---|---|---|
| **A. Remove repeated work** | The check reuses the build's layout instead of laying out again; the parsed face is cached per font with the font table | Small, in sampo-3d and one call site in forge-ios | None to the output: the same layout, done once |
| **B. Cache glyph outlines and their extrusions** | Keyed by font SHA-256, glyph id, size and the generator's settings that change a glyph's solid; a keystroke then extrudes only new glyphs, and the union joins cached solids | Medium; memory for the cache (bounded by count) | Joining forms and kerning change neighbors' shapes, so the key must be the shaped glyph, not the character |
| **C. Union only what touches** | Glyphs that don't overlap are combined without a boolean; only overlapping ones (script fonts, tight tracking) go through Manifold | Medium, in the text generator | A missed overlap gives a non-manifold part; the conformance vectors catch it (D-61) |
| **D. A fast preview for every generator** (added after the measurement) | While editing, a generator returns its parts (each letter's extrusion, the plate) as separate meshes, drawn overlapping without the 3D booleans that join them; the exact part is built only on Save, Print and export, and the check still runs on every keystroke | Medium: one preview mode in the generator interface, implemented first by Keychain and Name Plate | What's on screen while typing isn't byte-for-byte the saved part, though it looks the same |

- **The measurement's result (2026-12-23, [h3ckman/sampo-3d#80](https://github.com/h3ckman/sampo-3d/issues/80)):** the first pass mark was missed already on an M3 Max. A 20-character keystroke takes about 208 ms (Keychain) and 125 ms (Name Plate) at the 95th percentile, check plus build. Layout and shaping are under 0.1 ms, so A as written saves almost nothing. For Keychain the time is extrusion with its 3D union (99 ms), the plate that follows the letters (49 ms), and a whole check that `Registry::build` runs again (about 20 ms).
- **Interfaces (D):** a preview mode in the generator interface that any generator can implement; one that doesn't falls back to the exact build, and says so in the API. The exact build stays the only path to a saved or printed part, so the conformance vectors are untouched. Tracked in [h3ckman/sampo-3d#84](https://github.com/h3ckman/sampo-3d/issues/84).
- **Pick: D, with the duplicate check removed** (Alex, 2026-12-23: "I'm good with this. Make sure if other Generators have to do this too it's abstract / universal enough to adopt"). The earlier pick was "measure first, then A" ("Agreed, but be sure to do this work in repeatable ways"); the numbers moved it to D. B and C stay unpicked. Moving to HarfRust ([h3ckman/sampo-3d#49](https://github.com/h3ckman/sampo-3d/issues/49)) is separate and doesn't wait on this.
- **Lands:** the benchmark is done; the preview mode is in Sampo3D ([h3ckman/sampo-3d#98](https://github.com/h3ckman/sampo-3d/pull/98), released in [0.9.0](https://github.com/h3ckman/sampo-3d/releases/tag/0.9.0)); the app's use of it after the switch-on.
- **The preview, measured (2026-12-23, M3 Max, 20 characters, 95th percentile, check plus preview):** Keychain 78.6 ms in Fredoka and 141.8 ms in Pacifico; Name Plate 29.2 ms and 54.8 ms, all within the 150 ms the work has. Keychain in Pacifico at its 24-character maximum takes 178.9 ms; the iPhone timing at adoption decides whether that needs work.
- **Every core (2026-12-23, [h3ckman/sampo-3d#93](https://github.com/h3ckman/sampo-3d/pull/93)):** Manifold now runs on every core on native targets (manifold-rust's `parallel`; one core on the web). Measured first on an M3 Max: a keystroke's build is 9–31 % faster (Keychain, 24 characters: 213 to 148 ms), big booleans take half the time, output is byte-for-byte the same, and a cancel never waits longer. It doesn't reach the pass mark on its own, so D still stands. Alex: "Let's do this".
- **The preview's design (2026-12-23, [the note on h3ckman/sampo-3d#84](https://github.com/h3ckman/sampo-3d/issues/84#issuecomment-8004604247), [reviewed](https://github.com/h3ckman/sampo-3d/issues/84#issuecomment-8004703163)):** a `preview` step on the generator interface. By default it returns the exact build, marked as exact; Keychain and Name Plate return their pieces unjoined. One call checks once. Its estimate on an M3 Max, 20 characters: Keychain about 76 ms of work in Fredoka and about 138 ms in Pacifico, both within the 150 ms the work now has.
- **Gaps:** whether a joining-script font is bundled for the benchmark (D-61's bundled list).

## Steps, in order
Each step becomes an issue as it starts. "Now" means before the switch-on, in new files, the fork, or the fix pass's own PRs, away from the frozen app.

| # | Step | Repo | Needs | When | State |
|---|---|---|---|---|---|
| 1 | Alex picks per question | forge | This plan | now | done: [his notes of 2026-12-22](https://github.com/h3ckman/forge/issues/329#issuecomment-7979896951) |
| 2 | Metal's `MemoryBudgetThresholds` in the fork, the way DX12 and Vulkan do it; then Metal's `buffer_memory` and `texture_memory` counters, as a change of its own (question 3), [h3ckman/sampo-3d#78](https://github.com/h3ckman/sampo-3d/issues/78) | h3ckman/wgpu | Nothing | now | built and reviewed: two commits on a branch from upstream trunk, and a backport onto Sampo3D's pin; the upstream PR is Alex's |
| 3 | Quick Look logs its memory in the pin PR; Alex runs the files in his device pass; the measured caps, the simplified preview and "Too large to preview here. Open it in Thingforge." follow (question 2) | forge-ios | The fix release | now, in the fix pass | agreed with Manager · forge-ios, in the app's update to 0.7.0 |
| 4 | The device probe in sampo-3d's sample app: questions 1, 3, 5 and 9's measurement, as PerfKit run files and dated device profiles, [h3ckman/sampo-3d#81](https://github.com/h3ckman/sampo-3d/issues/81) | sampo-3d | Alex's devices | now | run on Alex's iPhone 2026-12-23 (*Measured*, above), profiles merged in [h3ckman/sampo-3d#87](https://github.com/h3ckman/sampo-3d/pull/87); his M-series iPad next, [h3ckman/sampo-3d#88](https://github.com/h3ckman/sampo-3d/issues/88) |
| 5 | The text benchmark, committed with fixed inputs (question 8), [h3ckman/sampo-3d#80](https://github.com/h3ckman/sampo-3d/issues/80) | sampo-3d | Nothing | now | measured; the corrected rerun waits for a quiet Mac |
| 6 | Sampo3D sets wgpu's thresholds (Alex: 90 for creation, 96 for device loss), on iOS against the smaller of Metal's working-set figure and the launch-time process limit (the 2026-12-23 ruling), and reads its counters (question 3) | sampo-3d | Step 2; the fix release | after the fix release | done: [h3ckman/sampo-3d#90](https://github.com/h3ckman/sampo-3d/pull/90), in Sampo3D 0.8.0, pinning the fork's tag `thingforge-31.0.1-memory.1`. The host passes the process limit (`RenderContext.configureShared(processMemoryLimit:)`, step 8); the counters are a build feature, off in release builds until Alex decides |
| 7 | The simplifier trial (question 6), [h3ckman/sampo-3d#79](https://github.com/h3ckman/sampo-3d/issues/79) | sampo-3d | [h3ckman/sampo-3d#74](https://github.com/h3ckman/sampo-3d/pull/74) merged | after #74 | measured: `decimate.rs` stays |
| 7b | The fast preview for every generator, and the duplicate check removed (question 8's pick D), [h3ckman/sampo-3d#84](https://github.com/h3ckman/sampo-3d/issues/84) | sampo-3d | Step 5 | Sampo3D's part any time; the app's after the switch-on | Sampo3D's part merged 2026-12-23 in [h3ckman/sampo-3d#98](https://github.com/h3ckman/sampo-3d/pull/98), within the pass mark on the Mac; the app's adoption waits for the switch-on |
| 8 | `DeviceMemory` shared by the AI and 3D (question 1), which also hands Sampo3D the process limit at launch; Quick Look's run-time budgets (question 2); the big-model dialog (question 4); the entitlement (question 9); the text fixes (question 8); the simplifier swap, if any (question 6) | forge-ios, sampo-3d | Steps 3 to 7 | after the switch-on | not started |
| 9 | Chunked 16-bit uploads with quantized vertices (question 5), if quantization is taken up; host labels anchored to geometry (question 7) | sampo-3d | A screen that needs them | later | not started |

An upstream PR of step 2's work to gfx-rs/wgpu is Alex's call, under wgpu's contribution rules (question 3).

## How we'll know it's done
- Each pick has an issue, linked from this table.
- On Apple devices, creating a buffer past the set threshold returns wgpu's out-of-memory error, and `get_internal_counters` reports buffer and texture bytes, in the fork's tests and on the devices.
- The device probe's dated profiles are committed, and `DeviceMemory`'s tests use them as fixtures.
- The Quick Look extensions' caps come from Alex's logged numbers; a file over a cap previews simplified, and one that can't fit shows the fail-fast message, never a blank or a kill.
- On Alex's 8 GB iPhone and a 4 GB iPhone, each of question 4's three cases is shown by a test file, Try full model stops cleanly on the large one, and nothing is killed.
- The simplifier trial's report names one simplifier, and only that one is in `sampo3d-mesh`.
- The text benchmark runs from one command on its committed inputs, and its numbers meet question 8's pass mark on the 8 GB iPhone: the preview within 300 ms of the last keystroke, with the old one kept on screen until then.

## Sources
- The research: [`../research/3d-memory-and-reuse.md`](../research/3d-memory-and-reuse.md) and [`../research/3d-reuse-candidates.csv`](../research/3d-reuse-candidates.csv); the device figures it took over from [`../research/ai-models.md`](../research/ai-models.md), U4.
- The plans: [`photo-to-3d.md`](photo-to-3d.md) (the floor checked by memory), [`ui-overhaul/phase-3.md`](ui-overhaul/phase-3.md) (the fix pass, step 2's device checks, rulings 10 and 11), [`perfkit.md`](perfkit.md) (the run format; PerfKit itself isn't built yet).
- The decisions: D-23, D-24, D-25, D-26, D-51 (still *Proposed*), D-52, D-54, D-55, D-56, D-61.
- Alex's picks: [h3ckman/forge#329](https://github.com/h3ckman/forge/issues/329#issuecomment-7979501963) and [its second note](https://github.com/h3ckman/forge/issues/329#issuecomment-7979896951), 2026-12-22.
- wgpu at Sampo3D's pin, `5df0d2d`: `wgpu-types/src/instance.rs`, `wgpu-types/src/counters.rs`, `wgpu-hal/src/{metal,dx12,vulkan}/device.rs`, `wgpu/Cargo.toml`; [gfx-rs/wgpu#7460](https://github.com/gfx-rs/wgpu/issues/7460).
- The fix pass: Manager · forge-ios's answers of 2026-12-22 and [h3ckman/sampo-3d#69](https://github.com/h3ckman/sampo-3d/issues/69), [#63](https://github.com/h3ckman/sampo-3d/issues/63), [#64](https://github.com/h3ckman/sampo-3d/issues/64), [#75](https://github.com/h3ckman/sampo-3d/issues/75).
