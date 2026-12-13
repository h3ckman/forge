---
title: Thingforge
subtitle: Make It Real
as-of: 2026-12-12
milestone: SlicerKit 0.2.0 released; Discover with MyMiniFactory and Thingiverse; the navigation rework landing
author: Alex Heck · Founder
image-height: 1.55
---

<!-- draws on: docs/decisions/D-58-thingforge-name.md, docs/overview.md, docs/decisions/D-24-positioning.md -->
**Thingforge is an independent, all-in-one 3D-printing studio for iPhone and iPad.** Find a model, scan a real object or describe what you need; get a printable model; slice it on the device with a desktop-grade engine; print at home or away; and keep a record of every version. It runs on the device and is private by default: no account, no cloud, and nothing leaves the phone unless you send it to your printer or opt in to a helper. [thingforge.app](https://thingforge.app)

## The problem, and who it's for
<!-- draws on: docs/overview.md, docs/summary.md, docs/research/market-gaps.md -->
Printing a thing at home today takes a computer, a desktop slicer, an SD card or a vendor's cloud, and separate apps for models, printer control and notes. A part that has to fit something real means CAD and calipers. Slicing on a phone is no longer unique: hobby iOS ports of OrcaSlicer appeared in 2026, each rebuilding the engine its own way. What nobody offers is the shared engine layer others could build on, or one private, vendor-neutral app that carries an object from idea to print with its history.

**Who it's for:** makers with a printer; people without one, who can export for a friend or a print shop; developers, who get SlicerKit, an open slicing library; and OrcaSlicer's community, whose engine reaches new platforms through changes small enough to go upstream.

## How it works
<!-- draws on: docs/decisions/D-33-discover-a-model-catalogue.md, docs/decisions/D-45-create-camera-first-fused-capture.md, docs/decisions/D-12-project-storage.md, docs/flows.md -->
The app has five tabs, one for each part of the loop:

- **Discover:** Featured models, Thingforge's Originals, MyMiniFactory and Thingiverse with your own sign-in.
- **Create:** a part or a scan, from words, measurements, depth and photos, each dimension's source shown.
- **Library:** everything you have, saved on the device, every version kept with what it was sliced for.
- **Printer:** live status and controls, a preflight check before remote starts, a doctor for failed prints.
- **Search:** everything at once, across sources and your files, with Browse before you type.

![Discover's home on iPhone](images/discover-home-compact.png)
![Create on iPhone](images/create-typing-compact.png)
![An Original, ready for the plate](images/discover-original-compact.png)
![The printer doctor on iPhone](images/printer-doctor-compact.png)

## What makes it different
<!-- draws on: docs/decisions/D-24-positioning.md, docs/decisions/D-36-use-as-much-or-as-little-as-you-want.md, docs/decisions/D-38-a-commercial-path-for-the-apps.md, docs/decisions/D-39-printers-connectors-and-capabilities.md, docs/decisions/D-25-iphone-and-ipad-together.md, docs/decisions/D-29-native-everywhere-ready-for-android-and-the-web.md -->
- **On device and private:** slicing, scanning and design run on the phone; helpers and cloud models are opt-in.
- **All in one:** find, create, slice, print and keep records, without a computer.
- **Any printer:** Moonraker (Klipper), OctoPrint and PrusaLink connectors, and export for the rest.
- **No account:** the app never requires one.
- **Use as much or as little as you want:** every feature, package and setup step works alone.
- **Native on iPhone and iPad:** designed together; Android and the web later, native too.

## How it's built
<!-- draws on: docs/summary.md, docs/architecture.md, docs/decisions/D-23-license-boundaries.md, docs/decisions/D-32-a-native-engine-explored.md, docs/decisions/D-40-engine-distribution.md -->
Each layer uses only the published releases of the one below it:

- **OrcaCore**, a fork of OrcaSlicer, publishes its slicing core per platform, in changes written to go upstream.
- **SlicerKit** wraps the engine behind one engine-neutral Swift API and C interface: OrcaSlicer now, PrusaSlicer next.
- **ViewportKit** draws every 3D view, models and G-code, with one renderer.
- **The app** talks to printers through PrinterKit's connectors; an optional Pi hub and Mac helper add to it.

**Open where others build, protected where it counts:** MPL-2.0 libraries anyone can build on (SlicerKit is never sold), AGPL-3.0 apps and engine packages like the slicers they wrap, and a name and logo that aren't licensed.

**Our own engine, in parallel.** A slicer written from scratch in Rust, clean-room, behind the same interface, licensed AGPL-3.0 or commercially. Its first milestone landed on 2026-12-10. From its next milestone it becomes the default for plates it supports, with Orca as the automatic fallback, and later the store build's engine.

## Where it stands, and the road
<!-- draws on: docs/roadmap.md, closed issues and release notes, docs/summary.md, docs/decisions/D-43-launch-early-on-every-front.md -->
As of 2026-12-12, SlicerKit 0.2.0 is out, a day after 0.1.0 passed gate G1.

- **In the app,** a plate slices on the device with OrcaSlicer 2.5.3, previews, and sends or exports with a slice record.
- **The printer,** an Ender 3 Pro on Klipper and a Raspberry Pi 5, works with the Printer tab; the first print started from the app is still ahead.
- **Discover** has Featured, Originals, and sign-in to MyMiniFactory and Thingiverse, tested live.
- **The five-tab navigation** is landing, and the TestFlight pipeline is ready.

| Gate | What's true | State |
|---|---|---|
| G1 | SlicerKit published, with OrcaSlicer | Passed 2026-12-11 |
| G2 | PrusaSlicer joins as a second slicer | Next |
| Beta | A public TestFlight beta | Next |
| Store | A free App Store release | Then |
| Own engine | Our engine in the store build | Alongside |
| 1.0 | The all-in-one bar, then Android and web | Later |

## The business door
<!-- draws on: docs/decisions/D-38-a-commercial-path-for-the-apps.md, docs/decisions/D-10-model-providers.md -->
Thingforge is free first. The free App Store build ships with Orca on the device. Once our own engine is the store build's engine, there is no third-party copyleft code in it, and a paid build becomes possible. Revenue routes, in order: optional hosted conveniences (remote access without Tailscale, push without a hub, sync, cloud AI), hardware kits, a paid store build, and sponsorship for the libraries. SlicerKit is never sold. The moats are the name, the services, and being what others build on. How cloud AI would be billed isn't decided yet. Not legal advice: a lawyer reviews before anything is charged for.

## The brand, the team, links
<!-- draws on: design/brand/README.md, docs/pitch/README.md, docs/decisions/D-37-github-issues-and-project.md -->
**The brand:** "Thingforge: Make It Real", a steel anvil with a spark, and a cooling palette from ember to steel. Domains, email, the GitHub organization and the main handles are claimed.

**The team:** Alex Heck, founder, sets the direction, makes the calls and validates with real prints. Much of the code is written with Claude Code under that direction, and every step is tracked in public on GitHub.

**Links:** [thingforge.app](https://thingforge.app) · [the plan in one page](https://github.com/h3ckman/forge/blob/main/docs/summary.md) · [SlicerKit](https://github.com/h3ckman/SlicerKit) · hello@thingforge.app
