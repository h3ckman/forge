# Plan: release notes, roadmap views and metrics ([h3ckman/forge#43](https://github.com/h3ckman/forge/issues/43))

**Status:** in progress (started 2026-12-11) · **Updated:** 2026-12-12

**Goal:** every release, from a library tag to a TestFlight build, has notes written for its users in the PRs that made it; the Project shows gates, products and releases; the numbers that GitHub forgets are kept (D-57).

## Steps, in order
| # | Step | Issue | State |
|---|---|---|---|
| 1 | Project: Gate and Product fields, filled on existing items; Roadmap, Product map, Releases, This week, Shipped views ("View 1" became Backlog); first status update | forge#43 | done; the view settings the API can't set are Alex's clicks (`guides/github.md`) |
| 2 | The `release-note` block in every PR template, the reusable check, `note:` labels, a required check on `main` per repo | forge#43 | done |
| 3 | `tools/release/notes.py`; SlicerKit, ViewportKit and forge-ios release workflows use it; `.github/release.yml` fallback | forge#43 | done; tried on SlicerKit 0.1.0..0.1.1 |
| 4 | Milestones as versions: the mapping below | forge#43 | done (2026-12-12); `track.py` sets dates and Product by itself |
| 5 | forge-ios `MARKETING_VERSION = 0.1.0`, the CI build number, the Tester release workflow | forge#43 | done |
| 6 | The Metrics workflow, CSV and charts on the `metrics` branch | forge#43 | done (first run 2026-12-11); traffic waits for the `METRICS_TOKEN` secret |
| 7 | Test counts in the metrics (from each repo's test results) | — | not started |
| 8 | Fold the `engine-orca-*` binary releases into SlicerKit's SemVer releases (one release with the engine zip attached), so the notes and downloads live in one place | [SlicerKit#62](https://github.com/h3ckman/SlicerKit/issues/62) | done (2026-12-12, Alex agreed); from SlicerKit 0.1.3 the Release workflow attaches the engine binary to the version's own release; 0.2.0 carries engine revision 5 |

## Milestone mapping (done 2026-12-12, as Alex agreed)
| Repo | Today | Proposed |
|---|---|---|
| forge-ios | Phase 1: Control app · Phase 2b: Slicing in the app · Public beta (TestFlight) | One milestone, **Forge 0.1 beta** (the beta bar, D-43); the next is **Forge 0.2 beta**. The phases live on as Gate = Beta |
| SlicerKit | M0: First light (all closed) · M1: SlicerKit 0.1.0 (G1) | **SlicerKit 0.0.1** and **SlicerKit 0.1.0**, both closed; the three open M1 issues (#19, #22, #44) move to **SlicerKit 0.1.2**; **SlicerKit 0.2.0** for PrusaSlicer (G2) |
| ViewportKit | none | **ViewportKit 0.2.0**: the wgpu plate replaces RealityKit (D-56) |
| OrcaCore | iOS build (ios/v2.5.3) | **core-v2.5.3** (iOS, closed once #9 and #10 are), then **core-v2.5.3 platforms** for #5 |
| forge-android | After 1.0: Android | **Forge Android 0.1** |
| forge | Phase 0: Klipper on the Ender · Phase 1: Control app | No versions (forge ships no product): Phase 0 closes when its four issues do, with Product = Printer/Hub; forge#12 moves to **Forge 0.2 beta** in forge-ios or loses its milestone |

## How we'll know it's done
- A PR without a filled block shows a failing required `release-note / check` in every repo but OrcaCore.
- `python3 tools/release/notes.py assemble SlicerKit 0.1.0 0.1.1` lists #53 under Fixed and #50 under Under the hood.
- The next SlicerKit and ViewportKit releases have bodies from the notes; the first forge-ios Tester release has What's New and What to Test attached.
- `metrics/README.md` on the `metrics` branch updates daily.
