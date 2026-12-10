# Forge in one page

_The whole project for someone new to it: what it is, how the pieces fit, where it stands, who does what. Kept current; the detail lives in [`overview.md`](overview.md), [`roadmap.md`](roadmap.md) and the decisions._

## The goal
An all-in-one 3D-printing app for iPhone and iPad: get a model (import it, scan it, or describe it), **slice it on the phone**, send it to your own printer, and watch it print. No desktop slicer, no cloud, nothing leaves the device unless you send it to your printer. Android and the web come after 1.0.

## Why it's hard
Slicing (turning a 3D model into the G-code a printer runs) is done by large C++ desktop engines such as OrcaSlicer and PrusaSlicer. They aren't built for phones, so real slicing on iOS is rare. The core bet is a desktop-grade engine running on the phone behind a clean Swift API.

## The pieces, in layers
Each layer uses only the **published output** of the layer below it.

```mermaid
flowchart TB
  F["OrcaSlicer fork (h3ckman/OrcaSlicer)<br/>Orca's own build + a core-only build per platform"] -->|"publishes the Orca core, an archive per platform (CI release)"| S
  S["SlicerKit (h3ckman/SlicerKit)<br/>engine-neutral Swift API + engine packages"] -->|"publishes versioned releases"| A
  A["Forge app (h3ckman/forge-ios)<br/>iPhone + iPad"] -->|"Moonraker API"| P["Klipper on a Raspberry Pi<br/>the printer"]
```

1. **The OrcaSlicer fork** (`h3ckman/OrcaSlicer`, branch `core/<Orca version>`): OrcaSlicer's own build plus a **core-only build** (the slicing library, no desktop app) for each platform, one change per commit, written so OrcaSlicer itself could accept it. One source, one recipe, one release per Orca version with an archive per platform: iOS today, with macOS, Android and the web to follow. Each archive is the **Orca core** (libslic3r, the slicing library, with everything it needs and its licences).
2. **SlicerKit** (`h3ckman/SlicerKit`): a Swift library with one engine-neutral API for slicing on Apple devices. It wraps the Orca core and a small C++ adapter (the "shim") in one framework behind a stable C interface (`sk_engine.h`). The interface and the shim are the same on every platform (only the packaging differs), and engines are swappable: OrcaSlicer now, PrusaSlicer later, perhaps our own engine one day. It also contains **GCodeKit**, for reading and previewing G-code. The core is MPL-2.0 (anyone can build on it); the engine packages are AGPL-3.0, like the slicers they wrap. CI publishes versioned releases.
3. **Forge** (`h3ckman/forge-ios`, with the plan in `h3ckman/forge`): the app. It depends only on published SlicerKit versions and never touches CMake, C++ or Orca. It talks to the printer (Klipper and Moonraker on a Raspberry Pi), works with your existing project folders, and will slice on the device.

Why the layers: the app never depends on an engine's internals, so a better engine slots in without rewriting it; each layer can be released, tested, and reused on its own (D-36); and the iOS build work can go back upstream to OrcaSlicer.

## Where it stands (2026-12-10)
- **Printer:** an Ender 3 Pro running Klipper on a Raspberry Pi 5, set up from a Mac by the scripts in [`infra/pi`](../infra/pi/README.md).
- **App:** the Printer tab (live status and controls, tried on the real printer) and the Projects tab (reads your own model folders without changing them) work.
- **Engine:** OrcaSlicer 2.5.3 builds for iOS from the fork and slices through SlicerKit's Swift API on the iPhone Simulator: a 20 mm cube in about 0.04 s, all tests passing. The engine adds about 26 MB to a download.
- **Releases:** the CI pipelines run end to end; the first Orca core release, SlicerKit version, and the app's switch to published versions are pending.
- **Next:** the slicing screen in the app, a test on a real iPhone (speed and memory), and the first published versions (gate G1).

## Who does what
- **Alex** (owner) sets the direction and makes the calls: what the app is and what ships, the architecture's layering, licensing (open source now, a paid app possible later, D-38), what gets published, and what goes upstream to OrcaSlicer. He also owns the printer and validates with real prints, which slicing quality ultimately depends on and which can't be automated.
- Much of the code is written with Claude Code under that direction, tracked in GitHub issues and the Forge Project ([`guides/github.md`](guides/github.md)).

## In one line
An iPhone and iPad app that slices 3D models on the device with a real desktop-grade engine, plus a reusable Swift library and an iOS build of OrcaSlicer that others can use too.
