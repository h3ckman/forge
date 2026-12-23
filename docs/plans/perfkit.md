# Plan: PerfKit, tracing and benchmarks for any app ([h3ckman/forge#31](https://github.com/h3ckman/forge/issues/31))

**Status:** proposed (not started) · **Updated:** 2026-12-23 · Decision: [D-54](../decisions/D-54-benchmarks-on-existing-tools.md) · Replaces: [benchmarks.md](done/benchmarks.md)

**Goal:** any of Alex's apps can do three things with one small library:
- name its work once and see it in Instruments, in Perfetto and on its own screens;
- run the same benchmarks in tests, on the command line and on a phone;
- judge the results against budgets (product limits) and against baselines (what this exact hardware did last time).

Forge's developer mode and the sample apps are the first users. A new app gets all of it without anything from Forge.

## Repos
| Repo | Holds |
|---|---|
| **PerfKit** (new, MPL-2.0; name decided by Alex 2026-12-11) | Swift: `PerfTrace` (facade and backends), `PerfBench` (harness), `PerfBenchXCTest` (the test runner), `PerfBenchUI` (overlay, trace recording, benchmark list); Rust: `perfkit-trace`; later Kotlin `perfkit-android`; `schemas/run.schema.json`. No 3D, slicing or Forge |
| **forge-corpus** (new, data) | generated meshes and G-code, their generators and `manifest.json` (Part 4) |
| **forge** `spec/` | `trace-names.md`: every span name and field the libraries use |
| sampo-3d, SlicerKit, forge-ios | their own spans, suites, budgets and `benchmarks/baselines/` |

**sampo-3d's scope** (named ViewportKit until 2026-12-19): D-55 defines it as "shows anything 3D": readers, the renderer, the camera and the G-code view all feed or draw a viewport. If the readers are ever used without one, they move to a package of their own.

**Tracing isn't re-exported by sampo-3d.** Every library emits spans through the facade, and the app picks the backends, the way swift-log works.

## Part 1: Trace
**The vocabulary** (the shape of `OSSignposter`, Perfetto track events and Rust `tracing`):
- **span:** an interval, with a static name, a subsystem, typed fields, a thread and a parent.
- **event:** an instant.
- **counter:** a value over time.
- **Names:** `area.stage`, lowercase and dotted (`load.read`, `render.frame`, `slice.infill`, `gcode.parse`).
- **Fields:** snake_case, with units in the name (`bytes`, `triangles`, `gpu_ns`).
- **The registry:** names and fields are listed in forge `spec/trace-names.md`. Each library has a test that checks the names it emits against the registry.
- **One clock** across languages: monotonic nanoseconds (`mach_continuous_time` on Apple, `CLOCK_MONOTONIC` on Android).

**Swift `PerfTrace`:** no dependencies, `Sendable`, builds on Linux (the parts that need `os` are guarded by `canImport(os)`).
```swift
let trace = Tracer(subsystem: "org.sampo3d", category: "load")       // like OSSignposter(subsystem:category:)
let mesh = try await trace.interval("load.read", ["bytes": .int(size)]) { try read(url) }
let span = trace.beginInterval("load.meshes"); defer { span.end(["triangles": .int(n)]) }
trace.emitEvent("render.hitch", ["ms": .double(34)])
trace.counter("memory.footprint", .int(footprint))
```
- **Values:** `TraceValue` is `.int(Int64)`, `.double`, `.bool` or `.string`. Fields are taken by autoclosure and built only when a backend is on.
- **Cost:**
  - Off: one relaxed atomic load and a branch; budget 5 ns a span.
  - On, with the recorder: about 100 ns a span.
  - PerfKit's own benchmarks check both.
- **Parents:** a task-local current span carries the parent across `await`. Detached tasks pass a `TraceContext` explicitly.
- **Backends** (`TraceSink`), installed by the app with `PerfTrace.install([...])`:

