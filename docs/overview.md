# Thingforge: overview

_**Thingforge**: "Thingforge: Make It Real", [thingforge.app](https://thingforge.app) ([D-58](decisions/D-58-thingforge-name.md))._

## Vision
Open one app on the iPhone or iPad and go from "I need a thing" to "it's printing" without juggling tools:

**find a model (Discover), scan a real object (photos + LiDAR), or describe what you need (text, photos, key measurements) → get a printable model → slice it on the device → print at home or remotely → keep a versioned record of every iteration.**

**Positioning (D-24):** an independent, native, all-in-one 3D-printing studio for iPhone and iPad that is reasonably feature-complete on its own: create (scan or design), slice, preview, print, and keep records, **on device and private by default**. Nothing leaves the device unless you send it to your printer or opt in to a helper (the Pi hub for notifications, the Mac for detailed scans, a cloud model for harder design requests).

**Use as much or as little as you want (D-36):** every part stands alone. Use only Discover, only scanning, only slicing, only printer control, or any mix; set up the Pi with Thingforge's scripts, another installer, or by hand; use SlicerKit and the other packages in your own apps. Nothing requires the rest.

## Why: today's workflow
- Slice by hand in Cura on the Mac → copy G-code to a microSD → walk it to the printer → start it.
- Iterate on model designs (OpenSCAD/STL) and Cura profiles in separate Claude sessions; sometimes have Claude slice.
- Keep per-project folders (Documents › Interests › 3d Printing › _project_) with versioned slicing iterations and notes on the hardware each was sliced for. All by hand.

## Goals
1. Kill the SD-card shuffle: print from anywhere, safely.
2. One place for printer status, tunes, and settings, on iPhone and iPad, **for any printer**: connectors for Moonraker (stock Klipper printers or a Pi), OctoPrint, PrusaLink and more, and export for the rest; a Klipper Pi is an upgrade, not a prerequisite (D-39).
3. **Slice on the device**, with the same engine and profiles everywhere, and a **choice of slicer** (OrcaSlicer, then PrusaSlicer) to try and compare (D-27).
4. Scan-to-print and scan-to-fit, with a high-detail path through the Mac.
5. **Create models in the app:** generators and their settings on device, help from Apple's on-device model, and the "Claude + OpenSCAD" loop as an opt-in for free-form requests.
6. Automatic provenance: every iteration records the model, parameters, slicer profile, and hardware snapshot, in folders the Mac can see, in an open format other slicers can read (D-42).
7. **A real iPad studio:** more room means more tools on screen (inspector, side-by-side comparisons, Pencil), designed together with the iPhone layout (`ui-design.md`).
8. **Ready for more platforms:** iOS only for now, built so native Android and web apps later share the engines, file formats, design tokens, and flows: unique per platform, unified as a product (D-29, `platforms.md`). The engines for Android and the web come right after G1 (D-40).
9. **Ship early, on every front (D-43):** developers at G1, a public TestFlight beta, then a free App Store release, under a new name.

## Non-goals for now
- Every printer protocol at once. Connectors arrive in order (D-39): export and Moonraker, then OctoPrint, PrusaLink, and the rest.
- Android or web apps before Thingforge 1.0 (only the habits that keep those ports cheap, D-29).
- Replacing desktop slicers for deep manual tuning.
- Writing our own slicer engine, CAD kernel, or firmware.

## How deep to go: the scope ladder
Each rung is useful on its own; stop at any rung.

| Rung | What you get | Code? |
|---|---|---|
| 1. Unblock | Klipper + Moonraker + Fluidd on the Pi (set up from the Mac by `infra/pi`), Tailscale, desktop slicer upload, Mobileraker (+ Companion) on the phone. No more SD cards; remote monitoring and notifications. | Setup scripts only (an evening) |
| 2. Control app | Native app: status, webcam, tunes, macros, files, upload/print; projects in iCloud Drive; save models from links (Discover v1). | iOS |
| 3. Slice on the phone | SlicerKit (our engine-neutral Swift package) with the OrcaSlicer engine package, published first (G1), slices on device: plate, profiles, slice, G-code preview, print, provenance. PrusaSlicer joins as a second slicer (G2, passed 2026-12-29). Discover's Featured list shows fit and print time for your printer. | iOS + SlicerKit |
| 4. Notifications | forge-hub joins Moonraker as an agent → Lock Screen Live Activities and alerts. | iOS + hub |
| 5. Scan-to-print | Guided capture on the phone; Mac reconstructs detailed parts; repaired, scaled mesh → slice → print. One photo to a rough decorative model on the device (Alex, 2026-12-22). | iOS + Mac helper + hub |
| 6. Describe-to-print | Generators filled in on device (Thingforge's on-device model or Apple's); free-form requests through Claude + OpenSCAD on the hub if you opt in; tweak sliders; slice; print. | iOS (+ hub + LLM, opt-in) |
| 7. Stretch | OpenSCAD on device, failure detection, Siri/Watch, AR fit checks. | Various |

## System at a glance
- **iPhone and iPad app** (`forge-ios`): Discover (a model catalogue), printer control through connectors (D-39), **on-device slicing (SlicerKit, choice of slicer)**, Object Capture, model creation, projects in **iCloud Drive** (or a folder you pick). It uses published SlicerKit versions only.
- **3D viewing:** sampo-3d (`h3ckman/sampo-3d`, MPL-2.0, D-52): one camera and set of touch, Pencil, trackpad and keyboard controls for every 3D view, standalone with common formats; SlicerKit's G-code preview and the apps plug their renderers in.
- **Slicing stack:** our OrcaSlicer fork (`h3ckman/OrcaCore`) builds Orca's core per platform (iOS first) and publishes it; SlicerKit wraps it behind its engine-neutral Swift API and publishes versions; the app depends on those (`summary.md`).
- **Raspberry Pi 5:** Klipper + Moonraker + Fluidd (+ Crowsnest with a camera), installed on first boot by `infra/pi`; optional **forge-hub** in Docker as a Moonraker agent (notifications, macro hooks) plus opt-in heavy jobs (free-form AI design, OpenSCAD, repair of meshes too big for the device, estimates).
- **Mac:** the code lives side by side in `~/Development` (`forge`, `forge-ios`, `forge-android`, `SlicerKit` and `sampo-3d`, public on GitHub under `h3ckman`, D-35); optional reconstruction helper for detailed scans; desktop Orca/Cura on the same iCloud project folders.
- **Cloud, opt-in only:** Apple's Private Cloud Compute model or Claude for harder design requests; APNs for notifications.
- **Tailscale** for access away from home.

Details: `architecture.md` (with `flows.md`, `data-layout.md`, `operations.md`). Scanning strategy: `scanning.md`.

## Glossary
The builders' terms. The words people see in the apps are in [`glossary.md`](glossary.md).

- **Forge** (in code): the repos (forge, forge-ios, forge-android), folders, Swift modules (`ForgeUI`, `ForgeTokens`…) and targets keep the name Forge from before the rename to Thingforge (D-58); it never appears in anything people read.
- **Klipper**: firmware split in two. Motion planning runs on the Pi; a small MCU firmware runs on the printer board. **Moonraker** is its API server. **Fluidd/Mainsail** are web UIs; **Crowsnest** streams webcams.
- **Agent** (Moonraker): an external program that connects to Moonraker, exposes methods to other clients, emits events, and can be called from Klipper macros. forge-hub is one.
- **libslic3r**: the C++ slicing core shared (in forks) by PrusaSlicer, Bambu Studio, and OrcaSlicer. **SlicerKit** is our engine-neutral Swift package; each slicer comes as an **engine package** (SlicerKitOrca, SlicerKitPrusa) that plugs into it, much as database drivers plug into one API. In the app these are just *slicers*.
- **Gate**: a milestone other work waits for. **G1** = SlicerKit 0.1.0 (with its OrcaSlicer engine) published; **G2** = the SlicerKit release that adds SlicerKitPrusa, published (`roadmap.md`).
- **Layout class**: compact, medium, expanded, or large, from the window's width (Android's breakpoints, so every platform shares them, `ui-design.md`).
- **Design tokens**: named design values (colors, spacing, G-code feature colors…) kept in one file format and generated into each platform's code.
- **Profiles**: machine (printer), process (quality), filament.
- **STL / 3MF**: mesh formats slicers read. **USDZ**: Apple's 3D package (Object Capture output; Y-up, meters).
- **Object Capture**: Apple's photogrammetry. `ObjectCaptureSession` captures photos + LiDAR; `PhotogrammetrySession` reconstructs (`.reduced` on iPhone; up to `.raw` on the Mac).
- **OpenSCAD**: code-based CAD. **Customizer** annotations turn variables into UI parameters. **Manifold** is its fast geometry backend (Apache-2.0), also usable on device.
- **Foundation Models**: Apple's framework for its on-device language model (Apple Intelligence devices) and, from iOS 27, a larger **Private Cloud Compute** model with privacy guarantees.
- **Design tab**: OrcaSlicer 2.5's experimental parametric CAD (sketch → constrain → solid), whose recipe is stored in the 3MF.
- **Iteration**: one version of a model within a project (v001, v002…), with its slices and print records.
- **Hardware snapshot**: nozzle, hotend, extruder, firmware, bed, and material at the time of slicing (`hardware.md`).

