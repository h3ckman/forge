# D-45 · Create: camera first, every method fused

**Status:** Proposed (Alex's direction, 2026-12-10); details to settle in the Create UX review · **Updated:** 2026-12-10

**The idea:** the Create tab opens to the **camera**, the thing everyone already knows how to use, with overlays for everything else. A model isn't made by one method. Photos, LiDAR, your own measurements and AI all contribute, and Forge shows where each dimension came from. **Accuracy you can see** is the selling point.

**Camera first**
- A live camera view in the app (AVFoundation with ARKit for depth), not a hand-off to the Camera app, so overlays and capture stay in one place.
- **Overlays:** describe the part (type or speak) with suggestions; tap-to-measure with LiDAR; prompts for the dimensions that matter ("hole diameter?", "wall it mounts to?"), numbers first; tips and indicators (light, coverage, a scale reference detected, enough angles).
- From the same view: walk around the object (Object Capture), turn it on a turntable, take a few photos, or just describe it.

**Fused, not one approach**
| Source | Gives | Weak at |
|---|---|---|
| Photos around the object (photogrammetry) | Shape and detail | Scale, shiny or plain surfaces |
| LiDAR depth | True scale, coarse shape | Fine detail |
| Your measurements (calipers, typed numbers) | The dimensions that must fit | Everything else |
| AI generation (text or image to a template or mesh) | A starting shape from little input | Exact sizes |
| AI gap-filling | Hidden or missing surfaces | Certainty |

Forge combines them into one model, and each critical dimension carries its **source and confidence** ("measured 42.0 mm", "LiDAR ±1 mm", "AI-inferred"). That makes the accuracy visible and honest, which is the differentiator to promote (D-43): no single-method app can show it.

**Privacy and money**
- On-device methods are the default and free (D-24): Object Capture, LiDAR, Apple's on-device model, templates.
- **Cloud AI (generation, gap-filling, larger models) is opt-in, and the most natural subscription** (D-38): it costs us money per use, and its value is obvious.

Builds on D-08 (scanning), D-09 (model creation), `scanning.md`, `design-pipeline.md`. Before building: a UX review of camera-first capture (Polycam, KIRI Engine, Apple's Object Capture sample, Measure) in `research/ux-landscape.md`.
