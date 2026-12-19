# Dimforge, Rust-GPU and the SCAD engine: what to take, adapt or avoid

_Researched 2026-12-19 ([h3ckman/forge-ios#375](https://github.com/h3ckman/forge-ios/issues/375)). Prices, versions and APIs change; re-check before relying on it. Refresh in place and update this date. (unverified) marks single-source claims. Feeds [`plans/scad-engine.md`](../plans/scad-engine.md) and D-69._

**How to read it:**
- Claims are marked **[v]** (verified at the link) or **[j]** (judgment).
- (unverified) marks single-source claims, or claims no source settles.
- "Plan line n" means [`plans/scad-engine.md` at `c4a886c`](https://github.com/h3ckman/forge/blob/c4a886c/docs/plans/scad-engine.md), before this review's changes landed.
- A second pass on the same day checked the facts against primary sources. It corrected when UniFFI checks its contract, whether doc comments change its checksums, what `libm`'s `arch` switch does and what its sources say of accuracy, the state of wgpu's Metal fix, and which types ViewportKit's public APIs use.
- No OpenSCAD source or test was read. Its README, user manual and release notes were read as documentation.
- Written for readers who don't use Rust. A *crate* is a Rust library. A *feature* is a compile-time switch in a crate. *FFI* is the boundary where Swift or Kotlin calls into Rust.

## TL;DR
- **Dimforge is one maintainer's family of Rust geometry and physics libraries.** The geometry library is parry, the physics engine is rapier and the math library is nalgebra. Sébastien Crozet publishes every recent release. Funding is pulling the work toward GPU physics and robotics [v].
- **Their biggest lesson is about math types and numbers, not GPUs.**
  - They moved every public API from nalgebra to glam, a simpler math library. It cost one release that broke "almost all public APIs", then another breaking release each time glam moved [v].
  - They get the same results on every platform by pinning the arithmetic: a portable math library for sin, cos and the rest, no SIMD shortcuts, and a fixed order of work [v].
- **Rust's own `sin`, `cos`, `powf` and `exp` are documented as varying "by platform, Rust version"** [v]. For our engine to print the same `echo` lines on iOS, Android and the web, the interpreter needs its own portable math from S1.
- **Their GPU stack is real but not ready for us.** It's built on rust-gpu (GPU code written in Rust), khal and nexus.
  - It's experimental and needs a pinned nightly compiler.
  - Nexus doesn't work in Safari.
  - Naga, the translator wgpu uses to turn shaders into Metal's language, has given silently wrong results on Metal, and the fix hasn't landed.
  - None of their sources mentions iOS [v].
  - GPU compute stays out of the SCAD roadmap through S7 [j].
- **UniFFI, our FFI, already checks its contract:** the generated Swift at the first call into Rust, Kotlin when its library loads, and both stop on a mismatch [v]. ViewportKit's CI already fails on stale bindings and runs Swift tests that call into Rust, so SCAD joins those checks and needs no ABI check of its own.
- **No parry** (Alex, 2026-12-19): viewport step 3 uses manifold-rust's own `ray_cast`, `hull` and `min_gap`.
- **What the plan took** (Alex, 2026-12-19): portable math, a fixed order, each crate built alone, a degenerate-geometry corpus and a timing table. Two recommendations changed: types at crate boundaries are plain arrays in small named types, not glam's, and GPU geometry is a plain non-goal, with no conditions for revisiting it ([What it means for us](#what-it-means-for-us)).

## 1. The projects
| Project | What | License | Activity | Platforms | Relevance 0–3 | Takeaway |
|---|---|---|---|---|---|---|
| [parry](https://github.com/dimforge/parry) | 2D and 3D collision and geometry queries | Apache-2.0 | 0.31.1, 2026-09-18; six breaking releases (0.26 to 0.31) in about nine months [v, [crates.io](https://crates.io/api/v1/crates/parry3d)] | wasm and no-std built in CI; iOS and Android not stated | 1 | Not adopted (Alex, 2026-12-19); its layout and CI are still worth reading |
| [glamx](https://github.com/dimforge/glamx) | glam plus poses, 2D rotation, 3×3 SVD and eigendecomposition, f64 versions | MIT/Apache-2.0 | Created 2026-01; 0.3.1 on 2026-09-17 [v, [crates.io](https://crates.io/api/v1/crates/glamx)] | no-std | 1 | Only needed alongside parry |
| [nalgebra](https://github.com/dimforge/nalgebra) | General linear algebra | Apache-2.0 | 0.35.0, 2026-05-24 [v, [crates.io](https://crates.io/api/v1/crates/nalgebra)] | wasm, embedded [v, [nalgebra.rs](https://nalgebra.rs)] | 1 | Maintained; dimforge now uses it only inside its own code |
| [simba](https://github.com/dimforge/simba) | SIMD math traits | Apache-2.0 | Release dates not shown (unverified) | — | 0 | Internal to them |
| [rapier](https://github.com/dimforge/rapier) | Physics engine | Apache-2.0 | 0.36.1, 2026-10-10 [v, [crates.io](https://crates.io/api/v1/crates/rapier3d)] | wasm (npm), C, Python | 1 | The model for determinism and bindings |
| [nexus](https://github.com/dimforge/nexus) | GPU physics, shaders in Rust | MIT OR Apache-2.0 per README; the sidebar shows Apache-2.0 only | "Heavy development"; 0.7.0 in October [v] | WebGPU, Metal, CUDA; no Safari; iOS and Android not mentioned | 0 | Proof the GPU stack works on desktops |
| [khal](https://github.com/dimforge/khal) | Write compute code once; run on WebGPU, CUDA or CPU | MIT/Apache-2.0 | 22 commits, "heavy development" [v] | iOS and Android not mentioned; no iOS issues [v, [issues](https://github.com/dimforge/khal/issues?q=ios)] | 1 | Watch, don't adopt |
| [vortx](https://github.com/dimforge/vortx) | GPU tensors | Apache-2.0 | 13 commits, "very incomplete" [v] | Through khal | 0 | — |
| [inferi](https://github.com/dimforge/inferi) | GPU LLM inference | Apache-2.0 | 6 commits; slower than llama.cpp [v, [Q1](https://dimforge.com/blog/2026/04/05/dimforge-Q1-technical-report)] | "desktop, mobile, and in the browser"; a HarmonyOS demo ([inferi-ohos](https://github.com/dimforge/inferi-ohos)); no iOS | 1 | Not a llama.cpp replacement (§8) |
| [kiss3d](https://github.com/dimforge/kiss3d) | Simple 3D engine | BSD-3-Clause | 0.47.0, 2026-10-04 [v, [crates.io](https://crates.io/api/v1/crates/kiss3d)] | Desktop and web; iOS and Android "planned" | 1 | Owns its window; a reference only (§9) |
| [Rust-GPU](https://github.com/Rust-GPU/rust-gpu) | Compiles Rust into GPU shaders (SPIR-V) | MIT/Apache-2.0 | v0.11.0, 2026-10-13, pinned to nightly-2026-08-15 [v, [releases](https://github.com/Rust-GPU/rust-gpu/releases)] | Metal through naga's translation; Android through Vulkan; iOS never named [v, [blog](https://rust-gpu.github.io/blog/2025/07/25/rust-on-every-gpu/)] | 1 | "Not yet production-ready" [v] |

- **The other 28 repositories:** physics and GPU experiments (salva, slosh, sparkl, wgsparkl, stensor, slai, slang-hal, physmark), websites, and archived libraries (ncollide, nphysics) [v, [org](https://github.com/orgs/dimforge/repositories)]. All relevance 0.
- **Funding:**
  - Futurewei (GPU and robotics), Hytopia (performance), an NGI Zero Commons Fund grant, and GitHub Sponsors [v, [2025 review](https://dimforge.com/blog/2026/01/09/the-year-2025-in-dimforge), [Q3](https://dimforge.com/blog/2026/10/25/dimforge-Q3-technical-report)].
  - One person, Sébastien Crozet, publishes every release [v, crates.io].

## 2. Code layout: one source, many variants
- **parry builds four crates from one `src/` folder:** `parry2d`, `parry3d`, `parry2d-f64` and `parry3d-f64` [v, [ARCHITECTURE](https://github.com/dimforge/parry/blob/master/ARCHITECTURE.md)].
  - Each crate is a thin folder whose `Cargo.toml` turns on `dim2` or `dim3` and `f32` or `f64` [v, [parry3d-f64 Cargo.toml](https://raw.githubusercontent.com/dimforge/parry/master/crates/parry3d-f64/Cargo.toml)].
  - A `math` module turns those switches into type names, such as `Real = f64` and `Vector = DVec3` [v, [math/mod.rs](https://raw.githubusercontent.com/dimforge/parry/master/src/math/mod.rs)].
  - Rapier does the same [v, [ARCHITECTURE](https://raw.githubusercontent.com/dimforge/rapier/master/ARCHITECTURE.md)].
- **"no-std" by default:** the crate needs nothing from the operating system unless `std` or `alloc` is switched on. That's what lets it compile for GPUs and embedded chips [v, [lib.rs](https://raw.githubusercontent.com/dimforge/parry/master/src/lib.rs), [CHANGELOG](https://raw.githubusercontent.com/dimforge/parry/master/CHANGELOG.md)].
- **The cost:** building several crates together, with `--workspace` or several `-p` flags, unifies their dependencies' switches, which hides a crate that fails on its own [v, [Cargo's resolver](https://doc.rust-lang.org/cargo/reference/resolver.html)]. So their CI dry-runs the publish of each crate separately [v, [CI](https://raw.githubusercontent.com/dimforge/parry/master/.github/workflows/parry-ci-build.yml)].
- **For us** [j]:
  - SCAD is 3D (with 2D shapes) and f64 only, so the variant trick buys nothing.
  - The per-crate check does matter: plan line 305 promises that `viewportkit-scad-syntax` works "alone".
  - ViewportKit's crates are `publish = false` [v, ViewportKit's `rust/Cargo.toml`], so one `cargo build -p` per crate stands in for the dry-run. Building alone doesn't prove "no geometry", though: that takes a dependency check.

## 3. Math types: nalgebra, then glam
- **Why they moved:**
  - glam's API is simpler.
  - rust-gpu can't compile nalgebra: its "internals are too complex" [v, [2025 review](https://dimforge.com/blog/2026/01/09/the-year-2025-in-dimforge)].
- **What it cost:**
  - parry 0.26 was "a major breaking change affecting almost all public APIs". `Point` merged into `Vector`, and `Isometry` became `Pose`.
  - Each later glam bump was a breaking parry release (0.27 for glam 0.32, 0.28 for glam 0.33).
  - Pre-release builds such as `0.30.2-glamx0.2` helped users bridge versions [v, [CHANGELOG](https://raw.githubusercontent.com/dimforge/parry/master/CHANGELOG.md), [crates.io](https://crates.io/api/v1/crates/parry3d)].
- **What it didn't cost:** speed. "Nothing changed, at all" in release builds. `Vec3A` was about 10% slower, so they kept plain `Vec3` [v, [2025 review](https://dimforge.com/blog/2026/01/09/the-year-2025-in-dimforge)].
- **Mixed is fine:** rapier still uses nalgebra inside, for variable-size matrices. Their words: "not a 'one crate is better than the other' situation" [v].
- **glam's own limits** [v, glam 0.30.10's [README](https://docs.rs/crate/glam/0.30.10/source/README.md) and [`src/f64/math.rs`](https://docs.rs/crate/glam/0.30.10/source/src/f64/math.rs)]:
  - its SIMD covers only f32 types (`Vec3A`, `Vec4`, `Quat`, `Mat2`, `Mat3A`, `Mat4`, `Affine2`, `Affine3A`), so its f64 types are scalar;
  - its f64 math calls Rust's own functions unless its `libm` feature is on.
- **For a library like ours** [j]:
  - ViewportKit's public APIs already use plain arrays: `Solid::cube(size: [f64; 3])`, `Shape::polygon(points: &[[f64; 2]])`, mesh positions as `[f32; 3]`. glam (0.30, `ViewportKit/rust/Cargo.toml:28`) is only inside the renderer, and manifold-rust's own f64 `Vec3` only inside `viewportkit-geometry` [v, ViewportKit `c774bd4`].
  - Whatever math type appears in a public API ties your releases to its releases.
  - So use one vocabulary at the API (glam: `Vec3` and `Mat4` for drawing, `DVec3` and `DMat4` for CSG) and keep manifold-rust's types behind one adapter. Alex chose plain arrays in small named types instead (the plan's AD-4).
  - glam 0.30 supports Rust 1.68.2 and later, and glam 0.34 needs 1.85 [v, [versions](https://crates.io/api/v1/crates/glam/versions)]. Nothing forces a bump now.

## 4. GPU compute in Rust
- **Their path:** WGSL ("very annoying… for advanced mathematics") to Slang (C++ tooling friction) to rust-gpu, which made them "massive"ly more productive [v, [2025 review](https://dimforge.com/blog/2026/01/09/the-year-2025-in-dimforge), [Q2](https://dimforge.com/blog/2026/07/01/dimforge-Q2-technical-report)].
- **khal** compiles one Rust kernel for WebGPU (through wgpu), CUDA or the CPU [v, [khal](https://github.com/dimforge/khal), [Q1](https://dimforge.com/blog/2026/04/05/dimforge-Q1-technical-report)].
  - It handles compute only; rendering is "out of scope".
  - The CPU backend is "very inefficient… mostly relevant for debugging".
  - It needs an alpha `cargo-gpu` and, for CUDA, a pinned nightly.
- **The Apple path is where it breaks** [v]:
  - **Safari:** nexus doesn't run there, since Safari "has stronger restrictions on supported shaders" ([Q2](https://dimforge.com/blog/2026/07/01/dimforge-Q2-technical-report), [nexus #29](https://github.com/dimforge/nexus/issues?q=ios+OR+safari+OR+metal)).
  - **A silent loop bug on Metal:** naga's Metal output ended rust-gpu `while` loops one pass early. Bodies fell through the floor while CUDA and Vulkan were fine. Nexus stopped using `while` loops ([nexus #5](https://github.com/dimforge/nexus/issues/5)).
    - The bug is naga's Metal output for `loop`s with a `continuing` block, [wgpu#4558](https://github.com/gfx-rs/wgpu/issues/4558), open since 2023.
    - Its fix, [wgpu#9815](https://github.com/gfx-rs/wgpu/pull/9815), was closed unmerged on 2026-09-24. [wgpu#10459](https://github.com/gfx-rs/wgpu/pull/10459), merged on 2026-10-27, fixed only a related case.
  - **A Metal compile failure:** the generated Metal code once held an invalid float literal ([nexus #48](https://github.com/dimforge/nexus/issues?q=ios+OR+safari+OR+metal)).
- **iOS evidence:**
  - None found in khal, nexus or rust-gpu ([khal issues](https://github.com/dimforge/khal/issues?q=ios), [rust-gpu issues](https://github.com/Rust-GPU/rust-gpu/issues?q=ios)).
  - In another Rust GPU project, cubecl, enabling iOS gave "wrong, nondeterministic" results on an M3 iPad ([cubecl #2269](https://github.com/tracel-ai/cubecl/issues/2269), opened 2026-11-22, still open).
- **Toolchains don't line up:** rust-gpu pins nightly-2026-08-15 ([releases](https://github.com/Rust-GPU/rust-gpu/releases)). We pin stable Rust 1.85.1 with wgpu 26.0.1, while kiss3d and khal are on wgpu 30 [v, [kiss3d Cargo.toml](https://raw.githubusercontent.com/dimforge/kiss3d/master/Cargo.toml)], and wgpu 30 and 31 need Rust 1.87 [v, [crates.io](https://crates.io/api/v1/crates/wgpu/versions)].
- **For SCAD** [j]:
  - Manifold's booleans are CPU algorithms that guarantee a watertight, manifold result.
  - A GPU path, such as signed-distance-field meshing or image-based CSG previews, would be a second geometry engine. It couldn't meet plan line 255's tolerances, and on Apple it would rest on the translation layer that has failed silently above.

## 5. Determinism and robustness
**How rapier gets the same result on every machine** [v, [guide](https://rapier.rs/docs/user_guides/rust/determinism)]:
- **By default, only "locally deterministic":** the same machine, compiler and version give the same result.
- **The `enhanced-determinism` switch** gives the same result across operating systems and processors, wasm included, on IEEE-754 hardware. It does four things ([Cargo.toml](https://raw.githubusercontent.com/dimforge/parry/master/crates/parry3d-f64/Cargo.toml), [CHANGELOG 0.29](https://raw.githubusercontent.com/dimforge/parry/master/CHANGELOG.md)):
  - forces a portable math library (`libm`) for sin, cos and the rest;
  - turns off glam's SIMD (`scalar-math`), because SIMD made dot products come out differently;
  - keeps insertion order with `indexmap`;
  - makes the parallel solver give results identical to the sequential one.
- **Your own inputs must use the library's math functions,** not Rust's (`ComplexField::sin(2.0)`, not `2.0f32.sin()`).
- **A separate `-deterministic` npm package** ships the slower, reproducible build [v, [TS bindings](https://github.com/dimforge/rapier/tree/master/bindings/typescript)].
- **Nexus on the GPU** is reproducible on one machine only, at about 10% cost [v, [Q3](https://dimforge.com/blog/2026/10/25/dimforge-Q3-technical-report)].

**What Rust promises about math** [v, [f64 docs](https://doc.rust-lang.org/std/primitive.f64.html)]:
- **`sin`, `cos`, `powf`, `exp`:** "The precision of this function is non-deterministic. This means it varies by platform, Rust version, and can even differ within the same execution from one invocation to the next."
- **`to_radians` and `to_degrees`:** the same warning.
- **`max` and `min`:** given `-0` and `0`, "either input may be returned non-deterministically".
- **`sqrt` and `mul_add`:** "guaranteed to be the rounded infinite-precision result".
- **`floor`, `ceil`, `round`:** "always returns the precise result".
- **`powi`:** may disagree with `powf`.
- So Apple arm64, Linux x86_64 and arm64, and wasm may each return different last bits for SCAD's trig, `pow`, `exp` and `ln`. The docs don't say how often [j].

**What `libm` promises** [v]:
- **License:** MIT from 0.2.12 on, including 0.2.16, published 2026-01-24; 0.2.9 to 0.2.11 were "MIT AND (MIT OR Apache-2.0)" [v, [crates.io](https://crates.io/api/v1/crates/libm)].
  - The repository's [LICENSE.txt](https://raw.githubusercontent.com/rust-lang/compiler-builtins/master/libm/LICENSE.txt) says "available for use under the MIT license".
  - It adds third-party notices: musl libc (Rich Felker et al.), whose math code carries Sun Microsystems, FreeBSD-era and Arm notices "licensed under extremely permissive terms", and CORE-MATH routines "under the MIT license on a per-file basis".
  - It fits D-23, and it's already in ViewportKit: its `Cargo.lock` has 0.2.16 through core_maths, num-traits and naga, and its `NOTICE.md` lists it [v, ViewportKit `c774bd4`].
- **Accuracy:** the [README](https://github.com/rust-lang/compiler-builtins/tree/master/libm) and [docs](https://docs.rs/libm/0.2.16/libm/) state no bound, but the sources do: `exp` and `log` are "less than 1 ulp"; `sin`, `cos` and `pow` are "nearly rounded"; `pow` returns "the correct integer provided it is representable" [v, [the 0.2.16 sources](https://docs.rs/crate/libm/0.2.16/source/)].
- **Why it gives one answer everywhere** [v]: its functions are plain Rust, compiled the same for every target, from FreeBSD's msun by way of musl, with `cbrt` from CORE-MATH (the sources' `// origin:` lines). That's why rapier relies on it [j].
- **The default `arch` switch** is undocumented ([features](https://docs.rs/crate/libm/0.2.16/features)), but it swaps in hardware instructions only for exactly rounded operations (`ceil`, `floor`, `fabs`, `rint`, `sqrt`, `trunc`, `fma`). So it can't change a result, and there's no need to test with and without it [v, [`src/math/arch/mod.rs`](https://docs.rs/crate/libm/0.2.16/source/src/math/arch/mod.rs)].

**What OpenSCAD's own builds use (from its public docs only):**
- **Its dependencies name no separate math library:** the geometry libraries are CGAL, GMP, MPFR and Eigen, plus double-conversion [v, [README](https://github.com/openscad/openscad/blob/master/README.md)].
- **How releases are built:** Windows builds are "cross-compiled from Linux" with MinGW (MXE); Linux has an AppImage job; macOS builds with Xcode [v].
- **The manual** says the behavior is "inherited from the language OpenSCAD was written in, the C++ language" and "the associated C math library", without naming one [v, [Mathematical Functions](https://en.wikibooks.org/wiki/OpenSCAD_User_Manual/Mathematical_Functions)].
- **The release notes** name no math library either. 2021.01's mention "Fix Range precision", "Improve float accuracy of mirror matrix calculation" and "Allow random seeds to stick between rands() calls" [v, [RELEASE_NOTES.md](https://github.com/openscad/openscad/blob/master/RELEASE_NOTES.md)].
- **So** [j]: OpenSCAD's `sin` is each platform's C library (glibc on Linux, Apple's on macOS, MinGW's on Windows), and OpenSCAD itself probably differs in last bits between platforms.
- **What double-conversion is for here:** (unverified) presumably number printing.

**How likely plan line 255's "identical `ECHO` lines" is to break** [j]:
- **Our oracle is OpenSCAD on Linux CI** (plan line 230), so the target is glibc's bits.
- **`echo` prints about six significant digits** (manual examples: `2.71828`, `0.707107`), which hides most last-bit differences. The manual's own text says "Numeric values are rounded to 5 significant digits" [v, [Other Language Features](https://en.wikibooks.org/wiki/OpenSCAD_User_Manual/Other_Language_Features)].
- **It breaks where a last bit changes the program, not the print:**
  - `==` on computed values;
  - `floor` or `ceil` of a computed value;
  - a range whose float step gains or loses an element;
  - the fragment formula's `ceil`;
  - a value sitting on a six-digit rounding boundary.
- **Expect it to be rare per line but present across a large corpus.** The likelier failures are formatting: `1e+06`, `-0`, `inf`.
- **Exact special angles** (`sin(30) = 0.5`) aren't in the manual; observe them at S0.
- **What the plan does** (Alex, 2026-12-19): when an `ECHO` line differs, CI reruns the file on a build of our engine that uses the runner's own math library, and a match counts as a math-library difference, not a failure. S0 probes OpenSCAD's numbers black-box.

**Robustness:**
- **parry relies on tolerances,** increasingly scaled to coordinate size ("grazing hits at large coordinates", EPA tolerance). Its changelog shows a steady stream of fixes for degenerate cases from 0.17 to 0.30.2 [v, [CHANGELOG](https://raw.githubusercontent.com/dimforge/parry/master/CHANGELOG.md)].
- **Exact predicates appear only through spade** (MIT/Apache-2.0), for its triangulations [v, [spade](https://github.com/Stoeoef/spade)].
- **The lesson** [j]: robustness is a long tail, years in, even for a mature library. Manifold stays our only boolean engine.

## 6. Bindings
- **Rapier keeps all its bindings in one repo:** rapier.js and bevy_rapier were archived and moved in [v, [org](https://github.com/orgs/dimforge/repositories)].
- **C** [v, [C bindings](https://github.com/dimforge/rapier/tree/master/bindings/c)]:
  - cbindgen generates the headers, which are committed to the repo;
  - one FFI crate per variant;
  - an `r3CheckAbi` call at start-up that "fails when these defines change a structure layout";
  - CMake and Doxygen.
- **JS and wasm** [v, [TS](https://github.com/dimforge/rapier/tree/master/bindings/typescript)]:
  - npm packages per variant: 2D or 3D, SIMD, deterministic;
  - `-compat` packages that embed the wasm as base64 for bundlers that choke on `.wasm`.
- **Python:** PyO3, generated, kept thin. No Swift or Kotlin [v, [README](https://github.com/dimforge/rapier)].
- **Docs:** snippets are compiled, and the C and Python ones are run [v].
- **UniFFI already does the ABI check** [v, UniFFI 0.29.5, ViewportKit's version: [Swift template](https://github.com/mozilla/uniffi-rs/blob/v0.29.5/uniffi_bindgen/src/bindings/swift/templates/wrapper.swift), [`Helpers.swift`](https://github.com/mozilla/uniffi-rs/blob/v0.29.5/uniffi_bindgen/src/bindings/swift/templates/Helpers.swift), [Kotlin template](https://github.com/mozilla/uniffi-rs/blob/v0.29.5/uniffi_bindgen/src/bindings/kotlin/templates/NamespaceLibraryTemplate.kt)]:
  - At the first call into Rust, the generated Swift compares the library's contract version and every exported item's checksum against what the bindings expect. `makeRustCall` runs the check before every call.
  - On a mismatch it calls `fatalError("UniFFI contract version mismatch…")` or `fatalError("UniFFI API checksum mismatch…")`. Kotlin checks when its library loads, and throws a `RuntimeException`.
  - `omit_checksums` can switch the checksums off.
- **Doc comments are part of the checksum:** each item's metadata ends with its docstring, and the checksum is FNV over that metadata, so editing a doc comment changes it [v, [`fnsig.rs`](https://github.com/mozilla/uniffi-rs/blob/v0.29.5/uniffi_macros/src/fnsig.rs), [`metadata.rs`](https://github.com/mozilla/uniffi-rs/blob/v0.29.5/uniffi_core/src/metadata.rs)].
- **ViewportKit already runs the fix the field reports below arrive at:** its PR and release workflows regenerate the Swift bindings and fail on any difference ("The committed Swift bindings match the crates"), and run `swift test` against the library [v, ViewportKit's `rust.yml` and `release.yml`].
- **Field reports** (unverified, from projects' PRs):
  - Doc-comment edits changed the checksums ([rowel #543](https://github.com/fwdai/rowel/pull/543)), as above.
  - A dependency bump without regenerating the bindings crashed an iOS extension ([rowel #579](https://github.com/fwdai/rowel/pull/579)).
  - Their fix was a CI job that regenerates the bindings and fails on any difference, plus a test that actually calls into Rust.

## 7. Engineering practice
- **parry's CI runs nine jobs** [v, [CI](https://raw.githubusercontent.com/dimforge/parry/master/.github/workflows/parry-ci-build.yml)]:
  - formatting;
  - clippy, Rust's linter, with warnings as errors;
  - builds per crate and per switch;
  - a publish dry-run per crate;
  - tests;
  - a wasm build;
  - a no-std build for an embedded chip;
  - docs with warnings as errors;
  - a benchmark compile check.
- **Benchmarks:** rapier's benchmark scenes, and physmark, which compares engines [v, [ARCHITECTURE](https://raw.githubusercontent.com/dimforge/rapier/master/ARCHITECTURE.md), [Q3](https://dimforge.com/blog/2026/10/25/dimforge-Q3-technical-report)].
- **Versions stay 0.x and every minor release breaks.** 0.31.0 was yanked 3.5 hours after release [v, [crates.io](https://crates.io/api/v1/crates/parry3d)].
- **API shape:**
  - Since 0.31, queries return result structs (`ShapeDistance`) rather than bare numbers, so fields can be added later.
  - Rapier 0.34 added a `PhysicsWorld` convenience wrapper [v].
- **AI:** they use it openly for bindings, docs and tests, with human review [v, [README](https://github.com/dimforge/rapier)].

## 8. On-device AI: inferi
- **What it is:** GGUF models through wgpu compute; the blog names Llama, Qwen and Whisper [v, [Q1](https://dimforge.com/blog/2026/04/05/dimforge-Q1-technical-report)].
- **Speed:** "not in par with llama.cpp or candle".
- **Mobile:** its only mobile demo is HarmonyOS [v, [inferi-ohos](https://github.com/dimforge/inferi-ohos)].
- **For us** [j]: nothing in it beats our llama.cpp on Metal (D-51), so S6 is unchanged.

## 9. kiss3d against our renderer
- **What it renders with:** wgpu 30 and winit, with glamx math [v, [Cargo.toml](https://raw.githubusercontent.com/dimforge/kiss3d/master/Cargo.toml)]. It moved off OpenGL in January [v, [revival](https://dimforge.com/blog/2026/01/09/reviving-kiss3d-a-simple-3d-and-2d-graphics-engine)].
- **Who owns the window:** kiss3d does. You call `Window::new` and drive frames with `render_3d` [v, [README](https://github.com/dimforge/kiss3d)]. Nothing documents drawing into a host app's view.
  - Ours draws into a `CAMetalLayer` inside a native view (D-56).
- **Mobile:** iOS and Android are "planned" [v].
- **Verdict** [j]: the same kind of engine as three-d, which `wgpu-viewport.md` already rejects for owning its loop. A reference only.

## 10. Cross-reference against the plan
The **Rec.** column is the researcher's. The plan took it with two changes (Alex, 2026-12-19): types at crate boundaries are plain arrays in small named types, not glam's, and GPU geometry is a plain non-goal.

| Plan section (line) | What dimforge suggests | Rec. | Why | Cost |
|---|---|---|---|---|
| AD-5, "Numbers are `f64`" (395); §4, "identical `ECHO` lines" (255) and D-61's bars on iOS, Linux and WASM (256) | Portable math, no SIMD shortcuts, fixed order (§5) | **Adapt** | Rust's own trig "varies by platform" [v]; `libm` gives one answer [v] | Low |
| AD-4, node hashing (379) and LRU builder (380) | `indexmap` for a fixed order | **Adopt** | Ordered maps in the evaluator; hashes from canonical float bits (`-0` the same as `0`, one NaN) | Small |
| AD-4, "a 4×4 matrix per transform" (378); §2 gap `Solid::transform(matrix)` (135) | Keep other crates' types out of the API (§3) | **Adopt** | glam's `DMat4` and `DVec3` in `viewportkit-csg`; manifold-rust's types behind `viewportkit-geometry` | One adapter |
| AD-2, `viewportkit-scad-syntax` usable "alone" (305) | A per-crate publish dry-run | **Adopt** | Shows the syntax crate builds alone, natively and for wasm. ViewportKit's crates are `publish = false`, so separate builds stand in, and a dependency check proves "no geometry" | One CI job |
| AD-2, `viewportkit-scad-ffi` through UniFFI (307) | An ABI check at start-up | **Adapt** | UniFFI checks already, and stops on a mismatch [v]. ViewportKit's CI already has the bindings-drift check and Swift tests that call Rust; SCAD joins them | None new |
| AD-3, `SCADRender` and `SCADError` (342–356) | Result structs (parry 0.31) | **No change** | Already done | — |
| AD-9 testing (461–466) | Benchmarks published; a long tail of degenerate cases | **Adapt** | Add a degenerate-polyhedron corpus; publish criterion timings against the oracle | Small, ongoing |
| AD-9, D-61's vectors on WASM (465) | A deterministic wasm build | **Adapt** | Run the SCAD corpus on wasm from S1, or line 256 waits for S7 | CI time |
| §4, S0's oracle on Linux CI (230) | — (OpenSCAD's own math, §5) | **Adapt** | Treat last-bit mismatches as a triage class, separate from real failures | Small |
| §4, S7 Kotlin and WASM (237) | Bindings in one repo; `-compat` packages | **No change** | D-55 already does it; note `-compat` for the web | — |
| §4, BOSL2-speed risk (281); kernel `parallel` "bit-identical" (178) | Rapier's parallel solver matches the sequential one | **No change** | Same principle; GPU isn't the answer | — |
| §2, "Rust 1.85, edition 2024" (112) | rust-gpu needs a nightly compiler | **Avoid** GPU | Clashes with our stable pin; Metal bugs (§4) | — |
| S6, on-device model (236) | inferi is early | **No change** | Keep llama.cpp | — |
| AD-10 docs (473–481) | Snippets compiled and run | **Adopt** (minor) | Rust doc examples run as tests; give DocC examples a test twin | Small |

## What it means for us
**What Alex decided** (2026-12-19, [plan §8](../plans/scad-engine.md#8-decisions-alex-2026-12-19)):
- items 1, 3 and 4 below as ranked; item 3's bindings check and Swift test already run in ViewportKit's CI;
- item 2 as plain arrays wrapped in small named types (`Point3`, `Size3`, `Affine3`), not glam's, so the compiler catches swapped meanings; glam is allowed inside a crate, with its `libm` feature on (AD-4);
- item 5 as a plain non-goal, without the revisit conditions.

**The five that matter most, ranked** (the researcher's):
1. **Reproducible numbers in the evaluator.** Specify in S0, build in S1 (AD-5, plan line 395).
   - SCAD's built-in math goes through `libm`, with exact values at the special angles observed at S0.
   - The evaluator uses ordered maps, and AD-4 hashes canonical float bits.
   - S1's "done when" (line 231) gains: identical `echo` lines on macOS, Linux and wasm.
   - Line 255's comparison with OpenSCAD keeps a triage class for last-bit mismatches.
2. **One math vocabulary.** S0 specifies it ("the geometry additions specified", line 230); S1 builds it.
   - `viewportkit-csg` speaks glam `DMat4` and `DVec3`.
   - manifold-rust's types stay inside `viewportkit-geometry`.
   - No glam bump is needed.
3. **Build hygiene.** S1, and S2 for the FFI.
   - Each SCAD crate builds alone, natively and for wasm.
   - CI regenerates the UniFFI bindings and fails on drift.
   - One Swift test calls into Rust, so a contract mismatch fails in CI, not on a phone.
4. **Robustness and speed as a standing workstream.** S1 to S4 (AD-9).
   - A degenerate-geometry corpus beside the conformance corpus, and the planned fuzzing.
   - A published timing scoreboard against the oracle.
   - Manifold stays the only boolean engine.
5. **No GPU through S7.** Add it to the plan's risks (line 281). Revisit only when all four hold:
   - rust-gpu reaches 1.0 or builds on a stable compiler;
   - khal or nexus is shown correct on iOS and in Safari;
   - naga's Metal loop fix has shipped;
   - our wgpu pin reaches 30.

   Any GPU preview would be WGSL inside `viewportkit-render`, not a geometry path.

**Two questions:**
- **Should ViewportKit standardize on one math library?**
  - Yes: glam. Use `Vec3` and `Mat4` for drawing, and `DVec3` and `DMat4` for CSG and SCAD, on the version we already pin.
  - manifold-rust's own `Vec3` stays inside one adapter, so a Manifold change or a glam upgrade touches one crate. Without parry, glamx isn't needed.
  - Alex chose plain arrays in small named types for crate boundaries instead (plan AD-4).
- **Is GPU compute worth a place in the SCAD roadmap?**
  - Not before S7, and not at S7 either.
  - Dimforge's stack is experimental, needs a nightly compiler, fails in Safari, has silently miscompiled on Metal, and is unproven on iOS. SCAD's correctness lives in Manifold's CPU booleans.

## Risks and unknowns
- **OpenSCAD's math library** is inferred from its dependency list and build notes, not stated anywhere [j]. Its use of double-conversion for printing is (unverified). S0's black-box probe measures which library its results match.
- **`libm` against glibc:** whether they agree bit for bit on SCAD's functions is (unverified); S0's probe and the oracle runs will show it. Zimmermann's accuracy tables, which would put numbers on it, couldn't be reached.
- **Exact trig at special angles** (`sin(30)`, `cos(90)`): the manual is silent. Multiples of 90° come out exact through the kernel's `sind` and `cosd` [v, manifold-rust `src/types.rs`]; observe the rest at S0.
- **iOS GPU evidence:** none found for khal, nexus or rust-gpu. The cubecl iPad report is a different project.
- **nexus's license:** the README says MIT OR Apache-2.0; the sidebar shows Apache-2.0 only.
- **simba's activity:** dates not shown.
- **Dimforge depends on one person,** with funding pulling toward GPU physics and robotics. This matters less now that parry is out.
- **Versions checked:** ViewportKit's main checkout (glam 0.30, wgpu 26.0.1, Rust 1.85.1), and `feat/generators` at `c774bd4`, which matches (glam 0.30.10, wgpu 26.0.1, UniFFI 0.29.5, Rust 1.85).