| Sink | Platforms | What it does |
|---|---|---|
| `SignpostSink` | Apple | spans become signpost intervals. The format string is fixed (`%{public}s`), and the fields are encoded into it only when `OSSignposter.isEnabled`, which is true while Instruments, `xctrace` or `XCTOSSignpostMetric` is recording |
| `RecorderSink` | all | per-thread ring buffers of fixed 64-byte records (default 64k records, about 4 MB in all), merged by time when read. Nothing locks on the hot path. When full, the oldest records drop and a dropped-records counter rises |
| `ChromeTraceWriter` | all | turns recorder contents into Chrome trace-event JSON, which opens at ui.perfetto.dev. One viewer for Apple and Android files |
| `LogSink` | all | spans longer than a threshold, and every event, become `Logger` lines (developer mode) |
| `ATraceSink` | Android | `androidx.tracing` sections (in Kotlin) |

**Rust `perfkit-trace`:** the Rust libraries depend only on `tracing` (`#[instrument(skip_all, fields(...))]`, `info_span!`). `perfkit-trace` provides `tracing_subscriber` layers:
- `SignpostLayer` (Apple): a small C shim (`cc` crate) around the `os_signpost_interval_begin`/`end` macros. The span id becomes the `os_signpost_id_t`.
- `ATraceLayer` (Android): `ATrace_beginAsyncSection`/`endAsyncSection` (API 29+) through `ndk-sys`. Thread-bound spans use the cheaper sync sections.
- `HostLayer`: hands each span to a C callback, `void (*)(const pk_record *)`, using the recorder's 64-byte record layout. Swift and Kotlin register it, so their recorder holds Rust and Swift work on one timeline.
- `ChromeLayer`: writes Chrome-trace files for criterion and command-line runs on hosts.
- **One dispatcher per Rust binary:**
  - forge-ios links one combined Rust library (D-55 point 3), so it has one global subscriber.
  - A package that ships its own binary exports `<prefix>_trace_install(flags, callback)`, generated by `perfkit_trace::export_install!(vkf)`. Its Swift module registers that installer with `PerfTrace`, which calls it on `install`.
- **Granularity:** spans go per stage, file, frame or layer, never per triangle or move. Hot loops put counts in fields.

**C++ engines:** SlicerKit's `sk_engine.h` gains an optional host `trace` callback (`begin(name, id)`, `end(id, fields)`). That's an ABI minor version, with the schemas, conformance kit and `engines.md` updated as SlicerKit requires. The Orca and Prusa shims mark their stages through it. The native engine uses `tracing`.

## Part 2: Bench
**Definition** (the shape of package-benchmark, the nearest Swift API):
```swift
BenchmarkSuite("viewport.load", tags: [.load]) {
  for file in Corpus.meshes(families: [.scan, .cad], sizes: ...(.xl)) {
    Benchmark("open-to-first-frame", version: 2, parameters: ["file": file.id], kind: .pipeline,
              metrics: [.wallClock, .stages("load.*"), .memoryPeak, .mainThreadStall],
              budgets: [.simulator: [.wallClock: .seconds(1)], .current: [.wallClock: .ms(400)]]) { ctx in
      let scene = ModelScene(stage: .plate235)                 // setup: not timed
      try await ctx.measure { try await openAndDraw(file.url, in: scene) }
    }
  }
}
```
- **Id:** `suite/name[parameters]`, stable across runs and runners.
- **`version`:** bump it when the work changes. Older baselines retire instead of misleading.
- **Suites carry tags,** and runners select by tag or by tier:
  - `smoke`: under 2 minutes, every PR;
  - `standard`: about 10 minutes, device runs;
  - `full`: sweeps and soaks.

**Kinds:** each sets its default policy and metrics.

| Kind | Example | Iterations | Main metrics |
|---|---|---|---|
| `micro` | parse 1 MB of G-code | time-boxed (1 s) | wall, CPU, allocations (on hosts) |
| `pipeline` | open, then first frame; slice, then G-code | 5–15 | wall, stages, peak memory, main-thread stall |
| `interaction` | a scripted 10 s orbit; scrubbing 300 layers | 3 runs | frame time p50/p95/p99, hitches (over 1.5× vsync), GPU time |
| `sweep` | load at 10k to 5M triangles | each point | per point, plus the fitted exponent of time against size (flags O(n²)) |
| `soak` | open and close a 5M model 50 times | one long run | peak and leaked footprint, thermal drift |
| `launch` | cold and warm app start | 5 | `XCTApplicationLaunchMetric` (XCTest only) |

