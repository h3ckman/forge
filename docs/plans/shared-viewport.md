# Plan: one shared 3D viewport for every 3D view ([h3ckman/SlicerKit#36](https://github.com/h3ckman/SlicerKit/issues/36))

**Status:** in progress (started 2026-12-11) · **Updated:** 2026-12-11

**Goal:** every 3D view in Forge (the Workspace plate, the G-code preview, Quick Look previews, the AR view, later risk heatmaps and print simulation) uses one viewport: one camera, one set of gestures, one home view, one place for overlays. Only the drawing differs (RealityKit for models, Metal for G-code). So the views feel identical, the view carries over between Prepare and Preview, and fixes land once. Decision: D-52.

## Where we are
Two copies of the same idea: forge-ios `ModelViewer` (`OrbitCamera`, `CanvasInput` with the gesture rules) and SlicerKit `GCodeKitUI` (`Camera`, the gestures in `CanvasView`), with the numbers copied by hand. The renderers are rightly different: models are a few large meshes that need lighting, picking, editing and AR (RealityKit gives those); G-code is millions of tiny moves that a custom Metal shader expands from 28 bytes each (RealityKit needed about 472, benchmarked in SlicerKit SK-31).

## Shape
- **ViewportKit**, its own MPL-2.0 package and repo (`h3ckman/ViewportKit`, D-52 update), standalone with common formats; SlicerKit's `GCodeKitUI` and forge-ios depend on it. Its plan: ViewportKit `docs/plans/first-version.md`. SwiftUI with UIKit and AppKit underneath; no RealityKit or Metal dependency.
  - `ViewportCamera`: today's `OrbitCamera` (Z-up, yaw 0 from the front, 40° field of view, home view fitted to the visible area with a 10 % margin, orbit, pan and zoom rates), plus a shared, saveable camera state.
  - `ViewportInput`: one gesture layer with today's canvas rules (one finger orbits or drags what it started on, two fingers pan and pinch zooms, two- and three-finger taps undo and redo, double-tap resets, Pencil grabs while fingers orbit, pointer, trackpad and keyboard on iPad and Mac). The renderer answers one question, "what is under this point?" (a handle, an object, or nothing), through a small hit-testing protocol; the viewport decides orbit vs drag.
  - `ViewportRenderer`: the protocol a renderer implements (draw with this camera, hit-test, report bounds). Two implementations: `GCodeKitUI`'s Metal renderer (SlicerKit) and the RealityKit model renderer (forge-ios `ModelViewer`).
  - Overlays: a SwiftUI layer for labels, the scale bar, the axis gizmo and the app guides spotlight, positioned by the camera.
- **Evaluate Apple's pieces first:** RealityKit's entity-targeted gestures and camera controls where they can carry part of the input without breaking the rules above (Z-up, the shared home view, Pencil plus fingers, the same behaviour on the Metal view). Use them where they fit; document where they don't.

## Steps, in order
| # | Step | Issue | State |
|---|---|---|---|
| 1 | ViewportKit's first version (its own repo and plan) with camera, input, renderer protocol and tests (the gesture precedence tests move here from ModelViewer) | SlicerKit#36 | in progress |
| 2 | `GCodeKitUI` adopts it (its `Camera` and gestures removed); previews, benchmarks unchanged or better | SlicerKit#36 | not started |
| 3 | ViewportKit 0.1.0 and a SlicerKit release depending on it (Alex approves both) | SlicerKit#36 | not started |
| 4 | forge-ios: `ModelViewer`'s canvas adopts it (`OrbitCamera` and `CanvasInput` removed); Prepare and Preview share one camera state; Quick Look and AR views use it | forge-ios (issue at step 4) | not started |
| 5 | Later: a ghost of the model inside the G-code preview (one view, both renderers or simple mesh drawing in the Metal renderer), decided by a spike | — | not started |

## How we'll know it's done
- One camera type and one gesture layer in the codebase; `grep` finds no second copy.
- Switching Prepare ⇄ Preview keeps the view; the same gestures do the same thing in every 3D view.
- Gesture and camera tests live once, in `Viewport`, and pass on Linux where they don't need UIKit.
- G-code preview benchmarks are no worse (SlicerKit `docs/benchmarks.md`).
