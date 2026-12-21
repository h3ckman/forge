# Plan: the family on current toolchains and dependencies, and kept there ([h3ckman/forge#280](https://github.com/h3ckman/forge/issues/280))

**Status:** done 2026-12-20, except step 3b (Xcode 27.3), carried by [forge-ios#391](https://github.com/h3ckman/forge-ios/issues/391) · **Updated:** 2026-12-20

**Goal:** every repo builds on current stable Rust, current Swift and Xcode-side dependencies and current CI actions, or has a written reason for each exception; and a kit rule plus a weekly check keep it so. The facts, sources and what each version gives us: [`research/dependency-currency.md`](../research/dependency-currency.md).

## Why
The family's Rust has sat at 1.85.1 (March 2025) since 2026-12-10 because that was the Homebrew Rust on Alex's Mac, not because anything needed it. Rust 1.100.1 is current. Cargo's resolver then picked "the newest that builds on 1.85" for us, and sessions wrote the same into comments and decisions (D-53, D-56, SK-32) instead of raising it. What it held back: wgpu 26 (31 is out), zip 2.6.1 with three advisories ([sampo-3d#45](https://github.com/h3ckman/sampo-3d/issues/45)), i_overlay 4.1 (9.4), UniFFI 0.29 (0.33), quick-xml 0.37 (0.42, with parser hardening), and more. The Rust guide that should have set a pin policy ([repo-lines-and-rust](repo-lines-and-rust.md), step 3) was never written.

## The target
- **Rust 1.100.1 in every Rust workspace** (SlicerKit `engines/native`, sampo-3d `rust/`; forge-ios has no Rust yet). Rust 1.101 is due about 2026-12-24; the pin policy below takes it at the next move, not mid-bump.
- **`rust-version` equals the pin** in each workspace (`"1.100"`). The crates aren't published, so no outside user needs an older one, and the MSRV-aware resolver then stops holding versions back.
- **One source per workspace:** `rust-toolchain.toml`; CI reads it instead of repeating the version.
- **Every dependency at its newest release,** with the API changes absorbed, unless an exception below says why not.
- **Apple side:** Swift tools 6.4 in every package manifest; Sampo3D and SlicerKit pins at the releases this effort makes; Xcode 27.3 as a separate step (decision 4).
- **CI:** every action at its newest release, still pinned by SHA with a version comment; CI tools (cbindgen, cargo-llvm-cov, cargo-fuzz, Wasmtime, the nightly for fuzzing) pinned and current.

## Steps, in order
| # | Step | Repo | Issue | State |
|---|---|---|---|---|
| 1 | **sampo-3d:** Rust 1.100.1; wgpu and naga 31, the whole wgpu family taken from the reviewed v31 backport of the iOS Simulator fix ([gfx-rs/wgpu#11365](https://github.com/gfx-rs/wgpu/pull/11365)) until 31.0.2 ([sampo-3d#52](https://github.com/h3ckman/sampo-3d/issues/52); Alex, 2026-12-20); macOS CI on the `xcode-27` image with Xcode 27.2; zip 9.10 (closes the advisories); quick-xml 0.42; UniFFI 0.33; glam 0.34; png 0.18, base64 0.23, pollster 1, sha2 0.11, syn 3; manifold-rust at the fork's `6cf9935`; cbindgen 0.29.4, Wasmtime 51, a pinned nightly for fuzzing; Swift tools 6.4. Then release Sampo3D 0.4.0 | sampo-3d | [#48](https://github.com/h3ckman/sampo-3d/issues/48), [#45](https://github.com/h3ckman/sampo-3d/issues/45), [#51](https://github.com/h3ckman/sampo-3d/issues/51); PR [#50](https://github.com/h3ckman/sampo-3d/pull/50) | done 2026-12-20: [Sampo3D 0.4.0](https://github.com/h3ckman/sampo-3d/releases/tag/0.4.0); Dependabot at 0 alerts |
| 2a | **OrcaCore (the OrcaSlicer fork), alongside 1:** rebase our 37 commits from `core/v2.5.3` onto OrcaSlicer v2.5.4 as `core/v2.5.4`; CI builds and checks it on push; then the core release `core-v2.5.4-r1`, with `core/v2.5.4` made the default branch first. The new branch had no dependency cache, so the tag run built them cold (about an hour per slice) | OrcaCore (`~/Development/OrcaSlicer(h3ckman)`) | [OrcaCore#12](https://github.com/h3ckman/OrcaCore/issues/12) | done 2026-12-20: [core-v2.5.4-r1](https://github.com/h3ckman/OrcaCore/releases/tag/core-v2.5.4-r1) |
| 2 | **SlicerKit, alongside 1 and 2a:** Rust 1.100.1; i_overlay 9.4 (with i_float and i_shape 5); macOS CI on the `xcode-27` image with Xcode 27.2; sha2 0.11; proptest 1.12; cargo-llvm-cov 0.9.4 and a pinned cargo-fuzz; Swift tools 6.4; actions current. Once step 1's release is out, GCodeKitUI's wgpu path links Sampo3D 0.4.0's renderer (the sampo-3d package, declared in `Package.swift` like any dependency) instead of ViewportKit 0.2.0's `ViewportKitRenderFFI`, and `viewportkit.lock.json` goes; once 2a's release is out, `engines/orca/engine.lock.json` moves to OrcaSlicer 2.5.4 and `core-v2.5.4-r1` ([SlicerKit#82](https://github.com/h3ckman/SlicerKit/issues/82)), with the golden tests passing or each change explained. That removes the second copy of the renderer an app links today (the UI overhaul found 579 global symbols in both; `ld` keeps one silently) and the empty ViewportKit declaration forge-ios needs to resolve. `orca-release-watch.yml` is disabled until this merges, then turned back on. Then release SlicerKit 0.3.0 | SlicerKit | [#97](https://github.com/h3ckman/SlicerKit/issues/97), [#82](https://github.com/h3ckman/SlicerKit/issues/82), [#99](https://github.com/h3ckman/SlicerKit/issues/99); PR [#98](https://github.com/h3ckman/SlicerKit/pull/98) | done 2026-12-20: [SlicerKit 0.3.0](https://github.com/h3ckman/SlicerKit/releases/tag/0.3.0), its lock in [#101](https://github.com/h3ckman/SlicerKit/pull/101); all eight Orca golden cases unchanged; the release workflow's refused push is [SlicerKit#102](https://github.com/h3ckman/SlicerKit/issues/102) |
| 3 | **forge-ios** (the UI overhaul, [forge-ios#382](https://github.com/h3ckman/forge-ios/pull/382), already moved ModelViewer from ViewportKit 0.2.0 to Sampo3D 0.3.0): Sampo3D 0.4.0 and SlicerKit 0.3.0; the app's empty ViewportKit 0.2.0 declaration goes, and `nm -gU` shows one copy of the renderer; Swift tools 6.4 in every local package; app size measured before and after | forge-ios | [forge-ios#386](https://github.com/h3ckman/forge-ios/issues/386); PR [#387](https://github.com/h3ckman/forge-ios/pull/387) | done 2026-12-20: one renderer (Sampo3D's) in every binary, ViewportKit gone; download 44.0 → 44.6 MB; merged past a flaky timing test, [forge-ios#372](https://github.com/h3ckman/forge-ios/issues/372) |
| 3b | **forge-ios, Xcode 27.3,** a separate PR after 3: the snapshot runtime moves from iOS 27.2, so every reference image is re-recorded and Alex reviews what people see | forge-ios | [forge-ios#391](https://github.com/h3ckman/forge-ios/issues/391) | waits for Xcode 27.3 to be final on the `xcode-27` image (a release candidate on 2026-12-20); carried by its issue |
| 4 | **forge:** `docs/guides/rust.md` with the pin policy (D-55 step 3); D-55, D-53, D-56 and the SCAD plan's toolchain line updated; actions current (create-github-app-token 3.5.0) and gitleaks in CI, as D-14 says (both handed to kit 1.4, [forge#287](https://github.com/h3ckman/forge/issues/287), which changes forge's workflows) | forge | #280 | done with this PR: the Rust guide and the decision lines |
| 5 | **Kit 1.4:** the rule and the weekly check below, built by Manager · Kit with [forge#283](https://github.com/h3ckman/forge/issues/283) and [forge#286](https://github.com/h3ckman/forge/issues/286) | forge (`tools/claude/`) | [forge#287](https://github.com/h3ckman/forge/issues/287) | done: kit 1.4.0 ships the `dependencies.md` rule and the weekly run's dependency report |
| 6 | **Settings, Alex's:** Dependabot alerts on in forge-business and the manifold-rust fork; Homebrew's Rust uninstalled (`brew uninstall --ignore-dependencies rust`, since azure-cli only builds with it), leaving rustup's 1.100.1; `dependabot.yml` version updates in each repo (step 5 writes them) | all | #280 | done 2026-12-20, except `dependabot.yml` (step 5) |

Steps 1 and 2 build at once (two of the two build slots); 2a builds in OrcaCore's CI, not on the Mac; 3 waits for the releases (the UI overhaul has merged). Each repo is one engineer session in its own worktree cut from `main`, with one PR; I review each and bring every merge into `main` to Alex.

## What each step must keep, and how we'll know
- **sampo-3d:** `cargo test --workspace` and the fuzz targets pass on 1.100.1, natively and for wasm; the renderer's lavapipe snapshots stay pixel-identical, or each changed image is explained; the preview benchmark (first frame, orbit, scrub) is recorded before and after on this Mac (CI's Mac image changed with the PR, so its numbers don't compare), so we learn whether wgpu 31 closes D-53's 6 ms; **the Swift API of every Sampo3D product stays the same** (the UI overhaul builds G3 on 0.3.0's); the 3MF tests pass and the three zip alerts close; `rust/NOTICE.md` lists the new licences, all permissive (D-23).
- **SlicerKit:** the native engine's tests, golden checks and coverage gates (100% for the G-code writer and checks, 95% overall) pass; i_overlay 9 may move toolpaths, so any changed golden G-code is explained and reviewed, never re-recorded to pass; the Swift public API and GCodeKitUI's stay the same, with only GCodeKitUI's renderer dependency moving (step 2); the Orca golden tests pass on 2.5.4, or each changed output is explained against its release notes.
- **forge-ios:** the app builds and the `Unit` plan passes; the snapshot matrix runs once, in CI, when the PR is ready; app size before and after in the PR.
- **Everywhere:** `./scripts/check.sh` passes; `cargo update --dry-run` shows nothing left to take except the exceptions below.

## Exceptions, each with its reason
- **rustybuzz** (archived 2026-07-26): stays for now. Its successor, HarfRust, also replaces ttf-parser's outlines in `sampo3d-text`, which is a change of its own, not a bump. [sampo-3d#49](https://github.com/h3ckman/sampo-3d/issues/49) tracks it, with read-fonts' licence checked against D-23.
- **The wgpu git patch:** sampo-3d takes the whole wgpu family from [gfx-rs/wgpu#11365](https://github.com/gfx-rs/wgpu/pull/11365)'s commit, because wgpu 31.0.1 aborts on the iOS Simulator; it goes at 31.0.2 ([sampo-3d#52](https://github.com/h3ckman/sampo-3d/issues/52)).
- **libc 0.2.192** in SlicerKit's native engine stays (ruling on [SlicerKit#97](https://github.com/h3ckman/SlicerKit/issues/97)).
- **C++ Manifold 4.0** isn't in the Rust port. Porting it is upstream's work, and we don't upstream; recorded here only.
- **llama.cpp b13146 → b13526:** a separate issue, [forge-ios#384](https://github.com/h3ckman/forge-ios/issues/384), since a new build needs the on-device AI evaluations re-run.
- **forge-business's kit 1.0.0:** forge-business is synced by hand at each kit release (`docs/guides/claude-config.md`, "Releases"); [forge#282](https://github.com/h3ckman/forge/issues/282) tracks bringing it to the current kit.
- **forge-android:** its docs name no tool versions, so nothing moves until its kickoff.
- **macOS CI on the `xcode-27` image** (ruling, 2026-12-20, replacing an earlier "Swift tools 6.3" ruling): GitHub's `macos-26` image has Xcode 26 only (Swift 6.3.3), but the [`xcode-27` label](https://blog.github.com/changelog/2026-10-15-xcode-27-runner-image-generally-available/) is a standard GitHub-hosted arm64 image, generally available since 2026-10-15, with Xcode 27.0 to 27.2 and a 27.3 RC ([software list](https://github.com/actions/runner-images/blob/main/images/macos/xcode-27-arm64-Readme.md)). sampo-3d and SlicerKit move their macOS jobs to it with Xcode 27.2 selected, as forge-ios has, and keep Swift tools 6.4. A tools version is a floor for whoever builds the package, so it never passes what CI runs.

## Keeping it current (kit 1.4)
**The rule,** in the kit's rules (from the "Dependencies" line in Alex's global CLAUDE.md):
- A pin is a flag, not a footnote. When the newest release of a dependency or tool won't build under a pin (a toolchain, `rust-version`, an Xcode or OS version), tell Alex in the report and open or update an issue, naming what's held back and what moving would take. Never write "the newest that builds under the pin" into code, docs or decisions without that issue's link.
- `rust-version` equals the toolchain pin; a hand-written upper bound on a dependency (`<4.2`) needs an issue link beside it.
- New dependencies and tools start at their current release.

**The pin policy,** in D-55 and `docs/guides/rust.md`: the Rust pin moves to the newest stable at least once a quarter, and whenever a dependency we want needs it; one `rust-toolchain.toml` per workspace; no Homebrew Rust on the Mac, only rustup.

**The weekly check:** one job in forge#283's weekly run, on Linux, reporting in one comment on a standing issue in forge and changing nothing:
- per repo, open Dependabot alerts with their age (`GET /repos/{owner}/{repo}/dependabot/alerts`);
- each `rust-toolchain.toml` against the current stable (`https://static.rust-lang.org/dist/channel-rust-stable.toml`): flagged when two or more releases behind;
- per Cargo workspace, `cargo update --dry-run` with the resolver allowed past `rust-version`, so it lists what the pin holds back, and the direct dependencies a major version behind (crates.io's API);
- the kit pins (`.claude/kit.json`) against the latest kit release;
- Xcode, which no tool tracks: CI's `XCODE_VERSION` against Apple's release list, by hand from the report's reminder line until a source exists.

**For kit 1.4, as built:**
- **The rule:** a new kit rule file, `tools/claude/rules/dependencies.md`, carrying the three rule bullets above word for word, copied into each repo's `.claude/rules/` by the release like the others. The "Dependencies" and "Flag outdated toolchains" lines in Alex's global CLAUDE.md move into it (Alex removes them there).
- **The job:** `dependencies`, one job in forge#283's reusable weekly workflow, called by a short `weekly.yml` in each repo (the file names are kit 1.4's plan, [forge#287](https://github.com/h3ckman/forge/issues/287)), `runs-on: ubuntu-latest`, Mondays.
  - **Inputs:** none; it finds `rust-toolchain.toml`, `Cargo.toml` workspaces and `.claude/kit.json` in the calling repo.
  - **Token:** the kit release's GitHub App token (`actions/create-github-app-token`), with read access to Dependabot alerts and contents; whether `GITHUB_TOKEN`'s `security-events: read` lists Dependabot alerts is unverified, so the job doesn't rely on it.
  - **Output:** one comment on forge's standing "Weekly maintenance" issue, edited in place each week per repo: a line per finding (alert with severity and age; toolchain *n* releases behind; dependency held back by the pin, with the version it would take; major version behind; kit behind). "Nothing to report" when clean.
  - **Fails** (red) only for a critical or high alert open more than seven days, or a toolchain four or more releases behind; everything else is a line, not a failure.
  - **Changes nothing:** no branch, PR or lock-file edit; Dependabot's version PRs do the moving.
  - **Tests:** `tools/claude/test.sh` runs it against fixtures: a toolchain two releases behind, a capped dependency, a clean repo.

Version PRs come from Dependabot version updates (`.github/dependabot.yml`: `cargo`, `rust-toolchain`, `swift`, `github-actions`, weekly, grouped, a seven-day cooldown). Dependabot has no draft option, so they open ready; each gets one dispatched Mac run before its merge (kit 1.4's D-70, [forge#287](https://github.com/h3ckman/forge/issues/287)), and the weekly comment lists them. **Who watches:** the weekly comment is the director's to triage within the week; a high or critical alert goes to Alex the same day.

## Decisions (Alex, 2026-12-20)
Alex approved the plan and took the recommendations, except where noted.
1. **Target Rust 1.100.1,** not 1.88.
2. **sampo-3d's draft PRs #41 and #43** rebase onto step 1 after it merges.
3. **OrcaSlicer 2.5.4 is folded in** (Alex: "Update orcaslicer and rebase our stuff on the new version and just fold it in"): step 2a, and SlicerKit's lock in step 2.
4. **Xcode 27.3** is step 3b, a separate forge-ios PR after 3.
5. **Settings:** Alex runs the commands himself (Dependabot alerts in forge-business and the manifold-rust fork).
6. **Homebrew's Rust:** `brew uninstall rust` refuses, since azure-cli needs it to build. It's unlinked instead (`brew unlink rust`), so rustup's toolchain is the only `cargo` on the `PATH`; rustup's already came first.

## Links
[D-55](../decisions/D-55-repo-lines-and-rust.md) · [D-53](../decisions/D-53-wgpu-for-shared-gpu-work.md) · [D-56](../decisions/D-56-one-wgpu-viewport-renderer.md) · [D-23](../decisions/D-23-license-boundaries.md) · [repo-lines-and-rust](repo-lines-and-rust.md) · [wgpu-viewport](wgpu-viewport.md) · [scad-engine](scad-engine.md) (its toolchain line) · [sampo-3d#45](https://github.com/h3ckman/sampo-3d/issues/45) · [sampo-3d#44](https://github.com/h3ckman/sampo-3d/issues/44) (SCAD S1's Step 0 waits for step 1) · [forge#283](https://github.com/h3ckman/forge/issues/283) · [forge#277](https://github.com/h3ckman/forge/issues/277)
