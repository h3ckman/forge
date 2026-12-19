# D-69 · Our own SCAD engine, on the device

**Status:** Decided (Alex, 2026-12-19: the plan's twelve decisions as written, with five changes); amended from the dimforge review (Alex, 2026-12-19) · **Updated:** 2026-12-19 · [h3ckman/forge-ios#375](https://github.com/h3ckman/forge-ios/issues/375) · Plan: [scad-engine](../plans/scad-engine.md) · Research: [scad-engine](../research/scad-engine.md), [dimforge](../research/dimforge.md)

**Why:**
- **The models already exist:** thousands of customizable `.scad` models on the model sites.
- **AI writes OpenSCAD best** of the code formats tested.
- **Today's way out runs on servers:** Customizers elsewhere run OpenSCAD on a server, against D-24.
- **OpenSCAD can't come to us:** it's GPL-2.0, which a store build can't carry (D-38), and its maintainers call an iOS port infeasible.
- **ScadBox shows an engine of one's own works on an iPhone.**

**Decision:**
- **Our own engine for the OpenSCAD language,** clean-room and MPL-2.0, in ViewportKit beside the geometry core (D-55).
  - A Rust interpreter evaluates `.scad` into a CSG tree shared with `csg-program`.
  - The core builds the tree on our pure-Rust Manifold, caching each subtree, behind the Swift product `ViewportKitSCAD`.
  - The same crates serve Android and the web.
- **Alex's fork `h3ckman/openrscad` is the starting point only if S0's review passes it.** The review covers:
  - code quality and tests;
  - clean-room provenance, confirmed with the author where possible;
  - the license files (GitHub detects none) and every dependency, against D-23;
  - whether its `Kernel` trait takes our pure-Rust Manifold in place of the C++ one.

  If it passes, we adopt the fork (the plan's C1); if it fails, we write our own (A).
- **SCAD's roles:**
  - the format Thingforge opens, shown in the generators' form;
  - the AI's free-form format on larger models;
  - a second kind of generator.

  Shipped generators stay Rust.
- **The clean room:** written from the manual and from black-box observation. OpenSCAD's source and tests are never read, and OpenSCAD runs only as a CI oracle.
- **Compatibility:**
  - OpenSCAD 2021.01, plus the 2026.11 additions files use;
  - `version()` reports 2021.01;
  - results within 0.1% of volume and 0.5% of surface of OpenSCAD's own;
  - one portable math library, so iOS, Android and the web print the same `echo`; last-bit differences from OpenSCAD's own math library are counted, not failed.
- **Files and libraries:**
  - `.scad` opens from Files and Share into a project, and the person's own file is never written (D-12).
  - The library catalog offers permissive libraries only, pinned and downloaded on request; people add others from Files.
  - Scripts run under limits, with no I/O.
- **Settings and fit:**
  - A Customizer becomes a format-2 manifest, so one form serves generators and SCAD.
  - `@fit` and `@measure` comment annotations carry fit types and measured sizes, under Alex's ruling of 2026-12-18.
- **Liberation Sans, Serif and Mono** (OFL-1.1) are bundled for OpenSCAD's default text.
- **The editor:** *Edit as Code* and *Open*, with no Code tab. It's built in forge-ios first, and moves to ForgeUI after the UI overhaul's freeze.
- **Order:**
  - SCAD runs under the generators manager as a second track in ViewportKit.
  - It comes after G2 (Text) and G3, and ahead of G5, which is paused; which G5 generators still need Rust is decided afterwards.
  - The overhaul's Phase 2 Create work is built last, with G3 and SCAD's S3.
- **`csg-program`:** format 2 is frozen and compiles into the shared tree; its future is decided after the AI phase's evals.
- **An on-device SCAD model** stays research.
- **`marble-run.scad`** (ScadBox's file, with no license) stays out of git.

**Alternatives:**
- **SCAD compiled into a grown-up `csg-program`:** the same evaluator, plus a JSON round trip.
- **BelfrySCAD's C++ evaluator:** C++ breaks the pure-Rust core.
- **OpenSCAD itself:** GPL, and it needs desktop OpenGL.
- **OpenSCAD on the hub only:** against D-24.

**Consequences:**
- **D-61:**
  - SCAD generators are a second kind.
  - "Nothing downloaded or executed" covers shipped generators only.
  - The settings standard gains SCAD's extensions, plus `x-fit` and `x-measure`.
  - `csg-program` compiles into the shared tree.
- **D-55:** ViewportKit also runs the OpenSCAD language. The rename stays pending: Alex questions "Kit" for a cross-platform library and leans toward "thing" or "forge" names.
- **To follow with their owners:**
  - D-38's and D-51's wording;
  - the generators plan;
  - the Make It proposal;
  - forge-ios `docs/features/ai.md`;
  - the overhaul's Phase 2 order.
