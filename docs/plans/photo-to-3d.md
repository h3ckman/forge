# Plan: photo to 3D, from our own TripoSR export to the app ([h3ckman/forge#336](https://github.com/h3ckman/forge/issues/336))

**Status:** accepted (Alex, 2026-12-22); the seam made official 2026-12-23 (D-09); step 2 released in Sampo3D 0.8.0, and taking the model's output without a copy in [0.9.0](https://github.com/h3ckman/sampo-3d/releases/tag/0.9.0); the trial waits on Alex's test photos · **Updated:** 2026-12-23

**Goal:** one photo of an object becomes a rough, printable mesh on the device, in 1.0, labeled honestly (D-51's update of 2026-12-22). TripoSR comes first, converted by us from its official MIT weights through a repeatable pipeline, behind one seam that later models (TripoSG first) plug into. The seam is decided (Alex, 2026-12-23; [D-09](../decisions/D-09-model-creation.md)): each platform runs the image model on its own accelerator (Core ML on iOS, LiteRT on Android), and Sampo3D, in Rust, does everything after the triplane. It's the making plan's track G ([`making-after-the-overhaul.md`](making-after-the-overhaul.md), question 6), under initiative [h3ckman/forge#54](https://github.com/h3ckman/forge/issues/54).

Facts live in the research, and this plan links them rather than repeating numbers: [`../research/photo-to-3d.md`](../research/photo-to-3d.md) (round 5, [round 6](../research/photo-to-3d.md#round-6-2026-12-22-the-rust-route-the-cut-out-private-downloads) and [round 7](../research/photo-to-3d.md#round-7-2026-12-23-the-rust-spikes-results-and-androids-hardware)) and [`../research/ai-models.md`](../research/ai-models.md) (U4). How the model works, stage by stage and in plain words, is in [`../design-pipeline.md`](../design-pipeline.md#how-photo-to-3d-works). Judgments marked [j] are the plan's.

## Alex's answer, and his changes
On 2026-12-22 Alex accepted question 6's recommendation: "I will take your recommendations but see my inline comments." His changes:
1. **The decoder runs inside Sampo3D on the GPU** (stage 3, "how solid is it here?"): "I like this idea, fold it in."
2. **A repeatable conversion, then a skill:** the six conversion steps "look good"; "After making it repeatable and flexible to adjust, we should make a SKILL for it."
3. **Then the bigger model:** "After we establish or repeatable, that is important, process... I'd like to try it out on this bigger model" (TripoSG, on M-series iPads).

**2026-12-23, the seam:** "Ok, you've convinced me then. Let's make that split official, and make it clear to everybody that is the seam and why it matters (so many Android vendors and hardware choices...)." (*Running stages 1–2*, below.)

His other notes, answered:
- **"Make sure these are next up in priority to be worked":** every issue below is Status Next and Gate 1.0 in the Project.
- **"Both now":** the conversion and Sampo3D's part start now, before the overhaul's switch-on; the app stays frozen until then. Sampo3D's work stays in new files, away from the fix pass, and its releases follow the fix pass's.
- **"Private forge-models":** the pipeline lives in a private repo, renamed `forge-private` and broadened by Alex on 2026-12-22 (below).
- **"What are the alternatives? Should we try to unify the platforms?":** *Running stages 1–2*, below.
- **"Ensure we establish repeatable performance tests, scripts, templates":** *Repeatable benchmarks*, below.
- **"Don't forget subagents, utilize them":** *Subagents*, below.
- **The hardware references** ("a super important reference for us to check going forward"): forge [`../platforms.md`](../platforms.md#hardware-references), and each new agent guide points there.

## The design
**The seam, split in two:**
- **The app's platform layer** cuts the object out (stage 0) and runs stages 1–2 (the image reader and the transformer), which turn the photo into a **triplane**: 3 planes × 40 channels × 64×64, about 1 MB at 16-bit [j] ([`../design-pipeline.md`](../design-pipeline.md#how-photo-to-3d-works)). Each platform runs stages 1–2 on its own accelerator: Core ML on iPhone and iPad (the Neural Engine, else the GPU), LiteRT on Android (the phone's NPU, else the GPU or CPU), the web later (*Running stages 1–2*).
- **Sampo3D, in Rust, on every platform,** takes the triplane and the decoder's weights:
  - **stage 3, the decoder,** as a wgpu compute shader, Sampo3D's first, with a CPU reference path for tests and for machines without a usable GPU, making a density grid of 192³ or 256³;
  - **surface extraction,** marching cubes or surface nets over a grid padded with empty space so the surface closes, written in Sampo3D itself ([h3ckman/sampo-3d#74](https://github.com/h3ckman/sampo-3d/pull/74), released in Sampo3D 0.8.0), so no crate is needed ([`../research/3d-memory-and-reuse.md`](../research/3d-memory-and-reuse.md));
  - **then** repair, the height the person asks for, and a flat base, reusing `Mesh::repaired`, `scaled` and the cut tools in `sampo3d-mesh`.
- **The decoder is the one exception** to the making plan's "inference stays on the platform side": TripoSR's decoder is about 0.1 MB ([`../research/photo-to-3d.md`](../research/photo-to-3d.md), §3).
- **The triplane is saved with the part, as its input,** like Raised Photo's depth map: "generators stay deterministic by saving model outputs as inputs". Re-meshing at another grid, threshold or height never reruns the model.
- **The model's output reaches Sampo3D without a copy** where memory is shared (Apple silicon): the host hands Sampo3D's decoder the buffer Core ML wrote, rather than its bytes. Small for a 1 MB triplane, large for TripoSG's grids (Alex, 2026-12-23: "We should do this"; [h3ckman/sampo-3d#94](https://github.com/h3ckman/sampo-3d/issues/94), [`../research/apple-silicon-ml.md`](../research/apple-silicon-ml.md#memory)). Built in [h3ckman/sampo-3d#95](https://github.com/h3ckman/sampo-3d/pull/95) and released in Sampo3D 0.9.0: 61 MB less peak memory for a 256³ grid in 32-bit floats, 67 MB in 16-bit.
- **Sampo3D also accepts a ready density or SDF grid** (a signed distance field: how far each point is from the surface, negative inside). A backend whose decoder is too big for a compute shader, such as TripoSG's, hands over a grid instead; surface extraction and everything after it stay shared.

## The model and its packages
- **One package for 1.0,** the same file on every iPhone and iPad: stages 1–2 as Core ML, with int8 weights and 16-bit math. No 4-bit: it loses thin parts ([§3](../research/photo-to-3d.md#3-ports-and-runtimes)). Android gets its own LiteRT package from the same cut when Android starts.
- **A floor, not tiers:** 8 GB iPhones (A17 Pro and later) and M-series iPads, matching [D-26](../decisions/D-26-device-floor.md)'s floor.
- **Checked by memory, not by model name:** at run time the available memory (`os_proc_available_memory`) must cover the model's measured peak plus a margin, the way forge-ios's `MemoryBudget` checks the language model. Devices below the floor see "needs a newer iPhone" instead of a download. Measured on Alex's 12 GB iPhone (2026-12-23), the limit is about 3.3 GiB without the increased-memory-limit entitlement and about 6.0 GiB with it, which the app takes ([`3d-memory.md`](3d-memory.md#measured-ioss-limit-on-a-12-gb-iphone-2026-12-23), question 9). The trial's numbers set the floor; the device map in [`../research/3d-memory-and-reuse.md`](../research/3d-memory-and-reuse.md#a2-a-device-hardware-map) ([h3ckman/forge#329](https://github.com/h3ckman/forge/issues/329)) sets the margin.
- **TripoSG is the second package,** for devices with enough memory (M-series iPads first), chosen the same way through forge-ios's `LocalModel.packs` and `forDevice`, if its own trial passes.
- **Delivery: Apple-hosted Background Assets packs, on demand,** private to TestFlight and App Store installs of our app, with no server and no secret in the app, and **no public fallback**, unlike the language model's GitHub release ([round 6, E](../research/photo-to-3d.md#e-downloading-big-models-privately-with-no-secret-in-the-app)). Development builds use Apple's local mock, `xcrun ba-serve`, or a file copied on. Android later: Google Play's packs.
  - **Uploading a pack to App Store Connect asks Alex first.** Once a version is live for external TestFlight or the App Store, it's public to every install there.
  - Apple doesn't document how pack downloads are authenticated, and a jailbroken device can copy a model; these ways stop casual downloading, not a determined owner. TripoSR's files can be rebuilt from the public weights anyway; privacy matters most for our own fine-tunes later.
- **What the pack holds:** stages 1–2 as Core ML, the decoder's weights in the form Sampo3D reads, SHA-256 checksums, and the notices (TripoSR MIT, DINO's weights Apache-2.0; D-23's update of 2026-12-22). It's never in the app: `docs/app/size.md`'s check in forge-ios also fails on `.mlpackage` and `.mlmodelc` files in the bundle.

## Running stages 1–2: each platform's own runtime (decided 2026-12-23)
Everything after the triplane is one Rust implementation in Sampo3D, and the conversion is one pipeline from one source of weights. Only the runtime for stages 1–2 differs by platform, and that's the seam ([D-09](../decisions/D-09-model-creation.md), update of 2026-12-23):
- **iPhone and iPad:** Core ML, on the Neural Engine, else the GPU. It's part of iOS, so it costs the app nothing in size.
- **Android, when it starts:** LiteRT, on the phone's NPU through Qualcomm's or MediaTek's accelerator (Google Tensor compiled ahead of time), falling back to the GPU or CPU. ExecuTorch's Qualcomm backend is the alternative.
- **The web, later:** its own runtime, chosen then.

**Why** (the numbers are in [research round 7](../research/photo-to-3d.md#round-7-2026-12-23-the-rust-spikes-results-and-androids-hardware)):
- **The Rust route is parked.** The spike ([h3ckman/sampo-3d#73](https://github.com/h3ckman/sampo-3d/issues/73), merged in [h3ckman/Lux3D#3](https://github.com/h3ckman/Lux3D/pull/3)) runs TripoSR end to end in Rust on wgpu and matches PyTorch, but Candle's matrix kernels reach a small share of the GPU's peak; hand-written kernels might match Core ML on the GPU, never the Neural Engine, would add 9.5 MB to the app, and would need tuning for every GPU vendor. Its timings are provisional (a loaded Mac); its ratios and code findings stand.
- **Android is many vendors, GPUs and drivers:** GPU matrix units on the newest Adreno only, slower with them on Mali, no 16-bit math on Adreno in wgpu 31, engines tuned per vendor, and the NPU through LiteRT well ahead of the GPU.
- **So the fast, maintained path on each platform is that platform's own runtime,** and the shared Rust work is what really is the same everywhere: one small decoder plus the geometry.

**What changes:**
- **The move of our Candle fork to wgpu 31** (the spike's stop iii) is deferred, with no date; it matters again only if a Rust route returns for Android or the web.
- **The device trial** ([h3ckman/forge-ios#409](https://github.com/h3ckman/forge-ios/issues/409)) confirms Core ML on the devices, with the Neural Engine on and on the GPU only, rather than racing routes. Its memory target stays a peak well under 1 GB on an 8 GB iPhone, next to the app and the 3D view [j].
- **The options weighed on 2026-12-22,** for the record: (A) each platform's own runtime, now the seam; (B) one runtime everywhere, such as LiteRT, ONNX Runtime or ExecuTorch, whose library would go in the app against 13.4 MB of headroom (forge-ios `docs/app/size.md`); (C) everything in Sampo3D on wgpu, the parked Rust route ([round 6, A and B](../research/photo-to-3d.md#a-triposr-in-rust-on-wgpu)).

## The cut-out (stage 0)
- **Apple's Vision foreground mask for iOS in 1.0:** part of the system, nothing to download.
- **BiRefNet_lite (MIT code and weights) in the benchmark,** as its own stage-0 runner, so every trial photo is meshed from both cut-outs and we learn whether mask quality matters. Android's cut-out is chosen when Android starts ([round 6, D](../research/photo-to-3d.md#d-background-removal-for-the-cut-out)).
- **Never** rembg's default model, RMBG-1.4 or RMBG-2.0: all non-commercial ([round 6, D](../research/photo-to-3d.md#d-background-removal-for-the-cut-out)).

## Repeatable benchmarks
One harness in `forge-private`'s `models/` folder, for every model and every route:
- **A fixed set of about 20 photos taken by Alex,** on a local disk with checksums in a manifest, never in git: figurines, toys, mugs, shoes, plants and tools, with a few hard on purpose (thin parts, reflective, see-through, busy backgrounds). Taken in Apple's [Reference Image](https://support.apple.com/en-us/128064) mode where it's available: the signed originals prove the photos are Alex's own and unaltered, and each photo comes in two versions (processed and flatter), so the benchmark also learns whether Apple's processing helps.
- **A benchmark spec,** JSON Schema with an example (contract first): the model and route (PyTorch reference, Core ML on the Neural Engine, Core ML on the GPU only; LiteRT when Android starts), the device, the grid size, and the metrics: time per stage, peak memory, closed mesh or not, distance from the golden mesh.
- **Runs in PerfKit's run format** ([`perfkit.md`](perfkit.md), [D-54](../decisions/D-54-benchmarks-on-existing-tools.md)): one run, device, subject, variant and metrics with units, judged against a budget and a baseline; only the photo-specific metrics sit on top. Our harness is PerfKit's first real user, written so PerfKit can take over its generic part. Whether to start PerfKit itself now is a separate call for Alex.
- **One runner per route,** golden outputs from the PyTorch reference, and a report template for forge-ios `docs/reports/ai/`.

## `forge-private`, the forks and the skills
**`forge-private`** ([h3ckman/forge-private](https://github.com/h3ckman/forge-private), named `forge-models` until 2026-12-22) holds Thingforge's private code and data: `models/` (one pipeline per model: convert, compare, benchmark, release; golden-data manifests; the benchmark harness; later our own fine-tunes), `spikes/` (private experiments), `data/` (manifests of private data sets) and `skills/`, each folder with its own short guide linked from the root `AGENTS.md`. `forge-business` keeps the private words and numbers; `forge-private` holds the private code and data. Its rules:
- private, with no license file while it stays private; public repos and docs may name it, never quote it, as with `forge-business`;
- no weights, models or golden data in git;
- licenses checked against D-23 before anything is used;
- CI on a private repo is billed, so conversions and benchmarks run on the Mac;
- its work is tracked in forge-ios issues until it joins `track.py`'s family and the kit, which are forge's and Manager · Kit's to change.

**The forks:** h3ckman/TripoSR (pinned source of the model), h3ckman/Lux3D and h3ckman/candle (the parked Rust route; the spike's work is merged in h3ckman/Lux3D).
- **Each fork holds its agent guide plus small changes by PR into the fork:** the Rust spike's TripoSR-only build in h3ckman/Lux3D only, which points at h3ckman/candle at the same revision; h3ckman/candle itself is unchanged, and its move to wgpu 31 is deferred; MPS or CPU fallbacks in h3ckman/TripoSR.
- **Pipelines, benchmarks and data live in `forge-private`** (`models/`), which pins each fork at a commit.
- **Nothing goes upstream.**
- Each fork's guide is `AGENTS.md`, linked from `CLAUDE.md`, and points to the hardware references. TripoSR's is merged ([h3ckman/TripoSR#1](https://github.com/h3ckman/TripoSR/pull/1)).

**The skills,** in `forge-private`'s tool-neutral `skills/` folder: `convert-model` (the conversion: the cut, the export and quantization, the golden comparison, the device check, the release) and `bench-model` (running the benchmarks and writing their report). Both start as outlines with each command marked not built yet; step 1 fills them in, and step 3b makes `convert-model` the finished, repeatable skill.

## Steps, in order
| # | Step | Issue | State |
|---|---|---|---|
| 0 | Agent guides: `forge-private` (with its skills' outlines) and the three forks | [h3ckman/forge#336](https://github.com/h3ckman/forge/issues/336) | done: [h3ckman/TripoSR#1](https://github.com/h3ckman/TripoSR/pull/1), [h3ckman/forge-private#1](https://github.com/h3ckman/forge-private/pull/1), [h3ckman/Lux3D#1](https://github.com/h3ckman/Lux3D/pull/1), [h3ckman/candle#1](https://github.com/h3ckman/candle/pull/1) (its Actions turned off, Alex, 2026-12-22), and the rename to `forge-private` in each; `forge-private`'s folder layout with a guide per folder ([h3ckman/forge-private#3](https://github.com/h3ckman/forge-private/pull/3)) and its training contract ([h3ckman/forge-private#4](https://github.com/h3ckman/forge-private/pull/4)) |
| 1 | The conversion pipeline in `forge-private`'s `models/`, pinned to h3ckman/TripoSR: set up; cut at the seam (photo → triplane, triplane + points → density); Core ML with int8 weights and 16-bit math; compare against the original on about 20 photos; check on a device; publish the pack. Golden outputs (triplanes and density grids) for Sampo3D's tests | [h3ckman/forge-ios#408](https://github.com/h3ckman/forge-ios/issues/408) | in progress (started 2026-12-22) |
| 2 | Sampo3D: the decoder compute shader and CPU reference, surface extraction, the printable chain, triplane and grid inputs, tested against the golden outputs on macOS and Linux; a minor release. It starts on the triplane format and the surface step, which don't need the golden files | [h3ckman/sampo-3d#72](https://github.com/h3ckman/sampo-3d/issues/72) | done: the mesh chain merged in [h3ckman/sampo-3d#74](https://github.com/h3ckman/sampo-3d/pull/74), checked against PyTorch on 13 photos, and released in [Sampo3D 0.8.0](https://github.com/h3ckman/sampo-3d/releases/tag/0.8.0) (2026-12-23) |
| 2b | The Rust spike on h3ckman/Lux3D and h3ckman/candle, four stops, each useful if the next fails: (i) build on the Mac with wgpu on Metal, weights from a local path, a TripoSR-only build, parity checked against the golden outputs; (ii) 16-bit and one stage at a time, memory measured; (iii) the move to wgpu 31; (iv) an iOS build handed to the trial. Never RMBG-2.0; a short report on the issue | [h3ckman/sampo-3d#73](https://github.com/h3ckman/sampo-3d/issues/73) | parked (2026-12-23): stops i, ii and iv merged in [h3ckman/Lux3D#3](https://github.com/h3ckman/Lux3D/pull/3); stop iii deferred, no date ([round 7](../research/photo-to-3d.md#round-7-2026-12-23-the-rust-spikes-results-and-androids-hardware)) |
| 3 | The measured trial: a debug-only harness on Alex's 8 GB iPhone and an M-series iPad, about 20 photos, grids of 192 and 256, Core ML with the Neural Engine on and on the GPU only (on the A20 too, whose GPU has matrix units); first runs and warm runs timed apart, since the Neural Engine sleeps after 6–12 s idle ([`../research/apple-silicon-ml.md`](../research/apple-silicon-ml.md)); report in forge-ios `docs/reports/ai/`. **A gate:** it fits and is fast enough, or the plan changes | [h3ckman/forge-ios#409](https://github.com/h3ckman/forge-ios/issues/409) | not started |
| 3b | The `convert-model` skill, once the process is repeatable and has been adjusted at least once | [h3ckman/forge-ios#408](https://github.com/h3ckman/forge-ios/issues/408) | not started |
| 4 | TripoSG through the same process, on M-series iPads, with its own trial; Vision's mask replaces its non-commercial background remover, and it hands Sampo3D an SDF grid. It starts with Alex forking TripoSG | [h3ckman/forge-ios#410](https://github.com/h3ckman/forge-ios/issues/410) | not started |
| 5 | The feature: the seam, the Vision cut-out, the download and memory check, Create's photo entry, the honest label, the triplane saved with the part. The last making track, after the smaller G5 | [h3ckman/forge-ios#411](https://github.com/h3ckman/forge-ios/issues/411) | not started |
| 4b | The LiteRT export for Android, from the same cut and golden outputs, when Android starts | to open | not started |
| 6 | Docs: research rounds 6 and 7, this plan, D-09, D-23 and D-51, the explainer, the hardware references | [h3ckman/forge#336](https://github.com/h3ckman/forge/issues/336) | in progress |

Steps 1 and 2 build in parallel within the limits (ten sessions building at once across the Mac, 20 GB free). Issues 408, 409 and 411 are in forge-ios's "Forge 1.0" milestone.

**Keeping it current:** at each step's start and landing, its issue moves through `track.py`, and this table, the making plan's track G, the roadmap's 1.0 item and [h3ckman/forge#323](https://github.com/h3ckman/forge/issues/323) get their state lines.

## Subagents
Every child splits bounded pieces off to subagents: license scans, parity checks against the golden outputs, cold reads of briefs, reviews at a SHA, and research questions. They run in parallel and keep the child's own context small. Round 6's five reports came from research subagents.

## How we'll know it's done
- The pipeline rebuilds the pack from the official weights with one command, and its comparison against the PyTorch golden outputs passes.
- Sampo3D's tests mesh the golden triplanes into closed meshes on macOS and Linux, on the GPU and the CPU reference.
- The trial's report in forge-ios `docs/reports/ai/` confirms Core ML on the devices with time per stage, peak memory and the share of closed, printable meshes, and D-09's seam holds.
- Photo to 3D ships in 1.0 behind its seam, downloaded from an Apple-hosted pack, with no public copy.
- TripoSG has had its own trial on the same benchmark.

## Sources
- The research: [`../research/photo-to-3d.md`](../research/photo-to-3d.md), round 5 (§1 TripoSR, §3 ports, §4 quality) and [round 6](../research/photo-to-3d.md#round-6-2026-12-22-the-rust-route-the-cut-out-private-downloads) (A the Rust route, B Lux3D and the Candle fork, C Lux3D's models and dependencies, D the cut-out, E private downloads) and [round 7](../research/photo-to-3d.md#round-7-2026-12-23-the-rust-spikes-results-and-androids-hardware) (the Rust spike's results, Android's hardware); [`../research/ai-models.md`](../research/ai-models.md), U4; [`../research/3d-memory-and-reuse.md`](../research/3d-memory-and-reuse.md) (each platform's memory limits, the device map, wgpu 31 and memory).
- The papers: [TripoSR](https://arxiv.org/abs/2403.02151), [LRM](https://arxiv.org/abs/2311.04400).
- The app: forge-ios `docs/features/ai.md` (*Delivery*, *Memory*) and `docs/app/size.md`.
- The decisions: D-09 (updates of 2026-12-22 and 2026-12-23), D-23 and D-51 (2026-12-22); D-24, D-26, D-54.
