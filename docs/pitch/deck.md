---
title: Thingforge
subtitle: Make It Real
as-of: 2026-12-12
milestone: SlicerKit 0.2.0 released; Discover with MyMiniFactory and Thingiverse; the navigation rework landing
author: Alex Heck · Founder
---

## Thingforge: Make It Real {layout=title}
<!-- draws on: docs/decisions/D-58-thingforge-name.md, design/brand/README.md, docs/overview.md -->
![The Thingforge icon: a steel anvil with a spark on graphite](images/icon-512.png)

An all-in-one 3D-printing studio for iPhone and iPad, on device and private.

thingforge.app

Notes: Thingforge is one app that takes you from an idea to a print. Introduce yourself as the founder. Everything in this deck is as of the date on this slide; the facts behind each slide live in the project's public docs (https://github.com/h3ckman/forge/blob/main/docs/summary.md).

## From "I need a thing" to "it's printing", in one app {layout=flow}
<!-- draws on: docs/overview.md, docs/decisions/D-24-positioning.md -->
### Find, scan or describe
Discover a model, scan a real object, or say what you need.
### Get a printable model
Repaired, scaled, ready for the plate.
### Slice on the device
A desktop-grade engine, on the phone.
### Print, at home or away
Your printer, your network.
### Keep a record
Every version, with what it was sliced for.

Notes: This is the whole loop, and the point is that it happens in one app on the device you carry. The overview's Vision section has it in one sentence (https://github.com/h3ckman/forge/blob/main/docs/overview.md#vision). Every step also works on its own: you can use only Discover, only slicing, only printer control.

