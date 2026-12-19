# Plan: our own SCAD engine, on the device ([h3ckman/forge-ios#375](https://github.com/h3ckman/forge-ios/issues/375))

**Status:** Proposal, for Alex (2026-12-18): not for merge until he decides · **Updated:** 2026-12-18

**Goal:** Thingforge opens any `.scad` file, shows its Customizer, renders it on the iPhone or iPad within OpenSCAD's own tolerances, and hands it to the plate, the slicer and the printer. One engine of our own, MPL-2.0, serves iOS, Android and the web, and also feeds the AI and the generators.

**The question:** how we build that engine: better and bigger than ScadBox, cleanly architected, idiomatic Swift on the surface, on ViewportKit's pure-Rust Manifold core. The direction is set (Alex: "If ScadBox did this, we could too"); this plan is about *how*.

**This proposal would change:**
- decisions D-38 (wording), D-51, D-55 and D-61;
- the generators plan, the Make It proposal and forge-ios `docs/features/ai.md`.

Each change is listed in [§9](#9-what-it-changes).

**How to read it:**
- The research and its sources are in [`research/scad-engine.md`](../research/scad-engine.md), cited below as "research §n".
- Claims are marked **[v]** (verified, linked there or here) or **[j]** (judgment).

## In short
- **Recommended: architecture A.** Our own tree-walking interpreter in Rust, in ViewportKit. It evaluates `.scad` into a **CSG tree shared with `csg-program`**, and the core builds that tree on our Manifold port, caching each subtree, behind an `async`, cancelable Swift API (`ViewportKitSCAD`) that reports errors with their source locations. First, a day's independent review of **OpenRSCAD**, a permissive Rust engine that claims to be clean-room, decides whether we adopt it instead (C).
- **SCAD's role: several.**
  - It's the format Thingforge **opens** (Customizer models from every site), shown in the generators' own form.
  - It's the **AI's free-form format** for larger models, where today the AI writes `csg-program`.
  - It's a second **kind of generator**, for user and community content.
  - Shipped generators stay Rust.
- **Fit follows Alex's ruling of 2026-12-18:** the slicer's calibration corrects printing error per printer and material. Each fitting feature declares a fit type (press, snug, slide, loose). A `.scad` declares it with a comment annotation beside the Customizer's, and measured sizes bind the same way (AD-7).
- **First slice:** `marble-run.scad` and five permissively licensed popular models, rendering on an A17 Pro iPhone (§4).
  - Each must match OpenSCAD 2026.11 within 0.1% of volume and 0.5% of surface, with the same pieces and echo.
  - marble-run renders in ≤300 ms, a setting change in ≤100 ms, and its animation runs at ≥30 fps.
- **The product:** I found no App Store app that finds a model, customizes its `.scad`, slices and prints on the device for any printer. ScadBox stops at the model, and Bambu Handy customizes on a server for one brand [j, research §9].
- Twelve decisions for Alex are in [§8](#8-decisions-for-alex).

## 1. The research, in brief
**ScadBox** (research §1):
- **What it is:** an iPhone, iPad, Mac, Vision Pro and Apple TV app, 29.9 MB, that renders `.scad` with "its own built-in engine". It shipped 1.0 on Dec 4 and 1.3 on Dec 11 [v].
- **Compatibility:** "152 of the 162 samples" match OpenSCAD 2026.10.11 within 0.1% of volume and 0.5% of surface. These are **ScadBox's own samples, not OpenSCAD's**, a correction to the brief. It also claims "all 1,025 of BOSL2's own tests" [v].
- **Speed:** "2.2× faster" was measured on an M5 Max from the command line, start-up included [v].
- **How it's built** [j]:
  - Its acknowledged Manifold 3.5.5 and Clipper2 2.0.1 are upstream's C++ releases, not the Rust port.
  - Four of its six components are exactly the MCP Swift SDK's dependency tree, so the list comes from SwiftPM.
  - Its language engine is therefore its own code, very likely Swift; text likely uses Apple's font APIs.
  - Its maker credits "agentic coding" [v].
- **Alex's 43 screenshots:**
  - a Customizer with color wells, labeled lists and *Save to Code*;
  - presets and a contact sheet;
  - a highlighting editor with a symbol row;
  - floating panels;
  - Print Check on the iPhone;
  - exports to 3MF in color, STL and USDZ;
  - a library store that includes GPL and LGPL libraries;
  - render times of 16–224 ms for samples and 1.2 s for a 3 m scene.

**`marble-run.scad`** (research §2): ScadBox's sample, with no license.
- **Syntax:** recursion, tail calls in `?:`, `let`, comprehensions with `each`, negative-step ranges, two-variable `for`, `hull()` over a `for`, vector math, `$fn` per call, `$t`.
- **Built-ins:** `cube`, `sphere`, four forms of `cylinder`, `translate`, `rotate`, `color`, `difference`, `hull`, `echo`.
- **Customizer:** groups, sliders, dropdowns, a checkbox, and hex colors.
- **Colors:** a cutter colored so its cut faces keep the block's color.
- **ScadBox's own comments:** tours and presets.
- **Not needed:** `children`, `include`, text, 2D, extrusions, `minkowski`, `polyhedron`, `import`.

**The language** (research §3, from the [manual](https://en.wikibooks.org/wiki/OpenSCAD_User_Manual), CC BY-SA 4.0):
- **The traps:**
  - the last assignment wins, applied at the first one's place;
  - `$` variables are dynamic;
  - `use` reruns a library's top-level assignments on every call;
  - recursion limits, where the pages disagree;
  - range quirks;
  - truth rules (NaN and `[false]` are true);
  - `rotate_extrude`'s start angle;
  - the fragment formula.
- **Not documented, so measured black-box:** sphere rings, the top-level union and mixing 2D with 3D.
- **The current release:** 2021.01 is stable and 2026.11 is in release candidates, with Manifold the default and new built-ins (`object`, `textmetrics`, `fill`).

**Prior art** (research §4):
- **OpenRSCAD** (Apache-2.0 or MIT) is a complete Rust engine on C++ Manifold. It says "no OpenSCAD (GPL) source is ever consulted", and passes echo 35/35, geometry 125/125 and BOSL2 511/513 pinned blocks.
- **BelfrySCAD** (MIT) is a set of parsers and evaluators by BOSL2's author.
- **tree-sitter-openscad** (MIT) is a grammar.
- **manifold-rust**, our pinned kernel, already has the matrix transform, `minkowski_sum`, `project`, `slice`, hull, a robust engine for non-manifold meshes, original IDs, cancellation and an opt-in `parallel` feature.
- **openscad-rs** vendors OpenSCAD's GPL tests, so it's not usable.

**Libraries and models** (research §5):
- **BOSL2** is BSD-2-Clause, requires `version_num() >= 20210100`, and has 52 test files of `[[test]]` blocks.
- **Five permissive, popular projects:** Gridfinity Rebuilt (MIT), YAPP_Box (MIT), threads-scad (CC0), scadqr (MIT) and Round-Anything (MIT).
- **The usual NonCommercial or GPL ones aren't ours to test with.**

**The law and the store** (research §6–7):
- A language isn't protected in the EU (*SAS v. WPL*); copying a manual's wording can be. US law points the same way (§102(b), *Lotus*, the 2023 *SAS* appeal).
- Apple's DPLA §3.3.1(B) allows downloaded interpreted code that keeps the app's purpose, bypasses no OS security and creates no storefront. There's no JIT.
- OpenSCAD's maintainers call an iOS port "impossible with current AppStore rules".

**AI** (research §8):
- In the one same-task benchmark, "OpenSCAD is the strongest format" (P3D-Bench, 2026). It was 96–100% valid across tasks; on image tasks CadQuery fell to 34–49% for the weaker models.
- For small models, fine-tuning matters more than the language.
- No ≤3B OpenSCAD fine-tune has published evals.
- Apple's model has 4,096 tokens on OS 26, and its adapters are likely closed on OS 27. OS 27's `LanguageModel` protocol can host our own model.
- Anthropic's AUP forbids training on Claude's outputs without authorization, so training data must be permissive or synthetic.

**The field and the editor** (research §9–10):
- Bambu Handy and MakerWorld customize on servers; Shapr3D, Nomad, SCADLoom and Modeler 3D don't slice; ScriptSCAD-Suite (GPL, inside Scriptable) shows the whole chain is wanted.
- SwiftUI's `TextEditor` takes attributed text, so our own lexer can highlight it.

## 2. Our code, and where SCAD fits
Read through git: ViewportKit `origin/feat/generators` at `c774bd4`, the pinned manifold-rust `8eb0202`, forge `main`, and forge-ios `main` and `docs/make-it-proposal`.

**ViewportKit:**
- **The workspace:** Rust 1.85, edition 2024, MPL-2.0, UniFFI 0.29, one XCFramework. Crates for mesh, geometry, generators (with a derive and an FFI), text, the catalog, the readers and the renderer.
- **`viewportkit-geometry`:**
  - `Solid`: `cube`, `cylinder_segments`, `sphere_segments`, `from_mesh`, hulls, booleans and their batches, `translate`, `rotate` (X, Y, Z), `scale`, `mirror`, `split_by_plane`, measures.
  - `Shape`: `polygons` (non-zero fill), booleans, `offset` (round, miter, square), `hull`, `extrude_with` (twist, taper), `revolve_with`.
  - Failed solids carry their error; `cx.checkpoint()` cancels; one thread runs a build; round things default to 96 segments.
- **Generators:**
  - `Generator` and `Build` (`check`, `build`).
  - `SettingSpec` takes number, integer, boolean, string or a string `Enum`, with `kind: color`, groups, `visible_when` and `default_from`; at most 48 settings and 200 characters.
  - `Parts` are named meshes. `Context` carries the printer, including the `fit_clearance` that Alex's ruling removes, and a `CancelFlag`. A `Finding` is a localization key with arguments.
  - In Swift, `Generators.build(_:values:context:) async throws -> GeneratorResult` runs on its own `OperationQueue` and throws `CancellationError`. JSON crosses the boundary, so a new generator never changes the FFI.
- **`viewportkit-text`:** rustybuzz and ttf-parser over bundled OFL fonts, sized by cap height.

**What the core gives SCAD:**
- solids, 2D and extrusions;
- cancellation, and failure carried through;
- the mesh type and text shaping;
- manifests, findings and the Swift build pattern;
- the renderer.

**What's missing:**

| SCAD needs | Gap |
|---|---|
| `multmatrix`, `resize`, shears | `Solid::transform(matrix)` (the kernel has it) |
| `minkowski`, 3D and 2D | Wrap `minkowski_sum` |
| `projection(cut)` | Wrap `slice` and `project` |
| OpenSCAD's spheres and fragment counts | Ring-based spheres; counts set by the evaluator, not 96 |
| `polyhedron`, `import` of untidy meshes | The robust engine (`from_mesh_gl_robust`) |
| Colors through booleans | Original IDs carried to parts; `Part` gains a color |
| `surface`, `import` of SVG and DXF | G6's height map; a 2D importer later |
| OpenSCAD's text size and Liberation fonts | A size mode; the fonts (§8) |
| Settings | Number enums, fixed-length lists, longer strings, more than 48, fit types and measurement bindings (AD-7) |

**`csg-program` and Make It:**
- `csg-program` format 2 is flat and bounded: 200 nodes, 24 parameters, no loops, OpenSCAD's op names [v, [schema](../../spec/csg-program.schema.json)].
- forge-ios's `CSGChecker` resolves it into a `CSGNode` tree for a `GeometryKernel`. Only `BoundsKernel` exists; G7 plans a `CoreKernel`.
- Make It's option B has large models write it. ai.md keeps it off the device, since it needs 32k of context.

**Where SCAD lives:** ViewportKit, beside the geometry (D-55: "reads, makes, fixes and shows").

**What changes in G1–G8:**
- **G1:** none; SCAD starts on G1's release.
- **G3:** the form also reads SCAD's manifests (AD-7).
- **G6:** the height map serves `surface()`.
- **G7:** `CoreKernel` compiles `csg-program` into SCAD's CSG tree, so S1 does most of G7.
- **G8:** the SCAD crates join the one library.
- §8.4's "SCAD files later" becomes this plan.

## 3. Three architectures
**(A) Our own interpreter, then a shared CSG tree.**
- **How it works:** Rust syntax, a resolver, and a tree-walking evaluator over resolved name slots, with dynamic `$` frames. It produces an in-memory **CSG tree** (`viewportkit-csg`) with every parameter resolved (fragment counts, matrices, colors). The core builds the tree, memoized by each subtree's hash. `csg-program` compiles into the same tree.
- **Coverage:** all of 2021.01 by design; marble-run and the five models at S1, BOSL2 at S4.
- **Work:**

  | Part | Size |
  |---|---|
  | Syntax, formatter and Customizer | M–L |
  | Evaluator | L |
  | Built-ins | M |
  | Tree and builder | L |
  | Geometry additions | M |
  | FFI and Swift | M |
  | Oracle and corpus | M |
  | Performance (a bytecode VM only if BOSL2 needs one) | M |

  About **XL** in all (S ≈ days, M ≈ a week, L ≈ several weeks of sessions) [j].
- **Phone performance:** evaluation is cheap next to geometry, and the cache means a setting change or a `$t` frame rebuilds only what changed. The kernel's `parallel` feature stays bit-identical.
- **Licensing:** MPL-2.0, under a clean room we control.
- **App Store:** §3.3.1(B).
- **Fit:** ViewportKit's crates, mesh and renderer; SlicerKit untouched.
- **Android and the web:** the same crates, through UniFFI for Kotlin and wasm-bindgen.
- **D-61, `csg-program` and Make It:** `csg-program` becomes a front end, and Make It's option B can write SCAD.

**(B) SCAD compiled to an intermediate form (`csg-program` grown up), which the core evaluates.**
- **How it works:** SCAD's geometry depends on values computed at run time, so compiling it still needs A's whole evaluator; B only serializes its output as JSON.
- **Coverage:** as A.
- **Work:** A's, plus a format 3 that lifts every bound: nodes, ±1000 mm, colors, `polyhedron`, matrices.
- **Phone performance:** worse. A 100,000-node scene is serialized on every render and every animation frame, and error locations must survive the trip.
- **Licensing, the App Store, Android and the web:** as A.
- **D-61, `csg-program` and Make It:** `csg-program` stops being the small, bounded format the AI fills.
- **[j]:** B's one good idea, one IR for SCAD and the AI, is A's shared tree, without the JSON.

**(C) An existing permissive engine or grammar.**
- **C1, adopt OpenRSCAD:**
  - **Gain:** the most coverage on day one, Rust 1.85, WASM, and a `Kernel` trait to swap to our geometry. The work is **M–L**: the swap, an FFI, our findings, settings, limits and cancellation.
  - **Cost:** provenance we can't check, one maintainer, and AI-written code of unknown quality. Our conventions would be retrofitted, and a fork means owning someone else's design.
- **C2, BelfrySCAD's C++ evaluator:** C++ breaks the pure-Rust core (D-61's fallback needs Alex's word), and it's alpha.
- **C3, tree-sitter's grammar plus our evaluator:** saves only the parser, and two grammars drift.
- **Licensing, the App Store, Android and the web:** as A, plus a provenance question.

| | A | B | C1 |
|---|---|---|---|
| Coverage at the first slice | All needed | All needed | Most, today |
| Work | XL | XL+ | M–L |
| Phone performance and caching | Best | Worse | Like A |
| Licensing and clean room | Ours | Ours | Permissive; provenance unverifiable |
| Fit and conventions | Native | A format to grow | Retrofit |

## 4. Recommendation
**A**, with C as an accelerant rather than a base [j]:
- **Why:**
  - It's the only option that's cleanly ours: provenance, conventions, caching, cancellation, findings and one settings model.
  - It turns G7 into a byproduct.
  - ScadBox shows a small team ships this in months with agentic coding.
- **What it takes from C:**
  - OpenRSCAD and BelfrySCAD run as **black-box second oracles** in CI, and their gap lists serve as checklists.
  - **S0 also holds a one-day review of OpenRSCAD** by a separate session, which writes a report and no engine code. If it finds clean, well-tested code whose author confirms the clean room, adopting it (C1) is cheaper, and this plan switches.

**Phases:**

| Phase | What lands | Size | Done when |
|---|---|---|---|
| S0 Decisions, clean room | §8's decisions; the clean-room protocol and log; the corpus manifest; an oracle job running OpenSCAD 2026.11 on Linux CI; the OpenRSCAD review; the geometry additions specified | S | Expectations committed as numbers; the review read |
| S1 Engine core | `viewportkit-csg`, `viewportkit-scad-syntax`, `viewportkit-scad`; the geometry additions; a test CLI | L | marble-run and the five models within tolerance on macOS and Linux; the parser fuzzed with no panic |
| S2 On the iPhone (**the first slice**) | `viewportkit-scad-ffi`, `ViewportKitSCAD`, manifests from the Customizer | M | The budgets below, on an A17 Pro |
| S3 In the app | Open from Files and Share; Customize with the generators' form; Save with provenance; *Print…*; animation; Console; *Edit as Code* | M–L | A model from a site opens, customizes, slices and prints on the Ender |
| S4 Libraries and breadth | A library store; `text` parity, `import`, `surface`, `projection`; 2026.11 additions as files use them | L | BOSL2 tests ≥99% of blocks; OpenSCAD's CC0 examples ≥95% (ScadBox reports 94% on its own samples) |
| S5 The AI writes SCAD | `create.scad` on larger models, `check_scad` and `render_views` tools, evals rerun; `csg-program` to SCAD | M | Evals beat `create.csg-program` on the same cases |
| S6 An on-device model (research) | Data, a fine-tuned Qwen3.5 0.8B or 2B, a GBNF grammar, research §8's harness | L | A go/no-go report against a bar Alex sets |
| S7 Android and the web | Kotlin and WASM bindings of the same crates | M each | The corpus passes on both |

S1 starts after G1's release, in its own session and ViewportKit PR, beside G2–G5. S3 needs G3's form.

**The first slice, and how it's measured** (budgets [j], on an A17 Pro, the generators plan's device):

| File | First render | A setting change | What it proves |
|---|---|---|---|
| `marble-run.scad` (defaults) | ≤300 ms | ≤100 ms | Animation ≥30 fps with the blocks cached; cut faces in the block's color |
| Gridfinity Rebuilt bin (2×2) | ≤1.5 s | ≤300 ms | Multi-file `include`/`use`, function literals |
| YAPP_Box (default box) | ≤1.5 s | ≤300 ms | `text` in Liberation Sans, `minkowski` |
| threads-scad (an M8 bolt) | ≤1 s | ≤300 ms | A comprehension-built `polyhedron` |
| scadqr (a 25-module code) | ≤1 s | ≤300 ms | Deep recursion, strings |
| Round-Anything (its demo) | ≤1 s | ≤300 ms | `polyRound`, `minkowski` |

- **Tolerances against OpenSCAD 2026.11 with Manifold:** volume within 0.1%, surface within 0.5% (ScadBox's own bar), bounds within 0.01 mm, the same piece count, identical `ECHO` lines.
- **Across platforms:** D-61's bars, on iOS, Linux and WASM.
- **The measurement:** a Rust conformance runner in CI, and a signposted Swift Testing suite on a pinned iPhone (median of five).
- **Peak memory:** ≤300 MB.
- **[j]:** several of these are libraries or projects more than single Customizer files. Alex may swap one for a favorite, once its license is checked.
- **Feature by feature:** what each phase covers, and what marble-run and the five models need, is in the [support matrix](#appendix-support-matrix-for-the-early-phases).

**The product picture** [j]:
- **The whole chain, on the device, for any printer:** find a model, open its `.scad`, customize it, slice it on the device, print it through Moonraker, keep the record. I found no App Store app that does all of it.
  - SCAD covers the long tail generators and measurements don't.
  - The AI writes code a person can read and adjust.
  - Make It's sliders come free as the Customizer.
- **Better than ScadBox:**
  - one engine on iOS, Android and the web;
  - real slicing and printing;
  - generators and Make It on one form;
  - AI on the device and in the cloud;
  - provenance in every 3MF.
- **For the claim to stay true:**
  - **Each piece is good:** conformance at least ScadBox's, slicing per D-41's scoreboard, D-17's safety.
  - **Size is measured:** at G8, with fonts (3–5 MB), and BOSL2 downloaded rather than bundled.
  - **Focus is kept:** SCAD sits under *Open* and *Edit as Code*, and Create stays camera-, measurement- and generator-first.
- **Weaker than the field:** Shapr3D for real CAD, ScadBox's sample library and polish today, and Bambu's AMS workflow.

**Risks, and what would change the pick:**
- **The long tail of compatibility:** the oracle corpus and BOSL2's tests, from S1.
- **BOSL2 speed on a phone:** measured at S4; a bytecode VM or `parallel` answers it.
- **The young port:** upstream Manifold is at 4.0 and our fork tracks 3.5.4; D-61's fallback is the C API, with Alex's word.
- **Clean-room slips through AI authorship:** the log, the review, and a rule in every brief.
- **App Review:** the precedent, and review notes calling scripts part files.
- **Scope creep:** each phase's "done when" line.
- **The pick changes** if S0's review clears OpenRSCAD (C1); if manifold-rust misses the budgets (the C API); or if App Review refuses downloads (bundle the permissive libraries).

## 5. Architecture decisions
### AD-1 · The engine's language: Rust, with an idiomatic Swift surface
- **Choice:** Rust, in ViewportKit's workspace, beside the geometry.
- **Weighed:** Swift (ScadBox's likely route).
- **Why:**
  - **Android and the web** get the same engine, through UniFFI and WASM. Swift would need Swift on Android and SwiftWasm, and would still cross into Rust for every geometry call.
  - **Our Manifold port is Rust:** evaluator and kernel share a process, types and cancellation, with no FFI per node.
  - **D-55's line:** shared cores are Rust.
  - **Debugging:** cargo tests, fuzzing and Linux CI, plus lldb in Xcode.
  - **Contributors:** most permissive prior art is Rust.
  - **Swift 6 concurrency:** builds run on their own threads, as `Generators.build` does, so nothing blocks the cooperative pool.
- **Cost:** two languages to debug across a JSON boundary, and the Swift wrapper's upkeep.

### AD-2 · Packages, products and targets
- **Choice:**
  - **Rust crates** in ViewportKit `rust/crates/`:
    - `viewportkit-csg`: the tree, its hashing and its cached builder;
    - `viewportkit-scad-syntax`: lexer, parser, AST, formatter, Customizer; no geometry, so editors and the web can use it alone;
    - `viewportkit-scad`: resolver, evaluator, built-ins, libraries;
    - `viewportkit-scad-ffi`: UniFFI, linked into the one XCFramework.
  - **Swift:** the product `ViewportKitSCAD` (`Sources/ViewportKitSCAD` with `ViewportKitSCAD.docc`), over an internal `ViewportKitSCADRust` target of generated bindings; tests in `Tests/ViewportKitSCADTests`. It depends on `ViewportKitGeometry` for manifests, values, results and context.
  - **Who owns what:**
    - forge-ios: the screens (Open, Create, the editor screen, the library store), with a generic `CodeEditor` in ForgeUI, shown in the Gallery.
    - forge: decisions, this plan, and the extensions to `spec/generator.schema.json`.
- **Weighed:**
  - one SCAD crate (the web editor would carry the evaluator);
  - SCAD inside the generators' FFI (an app using generators only would link SCAD);
  - a repo of its own (D-55 rejects one).
- **Why:** each product works alone (D-36), and the names follow the family and Swift's acronym rule (`SCAD` stays uppercase).
- **Cost:** four crates and two Swift targets. A rename (§7) renames them all once.

### AD-3 · The Swift API
- **Choice** (key signatures, named under the Swift API Design Guidelines):
```swift
public struct SCADDocument: Hashable, Sendable {             // parsing is synchronous and fast
    public init(source: String, fileURL: URL? = nil)
    public var manifest: GeneratorManifest { get }            // the Customizer, as a generator manifest
    public var diagnostics: [SCADDiagnostic] { get }          // syntax problems, with locations
    public func tokens(in range: Range<String.Index>? = nil) -> [SCADToken]
    public func applying(_ values: GeneratorValues) -> SCADDocument   // Save to Code
    public func formatted() -> SCADDocument
}
public final class SCADEngine: Sendable {                   // caches geometry across renders
    public init(libraries: SCADLibraries = .installed, limits: SCADLimits = .standard)
    /// Throws `SCADError`, or `CancellationError` when the task is canceled.
    public func render(_ document: SCADDocument, values: GeneratorValues = [:],
                       options: SCADRenderOptions = SCADRenderOptions(),
                       context: GeneratorContext = GeneratorContext()) async throws -> SCADRender
}
public struct SCADRenderOptions: Hashable, Sendable {
    public var time: Double = 0                               // $t
    public var mode: Mode = .final                            // .preview keeps # and %, skips the final union
    public enum Mode: Hashable, Sendable { case preview, final }
}
public struct SCADRender: Sendable {
    public var result: GeneratorResult                        // parts with mesh, stats and color
    public var messages: [SCADDiagnostic]                     // echo and warnings, in order
    public var duration: Duration
}
public struct SCADError: Error, Hashable, Sendable {
    public enum Kind: Hashable, Sendable { case syntax, evaluation, geometry, limit(SCADLimits.Kind) }
    public var kind: Kind
    public var diagnostics: [SCADDiagnostic]
}
public struct SCADDiagnostic: Hashable, Sendable {
    public var finding: GeneratorFinding                      // severity, localization key, arguments
    public var location: SCADSourceLocation?                  // file, line, column, UTF-16 range
    public var trace: [SCADSourceLocation]                    // the calls that led here
}
@MainActor @Observable public final class SCADEditorModel {
    public init(document: SCADDocument, engine: SCADEngine)
    public var source: String                                 // reparses at once; renders after a pause
    public var values: GeneratorValues
    public var time: Double
    public private(set) var render: SCADRender?
    public private(set) var state: State                      // idle, rendering, failed(SCADError)
    public func saveValuesToCode()
}
```
  - In Rust: `parse(source, file) -> Parse` (never panics), `customizer(&Parse) -> Customizer`, `Engine::render(&Parse, &values, &Run, &Context) -> Result<Rendered, ScadError>`, and `viewportkit_csg::build(&Node, &Cache, &Context) -> Result<Parts, BuildError>`.
- **Weighed:** typed throws (`throws(SCADError)`); a Swift AST; callbacks.
- **Why:**
  - **Untyped `throws`, as `Generators.build` does:** SE-0413 advises against typed throws in public APIs, and cancellation already uses `CancellationError`. The error is still a typed value with locations.
  - **Values:** documents, results and diagnostics are values.
  - **Reuse:** results, manifests, values and findings are ViewportKitGeometry's own, so the plate, the form and provenance need no SCAD-specific path.
  - **The AST stays in Rust.**
- **Cost:** `GeneratorPart` gains an optional color, and the `@MainActor` model hops off the main actor for renders.

### AD-4 · The boundary between language and geometry, and caching
- **Choice:** the evaluator produces a **CSG tree**, not `csg-program` JSON and not kernel calls.
  - **Nodes:** primitives with resolved fragment counts, 2D shapes, extrusions, a 4×4 matrix per transform, booleans, `hull`, `minkowski`, `projection`, imports by SHA-256, `color`, and the modifiers `#` `%` `!` `*`.
  - **Hashing:** each node's hash covers its kind, its parameters and its children's hashes.
  - **The builder:** memoizes `Solid`s and `Shape`s per engine in an LRU cache capped by triangles (256 MB on a phone).
  - **Top-level objects** stay separate parts until export, so a `$t` frame rebuilds no union.
  - **Colors** ride Manifold's original IDs through booleans, and parts are grouped by color.
- **How generators, SCAD and AI output meet:**
  - one **settings model**: the manifest;
  - one **tree**: SCAD and `csg-program` compile into it, while shipped generators keep calling `Solid`;
  - one **result**: `Parts` to `ViewportMesh`, the plate, SlicerKit, and a 3MF with `generator.json` (`source: scad`, the file's SHA-256, the engine version, the values).
- **Weighed:** kernel calls during evaluation (no cache across edits); a JSON IR (B); caching evaluated values (closures and `$` variables make the keys unsound).
- **Why:** each half tests alone; the tree is inspectable; preview modes are cheap; G7 shares it.
- **Cost:** the tree's memory on huge scenes, bounded by AD-6's limits.

### AD-5 · Compatibility target, numbers and tessellation
- **Choice:**
  - The OpenSCAD 2021.01 language, plus the 2026.11 additions real files use.
  - `version()` reports `[2021, 1, 0]` until 2026.11's features are in, so a file that gates on it takes a branch we run (OpenRSCAD does the same).
  - Numbers are `f64`.
  - Fragments follow the manual; sphere rings and undocumented cases follow black-box measurement.
  - Text is sized as OpenSCAD sizes it, in Liberation fonts.
- **Weighed:** reporting 2026.11 (files would take branches we can't run); the generators' 96-gon (wrong volumes against OpenSCAD).
- **Why:** tolerance-level parity is what makes a Customizer file print the same.
- **Cost:** a SCAD-only tessellation path beside the 96-gon.

### AD-6 · SCAD files in the app: types, paths, libraries and limits
- **Choice:**
  - **Types:** an imported `UTType` for `.scad`, conforming to `public.source-code`. Apple says to reuse the format owner's identifier where one exists (research §10); ours is to settle. It opens from Files and Share into a project as a new design. **Alex's files are never written** (D-12): edits save into Thingforge's iteration folder.
  - **Paths:** `include`, `use` and `import` resolve against the file's folder inside the granted root, then installed libraries. `..` never escapes the root.
  - **Libraries:** a catalog of pinned releases (URL, SHA-256, license) offers permissive libraries only, downloaded on request (D-24) into Application Support, outside backups. A person may add any folder from Files: theirs, under its own license.
  - **Limits:** 20 s of wall time (cancelable, adjustable), 500 M steps, recursion depth 10,000 (a million tail calls), lists of 10 M, 5 M triangles, a 256 MB cache, `include` depth 64; no writes, no network, no environment.
- **Weighed:** bundling BOSL2 (8 MB for everyone); offering GPL libraries as ScadBox does.
- **Why:** §3.3.1(B), D-23, D-24, D-38.
- **Cost:** a small library store and a review per catalog entry.

### AD-7 · The Customizer as the generators' settings model, with fit and measurement
- **Choice:** `viewportkit-scad-syntax` turns Customizer comments into a format-2 manifest (`x-source: scad`), so **one SwiftUI form** (G3's) serves generators and SCAD.
  - **Groups:** tabs become `form.groups`; `[Hidden]` assignments aren't settings; `[Global]` is the first group.
  - **Titles:** descriptions give `description` and a title (else the name, humanized).
  - **Numbers:** ranges become `minimum`, `maximum` and `multipleOf`; whole values become `integer`.
  - **Dropdowns:** `enum` with `x-enum-titles`. **Extension:** number-valued enums, and values that aren't snake_case.
  - **Vectors:** **extension:** fixed-length number lists, up to 4.
  - **Strings:** `//8` gives `maxLength`. **Extension:** up to 1,000 characters.
  - **Colors:** a `#rrggbb` default gets `x-kind: color`.
  - **Presets:** read from OpenSCAD's parameter sets and ScadBox's comments; written in OpenSCAD's format.
- **Fit, under Alex's ruling of 2026-12-18 (passed on by the overhaul session):**
  - **Printing error is the slicer's.** A calibration print writes OrcaSlicer's X-Y hole and contour compensation and its elephant-foot compensation into the printer's profile for each material. No model, and no `Context`, sees a printer clearance.
  - **The design gap is the part's:** each fitting feature has a fit type, `press`, `snug`, `slide` or `loose`, the same on every printer. The gap per side for each type sits in one table in the settings standard.
- **How a model declares it:** in `@` lines just above a setting's description. OpenSCAD ignores them, since it reads only the line directly above, so the file still renders there as written. Our reader puts them in the manifest:
```scad
// @measure shaft
// Diameter of the shaft the knob fits on (mm)
shaft_d = 6; // [3:0.1:12]
// @fit snug
// Gap per side around the shaft (mm)
shaft_gap = 0.1; // [0:0.05:0.5]
```
  - **`@fit <type>`** marks a gap setting as `x-fit: {"type": "snug"}`. The form shows a fit picker (Press, Snug, Slide, Loose) instead of the slider, and the engine passes the standard's gap for the chosen type; the model's own arithmetic applies it.
  - **`@measure <feature>`** (`hole`, `shaft`, `gap`, `inside` or `outside`) marks a nominal size as `x-measure`. Make It binds a measurement to it (calipers for fit-critical sizes), and the model never writes it.
  - **Rust generators get the same keys** from `#[setting(fit = …)]` and `#[setting(measure = …)]`.
  - **After a print,** "too tight" or "too loose" nudges the slicer's compensation (a printer issue) or the fit type (a design issue). The new type is saved in the part's values in `generator.json`, and reaches the `.scad` only through *Save to Code*.
  - **Unannotated files keep their numbers.**
- **Weighed:**
  - a separate SCAD form (two forms drift);
  - a raw schema dump (loses titles and groups);
  - a built-in `fit_gap("snug")` function (breaks the file in OpenSCAD);
  - annotations inside the trailing widget comment (OpenSCAD's widget parsing might reject them).
- **Why:** AI fill (`create.fill-generator`), presets, provenance, Shortcuts and Make It's bindings work on SCAD for free, and the files stay valid OpenSCAD.
- **Cost:** the standard gains the extensions above, a fit table and a higher settings limit for SCAD (Gridfinity has more than 48).

### AD-8 · The editor
- **Choice:**
  - **Entry:** *Edit as Code* in a part's menu, and *Open* for `.scad`; no Code tab.
  - **The view:** ForgeUI's `CodeEditor` is a `TextEditor` with attributed runs from `tokens(in:)`, diagnostics underlined with their message, and a gutter.
  - **iPad:** a split view of code, viewport and the form as an inspector.
  - **iPhone:** code full screen, with the model and the form in sheets.
  - **Keyboard:** a symbol row (`⇥ { } [ ] ( ) ; = " # $`); on a hardware keyboard, ⌘R to render, ⌘/ to comment, ⌘[ and ⌘] to indent, and find.
  - **Also:** format on demand, and a Console whose lines jump to their source.
- **Weighed:** tree-sitter in Swift (a second grammar); ScadBox's floating panels.
- **Why:** standard controls, one grammar.
- **Cost:** **M** on top of S2's API.

### AD-9 · Testing
- **Choice:**
  - **In Rust:**
    - unit tests per built-in and per semantic rule, from our own fixtures;
    - `cargo-fuzz` on the parser (never a panic) and on the evaluator under limits;
    - a conformance runner on Linux CI, comparing the corpus (research §5) with the oracle to §4's tolerances;
    - D-61's vectors on iOS, Linux and WASM;
    - criterion benches.
  - **In Swift Testing:** parse, manifest, render, cancellation and errors with locations; `@Test(arguments:)` over the corpus; the editor model; performance on a pinned iPhone with signposts.
  - **The oracles:** OpenSCAD 2026.11 runs only in CI, never in an app; OpenRSCAD and BelfrySCAD triage disagreements.
- **Weighed:** golden meshes (byte-identical isn't a goal, D-61).
- **Why:** behavior within tolerance is the measure.
- **Cost:** CI minutes on Linux.

### AD-10 · Documentation
- **Choice:**
  - **DocC** for `ViewportKitSCAD`: rendering a file, the Customizer and its annotations, libraries and paths, limits and cancellation.
  - **rustdoc** for the crates.
  - **A language support matrix,** generated from the conformance results into ViewportKit's docs and linked from DocC and the app's help. Until S1's runs exist, the hand-kept [appendix](#appendix-support-matrix-for-the-early-phases) stands in.
  - **The clean-room log** beside it.
- **Weighed:** a hand-kept matrix (it drifts).
- **Why:** one fact, one place (DOC-1).
- **Cost:** a generator script in CI.

## 6. SCAD's role: the verdict
- **An import format: yes, first.** It reaches thousands of Customizer models and their libraries.
- **The AI's free-form format: yes, on larger models (S5).**
  - **Why:** models write it best of the code formats tested; people can read and adjust it; it opens in the editor; and our engine checks every program and feeds errors back.
  - **`csg-program` format 2:** frozen and compiled into the same tree; its retirement is decided after S5's evals.
  - **On the device:** small models keep filling generators, until S6 says otherwise.
- **A generator format: partly.**
  - **Shipped generators stay Rust:** speed, typed checks, compiled in for App Review, the same part everywhere.
  - **SCAD generators** (a `.scad` with a Customizer) become a second kind, sharing the form, AI fill, presets, fit types, measurements and provenance, for community, user and AI parts.
  - **Our own catalog** could ship `.scad` later without an app update. That's Alex's call, since it changes D-61's "nothing downloaded".

## 7. ScadBox's six components, and a new name for ViewportKit
**ScadBox's six components** (dates and licenses [v]; uses [j]; the dependency-tree evidence is in research §1):

| Component | Repo, docs | Release | License | Alive? | ScadBox's use | For us |
|---|---|---|---|---|---|---|
| Manifold 3.5.5 | [elalish/manifold](https://github.com/elalish/manifold), [manifoldcad.org](https://manifoldcad.org) | [v3.5.5](https://github.com/elalish/manifold/releases/tag/v3.5.5), 2026-11-13; v4.0.0 on Dec 9 dropped Clipper2 | Apache-2.0 | Very: 2.5k★, monthly releases | Its CSG kernel, in C++ | Its Rust port is our kernel; the C API stays D-61's fallback |
| Clipper2 2.0.1 | [AngusJohnson/Clipper2](https://github.com/AngusJohnson/Clipper2) (archived; now [PolyClipping/Clipper2](https://github.com/PolyClipping/Clipper2)), [docs](https://www.angusj.com/clipper2/Docs/Overview.htm) | [`Clipper2_2.0.1`](https://github.com/AngusJohnson/Clipper2/releases/tag/Clipper2_2.0.1), 2025-12-19; what Manifold 3.5.5 pins | BSL-1.0 | Moved; C++ at 3.0.0 | 2D, through Manifold | Through `clipper2-rust` 2.0.4 (tracks C++ 3.0.0) until our fork follows Manifold 4 |
| EventSource 1.6.0 | [mattt/EventSource](https://github.com/mattt/EventSource) (README) | [1.6.0](https://github.com/mattt/EventSource/releases/tag/1.6.0), 2026-11-02 | MIT | Small, one maintainer | Server-sent events for the MCP SDK's HTTP client | Only through the MCP SDK |
| Swift Logging API 1.17.2 | [apple/swift-log](https://github.com/apple/swift-log), [docs](https://swiftpackageindex.com/apple/swift-log/documentation) | [1.17.2](https://github.com/apple/swift-log/releases/tag/1.17.2), 2026-11-17 | Apache-2.0 | Very (Apple) | The MCP SDK's logging | Only through the MCP SDK; the app uses `os.Logger` |
| MCP Swift SDK 0.12.1 | [modelcontextprotocol/swift-sdk](https://github.com/modelcontextprotocol/swift-sdk), [modelcontextprotocol.io](https://modelcontextprotocol.io) | [0.12.1](https://github.com/modelcontextprotocol/swift-sdk/releases/tag/0.12.1), 2026-05-07; 1.0.0 on Dec 16 | Apache-2.0 (new code), MIT (old), CC BY 4.0 (docs) | Official, with Apple | Its Mac agent server | Yes, for "your assistant drives Thingforge" (D-51), from 1.0. It has client and server; a stdio helper or a localhost HTTP server suits a Mac; on iOS it works only in the foreground [j] |
| Swift System 1.9.0 | [apple/swift-system](https://github.com/apple/swift-system), [docs](https://swiftpackageindex.com/apple/swift-system/documentation) | [1.9.0](https://github.com/apple/swift-system/releases/tag/1.9.0), 2026-11-12 | Apache-2.0 with the runtime exception | Very (Apple) | The MCP SDK's file descriptors | Only through the MCP SDK |

**A new name** (clashes [v] as found; ratings [j]). In the family's `…Kit` style, with `…SCAD`, `…Geometry` and `…Render` modules, and fit for an open MPL library:

| Rank | Name | Why | Clashes found |
|---|---|---|---|
| 1 | **ShapeKit** (recommended) | Plain; covers read, make, fix, show and run; sits with SlicerKit and CaptureKit; crates `shapekit-*` are free | Minor: a dormant LGPL iOS GIS library ([mweisman/ShapeKit](https://github.com/mweisman/ShapeKit)), an npm canvas package |
| 2 | **ThingKit** | Ties to Thingforge and the makers' "thing" | Minor: a 2015 research IoT framework; ThingsKit (IoT) as a near-name |
| 3 | **Thingsmith** | The smith of the forge family; its crate is free | Minor: an old repo, a demo site |
| 4 | **Billet** | The bar a smith shapes; short | Minor: its crate is reserved; SketchBillet (CAD) as a near-name |
| 5 | **CraftKit** | Making | Minor, but its crate is Minecraft modding |

**Rejected as major clashes:**
- PartKit (a live product);
- SolidKit (a claimed registered mark, and a Swift package);
- FabKit (fabrication tools);
- Workpiece (a Rust CAD kernel);
- Partwright (a browser CAD that runs OpenSCAD);
- Kiln (a 3D-printing MCP server, and a registered mark);
- Hedron (a Rust 3D crate, and a Mac app);
- Shapesmith (an open 3D modeler);
- Platen and Hearth (crowded);
- GeometryKit and MakeKit (taken, or too near MakerKit).

USPTO and EUIPO weren't searched directly. **[j]:** keep ViewportKit until Alex chooses, and rename before the library is announced (D-55).

## 8. Decisions for Alex
1. **Build our own engine (A),** after S0's one-day OpenRSCAD review, which can switch it to adopting OpenRSCAD (C1). Recommended.
2. **SCAD's roles:** open first; the AI's free-form format on larger models (S5); SCAD generators as a second kind. Shipped generators stay Rust. Recommended.
3. **Narrow D-61's "nothing downloaded or executed"** to shipped generators: user, AI and library SCAD run in the engine's sandbox. Recommended.
4. **The library catalog offers permissive libraries only** (BOSL2, Gridfinity Rebuilt, Round-Anything, threads-scad), pinned and downloaded on request. People may add others from Files. Recommended.
5. **The clean-room protocol** (research §6): OpenSCAD runs only as a CI oracle, never in an app. Recommended.
6. **Compatibility:** 2021.01 plus the 2026.11 additions as used; `version()` reports 2021.01. Recommended.
7. **Bundle Liberation Sans, Serif and Mono** (OFL-1.1, checked against D-23) for OpenSCAD's default text. Recommended.
8. **Fit and measurement in SCAD:**
   - the `@fit` and `@measure` comment annotations;
   - a fit picker in place of the number;
   - one gap table in the standard.

   It applies the 2026-12-18 ruling (AD-7). Recommended.
9. **The editor:** *Edit as Code* and *Open*, a split view on iPad, no Code tab. Recommended.
10. **Order:** S1 starts after G1's release, beside G2–G5, in its own session and PR; S3 follows G3. Recommended.
11. **`csg-program` and an on-device model:**
    - freeze format 2 and compile it into the shared tree, deciding its future after S5;
    - make the SCAD model research only (S6), on Qwen, setting Apple's adapters aside.

    Recommended.
12. **`marble-run.scad`:** ScadBox's file, with no license, so it stays local. Ask its maker before using it in CI; our committed corpus gets a look-alike of our own. Recommended.

Also Alex's to decide: the rename (§7), and an MCP server on the Mac, later.

## 9. What it changes
- **D-38:**
  - The engine is MPL, with no copyleft.
  - Script libraries aren't part of the binary: the catalog is permissive, and user-added ones are the user's.
  - "OpenSCAD" is used only to describe compatibility.
- **D-51:**
  - The AI's free-form format becomes SCAD on larger models.
  - "Models never run code" becomes "model-written SCAD runs only in the engine's sandbox, with limits and checks".
  - An MCP server later uses the MCP Swift SDK.
- **D-55:** ViewportKit also runs the OpenSCAD language (AD-2's crates and product), and the rename gets candidates.
- **D-61:**
  - SCAD generators are a second kind.
  - "Nothing downloaded or executed" is narrowed.
  - The settings standard gains AD-7's extensions for `x-source: scad`, with `x-fit` (a fit type) and `x-measure` for every manifest.
  - `csg-program` compiles into the shared tree.
  - `Context.printer.fit_clearance` goes, per Alex's ruling.
- **The generators plan:**
  - §8.4 is replaced by this plan.
  - G7's `CoreKernel` uses `viewportkit-csg`.
  - §10's "Never: OpenSCAD, NopSCADlib…" means our code, not files a user adds.
  - G8 adds the SCAD crates.
  - Under the ruling, the Fit Test generator and `x-default-from: printer.fit_clearance` give way to fit types and the slicer's calibration.
- **The Make It proposal:**
  - Option B can write SCAD instead of `csg-program`.
  - Its `bind`, `x-measure` and `x-fit` become `@measure` and `@fit` in SCAD and `#[setting(…)]` in Rust, with fit types instead of a per-printer `fit_clearance`.
  - Adam's sliders are the Customizer.
- **forge-ios `docs/features/ai.md`:**
  - `create.csg-program` becomes `create.scad` with `check_scad`.
  - The on-device plan gains S6, OS 27's `LanguageModel` protocol, and the likely end of adapters.
- **Also:**
  - D-09's free-form path and [`design-pipeline.md`](../design-pipeline.md)'s P1 move from the hub's OpenSCAD to the device.
  - The [roadmap](../roadmap.md)'s Phase 6 item "OpenSCAD on device" becomes this plan.

## 10. What couldn't be verified
- **ScadBox:**
  - its engine's language (no statement anywhere);
  - whether it uses manifold-swift;
  - what "1,025" counts;
  - the ten differing samples;
  - the Reddit post (blocked);
  - the iPhone model behind the render times.
- **Only Alex's copy of ScadBox can show:**
  - error screens (none in the shots);
  - the *Share STL* crash;
  - marble-run's own render time;
  - BOSL2 renders on the iPhone;
  - memory on big scenes;
  - how it handles research §3's traps. A small probe file per trap would show it.
- **The language:**
  - sphere tessellation and the cases the manual leaves out (black-box at S0);
  - two manual pages that look vandalized;
  - 2026.11 RC1's date (sources disagree);
  - whether OpenSCAD's widget parser tolerates extra text, which is why AD-7 keeps annotations on their own lines.
- **Prior art:**
  - OpenRSCAD's provenance and its corpus's origin;
  - which of OpenSCAD's `examples/` are CC0;
  - BelfrySCAD's license text.
- **AI:**
  - Apple's adapter closure (medium confidence);
  - which devices get 8,192 tokens;
  - the NonCommercial share on each model site;
  - any ≤3B OpenSCAD fine-tune with evals;
  - Qwen3.5 on llama.cpp's Metal back end.
- **The law:** some court texts read only through extracts (BAILII, EUR-Lex and Justia blocked fetching); trademark registries not searched.
- **Ours:**
  - manifold-rust's speed on a phone for SCAD workloads, and every budget in §4, until S2 measures them;
  - the fit table's gaps, which belong to the ruling's own work.

## Appendix: support matrix for the early phases
_A hand-kept matrix for the decision (2026-12-18). AD-10's generated matrix replaces it once S1's conformance runs exist._

**How to read it:**
- **Phases** are §4's: S1 engine core, S2 on the iPhone, S3 in the app, S4 libraries and breadth, or Later. "UI S3" means the engine has it earlier and the app shows it at S3.
- **Models:** GR is Gridfinity Rebuilt, YB YAPP_Box, TS threads-scad, QR scadqr, RA Round-Anything. Their uses are as research §5 found them; "all" marks basics every model uses [j].
- **Traps** are from research §3; "observe" means measured black-box at S0.

| Feature | Phase | marble-run | Models | Trap |
|---|---|---|---|---|
| **Syntax and evaluation** | | | | |
| Literals and operators: arithmetic, `^`, comparisons, logic, `?:` | S1 | yes | all | `^` is 2021.01 |
| Assignment and hoisting | S1 | yes | all | The last one wins, at the first one's place, with a warning |
| Scopes: braces, `if`, each `for` pass, local functions and modules | S1 | yes | all | A bare `{}` isn't a scope; nothing leaks out |
| Functions and modules: defaults, named arguments | S1 | yes | all | Defaults may read globals; extra or missing arguments: observe |
| `if`/`else` | S1 | yes | all [j] | — |
| `let`, in expressions and as a statement | S1 | yes | QR | Sequential |
| List comprehensions: `for`, `each`, `if`/`else`, `let`, C-style `for` | S1 | yes (`for`, `each`) | GR, QR, TS | `else` binds to the nearest `if`; nested `for` flattens |
| Ranges, negative steps included | S1 | yes | GR, QR, TS [j] | Inclusive; not vectors; start > end swaps, with a warning |
| `for` with several variables; `intersection_for` | S1 | yes (two variables) | — | They nest; an implicit union, or an intersection |
| Recursion and tail calls | S1 | yes (both kinds) | TS, QR (deep) | Tail calls only in `?:`; none for modules; the limit's behavior is disputed |
| `children()`, `$children` | S1 | — | GR, TS | A sub-scope is one child; `echo()` counts |
| `include` and `use` | S1 (sandbox paths S3) | — | GR | `use` reruns the library's assignments on every call |
| Function literals and closures | S1 | — | GR | Capture lexically; BOSL2 leans on them |
| `assert` and `echo`, as statements and expressions | S1 (Console S3) | yes (`echo`) | GR, YB, TS, QR | An expression `echo` prints before evaluating; number format |
| `undef`, truth, vectors, indexing, `.x .y .z` | S1 | yes | all | NaN and `[false]` are true; unequal vectors keep the shorter |
| Hex literals, bitwise operators, Unicode names, `object()` (2026.11) | Later | — | — | — |
| **Built-in functions** | | | | |
| Math: `abs sign sin cos tan acos asin atan atan2 floor round ceil ln log pow sqrt exp min max norm cross` | S1 | yes (seven of them) | all [j] | Degrees; BOSL2 expects exact values at special angles |
| `rands` | S1 | — | — | A seeded sequence can't match OpenSCAD's |
| Lists: `len`, `concat`, `lookup`, `search` | S1 | yes (`len`, `concat`) | TS (`lookup`), QR (`search`, `concat`) | `search` has several match modes; `lookup` interpolates and clamps [j] |
| Strings: `str`, `chr`, `ord` | S1 | — | QR | `str` formats numbers as `echo` does [j] |
| Type tests: `is_undef is_bool is_num is_string is_list is_function` | S1 | — | — | — |
| `version`, `version_num` | S1 | — | QR | Report 2021.01; BOSL2 asserts at least 20210100 |
| `parent_module`, `$parent_modules` | S4 | — | — | Counts the instantiation stack |
| `textmetrics`, `fontmetrics`, `fragments` (2026.11) | Later | — | — | Metrics match to about 0.01 mm |
| **2D** | | | | |
| `circle`, `square` | S1 | — | QR (`square`), all [j] | A circle is inscribed, its first vertex on +X |
| `polygon` with points and paths | S1 | — | GR, RA | Path order and holes: observe |
| `offset` with `r`, `delta`, `chamfer` | S1 | — | GR | Round joins' fragments: observe |
| `text` in Liberation Sans: size, alignment, spacing | S1 | — | YB | Size is the ascent, not the cap height: observe |
| `text` in any font, with `direction`, `language`, `script` | S4 | — | — | Font fallback differs by platform |
| `import` of SVG and DXF | S4 | — | — | Units and layers |
| `fill()`, `roof()` | Later | — | — | `roof` is experimental |
| **3D** | | | | |
| `cube`, `sphere`, `cylinder` (`r`, `d`, `r1`/`r2`, `d1`/`d2`, `center`) | S1 | yes (four cylinder forms) | all | Sphere rings are undocumented: observe; `r` and `d` need names |
| `polyhedron` | S1 | — | GR, TS | Faces clockwise from outside; often not manifold (the robust engine) |
| `linear_extrude`: `height`, `center`, `twist`, `slices`, `scale` | S1 | — | YB (`scale`), QR | The twist is left-handed |
| `rotate_extrude` with `angle` | S1 | — | GR (`angle = 90`) | Starts at 180° without `angle`; a profile crossing the axis is ignored |
| `hull`, 2D and 3D | S1 | yes (over a `for`) | GR, YB, TS | One hull of all the children |
| `minkowski`, 2D and 3D | S1 | — | GR, YB, RA | Slow for shapes that aren't convex |
| `surface` | S4 | — | — | The height map's orientation; `invert` |
| `import` of STL, OFF, 3MF, OBJ, AMF | S4 | — | — | Paths relative to the file; one object from a multi-object 3MF |
| **Transforms and CSG** | | | | |
| `translate`, `scale`, `mirror` | S1 | yes (`translate`) | all; GR (`mirror`) | `mirror` reflects through a plane at the origin |
| `rotate` | S1 | yes (a scalar) | all [j] | A scalar turns about Z; a vector turns X, then Y, then Z |
| `multmatrix` | S1 | — | GR | 3×4 or 4×4 rows |
| `resize` | S1 | — | — | `auto` axes |
| `union`, `difference`, `intersection` | S1 | yes (`union`, `difference`) | all | An implicit union at the top level |
| `color`: names, hex, alpha | S1 | yes (hex) | YB (alpha) | Colors through a difference: observe |
| `render` | S1 | — | — | A hint; `convexity` does nothing here |
| `projection` with `cut` | S4 | — | — | `cut = true` slices at z = 0 |
| Modifiers `#`, `%`, `!`, `*` | S1 (preview UI S3) | — | — | `#` and `%` show only in preview |
| Mixing 2D and 3D | S1 | — | — | Undocumented: observe |
| **Special variables** | | | | |
| `$fn`, `$fa`, `$fs` | S1 | yes (`$fn` global and per call) | TS | The fragment formula; `$fn` wins; at least 5 without it |
| `$t` | S1 (playback S3) | yes | — | Runs from 0 to 1 − 1/steps |
| `$preview` | S1 (toggle S3) | — | YB | True only in preview |
| `$vpr`, `$vpt`, `$vpd`, `$vpf` | S3 | — | — | The main file's top level only |
| **The Customizer and our annotations** | | | | |
| Literal assignments before the first `{`, with descriptions | S2 (form S3) | yes | GR | Expressions aren't settings |
| Tabs, `[Hidden]`, `[Global]` | S2 | yes | GR | `[Global]` shows on every tab |
| Sliders `[max]`, `[min:max]`, `[min:step:max]`; spin steps | S2 | yes | GR | `[50]` is only a maximum |
| Dropdowns, plain and labeled (`[10:S, 20:M]`) | S2 | yes (plain) | GR (labeled) | Values may be numbers or strings |
| Checkboxes | S2 | yes | GR | — |
| Strings with a maximum length (`//8`) | S2 | yes (colors) | — | — |
| Vectors of up to four numbers | S2 | — | — | One range for every element |
| Hex color strings as color wells (ours) | S2 (wells S3) | yes | — | An extension; OpenSCAD shows a text box |
| Parameter sets (OpenSCAD's JSON) and ScadBox's preset comments | S2 (presets S3) | yes (ScadBox's) | — | Every value is a string |
| `@fit` with press, snug, slide or loose (ours) | S2 (picker S3) | — | — | On its own line above the description; OpenSCAD ignores it |
| `@measure` with hole, shaft, gap, inside or outside (ours) | S2 (binding S3) | — | — | Make It binds it; the model never writes it |
