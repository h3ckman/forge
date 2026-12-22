# Plan: making things after the UI overhaul's switch-on ([h3ckman/forge#323](https://github.com/h3ckman/forge/issues/323))

**Status:** Draft (started 2026-12-21) · answered; question 5 waits on Apple's steps, and photo-to-3D's backend on Alex's answer to question 6's recommendation (research round 5, [h3ckman/forge#330](https://github.com/h3ckman/forge/issues/330), is in) · **Updated:** 2026-12-22

**Goal:** when the UI overhaul is switched on, the next making work (the rest of G3, the SCAD track, G6, AI in Create, a smaller G5, and photo to 3D last) starts the same day, in the order Alex picked, with AI placed where the model research ([`../research/ai-models.md`](../research/ai-models.md), [h3ckman/forge#322](https://github.com/h3ckman/forge/issues/322)) shows it fits. Facts live in the research; the judgments marked [j] are the plan's.

## Where it stands (2026-12-22)
- **Generators** ([`generators.md`](generators.md)): G0, G1 and G4's first version are done. G2's parity generators and G7's mesh tools are in Sampo3D 0.6.0 ([h3ckman/sampo-3d#55](https://github.com/h3ckman/sampo-3d/issues/55)). The app's switch to them is the overhaul's [Phase 3](ui-overhaul/phase-3.md) step 2c ([h3ckman/forge-ios#377](https://github.com/h3ckman/forge-ios/issues/377)), and G8 is its step 2d.
- **Phase 3:** 2a (Sampo3D 0.5.0 and 0.6.0), 2a′ (the seven shape Originals as Basic Shape presets, [h3ckman/forge#320](https://github.com/h3ckman/forge/pull/320)) and 2b ([h3ckman/forge-ios#396](https://github.com/h3ckman/forge-ios/pull/396), [h3ckman/forge-ios#399](https://github.com/h3ckman/forge-ios/pull/399), [h3ckman/forge-ios#402](https://github.com/h3ckman/forge-ios/pull/402)) are done, and so is step 2: the app's 3D runs on Sampo3D ([h3ckman/forge#328](https://github.com/h3ckman/forge/pull/328)). Then Alex's device pass, the fix and docs passes, the switch-on and the ship check.
- **G3 in part** ([h3ckman/forge-ios#382](https://github.com/h3ckman/forge-ios/pull/382)): the shelf, the editor from the manifest, the font picker, *Save* and *Print…*. Waiting for the switch-on: presets, reopening a saved model, the typing page's picker, the camera's Part, AI fill, Discover's *Customize*, Search results.
- **SCAD** ([`scad-engine.md`](scad-engine.md), D-69): S0 landed in [h3ckman/sampo-3d#41](https://github.com/h3ckman/sampo-3d/pull/41) and the S1 plan in [h3ckman/sampo-3d#43](https://github.com/h3ckman/sampo-3d/pull/43) (answer 2, tracked on [h3ckman/sampo-3d#44](https://github.com/h3ckman/sampo-3d/issues/44)); S1 starts on Alex's word.
- **AI** (D-51): `create.fill-generator` exists as an instruction set but isn't wired into the app (G3's AI fill). The on-device model is Qwen3.5 2B (picked 2026-12-11); [h3ckman/forge-ios#384](https://github.com/h3ckman/forge-ios/issues/384) (llama.cpp b13146 to b13526, evals re-run) is open. Photo to 3D (P4) is in 1.0 since 2026-12-22, on the device, as the last making track (answer 6).
- **Records brought into line:** [h3ckman/forge#265](https://github.com/h3ckman/forge/issues/265)'s checklist now follows Alex's 2026-12-20 "Yes, retire them"; the Fit Test leaves G5 (answer 3); D-61's 2026-12-19 order (SCAD ahead of G5) stands (answer 1).

## What Phase 3 leaves for after the switch-on
- **G7's other half:** its `CoreKernel`, which turns the AI's `csg-program` into geometry, waits (Phase 3's ruling 2). The SCAD plan's decision 11 compiles `csg-program` format 2 and SCAD into one CSG tree, `sampo3d-csg`, at S1. Until then `create.csg-program` is checked only for its bounding box (`BoundsKernel`). [j] Track B is therefore also the runtime for the AI's free-form parts.
- **The overhaul's leftovers** wait in [h3ckman/forge-ios#393](https://github.com/h3ckman/forge-ios/issues/393) (reading a caliper's display, the credit-card scale, Check Fit in AR, a daily Featured list, estimates, Handoff, the printer-model catalog, and others). They aren't making work but compete for the same weeks; Alex picks them item by item at the switch-on.
- **Four Originals name G5 generators that don't exist** (the Fit test, the Gridfinity ones and Condition rings). They stay prebuilt downloads until a generator makes them (Phase 3's decision 3); the Fit test Original stays one for good (answer 3).
- **Big meshes on the device**, which bear on image-to-3D output and dense scans: reading a million-triangle STL peaks at 281 MB ([h3ckman/sampo-3d#69](https://github.com/h3ckman/sampo-3d/issues/69)); `ViewportSnapshot`'s memory ([h3ckman/sampo-3d#63](https://github.com/h3ckman/sampo-3d/issues/63)); adding a large mesh blocks the main actor ([h3ckman/sampo-3d#64](https://github.com/h3ckman/sampo-3d/issues/64)).
- **For any sampo-3d track:** its ruleset requires only the release-note check, so `--auto` merges even with red Rust or Swift jobs ([h3ckman/sampo-3d#59](https://github.com/h3ckman/sampo-3d/pull/59) merged with [h3ckman/sampo-3d#61](https://github.com/h3ckman/sampo-3d/issues/61)'s crash): wait for green. After each release, SwiftPM's manifest cache can serve the old binary ([h3ckman/sampo-3d#70](https://github.com/h3ckman/sampo-3d/issues/70)).

## What the model research changes
The facts, with their sources and strength marks, are in [`../research/ai-models.md`](../research/ai-models.md) and its [catalog](../research/ai-models-catalog.md); each line here names the section.
- **AI fill (track A) stays on Qwen3.5 2B until our evals say otherwise** (U1). Newer permissive 2–4B models claim higher tool-calling scores only in vendor-run tests. [j] One bake-off on `create.fill-generator`, with [h3ckman/forge-ios#384](https://github.com/h3ckman/forge-ios/issues/384)'s llama.cpp bump, settles it under D-51's rule (the evals are the spec).
- **iOS 27 changes D-51's provider picture** (U1, U9): `LanguageModelExecutor` lets our llama.cpp model answer through Foundation Models' session API, and Apple's Private Cloud Compute model is open to third-party apps behind a managed entitlement. [j] That's a private "larger model" tier for `create.csg-program` and SCAD's S5, which today need the person's own Claude key.
- **SCAD's AI, S5 and S6** (U3, "Training our own"): no leaderboard ranks OpenSCAD, no permissively licensed real-world OpenSCAD corpus exists, and 94.3% of the Apache-2.0 Zero-To-CAD programs use an operation beyond mesh CSG. [j] S6's training data has to be made, and translating CadQuery into our CSG tree serves only a small share (question 9).
- **G6 gains a cheap on-device option** (U5): Apple's Core ML build of Depth Anything V2 Small (Apache-2.0). [j] A relief from any photo fits beside Lithophane, with the depth map saved as an input, as Image Print saves its mask, so the rebuild stays the same on every platform (D-61).
- **Image-to-3D (P4): nothing on the device is measured yet** (U4): trellis.cpp (MIT) runs MIT-licensed weights on a Mac's Metal in about 9 minutes with a 5.6 GB peak, and its image encoder's license (DINOv3) has banned uses; TripoSR (MIT) has community Core ML ports with no published iPhone figures. FLiTo, ActionMeshV2 and grog3d are research or non-commercial only. Every route still needs our repair.
- **Native CAD and scans** (U7, U8): every learned B-rep generator is non-commercial, unlicensed or GPL; nothing learned for scans fits a device, so G7's Rust mesh tools stay the answer. OCCT is a runtime, not a model: see *Exact CAD later*.
- **Runtimes** (U9): inference stays on the platform side (Core ML or Core AI and llama.cpp on iOS, LiteRT on Android). [j] Generators stay deterministic by saving model outputs (masks, depth maps) as inputs.

## The tracks after the switch-on
| Track | What | Repo | Needs | Size |
|---|---|---|---|---|
| A. G3's rest | Presets, reopen, the typing page's picker, the camera's Part, AI fill, *Customize*, Search | forge-ios | The switch-on | M |
| B. SCAD S0 → S2 | Land S0, the engine core with `sampo3d-csg` (also G7's `CoreKernel` for `csg-program`), the first slice on the iPhone | sampo-3d | Nothing in the app | S, L, M |
| C. SCAD S3, S5 | SCAD in the app on G3's form; the AI writes SCAD on larger models | forge-ios, forge `ai/` | A and S2 | M–L, M |
| D. G6 Pictures | Lithophane, Image Print, and Raised Photo, a relief from on-device depth (core in sampo-3d; crop, backlit preview and the depth model in forge-ios) | sampo-3d, forge-ios | The photo picker (Phase 3's ruling 3) | M, L |
| E. A smaller G5 | Box, Gridfinity Bin, Mini Bases; which of them stay Rust once SCAD runs | sampo-3d, forge | B's S2 | M |
| F. AI models | The small-model bake-off on `create.fill-generator` (adding Qwen4's small sizes when they ship), then our own fine-tunes (answer 4); our model behind `LanguageModelExecutor`; the PCC model on `create.csg-program` | forge-ios, forge `ai/` | The PCC entitlement (Alex); B's S1 for real geometry from `csg-program` | S–M |
| G. Photo to 3D (P4) | In 1.0, the last making track: one photo in, a rough mesh out, on the device, labeled honestly, then Sampo3D's repair and scaling before the plate. Backends swap behind one seam, first TripoSR through our own Core ML export. A measured trial on the device right after the switch-on checks it | forge-ios, sampo-3d: the model in the app's platform layer, the meshing and repair in Sampo3D (recommended; waits for Alex) | Alex's answer to question 6; the trial; after the smaller G5 | M–L |
| H. OCCT trial | The time-boxed trial below, widened to OCCT built from the Rust core for iOS and Android | a throwaway branch, measured in our app | The switch-on | S–M |

Two tracks can run side by side in sampo-3d when their files don't overlap (the SCAD crates and the generators), with one release cadence.

## Questions for Alex
1. **The order after the switch-on.** *Options:* (a) G3's rest with AI fill, and SCAD S0–S2 alongside in sampo-3d; then G6; then SCAD in the app with the AI writing SCAD; then a smaller G5. (b) Phase 3's proposal: G5, then G6, then SCAD. *Costs:* (a) gets AI and SCAD's long tail working first, but the simple generators come last; (b) ships familiar parts sooner but builds Rust generators SCAD could carry, and goes against D-61's update of 2026-12-19. *Recommendation:* (a). *If no answer:* (a), which is what D-61 already says. The overhaul's leftovers in [h3ckman/forge-ios#393](https://github.com/h3ckman/forge-ios/issues/393) aren't part of this order; Alex picks from that list item by item at the switch-on, alongside track A.
2. **Who picks up the SCAD drafts** ([h3ckman/sampo-3d#41](https://github.com/h3ckman/sampo-3d/pull/41), idle since 2026-12-20). *Recommendation:* a new engineer session under this effort, starting now in sampo-3d, apart from Phase 3's files, that first recovers the two commits that exist only on one Mac ([h3ckman/sampo-3d#44](https://github.com/h3ckman/sampo-3d/issues/44)). *Cost:* a build slot shared with Phase 3. *If no answer:* it waits for the switch-on.
3. **The Fit Test, now that fit is a type and printing error is the slicer's calibration's.** *Recommendation:* drop it from G5. The Fit test Original stays a prebuilt download either way (Phase 3's decision 3). *If no answer:* G5 goes without it.
4. **Our own on-device model** (revised after round 4). *Recommendation:*
   1. A bake-off on our `create.fill-generator` evals picks the base among Qwen3.5 2B and five Apache-2.0 newcomers, with [h3ckman/forge-ios#384](https://github.com/h3ckman/forge-ios/issues/384)'s llama.cpp bump after the freeze.
   2. A first fine-tune of that base for filling generators, on the Mac with MLX-LM: small and cheap.
   3. The same base fine-tuned for SCAD once S1 can check programs (question 9).

   *Qwen4 (checked 2026-12-22):* Qwen4-35B-A3B (Apache-2.0, 2026-12-03) is a post-trained model, not a base: 35B parameters with 3B active, far past the ~3.3 GiB an app gets on an 8 GB iPhone even at 4 bits, and its card names no smaller sizes yet. Round 5 ([h3ckman/forge#330](https://github.com/h3ckman/forge/issues/330)) looks for small Qwen4-derived models and checks it as S6's data writer on the Mac; the bake-off adds Qwen4's small sizes when they ship.

   *Round 5 (2026-12-22):* no small Qwen4 exists yet; the nearest is a 9B pruned version at 5.2 GiB, and the app's llama.cpp pin already runs Qwen4's architecture ([*U1 and U3, round 5*](../research/ai-models.md#u1-and-u3-round-5-2026-12-22-qwen4)).

   Delivery goes through llama.cpp's GGUF, since no tool names a Core ML export. *Cost:* Mac time; no GPU rental without Alex's OK. *If no answer:* Qwen3.5 2B stays until the bake-off runs after the switch-on.
5. **Apple's Private Cloud Compute model as the larger-model tier** (revised after round 4).
   - *Facts:* access needs three things: Small Business Program enrollment, fewer than 2 million first-time downloads, and the managed entitlement `com.apple.developer.private-cloud-compute`, requested from Apple's PCC page. Leaving the program or passing the threshold gives 6 months to migrate. There are per-person daily limits (unpublished), and "expanded access" will carry a fee.
   - *Recommendation:* Alex requests the entitlement once Apple's conditions are met. PCC becomes the default larger tier, with the person's own key kept working because of the exit clause and the limits (D-51 and D-10 updated then).
   - *If no answer:* the larger tier stays the person's own key.
6. **Photo to 3D on the device** (revised after round 4; answered 2026-12-22).
   - *Facts:* no fully on-device route has been measured.
     - TripoSR (MIT, 0.42B) has community Core ML ports at 411 MB (int8) and 240 MB (int4), with no published iPhone figures.
     - trellis.cpp has no iOS build; its smallest geometry set is about 2.63 GB at Q4.
     - Apps get about 3.3 GiB on an 8 GB iPhone (about 6 with the increased-memory entitlement), and about 16 GiB on a 16 GB M4 iPad with it [community].
     - FLiTo's code is usable but its weights aren't, and retraining would take about 128 H100s for 20 days on per-object-licensed data.
   - *Course (Alex, 2026-12-22):* photo to 3D is in 1.0, on the device, with rough results allowed and labeled honestly. It's the last making track, after the smaller G5; the measured trial on the device stays right after the switch-on, so the backend is known before the build.
   - *One seam, "photo in, mesh out":* the backends are interchangeable, so no single repo is locked in. TripoSR-class models are the first candidates; larger models on M-series iPads and opt-in cloud routes come later (D-24, D-51). Where the seam lives is in the recommendation below (waits for Alex).
   - Every result goes through Sampo3D's repair and scaling before it reaches the plate. No FLiTo retraining.
   - The deeper TripoSR analysis (the model, its forks and ports, mesh quality for printing) and the other fast single-image models are round 5 ([h3ckman/forge#330](https://github.com/h3ckman/forge/issues/330)); Alex's fork is [h3ckman/TripoSR](https://github.com/h3ckman/TripoSR). The trellis.cpp license stack and DINOv3's banned uses go into D-09 and D-23 when the backend is chosen.
   - *Round 5 (2026-12-22):* TripoSR (MIT) is still the only permissive model small enough for a phone, and nobody has published a phone run of it. Upstream has been dormant since 2024, and Alex's fork is identical to it. Its preprocessing calls rembg's default model, BRIA's RMBG-2.0, which needs a paid agreement for commercial use. A community census of 97 outputs found none watertight, and Sampo3D has no step yet that turns a density field into a surface. Details: [`../research/photo-to-3d.md`](../research/photo-to-3d.md).
   - *Recommendation (manager, 2026-12-22; waits for Alex):*
     1. **First backend: TripoSR, exported by us.** We convert the official MIT weights ourselves to Core ML at int8 (about 411 MB, downloaded on demand like the depth model), with the conversion script and the built model published as a release of Alex's fork, [h3ckman/TripoSR](https://github.com/h3ckman/TripoSR), as `forge-model-1` is for the language model. No community upload ships, and no int4: it loses thin parts.
     2. **Where the seam lives: split in two.** The model runs in the app's platform layer (Core ML on iOS now; LiteRT or ONNX Runtime on Android later, from the same weights) behind one interface: a cut-out photo in, a density grid out. Everything after it lives in Sampo3D, in Rust, so every platform makes the same mesh from the same grid: surface extraction, repair, scaling to the height the person asks for, and a flat base.
     3. **Sampo3D gains surface extraction** (marching cubes or surface nets over a padded grid, so the surface comes out closed [j]), feeding its existing repair.
     4. **Background removal: Apple's Vision foreground mask** (iOS 17 and later), never rembg's default model, which isn't licensed for commercial use. On Android later: MediaPipe's Interactive Segmenter (Apache-2.0) or BiRefNet-lite (MIT).
     5. **Later backends behind the same seam:** TripoSG (MIT; better shapes, heavier; its own background remover is non-commercial and must be replaced) on M-series iPads, and opt-in cloud routes. **Left out by their licenses:** Stable Fast 3D and SPAR3D (a revenue cap, and a ban on training models with their outputs), Hunyuan3D (excludes the EU, the UK and South Korea), and OpenLRM, FLiTo and SHARP (non-commercial).
     6. **The measured trial right after the switch-on:** our int8 export on an 8 GB iPhone and an M-series iPad, measuring time, peak memory, and how often our meshing gives a closed, printable mesh across about 20 photos, at grids of 192 and 256.

     *If no answer:* the trial runs as in 6, and the rest stands as the draft course.
7. **A relief from a photo in G6: Raised Photo.** *Recommendation:* yes, as a G6 generator, with the depth map saved as an input. *Cost:* one more generator and Apple's 50 MB Core ML model, downloaded on demand. *If no answer:* G6 stays at Lithophane and Image Print.
8. **Landing this.** *Recommendation:* once Alex has answered, one docs-only PR in forge lands the research and this plan, and fixes [h3ckman/forge#265](https://github.com/h3ckman/forge/issues/265)'s checklist. *If no answer:* both stay drafts.
9. **Where S6's training data comes from.** No commercially licensed OpenSCAD data exists, and 94% of Zero-To-CAD-1m's CadQuery programs use fillets, chamfers, shells, lofts, sweeps or splines, which our CSG tree can't express. *Options:*
   - (a) Zero-To-CAD's own method once S1 runs: an Apache-licensed model (gpt-oss-120b, as they used) writes OpenSCAD in a loop, our engine checks every program, and we fine-tune Qwen3.5 0.8B or 2B on the result. Round 5 adds Qwen4-35B-A3B (Apache-2.0, no term against training on its outputs, about 24 GB resident at 4 bits on one tester's Mac) as a writer to test beside gpt-oss-120b, picked by how many of its programs our engine accepts ([*U1 and U3, round 5*](../research/ai-models.md#u1-and-u3-round-5-2026-12-22-qwen4)).
   - (b) Translate the roughly 6% of Zero-To-CAD-1m that fits our CSG tree.
   - (c) Run CadQuery's model on the device with OpenCASCADE.

   *Costs:* (a) needs S1 first, and GPU time (Zero-To-CAD's 2B took 16 H100s for 3 epochs); a pilot on the Mac comes first, with no spending without Alex's OK. (b) is small and skews to simple shapes. (c) brings a large C++ kernel and leaves the Rust core.

   *Round 4 on OCCT from Rust:*
   - No crate builds OCCT for iOS or Android today. cadrum's prebuilt kernels are desktop and WASM only, and its `source` build is untested on phones. OCCT's guide covers Android; OCCTSwift and OpenShape3D show iOS works.
   - A trimmed OCCT is about 74 MB per architecture for modeling and about 140 MB with STEP, as static libraries, and OpenShape3D's whole App Store download is 56.8 MB.
   - The relink route in practice is open source plus a build script, which matches ours.

   *Recommendation, and Alex's answer (2026-12-22):* (a), as a pilot once S1 runs. Widen question 10's trial to build OCCT from the Rust core for iOS and Android, measured inside our app. If it works, Zero-To-CAD's data and model open a second, exact-CAD route. *If no answer:* (a), and the trial stays as approved.
10. **A time-boxed OpenCASCADE trial after the switch-on, widened on 2026-12-22 to OCCT built from the Rust core for iOS and Android, measured inside our app.** Measure an iPhone build's size after trimming, memory, fillet and boolean times on about 20 Zero-To-CAD programs, and STEP onto the plate (*Exact CAD later*, below). *Cost:* a day or two in its own session. *Recommendation:* yes, after the switch-on. *If no answer:* B-rep stays "later", unmeasured.

## Alex's answers (2026-12-21 and 2026-12-22)
1. **Order:** "Do: a." The rest of G3 with AI fill, with SCAD S0–S2 alongside in sampo-3d; then G6; then SCAD in the app with the AI writing SCAD; then a smaller G5; then photo to 3D, last (2026-12-22, answer 6). The overhaul's leftovers ([h3ckman/forge-ios#393](https://github.com/h3ckman/forge-ios/issues/393)) get picked item by item at the switch-on.
2. **SCAD S0:** "Start now." Engineer · SCAD groundwork in sampo-3d lands S0 ([h3ckman/sampo-3d#41](https://github.com/h3ckman/sampo-3d/pull/41), with the two local commits) and updates the S1 plan ([h3ckman/sampo-3d#43](https://github.com/h3ckman/sampo-3d/pull/43)).
3. **Fit Test:** "Drop it."
4. **The on-device model:** on 2026-12-21, Alex: "I think the researcher's notes will affect this decision. I know we need a new model, probably fine tuned and trained." **2026-12-22:** agreed with question 4's recommendation (the bake-off picks the base; a Mac MLX-LM fine-tune for filling generators; the same base for SCAD once S1 checks programs), adding: "let's also check Qwen's newest base somehow.. it's not trained but maybe there's a fork?" Question 4 has the Qwen4 facts and round 5's check.
5. **PCC (2026-12-22):** Alex is taking the steps Apple requires. The recommendation stands as the course once access is granted.
6. **Photo to 3D:** on 2026-12-21, Alex didn't want a Mac tether and asked about doing it on the device. **2026-12-22, changed:** "This has to be a day 1 feature even if it's terrible. It can be one of the last things we do though so fit it in somewhere. TripoSR is extremely interesting and warrants some deeper analysis against where we are headed. Revise the plan to match what i'm saying here in spirit, also i don't want to only 'lock in' to that one repo." Question 6 and track G carry it.
7. **A relief from a photo:** "Yes", but the name needs to be plain words people know (2026-12-21). **2026-12-22:** "Raised Photo".
8. **Landing:** "start it": the research (rounds 1–3) and this plan in one docs-only PR, with BOSL2's four engine needs added to the SCAD plan's S4 and h3ckman/forge#265's checklist fixed. Round 4 was to follow in a second docs PR; once checked, it joined this one.
9. **S6's data:** on 2026-12-21, leaning (a), asking whether OCCT from Rust could be universal across platforms, and whether OCCTSwift's ideas can be used without license implications. **2026-12-22:** (a), as a pilot once S1 runs; question 10's trial widens to OCCT built from the Rust core for iOS and Android.
10. **The OCCT trial:** "Yes, after the switch on" (2026-12-21), widened on 2026-12-22 (answer 9). OCCT is named the leading candidate for B-rep behind the kernel trait.

## Exact CAD later: OpenCASCADE
OCCT (OpenCASCADE) is the B-rep kernel CadQuery and build123d sit on; OCCTSwift wraps it for Apple platforms. The facts are in the research's *U7, round 3*; this is the plan's reading [j].
- **For:** exact fillets, chamfers, shells, lofts and sweeps, which most CAD-code programs use and our mesh core can't express; STEP in and out, so engineering files open as solids; the only route found to run CAD-code models' output on the phone; an actively maintained iOS build.
- **Against:** OCCTSwift is Apple-only, which breaks one core on every platform; its size against the app's budget is unmeasured; one main author and frequent breaking majors; LGPL-2.1 relinking duties for any future closed build; tolerance-dependent booleans and fillets make the same part everywhere harder; printing wants meshes anyway.
- **The cross-check with round 3 changed four things:** size is softer than feared (static libraries shrink when linked, and a modeling-only OCCT compiles to about 4.5 MB of brotli WASM), but only a measurement says whether it fits; OCCT built from Rust (cadrum's approach) may answer "one core", unproven on iOS and Android; App Store precedents exist, one with a relink route; robustness has evidence against it (slow fuses on some inputs, fillet failures that don't name the edge).
- **What we do:**
  - keep the Rust mesh core for 1.0, for the generators, SCAD and the AI's free-form parts, and don't adopt OCCTSwift now;
  - name OCCT the leading candidate for B-rep behind the kernel trait ([`generators.md`](generators.md) §8), and check the trait's shape against it (shapes, edge selection for fillets, STEP);
  - build rounded and chamfered edges as profile geometry in our own generators first, as BOSL2 does in mesh CSG;
  - if we adopt OCCT, prefer one OCCT build reached from our Rust core over the Swift-only wrapper, with OCCTSwift as reference and fallback.
- **The trial (Alex, question 10: "Yes, after the switch on"; widened 2026-12-22):** time-boxed. Build OCCT from the Rust core for iOS and Android, link it into our app on a throwaway branch, and measure the iPhone build's size after trimming and dead-stripping, memory, and fillet and boolean times on about 20 Zero-To-CAD programs, and import STEP onto the plate as a mesh. STEP import alone may justify it, and the Mac helper could host it at no cost to app size.

## Steps, in order
| # | Step | Issue | State |
|---|---|---|---|
| 1 | The model research, rounds 1–3 | [h3ckman/forge#322](https://github.com/h3ckman/forge/issues/322) | done; lands with this plan |
| 1b | Research round 4: the PCC entitlement, image-to-3D on the device, OCCT from Rust | [h3ckman/forge#322](https://github.com/h3ckman/forge/issues/322) | done; lands with this plan |
| 2 | This plan, with Alex's answers | [h3ckman/forge#323](https://github.com/h3ckman/forge/issues/323) | all ten answered (2026-12-21 and 2026-12-22); D-51 updated 2026-12-22 |
| 2b | Research round 5: TripoSR and other fast single-image models, small Qwen4 models | [h3ckman/forge#330](https://github.com/h3ckman/forge/issues/330) | done; lands in [`../research/photo-to-3d.md`](../research/photo-to-3d.md) and [`../research/ai-models.md`](../research/ai-models.md) |
| 3 | The research and this plan land in forge; [`generators.md`](generators.md) and [`scad-engine.md`](scad-engine.md) link them | [h3ckman/forge#323](https://github.com/h3ckman/forge/issues/323) | done ([h3ckman/forge#327](https://github.com/h3ckman/forge/pull/327)) |
| 3b | SCAD S0 landed and the S1 plan updated (Engineer · SCAD groundwork) | [h3ckman/sampo-3d#44](https://github.com/h3ckman/sampo-3d/issues/44) | done ([h3ckman/sampo-3d#41](https://github.com/h3ckman/sampo-3d/pull/41), [h3ckman/sampo-3d#43](https://github.com/h3ckman/sampo-3d/pull/43)) |
| 4 | Briefs for tracks A, B and F, ready for the switch-on day | to open | not started |
| 5 | After the switch-on: the tracks in answer 1's order, with the OCCT trial (H) and photo to 3D's measured trial (G) early, and its build last | to open | not started |

## How we'll know it's done
- The plan and the research are on forge `main`, the generators and SCAD plans link them, and [h3ckman/forge#265](https://github.com/h3ckman/forge/issues/265)'s checklist matches Alex's 2026-12-20 ruling.
- D-51's update for photo to 3D landed with Alex's 2026-12-22 answers; D-09 and D-23 change when photo to 3D's backend is chosen, and D-10 when PCC access is granted.
- Each first track has an issue and a brief, the OCCT and photo-to-3D trials have reported their measurements, and photo to 3D ships in 1.0 behind its seam.
