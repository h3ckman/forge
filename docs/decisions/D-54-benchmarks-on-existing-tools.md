# D-54 · Tracing and benchmarks: a reusable framework on existing tools

**Status:** Decided (Alex, 2026-12-11; updated by Alex 2026-12-11 to a reusable framework in its own repo) · **Updated:** 2026-12-12 · [h3ckman/forge#31](https://github.com/h3ckman/forge/issues/31) · Plan: [perfkit](../plans/perfkit.md)

**Why:**
- ViewportKit's timed sample test caught a main-thread freeze that a build-only CI missed (ViewportKit#8). The same can happen in slicing, G-code drawing and the AI.
- Defaults per device need measured numbers, and the scoreboard plans device timings (D-41).
- Alex wants the in-app tools and the harness reusable in his other apps, not Forge-only.
- Two benchmark screens already grew apart in one sample.

**Decision:** one small framework, **PerfKit** (a new repo, MPL-2.0), measures every heavy path in every app:
- opening a model;
- slicing;
- drawing G-code;
- the on-device AI;
- scanning and mesh repair.

It has two thin layers over existing tools, and nothing in it knows about 3D, slicing or Forge.

1. **Trace: name the work once, see it in every tool.**
   - A facade with spans, events and counters: Swift `PerfTrace` (shaped like `OSSignposter`), Kotlin later.
   - Backends: signposts on Apple, `androidx.tracing`/ATrace on Android, an in-app recorder, and Chrome trace-event files, which open in Perfetto from any platform.
   - Rust code uses the standard `tracing` crate. PerfKit's `perfkit-trace` crate supplies layers that send its spans to the same backends, on the same clock as Swift.
   - Libraries emit, and the app chooses the backends. With none installed, a span costs one check.
2. **Bench: define a benchmark once, run it anywhere.**
   - A benchmark has an id, a version, parameters, a kind (micro, pipeline, interaction, sweep, soak, launch) and metrics.
   - Stage times come from the trace spans.
   - Runners: XCTest (simulator, device, CI), the app's developer screen, a command line on macOS and Linux, and later Android.
   - All of them write one versioned run file.
3. **Results face two kinds of limit:**
   - **budgets**, product limits per hardware tier, fail anywhere;
   - **baselines**, committed per hardware fingerprint (model, OS, simulator or device, build), catch regressions on that hardware only.
   - Baselines are Release only and updated by a reviewed command.

**On existing tools:**

| Need | Use |
|---|---|
| Timelines | Instruments and `xctrace`; Perfetto (Android, and any exported file) |
| CI metrics on Apple | XCTest `measure(metrics:)`, including `XCTOSSignpostMetric` fed by our spans |
| Rust micro benchmarks | criterion, with an exporter to the run file |
| Numbers after release | MetricKit only, kept on the device (D-24) |
| History, charts and alerts | github-action-benchmark or Bencher (step 1 of the plan picks one), fed by an exporter |
| Android | Jetpack Benchmark under the Kotlin runner; `androidx.tracing` |

**Where things live:**
- **PerfKit:** the facade, the backends, the harness, the screens (`PerfBenchUI`) and the run-file schema.
- **Each library:** its own spans, suites, budgets and baselines (ViewportKit: load, render and pick; SlicerKit: slice and G-code parsing; forge-ios: the AI).
- **The test corpus:** generated meshes and G-code, committed with their generators and a sha256 manifest, in a data repo.
- **forge `spec/`:** the span names and fields every platform uses.
- **forge-ios:** developer mode, built on PerfKit.

**Alternatives:**
- **Tools only and Forge-only glue** (this decision's first version): the glue couldn't be reused in another app, and per-hardware baselines would have had to be built anyway.
- **package-benchmark for Swift on hosts:** it doesn't run on iOS, so it would be a second way to define benchmarks. PerfKit's command-line runner replaces it.
- **A custom trace format:** we export Chrome trace events, which Perfetto reads, instead.
- **Cloud performance services:** they break D-24.

**Consequences:**
- One more repo to release.
- Every library depends on the tiny `PerfTrace` facade, as libraries do on swift-log. It does nothing until an app installs a backend.
- SlicerKit's engine ABI gains an optional trace callback (a minor version).
- The run file is our own schema, with exporters to the history tool.
- Phones heat up and the simulator isn't a device:
  - runs record the thermal state and wait for it to cool or mark the run throttled;
  - simulator results guard against regressions, and device results set defaults.
- Revisit after the first device baselines: the thresholds, and the oldest-supported tier.

**Update (2026-12-12):** forge-ios marks its first intervals (`launch.setup`, `slice.run`, `profiles.load`, `printer.connect`, `catalogue.home`) with `mxSignpost` from its `Diagnostics` package (D-60), so Instruments and MetricKit see them with one call. When `PerfTrace` lands, that becomes a MetricKit sink and the names move to `spec/trace-names.md` unchanged.