## Today it's a computer, an SD card and three apps {layout=split}
<!-- draws on: docs/overview.md, docs/summary.md -->
### Today
- Slice on a desktop, copy to a microSD, walk it to the printer.
- Models, printer control and notes in separate apps or a vendor's cloud.
- A part that fits something real means CAD and calipers.
### With Thingforge
![A phone and tablet stand, one of Thingforge's own Originals](images/phone-stand.png)

Notes: This was the founder's own workflow on an Ender 3 Pro: Cura on the Mac, an SD card, notes kept by hand in project folders. The overview's "Why: today's workflow" and the summary's "What it solves" describe it. The picture is one of Thingforge's own printable Originals, a phone and tablet stand, sliced at about four hours.

## Who it's for {layout=cards}
<!-- draws on: docs/summary.md, docs/pitch/README.md, docs/decisions/D-39-printers-connectors-and-capabilities.md -->
### Makers with a printer
One private app from idea to print, for the printer they already own.
### People without one
Find or make a model, then export it for a friend, a library or a print shop.
### Developers
SlicerKit: an open, engine-neutral slicing library for their own apps.
### OrcaSlicer's community
Its engine on platforms its desktop app doesn't reach.

Notes: Four audiences, one product. Makers get the app. Anyone can export a sliced or unsliced model, so no printer is needed to start (D-39). Developers get SlicerKit, which is open source and used by Thingforge like any third party. The OrcaSlicer project gets its engine built for new platforms, through changes small enough to go upstream. Per-audience talking points: https://github.com/h3ckman/forge/blob/main/docs/pitch/README.md.

## What makes it different {layout=cards}
<!-- draws on: docs/decisions/D-24-positioning.md, docs/decisions/D-39-printers-connectors-and-capabilities.md, docs/decisions/D-38-a-commercial-path-for-the-apps.md, docs/decisions/D-36-use-as-much-or-as-little-as-you-want.md, docs/decisions/D-25-iphone-and-ipad-together.md, docs/decisions/D-29-native-everywhere-ready-for-android-and-the-web.md -->
### On device and private
Nothing leaves the phone unless you send it.
### All in one
Find, create, slice, print and keep records.
### Any printer
Connectors for open printers; export for every other.
### No account
The app never requires one.
### Use as much or as little as you want
Every piece works alone.
### Native on iPhone and iPad
Designed together, never a web view.

Notes: Six differences, each a decided rule in the project: on device and private by default (D-24); all in one (D-24); any printer through connectors such as Moonraker, OctoPrint and PrusaLink, and export for the rest (D-39); no account required (D-38); every feature, package and setup step works alone (D-36); iPhone and iPad designed together, with native apps per platform later (D-25, D-29).

## Others slice on a phone; nobody does the whole loop {layout=statement}
<!-- draws on: docs/research/market-gaps.md -->
Hobby iOS ports of OrcaSlicer appeared in 2026, each rebuilding the engine its own way. Nobody publishes the shared engine layer, or one private, vendor-neutral app from idea to print.

Notes: Be honest here: slicing on a phone alone is no longer unique. The gaps are the reusable engine layer (OrcaCore's prebuilt core per platform and SlicerKit's engine-neutral API) and the one native studio for open printers that keeps everything on the device. Vendor apps tie you to their printers and clouds. The verdict is section 5 of the market research (https://github.com/h3ckman/forge/blob/main/docs/research/market-gaps.md#5-verdict).

## Five tabs, one loop {layout=cards}
<!-- draws on: docs/decisions/D-33-discover-a-model-catalogue.md, docs/decisions/D-45-create-camera-first-fused-capture.md, docs/decisions/D-12-project-storage.md, docs/flows.md -->
### Discover
Find a model and print it.
![Discover's home on iPhone](images/discover-home-compact.png)
### Create
Make a part, or scan an object.
![Create on iPhone](images/create-compact.png)
### Library
Your projects and every version.
![Saving to Library on iPhone](images/library-save-compact.png)
### Printer
Status, controls and a doctor for your printer.
![The printer doctor on iPhone](images/printer-doctor-compact.png)
### Search
Everything, across sources and your files.
![Search's Browse page on iPhone](images/search-browse-compact.png)

Notes: These are real screens from the app's snapshot tests, not mockups. Discover is a model catalogue: Featured, Thingforge's own Originals, and sites like MyMiniFactory and Thingiverse through each person's own sign-in (D-33). Create has two goals, a part or a scan, with photos, depth, measurements and AI fused into one model (D-45). Library saves on the device without asking and reads your own folders in place (D-12). Printer shows live status, controls and checks that explain a failed print. Search covers everything, with Browse before you type. The navigation rework that gives the app these five tabs is landing now, so some screens may still change.

## The pieces, in layers {layout=layers}
<!-- draws on: docs/summary.md, docs/architecture.md, docs/decisions/D-28-repos-and-forks.md, docs/decisions/D-35-repos-packages-and-kits.md, docs/decisions/D-56-one-wgpu-viewport-renderer.md, docs/decisions/D-05-hub-on-the-pi.md, docs/decisions/D-19-mac-reconstruction-helper.md -->
### Thingforge app
iPhone and iPad, SwiftUI; PrinterKit connectors to your printer.
### ViewportKit
One 3D viewport for every model and G-code view.
### SlicerKit
One engine-neutral Swift API; engines plug in.
### OrcaCore
OrcaSlicer's engine, built per platform and published.
### Optional helpers
A Pi hub for notifications; a Mac for detailed scans.

Notes: Each layer uses only the published releases of the one below it. OrcaCore is a fork of OrcaSlicer that adds a core-only build per platform. SlicerKit wraps it behind one C interface, so engines are swappable: OrcaSlicer now, PrusaSlicer next, our own engine alongside. ViewportKit draws every 3D view with one wgpu renderer (D-56). PrinterKit's connectors talk to Moonraker, OctoPrint and more. The Pi hub (D-05) and the Mac helper (D-19) are optional: every core flow works without them. Diagram: https://github.com/h3ckman/forge/blob/main/docs/summary.md#the-pieces-in-layers.

## Open where others build, protected where it counts {layout=cards}
<!-- draws on: docs/summary.md, docs/decisions/D-22-built-to-be-adopted.md, docs/decisions/D-23-license-boundaries.md, docs/decisions/D-40-engine-distribution.md -->
### Open: MPL-2.0
SlicerKit's core, GCodeKit, ViewportKit, PrinterKit: anyone can build on them.
### Copyleft: AGPL-3.0
The apps and the engine packages, like the slicers they wrap.
### Kept
The Thingforge name and logo.

Notes: The licences are kept apart on purpose (D-23). The libraries stay open for everyone, so other apps can stand on them; SlicerKit is never sold. The apps and engine packages are AGPL-3.0 because OrcaSlicer is. The name and logo are not licensed. Everything is built to be adopted: OrcaCore's changes are written so OrcaSlicer could take them upstream (D-22), and the engines are published for every platform (D-40). The apps and our own engine take outside contributions under a CLA, so they can also be offered under other terms.

## Our own engine, in parallel {layout=split}
<!-- draws on: docs/decisions/D-32-a-native-engine-explored.md, docs/decisions/D-38-a-commercial-path-for-the-apps.md -->
### What
From scratch in Rust, clean-room, behind the same interface as Orca. AGPL-3.0 or a commercial licence.
### Why
Smaller and faster on every device; the default for plates it supports from N1, with Orca as the fallback; then the store build's engine.

Notes: Decided in D-32. It never blocks the app: Orca carries the beta. Its first milestone, N0, landed on 2026-12-10 (walls-only and spiral-vase slices, Klipper and Marlin G-code). From N1 it makes the final G-code for every plate whose settings it supports, behind a G-code guard, and Orca slices the rest automatically. Because the project holds all the rights, open-source users take the AGPL, others can buy a licence, and Thingforge's own store build can ship with no third-party copyleft code. Details: SlicerKit's native-engine doc (https://github.com/h3ckman/SlicerKit/blob/main/docs/native-engine.md).

## Where it stands {layout=split}
<!-- draws on: docs/roadmap.md, docs/log/2026-12.md, docs/summary.md -->
### As of 2026-12-12
- SlicerKit 0.1.0 published 2026-12-11 (gate G1); 0.2.0 out.
- OrcaSlicer 2.5.3 slices in the app, matching the desktop.
- Discover: Featured, Originals, MyMiniFactory, Thingiverse.
- Five tabs landing; TestFlight pipeline ready.
### On the plate
![A sliced plate on iPad](images/expanded-sliced.png)

Notes: The slide every refresh rewrites. G1 passed on 2026-12-11 with SlicerKit 0.1.0; 0.2.0 followed on 2026-12-12 with OrcaSlicer's error detail passed to apps. In the app, a plate slices on the device with OrcaSlicer 2.5.3, previews its G-code, and sends to the printer or exports with a slice record; golden tests match desktop Orca 2.5.3 on four models. The Ender 3 Pro runs Klipper on a Pi 5 set up by our scripts, and the Printer tab works against it; no print has been started from the app on the real printer yet. Discover signs in to MyMiniFactory and Thingiverse, tested live (D-59, still Proposed). The TestFlight pipeline is built and the Apple Developer Program enrolment is done; the public beta comes next. Log: https://github.com/h3ckman/forge/blob/main/docs/log/2026-12.md.

## The road, gate by gate {layout=timeline}
<!-- draws on: docs/roadmap.md, docs/decisions/D-43-launch-early-on-every-front.md, docs/decisions/D-40-engine-distribution.md -->
### G1: SlicerKit published ✓
The developer launch.
### G2: a second slicer
PrusaSlicer beside Orca.
### Beta on TestFlight
Import, slice, preview, print, records.
### Free App Store release
With Orca on the device.
### Our own engine in the store
Then a paid build becomes possible.
### 1.0, then Android and the web
The all-in-one bar; native apps sharing the engines.

Notes: Ship early, on every front (D-43): developers at G1, makers on a public TestFlight beta, then a free App Store release. The beta's bar is import, slice on the device, preview, send through Moonraker or OctoPrint or export, the Printer tab, and projects with slice records. Our own engine runs alongside and replaces Orca in the store build once its prints are good enough. 1.0 is the all-in-one bar in the roadmap. The engines for Android and the web come right after G1 (D-40); the apps after 1.0. Roadmap: https://github.com/h3ckman/forge/blob/main/docs/roadmap.md#gates.

## The business door {layout=cards}
<!-- draws on: docs/decisions/D-38-a-commercial-path-for-the-apps.md, docs/decisions/D-51-ai-providers-shared-instructions.md, docs/decisions/D-10-model-providers.md -->
### Now
A free App Store build with Orca on the device.
### Next
Our own engine becomes the store build's engine.
### Then
A paid build, hosted conveniences, hardware kits, sponsorship. Never SlicerKit.
### The moats
The name, the services, being what others build on.

Notes: Decided in D-38, free first. The apps link OrcaSlicer's AGPL engine, and Apple's terms add restrictions the GPL family forbids, so the free store build accepts a small removal risk with a fallback ready. With our own engine in the store build, the conflict is gone and a paid build becomes possible. Revenue routes, in order: optional hosted conveniences (remote access without Tailscale, push without a hub, sync, cloud AI), hardware kits, a paid store build, and sponsorship for the libraries. SlicerKit is never sold. Cloud AI is the natural subscription; how it's billed isn't decided (D-10 is Open, D-51 Proposed). Not legal advice: a lawyer reviews before anything is charged for.

## The brand {layout=split}
<!-- draws on: design/brand/README.md, docs/plans/thingforge-brand-and-release.md, docs/decisions/D-58-thingforge-name.md -->
### Thingforge
"Make It Real." A steel anvil with a spark; the cooling palette, ember for accents only.
Domains, email, the GitHub organization and the main handles are claimed.
### The mark
![The Thingforge mark](images/mark-512.png)

Notes: The name was chosen from about sixty checked against domain registries, the USPTO and GitHub; an earlier candidate was dropped over a pending trademark for filament. Thingforge had no US marks, and the .app domain and main handles were free; its one risk is an echo of Thingiverse (D-58). The palette cools from ember through bronze and grey to steel, like metal off the forge. The brand's positioning and tone of voice are written next, with the App Store page and launch kit. Brand files: https://github.com/h3ckman/forge/tree/main/design/brand.

## How it's made, and what's next {layout=closing}
<!-- draws on: docs/pitch/README.md, docs/decisions/D-37-github-issues-and-project.md, docs/roadmap.md -->
One founder sets the direction and checks it with real prints; Claude Code writes much of the code; every step is tracked in public on GitHub.

Next: the public TestFlight beta. Try it, build on SlicerKit, or tell us who should see this.

thingforge.app · hello@thingforge.app

Notes: The founder makes the calls: what ships, the layering, licensing, what goes upstream, and validates with real prints, which no test replaces. Much of the code is written with Claude Code under that direction; every piece of work is a GitHub issue with a pull request, tests and released versions (D-37). The next milestone is the public TestFlight beta. The ask depends on the audience: makers, join the beta; developers, try SlicerKit; everyone, tell us who should see this.

## For engineers: the repos and the decisions {layout=split}
<!-- draws on: docs/decisions/README.md, docs/decisions/D-35-repos-packages-and-kits.md, docs/architecture.md -->
### Repos
- [forge](https://github.com/h3ckman/forge): the plan, Pi setup, hub
- [forge-ios](https://github.com/h3ckman/forge-ios): the app
- [SlicerKit](https://github.com/h3ckman/SlicerKit) · [OrcaCore](https://github.com/h3ckman/OrcaCore) · [ViewportKit](https://github.com/h3ckman/ViewportKit)
### Decisions
One page per decision, sixty so far: [the index](https://github.com/h3ckman/forge/blob/main/docs/decisions/README.md).

Notes: For engineers only. The repository names keep an older working name from before the rename; everything people read says Thingforge. Start with the summary (https://github.com/h3ckman/forge/blob/main/docs/summary.md), then the architecture doc and the decisions index. SlicerKit's README has a code sample; its engines doc and `sk_engine.h` explain the engine interface. forge-android holds the Android plan, docs only until after 1.0.
