# D-36 · Use as much or as little as you want

**Status:** Decided (Alex, 2026-12-09) · **Updated:** 2026-12-09

A core principle for every Forge repo and app, and a test for every design: **each piece is useful alone and in any combination, and none requires the others.**
- **In the apps:** use only Discover, only scanning, only slicing, only printer control, or any mix. No feature needs another one set up first: Discover and the model viewer work with no printer; slicing works with no printer (save or share the G-code); scanning works without slicing; the Printer tab works without a projects folder. First run asks what you want to do and goes straight there; each setup step (printer, folder, profiles, hub) happens the first time a feature needs it, and every one can be skipped.
- **Files in and out are standard:** STL, 3MF, OBJ, G-code, and plain project folders that desktop slicers and Finder can use; nothing locked inside the app.
- **On the printer side:** any Klipper + Moonraker works, however it was installed (Forge's `infra/pi`, KIAUH, MainsailOS, or by hand); the apps never assume Forge's Pi setup. Forge's setup itself is layered: flash a card only, install everything, or run one step (`install.sh klipper`, `moonraker`, `fluidd`, `config`, `mcu-build`); every step also works by hand following `guides/print-server.md`. Helpers (hub, Mac helper, cloud models) are opt-in (D-24).
- **In the code:** packages are usable without Forge: SlicerKit and its engines in any app, GCodeKit, PrinterKit, ProjectFormat, CaptureKit (MIT where possible, D-23); file formats have public schemas (`spec/`).
- **How it's checked:** each feature has tests and a preview with the others absent (no printer configured, no folder chosen, no hub); a review question for every change: "does this make one piece depend on another that the user may not use?"
