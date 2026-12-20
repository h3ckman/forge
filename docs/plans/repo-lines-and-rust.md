# Plan: repo lines and Rust across the family ([h3ckman/forge#32](https://github.com/h3ckman/forge/issues/32))

**Status:** in progress (started 2026-12-11) · **Updated:** 2026-12-20

**Goal:** SlicerKit makes G-code, and sampo-3d shows 3D, including the wgpu G-code renderer. Every repo's Rust is set up the same way, and the app links one Rust library. A one-page map says where each piece lives ([D-55](../decisions/D-55-repo-lines-and-rust.md)).

## Steps, in order
| # | Step | Repo | State |
|---|---|---|---|
| 1 | Link spike: link the native engine, the wgpu renderer and the readers (each its own static library) into one iOS app. Record duplicate symbols, the size of the duplicated Rust runtime, and whether one combined library fixes both | forge-ios | not started |
| 2 | `docs/components.md`: every piece, repo, language, licence, platforms, users | forge | not started |
| 3 | [`docs/guides/rust.md`](../guides/rust.md): one toolchain pin, UniFFI version, crate layout, fuzzing, NOTICE, binary releases; both repos follow it | forge, SlicerKit, sampo-3d | done (2026-12-20, with [forge#280](https://github.com/h3ckman/forge/issues/280)) |
| 4 | Move the renderer: `gpu/sk-gcode-render` → sampo-3d `rust/`, with the move buffer in sampo-3d's spec. GCodeKit writes the buffer; SlicerKit's G-code view uses sampo-3d's renderer. Benchmarks and snapshots move with it. SK-31/SK-32 and VK decisions updated. Done as step 2 of [wgpu-viewport](wgpu-viewport.md) (D-56): sampo-3d#12, SlicerKit#54 | sampo-3d, SlicerKit | done (2026-12-11) |
| 5 | The combined Rust library in forge-ios: one crate depending on the packages' crates, built in CI, linked instead of their separate binaries; app size measured before and after | forge-ios | not started |
| 6 | Docs pass: AGENTS/CLAUDE scope lines in SlicerKit and sampo-3d, D-52, D-53, architecture docs | all | not started |

## How we'll know it's done
- SlicerKit has no 3D drawing code, and sampo-3d has no slicing code. Each repo's README says what it does in one line.
- The app's binary contains one Rust runtime; the app-size job shows the saving.
- `docs/components.md` answers "where does X live" for every piece.
