# Photo to 3D on the device: TripoSR and the fast single-image models, for a printable mesh on an iPhone or iPad

_Researched 2026-12-22 ([h3ckman/forge#330](https://github.com/h3ckman/forge/issues/330)), round 5 of the model research; round 6 (the Rust route, the cut-out, private downloads) added 2026-12-22 ([h3ckman/forge#336](https://github.com/h3ckman/forge/issues/336)), in [its own part](#round-6-2026-12-22-the-rust-route-the-cut-out-private-downloads); round 7 (the Rust spike's results, Android's hardware) added 2026-12-23, in [its own part](#round-7-2026-12-23-the-rust-spikes-results-and-androids-hardware); rounds 1–4 are [`ai-models.md`](ai-models.md) (U4, and *U4, round 4*) and [`ai-models-catalog.md`](ai-models-catalog.md). Facts only, no picks. Versions, ports and licenses change; re-check before relying on them. Marks: [official] the maker's paper, card, repo, license or API; [maintainer] a project's own maintainers; [secondary] a third party's paper or benchmark (a paper's numbers for models other than its own are [secondary]); [community] a third-party upload, port or post; [inferred] our reasoning; [unverified] not opened or single-source. Every source was read on 2026-12-22 unless it says otherwise._

## TL;DR
- **TripoSR is still the one permissive single-image model small enough for a phone, and nobody has published a phone run of it.** It is a 2024 feed-forward model (DINO ViT-B/16 encoder → 16-layer triplane transformer → NeRF MLP → marching cubes on a 256³ grid), about 0.42B parameters, MIT code and weights. Ports exist for Core ML (int8 411 MB, int4 240 MB), ONNX (desktop, web, one Android app), MLX Swift and Candle; marching cubes always runs outside the model, in app code. No iPhone, iPad or Android time or memory is published for any of them.
- **Upstream is dormant.** The last code change merged on 2024-05-14; the 2026-06-04 commit only edits the README; the newest maintainer comment in the last 100 is from 2024-07-11; four 2026 PRs (Apple MPS, Intel XPU, texture-bake fixes) have no replies. Alex's fork is identical to upstream. Of 52 forks pushed in the past year on other dates, 28 have commits of their own and none adds Core ML, ONNX, quantization or new weights; the useful ones add Apple MPS, CPU marching-cubes fallbacks, packaging, bug fixes and one MLX Swift runtime.
- **A trap in its preprocessing:** TripoSR's `run.py` calls `rembg.new_session()` with no model, and rembg's default is now BRIA's RMBG-2.0, which "requires a paid agreement for commercial use". Apple's Vision foreground mask (iOS 17+, any object) is a permissive substitute on iPhone; BiRefNet-lite (MIT) or MediaPipe's segmenter (Apache-2.0) on Android.
- **For printing, its output needs repair.** A community census of 97 TripoSR outputs found 100% not watertight and 14.4% non-manifold [community]; the back side is over-smoothed, thin parts and fine edges suffer from the 64×64 triplane and the 256³ grid, and the scale isn't metric. On the shared benchmarks its successors score better (Stable Fast 3D, SPAR3D, InstantMesh), but those are restricted, too big, or CUDA-bound.
- **The class has nothing better that is both permissive and phone-sized.** Permissive and bigger: TripoSG (1.5B, MIT, but its background remover is non-commercial), TRELLIS.2 via trellis.cpp (no iOS build), Idol (Apache-2.0, splats only; the only image-to-3D model with a measured phone run, 158 s and 5.42 GiB on an Android Galaxy S26). Restricted: Stable Fast 3D and SPAR3D (US$1M revenue cap), Hunyuan3D (no EU, UK, South Korea). Non-commercial: OpenLRM's weights, FLiTo, Apple's SHARP and Matrix3D.

## 1. TripoSR itself
| What | Facts | Source |
|---|---|---|
| **Image encoder** | DINO (v1) ViT-B/16, `facebook/dino-vitb16`, at 512×512 (`cond_image_size: 512`), 12 layers, 768 channels [official]. The DINO weights are Apache-2.0 [official] | [paper](https://arxiv.org/html/2403.02151v1), [config.yaml](https://huggingface.co/stabilityai/TripoSR/raw/main/config.yaml), [dino-vitb16 API](https://huggingface.co/api/models/facebook/dino-vitb16) |
| **Image-to-triplane transformer** | 16 layers (`num_layers: 16`), 1024 channels, 16 heads × 64, cross-attention to the 768-channel image tokens; no camera input: the model "guesses" the camera [official] | paper, config.yaml (checked) |
| **Triplane** | 32×32×3 tokens (`plane_size: 32`), upsampled ×2 to 64×64 with 40 channels [official] | paper, config.yaml |
| **Decoder and renderer** | NeRF MLP, width 64, SiLU; the paper says 10 layers, the config `n_hidden_layers: 9` (the paper likely counts the output layer [inferred]); 128 samples per ray, radius 0.87 [official] | paper, config.yaml (checked) |
| **Mesh extraction** | `extract_mesh(..., resolution: int = 256, threshold: float = 25.0)`: marching cubes on −(density − 25) over a 256³ grid, via `torchmcubes` (tatsy, CUDA); vertices scaled into a unit box [official, checked] | [system.py](https://raw.githubusercontent.com/VAST-AI-Research/TripoSR/main/tsr/system.py) line 171, [isosurface.py](https://raw.githubusercontent.com/VAST-AI-Research/TripoSR/main/tsr/models/isosurface.py) |
| **Parameters** | Not stated by the paper or card. `model.ckpt` is 1,677,246,742 bytes (round 4, checked), which is ~419M parameters at fp32 [inferred]; jc-builds states 419M [community] | round 4, [jc-builds](https://huggingface.co/jc-builds/triposr-ios) |
| **Input** | One RGB image; with background removal on, the object is cut out, resized to fill 0.85 of the frame (`--foreground-ratio 0.85`) and put on 0.5 gray; with it off, the image "should be an RGB image with gray background and properly-sized foreground" [official, checked] | [run.py](https://raw.githubusercontent.com/VAST-AI-Research/TripoSR/main/run.py) lines 75–144 |
| **Output** | OBJ (default) or GLB with **vertex colors**; `--bake-texture` makes a UV texture instead (`--texture-resolution 2048`, via xatlas and moderngl), merged from [PR 94](https://github.com/VAST-AI-Research/TripoSR/pull/94) in 2024-05 [official] | run.py, README, commit d26e331 |
| **Speed and memory (published)** | "under 0.5 s on an A100"; defaults use about 6 GB of VRAM [official]. Other figures: 0.3 s on an H100 (SF3D paper), 0.2 s (SPAR3D paper, GPU unnamed) [secondary]; RTX 5060 Ti 358 ms portable, 43.1 ms TensorRT fp16, peak 1,025–1,810 MiB [community] | [README](https://raw.githubusercontent.com/VAST-AI-Research/TripoSR/main/README.md), [fastforks](https://huggingface.co/fastforks/triposr) |
| **Licenses** | Code MIT (GitHub, checked); weights MIT, not gated (Hub API `license: mit`, `gated: false`, created 2024-02-29, modified 2024-08-09, 633,919 downloads, 710 likes; checked) [official] | [repo](https://github.com/VAST-AI-Research/TripoSR), [API](https://huggingface.co/api/models/stabilityai/TripoSR) |
| **Training data** | "a carefully curated subset of the Objaverse dataset", stated as CC-BY; the number of objects isn't given; 5 days on 22 nodes × 8 A100 40 GB [official]. Objaverse 1.0's per-object licenses are in round 4 (FLiTo, data) | paper, [card](https://huggingface.co/stabilityai/TripoSR) |
| **Background removal** | `rembg` (MIT code), **unpinned** in requirements.txt; run.py calls `rembg.new_session()` with no model name [official, checked]. rembg's `new_session(model_name: str = "bria-rmbg")`; its README: bria-rmbg is "**The default**" and RMBG-2.0's license "requires a paid agreement for commercial use"; "Model weights carry their own licenses" [maintainer, checked]. So a fresh install removes backgrounds with a non-commercial model [inferred]. rembg's `u2net` (176 MB), `u2netp` (4.7 MB) and `silueta` (43 MB) come from U-2-Net, whose repo is Apache-2.0 and silent on the weights [maintainer] | [requirements.txt](https://raw.githubusercontent.com/VAST-AI-Research/TripoSR/main/requirements.txt), [rembg session_factory](https://raw.githubusercontent.com/danielgatis/rembg/main/rembg/session_factory.py), [rembg README](https://github.com/danielgatis/rembg), [U-2-Net](https://github.com/xuebinqin/U-2-Net) |
| **Upstream activity** | 7,759 stars, 1,016 forks, pushed 2026-06-04 (checked). Commits: 107cefd 2026-06-04 changes 3 lines of README badges; before it, d26e331 2024-05-14 (texturing). Issues 97 open, 35 closed; PRs 14 open, 7 merged; the newest issues (157–162, 2026-10 to 2026-12) are off-topic. In the latest 100 issue comments, 3 are by members, the newest 2024-07-11 (pookiefoof). Open 2026 PRs with no comments: [153](https://github.com/VAST-AI-Research/TripoSR/pull/153) Intel XPU + PyMCubes fallback (2026-07-16), [155](https://github.com/VAST-AI-Research/TripoSR/pull/155) Apple MPS + CPU marching cubes (2026-08-23; M4 Pro, mc-resolution 128 → 13,030 vertices, 25,976 faces), [160](https://github.com/VAST-AI-Research/TripoSR/pull/160) fixes `--bake-texture` on CUDA and with `--no-remove-bg` (2026-12-08) [official, checked with `gh`] | GitHub API |
| **Alex's fork** | [h3ckman/TripoSR](https://github.com/h3ckman/TripoSR), created 2026-12-22T20:03:36Z, MIT; `compare/main...h3ckman:TripoSR:main` → `identical`, ahead 0, behind 0 [checked] | GitHub API |

## 2. Forks with work of their own
The brief's query returned **52 forks** (not about 60) pushed after 2025-12-22 on a date other than 2026-06-04. Compared with upstream `main` on 2026-12-22: **13 identical, 10 only behind** (they lack the 2026-06-04 README commit), **1 not found** (404), **28 with commits of their own**. All checked ones are MIT with 0 or 1 stars [checked with `gh`].

**Forks that add something real**
| Fork | Last commit | What it adds |
|---|---|---|
| [signalnotnoise/TripoSR](https://github.com/signalnotnoise/TripoSR) | 2026-05-26 | An **MLX Swift runtime** (`swift/Sources/TripoSRRuntime`: DINOv2-named encoder layers, the LRM transformer, triplane upsampling, NeRF MLP, renderer), a CLI and weight conversion scripts; the source of [signalNotNoise/triposr-mlx](https://huggingface.co/signalNotNoise/triposr-mlx) (round 4) |
| [sajarin/TripoSR](https://github.com/sajarin/TripoSR/tree/apple-silicon-mps) (branch `apple-silicon-mps`) | 2026-08-22 | Apple MPS with CPU marching cubes; the same change as upstream PR 155 |
| [christofilojohn/TripoSR](https://github.com/christofilojohn/TripoSR) | 2026-03-31 | "Make it work on Mac - MPS" |
| [EKaverinskyi/TripoSR](https://github.com/EKaverinskyi/TripoSR) (1 star) | 2026-11-06 | Packaging: uv, Docker images (CUDA CLI and Gradio), a `triposr` CLI replacing run.py, "Release 1.0.0" |
| [ca570-code/TripoSR](https://github.com/ca570-code/TripoSR) | 2026-10-26 | A fix for the attention mask's padding length, with a test; prefers torchmcubes |
| [laffitupallday-sketch/TripoSR](https://github.com/laffitupallday-sketch/TripoSR) | 2026-08-14 | A PyMCubes CPU fallback for marching cubes |
| [mren2304/TripoSR](https://github.com/mren2304/TripoSR) | 2026-12-21 | A scikit-image marching-cubes fallback "with outward-facing triangles", GPU and CPU runs, GLB and OBJ export, a Windows UI |
| [sookubo/TripoSR](https://github.com/sookubo/TripoSR) | 2026-08-26 | Texture-bake fixes: device and dtype, a headless rasterization fallback |
| [vikramanantha/TripoSR](https://github.com/vikramanantha/TripoSR) | 2026-09-09 | Trains an SDF head on TripoSR's features for a robotics demo; no weights published |
| [BlackTannin/TripoSR](https://github.com/BlackTannin/TripoSR) | 2026-07-19 | A FastAPI and Vue front end, texture bake plus smoothing |

**The rest add nothing reusable:** README edits and translations (Korean, Vietnamese), UI wrappers, batch scripts, texture-bake patches (paige077, KumChaiYin), API wrappers (priyankt3i, LegionGPOS), test files and output samples, a re-upload of the whole tree, a point-cloud experiment (233301koshiro), and one fork that replaced the code with cloud API clients (ArYaN-6386). **No fork adds Core ML, ONNX, quantization, a mobile build or new weights**; those exist only as Hugging Face uploads (section 3).

## 3. Ports and runtimes
**TripoSR builds** (all [community]; none publishes a time or memory figure on an iPhone, iPad or Android phone):

| Port | Format, size | Which stage runs where | Platforms | Published figures |
|---|---|---|---|---|
| [1155194577/3d-print](https://github.com/1155194577/3d-print/blob/main/edge/README.md) (round 4) | Core ML encoder int8 411 MB (iOS 17), int4-block32 240 MB (iOS 18); decoder 0.1 MB; newest commit fd90102 2026-12-06 (RGB Core ML decoder, colored GLB) | encoder + triplane on Core ML; decoder Core ML; marching cubes in app code | iOS | quality vs fp32 in PyTorch at resolution 256: int8 IoU 0.993 mean, 6/6 watertight; int4 loses thin parts (worst IoU 0.875); "Not yet run on a device" |
| [mickeyvanolst/triposr-coreml](https://huggingface.co/mickeyvanolst/triposr-coreml) (round 4) | Core ML fp16 800 MB | triplane on ANE/GPU/CPU; point queries on CPU; marching cubes on the host at threshold 25 | macOS 14+ | ~2 s on an M-series Air |
| [jc-builds/triposr-ios](https://huggingface.co/jc-builds/triposr-ios) (round 4) | ONNX encoder ~1.6 GB | ONNX Runtime CPU or Core ML EP | iPhone, iPad, Mac (claimed, in a store app) | none |
| [signalNotNoise/triposr-mlx](https://huggingface.co/signalNotNoise/triposr-mlx) (round 4; code in the signalnotnoise fork) | MLX Swift, 1.67 GB | Swift `generate(image:)` returns meshes; where it meshes isn't stated | macOS (iOS not stated) | smoke test only |
| [oxide-lab/TripoSR-GGUF](https://huggingface.co/oxide-lab/TripoSR-GGUF) (round 4) | Candle GGUF: Q8_0 0.419 GiB, Q6_K 0.325, Q5_K 0.274, Q4_K 0.226 ("topology drift") | everything in its Lux3D engine, marching cubes at 256 | CUDA, Vulkan, WGPU, CPU tested; no phone | none on Apple |
| [Heliosoph/triposr-onnx](https://huggingface.co/Heliosoph/triposr-onnx) (2026-05-21), [brodatech/triposr-onnx](https://huggingface.co/brodatech/triposr-onnx) (2026-06-10; its card names both MIT and the Stability Community License) | split ONNX, opset 17: fp32 ~3.4 GB (triplane ~3.1 GB, NeRF graph ~180 KB); fp16 about half | image → triplane graph; triplane + points → density and color; marching cubes "outside the ONNX graph", 256³ in chunks of 262,144 points | ONNX Runtime, no platform named | none |
| [yapaymizeka/image-to-3d](https://huggingface.co/yapaymizeka/image-to-3d) | ONNX triplane ~1.6 GB; decoder ~170 KB (int8 ~67 KB) | sampling, marching cubes and cleanup in Kotlin | **Android** (the only Android build found) | none |
| [cgb/triposr-onnx-webgpu](https://huggingface.co/cgb/triposr-onnx-webgpu) (2026-09-04) | triplane int8 weight-only 485 MB; decoder fp32 0.2 MB; cosine 0.9998 vs fp32 | onnxruntime-web on WebGPU; caller meshes | browsers (mobile not stated) | none |
| [dcharlot65-aurasense/triposr-onnx-web](https://huggingface.co/dcharlot65-aurasense/triposr-onnx-web) (2026-07-01, Apache-2.0 tag) | fp16: encoder 173 MB + backbone 666 MB + decoder 0.1 MB | onnxruntime-web WebGPU; caller meshes at iso 25 | browsers | none |
| [fernandotonon/QtMeshEditor-triposr-onnx](https://huggingface.co/fernandotonon/QtMeshEditor-triposr-onnx) (2026-07-10) | encoder fp32 ~1.7 GB or int8 ~430 MB; no fp16 ("a hardcoded float32 cast" in attention) | host app's marching cubes; "a full res³ grid runs out of memory" | desktop | none |
| [julienkay/TripoSR](https://huggingface.co/julienkay/TripoSR), [Usefortesting510/triposr-ios-fp16](https://huggingface.co/Usefortesting510/triposr-ios-fp16) | Unity Sentis ONNX ("Work in Progress"); an unlabeled ONNX fp16 with no card or license | — | — | none |

**Not found:** an ExecuTorch, LiteRT/TFLite, ggml or C++ port of TripoSR in the style of trellis.cpp, or a transformers.js one (two web searches plus the Hub list: medium confidence). The [fastforks](https://huggingface.co/fastforks/triposr) card says MLX "runs the marching cubes in PyTorch on the CPU" [community].

**Which runtimes reach both iOS and Android** [official]:
| Runtime | iOS | Android | Source |
|---|---|---|---|
| ONNX Runtime | yes (Core ML EP) | yes (NNAPI, QNN, XNNPACK) | [install docs](https://onnxruntime.ai/docs/install/) |
| ExecuTorch | yes (Core ML; MLX "experimental") | yes (Vulkan, QNN, MediaTek, Samsung) | [docs](https://docs.pytorch.org/executorch/stable/index.html), [backends](https://docs.pytorch.org/executorch/stable/backends-section.html) |
| LiteRT | yes (iOS 15+, Metal) | yes (API 24+, GPU, Qualcomm NPU) | [LiteRT](https://developers.google.com/edge/litert); 2.5.0 adds a Core AI backend (round 4, U9) |
| Core ML, Core AI | yes | no | [Core ML](https://developer.apple.com/tutorials/data/documentation/coreml.json) |
| MLX / MLX Swift | yes (MLX Swift examples run "on both iOS and macOS") | no | [mlx](https://github.com/ml-explore/mlx), [mlx-swift](https://github.com/ml-explore/mlx-swift) |
| ggml, Candle, burn | not named | not named | [ggml](https://github.com/ggml-org/ggml), [candle](https://github.com/huggingface/candle), [burn](https://github.com/tracel-ai/burn) |

**Marching cubes is never inside an exported graph**: every port runs it in host code, and the ones that say so use 256³ [community].

## 4. Quality for printing
**Benchmarks.** Each paper picks its own ~250–300 objects and normalization, so **compare only within one table**: TripoSR's GSO Chamfer distance is 0.111 in its own and SF3D's tables, 0.145 in SPAR3D's, 0.217 in InstantMesh's (a [−1, 1]³ scale) [inferred]. No paper reports volume IoU for TripoSR. Only InstantMesh states the scale of its thresholds.

The widest common table, Stable Fast 3D's paper (278 GSO and 308 OmniObject3D objects; rotation search plus ICP; times on an H100) [official for SF3D, secondary for the rest] ([arXiv 2408.00653](https://arxiv.org/html/2408.00653)):
| Method | Time | GSO Chamfer ↓ / F-score@0.1 ↑ | OmniObject3D Chamfer / F-score@0.1 |
|---|---|---|---|
| Stable Fast 3D | 0.5 s | 0.098 / 0.701 | 0.090 / 0.726 |
| **TripoSR** | 0.3 s | 0.111 / 0.645 | 0.103 / 0.672 |
| InstantMesh | 32.4 s | 0.138 / 0.549 | 0.138 / 0.560 |
| OpenLRM (Objaverse 1.1 large) | 2.0 s | 0.160 / 0.472 | 0.139 / 0.521 |
| CRM | 10.2 s | 0.179 / 0.411 | 0.158 / 0.469 |
| LGM | 64.6 s | 0.195 / 0.376 | 0.205 / 0.344 |

Other tables:
- **TripoSR's own** (~300 objects per set; 10K points; A100) [official / secondary]: GSO CD 0.111, F@0.1/0.2/0.5 0.651/0.871/0.980; OmniObject3D 0.102, 0.677/0.890/0.986. OpenLRM 0.180 (GSO); TGS 0.122; ZeroShape 0.160; One-2-3-45 0.227 ([arXiv 2403.02151](https://arxiv.org/html/2403.02151v1)).
- **SPAR3D's** (~250 per set; no GPU named) [official / secondary]: SPAR3D 0.120 / 0.584 (GSO CD / F@0.1), 0.7 s; InstantMesh 0.135 / 0.545; Stable Fast 3D 0.137 / 0.540; TripoSR 0.145 / 0.501, 0.2 s; CRM 0.161; LGM 0.196 ([arXiv 2501.04689](https://arxiv.org/html/2501.04689)).
- **InstantMesh's** (300 GSO; [−1, 1]³; 16K points; F@0.2) [official / secondary]: InstantMesh 0.180 / 0.880; TripoSR 0.217 / 0.843; CRM 0.252 / 0.787; LGM 0.345 / 0.671 ([arXiv 2404.07191](https://arxiv.org/html/2404.07191)).
- **No TripoSR row:** TripoSG (Normal-FID ablations only), Hunyuan3D-2 (ULIP and Uni3D, TRELLIS as the only open baseline) and TRELLIS (Toys4k, without TripoSR) [official]. Human-vote rankings (3D Arena) are in round 1's U4.

**Typical failures**
- **The unseen back side** is "often less accurate and over-smoothed": the model assumes one image maps to one shape (SPAR3D paper) [secondary].
- **Stair-stepping and aliasing**: marching cubes' "stair-stepping", grid-like aliasing from the 64×64 triplane, lighting baked into the colors, no reflective objects (SF3D paper) [secondary]. [Issue 12](https://github.com/VAST-AI-Research/TripoSR/issues/12) (open): terracing; a maintainer suggests resolutions above 256 [maintainer]; testers say that doesn't fix it, 512 used ~21 GB of VRAM, and a threshold of ~5 suits solid objects and ≥10 hair and branches [community]. [Issue 53](https://github.com/VAST-AI-Research/TripoSR/issues/53): torchmcubes can't go above a limit (320 in the Gradio app) [maintainer]; a block-wise marching-cubes PR ([68](https://github.com/VAST-AI-Research/TripoSR/pull/68), to 1024³) is unmerged [community]. [Issue 60](https://github.com/VAST-AI-Research/TripoSR/issues/60): jagged edges at 320, no reply.
- **Thin parts**: lost first by quantization (int4 worst IoU 0.875, section 3); InstantMesh's paper says its 128 FlexiCubes grid is "less effective on … thin structures" [official].
- **Floaters**: the paper's mask loss "significantly reduces 'floater' artifacts", so they occur [official].
- **Scale**: not metric; the camera is guessed and the mesh sits in a unit box [inferred from the paper and isosurface.py].
- The TripoSR paper states no limitations of its own [official, silent].

**Watertight?** No source claims TripoSR's mesh is closed or manifold. [Issue 154](https://github.com/VAST-AI-Research/TripoSR/issues/154) (opened 2026-08-04 by topoheal, no replies), a census of 3D Arena outputs with the [3dqa](https://github.com/alza123123/3dqa-benchmark) tool: **TripoSR (n=97) 100% non-watertight, 14.4% non-manifold, 100% missing UVs, 69.1% over 30k triangles; TripoSG (n=101) 39.6% non-watertight, 32.7% non-manifold** [community, checked; the settings that made those outputs aren't stated]. The int8 Core ML port's own six-image check reports 6/6 watertight [community], so results depend on the inputs and the meshing step. Hunyuan3D-2's report calls its bare mesh "holeless" [official]. No source mentions inverted normals.

**Repair before printing.** No maintainer or peer-reviewed source covers printing TripoSR's output; vendor pages advise a repair pass (Blender's 3D Print Toolbox, Meshmixer, Netfabb), setting the real size, and note that voxel remeshing softens detail ([triposr.org](https://triposr.org/blog/image-to-3d-print), not the maker's site; [Tripo's blog](https://www.tripo3d.ai/blog/print-ready-watertight-mesh)) [community]. What Sampo3D already has is in *What it means for us*.

## 5. The class: fast single-image models, side by side
So no single repo is locked in. Rows already in round 4 keep their sources there; new facts are from round 5's reads. "GSO" is the GSO Chamfer distance / F-score@0.1 from the SF3D paper's table (section 4) where the model is in it, else from the model's own paper, marked. "Restricted deps" are parts of the stock pipeline under non-commercial terms: nvdiffrast ("only may be used or intended for use non-commercially") and Inria's diff-gaussian-rasterization ("research and/or evaluation purposes only") [official].

| Model | Code / weights license; limits | Params; weights | In → out | Published speed, memory | On-device or Apple ports | GSO |
|---|---|---|---|---|---|---|
| **TripoSR** (VAST + Stability, 2024-03) | MIT / MIT; **rembg's default remover is non-commercial** (section 1) | ~0.42B [inferred]; 1.68 GB fp32 | image 512 → mesh, vertex colors or baked texture | 0.5 s A100, ~6 GB VRAM | Core ML int8/int4, ONNX (iOS app, Android app, web), MLX Swift, Candle (section 3); no phone figures | 0.111 / 0.645 |
| **Stable Fast 3D** (Stability, 2024-07) | Stability AI Community License (code and weights), gated: free under "annual revenue of less than US $1,000,000", registration above; users own outputs; outputs may not train "any foundational generative AI model"; [AUP](https://stability.ai/use-policy) [official] | 1,006,027,436 (checked); 4.02 GB F32 | image 512 → UV-textured mesh with roughness and metallic, delighting; GLB; remesh none/triangle/quad | 0.5 s H100, ~6 GB VRAM; experimental MPS (M1 Max 64 GB), CPU advised under 32 GB | [mickeyvanolst/sf3d-coreml](https://huggingface.co/mickeyvanolst/sf3d-coreml) (2 × ~1.89 GB), [jc-builds/sf3d-ios](https://huggingface.co/jc-builds/sf3d-ios) (ONNX), WebGPU and GGUF uploads [community, unchecked] | 0.098 / 0.701 |
| **SPAR3D** (Stability, 2025-01) | same license, gated | 2,026,349,765 (1.64B F32 + 0.39B F16); 7.33 GB | image 512 → point cloud (editable) → UV-textured PBR mesh, GLB | 0.7 s (GPU not confirmed); README says 10.5 GB, ~7 GB low-VRAM, and elsewhere ~6 GB (self-contradicting); MPS on macOS 15.2+ (M4 Max 36 GB) | `valorsicstudio/SPAR3D-INT8` and others [community, unchecked] | own paper 0.120 / 0.584 |
| **TripoSG** (VAST, 2025-03) | MIT / MIT, not gated; **its background remover, RMBG-1.4, is "for non-commercial use"** | 1,439,556,160 transformer (checked) + DINOv2 1.22 GB + VAE 0.97 GB; 7.95 GB F32 | image → untextured SDF mesh, GLB; `--faces` decimation; 50 steps fp16 | "at least 8GB VRAM", no timings; CUDA hardcoded | MLX fp16 3.92 GB (melmass), Candle Q4_K 1.05 GiB, ONNX (`moonbox-dev`, `cgb` WebGPU) [community] | not in the shared tables |
| **TripoSF** (VAST, 2025-03) | MIT / MIT | n/r; VAE 715 MB | **not an image-to-3D model**: a SparseFlex VAE, mesh or point cloud → 1024³ mesh | ≥12 GB VRAM at 1024³ | none | — |
| **Hunyuan3D-2mini** (Tencent, 2025-03) | Tencent Hunyuan 3D 2.0 Community License: "excluding the territory of the European Union, United Kingdom and South Korea"; above 1M monthly active users ask Tencent; outputs may not "improve any other AI model"; label AI content [official] | "0.6B" DiT, but its fp16 file is 3.82 GB because the conditioner is DINOv2-giant (hidden 1536, 40 layers) [checked config; inferred]; base, `-turbo`, `-fast` | image 512 (border 0.15) → shape only; texture is the separate Paint model | no mini figure (2.0: 6 GB shape, 16 GB with texture); FlashVDM for turbo | MLX `zimengxiong/hunyuan3d-mlx-shape-small` (same byte size as mini's DiT [inferred]); melmass Swift/MLX (round 4) [community] | n/r |
| **Hunyuan3D-2.1** (Tencent, 2025-06) | 2.1 Community License, same territory and MAU terms | 3.3B shape + 2B paint; ~15 GB repo | image → mesh with PBR textures | 10 GB shape, 21 GB texture, 29 GB both | MLX ports at ~4/6/10 GB INT4/INT8/FP16 (round 4) [community] | n/r |
| **InstantMesh** (TencentARC, 2024-04) | Apache-2.0 / Apache-2.0; **nvdiffrast** in requirements | n/r; multiview UNet 1.73 GB + reconstructor 1.25 GB (base) or 1.51 GB (large) | image → multiview → OBJ with vertex colors or texture map | "within 10 seconds" (hardware n/r); 32.4 s H100 in SF3D's table | none; last commit 2025-01-03 | 0.138 / 0.549 |
| **LGM** (2024-02) | MIT / MIT; **Inria rasterizer and nvdiffrast**; ImageDream/MVDream weights not checked | 415M; 1.66 GB fp32 | image or text → multiview → Gaussians; `convert.py` meshes | ~10 GB with its multiview models; 64.6 s in SF3D's table | none; last commit 2024-04-03 | 0.195 / 0.376 |
| **CRM** (Tsinghua, 2024-03) | MIT / MIT; **nvdiffrast**, kaolin (not checked) | CRM.pth 476 MB + two ~6.16 GB diffusion checkpoints | image on gray → 6 views + coordinate maps → UV-textured OBJ | "10 seconds"; 10.2 s in SF3D's table | none; last commit 2024-10-14 | 0.179 / 0.411 |
| **OpenLRM** (3DTopia, 2024) | Apache-2.0 with parts under "NVIDIA's proprietary license" / **weights CC BY-NC 4.0, "CANNOT be used commercially"** | base 260M; small 446 MB, base 1.04 GB, large 1.81 GB | image (224–448) → .ply mesh, video | 2.0 s in SF3D's table | none; last commit 2024-05-06 | 0.160 / 0.472 |
| **TRELLIS (image-large)** (Microsoft, 2024-12) | MIT / MIT; diffoctreerast (Inria, NC) in its setup | 1.2B | image → Gaussians, radiance field or mesh | ≥16 GB NVIDIA | none (round 1) | not in TripoSR tables |
| **TRELLIS.2 via trellis.cpp** | flows and decoders MIT; DINOv3 License (commercial use allowed, military and weapons uses banned); BiRefNet MIT (round 1) | 4B; geometry-only res-512 set ~2.63 GB at Q4 [inferred] | image → textured GLB | M5 24 GB F16: 560.9 s, 5.6 GB peak | trellis.cpp on macOS Metal; **no iOS build, no resolution below 512**; no commit since v0.9.1 (2026-12-14), PRs 77 and 79 closed unmerged 2026-12-21 | — |
| **Idol** (Speri Labs, 2026-10) | Apache-2.0; DINOv3 License (encoder); **FLUX.2 autoencoder Apache-2.0** (BFL: "The autoencoder is released under Apache 2.0", though FLUX.2-dev's repo is non-commercial); BiRefNet | ~1.80B full request (idol networks 659M, BiRefNet 220.7M, DINOv3 ViT-H+ 840.6M, FLUX.2 VAE 84.1M); ~3.7–4.4 GB weights | image → **3D Gaussians only** (.ply, up to 1,048,576); no mesh | 6.7 s H100, 19.1 s RTX 4090, 7.2 GB peak; idol-turbo LoRA 5 steps ~0.75 s H200 | [litert-community/Idol](https://huggingface.co/litert-community/Idol): **Galaxy S26 158 s from a cool phone, 329–351 s warm; Pixel 11 Pro 343 s; peak 5.42 GiB**; denoiser 119.8 s of it; int8 didn't run on phone GPUs; 512 input missed its quality bar; M4 Max 53 s, ~6 GB; **no iOS build** [community, checked] | own table only |
| **FLiTo** (Apple, 2026-12) | Apple research license: weights research-only (round 4) | 1-step 4.1 GB | image → Gaussians; SDF mesh secondary | 2.4–3.2 s M5 Max (MLX) | flito-mlx-swift declares iOS 17, unrun (round 4) | — |
| **SHARP**, **Matrix3D** (Apple) | weights Apple ML Research Model License, research-only; Matrix3D code permissive | SHARP repo ~2.81 GB | photo → **scene** Gaussians (SHARP); single view → 3DGS (Matrix3D) | n/r | — | — |
| **JoVox-64** (2026-11) | Apache-2.0 tag | 1.54B (safetensors total; card "2B") | image → 64³ voxels; a script meshes | n/r | none | n/r |
| **MeshAxiom-Base** (AlayaLab, 2026-10) | license not in card metadata | n/r | image + target face count → triangle mesh; writes a `geometry_report.json` (boundary edges, degenerate faces) | n/r; Linux CUDA | none | own validation only |
| **LATO.2** (2026-07) | MIT tag | n/r | topology-aware mesh generation (vertex flow, then connectivity flow) | n/r | none | n/r |
| **Direct3D-V3** (2026-11) | MIT; default prompt enhancer (Qwen-Image) non-commercial, skippable (round 1) | 512 transformer 4.99 GB, no count | image → mesh | via trellis.cpp (round 1) | none on iOS | n/r |

**Hugging Face's image-to-3d tag since 2026-06-01** (paged by creation date; 600 entries scanned, 558 created since then): almost all are ports, quantizations, ComfyUI or MLX copies of TRELLIS.2, Direct3D-V3, Idol, Pixal3D, Hunyuan and FLiTo, or scene, hair, hand and 4D models. The original object models at or under about 2B are Idol, JoVox-64 and possibly MeshAxiom-Base and LATO.2 (sizes not published) [official API; classification inferred from names and cards].

## Not confirmed, and how sure
- **No phone figures for TripoSR** in any format; the one measured image-to-3D phone run is Idol on Android (splats). Nobody reports TripoSR or Idol on an iPhone or iPad.
- **TripoSR's training-set size** and its parameter count are unpublished (the ~419M is arithmetic on the file size).
- **The defect census** (issue 154) is one community tool on 3D Arena outputs whose settings aren't stated; the Core ML port's 6/6 watertight is six images.
- **When rembg switched its default** to bria-rmbg, and which remover Stable Fast 3D's pinned `rembg==2.0.57` loads; Hunyuan3D-2's wrapper also calls `new_session()` with no model.
- **Community ports** (SF3D Core ML and ONNX, SPAR3D INT8, TripoSG ONNX and MLX, the new TripoSR ONNX uploads) were read from their cards, not run.
- **Benchmark tables disagree** across papers; within one table they are consistent.
- **Search gaps:** GitHub-only ports of the class models; Qwen's and Apple's social posts; MeshAxiom's license file; kaolin's license.
- High confidence: licenses, file sizes, dates, code defaults and the GitHub facts (checked with `gh` and the Hub API). Medium: port behavior, defect rates, printing advice.

## Corrections to rounds 1–4
- Corrected (round 5, 2026-12-22): round 4's catalog row for **idol** says "restricted by deps (DINOv3; FLUX.2-dev VAE)", and round 1 lists "the FLUX.2-dev VAE (idol, TripoSplat; unconfirmed)" among non-commercial parts. Black Forest Labs' [flux2 README](https://github.com/black-forest-labs/flux2) says "The autoencoder is released under Apache 2.0"; the DINOv3 License allows commercial use (round 1). Idol's stack is commercially usable, with DINOv3's banned uses [official].
- Corrected (round 5): round 4's idol row says "none (CUDA)"; [litert-community/Idol](https://huggingface.co/litert-community/Idol) runs it on Android phones and on a Mac's Metal GPU through LiteRT [community].
- Corrected (round 5): round 1's catalog row "LGM / CRM / Unique3D / Era3D" gives LGM's and CRM's weights as "unknown". Both are MIT on Hugging Face ([LGM](https://huggingface.co/api/models/ashawkey/LGM), [CRM](https://huggingface.co/Zhengyi/CRM)); their pipelines pull non-commercial rasterizers [official].
- Corrected (round 5): **Hunyuan3D-2mini** is listed as "0.6B" with an "MLX 3.82 GB FP16" port; the 3.82 GB is the official fp16 file, and it holds a DINOv2-giant conditioner beside the 0.6B DiT ([config](https://huggingface.co/tencent/Hunyuan3D-2mini/tree/main/hunyuan3d-dit-v2-mini)) [official config; split inferred].
- Added (round 5): TripoSR's stock preprocessing now pulls a non-commercial background remover (section 1); round 4 didn't cover preprocessing.

## Rulings
- Ruling: "small enough to matter" was read as about 2B parameters or less, or a published port under about 3 GiB — the brief's Hub filter and the ~3.3 GiB app budget — cost if wrong: a larger model with a clever streaming port could be missed; the table still lists the large ones from earlier rounds.
- Ruling: the fork list used the brief's exact query, which returned 52, not ~60; forks pushed only on 2026-06-04 (pure mirrors) were not compared — cost if wrong: a fork whose own work happens to be dated 2026-06-04 would be missed.
- Ruling: Gaussian-only models (Idol, FLiTo, SHARP, LGM) stay in the table though they give no mesh, because a splat can be meshed in app code — cost if wrong: a wider table than needed.

## Coverage
GitHub API with `gh` (52 fork comparisons, upstream commits, issues and PR counts, 4 PRs and 1 issue read, fork licenses, the sampo-3d tree); the Hub API (TripoSR, Stable Fast 3D, TripoSG, Hunyuan3D-2mini tree and config, dino-vitb16, FLUX.2 repos, Idol and its LiteRT port, the image-to-3d tag paged to 600); raw files from TripoSR (run.py, system.py, requirements.txt), rembg and Black Forest Labs. Four helpers read about 110 more sources (papers 2403.02151, 2408.00653, 2501.04689, 2404.07191, 2502.06608, 2501.12202, 2412.01506; model cards; Apple's Vision docs and WWDC23 session 10176; runtime docs), and their key facts were re-checked where marked "checked". About 150 sources in all.

## What it means for us
Fit facts only, no picks; context: on device and private by default (D-24), cloud routes opt-in only (D-51), the 3D core is Sampo3D, about 3.3 GiB per app on an 8 GB iPhone and about 6 GiB with the increased-memory entitlement (round 4).

**What each needs around it**
- **Background removal.** Apple's `VNGenerateForegroundInstanceMaskRequest` (iOS 17, macOS 14; Swift `GenerateForegroundInstanceMaskRequest` from iOS 18) is "class agnostic", returns a soft mask at the input's resolution, runs in-process and is "resource intensive"; it fails on the Simulator [official / community] ([docs](https://developer.apple.com/tutorials/data/documentation/vision/vngenerateforegroundinstancemaskrequest.json), [WWDC23 10176](https://developer.apple.com/videos/play/wwdc2023/10176/)). Whether its mask matches what TripoSR was trained on (rembg cutouts on 0.5 gray) is untested [inferred]. Android has no system equivalent in the sources read; permissive options are BiRefNet-lite (MIT, 44.4M, 1024² input) and MediaPipe's Interactive Segmenter (Apache-2.0, 30.5 MB, point-prompted, 208 ms CPU on a Pixel 10) [official]. Idol's Android port ran BiRefNet on the CPU in 7.4 s and needed ~2.7 GB free for it [community].
- **Image size and framing.** TripoSR: 512×512, object filling 0.85 of the frame on 0.5 gray; Stable Fast 3D and SPAR3D 512; Hunyuan3D-2mini 512 with a 0.15 border; Idol 1024 (a 512 input failed its quality bar on Android), object filling 1/1.7 of the frame for photos [official / community]. The app would crop and center from the mask in each case [inferred].
- **Output.** TripoSR, InstantMesh, CRM: vertex-colored or textured meshes in a unit box, not metric, 256³ marching cubes; TripoSG and Hunyuan: untextured SDF meshes; Idol, FLiTo, LGM: Gaussians, which need a meshing step before printing [official / inferred]. Every port leaves marching cubes to the app. **Sampo3D has no isosurface extraction** (no `marching`, `isosurface` or `surface_nets` in its tree, checked); its `Mesh::repaired` welds vertices (0.001 mm default), drops pieces under 1% of the largest, orients faces and fills holes ("watertight when the holes are simple loops"), and `decimated` reduces faces ([repair.rs](https://github.com/h3ckman/sampo-3d/blob/main/rust/crates/sampo3d-mesh/src/repair.rs), checked). Scale comes from the user, since none of these is metric [inferred].

**One "photo in, mesh out" interface** [inferred from the table]: TripoSR, Stable Fast 3D, SPAR3D, TripoSG, Hunyuan3D-2mini and InstantMesh all take one cut-out, centered image and return a mesh (or a density field the app meshes), so they could share `(image, mask) → density grid or mesh` with an optional vertex color; Gaussian models (Idol, FLiTo) would add a meshing step behind the same call. The runtime differs per backend: Core ML or Core AI on iOS only; ONNX Runtime, ExecuTorch and LiteRT reach both iOS and Android (D-29's later Android port).

**Download size, fetched on demand like the 50 MB depth model**
| Backend | Download | Fits ~3.3 GiB? |
|---|---|---|
| TripoSR Core ML int4 / int8 | 240 MB / 411 MB (+0.1 MB decoder) | likely; no phone measurement [inferred] |
| TripoSR ONNX int8 (web build) | 485 MB | unmeasured |
| TripoSR Candle Q4_K | 0.226 GiB | no phone build |
| Background remover, if not Apple's | BiRefNet-lite ~0.2 GB fp32 [inferred from 44.4M], MediaPipe 30.5 MB | — |
| TripoSG Candle Q4_K / MLX fp16 | 1.05 GiB / 3.92 GB | unmeasured |
| Idol (LiteRT, Android) | ~3.7–4.4 GB of weights | over it: 5.42 GiB peak on a Galaxy S26 (Android), under the ~6 GiB the entitlement gives an 8 GB iPhone [inferred] |
| trellis.cpp geometry-only Q4 | ~2.63 GB | no iOS build |
| Stable Fast 3D Core ML | ~3.8 GB | unmeasured; license capped at US$1M revenue |

## Round 6 (2026-12-22): the Rust route, the cut-out, private downloads
_Five researchers' reports, read 2026-12-22 for [h3ckman/forge#336](https://github.com/h3ckman/forge/issues/336): (A) can TripoSR run end to end in Rust on wgpu; (B) Lux3D and its Candle fork in depth; (C) Lux3D's models and dependency tree; (D) background removal for the cut-out; (E) downloading big models privately with no secret in the app. Each came back DONE_WITH_CONCERNS; what each couldn't confirm is listed in its section. Same marks as above._

### Summary
- **Nobody has run TripoSR, or any ViT, through wgpu on a phone.** The only engine that runs TripoSR in Rust, Lux3D, uses a one-author fork of Candle whose wgpu backend has a kernel for every op TripoSR needs but was built and tested only on a Windows desktop GPU; its Metal path is only build-checked, and it has no iOS, Android or web build. Upstream Candle has no wgpu backend; burn's wgpu backend gave wrong output for a small LLM on both an Android and an iOS GPU.
- **16-bit math on Android GPUs is patchy.** WebGPU's 16-bit-float feature needs three Vulkan features; the rarest of them is in 42% of Android reports and in no Adreno GPU (section A).
- **Lux3D's TripoSR path loads F32, keeps every stage resident and dequantizes Q8_0 to dense F32 on wgpu,** so its smaller packages save download size, not GPU memory [inferred]. Its F16 package (0.78 GiB) is within 0.0014% Chamfer distance of F32.
- **The cut-out:** BiRefNet_lite (MIT code and weights, 44M parameters) and Apple's Vision foreground mask are the permissive choices; BiRefNet_lite has no published phone timing. RMBG-1.4, RMBG-2.0 and rembg's default model are non-commercial.
- **Private downloads:** Apple-hosted Background Assets packs cost nothing, need no server and no secret in the app, and download only in TestFlight and App Store installs (development builds use a local mock server); Apple doesn't document how the downloads are authenticated. Every other way needs a server; Play Asset Delivery is Android's equivalent.

### A. TripoSR in Rust on wgpu
**Lux3D and its engine** [maintainer unless marked]
- Code: [oxide-lab/Lux3d](https://github.com/oxide-lab/Lux3d), the same project as [FerrisMind/Lux3D](https://github.com/FerrisMind/Lux3D); Apache-2.0 (API SPDX `Apache-2.0`). Weights keep their upstream licenses; the [TripoSR-GGUF card](https://huggingface.co/oxide-lab/TripoSR-GGUF) says MIT [community].
- Crates: `candle-core`, `candle-nn` and `candle-transformers` from the fork [FerrisMind/candle](https://github.com/FerrisMind/candle), pinned at rev `3cc6736812fe39332eeb07bd5339a562a786ed79`; meshing uses `mcubes` 0.1.7 and `meshopt`; Rust edition 2024, MSRV 1.85 ([Cargo.toml](https://raw.githubusercontent.com/oxide-lab/Lux3d/main/Cargo.toml)).
- wgpu is not a direct dependency of Lux3D's runtime. The fork pins `wgpu = "29"` (features vulkan, dx12, metal, gles, wgsl) and `ash` 0.38, with its own WGSL kernels (`candle-wgpu-kernels`) and SPIR-V kernels (`candle-vulkan-kernels`). The newest wgpu is 31.0.1 [official] ([fork Cargo.toml](https://raw.githubusercontent.com/FerrisMind/candle/3cc6736812fe39332eeb07bd5339a562a786ed79/Cargo.toml), [crates.io](https://crates.io/api/v1/crates/wgpu)).
- Where TripoSR's stages run ([runtime/triposr.rs](https://raw.githubusercontent.com/oxide-lab/Lux3d/main/crates/lux3d-core/src/runtime/triposr.rs), [geometry/triposr.rs](https://raw.githubusercontent.com/oxide-lab/Lux3d/main/crates/lux3d-core/src/geometry/triposr.rs)):
  - preprocessing on the CPU;
  - on the chosen device: the ViT encoder (768 channels, 12 layers, 16×16 patches; position embeddings resized to 32×32 on the CPU), the triplane tokenizer, the 16-block transformer (self- and cross-attention), the triplane upsampler (ConvTranspose, 32 → 64) and the NeRF MLP queries;
  - marching cubes on the CPU: the density grid is built in 128 MB slabs and meshed with `mcubes` or Lux3D's own tables (a test checks they match bit for bit); vertex colors sampled on the CPU.
- Backends: CPU by default; `cuda`, `vulkan`, `wgpu` and `metal` are Cargo features. Vulkan and WGPU are "supported but experimental"; "Metal is build-checked in CI; no model inference parity is validated".
- Published numbers: TripoSR on an RTX 3060 12 GiB under Windows: CUDA 1.23 s, Vulkan 3.36 s, WGPU 4.89 s, "preprocessing + neural pass, weights excluded"; whether meshing is included is unclear [inferred]; no memory figure. The GGUF card gives no timings, only drift against F32: voxel IoU 0.920 at Q8_0, 0.682 at Q4_K; "Q8_0 cross-backend F@1%" 0.9999 to 1.000 [community].
- iOS, Android, web: no iOS, Android, wasm or mobile paths. The fork's own matrix marks Android supported for WGPU and Vulkan, with no device run; iOS isn't mentioned.
- Activity: Lux3D 256 commits, one contributor (FerrisMind), no releases, 5 stars, 0 forks, created 2026-04-10, last push 2026-12-22; the fork created 2026-04-29, last push 2026-12-20, 1 star; the GGUF repo created and last changed 2026-11-13, 2,825 downloads ([contributors](https://api.github.com/repos/oxide-lab/Lux3d/contributors), [fork API](https://api.github.com/repos/FerrisMind/candle), [GGUF API](https://huggingface.co/api/models/oxide-lab/TripoSR-GGUF)).

**Upstream Candle** [maintainer]
- candle-core 0.11.1 (2026-10-31, MIT OR Apache-2.0): features accelerate, cuda, cudnn, cutile, metal, mkl; no wgpu or vulkan feature; the README lists CPU, CUDA and WASM (CPU in the browser) ([crates.io](https://crates.io/api/v1/crates/candle-core), [candle](https://github.com/huggingface/candle)).
- [PR 3379](https://github.com/huggingface/candle/pull/3379), "Add experimental wgpu backend for Candle" (KimHenrikOtte): open, unmerged, 222 commits, 53,881 additions, updated 2026-12-03. [Issue 344](https://github.com/huggingface/candle/issues/344) is still open; on 2025-11-13 a maintainer said "candle is not designed with many backends in mind" and pointed to a `Tensor<B: Backend>` refactor. A Vulkan PR also exists ([PR 4110](https://github.com/huggingface/candle/pull/4110)) [unverified, search only].
- Metal on iOS: the "Illegal MTLStorageMode" crash ([issue 2322](https://github.com/huggingface/candle/issues/2322)) was closed "Fixed in #3093" on 2025-11-22; which release carries it is unconfirmed. Android: no official docs; only the FerrisMind fork claims support.

**burn** [maintainer unless marked]
- MIT OR Apache-2.0; stable 0.22.1, 0.23.0-pre.4 on 2026-12-21; GPU through CubeCL: "CUDA, ROCm, Metal, Vulkan and WebGPU" ([crates.io](https://crates.io/api/v1/crates/burn), [burn](https://github.com/tracel-ai/burn)). [burn-wgpu's README](https://raw.githubusercontent.com/tracel-ai/burn/main/crates/burn-wgpu/README.md): Metal for macOS and iOS, Vulkan and OpenGL for Android and iOS, WebGpu for WASM only.
- Phones: [issue 4541](https://github.com/tracel-ai/burn/issues/4541) reported garbage output from a small LLM (Qwen 2.5 0.5B) on wgpu on Android Vulkan (Snapdragon) and iOS Metal, while the CPU was correct; a maintainer suspected matmul or reduction kernels and said the team lacks an Android setup; closed "not planned" on 2026-11-03, unfixed. No working phone run is documented.
- f16 isn't documented. Community reports: burn reports f16 on devices created without `SHADER_F16` ([tynx PR 109](https://github.com/blaind/tynx/pull/109)); f16 transcendentals are inaccurate on some drivers ([cubecl issue 2113](https://github.com/tracel-ai/cubecl/issues/2113)) [community].
- Imports: `burn-store` loads PyTorch or safetensors into a model written in burn; `burn-onnx` 0.22 turns ONNX into burn code with "a limited set of ONNX operators" (its notes list ConvTranspose, Attention fusion, LayerNorm) ([release](https://github.com/tracel-ai/burn-onnx/releases/tag/v0.22.0)). Whether TripoSR's graph imports is untested.

**Other Rust runtimes on wgpu, and other ports** [maintainer]
- [wonnx](https://github.com/webonnx/wonnx): archived 2025-05-07, MIT OR Apache-2.0; lists Vulkan on Android and Metal on iOS; tested on Squeezenet, MNIST, BERT; MatMul dimensions must be divisible by 2, no 64-bit integers.
- [ratchet](https://github.com/huggingface/ratchet) (Hugging Face): MIT, last push 2026-09-24, "WebGPU/CPU only", "Rust crate & CLI coming soon"; Whisper, Phi, Moondream; no phone.
- [web-rwkv](https://github.com/cryscan/web-rwkv): RWKV only; int8 and NF4; wasm; no phone; last push 2026-06-01; API license "Other", file not opened.
- No other Rust port of TripoSR, LRM or a triplane model beyond FerrisMind's earlier [candle-3d](https://github.com/FerrisMind/candle-3d) (Apache-2.0). [OpenLRM](https://github.com/3DTopia/OpenLRM) is Python only, weights CC BY-NC 4.0. Medium confidence (two searches).

**Neural Engine or GPU on an iPhone for a ViT-B:** nothing published compares them side by side at 512×512.
- Apple's [vision-transformer article](https://machinelearning.apple.com/research/vision-transformers) (2024-01-05) compares models on the Neural Engine only, including 512×512; the chart values aren't in the text [official].
- Apple's [Stable Diffusion repo](https://github.com/apple/ml-stable-diffusion): the Neural Engine (CPU_AND_NE) is best on every iPhone; the best unit is "model version and hardware-specific" [official].
- The [FastViT card](https://huggingface.co/apple/coreml-FastViT-T8): Neural Engine only, 0.79 ms on an iPhone 12 Pro Max at 256×256 [official].
- Not opened: a ViT-B/16 energy figure on an M2 Mac (Neural Engine 10.5× more efficient than the GPU) from [arXiv 2606.22283](https://arxiv.org/abs/2606.22283), per a search snippet [unverified]; a ViT-B/16 tracker on an iPhone 16 at about 18 ms, 384×384, compute units "all" ([mvpfactory](https://mvpfactory.io/blog/wiring-core-ml-to-an-on-device-vision-transformer-for-real-time-object-tracking)) [community, unverified].

**Android GPUs, wgpu and 16-bit floats**
- WebGPU's `shader-f16` needs `uniformAndStorageBuffer16BitAccess`, which "excludes all Adreno GPUs". Shares of Android reports in the public Vulkan device database, [gpuinfo.org](https://vulkan.gpuinfo.org): `shaderFloat16` 76.5%, `storageBuffer16BitAccess` 64%, `uniformAndStorageBuffer16BitAccess` 42%. The working group kept the requirement and allows a polyfill (closed 2025-10-09) ([gpuweb issue 5006](https://github.com/gpuweb/gpuweb/issues/5006)) [official].
- wgpu-hal's Vulkan backend reportedly needs the same three features before offering `SHADER_F16` ([a Go port's PR](https://github.com/gogpu/wgpu/pull/378)) [unverified]. wgpu 31.0.1's docs list SHADER_F16 for Vulkan, Metal, DX12 and WebGPU ([Features](https://docs.rs/wgpu/latest/wgpu/struct.Features.html)) [official].
- Driver failures seen in Dawn (Chrome's WebGPU, which also compiles WGSL to SPIR-V for Vulkan): Mali loses the device on ONNX Runtime's WebGPU MatMul and Conv ([onnxruntime issue 34104](https://github.com/microsoft/onnxruntime/issues/34104)); an Adreno driver can't link a Q4_K matvec shader ([unkernel issue 144](https://github.com/pithings/unkernel/issues/144)) [community]. Whether wgpu hits them is [inferred]. A Snapdragon-only Vulkan driver bug in wgpu rendering: [wgpu issue 6340](https://github.com/gfx-rs/wgpu/issues/6340) [maintainer].
- The only transformer-on-Android-through-wgpu report found is burn issue 4541, which failed.

| Name | License | wgpu / backend | Last activity | iOS | Android | Web | TripoSR / ViT shown |
|---|---|---|---|---|---|---|---|
| Lux3D | Apache-2.0 | FerrisMind Candle fork, wgpu 29 | 2026-12-22 | no build; Metal untested | no build | no | TripoSR on desktop CUDA, Vulkan, WGPU, CPU |
| FerrisMind/candle | MIT OR Apache-2.0 | wgpu 29 + ash 0.38 | 2026-12-20 | not mentioned | claimed, no run | WebGPU claimed | via Lux3D |
| Candle (upstream) | MIT OR Apache-2.0 | CPU, CUDA, Metal; wgpu PR open | 0.11.1, 2026-10-31 | Metal crash fixed 2025-11 | not documented | wasm on CPU | not TripoSR |
| burn | MIT OR Apache-2.0 | CubeCL wgpu | 2026-12-21 | listed; LLM output wrong | listed; LLM output wrong | WebGPU | no ViT on a phone |
| wonnx | MIT OR Apache-2.0 | old wgpu | archived 2025-05 | listed | listed | yes | Squeezenet only |
| ratchet | MIT | WebGPU and CPU | 2026-09-24 | no | no | yes | Moondream |
| web-rwkv | not confirmed | wgpu | 2026-06-01 | no | no | wasm | RWKV only |

**Not confirmed (A):** Lux3D's memory use and whether its timings include meshing; whether its Metal or wgpu path runs on any Apple device; which Candle release has the iOS Metal fix; wgpu-hal's exact `SHADER_F16` condition in the Rust source; any Neural Engine against GPU figure for a ViT-B on an iPhone; any working Rust ViT through wgpu on a phone; web-rwkv's license.

### B. Lux3D and the Candle fork in depth
Code read at Lux3D `main` b730ee5 and the fork's pinned commit 3cc6736 (still the tip of its `wgpu/vulkan` branch) [maintainer unless marked]. **Correction to A:** TripoSR's weights don't only load as F32; Lux3D ships F16, Q8_0 and K-quant packages, though its TripoSR path asks for F32 (below).

**Lux3D's shape**
- Crates: `lux3d-core`, `lux3d-cli`, `lux3d-server-core` (an embeddable web router), `lux3d-server`. The README documents the CLI and web API, no library API for `lux3d-core`.
- Models: Pi3, Pi3X, TripoSR, VGGT, TripoSG, TRELLIS.2. Background removal (`runtime/rmbg.rs`, `rmbg2.rs`, RMBG-2.0) is used through TRELLIS.2 and TripoSG.
- Tests: `tests/runtime_triposr.rs` compares each stage with a PyTorch dump by maximum absolute difference: preprocessed image 1e-5; image tokens 1e-3; scene codes 0.743 ("the only intentionally relaxed" gate); backbone and detokenizer 0.0062; triplane queries 0.002 (features), 0.005 (density), 0.002 (color); mesh vertex count within 100, faces within 10, bounding box within 1e-3. The tests demand CUDA (`Device::new_cuda(0)`) and read reference files not in the repo.
- CI (manual dispatch only): `ci.yml` runs `cargo check` and library unit tests on Ubuntu 24.04 and Windows 2022, CPU only; `metal.yml` builds, runs unit tests and a quantization probe on macos-15, with no model run.
- Docs: 11 files in `docs/`, no roadmap. One issue ever ([Lux3D issue 3](https://github.com/FerrisMind/Lux3D/issues/3)); 6 stars, 1 fork.

**The fork's wgpu backend**
- Origin: not PR 3379 rebased [inferred from structure]. PR 3379 uses a `wgpu_backend/` folder, a `wgpu-compute-layer` crate and a 15 KB `build.rs`; the fork has one `candle-core/src/wgpu_backend.rs` and no compute-layer crate. The fork's shader folder holds ggml's MIT license ("Copyright (c) 2023-2026 The ggml authors", `candle-wgpu-kernels/src/shaders/LICENSE`); its shader names (`mul_mat_decls.tmpl`, `embed_wgsl.py`, `get_rows`, `set_rows`) match llama.cpp's WebGPU backend [inferred]. Every visible commit in the comparison with upstream is FerrisMind's.
- Size: `wgpu_backend.rs` 979,081 bytes; `vulkan_backend.rs` 830,440 bytes; 71 WGSL files (452 KB); a 119 KB `lib.rs`. 586 commits ahead of huggingface `main`, 12 behind; common ancestor c68b249, 2026-10-02 (GitHub compare API).
- Ops (the fork's parity manifest, baseline 943192e): matmul "Optimized"; conv2d "Verified"; conv_transpose2d "Native"; upsample_bilinear2d "Native"; index_select and gather "Verified"; gelu, gelu_erf and silu "Verified". The fork's wgpu CI (`ci_wgpu.yaml`) runs `layer_norm`, `softmax` and `sdpa` tests on wgpu.
- f16 and bf16: native f16 needs the adapter's `SHADER_F16`, otherwise it's emulated in f32; bf16 is always emulated (the fork's [`backend-parity.md`](https://github.com/FerrisMind/candle/blob/3cc6736812fe39332eeb07bd5339a562a786ed79/docs/backend-parity.md)).
- Quantized matmul on wgpu runs packed (Q4_0 to Q6K listed; Q4K, Q5K, Q6K not verified). Lux3D turns it off and dequantizes Q8_0 at load because the packed shader is "~10x slower than the dense GEMM": the result is dense F32 (F16 only for TRELLIS.2's F16 stages). K-quants fail at TripoSR's size on wgpu: a dispatch "exceeds the 65,535-workgroup limit" (Lux3D's [`weights.md`](https://github.com/FerrisMind/Lux3D/blob/main/docs/weights.md)).
- Memory: buffers pooled by size, the pending list capped at 512 buffers ("= 2GB … held pending" worst case); byte caps through `CANDLE_WGPU_POOL_MAX_BYTES` and `CANDLE_WGPU_INFLIGHT_MAX_BYTES` (the fork's [`perf-memory-audit-2026-08-19.md`](https://github.com/FerrisMind/candle/blob/3cc6736812fe39332eeb07bd5339a562a786ed79/docs/perf-memory-audit-2026-08-19.md); Lux3D's [`performance.md`](https://github.com/FerrisMind/Lux3D/blob/main/docs/performance.md)).
- Shaders: WGSL embedded with `include_str!`, compiled when wgpu creates the pipeline, cached by a hash of the WGSL; CI checks every shader with `naga-cli`.
- Testing: all on an RTX 3060 under Windows, wgpu 29.0.4 over Vulkan. No macOS, Metal, iOS, Android or browser CI job.

| TripoSR op | wgpu kernel | Status |
|---|---|---|
| matmul (ViT attention, linears) | `mul_mat*.wgsl` | Optimized; cooperative matrix optional |
| softmax | `soft_max*.wgsl`, fused | tested in CI |
| attention (`exact_sdpa_heads`) | matmul + softmax; `flash_attn_*.wgsl` exist | tested in CI (`sdpa`) |
| layer norm | `layernorm.wgsl` | tested in CI |
| group norm | made from reductions [inferred] | reductions Verified |
| conv2d | `conv2d.wgsl` | Verified |
| conv_transpose2d | `conv_transpose2d.wgsl` | Native |
| gelu_erf, silu, exp | `unary.wgsl` | Verified |
| embedding / index_select (triplane sampling) | `get_rows.wgsl`, `index_select_map.wgsl` | Verified |
| interpolate | resizing on the CPU; `upsample.wgsl` exists | Native |
| Q8_0 quantized matmul | `mul_mat_vec.wgsl` | Optimized, but Lux3D dequantizes |

**wgpu 29 → 31** ([wgpu CHANGELOG.md](https://raw.githubusercontent.com/gfx-rs/wgpu/trunk/CHANGELOG.md)) [official]
- 30.0 (2026-07-01): `BufferBinding` converts from a buffer slice with `TryFrom` (#8505); `get_mapped_range` returns a `Result` (#9281); immediates follow the WebGPU spec (#9280); a zero-size `write_buffer` errors on a bad offset or missing `COPY_DST` (#9374); Metal capped at 29 buffers per type (#9709).
- 31.0 (2026-12-04): `DeviceDescriptor` gains `default_queue` (#10109); `Queue::submit` returns `Option<SubmissionIndex>` (#10218); `get_mapped_range` errors on the wrong mapping mode, and buffer views must not live across `poll` or `submit` (#10307); pipeline layouts declare a large enough `immediate_size` (#9711); WGSL needs `enable wgpu_f64;` for `f64` (#10982), which touches `mul_mat_f64.wgsl` and `set_rows_f64.wgsl`; shader-module errors no longer carry compiler messages (#10173).
- Call sites in `wgpu_backend.rs` (read in 10 slices, approximate): 3 `get_mapped_range`, ~3 `map_async`, ~11 `.poll(`, ~6 `.submit(`, 2 `DeviceDescriptor`, 2 `request_device`, 1 `create_shader_module`, 1 `create_compute_pipeline`, 6 `BindingResource::Buffer`, 2 `BufferBinding`, 40+ mentions of immediates; other files uncounted. `lux3d-core` also depends on wgpu "29" directly, to check for `SHADER_F16`.
- No wgpu 30 or 31 branch in either fork. h3ckman/candle's five branches match FerrisMind's commit for commit; h3ckman/Lux3D's `main` is identical to upstream.

**Memory options for TripoSR's weights** (Lux3D's [`weights.md`](https://github.com/FerrisMind/Lux3D/blob/main/docs/weights.md))
- Packages: F32 1.56 GiB, F16 0.78 GiB, Q8_0 0.42 GiB, Q4_K 0.23 GiB. F16 is within 0.0014% Chamfer distance on every backend; Q4_K "still loses surface topology" (voxel IoU 0.68).
- Q8_0 on wgpu is dequantized at load to dense F32, so it probably saves no resident GPU memory [inferred].
- Safetensors are memory-mapped as a fallback; a GGUF file is preferred when present (`weights/mod.rs`).
- No per-stage freeing: all five sub-models sit in one bundle cached per device (`runtime/triposr.rs`). F16 math on wgpu is used only in TRELLIS.2's dense stages; `triposr.rs` asks for `DType::F32`.

**iOS and Android builds**
- C/C++: `meshopt` (meshoptimizer) and `xatlas-rs-v2` (xatlas) build C++ through `cc`. `ash` and `cudarc` only with the `vulkan` and `cuda` features. `gemm` is pure Rust. `.cargo/config.toml` sets only Windows MSVC static-runtime flags.
- The TripoSR path has no mobile `cfg` blocks; its only `cfg` is `vision-preproc`. The fused triplane kernel is Vulkan-only; wgpu uses the general path.
- The fork's `candle-core` pulls in `tokenizers` on every target except wasm; on wasm it uses wgpu 29 with WebGPU features only. Lux3D's `fs2`, `hf-hub` (ureq) and `rayon` probably need gating on the web [inferred].
- Upstream Candle's Metal backend on iOS: older bugs ([issue 1841](https://github.com/huggingface/candle/issues/1841): managed storage mode panics on iOS, a 256 MB buffer limit) and [issue 2322](https://github.com/huggingface/candle/issues/2322) (closed as completed 2025-11-22). Today's `candle-metal-kernels/src/metal/device.rs` has an iOS-simulator workaround. No iOS build in CI found.

**Licenses:** Lux3D Apache-2.0; the fork's crates MIT OR Apache-2.0; its shaders carry ggml's MIT license (needs a notice). [`mcubes`](https://crates.io/crates/mcubes) MIT, [`lin_alg`](https://crates.io/crates/lin_alg) MIT, [`xatlas-rs-v2`](https://crates.io/crates/xatlas-rs-v2) MIT, [`isomesh`](https://crates.io/crates/isomesh) MIT OR Apache-2.0. No GPL, AGPL, LGPL or non-commercial license found; other dependencies not opened [unverified].

**Readiness**
- [Lux3D issue 3](https://github.com/FerrisMind/Lux3D/issues/3): on AMD with Vulkan, the Q8_0 matmul assumed a fixed block size, left tile columns 32–64 unwritten and produced NaN meshes; fixed in release b240 with a `vulkan_q8_matmul_parity` test. Hardware-specific GPU bugs are real here.
- wgpu runs 3.0 to 5.9 times slower than CUDA on warm runs, blamed on "WGSL GEMM quality" (Lux3D's [`performance.md`](https://github.com/FerrisMind/Lux3D/blob/main/docs/performance.md)). No Apple GPU numbers anywhere.
- Effort signals: one 979 KB backend file plus 452 KB of WGSL, one author, 586 commits; the wgpu calls sit in roughly the first 300 KB (about 35 sites plus about 40 immediates mentions) and `lux3d-core`'s direct wgpu 29 dependency; two f64 shaders need `enable wgpu_f64;` under wgpu 31; no Apple or mobile CI in either repo, and the TripoSR tests demand CUDA; no per-stage freeing; quantized weights don't shrink resident memory on wgpu; two C++ build dependencies (meshoptimizer, xatlas).

**Not confirmed (B):** exact call-site counts (read in slices); the manifest's layer-norm and softmax entries; the licenses of unopened dependencies; whether the backend builds for `aarch64-apple-ios`; what wgpu 30's rename "to `dispatch_workgroups`" (#9362) covers; Lux3D commit 50c3fc54.

Sources for B: [FerrisMind/Lux3D](https://github.com/FerrisMind/Lux3D), [FerrisMind/candle at 3cc6736](https://github.com/FerrisMind/candle/tree/3cc6736812fe39332eeb07bd5339a562a786ed79), [Candle PR 3379](https://github.com/huggingface/candle/pull/3379), and the links above.

### C. Lux3D's models and dependency tree
Read from Lux3D `main` at b730ee5723d6a6e262990d62fbdb9bcc74a72bdd; raw files under `https://raw.githubusercontent.com/FerrisMind/Lux3D/main/`, cited by path (`README.md`, `models.md` and `weights.md` in its docs folder, `crates/lux3d-core/src/contracts/family.rs`) and the Hugging Face API at `https://huggingface.co/api/models/<id>` [maintainer unless marked].

**The models**
- Each model auto-downloads its canonical package from `oxide-lab/<name>` on Hugging Face (`family.rs`).
- Inference-only times on an RTX 3060 (`README.md`): TripoSR 1.23 s CUDA, 3.36 s Vulkan, 4.89 s WGPU; Pi3 (5 frames) 4.82 s CUDA; Pi3X (6 frames) 7.00 s; VGGT (3 frames) 6.76 s; TripoSG preview 6.84 s at about 8.5 GiB; TRELLIS.2 1024 cascade with texture 438 s at about 7.8 GiB. Metal is "only build-checked in CI; inference parity isn't validated."
- Pi3's license, where sources disagree: Lux3D's [`models.md`](https://github.com/FerrisMind/Lux3D/blob/main/docs/models.md) says code BSD-2-Clause for academic use, commercial by contacting the authors; Pi3's GitHub LICENSE is BSD-3-Clause ([API](https://api.github.com/repos/yyfz/Pi3/license)); Hugging Face `yyfz233/Pi3` says bsd-2-clause; the [Pi3 README](https://raw.githubusercontent.com/yyfz/Pi3/main/README.md) says the weights of Pi3 and Pi3X are CC BY-NC 4.0, "strictly non-commercial" [official].
- VGGT: the code's own license is a custom "VGGT License" v1 (2025-07-29) with no non-commercial clause, plus an acceptable-use policy ([API](https://api.github.com/repos/facebookresearch/vggt/license)); `facebook/VGGT-1B` is cc-by-nc-4.0; `facebook/VGGT-1B-Commercial` is "other" / vggt-aup-license, gated "manual" (each request reviewed by hand) [official].
- TRELLIS.2: arXiv 2512.14692; upstream needs a 24 GB NVIDIA GPU; it also uses nvdiffrast and nvdiffrec, each under its own license [official].
- TripoSR in Lux3D: no background removal; RGBA alpha is composited over 0.5 gray, RGB passes through; DINO normalization at 512² (`preprocess/triposr.rs`); no helper model.

| Model | Does what | License (code / weights) | Size | Relevance [inferred] |
|---|---|---|---|---|
| TripoSR (Tripo AI, Stability AI) | one photo → colored mesh | MIT / MIT (`stabilityai/TripoSR`, `oxide-lab/TripoSR`) | 1.68 GB; F16 0.78 GiB, Q8_0 0.42 GiB, Q4_K 0.23 GiB | direct |
| Pi3 (Shanghai AI Lab and others, arXiv 2507.13347) | several photos → camera poses, point maps, confidence | disputed BSD-3 or BSD-2 / CC BY-NC 4.0 | 3.84 GB; Q8_0 0.95 GiB | scan-style; weights non-commercial |
| Pi3X | Pi3 plus optional pose, intrinsics and depth inputs; near-metric scale | BSD-3 / CC BY-NC 4.0 | 5.44 GB; Q8_0 1.37 GiB | non-commercial |
| VGGT-1B (Meta) | several photos → poses, depth, points, tracks; exports COLMAP | VGGT License / CC BY-NC 4.0; the Commercial checkpoint under the gated AUP license | ~5.03 GB; Q8_0 1.33 GiB | scans; commercial use needs the gated checkpoint |
| TripoSG (VAST) | one photo (or a scribble) → mesh via an SDF | MIT / MIT | ~5.76 GB; Q8_0 1.97 GiB | photo to mesh; uses RMBG-1.4 |
| TRELLIS.2-4B (Microsoft) | one photo → mesh with PBR textures; textures an existing mesh | MIT / MIT | 16.25 GB; Q8_0 9.53 GiB | heavy; needs DINOv3 and RMBG-2.0 helpers |
| RMBG-1.4 (BRIA), TripoSG's helper | background mask | bria-rmbg-1.4, non-commercial | F16 0.08 GiB | non-commercial |
| RMBG-2.0 (BRIA), TRELLIS.2's helper | background mask | "other", linked to CC BY-NC 4.0; gated "auto" | F16 0.82 GiB | non-commercial |
| DINOv3 ViT-L/16 (Meta), TRELLIS.2's helper | image encoder | gated Meta license per Lux3D's docs [unverified] | not checked | gated |
| DINOv2 (Pi3, VGGT, TripoSG), ALIKED and SuperPoint (VGGT tracking) | encoders, keypoints | "retain upstream licenses" [unverified] | not checked | VGGT only |

**Lux3D's direct dependencies**
- Workspace license Apache-2.0, Rust 1.85. In `lux3d-core` only `mistralrs-vision`, `wgpu` and `pollster` are optional; everything else always compiles. The only features are the backends (`cuda`, `metal`, `wgpu`, `vulkan`) and `vision-preproc` (`crates/lux3d-core/Cargo.toml`). No GPL-family license among those checked.
- Runtime downloads: `hf-hub` 0.5 (Apache-2.0, sync, `ureq`). With no model path, `load_canonical_weights` tries the cache and, on any failure (a bad checksum included), downloads from `oxide-lab/<family>`; with a path given, it never touches the network (`weights/mod.rs`). Cache: `LUX3D_MODEL_CACHE` or `dirs::cache_dir()/LuxRT/models`. User agent "ferrismind/LuxRT"; reads `HF_TOKEN`.
- `reqwest` in server-core fetches media by URL, with an SSRF policy (`url_policy.rs`); whether `utoipa-swagger-ui` downloads assets at build time is [unverified].

| Crate | Purpose | License | Needed for TripoSR only? |
|---|---|---|---|
| candle-core, candle-nn, candle-transformers (fork) | tensor runtime | MIT OR Apache-2.0 | yes |
| mcubes 0.1.7 | marching cubes | MIT | yes (the streaming path has its own tables) |
| lin_alg 1.3.5 | vector math (`geometry/triposg.rs`) | MIT | likely, through mcubes [inferred] |
| isomesh 0.0.15 | isosurface extraction | MIT OR Apache-2.0 | no (not imported in the files read) |
| meshopt 0.7.0 | meshoptimizer bindings (C++) | MIT OR Apache-2.0 | no; the QEM simplifier is hand-written |
| xatlas-rs-v2 0.1.4 | UV unwrapping, vendored C++ xatlas (a republished fork) | MIT | no; TRELLIS.2 only |
| hf-hub 0.5.0 | downloads weights | Apache-2.0 | only for auto-download |
| fs2 0.4.3 | file locks; last release 2018 | MIT/Apache-2.0 | no |
| mistralrs-vision 0.8.1 (optional) | image preprocessing | MIT | no |
| nalgebra 0.34.2 | linear algebra | Apache-2.0 | unknown |
| wgpu 29, pollster (optional) | adapter probe | MIT OR Apache-2.0 [unverified] | only with wgpu |
| image, safetensors, serde, serde_json, sha2, rayon, flate2, dirs, rustc-hash, thiserror, anyhow, ndarray, ndarray-npy | images, weights, checksums, parallelism, compression, NumPy files | not fetched; usually MIT and/or Apache-2.0 [unverified] | most yes; ndarray-npy unclear |
| tokenizers (through candle-core, not on wasm) | text tokenizers | Apache-2.0 [unverified] | transitive |
| clap (CLI); axum, tokio, reqwest, utoipa, utoipa-swagger-ui 9.0.2, zip, metrics, metrics-exporter-prometheus, uuid, base64, tower-http (server) | CLI; web serving | utoipa-swagger-ui MIT OR Apache-2.0; the rest unverified | no |

**What the Candle fork adds** (against upstream's root `Cargo.toml` and `candle-core/Cargo.toml`): two crates, `candle-wgpu-kernels` and `candle-vulkan-kernels` (MIT OR Apache-2.0, no dependencies); new dependencies `ash` 0.38 (Vulkan), `gpu-allocator` 0.28, `wgpu` 29, `pollster`, `futures-channel` and `smallvec`, all optional behind `vulkan` or `wgpu` except `smallvec` (licenses not fetched; usually MIT OR Apache-2.0 [unverified]). The fork's crates are versioned 0.1.0, apart from upstream's 0.11.x.

**Running only TripoSR**
- It needs `lux3d-core` with one backend; with Metal only build-checked, CPU or Metal would be the iPhone route [inferred]. `lux3d-cli`, `lux3d-server` and `lux3d-server-core` are separate crates and can be left out.
- There are no per-model features: the other models' code, `hf-hub`, `xatlas-rs-v2`, `meshopt`, `isomesh` and `fs2` always compile into `lux3d-core`; removing them needs code changes [inferred]. The downloader can be skipped at run time with a local path, but still compiles in.

**Mesh post-processing**
- TripoSR: marching cubes at 256³, then welding identical vertices; no smoothing, simplification or repair; per-vertex colors; written as produced, with no scaling or unit conversion. Not guaranteed closed: the surface is never capped at the grid's edge (`geometry/triposr.rs`).
- Mesh writers: GLB, OBJ, PLY and STL, hand-written; STL drops color (`export/mesh.rs`). TripoSG: marching cubes plus vertex welding (`geometry/triposg.rs`).
- TRELLIS.2: hole filling; remeshing (a port of CuMesh's dual contouring); a hand-written QEM simplifier; non-manifold repair, small-part removal and orientation fixing; xatlas UV unwrapping and CPU PBR texture baking; no smoothing; nothing claims watertight output ([`trellis2.md`](https://github.com/FerrisMind/Lux3D/blob/main/docs/trellis2.md), `geometry/mesh_ops.rs`, `qem.rs`, `uv_atlas.rs`). The docs say TRELLIS.2's simplification uses meshopt; the code uses its own QEM.

**Not confirmed (C):** where `meshopt`, `isomesh`, `fs2` and `ndarray-npy` are used; the licenses of `image`, `safetensors`, `tokenizers`, `ash`, `gpu-allocator`, `wgpu` and the server crates; the DINOv2, DINOv3, ALIKED and SuperPoint licenses; the paper IDs for TripoSR (2403.02151), VGGT (2503.11651) and TripoSG (2502.06608) came from memory; whether TripoSR's checkpoint bundles a DINO encoder; which Pi3 code license is right.

### D. Background removal for the cut-out
Each phone timing comes from one device, and the asset list on BiRefNet v1's GitHub release couldn't be opened.

**BiRefNet** [official unless marked]
- Code MIT. The [author's README](https://github.com/ZhengPeng7/BiRefNet) says the released weights "may be used commercially" under MIT, labeled "not legal advice".
- From the Hugging Face API: [BiRefNet_lite](https://huggingface.co/api/models/ZhengPeng7/BiRefNet_lite) MIT (`license: mit` in cardData and tags; [card](https://huggingface.co/ZhengPeng7/BiRefNet_lite)), 44.36M parameters, 177.6 MB (F32); [BiRefNet_lite-2K](https://huggingface.co/api/models/ZhengPeng7/BiRefNet_lite-2K) MIT, 44.36M, 177.6 MB; [BiRefNet](https://huggingface.co/api/models/ZhengPeng7/BiRefNet) MIT, 220.7M, 444.5 MB (F16); [BiRefNet_dynamic](https://huggingface.co/api/models/ZhengPeng7/BiRefNet_dynamic) MIT, 220.7M, 444.5 MB; [BiRefNet-matting](https://huggingface.co/api/models/ZhengPeng7/BiRefNet-matting) MIT, 220.7M, 885 MB (F32).
- Backbone: Swin-T for lite (`swin_v1_t`), Swin-L for the full model. Input: default 1024²; lite-2K 2560×1440; HR trained at 2048²; dynamic trained on 256² to 2304².
- The full model per image, FP32 / FP16: A100 86.8 / 69.4 ms, RTX 4090 95.8 / 57.7 ms; inference memory 4.8 GB FP32, 3.5 GB FP16.
- Quality on DIS-VD (S, wF, HCE): Swin-L .911 / .875 / 1069; Swin-T (lite) .882 / .830 / 1175. No HRSOD lite-against-full figures found.
- The general weights' training data: DIS5K-TR plus DIS-TEs, DUTS, HRSOD, UHRSD, HRS10K, P3M, TR-humans; no dataset terms given. With DIS-TEs in training, the general weights' DIS-TE scores aren't held out [inferred].
- [BiRefNet-V2](https://github.com/ZhengPeng7/BiRefNet-V2) (2026): code MIT; weights also under Meta's DINOv3 License (commercial use allowed with restrictions such as no military use). V2 lite: a DINOv3-S+ backbone, 35.4M parameters; ONNX 144 / 72 / 42 MB (fp32 / fp16 / 8-bit), fixed 1024²; DIS-TE1~4 maxF .911 (V2 .936, v1 .896); RTX 5090 54.3 FPS, 1.2 GiB; trained on DIS5K-TR only; general V2 weights "not trained yet". The author argues datasets' non-commercial terms don't pass to users of the weights (his view, not legal advice).

**Ports** [community unless marked]
- ONNX: official files on the [v1 release](https://github.com/ZhengPeng7/BiRefNet/releases/tag/v1) (asset list unreadable); [onnx-community/BiRefNet_lite-ONNX](https://huggingface.co/api/models/onnx-community/BiRefNet_lite-ONNX?blobs=true) 224 MB fp32, 114.5 MB fp16, MIT; [alspinu/clearcut-birefnet-lite-mobile](https://huggingface.co/alspinu/clearcut-birefnet-lite-mobile), an 80 MB ONNX from the upstream lite weights, MIT, peaking at about 1 GB on the CPU at 1024² against about 9 GB for the published export.
- Core ML: [miracle2k/birefnet-lite-coreml](https://github.com/miracle2k/birefnet-lite-coreml) (MIT tooling), a 95 MB fp16 package, CPU_ONLY recommended; DIS-TE1 maxF .9657 at fp16 against .9659 at fp32 ([RESULTS.json](https://raw.githubusercontent.com/miracle2k/birefnet-lite-coreml/main/RESULTS.json)); [twn39/BiRefNet-V2_lite-DIS5K-CoreML](https://huggingface.co/twn39/BiRefNet-V2_lite-DIS5K-CoreML) 43–69 MB.
- Rust: [nusu-github/BiRefNet-Burn](https://github.com/nusu-github/BiRefNet-Burn), MIT/Apache-2.0, all 15 official presets including Swin-T, a `wgpu` backend plus Metal and Vulkan, marked "[Alpha]" and "noticeably slower" than PyTorch and ONNX, not on crates.io, needs Burn 0.22.1.
- GGUF: Acly/BiRefNet-GGUF, listed in the BiRefNet README [unverified].
- Upstream Candle has no BiRefNet; it has `segment_anything` and `segformer` (the listing cut off after `siglip`) ([models](https://github.com/huggingface/candle/tree/main/candle-transformers/src/models)) [maintainer]. FerrisMind/candle's README mentions no background remover. Lux3D takes RMBG-2.0 as a separate supplied model, only for TRELLIS.2.

**Phone runs** [community]
- BiRefNet-V2 lite, Core ML, iPhone 17 Pro (iOS 26.2), warm ([twn39](https://huggingface.co/twn39/BiRefNet-V2_lite-DIS5K-CoreML)): at 512², GPU 57 ms, about 409 MB peak; Neural Engine 100 ms, 58 MB. At 1024², GPU 287 ms, 235 MB; Neural Engine 872 ms, 79 MB. A cold Neural Engine load takes 10–20 s.
- BiRefNet-V2 lite, LiteRT, Galaxy S26+ GPU: 2.28 s per image at 1024², a 144 MB file, about 700 MB free memory ([nnopt-dev](https://huggingface.co/nnopt-dev/BiRefNet-V2_lite-DIS5K-LiteRT)) [unverified, search snippet].
- BiRefNet_lite v1: no published phone timing.

**Alternatives** [official unless marked]
- [RMBG-2.0](https://huggingface.co/briaai/RMBG-2.0): "CC BY-NC 4.0 license for non-commercial use. Commercial use is subject to a commercial agreement with BRIA." BiRefNet architecture, 220.7M parameters, 885 MB, 1024², gated. A [Core ML port](https://huggingface.co/VincentGOURBIN/RMBG-2-CoreML) exists, still CC BY-NC [community].
- [RMBG-1.4](https://huggingface.co/briaai/RMBG-1.4): "source-available model for non-commercial use … Commercial use is subject to a commercial agreement with BRIA." IS-Net base, 44.1M parameters, 176 MB, 1024².
- [U2-Net / U2-Netp](https://github.com/xuebinqin/U-2-Net): code Apache-2.0, the weights' license not stated; 176.3 MB and 4.7 MB, 320². [IS-Net](https://github.com/xuebinqin/DIS): code Apache-2.0, weights not stated. [InSPyReNet](https://github.com/plemeri/InSPyReNet): MIT repo, weights not stated.
- [MODNet](https://github.com/ZHKKKe/MODNet): Apache-2.0, said to cover its models; portraits only.
- [BEN2](https://huggingface.co/PramaLLC/BEN2): MIT, 94.6M parameters, 380 MB, an ONNX file; trained on DIS5K plus about 22K proprietary images.
- [MobileSAM](https://github.com/ChaoningZhang/MobileSAM): Apache-2.0, 9.66M parameters, about 12 ms per image on a GPU, ONNX export.
- [MediaPipe MagicTouch](https://developers.google.com/edge/mediapipe/solutions/vision/interactive_segmenter): points or strokes mark the object; 768² input, int8; Android, iOS, macOS, web, Python; 208 ms on a Pixel 10 CPU; a soft mask; no license stated on the page read.
- [rembg](https://github.com/danielgatis/rembg): MIT; its default model is now `bria-rmbg`, which is RMBG-2.0 [maintainer].
- Newer, from search snippets only [unverified]: withoutBG Open (Apache-2.0), nobg/FeyNobg (Apache-2.0), MVANet (MIT). Not checked: EfficientSAM, SAM 2 tiny.

**Apple Vision**
- [`VNGenerateForegroundInstanceMaskRequest`](https://developer.apple.com/tutorials/data/documentation/vision/vngenerateforegroundinstancemaskrequest.json): iOS and iPadOS 17.0, macOS 14.0, visionOS 1.0; "generates an instance mask of noticable objects to separate from the background" [official]. On-device, soft scaled masks, and the Swift `GenerateForegroundInstanceMaskRequest` on iOS 18 [unverified this round; round 5's *What it means for us* has its sources].
- A 30-photo comparison: BiRefNet_lite 28 good / 0 wrong, Vision 26 / 2, IS-Net 21 / 3; on an M4 Pro, Vision 0.16 s, BiRefNet_lite on WebGPU in a browser 1.2 s ([polotno PR 10](https://github.com/polotno-project/polotno-studio-app/pull/10)) [community]. A one-photo edge test: BiRefNet-lite's edge band 2.33 px against Vision's 4.05 px ([dev.to](https://dev.to/wisly/seven-rembg-models-on-one-photo-same-mask-edges-36x-apart-premultiplied-output-389j)) [community]. No formal benchmark found.

**TripoSR's preprocessing** [official]
- [`run.py`](https://raw.githubusercontent.com/VAST-AI-Research/TripoSR/main/run.py): `rembg.new_session()`, `remove_background`, then `resize_foreground(image, foreground_ratio)` with default 0.85; composites onto 0.5 gray as `image[:,:,:3]*alpha + (1-alpha)*0.5`; with `--no-remove-bg` it expects "an RGB image with gray background and properly-sized foreground."
- [`tsr/utils.py`](https://raw.githubusercontent.com/VAST-AI-Research/TripoSR/main/tsr/utils.py): skips removal when the image has transparency; crops to alpha > 0, pads to a square, pads again by 1/ratio. Alpha is a weight, so soft edges blend into the gray [inferred].
- No primary source says how much mask quality matters. One community issue reports u2net filling the gaps between wheel spokes ([Erlenfall issue 492](https://github.com/Gamperle/Erlenfall/issues/492)) [unverified].

| Name | License (code / weights) | Size | Input | Quality | Rust / ONNX | Phone runs |
|---|---|---|---|---|---|---|
| BiRefNet_lite (v1) | MIT / MIT | 44M, 178 MB | 1024² | DIS-VD S .882 | Burn (wgpu, alpha); ONNX 224/115/80 MB | Core ML exists; no timing |
| BiRefNet_lite-2K | MIT / MIT | 44M, 178 MB | 2560×1440 | not stated | Burn | none |
| BiRefNet (full) | MIT / MIT | 221M, 444 MB | 1024² | DIS-VD S .911 | Burn; ONNX | none |
| BiRefNet-V2 lite | MIT / MIT + DINOv3 | 35M, 72 MB fp16 | 1024² | maxF .911 | ONNX | iPhone 17 Pro GPU 57–287 ms; S26+ 2.28 s |
| RMBG-2.0 | MIT / CC BY-NC | 221M, 885 MB | 1024² | none published | ONNX, Core ML | non-commercial |
| RMBG-1.4 | not checked / BRIA non-commercial | 44M, 176 MB | 1024² | none published | ONNX | none |
| BEN2 | MIT / MIT | 95M, 381 MB | not stated | chart only | ONNX | none |
| U2-Net / U2-Netp | Apache / not stated | 176 / 4.7 MB | 320² | weaker edges (community) | ONNX through rembg | apps, no timings |
| IS-Net general | Apache / not stated | not stated | not stated | 21/30 in one test | ONNX (88 MB fp16) | none |
| MobileSAM | Apache / Apache | 9.7M | not stated | not stated | ONNX; Candle has SAM | none |
| MagicTouch | not stated | not stated | 768² | not stated | .task (LiteRT) | Pixel 10, 208 ms CPU |
| Apple Vision | system | built in | not stated | 26/30 in one test | — | iOS 17+ |

**Not confirmed (D):** the ONNX sizes on BiRefNet's v1 release; the weight licenses of U2-Net, IS-Net and InSPyReNet, and DIS5K's terms; input sizes for MobileSAM, BEN2 and IS-Net; MagicTouch's license and size; EfficientSAM and SAM 2 terms; any formal benchmark for Vision; any iPhone or iPad timing for BiRefNet_lite v1; Candle's model files after `siglip`.

### E. Downloading big models privately, with no secret in the app
The main gap: Apple doesn't document how its hosted-pack downloads are authenticated.

**Apple-hosted Background Assets packs** [official unless marked]
- Who can download: TestFlight and App Store apps, iOS 26 and later. Development builds run from Xcode download from a local mock server, `xcrun ba-serve`: HTTPS with your own trusted root certificate, Developer Mode, and a URL override in Settings > Developer. Nothing says a development build can reach Apple's copy ([overview](https://developer.apple.com/help/app-store-connect/manage-asset-packs/overview-of-apple-hosted-asset-packs/), [testing locally](https://developer.apple.com/tutorials/data/documentation/backgroundassets/testing-asset-packs-locally.json), [downloading](https://developer.apple.com/tutorials/data/documentation/backgroundassets/downloading-apple-hosted-asset-packs.json)).
- Public or tied to the app: no page says how downloads are authenticated. Apple-hosted packs need StoreKit's `StoreDownloaderExtension` ([AssetPackManager](https://developer.apple.com/tutorials/data/documentation/backgroundassets/assetpackmanager.json)), which suggests the App Store brokers delivery [inferred]; that the URLs aren't public is [unverified].
- Limits and cost: 200 GB of compressed packs and 200 packs per app record, shared across platforms; each pack counts at its largest live version; no per-pack limit stated; hosting is "included in your Apple Developer Program membership" ([size limits](https://developer.apple.com/help/app-store-connect/reference/app-uploads/apple-hosted-asset-pack-size-limits/), [WWDC25 session 325](https://developer.apple.com/videos/play/wwdc2025/325/)).
- Upload: package with `xcrun ba-package` (or Apple's Linux tools) into `.aar`; upload with Transporter, `altool`, iTMSTransporter or the App Store Connect API, separately from builds ([creating packs](https://developer.apple.com/tutorials/data/documentation/backgroundassets/creating-managed-asset-packs.json)).
- Versions: each upload is a new version, not tied to a build; one live version per context (App Store, external TestFlight, internal TestFlight), reaching every build in that context (WWDC25 session 325).
- Review: internal testing as soon as processing ends; external TestFlight and the App Store need review ([statuses](https://developer.apple.com/help/app-store-connect/reference/app-uploads/apple-hosted-asset-pack-statuses/)).
- On demand: an `onDemand` pack downloads only when the app asks; the other policies are `essential` and `prefetch`.

**Signed short-lived links from object storage, and app checks**
- Amazon S3: links last up to 7 days with an IAM user's keys, never longer than temporary credentials; expiry is checked when a request starts, so a started download finishes and a resume after expiry fails ([presigned URLs](https://docs.aws.amazon.com/AmazonS3/latest/userguide/using-presigned-url.html)) [official]. $0.023 per GB-month, $0.09 per GB egress after 100 GB free, from third-party pages ([AWS pricing](https://aws.amazon.com/s3/pricing/), [Upstash](https://upstash.com/blog/aws-s3-pricing-explained-2026)) [unverified].
- Cloudflare R2: 1 second to 7 days; signed links work only on the account's R2 API domain, not a custom domain; a Worker's R2 binding can't create them (sign with an S3 client); egress free; storage $0.0185 per GB-month for new subscriptions from 2027-01-01 ($0.015 before); free tier 10 GB and 10 million reads ([presigned URLs](https://developers.cloudflare.com/r2/api/s3/presigned-urls/), [pricing](https://developers.cloudflare.com/r2/pricing/)) [official].
- Google Cloud Storage: up to 7 days; a link stops early if its key rotates ([signed URLs](https://docs.cloud.google.com/storage/docs/access-control/signed-urls)) [official]; about $0.020 per GB-month and $0.12 per GiB egress ([LeanOps](https://leanopstech.com/blog/google-cloud-storage-pricing-2026/)) [unverified, third-party].
- Backblaze B2: download tokens 1 second to 7 days ([b2_get_download_authorization](https://www.backblaze.com/apidocs/b2-get-download-authorization)); $6.95 per TB-month, first 10 GB free; egress free up to 3× storage, then $0.01 per GB, free without limit through partners such as Cloudflare ([pricing](https://www.backblaze.com/cloud-storage/pricing)) [official].
- Apple App Attest: development builds use a sandbox environment unless an entitlement selects production; TestFlight and the App Store always use production. Keep key attestations under about 100 per second across installs; roll out to at most 10 million users a day; assertions afterwards are unlimited ([preparing](https://developer.apple.com/tutorials/data/documentation/devicecheck/preparing-to-use-the-app-attest-service.json), [establishing integrity](https://developer.apple.com/tutorials/data/documentation/devicecheck/establishing-your-app-s-integrity.json)). Not available on a Mac, including iPhone apps on Apple silicon ([isSupported](https://developer.apple.com/tutorials/data/documentation/devicecheck/dcappattestservice/issupported.json)). Apple's pages disagree about app extensions; Simulator behavior not found [official].
- Google Play Integrity: 10,000 requests a day by default, more on request; verdicts cover app recognition, Play install and device trust ([overview](https://developer.android.com/google/play/integrity/overview)) [official].
- The smallest server: a Cloudflare Worker; free plan 100,000 requests a day at 10 ms of CPU each; paid $5 a month with 10 million requests ([limits](https://developers.cloudflare.com/workers/platform/limits/), [pricing](https://developers.cloudflare.com/workers/platform/pricing/)) [official]. Whether an App Attest check fits in 10 ms is [unverified].

**GitHub private releases**
- The assets API returns the file (with `Accept: application/octet-stream`) directly or by a 302 redirect ([release assets](https://docs.github.com/en/rest/releases/assets)) [official]. The page doesn't say a token is required or how long the redirect lasts; users report about 5 minutes, checked at the start ([discussion 169381](https://github.com/orgs/community/discussions/169381)) [community, unverified].
- Files under 2 GiB, up to 1,000 per release, no total or bandwidth limit ([about releases](https://docs.github.com/en/repositories/releasing-projects-on-github/about-releases)); a 4 GB model would need splitting. GitHub may "throttle your file hosting" when use is "significantly excessive" ([acceptable use, section 9](https://docs.github.com/en/site-policy/acceptable-use-policies/github-acceptable-use-policies)) [official]. A server holding a token and handing out redirect links is technically possible [inferred]; GitHub doesn't address it.

**Android** [official unless marked]
- [Play Asset Delivery](https://developer.android.com/guide/playcore/asset-delivery): install-time, fast-follow and on-demand; free hosting; 1.5 GB compressed per pack; install-time 4 GB total, fast-follow plus on-demand 30 GB, the whole app 34 GB, up to 100 packs ([size limits](https://support.google.com/googleplay/android-developer/answer/9859372)).
- [Play for On-device AI](https://developer.android.com/google/play/on-device-ai) (AI packs): beta, delivery library `0.1.1-alpha01`; the same three modes; free; 1.5 GB per pack; this page says a 4 GB cumulative app size, which conflicts with the 34 GB above; models only; target by chip, model or RAM; update with the app; a sideloaded app gets `REQUIRES_USER_CONFIRMATION`; local testing with `bundletool --local-testing` or Internal App Sharing.
- Whether pack files can be fetched without the Play client is [unverified].

**What "private" can mean on the device**
- iOS: files are encrypted per file under Data Protection classes; a jailbreak exploit can get past even the strongest class; encrypted backups can be brute-forced, so only a strong password protects them ([data protection classes](https://support.apple.com/guide/security/data-protection-classes-secb010e978a/web) [official], [HackTricks](https://hacktricks.wiki/en/mobile-pentesting/ios-pentesting/ios-basics.html) [community]). Packs live in the app group container shared with the downloader extension [inferred]; whether they're backed up, and their protection class, weren't found.
- Android: fast-follow and on-demand packs unpack into app-internal storage, unreadable by other apps and encrypted on Android 10 and later ([app-specific storage](https://developer.android.com/training/data-storage/app-specific)) [official]. Rooted devices can read it [inferred].
- Overall: once a model is on a device, its owner can extract it with a jailbreak or root [inferred]. These ways stop casual downloads from outside the app.

Costs for 1,000 downloads of 500 MB a month and about 5 GB stored [inferred arithmetic]:

| Way | Who can download | Secret in the app | Server | Cost a month | Limits | TestFlight / development |
|---|---|---|---|---|---|---|
| Apple-hosted packs | TestFlight and App Store installs | No | No | $0 | 200 GB, 200 packs per app; review for external TestFlight and the App Store | TestFlight yes; development only through the `ba-serve` mock |
| S3 signed + App Attest | installs the server accepts | No | Yes | ~$36 | 7 days at most | App Attest sandbox in development, production in TestFlight |
| R2 signed + Worker | the same | No | Yes | ~$0 | 7 days at most; no custom domain | the same |
| GCS signed | the same | No | Yes | ~$60 | 7 days at most | the same |
| B2 token | the same | No | Yes | ~$5 (≈$0 through Cloudflare) | 7 days at most | the same |
| GitHub private release | a server holding the token | No (the token is on the server) | Yes | $0 | files under 2 GiB; may be throttled | yes |
| Play PAD / AI packs | Play installs; sideloaded must confirm | No | No | $0 | 1.5 GB per pack; 30 GB (PAD); AI packs in beta | internal test track, Internal App Sharing, bundletool |

**Not confirmed (E):** how Apple authenticates hosted-pack downloads, whether packs are backed up and their protection class; how long GitHub's redirect links last; AWS and Google prices (third-party pages); App Attest in the Simulator; whether App Attest checks fit a Worker's 10 ms; which AI-pack size total applies; how Play Integrity treats debug builds.

### Corrections and differences from round 5
- Round 6 (A, B): section 3's [TripoSR-GGUF](https://huggingface.co/oxide-lab/TripoSR-GGUF) row lists only GGUF quantizations and says everything runs in Lux3D; Lux3D also ships an F16 package (0.78 GiB), runs marching cubes and vertex colors on the CPU, dequantizes Q8_0 to dense F32 at load on wgpu, and fails with K-quants at TripoSR's size on wgpu (B).
- Round 6 (D): MediaPipe's interactive segmenter (MagicTouch) is Apache-2.0 and 30.5 MB in round 5's *What it means for us*; round 6's reader found no license or size on the page read. Re-check before relying on either.

## Round 7 (2026-12-23): the Rust spike's results, and Android's hardware
_Read 2026-12-23 for [h3ckman/forge#336](https://github.com/h3ckman/forge/issues/336): the Rust spike's reports on [h3ckman/sampo-3d#73](https://github.com/h3ckman/sampo-3d/issues/73) (merged in [h3ckman/Lux3D#3](https://github.com/h3ckman/Lux3D/pull/3)) and a researcher's report on Android GPUs and NPUs, for the route decision (D-09's update of 2026-12-23). This part is the one home for these numbers; the plan, the explainer and D-09 link here. Same marks as above; [ours] marks a measurement by our own sessions._

### Summary
- **The Rust route works and is accurate, but slow on Apple's GPU today.** TripoSR runs end to end in Rust on wgpu through Lux3D and our Candle fork, and at 32-bit matches PyTorch (triplane max difference 0.013). Its image stages reach 1–18% of the M3 Max GPU's peak, against about 29% for Core ML on the same GPU, because Candle's matrix kernels don't use Apple's matrix units.
- **Reaching Core ML's GPU speed would take hand-written kernels,** about 10–13 working days, for 0.8–1.2 s against Core ML's 0.95 s on the GPU; it can't reach the Neural Engine's 0.55 s, and it adds 9.5 MB to the app.
- **Android is many vendors, GPUs and drivers.** GPU matrix units through Vulkan exist only on the newest Adreno GPUs, misbehave on Mali, and are limited in wgpu 31, which also turns off 16-bit math on every Adreno. Fast Android GPU engines are tuned per vendor, and LiteRT on Qualcomm's NPU ran the image reader's model family about 6.6× faster than LiteRT's GPU path.
- **The web:** WebGPU subgroups shipped; subgroup matrices are still a proposal.
- **Provisional:** the spike's wall times and throughput figures ran on a loaded Mac and wait for a re-run; the ratios (3× or more) and the code findings stand (below).

### The Rust spike on the Mac [ours]
**What runs** ([stops 1, 2 and 4](https://github.com/h3ckman/sampo-3d/issues/73#issuecomment-7980929769), on an M3 Max):
- TripoSR end to end in Rust on wgpu through Lux3D and our Candle fork, with per-stage residency (load, run and drop each stage) and a C API.
- **Accuracy:** a parity fix (TripoSR's pinned `transformers` 4.35.0 resizes position embeddings by a scale factor of (32 + 0.1)/14, not a size) brought the 32-bit triplane to a max difference of 0.013 from PyTorch (values reach ±3,500); the density grids' inside-IoU is 0.9961 / 0.9988 at 256³. The golden test passed on all 13 photos at 32-bit and 16-bit.
- **Size:** linked for a device with dead-stripping and stripped, the library adds 9.5 MB.
- **Time and memory** (provisional; [the summary](https://github.com/h3ckman/sampo-3d/issues/73#issuecomment-7980966267)): the image stages take 5.6–7.1 s against 0.55 s for Core ML's 8-bit model on all compute units (the median in our comparison files; an earlier run gave 0.43 s), with a peak of 3.3 GB or more held inside Candle's wgpu backend on Metal. Sampo3D's own GPU decoder fills a 256³ grid in 0.95 s.

**The profiling** ([report](https://github.com/h3ckman/sampo-3d/issues/73#issuecomment-7982219338)):
- **It isn't overhead:** the GPU is busy 88–94% of the time, across about 930 GPU jobs per photo.
- **It's matrix multiplication, done slowly:** 91–92% of the GPU's time is matrix multiplication, and Candle's matrix kernels reach 1–18% of the GPU's peak. Core ML reaches about 29% on the same GPU (0.95 s at 16-bit or 8-bit on the GPU only); Core ML on all compute units (0.55 s) also uses the Neural Engine, so it isn't comparable with a GPU peak.
- **Apple's matrix units are reachable, but unused:** Apple GPUs have matrix units (`simdgroup_matrix`, 8×8 tiles), and wgpu exposes them as cooperative matrices. Candle's matrix-unit kernel is written for NVIDIA's 16×16 tiles, so on a Mac it fails to compile and never runs.
- **The proof:** a small hand-written kernel using Apple's 8×8 units through wgpu reached 5.0–6.2 trillion operations a second on TripoSR's big matrix multiplications, 47–59% of peak, 3–6× faster than Candle's best kernel on the same shapes. wgpu 29 loads those tiles transposed and can't compile 16-bit inputs with 32-bit sums on Metal; both are fixed in wgpu 31.
- **What it would take:** a hand-written kernel set (matrix multiplication with fused epilogues, flash attention on the matrix units, the up-sampler as a matrix multiplication), estimated at 10–13 working days, for **0.8–1.2 s** for stages 1–2 against 5.36 s today. That is about Core ML's 0.95 s on the GPU, never the Neural Engine's 0.55 s.
- **Why 16-bit looked slower:** not the 16-bit math, which is faster (4.55 s against 5.36 s), but the memory settings used to cut the peak: freeing Candle's buffer pools (+1.0 s), chunked attention (+1.2 s) and reloading each stage (+0.2 s).

**Provisional** ([the engineer's correction](https://github.com/h3ckman/sampo-3d/issues/73#issuecomment-7982266347)): the profiling ran while the Mac was under heavy load from other builds (a 15-minute load average of 33 on 14 cores). Every wall time, the profiler's busy and idle shares, and the throughput figures are provisional until a re-run under a 15-minute load average below 6. Not affected: the per-kernel proportions (with less confidence), the operation counts, the code findings (Candle's 16×16 shader failing on Metal; wgpu 29's transposed loads and missing 16-bit-in, 32-bit-sum mode), and the accuracy numbers. The conclusions rest on ratios of 3× or more and probably hold; the absolute numbers may be too slow. The earlier stops' timings were also taken without a load check; their memory and accuracy numbers don't depend on load.

### Android: many vendors, GPUs and drivers
**GPU matrix units through Vulkan** (`VK_KHR_cooperative_matrix`):
- Only the newest Adreno GPUs (840 and 850) have them, mostly with 64×64×16 tiles ([clpeak issue 219](https://github.com/krrishnarraj/clpeak/issues/219), [llama.cpp PR 29328](https://github.com/ggml-org/llama.cpp/pull/29328), [`VK_QCOM_cooperative_matrix_conversion`](https://docs.vulkan.org/features/latest/features/proposals/VK_QCOM_cooperative_matrix_conversion.html), [qualcomm/llama.cpp PR 20](https://github.com/qualcomm/llama.cpp/pull/20)) [community / official].
- Mali reports them, but llama.cpp ran 2.4–8× slower with them on ([llama.cpp issue 30006](https://github.com/ggml-org/llama.cpp/issues/30006)) [community].
- Samsung's Xclipse has them only in a third-party driver; nothing was found for PowerVR [unverified].

**wgpu 31** (wgpu-hal 31.0.1, `src/vulkan/adapter.rs`) [official, read in source]: keeps only 8- or 16-wide cooperative-matrix tiles with matching types, and turns off 16-bit math on every Adreno, because it requires `uniformAndStorageBuffer16BitAccess`, which no Adreno reports. WebGPU has the same requirement ([gpuweb issue 5006](https://github.com/gpuweb/gpuweb/issues/5006); round 6, A).

**Fast Android GPU engines are tuned per vendor:** Google's ML Drift ([arXiv 2505.00232](https://arxiv.org/abs/2505.00232)); llama.cpp's Qualcomm OpenCL backend ([llama.cpp PR 10693](https://github.com/ggml-org/llama.cpp/pull/10693)); ncnn's Adreno paths ([ncnn PR 6972](https://github.com/Tencent/ncnn/pull/6972)).

**NPUs through LiteRT:**
- LiteRT on Qualcomm's NPU ran a ViT-B/16 (the model family of TripoSR's image reader) in **14.9 ms at int8, against 98.9 ms on LiteRT's GPU path**, on a Snapdragon 8 Elite ([arXiv 2606.27906](https://arxiv.org/html/2606.27906v1)) [secondary]. The 6.6× ratio is our division, not the paper's [inferred].
- LiteRT's NPU path covers Qualcomm and MediaTek, with Google Tensor compiled ahead of time, and falls back to the GPU or CPU ([LiteRT NPU](https://developers.google.com/edge/litert/next/npu), [Google's post on Qualcomm](https://developers.googleblog.com/unlocking-peak-performance-on-qualcomm-npu-with-litert/)) [official].
- Android's older NNAPI is deprecated ([NNAPI](https://developer.android.com/ndk/guides/neuralnetworks)) [official].
- The alternative is ExecuTorch's Qualcomm backend ([arXiv 2605.08195](https://arxiv.org/html/2605.08195v1)) [secondary].

### The web
- WebGPU subgroups shipped in Chrome 134 ([what's new in WebGPU, Chrome 134](https://developer.chrome.com/blog/new-in-webgpu-134)) [official].
- Subgroup matrices are still a proposal ([subgroup-matrix proposal](https://github.com/gpuweb/gpuweb/blob/main/proposals/subgroup-matrix.md)) [official], and Qualcomm GPUs have no 16-bit math in WebGPU (above).

### Not confirmed (round 7)
- The spike's wall times, busy shares and throughput, until the load-gated re-run.
- The hand-written kernels' 10–13 days and 0.8–1.2 s are estimates, not measured.
- No LiteRT or ExecuTorch run of TripoSR itself on an Android phone; the 14.9 ms is a ViT-B/16 from one paper.
- Xclipse's and PowerVR's matrix units.
