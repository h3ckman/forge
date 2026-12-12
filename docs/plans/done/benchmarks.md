# Plan: benchmarks across Forge on existing tools ([h3ckman/forge#31](https://github.com/h3ckman/forge/issues/31))

**Status:** superseded (2026-12-11) · **Updated:** 2026-12-11

**Outcome:** superseded by [perfkit.md](../perfkit.md) before any step started. Alex chose a reusable framework in its own repo over Forge-only glue, so [D-54](../../decisions/D-54-benchmarks-on-existing-tools.md) was updated and the steps below were folded into the new plan.

**Goal:** every heavy path (open a model, slice, draw G-code, run the AI, scan) has named stages, CI budgets on the simulator and devices, and results in one format. Those results feed the scoreboard and an advanced in-app screen, measured with Apple's, Swift's and Rust's existing tools ([D-54](../../decisions/D-54-benchmarks-on-existing-tools.md)).

## Steps, in order
| # | Step | Issue | State |
|---|---|---|---|
| 1 | Check the picks against current versions: package-benchmark on iOS, Swift Testing performance support, `XCTOSSignpostMetric` with our signposts, criterion vs divan, and github-action-benchmark vs Bencher for storing results and alerts (their format becomes ours). Record anything that changes D-54 | forge#31 | not started |
| 2 | The stage names, any fields the chosen format lacks, and the fixture list (small, 1M- and 5M-triangle models; profiles; prompts), with examples | forge#31 | not started |
| 3 | ViewportKit: turn the sample's timed UI test and its load timings into XCTest metric cases that write results; budgets for a small file and a 1M-triangle file | ViewportKit | not started |
| 4 | SlicerKit: XCTest metric cases on the slice signposts and the G-code renderers (Metal and wgpu); criterion for the Rust engine and renderer; package-benchmark for GCodeKit parsing on Linux | SlicerKit | not started |
| 5 | forge-ios: AI load and tokens-per-second cases; a CI job that runs every library's cases and fails on budgets; results kept as artifacts | forge-ios | not started |
| 6 | forge-ios: the Device performance screen under Settings › Advanced (run, see your numbers, copy into a bug report) | forge-ios | not started |
| 7 | Scoreboard: device and simulator results per version (D-41) | SlicerKit | not started |

## How we'll know it's done
- A PR that makes loading, slicing or G-code drawing slower than its budget fails CI with the stage that got slower.
- Opening a profile in Instruments shows the same stage names the results use.
- The Device performance screen on an iPhone produces a result file that validates against the schema.
