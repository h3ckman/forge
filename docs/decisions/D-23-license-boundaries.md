# D-23 · Licenses

**Status:** Decided (Alex, 2026-12-09) · **Updated:** 2026-12-26

A middle ground between open source and protecting the work: code that includes the slicing engines must be AGPL (OrcaSlicer and PrusaSlicer are), and that also stops closed copies of the apps. The libraries others would build on use **MPL-2.0**: anyone may use them, even in closed apps, but changes to our files come back. Non-code uses Creative Commons. The brand isn't licensed.

| What | License | Why |
|---|---|---|
| `forge-ios`, `forge-android` (the apps) | **AGPL-3.0-only** | Required: they link the engines. Forks must stay open |
| SlicerKit engine packages (`engines/orca`, `engines/prusa`) | **AGPL-3.0-only** | Required: built from AGPL slicers |
| Our own engine (SlicerKit `engines/native`, D-32) | **AGPL-3.0-only, or a commercial licence** (dual) | Open-source users take the AGPL; closed apps and printer makers buy a licence; the CLA lets the project ship it in store and paid builds (2026-12-11) |
| SlicerKit core, `abi/`, GCodeKit, GCodeKitUI, the test engine | **MPL-2.0** | Others can build on the API; improvements to it are shared (SlicerKit SK-20) |
| Packages that may leave the app: `PrinterKit`, `ProjectFormat`, `ForgeTokens`, `CaptureKit`, `ForgeAI`, `ForgeLocalModel`, `CatalogKit`, `Diagnostics` (in `forge-ios/Packages/` for now, D-35) | **MPL-2.0**, own `LICENSE` each | Same middle ground; PrinterKit becomes a public library later |
| Other app packages (`ForgeUI`, `ProjectStore`, `ModelViewer`, `DesignKit`, …) | AGPL-3.0 (the app's) | App code |
| `forge` code: Pi setup (`infra/pi`), tools | **MPL-2.0** (repo `LICENSE`) | Scripts others can reuse and improve |
| `infra/pi/klipper/printer.cfg` | **GPL-3.0-only** | Derived from Klipper's own config |
| forge-hub (`services/hub`, Phase 3) | **AGPL-3.0-only** | A network service: no hosted closed copies |
| Docs, specs (`spec/`), design tokens, domain icons, slicer profiles | **CC BY 4.0** | Anyone can build compatible tools, with credit |
| Forge Originals (our 3D models, D-33) | **CC BY-NC-SA 4.0** | Nobody sells our designs; usual on Printables and MakerWorld |
| Name, logo, app icon | Not licensed (all rights reserved) | The brand; forks rename. Pick a distinctive name before 1.0 ("Forge" is widely used) |

- **MPL-2.0 code** never contains AGPL-derived code: written from scratch. Every source file starts with an SPDX line (`// SPDX-License-Identifier: MPL-2.0`, or `AGPL-3.0-only`, `GPL-3.0-only`).
- **Copyright:** "the Forge authors" (git history); each author keeps their copyright.
- **Contributions:** SlicerKit's core, GCodeKit, PrinterKit, OrcaCore, PrusaCore and `forge`: DCO sign-off, no CLA; a contribution comes in under the license of the files it touches. The apps (`forge-ios`, `forge-android`) **and our own engine (D-32)**: the **Forge CLA** for outside contributions, so their code can be offered under other terms later (D-38). One CLA for both: a licence grant to the Forge project (the contributor keeps their copyright; no assignment), broad enough to relicense and sublicense. Text and signing tool: roadmap › launch track.
- **Going forward:** every new package, dependency, copied snippet, asset, or model gets its license checked against this table before it lands (rule in each repo's agent file), and a row in its repo's `third-party.json` (D-73).
- Not legal advice: talk to a lawyer before any commercial arrangement.

**Update (2026-12-10):** the native engine (D-32) is **MPL-2.0**, like SlicerKit's core: file-level copyleft, a patent grant, embeddable in closed apps and App Store builds, compatible with the AGPL apps. PrinterKit is published early as its own library (D-35). OrcaCore archives and SlicerKit's engine packages stay AGPL; their Android (Maven) and web (npm) packages carry the same split (D-40).

**Update (2026-12-10, Alex):** our own engine (D-32) is written from scratch with no third-party copyleft code, so the Forge authors hold its copyright and the apps can ship it in free, paid and store builds under MPL-2.0. Its contributions take the Forge CLA (question 19, answered 2026-12-10).

**Contribution terms per repo (Alex, 2026-12-10):** a CLA where the code might be sold or relicensed; the DCO where it's meant to stay open.
| Repo | Terms |
|---|---|
| `forge-ios`, `forge-android`, our own engine | **Forge CLA** (one text, a licence grant, contributors keep their copyright): [`CLA.md`](../../CLA.md), draft until a lawyer has read it |
| SlicerKit (core, GCodeKit, Orca and Prusa engine packages), OrcaCore, PrusaCore (Alex, 2026-12-26), `forge` | **DCO** (`Signed-off-by:`); SlicerKit is never sold, OrcaCore's changes go upstream |
| forge-hub, if it becomes the base of paid hosted services | Its own repo with the CLA, decided when that work starts |
Signing: CLA Assistant Lite (a GitHub Action; signatures stored in the repo), switched on before the first outside pull request can be merged.

**Update (2026-12-11, Alex): our own engine is AGPL-3.0 or commercial** (D-32), not MPL-2.0: the one place we restrict others more, on purpose. SlicerKit's core, GCodeKit and the other libraries stay MPL-2.0.

**Update (2026-12-11):** `ai/` (instruction and eval sets) and `design/templates/` are CC BY 4.0 like the rest of `design/`; `ForgeAI` is MPL-2.0 (D-51).

**Update (2026-12-11): third-party code and models for on-device AI** (D-51, forge-ios#42). Checked before they landed:
| What | Licence | Where | Notes |
|---|---|---|---|
| llama.cpp (ggml) b13146 | MIT | forge-ios `third_party/llama.cpp` (licence, version, build script); the XCFramework on forge-ios's `llama-b13146` release | Linked by the apps through `ForgeLocalModel`; MIT fits AGPL apps and any later commercial build |
| Qwen3.5 2B (Qwen team, Alibaba Cloud), Q4_K_M GGUF | Apache-2.0 | Downloaded on demand from forge-ios's `forge-model-1` release; never in git or the app binary | Licence text in the app's Licenses screen; Apache-2.0 allows redistribution and commercial use with the notice |
| Not taken: Llama 3.2, Gemma, LFM2.5 | Llama licence, Gemma terms, LFM Open License | — | Not Apache-2.0 or MIT |

**Update (2026-12-11):** wgpu and its dependencies (SlicerKit `gpu/`) are MIT or Apache-2.0, plus Zlib, ISC, CC0, Unlicense-or-MIT and BSD-2-or-MIT; Unicode-3.0 at build time only. Full list in SlicerKit `gpu/NOTICE.md`, since moved to sampo-3d (the update of 2026-12-23). sampo-3d's Rust readers likewise list theirs in sampo-3d `rust/NOTICE.md`.

**Update (2026-12-12): catalogue content** (D-33, forge-ios#106). `CatalogKit` (the catalogue layer behind Discover and Search) is MPL-2.0 like the other portable packages. Featured's first set lists nine models from [NASA 3D Resources](https://github.com/nasa/NASA-3D-Resources), which NASA describes as free and without copyright; NASA's media guidelines (no implied endorsement, no insignia) travel with each item as `terms`. The apps link to the files and download them from NASA's repository; nothing is re-hosted. Thingforge Originals are CC BY-NC-SA 4.0 as above. Rules for adding items: [`catalog/README.md`](../../catalog/README.md).

**Update (2026-12-12): problem reports** (D-60, forge-ios#115). `Diagnostics` is MPL-2.0, written from scratch. Its tests use four MetricKit payloads from ChimeHQ/Meter (BSD-3-Clause) as test data, kept with Meter's licence under `Packages/Diagnostics/Tests/DiagnosticsTests/Fixtures/third_party/meter/` and named on the Licenses screen; none of Meter's code is used.

**Update (2026-12-18): the geometry core** (D-61, D-55; [h3ckman/forge#262](https://github.com/h3ckman/forge/issues/262)). The geometry crates and generators in sampo-3d are MPL-2.0 like the rest of it, and the planned `DesignKit` is dropped. Checked before they land, from manifold-rust's `Cargo.lock` and crates.io: manifold-rust 0.19.9 (our fork, `h3ckman/manifold-rust`) Apache-2.0; clipper2-rust 2.0.4 **BSL-1.0** (permissive, no notice needed in binaries; accepted with Alex's approval of the plan that names it); manifold-rust's other dependencies (dashu-int, dashu-ratio, dashu-base, num-traits, num-modular, rustc-hash, rayon, crossbeam, static_assertions, rustversion, either, cfg-if, autocfg) MIT or Apache-2.0; rustybuzz MIT and ttf-parser MIT or Apache-2.0, with bytemuck (Zlib, Apache-2.0 or MIT), core_maths and libm (MIT) and the unicode-* crates (MIT or Apache-2.0, Unicode-3.0 data); schemars MIT; lyon MIT or Apache-2.0; UniFFI MPL-2.0, its dependencies MIT or Apache-2.0 (rustix and linux-raw-sys also offer Apache-2.0 with the LLVM exception). The full list goes in sampo-3d `rust/NOTICE.md` as they land.

**Update (2026-12-22): photo to 3D** ([h3ckman/forge#336](https://github.com/h3ckman/forge/issues/336); plan: [`photo-to-3d.md`](../plans/photo-to-3d.md)). Checked against their sources in research rounds 5 and 6 ([`research/photo-to-3d.md`](../research/photo-to-3d.md)):
| What | License | Notes |
|---|---|---|
| TripoSR, code and weights | MIT | Converted by us from the official weights; the notice travels with every pack |
| DINO ViT-B/16 weights (TripoSR's image reader) | Apache-2.0 | Notice travels with every pack |
| Apple's Vision foreground mask | Part of the system | The cut-out on iOS |
| Lux3D | Apache-2.0 | The Rust route's engine, through Alex's fork h3ckman/Lux3D |
| The Candle fork (FerrisMind, through h3ckman/candle) | MIT OR Apache-2.0 | Its WGSL shaders carry ggml's MIT license, which needs a notice |
| BiRefNet_lite, code and weights | MIT / MIT | The cut-out in the benchmark, and for the Rust route |
| `mcubes` | MIT | Marching cubes in Lux3D |
| `isomesh` | MIT OR Apache-2.0 | Isosurface extraction, if used |
| `forge-private` | Private and proprietary (all rights reserved, no license file) | Thingforge's private code and data: model pipelines in `models/`, `spikes/`, `data/` manifests, `skills/`; public repos may name it, never quote it |

**Excluded:** RMBG-1.4 and RMBG-2.0 (BRIA, non-commercial without an agreement), and so rembg's default model, which is RMBG-2.0; Pi3's and Pi3X's weights (CC BY-NC 4.0); VGGT-1B's weights (CC BY-NC 4.0; its separate gated Commercial checkpoint isn't checked). **Still to check before they ship,** at their sources: `image`, `safetensors`, `tokenizers`, `ash`, `gpu-allocator`, `pollster`, `futures-channel`, `smallvec`, and wgpu 29 as the Candle fork pins it; build-time tools that never ship (coremltools, PyTorch) are checked before the pipeline uses them.

**Update (2026-12-23): lychee** ([h3ckman/forge#353](https://github.com/h3ckman/forge/issues/353)). The kit's weekly run checks web links with [lychee](https://github.com/lycheeverse/lychee) 0.24.2 (MIT or Apache-2.0) through [lychee-action](https://github.com/lycheeverse/lychee-action) v2.9.0 (MIT or Apache-2.0), pinned in `.github/workflows/weekly-run.yml`. A CI tool only: it runs as its own process on GitHub's runners and never ships in a build.

**Update (2026-12-23, Alex): one checked license list per repo** ([D-73](D-73-one-license-list-per-repo.md), [h3ckman/forge#346](https://github.com/h3ckman/forge/issues/346)). This table stays the policy. "Going forward" now adds a row in the repo's `third-party.json`, and later updates link that row instead of restating a license. The wgpu crates this decision's update of 2026-12-11 placed in SlicerKit `gpu/NOTICE.md` moved with `gpu/` to ViewportKit, now sampo-3d, in [h3ckman/SlicerKit@8bd0355](https://github.com/h3ckman/SlicerKit/commit/8bd035566ee8d59eb298a8bba540f8b859a8d90a); they're listed in sampo-3d `rust/NOTICE.md`, "The renderer (spike)". How the lists work, and each repo's list: [`guides/licenses.md`](../guides/licenses.md).
