# D-52 · One shared 3D viewport; renderers differ by what they draw

**Status:** Decided (Alex, 2026-12-11) · **Updated:** 2026-12-19

**Decision:** every 3D view uses one viewport layer (camera, gestures, home view, overlays), a `Viewport` product in SlicerKit (MPL-2.0). Renderers plug into it: RealityKit for models (lighting, picking, editing, AR come with it) and a custom Metal renderer for G-code (millions of moves, 28 bytes each on the GPU). Apple's built-in camera controls and entity gestures are used wherever they can carry part of the work without breaking Z-up, the shared home view, Pencil plus fingers, or identical behaviour on the Metal view.

**Why:** the plate canvas and the G-code preview had grown two cameras and two gesture layers with copied numbers. Seeing a 3D thing should work one way everywhere, carry the view across screens, and be fixed once. The renderers stay separate because STL-like meshes and G-code are different data (SlicerKit SK-31's benchmark).

**Plan:** `docs/plans/shared-viewport.md` (SlicerKit#36).

**Update (2026-12-11): D-56** replaces "RealityKit for models, Metal for G-code" with one wgpu renderer for every 3D view; the shared camera, gestures, home view and overlays stand.

**Update (2026-12-11, Alex): its own repo.** The viewport is **sampo-3d** (named ViewportKit until 2026-12-19; `h3ckman/sampo-3d`, MPL-2.0), not a SlicerKit product: the Workspace's model view uses it immediately and it has nothing to do with G-code. It stands alone (common formats STL, OBJ, 3MF, PLY, USD/USDZ, glTF; a one-line `ModelViewer`), and SlicerKit's G-code preview and every app 3D view plug into it. Android shares a spec with test vectors, not code by default (shared Rust or Kotlin Multiplatform logic stays an option). Plan: sampo-3d `docs/plans/first-version.md`.
