# D-09 · Model creation

**Status:** Proposed (rev 6, 2026-12-09) · **Updated:** 2026-12-22 (photo to 3D's backend)

On device first, so creating a model is as private as slicing it (D-24):
1. **Templates + parameters on device:** a library of parametric templates (box with lid, bracket, hook, spacer, clip, knob, sign letter, holder…) built by an on-device geometry kernel (Manifold, Apache-2.0, the fast backend OpenSCAD uses). Apple's on-device model (Foundation Models, guided generation) picks a template and fills its parameters from the description; sliders rebuild instantly. No network.
2. **Opt-in for free-form requests:** Apple's Private Cloud Compute model (iOS 27, privacy-preserving; apply for access) or the existing loop, Claude → OpenSCAD → render → validate → critique (≤3 rounds), on the hub. Results come back as new iterations; slicing still happens on the device.
3. **Spike: OrcaSlicer 2.5's Design-tab kernel** (sketch-first parametric CAD on OCCT + SolveSpace, recipe stored in the 3MF) through SlicerKit, so parts designed in Forge stay editable in desktop Orca and the reverse.
Details: `design-pipeline.md`.

**Update (2026-12-10):** model creation is fused with capture: text, photos, LiDAR, measurements and AI combine, each dimension showing its source (D-45). Cloud AI stays opt-in, behind its own seam (D-38).

**Update (2026-12-22, Alex): photo to 3D's backend** ([h3ckman/forge#336](https://github.com/h3ckman/forge/issues/336); plan: [`photo-to-3d.md`](../plans/photo-to-3d.md)).
- **TripoSR first, through our own pipeline:** we convert its official MIT weights ourselves, in a repeatable pipeline in the private `forge-private` repo (`models/`) pinned to Alex's fork [h3ckman/TripoSR](https://github.com/h3ckman/TripoSR); no community upload ships.
- **The seam is split:** the app cuts the object out (Apple's Vision foreground mask) and runs the image reader and transformer, which make a triplane; Sampo3D, in Rust on every platform, runs the decoder as a wgpu compute shader (with a CPU reference), extracts the surface, repairs it, scales it and flattens the base. The triplane is saved with the part as its input; Sampo3D also accepts a ready density or SDF grid for backends whose decoder is too big for a shader.
- **The runtime route is chosen by the measured trial:** each platform's own runtime (Core ML on iOS) or everything in Sampo3D on wgpu, measured on an 8 GB iPhone and an M-series iPad ([h3ckman/forge-ios#409](https://github.com/h3ckman/forge-ios/issues/409)); this decision records the winner.
- **TripoSG next,** on M-series iPads, through the same process and its own trial ([h3ckman/forge-ios#410](https://github.com/h3ckman/forge-ios/issues/410)).
