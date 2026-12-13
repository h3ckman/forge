# Thingforge in one page

**Thingforge**: "Thingforge: Make It Real", [thingforge.app](https://thingforge.app) ([D-58](decisions/D-58-thingforge-name.md)).

_The whole project for someone new to it: what it is, what it solves, how the pieces fit and why they're split this way, where it stands, who does what. Kept current; the detail lives in [`overview.md`](overview.md), [`roadmap.md`](roadmap.md) and the decisions. Explaining it to someone, with a deck and a two-page summary: [`pitch/`](pitch/README.md)._

## The goal
An all-in-one 3D-printing app for iPhone and iPad: get a model (import it, scan it, or describe it), **slice it on the phone**, send it to your own printer, and watch it print. No desktop slicer, no cloud, nothing leaves the device unless you send it to your printer. Android and the web come after 1.0, each a native app of its own in the same family.

## What it has to be
- **On the device and private:** slicing, scanning and design run on the phone; no account, no cloud, nothing uploaded unless you send it to your printer (D-24).
- **Native and fast:** a real app per platform (SwiftUI on iPhone and iPad, Kotlin on Android, the web as its own app), with the desktop engines' speed and output, not a web view or a remote server (D-29).
- **Local and yours, any printer:** your printer on your network through connectors (Moonraker on stock Klipper printers or a Pi, OctoPrint, PrusaLink, more to come; export to Files or an SD card for everything else, D-39), your project folders, every version of a print recorded with what it was sliced for (D-12).
- **Use as much or as little as you want:** every piece works alone, the libraries included (D-36).

## What it solves
- **For people who print:** today it's a desktop slicer, an SD card or a vendor cloud, and separate apps for control, models and notes. Thingforge is one private app from idea to print, on the device in your pocket.
- **For developers:** there's no embeddable slicing library for phones. SlicerKit is one, engine-neutral and open; OrcaCore publishes OrcaSlicer's engine prebuilt per platform, so nobody has to fight its build again.
- **For OrcaSlicer:** its engine reaches platforms its desktop app doesn't, through changes small enough to take upstream.

Slicing on a phone alone is no longer unique (hobby iOS ports appeared in 2026, each rebuilding the engine its own way). The gaps are the shared engine layer nobody publishes, and one private, vendor-neutral app from idea to print with its history ([`research/market-gaps.md`](research/market-gaps.md)).

## Why it's hard
Slicing (turning a 3D model into the G-code a printer runs) is done by large C++ desktop engines such as OrcaSlicer and PrusaSlicer. They aren't built for phones, so real slicing on iOS is rare. The core bet is a desktop-grade engine running on the phone behind a clean Swift API.

## The pieces, in layers
Each layer uses only the **published output** of the layer below it.

```mermaid
flowchart TB
  F["OrcaSlicer fork (h3ckman/OrcaCore)<br/>Orca's own build + a core-only build per platform"] -->|"publishes the Orca core, an archive per platform (CI release)"| S
  S["SlicerKit (h3ckman/SlicerKit)<br/>engine-neutral Swift API + engine packages"] -->|"publishes versioned releases"| A
  A["Thingforge app (h3ckman/forge-ios)<br/>iPhone + iPad"] -->|"printer connectors: Moonraker, OctoPrint, PrusaLink…, or export"| P["Your printer<br/>(Klipper on a Pi for Alex's Ender)"]
```

1. **The OrcaSlicer fork** (`h3ckman/OrcaCore`, branch `core/<Orca version>`): OrcaSlicer's own build plus a **core-only build** (the slicing library, no desktop app) for each platform, one change per commit, written so OrcaSlicer itself could accept it. One source, one recipe, one release per Orca version with an archive per platform: iOS today, with macOS, Android and the web to follow. Each archive is the **Orca core** (libslic3r, the slicing library, with everything it needs and its licences).
2. **SlicerKit** (`h3ckman/SlicerKit`): a Swift library with one engine-neutral API for slicing on Apple devices. It wraps the Orca core and a small C++ adapter (the "shim") in one framework behind a stable C interface (`sk_engine.h`). The interface and the shim are the same on every platform (only the packaging differs), and engines are swappable: OrcaSlicer now, PrusaSlicer later, our own engine alongside (D-32). It also contains **GCodeKit**, for reading and previewing G-code. The core is MPL-2.0 (anyone can build on it); the engine packages are AGPL-3.0, like the slicers they wrap. CI publishes versioned releases.
3. **Thingforge** (`h3ckman/forge-ios`, with the plan in `h3ckman/forge`): the app. It depends only on published SlicerKit versions and never touches CMake, C++ or Orca. It talks to printers through connectors (Moonraker today, OctoPrint and PrusaLink next, export for any printer; a Klipper Pi is an upgrade, not a requirement, D-39), works with your existing project folders, and will slice on the device.

## Why it's split this way
| Split | Why |
|---|---|
| **OrcaCore is a fork, not a copy** | Orca's own build gains a core-only mode per platform; each Orca release rebases cleanly, and the changes can go upstream. The desktop app's source stays, unbuilt |
| **SlicerKit is its own open-source library** | Other developers can slice in their apps; MPL-2.0 core so anyone can use it, AGPL engine packages because the slicers are AGPL. Never sold (D-38) |
| **Engines plug in behind one C interface** | The app never depends on an engine's internals: OrcaSlicer now, PrusaSlicer next, our own engine (AGPL-3.0 or commercial, written from scratch in Rust, D-32), the default for everyday plates as soon as it handles them, with Orca as the fallback, without rewriting the app. The interface and adapter are the same on every platform |
| **Each app is native, per platform** (`forge-ios`, `forge-android`, web later) | Each is a first-class product on its platform, sharing engines, file formats, design tokens and flows rather than UI code (D-29) |
| **Each layer uses only released versions of the one below** | The app never touches CMake or C++; every layer is tested and released on its own |
| **Licences are kept apart on purpose** | The AGPL engines can't be charged for as such; keeping them in their own packages keeps a paid app or subscription possible later through the routes in D-38, while the libraries stay open for everyone (D-23). The apps and our own engine take outside contributions under the CLA ([`CLA.md`](../CLA.md)), so the project can also offer them under other terms; the libraries use the DCO |

## Where it stands (2026-12-12)
- **Printer:** an Ender 3 Pro running Klipper on a Raspberry Pi 5, set up from a Mac by the scripts in [`infra/pi`](../infra/pi/README.md).
- **Releases:** SlicerKit 0.1.0, with its OrcaSlicer engine, was published on 2026-12-11, passing gate G1 (the developer launch, D-43); SlicerKit 0.2.0 followed on 2026-12-12, passing OrcaSlicer's error detail to apps. OrcaCore publishes the Orca core (`core-v2.5.3-r2`), and ViewportKit 0.2.0 draws the app's 3D views.
- **App:** builds on those releases. A plate slices on the device with OrcaSlicer 2.5.3 (SlicerKit's golden tests match the desktop app's G-code), previews its G-code, and sends through a printer connector or exports, with a slice record. The Printer tab works against the real printer; the first print started from the app is still ahead. Discover has Featured, Thingforge's own Originals, and sign-in to MyMiniFactory and Thingiverse, tested live (D-59). The navigation rework (five tabs: Discover · Create · Library · Printer · Search, D-33) is landing in forge-ios.
- **Our own engine:** its first milestone, N0, landed on 2026-12-10 (walls-only and spiral-vase slices in Rust, D-32).
- **Next:** the TestFlight pipeline is ready and the Apple Developer Program enrolment is done, so the public TestFlight beta (D-43) is next, then a free App Store release as Thingforge (D-58); PrusaSlicer as the second slicer (G2) runs alongside.

## Who does what
- **Alex** (owner) sets the direction and makes the calls: what the app is and what ships, the architecture's layering, licensing (open source now, a paid app possible later, D-38), what gets published, and what goes upstream to OrcaSlicer. He also owns the printer and validates with real prints, which slicing quality ultimately depends on and which can't be automated.
- Much of the code is written with Claude Code under that direction, tracked in GitHub issues and the Forge Project ([`guides/github.md`](guides/github.md)).

## In one line
Native apps that slice 3D models on the device with a real desktop-grade engine, private and local, plus an open slicing library and a per-platform build of OrcaSlicer's engine that others can use too.
