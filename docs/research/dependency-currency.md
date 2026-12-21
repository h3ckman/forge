# Dependency currency: how far behind the family is, and what catching up gives us

_Researched 2026-12-20 ([h3ckman/forge#280](https://github.com/h3ckman/forge/issues/280)). Prices, versions and APIs change; re-check before relying on it. Refresh in place and update this date. (unverified) marks single-source claims._

The plan that acts on this: [`plans/dependencies.md`](../plans/done/dependencies.md).

## TL;DR
- **Why Rust 1.85.1:** an accident, not a decision. 1.85 is the oldest Rust that builds the 2024 edition, and 1.85.1 was the Homebrew Rust on Alex's Mac (installed 2025-04-05, never upgraded). SlicerKit's first Rust commit (1bb1772, 2026-12-10) pinned CI to it ("keep both on the same version"), sampo-3d copied the pin, and the Rust guide that was meant to set a pin policy (D-55 step 3) was never written. No doc ties it to Apple, Android or wasm.
- **How far behind:** current stable Rust is **1.100.1** (2026-11-27), 15 releases on. wgpu is 26 against 31, zip 2.6.1 against 9.x (three advisories), i_overlay 4.1 against 9.3, UniFFI 0.29, glam 0.30.
- **Cargo held things back on its own:** with `resolver = "3"` and `rust-version = "1.85"`, `cargo update` and `cargo add` quietly pick the newest version that fits 1.85. Moving the toolchain without moving `rust-version` would keep doing it.
- **The Apple, CI and tool side is mostly current:** every GitHub Action but two, Swift 6.4, the runners. **Corrected (2026-12-20):** forge-ios's CI runs on GitHub's `xcode-27` image, but sampo-3d's and SlicerKit's macOS jobs ran on `macos-26` (Xcode 26.6, Swift 6.3.3); they move to `xcode-27` with Xcode 27.2 in their dependency PRs. Behind: Xcode 27.2 (27.3 shipped 2026-12-14), the ViewportKit → Sampo3D move, llama.cpp, forge-business's kit, and the secret-scan and lint tools, which nothing pins or runs in CI.
- **What we weren't looking at** (the big ones): wgpu 29–31's cheaper Metal submission, mesh shaders, HDR surfaces and Android fixes for every 3D view; i_overlay's faster, sturdier offsetting for slicing walls; a 3MF reader with fixed zip and a hardened XML parser; UniFFI's Swift 6 concurrency fixes; a maintained text shaper (rustybuzz is archived); Rust's NEON and vectorized-float work on iPhone; Cargo's `min-publish-age` supply-chain guard; OrcaSlicer 2.5.4's multi-filament CLI fix; C++ Manifold 4.0. Details below.
- **Correction to D-56:** wgpu 27 needs Rust 1.88 and 28 needs 1.92, but 29–31 need only 1.87.

## Why the pin is 1.85.1
| Evidence | Source (date checked) |
|---|---|
| `channel = "1.85.1"`, "Local builds without rustup (Homebrew's Rust) ignore it; keep both on the same version" | SlicerKit `engines/native/rust-toolchain.toml`, commit 1bb1772 (2026-12-10) |
| Homebrew `rust` 1.85.1_1 installed 2025-04-05; rustup's only toolchain 1.85.1, installed 2026-12-11, the default | this Mac, 2026-12-20 |
| "Rust 1.85 or newer … Homebrew's Rust works too"; iOS builds need rustup's targets, which Homebrew's Rust lacks | SlicerKit `engines/native/README.md:26,41` |
| No reason given for the version in SK-29, SK-08, SK-25, or its CI and native-engine docs | SlicerKit docs, 2026-12-20 |
| Later docs treat the pin as fixed: wgpu 26.0.1 is "the newest that builds on" 1.85.1 | SK-32; forge [D-53](../decisions/D-53-wgpu-for-shared-gpu-work.md), [D-56](../decisions/D-56-one-wgpu-viewport-renderer.md), [wgpu-viewport](../plans/wgpu-viewport.md) |
| The Rust guide that would set the pin policy is "not started" | [repo-lines-and-rust](../plans/repo-lines-and-rust.md), step 3 |
| Cargo's resolver 3 prefers versions whose `rust-version` fits ours (`incompatible-rust-versions = "fallback"`); proptest 1.12 (needs 1.88) was skipped this way | [Cargo resolver](https://doc.rust-lang.org/cargo/reference/resolver.html), [config](https://doc.rust-lang.org/cargo/reference/config.html) |

## Rust, 1.85.1 → 1.100.1
| Releases | What matters to us | Benefit | Risk | Source |
|---|---|---|---|---|
| 1.86–1.87 (2025) | `get_disjoint_mut`, trait upcasting, safe SIMD intrinsics, `Vec::extract_if`; wasm32 turns on bulk-memory by default | medium: geometry code, web | `missing_abi` lint warns in FFI crates | [1.86](https://blog.rust-lang.org/2025/04/03/Rust-1.86.0/), [1.87](https://blog.rust-lang.org/2025/05/15/Rust-1.87.0/) |
| 1.88 (2025-06-26) | let chains: the line most current crates now need (wgpu 27+, zip 9, i_overlay 5+, proptest 1.12, sha2 0.11.1+) | high: unlocks the rest | none | [1.88](https://blog.rust-lang.org/2025/06/26/Rust-1.88.0/) |
| 1.89–1.92 | `File::lock`; wasm32's `extern "C"` follows the standard C ABI; 1.92 passes SDKROOT when linking (fewer Xcode link problems) | medium: web, Apple builds | the wasm C ABI change touches any C ABI we export on wasm | [1.89](https://blog.rust-lang.org/2025/08/07/Rust-1.89.0/), [releases](https://doc.rust-lang.org/beta/releases.html) |
| 1.93–1.99 (2026) | `array_windows`, `if let` match guards, `cold_path` hints, NEON dot-product intrinsics, float `algebraic_*` ops that let the compiler vectorize | medium: slicing and mesh speed on iPhone | 1.96 changed some `#[repr(Int)]` enum layouts; 1.97 makes v0 symbol mangling the default (`#[no_mangle]` C exports unaffected) | [releases](https://doc.rust-lang.org/beta/releases.html) |
| 1.100 (2026-11-12) | stable `Allocator` trait (bounded memory for slicing); `Vec::from_fn`; Cargo `unused_dependencies` lint and **`min-publish-age`** (skip crate versions younger than a set age, a supply-chain guard) | medium–high: memory, security | build-dir layout change | [1.100](https://blog.rust-lang.org/2026/11/12/Rust-1.100.0/) |
| Targets | iOS still 10.0+, macOS 11.0+, no raised floor since 1.85; Android: "the most recent LTS NDK", last announced bump r25 (1.68); x86_64-apple-darwin is Tier 2 (we build arm64 only); 2024 is still the newest edition | no blocker | — | [apple-ios](https://doc.rust-lang.org/nightly/rustc/platform-support/apple-ios.html), [android](https://doc.rust-lang.org/nightly/rustc/platform-support/android.html) |

## SlicerKit
| Name | Ours | Latest (date) | Needs Rust | What's new that matters | Benefit |
|---|---|---|---|---|---|
| i_overlay (with i_float, i_shape) | 4.1.0, capped `<4.2` | 9.3.0 (2026-12-10) | 5.0+: 1.88 | 4.2: fixed-grid float overlay, more stable; 4.5: offsetting rebuilt on the boolean graph, more precise; 7.0: about 10–15% faster on big inputs; 9.0: better miter joins, degenerate-geometry fixes. Breaking APIs at 6.0 and 9.0; MIT OR Apache-2.0 | **high: slicing walls** |
| sha2 | 0.10.9 | 0.11.3 (2026-11-30) | 0.11.1+: 1.88 | new major line | low |
| proptest (tests) | 1.11.0 | 1.12.0 | 1.88 | skipped by the resolver | low |
| cargo-llvm-cov (CI) | 0.6.16 | 0.9.4 (2026-12-06) | 1.87 to build | narrower instrumentation; report changes look harmless to `coverage.sh` | low |
| rayon, serde, serde_json, tempfile, libc | current or one patch behind | — | — | — | — |
| `Package.swift` tools | 6.1 | 6.4 | — | two minors behind | low |
| `viewportkit.lock.json` | ViewportKit 0.2.0 `ViewportKitRenderFFI` | Sampo3D 0.3.0 (one `Sampo3DFFI`) | — | old name and URL; whether 0.3.0 still ships a RenderFFI asset is unchecked | medium |
| Orca build tools | Homebrew cmake, ninja, autotools; `macos-26` image's Xcode | — | — | nothing pinned, so builds aren't reproducible by version | low |

**The Orca engine** builds from OrcaCore `core/v2.5.3` (v2.5.3 plus 37 commits of our own). OrcaSlicer **2.5.4** came out 2026-12-13; 2.5.5 is in release candidates. On device, 2.5.4 matters for its CLI fix ("every filament on the command line uses its own settings", high for multi-filament golden tests) and slicing fixes (spiral vase bottom shells, 0 °C bed filaments, chamber commands, support and fuzzy-skin fixes); its crashes fixed are all desktop GUI, and it changes no dependency recipes ([v2.5.4](https://github.com/OrcaSlicer/OrcaSlicer/releases/tag/v2.5.4)). **Why it hasn't arrived:** `orca-release-watch.yml` only opens an issue ([SlicerKit#82](https://github.com/h3ckman/SlicerKit/issues/82), open since 2026-12-15, unassigned); the fork's rebase onto `core/v2.5.4` and its core release are manual, and SK-02 makes adoption a reviewed choice with golden tests.

## sampo-3d
**What catching up unlocks, most valuable first:** zip 9.0.5+ closes the three advisories ([sampo-3d#45](https://github.com/h3ckman/sampo-3d/issues/45)) and quick-xml 0.40–0.42 adds denial-of-service limits to the 3MF XML parser; wgpu 31 brings maintained Metal bindings and cheaper submission; rustybuzz is archived; UniFFI fixes Swift 6 concurrency errors. Rust 1.88 covers all of it except zip 9.8+ (1.89).

| Name | Ours | Latest (date) | Needs Rust | What's new that matters | Benefit | Risks |
|---|---|---|---|---|---|---|
| wgpu, naga | 26.0.1, 26.0.0 (`=`) | 31.0.1 (2026-12-05) | 27: 1.88 · 28: 1.92 · **29–31: 1.87** (and "stable − 3" from now on) | v28 mesh shaders, multiview, Metal transient textures; v29 Metal on maintained objc2 bindings with a lock-free command queue; v30 HDR and wide-gamut surfaces, Metal completion without polling; v31 GPU-built Metal multi-draws, no allocation per Metal pipeline switch, batched barriers, iOS 16 and Simulator fixes, Android surface errors instead of panics. No release claims a measured cut for D-53's 6 ms a frame (unverified) | **high: rendering, G-code preview, Android and web** | API churn in every major (surface textures, present, dispatch, submit, polling); WGSL may need `enable` lines; `rust/NOTICE.md` changes (objc → objc2) |
| zip | 2.6.1 | 9.10.0 (2026-12-18) | 9.0–9.7: 1.88 · 9.8+: 1.89 | the three fixes (9.0.0, 9.0.5); 9.0.1 fails a read that inflates past its declared size | **high: security** | our calls (`ZipArchive::new`, `name_for_index`, `by_index`, `size`, `Read`) aren't listed as changed |
| quick-xml | 0.37.5 | 0.42.0 (2026-08-22) | 1.86 | entity, namespace, nesting and recursion limits; DTD panics fixed | **high: security, file reading** | large API breaks (0.38, 0.42) |
| UniFFI | 0.29.5 | 0.33.0 (2026-11) | 0.31: 1.87 | Swift strict-concurrency errors, an async leak and an address-sanitizer crash fixed; zero-copy `Data` input | medium: Swift 6, Android | 0.33 names the generated module after the library, which may rename what `Sources/*Rust` import; bindings regenerate |
| rustybuzz | 0.20.1 | archived 2026-07-26 | — | its maintainers point to HarfRust (0.16.2, MIT, Rust 1.85), which uses read-fonts instead of ttf-parser | medium: SCAD and generator text | the outline code moves too; read-fonts licence unchecked |
| glam | 0.30.10 | 0.34.3 (2026-11-08) | 1.85 | `Affine3`, `camera` module, `try_inverse` | low | old `perspective_*`/`look_*` constructors removed in 0.34 |
| png (tests), base64, pollster, sha2, syn | 0.17, 0.22, 0.4, 0.10, 2 | 0.18.1, 0.23.1, 1.0.3, 0.11.3, 3.0.10 | ≤1.88 | faster PNG decoding; new major lines | low | small API breaks |
| cbindgen (CI) | 0.29.0 | 0.29.4 | 1.74 | enum and doc-comment fixes | low | the checked-in header regenerates |
| Wasmtime (CI) | 28.0.0 | 51.0.2 (2026-12-17) | — | the wasm runtime the tests run on | low | — |
| `Package.swift` tools; Swift Linux image | 6.1; 6.4.3 | 6.4; 6.4.4 | — | — | low | — |

**Exposure to the zip advisories** (reader: `sampo3d-formats/src/threemf.rs:300-353`): the critical one needs a pipeline that checks with `ZipArchive` and extracts with the streaming reader; we do neither, so the worst case is a crafted 3MF showing a different model here than in another tool. The high one is only in `extract()`, which we never call; the moderate one needs AES, which our build leaves out. Sources: [GHSA-m665-v7pm-7grj](https://github.com/advisories/GHSA-m665-v7pm-7grj), [GHSA-q7v9-x93c-xqv3](https://github.com/advisories/GHSA-q7v9-x93c-xqv3), [GHSA-8hxf-qr8p-62x4](https://github.com/advisories/GHSA-8hxf-qr8p-62x4), [zip changelog](https://raw.githubusercontent.com/zip-rs/zip2/master/CHANGELOG.md).

**manifold-rust** (check only): the port tracks C++ Manifold **3.5.4** (2026-09-25); C++ has since released 3.5.5 (input validation) and **4.0.0** (2026-12-09: its own 2D boolean engine instead of Clipper2, `WithPrecision`, winding-number queries, faster booleans and triangulation, deterministic level sets and hulls). Upstream (larsbrubaker) names speeding up its exact-predicate fallback as its top item and doesn't mention 4.0. Our fork is upstream plus two commits; sampo-3d pins the first (`8eb0202`), one behind the fork's main (`6cf9935`). The fork declares Rust 1.77, edition 2021. Sources: the fork's `README.md`, `PORTING_PLAN.md`, `Cargo.toml`; [Manifold releases](https://github.com/elalish/manifold/releases).

**The open SCAD draft PRs:** [#41](https://github.com/h3ckman/sampo-3d/pull/41) (`feat/scad-s0`) and [#43](https://github.com/h3ckman/sampo-3d/pull/43) (`docs/scad-s1-plan`) pin the same toolchain and versions as `main`, but #41 still uses the old `viewportkit-*` crate names, and both touch `rust/Cargo.toml`, `Cargo.lock`, `NOTICE.md` and the CI workflows. Neither adds cargo-deny yet (#43 plans it in S1's Step 0).

Sources for this section: crates.io's API for each crate, each project's changelog (wgpu, zip, quick-xml, UniFFI, glam, png, cbindgen), [rustybuzz](https://github.com/harfbuzz/rustybuzz), [HarfRust](https://github.com/harfbuzz/harfrust); all read 2026-12-20.

## The app, CI and tools
| Name | Ours | Latest (date) | What moving gives us | Benefit |
|---|---|---|---|---|
| Xcode | 27.2 (forge-ios's CI and this Mac; sampo-3d's and SlicerKit's CI were on 26.6, corrected 2026-12-20) | 27.3 (2026-12-14) | UI tests in Swift Testing; same Swift 6.4. The snapshot references are tied to the iOS 27.2 simulator (`SNAPSHOT_IOS`), which is the real cost | medium: testing |
| Swift | 6.4.2 (Xcode); 6.4.3 Linux container | 6.4.4 | patch fixes | low |
| ViewportKit → Sampo3D | 0.2.0, `upToNextMinor` in ModelViewer | Sampo3D 0.3.0 (2026-12-20) | the renamed library; needs a URL and product change, not just a version (the UI overhaul's G3 does it) | medium–high |
| llama.cpp XCFramework | b13146 | b13526 (2026-12-19) | upstream fixes and model support (unverified) | low–medium: on-device AI |
| `swift-tools-version` | 6.0, 6.2 and 6.4 mixed | 6.4 | 6.2+ gives `.defaultIsolation(MainActor.self)` and per-warning control; ForgeTokens (6.0) can't use them | medium |
| GitHub Actions | all current but two | create-github-app-token v3.5.0 (2026-12-18), upload-pages-artifact v5.0.1 (2026-12-17) | OIDC auth; test fixes | low |
| gitleaks, shellcheck, actionlint, jq | unpinned; no CI job runs gitleaks (D-14 says one should) | gitleaks 8.30.1, shellcheck 0.12.0 (2026-12), actionlint 1.7.12 | reproducible checks; secret scanning in CI | medium: security |
| forge's Python | standard library, except jsonschema 4.26.0 (current) and the PEP 723 scripts' ranges | — | — | — |
| forge-android | its docs name no tool versions | Kotlin 2.5.0, AGP 9.5.3, Gradle 9.9.4, Compose BOM 2026.12.00 | nothing to move until its kickoff | — |
| forge-business (private) | kit 1.0.0; no other pins | kit 1.3.0 | the current kit rules and checks | medium |

Sources: [Xcode releases](https://developer.apple.com/news/releases/), [Swift 6.4](https://www.swift.org/blog/swift-6.4-released/), [SE-0466](https://github.com/swiftlang/swift-evolution/blob/main/proposals/0466-control-default-actor-isolation.md), each action's GitHub releases page, [Node 20 removal](https://github.blog/changelog/2026-09-23-node-20-is-no-longer-available-in-github-actions/), [llama.cpp releases](https://github.com/ggml-org/llama.cpp/releases), [gitleaks](https://github.com/gitleaks/gitleaks/releases), [shellcheck](https://github.com/koalaman/shellcheck/releases), [actionlint](https://github.com/rhysd/actionlint/releases), [Kotlin](https://kotlinlang.org/docs/releases.html), [AGP](https://developer.android.com/build/releases/gradle-plugin), [Gradle](https://gradle.org/releases/); all read 2026-12-20.

## What keeps it current
| Tool | Covers | Doesn't | Source |
|---|---|---|---|
| Dependabot alerts | known vulnerabilities, per repo; on everywhere but forge-business and the manifold-rust fork | versions that are only old | [docs](https://docs.github.com/en/code-security/dependabot) |
| Dependabot version updates (`.github/dependabot.yml`; none in any repo today) | `cargo`, `github-actions` (updates the SHA and its version comment), `swift` (including `Package.resolved` inside `.xcodeproj` since 2026-03-31), `gradle`, `pip`, `uv`, and **`rust-toolchain`** (`rust-toolchain.toml`); grouping, schedules, `cooldown` days | Xcode versions, `binaryTarget` URLs (llama.cpp, our XCFrameworks), tools installed in workflows | [supported ecosystems](https://docs.github.com/en/code-security/dependabot/ecosystems-supported-by-dependabot/supported-ecosystems-and-repositories), [options](https://docs.github.com/en/code-security/dependabot/working-with-dependabot/dependabot-options-reference) |
| Renovate | also runner labels, container images, PEP 723 scripts, custom regex managers (an Xcode version string) | — | [docs](https://docs.renovatebot.com/) |
| Cargo | `cargo update --dry-run` (built in) lists what would move | `cargo outdated` and `cargo-msrv` are extra installs | Cargo book |
| endoflife.date API | Kotlin, Gradle, Android, Python, Ubuntu, macOS, runner images | no Xcode or Swift product | [API v1](https://endoflife.date/docs/api/v1/) |
| Alerts API | `GET /repos/{owner}/{repo}/dependabot/alerts` per repo; needs a token with `security_events` | which fine-grained or `GITHUB_TOKEN` permissions work (unverified) | [REST](https://docs.github.com/en/rest/dependabot/alerts) |

## What it means for us
- The plan, [`plans/dependencies.md`](../plans/done/dependencies.md), and D-55's pin policy.
- [D-23](../decisions/D-23-license-boundaries.md)'s 2026-12-10 updates call the native engine MPL-2.0, while SK-29 and the engine's README say AGPL-3.0 or commercial: a contradiction for the next docs pass.
- The i_overlay comment "4.2 and later … need Rust 1.88" isn't what crates.io declares (4.2–4.5 declare no rust-version): the bump settles it by building.
