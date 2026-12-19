# D-55 · Repo lines and Rust across the family

**Status:** Decided (Alex, 2026-12-11); ViewportKit's job widened (Alex, 2026-12-18); it runs the OpenSCAD language too (Alex, 2026-12-19, D-69) · **Updated:** 2026-12-19 · [h3ckman/forge#32](https://github.com/h3ckman/forge/issues/32) · Plan: [repo-lines-and-rust](../plans/repo-lines-and-rust.md)

**Decision:**
1. **One line between the libraries.**
   - **SlicerKit makes G-code:** the engine-neutral API, the engines (Orca, Prusa, and our native Rust engine) and GCodeKit (parsing, checks, estimates).
   - **ViewportKit reads, makes, fixes and shows 3D for fabrication** (widened 2026-12-18, D-61): file readers, the geometry core (Manifold in pure Rust, 2D, text, height maps, mesh repair) and the generators as their own crates and Swift product (`ViewportKitGeometry`), model drawing, the camera and gestures, and the **wgpu G-code renderer**. The crates share one mesh type and one Rust build. Its products stay separate, so a viewer-only user links no geometry code. The renderer moves from SlicerKit `gpu/` to ViewportKit. It takes a documented move buffer (ViewportKit spec) that GCodeKit produces, so ViewportKit never depends on SlicerKit. SlicerKit's G-code view combines the two. The name stays for now; a rename is possible later (Alex's call, before the library is announced anywhere).
2. **Rust stays beside the code that wraps it,** in the repo whose job it is. There's no separate Rust repo, and none in forge. Each repo has one Rust workspace set up the same way: toolchain pin, UniFFI version, fuzzing, `NOTICE.md`, and binary releases (XCFramework, AAR, wasm). One guide in forge, `docs/guides/rust.md`, describes that setup.
3. **One Rust library in the app.** Each package keeps publishing its own binary, so ViewportKit and SlicerKit work on their own. forge-ios builds a single combined Rust static library from the packages' crates, so the app carries one Rust runtime and no duplicate symbols. Mozilla's application-services does the same and calls it a "megazord". Its licence follows the app (AGPL), which may include the AGPL-or-commercial native engine.
4. **A component map** in forge, `docs/components.md`: every piece, its repo, its language, its licence, what it runs on, and who uses it.

**Licences don't change.**
- The native engine is clean-room code, AGPL-3.0 or commercial by choice (D-32). No library outsiders use bundles it with MPL code.
- The renderer and the readers stay MPL-2.0.

**Why:** Alex found the pieces getting scattered.
- SlicerKit's scope already says viewing belongs in ViewportKit, but the G-code renderer sat in SlicerKit.
- Two Rust setups drift apart.
- Several Rust static libraries in one app duplicate the runtime, costing app size, and can clash at link time. A spike in step 1 checks the clash with our own libraries before step 4.
- Moving the renderer is cheap now, because it's behind a flag (Metal is the default, SK-31).

**Not taken:**
- A Rust repo: it would split each feature's Swift and Kotlin API from its core, so every change becomes two PRs and two releases.
- Rust in forge: forge holds the plan, docs, Pi setup and hub, not app libraries.
- One combined library for outside users: it would put AGPL engine code into MPL ViewportKit.

**Update (2026-12-19): ViewportKit also runs the OpenSCAD language** ([D-69](D-69-our-own-scad-engine.md); plan [scad-engine](../plans/scad-engine.md)).
- **The crates,** beside the geometry core: `viewportkit-csg`, `viewportkit-scad-syntax`, `viewportkit-scad` and `viewportkit-scad-ffi`.
- **The Swift product:** `ViewportKitSCAD`, still in the one XCFramework.
- **The work:** a second track under the generators manager.
- **The rename is pending.** Alex questions "Kit" for a cross-platform library and leans toward "thing" or "forge" names. The plan's §7 records the candidates checked so far. Nothing is renamed yet, and a rename still comes before the library is announced anywhere.
