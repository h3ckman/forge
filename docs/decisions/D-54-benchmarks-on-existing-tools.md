# D-54 · Benchmarks across Forge, on existing tools

**Status:** Decided (Alex, 2026-12-11; the tool choices below are checked in step 1 of the plan) · **Updated:** 2026-12-11 · [h3ckman/forge#31](https://github.com/h3ckman/forge/issues/31)

**Decision:** the heavy paths are measured the same way everywhere:
- opening a model;
- slicing;
- drawing G-code;
- the on-device AI;
- scanning and mesh repair.

Each path is split into named **stages**. A run records the stages' times, peak memory, the device, the OS, the thermal state and Low Power mode, and the versions of the app, engine and model. It repeats and reports the median. Results use one JSON format, the chosen results tool's own (see below) with a few extra fields if needed, so CI budgets, the scoreboard (D-41), bug reports and an advanced in-app screen all read the same numbers.

**We build almost nothing.** Existing tools do the measuring; ours is only:
- the stage names, plus any fields the chosen format lacks;
- a small runner for the in-app screen;
- glue that turns each tool's output into results.

## What exists and what we use

| Need | First-party option | Third-party option | Pick |
|---|---|---|---|
| Mark stages so every tool sees the same names | `OSSignposter` / `os_signpost` (Instruments, `xctrace`, MetricKit read them); Android: `androidx.tracing` sections (Perfetto) | — | **Signposts.** SlicerKit already marks each request and engine stage with them |
| Budgets on the simulator and devices in CI | XCTest `measure(metrics:)` with `XCTClockMetric`, `XCTCPUMetric`, `XCTMemoryMetric`, `XCTOSSignpostMetric`, `XCTApplicationLaunchMetric`; baselines in Xcode; UI tests for whole flows (ViewportKit's timed sample test) | — | **XCTest metrics.** Swift Testing has no performance API yet; use it when one lands |
| Benchmarks of portable Swift code (ForgeCore, GCodeKit parsing, readers) on Linux and macOS | — | [package-benchmark](https://github.com/ordo-one/package-benchmark) (Apache-2.0; SwiftPM plugin, baselines and CI thresholds, malloc counts; used by swift-nio) | **package-benchmark** on CI hosts. Its iOS support is unclear, so devices use XCTest |
| Benchmarks of Rust code (engine, wgpu renderer, Rust readers) | — | criterion (Apache-2.0/MIT) or divan (Apache-2.0/MIT) | **criterion.** The most used, with its own baseline comparison |
| Traces to find where time goes | Instruments; `xcrun xctrace record` in CI, saved as artifacts | — | **Instruments and `xctrace`** |
| Numbers from real use, after release | MetricKit: signpost metrics, hangs, launch, memory; delivered to the app on the device | Firebase Performance, Sentry (cloud) | **MetricKit only.** Cloud services break D-24. Payloads stay on the device unless the person shares them |
| Storing results over time, charts, alerts on regressions (the scoreboard part) | — | [github-action-benchmark](https://github.com/benchmark-action/github-action-benchmark) (MIT; keeps results on GitHub Pages, reads criterion, Google Benchmark, JMH and a simple custom JSON, comments on regressions); [Bencher](https://bencher.dev) (open source, self-hostable; its own metric format with adapters for many tools) | **Adopt one rather than build it.** Step 1 picks between them; our result format is then theirs (a few extra fields at most) rather than a schema of our own |
| Android, later | Jetpack Microbenchmark and Macrobenchmark (Apache-2.0), Perfetto | — | **Jetpack Benchmark**, with the same stage names and result format |

**Not taken:** writing our own timer framework or trace format; cloud performance services; benchmarks inside the shipping app's normal flows (they run only from the advanced screen or tests).

## Where things live (no new repo)
- **forge** `spec/`: the stage names, any extra fields, and the fixture list (models, profiles and prompts every platform measures).
- **Each library ships its own cases:** ViewportKit (load, mesh, first frame), SlicerKit (slice stages, G-code parse, the Metal and wgpu renderers), and forge-ios's `ForgeLocalModel` (load, tokens per second). XCTest for devices, package-benchmark or criterion on hosts.
- **forge-ios:**
  - a CI job that runs the device and simulator cases and fails when a budget is broken, like the app-size budget;
  - a **Device performance** screen under Settings › Advanced. It runs the same cases on your device and shows your numbers. With your consent, it can add them to a bug report or (later) the shared scoreboard.

## Cautions
- Phones heat up and slow down: runs record the thermal state and flag throttled ones.
- Simulators are slower than devices and differ from them: they set budgets against regressions; device numbers decide defaults (wgpu vs Metal, the AI model size, when to simplify meshes).
- Comparing with other people's devices needs somewhere to collect results. That stays local until an opt-in way to share exists.

**Why:** ViewportKit's timed sample test caught a main-thread freeze that a build-only CI missed (ViewportKit#8). The same thing is waiting to happen in slicing, G-code drawing and AI. Defaults per device need measured numbers. The scoreboard already plans device timings (D-41).
