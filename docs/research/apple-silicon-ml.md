# Apple silicon for on-device models: the Neural Engine, the GPU's matrix units and memory

_Researched 2026-12-23 ([h3ckman/forge#323](https://github.com/h3ckman/forge/issues/323)). Hardware, OS versions and APIs change; re-check before relying on it. Refresh in place and update this date. (unverified) marks single-source claims._

The one place for what we know about running models on Apple's hardware: the Neural Engine, the GPU's matrix units, unified memory and the limits around them. It gathers our own measurements and outside findings, and links the docs that act on them. Photo to 3D ([`../plans/photo-to-3d.md`](../plans/photo-to-3d.md)) and the 3D memory plan ([`../plans/3d-memory.md`](../plans/3d-memory.md)) are its first users.

**Outside sources read this round:** two open-source Mac engines that run language models locally, both forks of Splash: [latentmode/flint](https://github.com/latentmode/flint) and [pcvelz/splaude](https://github.com/pcvelz/splaude), both Apache-2.0. They're Mac-only and say nothing on iOS, wgpu or Rust. Their numbers come from their own internals doc ([splaude's](https://github.com/pcvelz/splaude/blob/main/docs/internals.md)), read but not checked line by line, so each is single-source.

## TL;DR
- **Core ML is our only way onto the Neural Engine.** Both engines reach it through Apple's private `AppleNeuralEngine` framework, which an App Store app can't use. What they learned about the hardware still applies to us, because Core ML runs on the same hardware within the same limits.
- **The Neural Engine computes in 16-bit,** and int8 weights help mainly by cutting memory traffic. It may refuse dimensions past 16,384, and Core ML quietly hands what it can't run to the GPU.
- **It powers down 6–12 s after its last work, and waking it costs 56–91 ms;** a first, cold Core ML load can take seconds. Time first runs and warm runs separately, and never judge a model by its first run.
- **On Apple10 GPUs (M5, and the A20, whose iPhone 18 Pro reports apple10) the GPU has matrix units that can beat the Neural Engine.** Core ML on the GPU only may come close to the Neural Engine there. wgpu can't reach those units.
- **Every route weighed** (Core ML, Core AI, private APIs, LiteRT, ONNX Runtime, ExecuTorch, MLX, Candle on wgpu, hand-written kernels, llama.cpp) is in one table below, with why each was chosen, parked or rejected.
- **On iPhone, Metal's working-set figure isn't the app's limit:** it was 8.59 GB on a 12 GB iPhone that ends an app at 3.51 GB. On a Mac it is the real cap. Performance collapses near it before anything fails.

## The Neural Engine
| What | Facts | Source (date checked) |
|---|---|---|
| How to reach it | **Public: Core ML only** (`MLComputeUnits.all` or `.cpuAndNeuralEngine`); Core AI (iOS 27) also targets it. Both engines use the private `AppleNeuralEngine` framework (`_ANEClient`, `_ANEModel`, `_ANERequest`) and compile MIL text themselves, checking each private method's signature and failing if Apple changed it | flint and splaude `runtime/ane/Program.mm`; [`ai-models.md`](ai-models.md) (Core AI) (2026-12-23) |
| Precision | Computes in 16-bit. Their programs are int8 weights and activations; int8 saves memory bandwidth, not arithmetic (unverified) | [splaude's internals doc](https://github.com/pcvelz/splaude/blob/main/docs/internals.md) (2026-12-23) |
| Shapes and limits | Dimensions past 16,384 may be refused; one output per procedure; at most 127 evaluations in flight; data in IOSurfaces with rows padded to 64 bytes (unverified) | [splaude's internals doc](https://github.com/pcvelz/splaude/blob/main/docs/internals.md) (2026-12-23) |
| Power and wake | Powers off 6–12 s after its last work; waking costs 56–91 ms (unverified) | [splaude's internals doc](https://github.com/pcvelz/splaude/blob/main/docs/internals.md) (2026-12-23) |
| Cold load | A cold Neural Engine load of a Core ML model took 10–20 s (BiRefNet-V2 lite, iPhone 17 Pro) | [`photo-to-3d.md`](photo-to-3d.md), round 6 (2026-12-22) |
| Against the GPU, Mac | 20-core M5 Pro, one model's feed-forward block: Neural Engine 56 ms (19.5 int8 TFLOPS), GPU 23.6 ms. On M5 Max and M5 Pro the Neural Engine was the slower part (unverified) | [splaude's internals doc](https://github.com/pcvelz/splaude/blob/main/docs/internals.md) (2026-12-23) |
| Against the GPU, ours | TripoSR's image stages on an M3 Max: Core ML, 8-bit, all compute units **0.55 s**; Core ML on the GPU only **0.95 s** (16-bit 0.96 s) | [`photo-to-3d.md`](photo-to-3d.md), round 7 (2026-12-23) |
| Against the GPU, phones | Apple's own guidance: the best compute unit is "model version and hardware-specific"; for Stable Diffusion the Neural Engine wins on every iPhone. No side-by-side for a ViT-B on an iPhone is published | [`photo-to-3d.md`](photo-to-3d.md), round 6 |

**TripoSR fits the limits:** its image reader works on 1,024 tokens of 768 numbers and its transformer on 3,072 triplane tokens, all far below 16,384.

## The GPU's matrix units
| What | Facts | Source (date checked) |
|---|---|---|
| Apple9 (M3, M4, A17 Pro, A18) | Matrix multiplies in 8×8 blocks with `simdgroup_matrix`. Neither engine publishes a share of peak | splaude `runtime/metal/kernels/decode/linear_gguf_sgmatrix.metal`; flint likewise (2026-12-23) |
| Apple10 (M5; the A20 in our iPhone 18 Pro) | Metal 4's `matmul2d` runs on per-core neural accelerators in the GPU; int8 at twice the bf16 rate (unverified) | [splaude's internals doc](https://github.com/pcvelz/splaude/blob/main/docs/internals.md) (2026-12-23) |
| Our iPhone 18 Pro | Reports Metal families apple1 to **apple10** | sampo-3d `spec/memory/devices/` (2026-12-23) |
| wgpu | Exposes 8×8 and 16×16 cooperative-matrix tiles where the backend allows; Metal's are 8×8. Candle's 16×16 kernel failed there, and a hand-written 8×8 probe reached 5.0–6.2 TFLOP/s on an M3 Max. Metal 4's tensor operations aren't reachable from wgpu | [`photo-to-3d.md`](photo-to-3d.md), round 7 (2026-12-23) |

## Memory
| What | Facts | Source (date checked) |
|---|---|---|
| The two numbers | `recommendedMaxWorkingSetSize`: how much the GPU can use "without affecting its runtime performance". `currentAllocatedSize`: what the device holds now. Both engines read exactly these, and so does our wgpu fork's Metal budget | Apple's docs; splaude `runtime/metal/MetalBackend.mm`; flint likewise; [`../plans/3d-memory.md`](../plans/3d-memory.md), question 3 (2026-12-23) |
| Why they matter on a Mac | No per-app limit: the working set is the real cap, about 75 % of RAM. That's the case those engines are built for | [`3d-memory-and-reuse.md`](3d-memory-and-reuse.md) |
| Why they're not enough on iPhone | iOS ends an app far below the working set: 3.51 GB (3.30 GiB at launch), or 6.40 GB with the increased-memory-limit entitlement, against a working set of 8.59 GB on a 12 GB iPhone 18 Pro. So Sampo3D caps by the smaller of the two (Alex's ruling of 2026-12-23) | [`../plans/3d-memory.md`](../plans/3d-memory.md), *Measured* |
| Near the limit | Keeping buffers resident near the working-set limit made work 10 % to 5.8× slower on a 36 GB M5 Max: speed collapses before allocation fails, so stop short of the limit (our 90 %) (unverified) | [splaude's internals doc](https://github.com/pcvelz/splaude/blob/main/docs/internals.md) (2026-12-23) |
| Sharing without copies | Unified memory lets the CPU, GPU and Neural Engine use the same bytes: `newBufferWithBytesNoCopy` wraps page-aligned memory as a Metal buffer, and IOSurfaces pass the Neural Engine's outputs to the GPU without a copy | splaude `MetalBackend.mm`, `runtime/ane/Program.mm` (2026-12-23) |

## Ways to run a model, and why we chose as we did
Every route we've weighed for running a model on Apple silicon, in one table. The decisions themselves live in [D-09](../decisions/D-09-model-creation.md) (photo to 3D) and [D-51](../decisions/D-51-ai-providers-shared-instructions.md) (the language model). The evidence lives in [`photo-to-3d.md`](photo-to-3d.md): which runtimes reach iOS and Android in round 1, and the Rust spike in round 7. Android's side is in its plan, [`../plans/photo-to-3d.md`](../plans/photo-to-3d.md).

| Route | Neural Engine | GPU | Platforms | Cost in the app | Verdict and why |
|---|---|---|---|---|---|
| **Core ML** | Yes, scheduled per layer, with fallback to the GPU or CPU | Yes | Apple only | None: part of the OS | **Chosen for photo to 3D on iOS** (D-09). The only public way onto the Neural Engine. Fastest measured: TripoSR's image stages 0.55 s on all units, 0.95 s on the GPU only (M3 Max). Whether it uses Apple10's GPU matrix units isn't known |
| **Core AI** (iOS 27) | Yes | Yes | Apple only, iOS 27 and later | None: part of the OS | **Not tried yet.** The same hardware as Core ML, with `.aimodel` files compiled ahead of time and newer quantization (INT2 to INT4, FP4). A candidate beside Core ML for the next conversion ([`ai-models.md`](ai-models.md)) |
| **Apple's private `AppleNeuralEngine` framework** | Yes, directly | Not involved | Mac engines only | None | **Rejected:** private API, which App Store review refuses and which Apple can change in any update. Used by open-source Mac engines (flint, splaude) |
| **LiteRT** | Through its Core AI backend (2.5.0 and later) | Yes (Metal) | iOS, Android, more | Its library, unmeasured, against about 13.4 MB of headroom | **Android's route** (the NPU through Qualcomm or MediaTek); not iOS, where Core ML costs nothing and reaches the same hardware (option B in the plan) |
| **ONNX Runtime** | Through its Core ML provider | Through Core ML | iOS, Android, desktop, web | Its library, unmeasured | **Not chosen** (option B): one runtime everywhere, but a library in the app and Core ML underneath on iOS anyway |
| **ExecuTorch** | Through its Core ML backend | Through Core ML, or MLX ("experimental") | iOS, Android | Its library, unmeasured | **Not chosen** (option B); its Qualcomm backend is Android's alternative to LiteRT |
| **MLX, MLX Swift** | Not documented to use it | Yes (Metal) | Apple only | Its library | **Not chosen:** Apple only, so it unifies nothing, and gives up the Neural Engine. Community ports of TripoSR and TripoSG exist |
| **Candle on wgpu** (the Rust route, through Lux3D) | No | Yes, but only through wgpu | Every platform, the web included | About 9.5 MB | **Parked** (2026-12-23): correct output, but its matrix kernels reach 1–18 % of the GPU's peak. TripoSR's image stages took 5.6–7.1 s against Core ML's 0.55 s, and wgpu can't reach Apple10's matrix units |
| **Hand-written GPU kernels** (Metal or WGSL) | No | Yes | Per platform, tuned per GPU vendor | Small | **Not chosen:** about 10–13 working days for an estimated 0.8–1.2 s, never the Neural Engine's 0.55 s, and every vendor needs its own tuning |
| **llama.cpp (ggml)** | No | Yes (Metal) | Apple, Android, desktop | Its XCFramework | **Chosen for the language model** (D-51: Qwen3.5 2B, grammar-constrained), where one file runs the same on iOS and Android. No port of TripoSR exists |

The pattern behind the choices:
- Each platform uses its own accelerator, through the OS's own runtime where that costs nothing (Core ML).
- Everything after the model's output is shared Rust in Sampo3D.
- One runtime everywhere is taken only where it buys identical output across platforms and nothing faster exists, as for the language model.

## What it means for us
- **Photo to 3D's runtime stays Core ML** behind the seam (D-09); nothing here changes it, and the private route is never an option for the app.
- **The trial** ([h3ckman/forge-ios#409](https://github.com/h3ckman/forge-ios/issues/409)) times the first run and warm runs separately, notes whether the Neural Engine was idle before a run, and runs Core ML on the GPU only on the A20 too, since its matrix units may come close to the Neural Engine.
- **The app** treats a slow first run as loading, not as the model's speed: show progress while it loads, and keep the model loaded while the person is in the flow, so the Neural Engine stays awake.
- **Shapes:** a model we convert keeps every dimension under 16,384 and checks in Core ML's report which layers ran on the Neural Engine; a layer that falls back to the GPU is a conversion finding.
- **Handing results to Sampo3D without a copy:** the triplane, and later TripoSG's grid, pass from Core ML to Sampo3D's GPU decoder through shared memory rather than a copy ([h3ckman/sampo-3d#94](https://github.com/h3ckman/sampo-3d/issues/94)). It saves little for TripoSR's 1 MB triplane, but a 256³ grid in 32-bit floats is 67 MB.
- **Memory:** the GPU budget's two numbers are recorded with why iPhone needs a third, in [`../plans/3d-memory.md`](../plans/3d-memory.md); this doc is where their meaning lives.

## Not confirmed
- Everything marked (unverified) comes from one engine's own docs, on Macs only.
- No Neural Engine against GPU figure on an iPhone for a model like TripoSR; the trial measures it.
- Whether Core ML schedules Apple10's GPU matrix units for our model.
