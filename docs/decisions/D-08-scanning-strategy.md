# D-08 · Scanning strategy

**Status:** Proposed · **Updated:** 2026-12-10

LiDAR alone is too coarse (256×192 depth from ~576 laser points); Object Capture fuses photos (detail) with the LiDAR point cloud (scale, low-texture help). On-device reconstruction is `.reduced` only; the Mac reconstructs `.raw`/`.full` for detailed parts. Turntable + Mac `.raw` for minis; a structured-light scanner if that isn't enough. Details: `scanning.md`.

**Update (2026-12-10):** capture starts from the Create tab's live camera, and scanning is one of several sources fused into one model with per-dimension confidence (D-45).
