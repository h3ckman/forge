# Decisions

One file per decision (`D-NN-short-name.md`, about a page). This table is the index.

**Statuses:** **Decided** (build on it) · **Proposed** (the default unless Alex objects) · **Open** (needs Alex) · **Superseded** (kept for history, points to its replacement).

**Changing one:** edit its file (status, date, rationale) and its row here in the same change, and note it in the month's log (`../log/`). A replaced decision keeps its file: set its status to Superseded and link the new one. New decisions take the next number.

Open questions for Alex: [`questions.md`](questions.md).

| ID | Decision | Status | Updated |
|---|---|---|---|
| [D-01](D-01-native-ios-app.md) | Native iOS/iPadOS app (Swift/SwiftUI), iOS 27 target, iPhone and iPad (D-25) | Decided (updated) | 2026-12-09 |
| [D-02](D-02-repos-side-by-side-under-development.md) | **Repos side by side** under `~/Development`: `forge` (app, hub, Mac helper, infra, docs), and `SlicerKit` (the core plus every engine in `engines/<id>/`); no submodules | **Decided** (rev 4); SlicerKit as one repo (Alex, D-28) | 2026-12-09 |
| [D-03](D-03-printer-host.md) | Printer host: **Klipper + Moonraker**, flashed in Phase 0; Marlin kept only as rollback | **Decided** (Alex) | 2026-12-08 |
| [D-04](D-04-direct-control-plane-moonraker-first.md) | App talks to Moonraker directly for live control (`PrinterHost` protocol) | Proposed | 2026-12-08 |
| [D-05](D-05-hub-on-the-pi.md) | Hub = Python service on the Pi: Moonraker agent + heavy jobs. Stores no projects | Proposed (rev 4) | 2026-12-08 |
| [D-06](D-06-engines-orcaslicer-then-prusaslicer-via-slicerki.md) | Slicing engines on device via **SlicerKit** engine packages: **OrcaSlicer** first (2.4.2 for first light, **2.5.x from 0.1.0**, the same version as the hub's Orca CLI), **PrusaSlicer** second (D-27) | Proposed (updated) | 2026-12-09 |
| [D-07](D-07-slice-on-the-phone-from-the-start.md) | **Slice on the phone from the start** (Phase 2) | **Decided** (Alex) | 2026-12-08 |
| [D-08](D-08-scanning-strategy.md) | Scanning: Object Capture fuses photos + LiDAR on the phone; the Mac reconstructs `.raw`/`.full` for detailed parts | Proposed | 2026-12-08 |
| [D-09](D-09-model-creation.md) | Model creation **on device first**: templates + parameters (Apple's on-device model fills them in) on an on-device geometry kernel; free-form OpenSCAD via the hub as opt-in; Orca's Design-tab kernel as a spike | Proposed (rev 6) | 2026-12-09 |
| [D-10](D-10-model-providers.md) | Models: Apple's on-device model by default; Apple's Private Cloud Compute model or Claude only when opted in; Claude billing TBD | **Open** (billing) | 2026-12-09 |
| [D-11](D-11-remote-access.md) | Remote access = Tailscale (or home VPN); never port-forward | Proposed | 2026-12-08 |
| [D-12](D-12-project-storage.md) | Projects live in Alex's existing **Documents › Interests › 3d Printing** folder (iCloud Drive), adopted in place without moving files; the app's own iCloud folder and on-device storage are fallbacks | **Decided** (rev 4, Alex); adoption rules Proposed | 2026-12-09 |
| [D-13](D-13-notifications.md) | Notifications: hub (Moonraker agent) → APNs; Mobileraker + Companion as the stopgap | Proposed | 2026-12-08 |
| [D-14](D-14-public-repos-agpl-3-0.md) | **Public GitHub repos;** personal installs; public-repo hygiene rules. Licenses: D-23 | **Decided** (Alex) | 2026-12-09 |
| [D-15](D-15-units-and-axes.md) | Units mm, Z-up internally | Decided | 2026-12-08 |
| [D-16](D-16-scope-control.md) | Native for frequent tasks; link out to Fluidd for the long tail | Proposed | 2026-12-08 |
| [D-17](D-17-remote-start-safety.md) | Remote-start safety: preflight checklist, webcam glance, optional Face ID | Proposed | 2026-12-08 |
| [D-18](D-18-mobileraker.md) | Mobileraker = day-one app + reference, not a base to fork | Proposed | 2026-12-08 |
| [D-19](D-19-mac-reconstruction-helper.md) | Optional Mac reconstruction helper that watches the projects folder on the Mac | Proposed (rev 4) | 2026-12-09 |
| [D-20](D-20-reuse-palmslice-code.md) | ~~Reuse PalmSlice code, vendored in SlicerKit~~ → PalmSlice archived; SlicerKit owns its build (SlicerKit SK-03) | **Superseded** (rev 6, Alex) | 2026-12-09 |
| [D-21](D-21-slicerkit-as-its-own-repo.md) | **SlicerKit** = standalone repos: the engine-neutral core plus one package per engine (prebuilt binaries, tests, sample, DocC); Forge depends on **published versions** (D-31) and develops against local checkouts; no submodule | **Decided** (rev 4, Alex); consumption updated (rev 7) | 2026-12-09 |
| [D-22](D-22-built-to-be-adopted.md) | **Built to be adopted:** SlicerKit mirrors OrcaSlicer's conventions so pieces can go upstream or the repo can move to their organization; Forge uses SlicerKit like any third party | Proposed (Alex's direction) | 2026-12-09 |
| [D-23](D-23-license-boundaries.md) | **Licenses:** AGPL-3.0 for the apps and engine packages; MPL-2.0 for SlicerKit's core, GCodeKit, and packages that may leave the app (PrinterKit…); MPL-2.0 for forge's code; CC BY 4.0 for docs, specs, tokens; CC BY-NC-SA 4.0 for our 3D models; the brand not licensed | **Decided** (Alex) | 2026-12-09 |
| [D-24](D-24-positioning.md) | **Positioning:** an independent, all-in-one 3D-printing studio, reasonably feature-complete on its own; on device and private by default; hub, Mac helper, and cloud models are opt-in | **Decided** (Alex) | 2026-12-09 |
| [D-25](D-25-iphone-and-ipad-together.md) | **iPhone and iPad designed together from day one:** layout by window size class (Android's breakpoints, shared with later platforms), shared components, iPad-first features (`ui-design.md`) | **Decided** (Alex); layout specifics Proposed | 2026-12-09 |
| [D-26](D-26-device-floor.md) | Full-feature device floor: **A17 Pro / M1 and later (8 GB RAM)**; older devices get what fits | Proposed | 2026-12-09 |
| [D-27](D-27-more-than-one-slicer.md) | **More than one slicer:** OrcaSlicer and PrusaSlicer as SlicerKit engine packages; the app picks per plate, carries common settings across, and can compare slicers side by side | Proposed (Alex's direction) | 2026-12-09 |
| [D-28](D-28-repos-and-forks.md) | **Repos and forks:** SlicerKit holds the core and every engine; upstream slicers are forked under `h3ckman`, and the fork is the iOS build source (`h3ckman/OrcaSlicer`, SlicerKit SK-21); product repos aren't forks; repos today: D-35 | **Decided** (Alex) | 2026-12-09 |
| [D-29](D-29-native-everywhere-ready-for-android-and-the-web.md) | **iOS now, Android and web later, native everywhere:** native UI per platform; shared engines, specs, tokens, layout classes, and test vectors; portable Swift packages kept off Apple-only frameworks (`platforms.md`) | Proposed (Alex's direction) | 2026-12-09 |
| [D-30](D-30-handoff-to-claude-code.md) | **Handoff to Claude Code:** every session checks the docs against the machine and writes its own interpretation and plan before building; work follows the cross-repo order; `/kickoff` in each repo (`guides/working-with-claude.md`) | Proposed (Alex's request) | 2026-12-09 |
| [D-31](D-31-publish-slicerkit-first.md) | **Publish SlicerKit first:** SlicerKit 0.1.0 with its OrcaSlicer engine published on GitHub (gate G1) before Forge's slicing work; Forge builds on the releases | **Decided** (Alex) | 2026-12-09 |
| [D-32](D-32-a-native-engine-explored.md) | **A native engine, explored:** SlicerKit's third flavor ("Native (Beta)"), our own engine in Swift for every platform; spike after G1, never on the critical path; in Forge only behind an experimental setting until it passes its prints | Proposed; timing: right after the MVP (Alex); license recommended permissive | 2026-12-09 |
| [D-33](D-33-discover-a-model-catalogue.md) | **Discover, a model catalogue as a main tab:** Discover · Create · Projects · Printer, plus the system Search tab; Settings moves to a toolbar button. Sources in stages: links and the share sheet, Forge Originals, a curated Featured list, then search across sites through official APIs only. Source, author, and license travel with every file | **Decided** (Alex): first sources MyMiniFactory, then Thingiverse | 2026-12-09 |
| [D-34](D-34-pi-setup-without-kiauh.md) | **Pi setup without KIAUH:** stock Raspberry Pi OS Lite, cloud-init written by a Mac script, `infra/pi/install.sh` run on first boot (or over SSH); same layout and service names as KIAUH; later one settings file with plan/apply, and an image only if others need it | Proposed | 2026-12-09 |
| [D-35](D-35-repos-packages-and-kits.md) | **Repos and Kits:** `forge` (plan, Pi setup, hub later), `forge-ios` (the app and all its packages for now), `forge-android`, SlicerKit. Public libraries: SlicerKit (with GCodeKit) now, PrinterKit later. Split a repo out only when a second user appears | **Decided** (Alex) | 2026-12-09 |
| [D-36](D-36-use-as-much-or-as-little-as-you-want.md) | **Use as much or as little as you want:** every feature, package, and setup step works on its own and in any combination; nothing requires the rest of Forge to be set up first; any Klipper + Moonraker works, however it was installed | **Decided** (Alex) | 2026-12-09 |
| [D-37](D-37-github-issues-and-project.md) | **GitHub Issues and one Project:** work, ideas, and backlog as issues in the repo where they land; one "Forge" Project across repos; milestones per phase and gate; docs keep the plan and the why | **Decided** (Alex) | 2026-12-09 |
| [D-38](D-38-a-commercial-path-for-the-apps.md) | **A possible commercial path for the apps** (never SlicerKit): free for a while or forever is fine; a paid app or subscription should stay possible without rework. The AGPL engine and App Store terms conflict, so a store release needs a route (a permissive engine, off-device slicing, or paid hosted services). Now: optional services behind a seam, no required account, CLA for the apps, keep the brand | Proposed; route **Open** | 2026-12-09 |