## Status
As of 2026-12-12: the Pi setup in `infra/pi` runs the printer; SlicerKit 0.1.0 was published on 2026-12-11 (gate G1) and 0.2.0 on 2026-12-12; the app slices on the device with OrcaSlicer 2.5.3 through SlicerKit's releases, previews G-code, and sends or exports with a slice record; the Printer tab works against the real printer; Discover has Featured, Originals, MyMiniFactory and Thingiverse; the five-tab navigation is landing; the TestFlight pipeline is ready for the public beta. One-page version: [`summary.md`](summary.md). What happened when: closed issues and release notes. What's next: [`roadmap.md`](roadmap.md).

## Using these docs with Claude Code
`AGENTS.md` (the one instructions file, which the one-line `CLAUDE.md` imports) sits at the repo root and this folder at `docs/`. Start every session with `/kickoff`: Claude reads the docs, checks them against the machine, and writes its own interpretation and plan (in plan mode) before building. Every session ends by updating the roadmap checkboxes and any decisions, and closing its issues with what it learned. The order of work across repos and the kickoff prompts: `guides/working-with-claude.md`.

SlicerKit, SlicerKitOrca, and SlicerKitPrusa have their own `AGENTS.md`, `/kickoff`, and docs. Run library work in a session there; when a change spans repos, run one session per repo (D-02).
