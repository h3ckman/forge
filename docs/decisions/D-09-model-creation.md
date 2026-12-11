# D-09 · Model creation

**Status:** Proposed (rev 6, 2026-12-09) · **Updated:** 2026-12-10

On device first, so creating a model is as private as slicing it (D-24):
1. **Templates + parameters on device:** a library of parametric templates (box with lid, bracket, hook, spacer, clip, knob, sign letter, holder…) built by an on-device geometry kernel (Manifold, Apache-2.0, the fast backend OpenSCAD uses). Apple's on-device model (Foundation Models, guided generation) picks a template and fills its parameters from the description; sliders rebuild instantly. No network.
2. **Opt-in for free-form requests:** Apple's Private Cloud Compute model (iOS 27, privacy-preserving; apply for access) or the existing loop, Claude → OpenSCAD → render → validate → critique (≤3 rounds), on the hub. Results come back as new iterations; slicing still happens on the device.
3. **Spike: OrcaSlicer 2.5's Design-tab kernel** (sketch-first parametric CAD on OCCT + SolveSpace, recipe stored in the 3MF) through SlicerKit, so parts designed in Forge stay editable in desktop Orca and the reverse.
Details: `design-pipeline.md`.

**Update (2026-12-10):** model creation is fused with capture: text, photos, LiDAR, measurements and AI combine, each dimension showing its source (D-45). Cloud AI stays opt-in and is the natural subscription (D-38).
