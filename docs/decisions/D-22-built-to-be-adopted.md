# D-22 · Built to be adopted

**Status:** Proposed (2026-12-09, Alex's direction) · **Updated:** 2026-12-09

SlicerKit and Forge are separate efforts with one vision, both shaped so others could take them in:
- **Each engine package mirrors its upstream's conventions** (agent docs, C++ style and clang tooling, Catch2 tests, CMake/`deps` layout, CI job shape, one-topic patches with upstream status): SlicerKitOrca follows OrcaSlicer, SlicerKitPrusa follows PrusaSlicer, so pieces can become upstream PRs and an engine package could move under its upstream's organization without a rewrite. **SlicerKit's core** is engine-neutral and follows Apple's Kit conventions on the Swift side, so any slicer can plug in (rev 7). Details: SlicerKit's `docs/upstream.md` and `docs/engines.md`.
- **Forge uses SlicerKit like any third-party app**, which keeps SlicerKit's API general.
- **Reality check:** OrcaSlicer is volunteer-run (SoftFever and contributors; no company named), desktop-only, and reportedly closed mobile-app requests. The pitch is "nothing for you to maintain", and "keep it independent" is a fine outcome. AGPL code from many contributors can't be sold or relicensed by anyone; what could change hands is maintainership, names, and our own code.
- **Outreach:** after SlicerKit 0.1.0 with golden parity, and with Alex's OK: small upstream fixes first, then a GitHub Discussion offering the iOS build bits, the engine ABI, and the engine package. PrusaSlicer (developed by Prusa Research) gets the same approach after SlicerKit 0.2.0 with SlicerKitPrusa.
