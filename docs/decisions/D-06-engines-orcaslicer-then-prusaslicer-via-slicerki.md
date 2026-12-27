# D-06 · Engines = OrcaSlicer, then PrusaSlicer, via SlicerKit

**Status:** Proposed (updated rev 7, 2026-12-09) · **Updated:** 2026-12-26

- **On device:** Forge calls **SlicerKit** (D-21) with the **SlicerKitOrca** engine package, which embeds OrcaSlicer's libslic3r. Its first local build uses **2.4.2** (a recipe known to work, to prove the toolchain); **SlicerKit 0.1.0 ships on the latest stable 2.5.x** (2.5.3 today). The Orca engine loads Orca-format JSON profiles; Forge ships Orca's Creality Ender-3 Pro machine profile plus Alex's Cura settings mapped once into Orca process/filament profiles in `profiles/`.
- **On the hub:** Orca CLI 2.5.x (official aarch64 builds start at 2.5) for design-loop estimates and mesh checks; recipe, exit codes, and gotchas in `guides/orca-cli.md`. Final G-code always comes from the device. Phone, hub, and golden tests share one version.
- **Upgrades:** The Orca engine's CI notices each new stable Orca release and builds an engine release (SlicerKit's `docs/ci.md`); Alex publishes it after the golden tests pass. Forge then moves to that version, and the hub's Orca CLI follows.
- **PrusaSlicer second (D-27):** SlicerKitPrusa, built from PrusaSlicer's own `master` at a tagged version, 3.0.0-beta1 today (Alex, 2026-12-26), after G1 ([plan](../plans/prusacore.md)). If the hub ever estimates for a Prusa-sliced plate, it uses the PrusaSlicer CLI of the same version; otherwise the hub stays Orca-only.
- **Not CuraEngine** for now (its CLI ignores Cura's Python setting formulas); SlicerKit's engine model leaves the door open.
