---
title: Thingforge
subtitle: Make It Real
as-of: 2026-12-12
milestone: Test fixture for tools/pitch
author: Alex Heck · Founder
---
<!-- SPDX-License-Identifier: CC-BY-4.0 -->
<!-- The pitch tools' test fixture: every layout once. Not the real deck (that's docs/pitch/deck.md). -->

## Thingforge: Make It Real {layout=title}
<!-- draws on: D-58, design/brand/README.md -->
Scan it or describe it, slice it on your phone, print it.

[thingforge.app](https://thingforge.app)

Notes: The title slide. Links in notes are written out, like [the overview](https://github.com/h3ckman/forge/blob/main/docs/overview.md).

## From "I need a thing" to "it's printing", in one app {layout=statement}
<!-- draws on: docs/overview.md › Vision -->
Scan or describe → printable model → slice on the device → print → a record of every version.

Everything on your iPhone or iPad, private by default.

Notes: One sentence, said slowly.

## What makes it different {layout=cards}
<!-- draws on: D-24, D-36, D-38, D-39, D-25, D-29 -->
### On device and private
Nothing leaves the device unless you choose it.
### All in one
Find, make, slice, print and keep, in one app.
### Any printer
Connectors for **Moonraker**, OctoPrint and PrusaLink; export for the rest.
### No account
Open it and start.
### As much or as little
Every piece works alone.
### Native on iPhone and iPad
Every screen designed for both.

## Five tabs, one loop {layout=cards}
<!-- draws on: D-33, D-45, D-12, docs/flows.md -->
Each tab is one step of the loop.
### Discover
Find a model and print it.
![Discover on iPhone](images/screen.png)
### Create
Scan a part or describe it.
![Create on iPhone](images/screen.png)
### Library
Every project and version.
![Library on iPhone](images/screen.png)
### Printer
Watch and control the print.
![Printer on iPhone](images/screen.png)
### Search
Everything, from anywhere.
![Search on iPhone](images/screen.png)

## The loop {layout=flow}
### Scan or describe
Object Capture, or a sentence.
### Model
A printable, watertight mesh.
### Slice
On the device, with your choice of slicer.
### Print
At home or away.
### Keep
Every version, with its settings.

## The pieces, in layers {layout=layers}
<!-- draws on: docs/architecture.md, D-28, D-35 -->
Dependencies point down only.
### The app
iPhone and iPad, SwiftUI.
### Shared kits
- ViewportKit
- PrinterKit
- SlicerKit
### Engines
OrcaSlicer's engine today; our own in parallel.
### Hub and Mac helper {optional}
Heavy jobs and detailed scans, when you want them.

## The road, gate by gate {layout=timeline}
<!-- draws on: docs/roadmap.md, D-43, D-10 -->
### G1 ✓
Slicing on the device.
### G2
A second slicer.
### Beta
TestFlight for makers.
### App Store
A free release.
### 1.0
Then Android and the web.

## Where it stands {layout=split}
<!-- draws on: docs/summary.md, docs/roadmap.md -->
- SlicerKit's releases are public.
- Discover reads three catalogues.
- The navigation build is landing.
  It continues on a second line.
- *Italic*, **bold** and `code` all render.

![Library on iPad](images/screen.png)

Notes: Rewritten at every refresh.

## The business door
<!-- draws on: D-38 -->
| Step | What |
|---|---|
| Now | A free store build |
| Later | A paid build with our own engine |
| Never | Selling SlicerKit |

Not legal advice.

## How it's made, and what's next {layout=closing}
<!-- draws on: docs/roadmap.md -->
One owner setting direction; every step tracked in GitHub.
### Next
G2: a second slicer.
### The ask
Try the beta.
### Links
[thingforge.app](https://thingforge.app)