**Interaction scripts:** `InteractionScript` drives the subject directly (camera poses over time, layer indices), not through synthetic touches, so a script replays the same way every time. sampo-3d provides `orbit`, `zoom`, `pan` and `scrub`. Frame metrics come from the renderer's `render.frame` spans: `gpu_ns` is a field, and the gap between frames gives frame time.

**Metrics:** each is a `Metric` with a unit and a direction (lower is better, or higher).
- `wallClock`, and `cpuTime` for the thread and the process (`thread_info`, `getrusage`).
- `memoryPeak`: `phys_footprint` from `task_vm_info`, sampled every 10 ms; PSS on Android.
- `gpuMemoryPeak`: the GPU's allocated bytes, in bytes, lower is better. A host hook samples it on the same clock as `memoryPeak`; in Forge's apps the hook is Sampo3D's reading of wgpu's counters (buffers, textures, acceleration structures). Added 2026-12-23 with the GPU memory feature ([h3ckman/forge#388](https://github.com/h3ckman/forge/issues/388)); until PerfKit exists, sampo-3d's renderer bench writes it in its own run files.
- `allocations`: malloc counts, on hosts only.
- `mainThreadStall`: a probe that asks the main actor every 5 ms, generalized from sampo-3d's `LoadBudgetTests`.
- `frameTimes` and `gpuTime`.
- `stages(pattern)`: durations of recorded spans matching the pattern. That's the link to Part 1: name a stage once and it becomes a metric.

**Run policy** (defaults per kind, overridable per benchmark):
- **Iterations:** warm-up runs that are discarded, then a minimum and maximum number of iterations and of time.
- **Cold and warm:** the first run in a process is its own `cold` sample, never mixed with warm ones. That's the one that catches RealityKit's ~1 s first scene or wgpu's shader compile.
- **Order:** suites run in interleaved rounds (A B C, A B C, …), so heat and background drift spread across all of them.
- **Thermal gate:** before each round, wait up to 60 s for `.nominal`; otherwise mark the run `throttled`. Low Power mode and charging are recorded.
- **Quiet:** the overlay and the log sink are paused during `measure`; the recorder stays on.
- **Statistics:** n, median, p90, min, max, MAD, CV, and a bootstrap 95 % interval for the median. A CV over 10 % marks the result `noisy`.

**Runners:**

| Runner | Where | Behaviour |
|---|---|---|
| `PerfBenchXCTest` | simulator, device, CI | one test case per benchmark. It fails on a budget, or on a baseline when one exists for the fingerprint. It also reports `XCTOSSignpostMetric`, so Xcode's own report shows the stages |
| In-app | a phone in hand | `PerfBenchUI`'s list: choose suites, run, compare, share |
| CLI (`swift run perfbench run --tag smoke`) | macOS, Linux | the portable Swift parts (GCodeKit parsing, the readers) |
| criterion | Rust hosts | Rust micro benchmarks stay on criterion. `perfbench import criterion` converts its output |
| Kotlin (later) | Android | Jetpack Benchmark underneath, the same run file |

**The run file** (`run.schema.json`, versioned):
```json
{ "schema": 1, "runner": "xctest",
  "environment": { "fingerprint": { "model": "iPhone18,1", "os": "iOS 27.2", "runtime": "device",
                                    "arch": "arm64", "build": "release", "renderer": "wgpu" },
                   "versions": { "app": "0.4.0", "sampo-3d": "0.1.0", "commit": "28d908f" },
                   "thermal": "nominal", "lowPower": false, "charging": true },
  "benchmarks": [ { "id": "viewport.load/open-to-first-frame[file=scan-1m.stl]", "version": 2,
                    "cold": { "wallClock": 1.21 },
                    "samples": { "wallClock": [0.41, 0.40, 0.42] },
                    "summary": { "wallClock": { "median": 0.41, "ci95": [0.40, 0.42], "cv": 0.02 } },
                    "verdicts": { "budget": "pass", "baseline": "pass" } } ],
  "trace": "run-2026-12-11T17-20.trace.json" }
```
An exporter writes the history tool's format (Bencher or github-action-benchmark, picked in step 1).

## Part 3: Budgets and baselines
- **Budgets** are product limits, written next to the benchmark and set per tier. A broken budget fails on any hardware, Debug or Release.
  - **Tiers:** `simulator`, `oldest-supported`, `current`.
  - `PerfKit` maps device models to tiers from a table in the app's configuration, so another app can have its own tiers.
- **Baselines** are what one fingerprint measured, in Release only.
  - **Fingerprint:** hardware model id, OS major.minor, simulator or device, CPU architecture, build configuration, and renderer.
  - **Storage:** `benchmarks/baselines/<fingerprint-slug>.json` in the repo that owns the benchmarks. Each entry has the benchmark id and version, the median, the 95 % interval, n, the commit and the date.
  - **Regression:** the new median is above the baseline's interval **and** worse by more than the threshold (5 % on devices, 15 % on the simulator; set per benchmark when needed). A suspected regression re-runs once before it fails. Improvements are reported, never adopted silently.
  - **Updating:** `perfbench baseline accept <run.json> --reason "…"` rewrites the file. The PR shows a before and after table, so a moved baseline is a reviewed change.
  - **Lifetime:** baselines for a benchmark's old versions drop out on the next accept.
  - **No comparison across fingerprints.** Reports show devices side by side, but verdicts only compare like with like.
- **Device lab** (forge `docs/device-lab.md`): the devices that keep baselines. Alex's iPhone 18 Pro (current), an older iPhone (oldest supported, still to pick), an iPad, the Mac, and later a Pixel. A new device joins with its first accepted run, and a retired one keeps its file, marked retired.
- **CI:**
  - Linux runs the CLI `smoke` suite and Rust criterion on every PR, budgets only.
  - The simulator runs `smoke` when macOS runners are free; otherwise it runs locally, as #8 did.
  - Device runs are Alex's, from the app or with `xcodebuild test`, and their run files are accepted into the baselines.

## Part 4: The corpus
- **Home:** `h3ckman/forge-corpus`, CC0 for the files and MPL-2.0 for the generators, released by tag. Libraries fetch a tag with `corpus fetch`, which checks every sha256 in `manifest.json`.
- **Committed files** stay under GitHub's 50 MB warning. Anything bigger (a 5M-triangle STL is about 250 MB) is listed with its seed and regenerated byte-for-byte on fetch. No Git LFS.
- **Generators:** seeded and versioned. A generator change bumps the corpus tag, and the benchmarks that use the changed files bump their `version`.
- **Each manifest entry:** id, path, sha256, bytes, triangles or moves, generator and version, seed, family, size and tags.

| Meshes | Sizes (triangles) | Covers |
|---|---|---|
| `cad`: boxes, fillets, holes, clean manifolds | 1k, 20k, 200k | the everyday print |
| `scan`: a noisy organic bust | 200k, 1M, 5M | phone scans; big loads |
| `mini`: thin features, many islands | 100k, 1M | miniatures |
| `lattice`: gyroid, high genus | 500k, 2M | many small triangles; picking and slicing stress |
| `plate`: 50 objects | 50 × 5k | many-object scenes |
| `broken`: holes, flipped normals, duplicates, non-manifold | 20k, 200k | repair and reader robustness |

- **Formats:** each mesh as binary STL, 3MF (plain, with the Production extension, multi-colour), OBJ with MTL, PLY and GLB. ASCII STL at small sizes only.
- **G-code** comes two ways:
  - Sliced from the meshes by our native engine and SKTestEngine, across a profile matrix: 0.2 and 0.1 mm layers, 15 % gyroid and 100 % infill, supports on and off.
  - Synthetic, from an MPL generator: arcs (G2/G3), runs of 0.05 mm segments, relative E, firmware retraction, colour changes (M600, T0/T1), Marlin and Klipper variants, at 1, 20 and 200 MB.
- **Slicing benchmarks** are named by mesh and profile (`slice/scan-1m@pla-0.2-gyroid`).

## Part 5: Developer mode in forge-ios
- **Settings › Developer** replaces the "Device performance" screen planned before. It's on in Debug and TestFlight builds; whether App Store builds get it is an open question.
- **When it's on, the app:**
  - installs `RecorderSink` and `LogSink`; `SignpostSink` is always on;
  - shows `TraceOverlay`: fps with a frame-time graph, memory, a main-thread-stall light, and the latest top-level spans as a tree;
  - offers **Record trace** (N seconds to a Perfetto-ready file, shared through the share sheet) and **Export log**;
  - lists **Benchmarks**: the suites of sampo-3d, SlicerKit and the app, run against this device's baseline. Run files go out only through the share sheet (D-24).
- **The sample apps** use the same `PerfBenchUI` screens, so ViewingModels' two benchmark screens become one list of suites.

## Testing PerfKit itself
- **Overhead benchmarks:** the off-cost and on-cost budgets from Part 1, run in its own CI.
- **Golden traces:** a fixed program emits known spans from Swift and Rust. The Chrome trace and the recorder contents are compared with committed files after removing timestamps.
- **The schema:** every runner's output validates against `run.schema.json`.
- **The statistics:** known samples give known medians and intervals, and a synthetic 10 % slowdown is caught while a 2 % one isn't.

## Risks
- **Signpost string cost:** encoding fields costs something while Instruments records. Kept to coarse spans, and checked by the overhead benchmarks.
- **Several Rust binaries in a standalone package:** each binary needs its own installer, and if one is missed, its spans are lost. Every module has a test that an installed recorder sees one of its spans.
- **Simulator noise:** baselines there use the 15 % threshold and the re-run. Devices decide defaults.
- **Scope creep:** PerfKit stays a facade plus a harness. Viewing and storing history belong to Perfetto, Instruments and the chosen history tool.

## Steps, in order
| # | Step | Repo | Done when | State |
|---|---|---|---|---|
| 1 | Create the PerfKit repo, issue and Project entries; licence checks under D-23 (`tracing`, `tracing-subscriber`, `ndk-sys`, `cc`); pick Bencher or github-action-benchmark; `spec/trace-names.md` v1 | forge, PerfKit | names and tools recorded | not started |
| 2 | `PerfTrace` (facade, signpost, recorder, Chrome writer, log sink) and `perfkit-trace` (signpost, host and Chrome layers, `export_install!`), with overhead benchmarks and golden traces | PerfKit | Swift and Rust spans from a simulator run share one Perfetto timeline; off-cost under 5 ns | not started |
| 3 | `PerfBench` (definitions, kinds, metrics, policy, statistics, run file and schema), plus the XCTest and CLI runners | PerfKit | one sample suite runs in both runners, and the run files validate | not started |
| 4 | Corpus v1: generators, manifest, committed files, `corpus fetch` | forge-corpus | every id regenerates to its sha256 | not started |
| 5 | sampo-3d adopts PerfKit: spans for read, meshes, frame and pick; suites `viewport.load`, `.render` and `.pick`; the budgets from `LoadBudgetTests` and the UI test move in; `ModelLoadTimings` is filled from spans | sampo-3d | CI fails a deliberate main-actor stall | not started |
| 6 | Baselines: fingerprints, `perfbench baseline`, comparisons, `device-lab.md`; first Release baselines on the iPhone 18 Pro and the Mac | PerfKit, sampo-3d, forge | a deliberate 10 % slowdown fails on that device and passes elsewhere | not started |
| 7 | `PerfBenchUI` (overlay, recording, the benchmark list); forge-ios developer mode; the samples switch to it | PerfKit, forge-ios, sampo-3d | Alex records a trace and runs `standard` on his phone | not started |
| 8 | SlicerKit: the `sk_engine.h` trace callback, spans in the shims and the native engine, suites `slice.*` and `gcode.parse` | SlicerKit | a slice shows engine stages in Instruments and in the run file | not started |
| 9 | Android: the Kotlin `Tracer`, `ATraceLayer`, the Jetpack-based runner | PerfKit | the same suite ids run on a Pixel | not started |

## How we'll know it's done
- The `load.read` span appears under the same name and fields in Instruments, in Perfetto (from a file exported on a phone) and in a run file's stage metrics.
- Opening `scan-1m` 10 % slower fails against the iPhone 18 Pro's baseline, and the failure names the stage that got slower.
- A new app adds PerfKit, registers one suite, and gets the benchmark list, the overlay and trace export with nothing from Forge.

## Open questions for Alex
1. The corpus repo's name (`forge-corpus`?). A data repo keeps about 300 MB out of every forge clone. (`PerfKit` is decided.)
2. Which older iPhone sets the `oldest-supported` tier?
3. Should App Store builds have developer mode behind a hidden toggle, or Debug and TestFlight only?
