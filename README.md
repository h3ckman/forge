<p align="center"><img src="design/brand/icon/export/github/icon-512.png" alt="Thingforge app icon: a steel anvil with a spark" width="128"></p>

# Thingforge, built on Forge

**[Thingforge](https://thingforge.app)** ("Thingforge: Make It Real") is a native 3D-printing studio for iPhone and iPad. Find a model, or scan or describe one; slice it on the device; print it on your own printer at home or away (Klipper, OctoPrint, PrusaLink and more, or export for any printer); and keep a record of every version. **Forge** is the project behind it: these repos, their Swift packages and targets keep that name ([D-58](docs/decisions/D-58-thingforge-name.md)).

> **Status (2026-12-10): the printer runs Klipper ([`infra/pi`](infra/pi/README.md)); the app controls it and reads your project folders; OrcaSlicer 2.5.3 slices on the iPhone Simulator through SlicerKit. First releases next.** Built first for one Creality Ender 3 Pro running Klipper. New here? [`docs/summary.md`](docs/summary.md) is the whole project in one page.

**Repos:** this one holds the plan for every repo, the Raspberry Pi setup, and later the optional hub. The iPhone and iPad app is [forge-ios](https://github.com/h3ckman/forge-ios); the Android app, planned after 1.0, is [forge-android](https://github.com/h3ckman/forge-android); slicing is [SlicerKit](https://github.com/h3ckman/SlicerKit) (D-35), whose OrcaSlicer engine is built from our fork [h3ckman/OrcaCore](https://github.com/h3ckman/OrcaCore) (`core/<version>` branches, one release per OrcaSlicer version with a core per platform); every 3D view is built on [ViewportKit](https://github.com/h3ckman/ViewportKit) (D-52).

## The big picture, kept focused
The long-term goal is an all-in-one studio that also comes to Android and the web, with its own slicing library ([SlicerKit](https://github.com/h3ckman/SlicerKit)) that other apps can use. That's a lot, so the work is cut into gates, and each phase ships something used daily:

| Step | You get |
|---|---|
| Phase 0 | Klipper on the printer, set up from a Mac in three steps: no more SD cards, phone notifications today |
| Phase 1 | The app controls the printer through connectors (Moonraker, then OctoPrint and export), browses your projects folder, and saves models from links (Discover v1) |
| **Gate G1** | SlicerKit 0.1.0 published, with the OrcaSlicer engine: the developer launch (D-43) |
| Phase 2b → **Beta** | Slice on the phone and print, with provenance: a public TestFlight beta under the app's real name |
| **Store** | A free App Store release (D-38) |
| Right after G1 | The engines for Android and the web (D-40); our own engine (MPL-2.0, D-32), which becomes the store build's engine once its prints are good |
| Phases 2c–5 | A second slicer (PrusaSlicer), more printer connectors, Lock Screen progress, scanning, model creation; Discover's Featured and Originals with print estimates |
| After 1.0 | The Android and web apps |

Anything off this path waits.

**Use as much or as little as you want.** Every piece works on its own: only the model catalogue, only scanning, only slicing, only printer control, or any mix. Set up the printer with our scripts, another installer, or by hand. Use SlicerKit in your own app. Nothing requires the rest (D-36). On device and private by default: nothing leaves the phone unless you send it to your printer or turn on a helper.

## How it fits together
```mermaid
flowchart LR
  APP["Thingforge app<br/>iPhone + iPad"] -->|"slices with"| SK["SlicerKit<br/>(separate repo)"]
  APP -->|"printer connectors"| PRN["Your printer<br/>Moonraker, OctoPrint, PrusaLink…, or export"]
  PI["Raspberry Pi with Klipper<br/>(optional upgrade, infra/pi)"] -.-> PRN
  APP <-->|"projects"| ICL["iCloud Drive<br/>3d Printing folder"]
  HUB["forge-hub on the Pi<br/>(optional)"] -.->|"notifications"| APP
  MAC["Mac helper<br/>(optional)"] -.->|"detailed scans"| ICL
```

## Where to go next
- **The whole project in one page** (to share): [`docs/summary.md`](docs/summary.md); explaining it to different people: [`docs/pitch.md`](docs/pitch.md)
- **The plan in 5 minutes:** [`docs/overview.md`](docs/overview.md)
- **What's decided and what's open:** [`docs/decisions/`](docs/decisions/README.md)
- **What's next:** [`docs/roadmap.md`](docs/roadmap.md)
- **Set up the printer's Raspberry Pi:** [`infra/pi`](infra/pi/README.md)
- **Starting work with Claude Code:** [`docs/guides/working-with-claude.md`](docs/guides/working-with-claude.md), then type `/kickoff`
- **The app:** [forge-ios](https://github.com/h3ckman/forge-ios) (`docs/app-structure.md`, `docs/ios-app.md`), and [`docs/ui-design.md`](docs/ui-design.md) for layouts shared by every app
- **Every doc and how they're kept short:** [`docs/README.md`](docs/README.md)

## Licenses
| What | License |
|---|---|
| Code here (Pi setup, tools) | [MPL-2.0](LICENSE) |
| `infra/pi/klipper/printer.cfg` (derived from Klipper's config) | [GPL-3.0](infra/pi/klipper/GPL-3.0.txt) |
| Docs (`docs/`) | [CC BY 4.0](docs/LICENSE) |
| Design data and AI instruction sets (`design/`, `ai/`) | [CC BY 4.0](docs/LICENSE) |
| The apps ([forge-ios](https://github.com/h3ckman/forge-ios), [forge-android](https://github.com/h3ckman/forge-android)) | AGPL-3.0 (they link slicer engines built on libslic3r) |
| [SlicerKit](https://github.com/h3ckman/SlicerKit) | MPL-2.0 core; AGPL-3.0 engines |

The Thingforge and Forge names and the Thingforge icon aren't licensed ([`design/brand/NOTICE.md`](design/brand/NOTICE.md)). The full picture and the reasons: [D-23](docs/decisions/D-23-license-boundaries.md). The store path (a free store build with OrcaSlicer now, our own engine later): [D-38](docs/decisions/D-38-a-commercial-path-for-the-apps.md).

**Contributing:** this repo and SlicerKit take a DCO sign-off ([`CONTRIBUTING.md`](CONTRIBUTING.md)); the apps and our own engine take the Forge CLA ([`CLA.md`](CLA.md), a draft until a lawyer has read it).
