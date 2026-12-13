---
title: Thingforge
subtitle: Make It Real
as-of: 2026-12-12
milestone: SlicerKit 0.2.0 released; Discover with MyMiniFactory and Thingiverse; the navigation rework landing
author: Alex Heck · Founder
---

## Thingforge: Make It Real
<!-- draws on: docs/decisions/D-58-thingforge-name.md, docs/overview.md, docs/decisions/D-24-positioning.md -->
![The Thingforge icon](images/icon-512.png)

**Thingforge is an independent, all-in-one 3D-printing studio for iPhone and iPad.** Find a model, scan a real object or describe what you need; get a printable model; slice it on the device with a desktop-grade engine; print at home or away; and keep a record of every version. It runs on the device and is private by default: no account, no cloud, and nothing leaves the phone unless you send it to your printer or opt in to a helper. [thingforge.app](https://thingforge.app)

## The problem, and who it's for
<!-- draws on: docs/overview.md, docs/summary.md, docs/research/market-gaps.md -->
Printing a thing at home today takes a computer, a desktop slicer, an SD card or a vendor's cloud, and separate apps for models, printer control and notes. A part that has to fit something real means CAD and calipers. Slicing on a phone is no longer unique: hobby iOS ports of OrcaSlicer appeared in 2026, each rebuilding the engine its own way. What nobody offers is the shared engine layer others could build on, or one private, vendor-neutral app that carries an object from idea to print with its history.

- **Makers with a printer** get one private app from idea to print, for the printer they already own.
- **People without one** can find or make a model and export it for a friend, a library or a print shop.
- **Developers** get SlicerKit, an open, engine-neutral slicing library for their own apps.
- **OrcaSlicer's community** gets its engine on platforms its desktop app doesn't reach, through changes small enough to go upstream.

## How it works
<!-- draws on: docs/decisions/D-33-discover-a-model-catalogue.md, docs/decisions/D-45-create-camera-first-fused-capture.md, docs/decisions/D-12-project-storage.md, docs/flows.md -->
The app has five tabs, one for each part of the loop:

- **Discover:** a model catalogue. Featured models, Thingforge's own Originals, and sites like MyMiniFactory and Thingiverse through each person's own sign-in.
- **Create:** make a part or scan an object. Photos, depth, your measurements and on-device AI combine into one model, with each dimension's source shown.
- **Library:** projects saved on the device without asking, your own folders read in place, and every version kept with what it was sliced for.
- **Printer:** live status and controls through connectors, with a preflight check before any remote start and a printer doctor that explains failed prints.
- **Search:** everything at once, across sources and your files, with Browse before you type.

![Discover's home on iPhone](images/discover-home-compact.png)
![Create on iPhone](images/create-compact.png)
![A sliced plate on iPhone](images/compact-sliced.png)
![The printer doctor on iPhone](images/printer-doctor-compact.png)

Screens from the app's own snapshot tests. The navigation rework that brings the five tabs is landing now.

## What makes it different
<!-- draws on: docs/decisions/D-24-positioning.md, docs/decisions/D-36-use-as-much-or-as-little-as-you-want.md, docs/decisions/D-38-a-commercial-path-for-the-apps.md, docs/decisions/D-39-printers-connectors-and-capabilities.md, docs/decisions/D-25-iphone-and-ipad-together.md, docs/decisions/D-29-native-everywhere-ready-for-android-and-the-web.md -->
- **On device and private:** slicing, scanning and design run on the phone; helpers and cloud models are opt-in.
- **All in one:** find, create, slice, print and keep records, without a computer.
- **Any printer:** connectors for Moonraker (stock Klipper printers or a Pi), OctoPrint and PrusaLink, with more to come; export for every other printer.
- **No account:** the app never requires one.
- **Use as much or as little as you want:** every feature, package and setup step works alone.
- **Native on iPhone and iPad:** designed together, never a web view; Android and the web later as native apps sharing the engines, formats and design.

## How it's built
<!-- draws on: docs/summary.md, docs/architecture.md, docs/decisions/D-23-license-boundaries.md, docs/decisions/D-32-a-native-engine-explored.md, docs/decisions/D-40-engine-distribution.md -->
Each layer uses only the published releases of the one below it:

- **OrcaCore**, a fork of OrcaSlicer, builds its slicing core for each platform and publishes it, with every change written so OrcaSlicer could take it upstream.
- **SlicerKit** wraps the engine behind one engine-neutral Swift API and C interface: OrcaSlicer now, PrusaSlicer next.
- **ViewportKit** draws every 3D view, models and G-code, with one renderer.
- **The Thingforge app** builds on those releases and talks to printers through PrinterKit's connectors. An optional Pi hub (notifications) and Mac helper (detailed scans) add to it; nothing needs them.

**Open where others build, protected where it counts.** The libraries are MPL-2.0, so anyone can build on them, and SlicerKit is never sold. The apps and engine packages are AGPL-3.0, like the slicers they wrap. The name and logo are not licensed.

**Our own engine, in parallel.** A slicer written from scratch in Rust, clean-room, behind the same interface, licensed AGPL-3.0 or commercially. Its first milestone landed on 2026-12-10. From its next milestone it becomes the default for plates it supports, with Orca as the automatic fallback, and later the store build's engine.

## Where it stands, and the road
<!-- draws on: docs/roadmap.md, docs/log/2026-12.md, docs/summary.md, docs/decisions/D-43-launch-early-on-every-front.md -->
As of 2026-12-12:

- **SlicerKit** 0.1.0 was published on 2026-12-11, passing gate G1; 0.2.0 followed on 2026-12-12.
- **In the app,** a plate slices on the device with OrcaSlicer 2.5.3 (matching the desktop app's G-code in tests), previews its G-code, and sends to the printer or exports with a slice record.
- **The printer,** an Ender 3 Pro on Klipper with a Raspberry Pi 5 set up by our scripts, works with the Printer tab; the first print started from the app is still ahead.
- **Discover** has Featured, Originals, and sign-in to MyMiniFactory and Thingiverse, tested live.
- **The five-tab navigation** is landing, and the TestFlight pipeline is ready.

| Gate | What's true | State |
|---|---|---|
| G1 | SlicerKit 0.1.0 with its OrcaSlicer engine published | Passed 2026-12-11 |
| G2 | A SlicerKit release with PrusaSlicer, the second slicer | Next |
| Beta | Public TestFlight: import, slice, preview, print, records | Next |
| Store | A free App Store release with Orca on the device | Then |
| Own engine | Our own engine becomes the store build's engine | Alongside |
| 1.0 | The all-in-one bar; then Android and the web | Later |

## The business door
<!-- draws on: docs/decisions/D-38-a-commercial-path-for-the-apps.md, docs/decisions/D-10-model-providers.md -->
Thingforge is free first. The free App Store build ships with Orca on the device. Once our own engine is the store build's engine, there is no third-party copyleft code in it, and a paid build becomes possible. Revenue routes, in order: optional hosted conveniences (remote access without Tailscale, push without a hub, sync, cloud AI), hardware kits, a paid store build, and sponsorship for the libraries. SlicerKit is never sold. The moats are the name, the services, and being what others build on. How cloud AI would be billed isn't decided yet. Not legal advice: a lawyer reviews before anything is charged for.

## The brand, the team, links
<!-- draws on: design/brand/README.md, docs/pitch/README.md, docs/decisions/D-37-github-issues-and-project.md -->
**The brand:** "Thingforge: Make It Real", a steel anvil with a spark, and a cooling palette from ember to steel. Domains, email, the GitHub organization and the main handles are claimed.

**The team:** Alex Heck, founder, sets the direction, makes the calls and validates with real prints. Much of the code is written with Claude Code under that direction, and every step is tracked in public on GitHub.

**Links:** [thingforge.app](https://thingforge.app) · [the plan in one page](https://github.com/h3ckman/forge/blob/main/docs/summary.md) · [SlicerKit](https://github.com/h3ckman/SlicerKit) · hello@thingforge.app
