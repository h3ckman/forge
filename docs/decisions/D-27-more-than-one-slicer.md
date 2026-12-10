# D-27 · More than one slicer

**Status:** Proposed (Alex's direction, 2026-12-09) · **Updated:** 2026-12-09

Since we compile OrcaSlicer's core anyway, PrusaSlicer's is a second engine, not a second project: both are libslic3r descendants, and an earlier iOS port ran each of them on a phone. SlicerKit treats engines like drivers (its `docs/engines.md`): one API, each slicer a package. Forge links both, lets the person choose per plate (Settings default, inspector row), carries the common settings across when switching and shows what didn't carry, labels every result with its slicer, and on iPad can compare the same plate in both side by side. Order: OrcaSlicer through G1; PrusaSlicer at SlicerKit M2 (G2). Performance: same order of magnitude expected (same pipeline and threading); measured per engine on the floor device before claims are made.
