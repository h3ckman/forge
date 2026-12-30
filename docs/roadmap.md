# Roadmap

Sizes: **S** ≈ an evening · **M** ≈ a few sessions · **L** ≈ a multi-week effort. Tick boxes as work lands; add tasks you discover. The order across repos, with the gates, is in `guides/working-with-claude.md`.

## Gates
| Gate | What's true | Unblocks |
|---|---|---|
| **G1** | SlicerKit 0.1.0 with its OrcaSlicer engine is published on GitHub: tags, the engine binary attached to the release, DocC online, the sample app building from the releases (D-31, SlicerKit SK-26) | Phase 2b |
| **G2** | The SlicerKit release that adds SlicerKitPrusa is published, and both engines pass SlicerKit's conformance kit in one app. Passed 2026-12-29 with SlicerKit 0.8.0 | Phase 2c in Thingforge |
| **Beta** | Thingforge public beta on TestFlight: the beta bar in D-43 (import → slice on device → preview → send through Moonraker or OctoPrint, or export → Printer tab → projects with slice records), with Discover, Create and AI as they are, as Thingforge (D-58) | Maker launch (D-43) |
| **Store** | A free App Store release with Orca on device (D-38, confirmed by Alex 2026-12-10) | Store launch |
| **Own engine in the store** | Our own engine (AGPL-3.0 or commercial, D-32) passes the scoreboard's bar for everyday prints and becomes the store build's on-device engine; a paid store build becomes possible (D-32, D-38) | Paid build |
| **1.0** | The all-in-one bar below | — |

## Launch track (D-43): ship early, on every front
Runs alongside the phases. Alex posts; Claude drafts.
- [x] **Name** (before any public post): **Thingforge**, "Thingforge: Make It Real" ([D-58](decisions/D-58-thingforge-name.md), 2026-12-12); domains, email, GitHub org and handles claimed. The brand kit, icon, app rename, brand tokens and every repo's README and docs followed (2026-12-12); next, App Store readiness ([plan](plans/thingforge-brand-and-release.md) step 6)
- [x] Apple Developer Program (paid) for TestFlight and the store (Alex, enrolled 2026-12-12)
- [ ] Alex's legal checks before any paid build (private: forge-business)
- [ ] **Developer launch at G1:** SlicerKit 0.1 + OrcaCore's first release with DocC, the sample app and the scoreboard (D-41); posts drafted for developer communities; listed on the Swift Package Index
- [ ] **Upstream at G1** (Alex approves contacting maintainers): a GitHub Discussion on OrcaSlicer offering the core-only build per platform, linked from #8406; small PRs follow
- [ ] Invite the other mobile Orca ports (OrcaPad, Orca Slicer Mobile, SliceBeam) to build on `sk_engine.h` or SlicerKit's packages (D-40)
- [ ] **Launch kit:** landing page on [thingforge.app](https://thingforge.app) (GitHub Pages), a short demo video, iPhone and iPad screenshots, privacy policy ("collects nothing"), App Store privacy labels, an honest limits page, licenses and a source link in the app. The listing, the privacy policy and the privacy label are drafted in forge-ios `docs/store/` and wait for Alex; the rest is listed in [h3ckman/forge#60](https://github.com/h3ckman/forge/issues/60), and the licenses are in the app ([h3ckman/forge-ios#474](https://github.com/h3ckman/forge-ios/pull/474))
- [x] `CONTRIBUTING.md` in each repo with its terms (2026-12-10: forge and SlicerKit DCO, forge-android CLA; forge-ios's in [h3ckman/forge-ios#11](https://github.com/h3ckman/forge-ios/pull/11)); OrcaCore keeps OrcaSlicer's own
- [ ] `good first issue` labels on real starter issues (connectors, profiles)
- [ ] The CLA: draft text in [`CLA.md`](../CLA.md) (2026-12-10); Alex fills in the owner, a lawyer reviews it once, add the employer version; then CLA Assistant Lite in `forge-ios`, `forge-android` and our engine's repo, on before the first outside PR can be merged (D-23)
- [ ] **Beta gate:** public TestFlight; posts drafted for maker communities; a build every one or two weeks with a changelog. First, a build on Alex's own devices ([h3ckman/forge-ios#458](https://github.com/h3ckman/forge-ios/issues/458)), then testers outside the project ([h3ckman/forge-ios#462](https://github.com/h3ckman/forge-ios/issues/462)). What's left, repo by repo, is each repo's "Forge 0.1 beta" milestone
- [ ] App Store compliance note in `forge-ios` (`docs/store/compliance.md`, written); left: a fallback build ready (hub slicing, later our own engine). ~~Alex confirms D-38's store engine~~ (2026-12-10: Orca now, our own engine next)
- [ ] **Siri AI** ([plan](plans/siri-ai.md), [h3ckman/forge#143](https://github.com/h3ckman/forge/issues/143)): tool intents, app skills and Siri cards on iOS 27.3's developer preview, tested on Alex's devices, ready to show at the store release
- [ ] **Store gate:** free App Store release; posts for app communities
- [x] Release notes written in every PR, milestones as versions, Gate and Product in the Project, daily metrics on forge's `metrics` branch (D-57, [plan](plans/release-notes.md), [h3ckman/forge#43](https://github.com/h3ckman/forge/issues/43))
- [ ] Launch channels, timing and measures: private (forge-business, DOC-11)

## Phase 0: Klipper on the Ender (S/M)
Goal: print from a desktop slicer with no SD card, monitor and get notified on the phone from anywhere, and have the printer on the API the app will target.

**Status (2026-12-24):** Klipper runs on the Ender and prints (2026-12-09). The calibration, KIAUH, Tailscale and phone-notification steps below were closed as not planned on 2026-12-23 ([h3ckman/forge#8](https://github.com/h3ckman/forge/issues/8), [h3ckman/forge#9](https://github.com/h3ckman/forge/issues/9), [h3ckman/forge#10](https://github.com/h3ckman/forge/issues/10), [h3ckman/forge#11](https://github.com/h3ckman/forge/issues/11)).

- [ ] Put the seeds in place (`UNPACK.md`): clone `h3ckman/SlicerKit` and copy the SlicerKit seed in; create the `forge` repo the same way; run `/kickoff` in a repo before building in it (`guides/working-with-claude.md`)
- [ ] **Day one, on the Mac: start the first local OrcaSlicer engine build** (`engines/orca/scripts/build-core.sh --slice ios-simulator`, then `--slice ios`, in `~/Development/SlicerKit`). It runs for hours (Boost alone is 20–40 minutes per slice), so let it build while the Klipper work happens. SlicerKit roadmap M0, track A ([h3ckman/SlicerKit#4](https://github.com/h3ckman/SlicerKit/issues/4))
- [ ] Answer the open questions in `decisions/README.md`
- [x] Pi setup scripts in `infra/pi` (D-34): `flash-sd.sh` (Pi OS Lite Trixie + cloud-init from the Mac), first-boot `install.sh` (Klipper, Moonraker, Fluidd, config, firmware build), `deploy.sh` (re-run over SSH; `mcu-flash`). Written and syntax-checked 2026-12-09; not yet run on a Pi
- [x] **Marlin firmware `.hex` saved** (Marlin repo `firmware/`; ISP backups in `backup/`); values carried into `infra/pi/klipper/printer.cfg`
- [x] Alex: `./flash-sd.sh`, boot the Pi 5, follow `install.log` (2026-12-09: first-boot install completed; printer connected afterwards + `./deploy.sh config`) ([h3ckman/forge#1](https://github.com/h3ckman/forge/issues/1))
- [x] Alex: `./deploy.sh mcu-flash` (2026-12-09: Klipper v0.14.0-11 on the V1.1.5, 51,800 bytes written and verified at 115200; Klipper reports "Printer is ready")
- [ ] First checks in Fluidd: home, `PID_CALIBRATE` hotend and bed + `SAVE_CONFIG`, `BED_SCREWS_ADJUST`, extruder 100 mm check (README step 5) ([h3ckman/forge#8](https://github.com/h3ckman/forge/issues/8))
- [ ] Check that KIAUH recognizes the install (for extras later, D-34); note the result ([h3ckman/forge#11](https://github.com/h3ckman/forge/issues/11))
- [ ] Tailscale (Pi, iPhone, Mac) (`guides/print-server.md` A3); add `100.64.0.0/10` to `TRUSTED_CLIENTS` ([h3ckman/forge#10](https://github.com/h3ckman/forge/issues/10))
- [x] Desktop slicer upload (Cura's engine) → test cube: printed flawlessly 2026-12-09 ([h3ckman/forge#1](https://github.com/h3ckman/forge/issues/1))
- [ ] Pressure advance tuning; a 0.12 mm mini; compare against a Marlin-era print ([h3ckman/forge#8](https://github.com/h3ckman/forge/issues/8), [h3ckman/forge#9](https://github.com/h3ckman/forge/issues/9))
- [ ] Phone: **Mobileraker** + **Mobileraker Companion** for push notifications (A9) ([h3ckman/forge#10](https://github.com/h3ckman/forge/issues/10))
- [x] Klipper and Moonraker config templates in `infra/pi/klipper` (A11)
- [ ] Back up `~/printer_data/config` after calibration (copy to the Mac, or Moonraker's backup when added)
- Fallback if flashing fails: OctoPrint on Marlin (Path B) + OctoPod, and revisit D-03.

**Exit:** a desktop-sliced print starts over the network; Mobileraker shows progress and notifications away from home; rollback to Marlin documented and tested once.

## Phase 1: App skeleton + Moonraker control + projects (M)
Goal: a daily-driver app for printer control on iPhone and iPad, with projects in iCloud Drive, built so later platforms can share its contracts and design (D-29).
- [x] GitHub setup per D-37 (2026-12-09: 26 issues across five repos, today's work backfilled; labels, milestones, the Forge Project, security settings) (`guides/github.md`): labels and milestones in each repo, the "Forge" Project, issue forms, security settings, rulesets; roadmap tasks become issues as they start ([h3ckman/forge#7](https://github.com/h3ckman/forge/issues/7))
- [x] GitHub repos `h3ckman/forge` and `h3ckman/forge-ios` created (Alex, 2026-12-09; both empty)
- [x] First push of each (2026-12-09); `LICENSE` files per D-23 in every repo and MPL package (2026-12-09)
- [x] gitleaks pre-commit hook + CI check in each repo; `.gitignore` (local configs, `.env`, build outputs, `.claude/settings.local.json`) and `.example` files for local settings (D-14); review docs for personal details first
- [x] `forge-ios` layout per D-35: Xcode project, `Packages/` (all packages, portable ones built on Linux in CI), `spec/`, extensions, String Catalog; the tokens, icons and component specs live here, in `design/`
- [x] Signing via a gitignored local config (Team ID, bundle-ID prefix): `Config/Signing.local.xcconfig`; the Xcode project is committed with synchronized folders (D-47, [h3ckman/forge-ios#16](https://github.com/h3ckman/forge-ios/issues/16))
- [x] Packages in `forge-ios/Packages/`: `PrinterKit`, `ProjectFormat`, `ForgeTokens` (portable: Foundation only, built on Linux in CI; MPL-2.0 with their own `LICENSE`)
- [x] In `forge-ios`: Xcode 27 project (iOS 27, iPhone + iPad); packages `ForgeUI`, `ProjectStore`, `ModelViewer`, `LiveActivityShared` (Apple-only) (`architecture.md`); `Forge-dev.xcworkspace` with `../SlicerKit`
- [x] UX review before each Phase 1 screen (D-25, `research/ux-landscape.md`): printer control in Fluidd, Mainsail, Mobileraker, OctoApp, Bambu Handy; projects and files; first entries recorded ([h3ckman/forge-ios#1](https://github.com/h3ckman/forge-ios/issues/1))
- [x] Adaptive shell (`ui-design.md`, `forge-ios/docs/app/navigation.md`): sidebar-adaptable `TabView` with **Discover · Create · Projects · Printer** and the Search tab; Settings from a toolbar button; `WorkspaceLayout` (compact / medium / expanded / large from the window width, plus compact height); previews and snapshot tests at every class. *Projects* is called *Library* now; one gap, iPad mini in portrait hides a tab ([h3ckman/forge-ios#164](https://github.com/h3ckman/forge-ios/issues/164))
- [x] Use-what-you-want first run (D-36): "what would you like to do?" instead of a required setup; every feature usable and tested with no printer, no folder, and no hub configured
- [x] Discover v1 (D-33): Saved models; import from a link and from the share sheet (share extension), recording source, author, and license in `forge.json` (the home over CatalogKit, 2026-12-12: [h3ckman/forge-ios#113](https://github.com/h3ckman/forge-ios/pull/113))
- [x] Design tokens in forge `design/tokens/` (DTCG, light/dark/increased contrast), the `forge-tokens` generator writing forge-ios `ForgeTokens`, the SwiftUI mapping in `ForgeUI`, and the first four component specs in `design/components/` (2026-12-11, forge-ios#25)
- [x] Domain icons as SVG in forge `design/icons/`, exported as custom SF Symbols when first needed (forge-ios `ForgeUI`, `Symbols.xcassets`)
- [ ] Contracts in `spec/`: JSON Schemas + example files for `forge.json`, `slice.json`, and hardware snapshots; tests read the examples. Left: `forge.json` and hardware snapshots (forge-ios `spec/slice.schema.json` covers slices)
- [ ] Optional: iCloud capability + the app's own container (paid Developer Program); not needed when using Alex's own folder
- [x] **PrinterKit connectors (D-39)** (merged 2026-12-11, PR [h3ckman/forge-ios#13](https://github.com/h3ckman/forge-ios/pull/13), [#9](https://github.com/h3ckman/forge-ios/issues/9)): `PrinterHost` → `PrinterConnection` + capability protocols, `PrinterState` → neutral `PrinterSnapshot` (Klipper names inside the Moonraker connector), printer record = machine definition + connection + hardware snapshot; the Printer tab asks for capabilities; plan in `forge-ios`
- [x] Printer conformance kit: recorded sessions per connector, a replaying mock, shared tests (`PrinterKitConformance`, PR #13; OctoPrint sessions written from its docs, to be re-recorded against a real OctoPrint, [h3ckman/forge-ios#22](https://github.com/h3ckman/forge-ios/issues/22))
- [x] **Export connector** (tier 0, PR #13, [#10](https://github.com/h3ckman/forge-ios/issues/10)): Files, USB-C SD reader, share sheet, AirDrop; hardware snapshot recorded
- [ ] **OctoPrint connector** (tier 1, for the beta; built in PR #13, #10): AppKeys, push socket, upload and start, job control. Left: a run against a real OctoPrint, [h3ckman/forge-ios#22](https://github.com/h3ckman/forge-ios/issues/22)
- [ ] Discovery: Bonjour/mDNS for Moonraker, OctoPrint and PrusaLink; manual entry; QR. Left: QR
- [ ] Spike S4 → `MoonrakerHost`: identify, API key/JWT auth, `printer.objects.subscribe`, reconnect/backoff, LAN ↔ Tailscale fallback. Left: JWT login and the Tailscale fallback
- [ ] **Cameras from anywhere** ([plan](plans/camera-monitoring.md), [h3ckman/forge#141](https://github.com/h3ckman/forge/issues/141)): cameras as their own sources, linked to any printer. First Apple Home (HomeKit), printer hosts and MJPEG or snapshot addresses; the camera tile and live view, kit first; any linked camera in D-17's preflight
- [ ] Printer tab: status, temps, progress, webcam (`server.webcams.list`), pause/resume/cancel, `printer.emergency_stop` (guarded), presets, jog/home, tunes (speed/flow/fan/PA/Z-adjust), macros list, console. Left: jog/home, tunes, macros and the console, all after the beta
- [ ] Files: list, upload with checksum, print with preflight (D-17), delete. Left: the list, with delete, and printing from the plate, where the preflight loses the printer ([h3ckman/forge-ios#460](https://github.com/h3ckman/forge-ios/issues/460))
- [x] `ProjectFormat` (folder layout, `forge.json`, G-code header parsing) + `ProjectStore` (root resolution: chosen folder → iCloud container → on device; file coordination; bookmarks; SwiftData index). Adopt Alex's 3d Printing folder in place (projects, groups, and Unsorted inferred; nothing moved; `forge.json` only where Forge saves); read Cura/Orca G-code headers; import STL/3MF/G-code. As built, the folders are read directly, with no SwiftData index, and SlicerKit's GCodeKit reads the G-code headers
- [ ] "Organize" for an existing project: suggest iterations from file names and dates; apply only after confirmation
- [ ] Settings › Storage: current location, "Use another folder…" (folder picker + security-scoped bookmark), move projects between locations. Left: moving projects
- [x] Live Activity driven locally while the app runs; current-print bottom accessory
- [ ] Test harness: a small Moonraker JSON-RPC mock in `tools/` + recorded `notify_status_update` fixtures (Swift Testing), kept as plain JSON so other platforms can reuse them. The mock is in PrinterKit's tests, in Swift, with JSON fixtures; left: one that other platforms can run

**Exit:** a week of real use without opening Fluidd or Mobileraker for routine control, on the iPhone and on the iPad (resized windows included); a fresh install with no printer configured is still useful (Discover, projects); the existing 3d Printing folder browses correctly with none of its files changed; a project saved from the phone shows up in Finder on the Mac; the portable packages build on Linux.

## Phase 2a: SlicerKit, in its own repo → gate G1 (M/L, critical path)
Goal: **SlicerKit 0.1.0 with its OrcaSlicer engine published on GitHub** (D-31): engine-neutral Swift API, the OrcaSlicer engine package with its prebuilt binary, tests, sample app, docs. Runs in `~/Development/SlicerKit`, alongside Phase 1. Detailed tasks: SlicerKit's `docs/roadmap.md`.
- [ ] **M0, track A (`engines/orca`) = spike S7:** the local engine build started in Phase 0; ~~first light on OrcaSlicer 2.4.2 (device + simulator); the minimal ABI shim~~ (done 2026-12-10: a cube slices on the simulator in 0.04 s, [h3ckman/SlicerKit#5](https://github.com/h3ckman/SlicerKit/issues/5)); slice a 20 mm cube from a Swift test; time and memory on the iPhone 18 Pro; the **2.5.3 port** as topic commits in the fork (D-28), exported to `patches/v2.5.3`; compare G-code with desktop Orca 2.5.3; turn on CI (engine builds for new Orca releases)
- [ ] **M0, track B (SlicerKit core):** package skeleton, `SKTestEngine`, JSON Schemas for the ABI documents, Linux and simulator CI
- [ ] **M1:** the Swift API (`SlicingEngine`, `SlicingSession`, `ProfileLibrary`, `estimate()`, Foundation `Progress`), GCodeKit with `GCodePreview`, common settings and the settings schema, unit + golden + conformance tests, a universal sample project, DocC, a CI-built engine release (2026-12-11: golden tests match desktop Orca 2.5.3 on four models, SlicerKit#43; SlicerKitOrca DocC, #41; OBJ/3MF input and thumbnails on engine r3 (published, Alex), #49; macOS slices deferred until OrcaCore builds a macOS core)
- [x] **Publish SlicerKit 0.0.1** (2026-12-11, Alex): engine release `engine-orca-2.5.3-r1` built by SlicerKit's own CI (OrcaCore's Mac jobs get no runners), tag `0.0.1`; the first release through the whole chain (OrcaCore `core-v2.5.3-r1` → engine release → SlicerKit tag) with today's API, so forge-ios builds on releases ([h3ckman/forge-ios#6](https://github.com/h3ckman/forge-ios/pull/6)). Not announced
- [x] **Publish SlicerKit 0.1.0** → **G1**: the developer launch (D-43). Released 2026-12-11; `0.1.1` the same day (the G-code legend fix forge-ios needs, and engine binary r4 built on OrcaCore's published core `core-v2.5.3-r2`). Left in SlicerKit's G1 line: the sample from the published packages in a clean checkout; the Swift Package Index

**Exit (G1):** a fresh Xcode project adds SlicerKit from its GitHub release (SlicerKit + SlicerKitOrca products) and slices an STL on the iPhone and the iPad; the docs are online.

## Printers beyond Klipper (D-39), after the beta's connectors
- [ ] PrusaLink connector (official OpenAPI; MK4, Core One, Mini, XL)
- [ ] Elegoo SDCP connector (Centauri Carbon; community-documented API, source recorded)
- [ ] Bambu LAN connector, Developer Mode only, opt-in with the trade-off explained; never bypassing authorization
- [ ] Machine profile proposed from discovery (Moonraker `axis_maximum`, PrusaLink printer type, Bambu model)
- [ ] Onboarding says "a Pi is an upgrade": `infra/pi` presented as "make your printer a Klipper printer"
- [x] Guidance framework first (D-49): TipKit with Thingforge's rules and style, `WalkthroughSheet`, the content format in `design/app-guides/`, Help pages; then user paths (2026-12-11: framework forge-ios#32; renamed app guides; first paths and the welcome in forge-ios#48)
- [x] AI layer (D-51): instruction sets, tools and output schemas as data; `AIProvider` with on-device first, then the user's own account; one eval set across providers (2026-12-11, forge-ios#39)
- [x] Spike: on-device models compared on our eval sets (Apple's model, with an adapter, open models in llama.cpp; old iPhone and mid-range Android), then decide on an optional offline AI pack (D-51) (2026-12-11: done as the model pick; Qwen3.5 2B ships via llama.cpp, forge-ios#44; Apple's model run still to record)
- [x] App Store size measured on every forge-ios PR and kept under budget: 100 MB worst-case download, Apple's cellular limit 200 MB (forge-ios `docs/app/size.md`, [h3ckman/forge-ios#53](https://github.com/h3ckman/forge-ios/issues/53)). New native pieces (sampo-3d, the wgpu G-code renderer) ship device-only, symbols stripped, Rust in release profiles with LTO and `strip`.
- [x] System integration, first: notifications, Live Activity, App Intents (forge-ios#50); Quick Look previews and thumbnails, the share extension, View in AR (forge-ios#49), 2026-12-11. Next from `research/apple-frameworks.md`: widgets, vision, NFC, PencilKit
- [ ] (rest of) System integration (`research/apple-frameworks.md`), first: Live Activities and notifications for print progress, Quick Look previews for STL/3MF/G-code, the share extension, App Intents
- [x] G-code renderer on wgpu (D-53, SlicerKit): one renderer for iPhone, Android and the web; the default since SlicerKit 0.2.0, Metal as its fallback. The plate on wgpu too (D-56): the default in forge-ios since 2026-12-13, device gate waived by Alex, RealityKit a developer fallback ([h3ckman/forge-ios#218](https://github.com/h3ckman/forge-ios/issues/218)); next: remove the RealityKit plate ([h3ckman/forge-ios#219](https://github.com/h3ckman/forge-ios/issues/219)) and move the Quick Look preview to wgpu ([h3ckman/forge-ios#220](https://github.com/h3ckman/forge-ios/issues/220))
- [ ] Metal, used to the full (`research/apple-frameworks.md`): live LiDAR + photo fusion in Create (measurements and coverage as you move), print-risk heatmaps on the model, live template previews, print simulation; GPU slicing paths in our engine, benchmarked (SlicerKit `native-engine.md`)
- [x] Printer doctor (D-50): portable checks (job end cause, heater glitches, MCU timing) over Moonraker logs and history; a summary card on failed jobs; preflight warnings; then AI questions over the findings (first checks, health status, job summary, preflight warning and log viewer: 2026-12-11, forge-ios#43; AI explanation later)
- [x] App guides overlay, the first-launch welcome and the first tips (D-49, forge-ios#45); since 2026-12-14 native code in each app, without shared content or the overlay (D-29, [h3ckman/forge-ios#223](https://github.com/h3ckman/forge-ios/issues/223))
- [ ] The printer setup walkthrough (D-48); walkthroughs across real screens with the overlay; "what's new"
- [x] First-launch welcome (D-49): one screen in Apple's style, a form sheet on iPad; AI, printer and tips asked where they're first needed, not at launch (2026-12-13, forge-ios#196); optional site links; mini tour as tips
- [ ] Printer setup assistant (D-48, on D-49's framework): checks recommended settings, explains, applies with consent (diff, backup, undo) or shows how; starts with the empty-discovery tip (forge-ios#27)
- [ ] After 1.0: USB serial (Android OTG first; spike S18 for iPad USBDriverKit), ESP3D-style Wi-Fi boards

## Phase 2b: Slicing in Thingforge (M, after G1)
Goal: STL → sliced on the iPhone or iPad → printing, with provenance, built on the published packages.
- [x] Add SlicerKit at its published version (products `SlicerKit`, `SlicerKitOrca`) (`upToNextMinor` from 0.1.0; `Package.resolved` pins them); a small Forge seam around `SlicingSession` so tests use a fake `SlicingEngine`; one smoke test with the real engine (2026-12-11: pinned by URL at 0.0.1, forge-ios#21; moving to 0.0.2 in forge-ios#52; 0.1.0 when released)
- [ ] Profiles: Orca's Creality Ender-3 Pro machine profile + Alex's Cura settings mapped to process/filament profiles (0.12 detail PLA+, 0.2 standard PLA+, …) in `profiles/`; import/export (upstream Orca profiles until our own library, D-44, is ready). Slices use Orca's own Ender-3 Pro profiles; left: Alex's Cura settings
- [x] Workspace (`ui-design.md`) in Prepare and Preview: navigator, canvas, inspector on iPad; canvas + bottom sheet on iPhone. Plate (move/rotate/scale, lay flat, center, fit), profile pickers, results (time, grams, warnings, slicer and version). Prepare came first ([h3ckman/forge-ios#12](https://github.com/h3ckman/forge-ios/issues/12)), then the real engine and Preview ([h3ckman/forge-ios#33](https://github.com/h3ckman/forge-ios/issues/33)). Walked from Library to a finished, checked slice on an iPad mini simulator, 2026-12-24
- [ ] Settings inspector: common settings first, then all settings rendered from the engine's schema (search, modes, override badges). The common ones and the profile pickers are in; left: the rest, from the schema
- [x] G-code preview with a layer scrubber (GCodeKit's `GCodePreview` inside `ModelViewer`), colored by the G-code feature-color tokens (2026-12-11, forge-ios#35)
- [ ] Big plates: show SlicerKit's `estimate()` before slicing; memory-pressure cancel with advice; slices continue in the background (`BGContinuedProcessingTask` after a few seconds, notification when done). Left: the notification
- [ ] iPad: keyboard shortcuts and menu-bar commands (⌘O, ⌘R, ⌘P, ⌘1–5), drag and drop from Files, Pencil gizmo handling (Prepare's part built in forge-ios#12: ⌘O, ⌘R, ⌘Z, ⌘0, M/R/S/F, drop from Files, Pencil grabs with fine snapping; left: ⌘P and ⌘1–5; Esc, Delete and ⌘D on the plate, [h3ckman/forge-ios#397](https://github.com/h3ckman/forge-ios/issues/397); Pencil on a real iPad, [h3ckman/forge-ios#14](https://github.com/h3ckman/forge-ios/issues/14))
- [x] Slice result → send through the printer's connector, or export (flow 1) → write `slice.json` (engine id and version, SlicerKit version, profile hashes) + `hardware.md` into the iteration folder; provenance also in the 3MF's metadata if S17 says it survives (D-42) (2026-12-11, forge-ios#35)
- [ ] Hardware snapshot editor (nozzle, hotend, extruder, bed, material) in Printer → Hardware. Left: hotend and extruder
- [x] Ask SlicerKit for what the slice screen needs (object labels, arrange/orient, supports) → its M2

**Exit:** an STL from Files is printing within a minute of taps on the iPhone and on the iPad, no desktop involved; device G-code matches desktop Orca of the same version with the same profile, apart from timestamps (SlicerKit's golden tests).

## Phase 2c: A second slicer (M, after G2)
Goal: PrusaSlicer beside OrcaSlicer; people pick per plate and compare (D-27). The first part comes before the first TestFlight build (Alex, 2026-12-29) and is in review: [h3ckman/forge-ios#499](https://github.com/h3ckman/forge-ios/pull/499) adds the product, the slicer menu on the plate, switching with a note on what changed, and hides what a slicer can't do. Its boxes get ticked when it merges.
- [x] The SlicerKit release that adds SlicerKitPrusa published: [0.8.0](https://github.com/h3ckman/SlicerKit/releases/tag/0.8.0), 2026-12-29 ([plan](plans/prusacore.md), [h3ckman/SlicerKit#132](https://github.com/h3ckman/SlicerKit/issues/132)) → **G2**
- [ ] Spike S12 (two engines in one app): the symbols stay apart and the app's size is measured (103.3 MB of download at worst, forge-ios `docs/app/size.md`). Left: launch time
- [ ] The app asks SlicerKit what a printer starts with, which printer matches a saved one, and what a profile comes with, instead of guessing from OrcaSlicer's names; a test keeps slicers' names and settings out of the app's code ([plan](plans/prusacore.md), section 4, [h3ckman/SlicerKit#134](https://github.com/h3ckman/SlicerKit/issues/134))
- [ ] Add the `SlicerKitPrusa` product (the SlicerKit release from G2)
- [ ] Slicer picker: default in Settings › Slicing, **Slicer** row in the inspector; each slicer with version and license
- [ ] Switching slicers: common settings carried over; matching printer and nearest process picked from the other slicer's profiles; the carry-over sheet shows what carried, what didn't, and what was picked
- [ ] Capabilities: hide what the current slicer lacks, with a note
- [ ] Compare across slicers on iPad: the same plate, sliced one after the other, side by side
- [x] The Ender-3 Pro in PrusaSlicer's first version, converted from Prusa's older settings (Alex, 2026-12-26; [plan](plans/prusacore.md), step A5b)

**Exit:** the same STL sliced by both engines on the iPhone and the iPad; switching keeps the plate and the common settings; every result says which slicer made it.

## Phase 3: forge-hub v1, notifications (M)
Goal: Lock Screen progress and alerts with the app closed.
- [ ] `api/openapi.yaml` v1 (pair, devices, notify, jobs skeleton); generate `HubClient`
- [ ] Hub skeleton: FastAPI, SQLite job table, Docker arm64 image, CPU caps, health
- [ ] Moonraker agent: identify as agent, subscribe to print state, register `forge_notify` remote method; sample macros (print end, pause, runout)
- [ ] APNs: alerts + Live Activity updates + push-to-start; device registration; pairing via QR
- [ ] `POST /v1/notify` (for the Mac helper's "scan ready")
- [ ] Retire Mobileraker Companion once parity is reached

**Exit:** a print started from the phone shows live progress on the Lock Screen with the app force-quit; a macro-triggered alert arrives.

## Create: camera first, every method fused (D-45)
- [ ] UX review of camera-first capture (Polycam, KIRI Engine, Apple's Object Capture sample, Measure) in `research/ux-landscape.md`
- [x] Create opens to a live camera (AVFoundation + ARKit): describe overlay with suggestions, tap-to-measure, dimension prompts, capture tips and indicators (2026-12-11, forge-ios#37)
- [ ] Fusion model: photos, LiDAR, measurements and AI into one model; each critical dimension shows its source and confidence
- [x] Modes along the bottom (Measure, Scan, Describe, Hybrid, Custom), the AI control (Off · Help · Lead) and AI labels; Measure, Scan and Custom fully usable without AI (D-45 update) (2026-12-11, forge-ios#37)
- [ ] Cloud AI (generation, gap-filling) behind an opt-in and its own seam (D-38)

## Phase 4: Scanning (M/L)
Goal: scan → printable, correctly scaled mesh; detailed path through the Mac.
- [ ] **Spike S2:** USDZ → STL (verify `metersPerUnit`, ×1000, Y-up → Z-up); measure scale error on known objects (20 mm cube, 30 mm d20, a hand-sized object)
- [ ] Guided capture (`ObjectCaptureView`/`ObjectCaptureSession`) with over-capture + checkpoint → `captures/` in the project folder (`request.json` marks "detailed")
- [x] Quick on-device reconstruction (`.reduced`) as a coverage check + preview (2026-12-11, forge-ios#41, with photo import and coverage guidance)
- [ ] **Spike S8 / Mac helper (D-19):** shares the iCloud container; watches for detailed captures; reconstructs `.raw`/`.full`; writes the model + `status.json` back; pushes "scan ready" via the hub; compare detail and time vs on-device
- [ ] Capture cleanup: offer to delete capture images once the Mac model exists (iCloud storage)
- [ ] Repair on device first: watertight, floor removal, hole fill, decimate to the triangle budget, orient flat side down (SlicerKit mesh checks + Manifold); hub `/v1/repair` only for meshes too big or broken for the device (Orca 2.5's `--repair` and `--ground-largest-face`, trimesh/manifold3d)
- [ ] Caliper scale check + correction UI
- [ ] Turntable mode (AVFoundation, locked focus/exposure, 24 shots per ring, ring prompts)
- [ ] Stretch: **scale transfer**: auto-scale an unscaled turntable model to a quick guided LiDAR scan of the same object (ICP alignment)

**Exit:** a hand-sized object replica within ±0.5 mm on a measured dimension; one mini scanned via turntable + Mac `.raw` and printed, results noted (adjust targets after S2/S8).

## Phase 5: Model creation (L)
**On device first (D-09):**
- [ ] Spike S10: Foundation Models guided generation → template + parameters on the eval set; quality and speed on the floor device
- [ ] **Generators** on one geometry core (D-61 option A, `plans/generators.md`, [h3ckman/forge#90](https://github.com/h3ckman/forge/issues/90)): Rust generators with JSON Schema settings in sampo-3d, on Manifold in pure Rust; started 2026-12-18; G2, G7 and G8 run in the UI overhaul's Phase 3 (`plans/done/ui-overhaul/phase-3.md`)
  - [x] G0 decisions, the settings standard and conformance vectors (forge, [h3ckman/forge#262](https://github.com/h3ckman/forge/issues/262); 2026-12-18)
  - [ ] G1 the core (done: Sampo3D 0.3.0, 2026-12-19); G2 parity with PartMaker and the Originals' shapes, both retired (done: Sampo3D 0.5.0 and [h3ckman/forge-ios#404](https://github.com/h3ckman/forge-ios/pull/404), 2026-12-22); G3 Generators in Create (in part: [h3ckman/forge-ios#382](https://github.com/h3ckman/forge-ios/pull/382), 2026-12-20)
  - [ ] G4 Text (name keychain, name plate; done in Sampo3D 0.3.0 and h3ckman/forge-ios#382); G5 Box, Gridfinity Bin, Mini Bases and format 1's last four; G6 Lithophane, Image Print, Raised Photo (core settings only; none before the overhaul's switch-on; after it, Alex's order of 2026-12-21 in `plans/making-after-the-overhaul.md`)
  - [ ] G7 mesh repair in the core, MeshKit retired (done: Sampo3D 0.5.0 and [h3ckman/forge-ios#406](https://github.com/h3ckman/forge-ios/pull/406), 2026-12-22), `csg-program` evaluated for real (later); G8 one Rust library in the app (done 2026-12-22, Phase 3's step 2d)
- [ ] Design mode in the Workspace: parameters in the inspector, live rebuild in the canvas, checks (fits bed, walls, overhangs), save as an iteration, slice
- [ ] DesignRequest form (tiered fields, templates, AR rough-measure helper)
- [ ] Spike S9: OrcaSlicer 2.5's Design-tab kernel through SlicerKitOrca (OCCT + SolveSpace on iOS: size, memory, 3MF recipe round-trip with desktop Orca)

**Opt-in, off device:**
- [ ] Apple Private Cloud Compute model for requests the on-device model can't handle (apply for access; usage limits)
- [ ] Spike S6 (can start any time): Claude → OpenSCAD on the eval set in `design-pipeline.md`, CLI only
- [ ] Hub agent loop: clarify → plan → generate SCAD → render → validate → estimate (Orca CLI) → critique (≤3 rounds)
- [ ] Parameter schema → native controls; fast re-render via `/v1/render`
- [ ] Revise-by-chat → new iteration with a params/code diff
- [ ] Calibration-aware tolerances (clearance coupons per material)
- [ ] Scan-to-fit (holder/case around a scanned mesh)
- [ ] Cost tracking, monthly cap, prompt caching

**Exit:** at least 3 of the 5 eval prompts print without failure and fit on the first or second print, at least 2 of them created entirely on device.

## Phase 6: Stretch (pick by appetite)
- [ ] OpenSCAD on device (WebAssembly or native with Manifold) so free-form SCAD renders without the hub
- [ ] Failure detection (Moonraker-Obico or similar) with a webcam: on the device and opt-in, for any camera that gives images we can keep ([camera plan](plans/camera-monitoring.md), "Later")
- [ ] Widgets (large ones for iPad and HomeView), Control Center pause, Apple Watch. Siri moved to the Launch track ([siri-ai.md](plans/siri-ai.md))
- [ ] AR 1:1 preview; iOS 27 object-tracking fit checks
- [ ] Spoolman integration through Moonraker; maintenance reminders
- [ ] Bigger-nozzle profiles + hardware snapshots
- [ ] Structured-light scanner import (if one is bought)

## Discover: the model catalogue (D-33)
- [x] v1 (Phase 1): the tab, Saved, import from links and the share sheet with source/author/license kept; the home (stories, rows, categories, model pages), Add to Projects with source, author and licence, Search across sources (2026-12-12, [h3ckman/forge-ios#111](https://github.com/h3ckman/forge-ios/pull/111), [#113](https://github.com/h3ckman/forge-ios/pull/113))
- [x] Spike S16, desk research (2026-12-09): `research/catalogue-apis.md`. First MyMiniFactory, then Thingiverse; Printables and MakerWorld have no public API
- [x] S16 hands-on (2026-12-12): both apps registered; sign-in, search, model pages, licenses and downloads work from the app ([h3ckman/forge#12](https://github.com/h3ckman/forge/issues/12), `research/catalogue-apis.md`)
- [x] Content policy written (what Discover filters, how reports work) before any third-party search; reaching sites without keys decided in D-59 (2026-12-12: `content-policy.md`, `catalog/content-filter.json`, [h3ckman/forge#73](https://github.com/h3ckman/forge/issues/73))
- [ ] Featured (after Phase 2b): `catalog/featured.json` in `forge` (links, licenses, test-print notes); each card shows "fits your bed" and an on-device estimate with the current profile; one tap to Print. Done 2026-12-12: the list (nine public-domain NASA models, [#75](https://github.com/h3ckman/forge/pull/75)) and fit; left: test prints, estimates, Print from the model page
- [ ] Originals (with Phase 5): the template library and hand-made models presented in Discover. Done 2026-12-12: seven simple shapes built on the device and sized on the model page (`catalog/originals.json`); left: Create's templates once Design builds them
- [ ] Search across sites, MyMiniFactory and Thingiverse in the first beta (Alex, 2026-12-24): official APIs only; each person's own sign-in (D-59), never a secret key in the app. Built; left: both sites' answers ([h3ckman/forge#417](https://github.com/h3ckman/forge/issues/417), `guides/catalogue-sources.md`), then switching them on in the build testers get ([h3ckman/forge-ios#105](https://github.com/h3ckman/forge-ios/issues/105)). Every source shares one item format, `spec/catalog-item.schema.json` ([h3ckman/forge#84](https://github.com/h3ckman/forge/issues/84))

## 1.0: the all-in-one bar (D-24)
"Reasonably feature-complete" means Thingforge alone covers a hobbyist's whole loop, on iPhone and iPad, without a computer:
- **Discover:** Saved, Featured, and Originals, each with fit and print-time estimates for your printer; import from any link or the share sheet with license and attribution kept.
- **Create:** import STL, 3MF, and OBJ; scan (quick on device, detailed via Mac optional); design from templates with parameters, helped by the on-device model.
- **Photo to 3D:** on the device, rough results allowed, behind a swappable seam (Alex, 2026-12-22): one photo to a rough decorative model, repaired and scaled; TripoSR first; each platform runs the image model on its own runtime (Core ML on iOS, LiteRT on Android) and Sampo3D does the rest (D-09, 2026-12-23; [`plans/photo-to-3d.md`](plans/photo-to-3d.md), [h3ckman/forge#336](https://github.com/h3ckman/forge/issues/336); order: [`plans/making-after-the-overhaul.md`](plans/making-after-the-overhaul.md), question 6).
- **Prepare:** multiple objects and plates; move/rotate/scale, lay flat, arrange, auto-orient; per-object settings and modifiers; supports (normal and tree); brim, skirt, seam; profile library with import/export; common settings plus the engine's full settings list, rendered from its schema.
- **Slice and preview:** on device with progress, cancel, and background continuation; layer preview by feature and speed; time and filament estimates; warnings; compare two slices side by side on iPad.
- **Slicers:** OrcaSlicer, plus PrusaSlicer once G2 lands (question 14 decides whether 1.0 waits for it); every result labeled with its slicer.
- **Print:** upload and start with preflight; live status, webcam, tunes, macros, exclude-object; notifications and Live Activities.
- **Keep records:** projects and iterations in the user's folder, slice provenance, print outcomes and photos.
- **Quality:** works offline except printing; device floor A17 Pro / M1 (D-26) with graceful limits below it; VoiceOver and Dynamic Type; iPad keyboard, pointer, and Pencil support.

## Cross-platform readiness (alongside Phases 1–5, D-29)
No Android or web code before 1.0; only habits that keep those ports cheap (`platforms.md`).
- [ ] Portable packages (PrinterKit, ProjectFormat) build and test on Linux in CI; Apple-only frameworks stay in their own packages
- [ ] Every cross-boundary format has a JSON Schema and examples in `spec/`; the hub's API stays in `api/openapi.yaml`
- [ ] Tokens (including G-code feature colors) and layout classes live in `design/tokens/`; domain icons in `design/icons/` as SVG
- [ ] Strings in the String Catalog only; no platform names in shared docs, specs, or tokens
- [ ] Recorded Moonraker traffic and slicing fixtures kept as plain files any platform's tests can read

## Our own engine (D-32): starting now, in parallel
- [x] Alex: licence and timing (question 15): right after the MVP; **MPL-2.0**, clean-room (2026-12-10)
- [ ] Aim: the store build's on-device engine once the scoreboard says its prints are good enough, then a paid store build (D-38); first targets draft previews, quick estimates, bounded-memory slices
- [x] Alex: where our engine's code lives (its own repo or a folder in SlicerKit), before N0; contributions take the CLA either way (D-32) (decided 2026-12-10: `SlicerKit/engines/native`, AGPL-3.0 or commercial)
- [ ] Define the scoreboard bar for "good enough for the store": the fixtures, profiles and test prints our engine must match (D-41)
- [ ] Swap the store build's engine (one engine package for another behind the seam), with Orca kept in the open build and on the hub
- [ ] While integrating Orca (Phase 2b): note what we'd do differently in SlicerKit `docs/native-engine.md`
- [ ] N0 now, in parallel, in Rust; from N1 the default engine for supported plates behind GCodeKit's G-code guard, Orca as the automatic fallback (SlicerKit `native-engine.md`); SlicerKit's native track (N1 draft previews → N2 everyday prints as *Native (Beta)* behind Settings › Experimental → N3 quality → N4 tree supports). Never blocks a Forge phase ([h3ckman/SlicerKit#7](https://github.com/h3ckman/SlicerKit/issues/7))

## Engines everywhere (D-40): right after G1
- [ ] OrcaCore: macOS, Android (arm64-v8a, x86_64) and WebAssembly cases in `build_core.sh` and the release matrix
- [ ] SlicerKit: Android AAR on Maven Central (Kotlin API over `sk_engine.h`), npm package for WebAssembly (JS/TS API); SlicerKit's core and GCodeKit on the Swift SDK for Android
- [ ] Alex: Maven Central (Sonatype) namespace and signing key, and an npm organization, before the first Android and web packages
- [ ] `sk_engine.h` published as a versioned spec with `SlicerKitConformance` as its test
- [ ] **Scoreboard (D-41):** CI publishes conformance and golden results per engine and version as a static page; device timings and memory once real devices run them
- [ ] **Tracing and benchmarks (D-54, [plan](plans/perfkit.md)):** PerfKit, a reusable framework: one trace vocabulary across Swift, Rust and Kotlin; one benchmark harness for tests, the command line and the app; budgets and per-hardware baselines; a generated corpus; developer mode in forge-ios
- [ ] **Repo lines and Rust (D-55, [plan](plans/repo-lines-and-rust.md)):** link spike, component map, one Rust guide, the G-code renderer to sampo-3d, one combined Rust library in the app
- [x] **Docs check ([plan](plans/done/docs-check.md)):** fail on broken links, missing statuses and index mismatches; warn when related docs weren't touched; run before commit with gitleaks; no more log conflicts; learns the layout from `docs/layout.toml` (twelve checks, h3ckman/forge#179)

## Open records (D-41, D-42)
- [ ] `spec/`: prose spec, schemas and changelog for `forge.json`, `slice.json`, `hardware.json`, print records (D-42)
- [ ] Spike S17: does desktop Orca, Prusa or Bambu Studio keep unknown 3MF metadata on re-save?
- [ ] Lossless import of Orca, Prusa and Bambu 3MF projects through SlicerKit
- [ ] Opt-in shared print records: schema in `spec/`, preview and delete, the collection service after the hub's API conventions and the privacy policy (D-41)

## Later: Android and the web apps (after 1.0)
- [ ] Spike S13: Android: Forge's portable packages built with the Swift SDK for Android; one screen with Skip (the engine part is in *Engines everywhere*) ([h3ckman/forge-android#1](https://github.com/h3ckman/forge-android/issues/1))
- [ ] Spike S14: the web: an engine in WebAssembly slicing the cube in a page served by forge-hub; a WebGPU G-code preview
- [ ] Decide each app's UI stack from the spikes; generate Compose and CSS from the same tokens; export strings and icons

## Docs and plans, every repo (D-46)
- [x] Alex: D-46 decided, with no scheduled docs pass (2026-12-10); no session log: `docs/log/`, its rules, template and check removed from every repo (2026-12-13, [h3ckman/forge#115](https://github.com/h3ckman/forge/issues/115))
- [x] Templates in `docs/templates/` (plan, decision, log entry, research, report) ([h3ckman/forge#26](https://github.com/h3ckman/forge/issues/26)); `tools/docs/check.py` (links, length, status lines, finished plans) in each repo's CI, warnings first: forge, forge-android and SlicerKit done (2026-12-10, forge#26); forge-ios (2026-12-11, [h3ckman/forge-ios#28](https://github.com/h3ckman/forge-ios/issues/28))
- [ ] First consolidation: done for forge (`architecture.md` split, Phase 1 plan to `plans/done/`), forge-android (roadmap, log, plans) and SlicerKit (`design.md` split, `plans/`); forge-ios (roadmap, log, plans, the connectors plan kept in `plans/done/`; 2026-12-11, forge-ios#28); SlicerKit's `session-log.md` became `docs/log/2026-12.md` (2026-12-12)
- [x] Docs pass in every session: track-work skill and the agent files of forge, SlicerKit and forge-android done (2026-12-10); forge-ios's `CLAUDE.md` (2026-12-11, forge-ios#28)
- [ ] Turn the check to `--strict` in each repo once it's clean

## Community and upstream track (alongside Phases 1–5)
- [x] License files per D-23 (2026-12-09): AGPL-3.0 for the apps and engine folders, MPL-2.0 for SlicerKit's core, forge's code, and each MPL package in `forge-ios/Packages/`, CC BY 4.0 for `forge/docs/`, GPL-3.0 note on `printer.cfg`
- [ ] Each engine package follows its upstream's conventions from day one: `AGENTS.md`, clang tooling, Catch2, `CONTRIBUTING.md` with DCO (D-22)
- [x] OrcaSlicer fork created: `h3ckman/OrcaCore` (2026-12-09)
- [x] A core-only build per platform in the fork's own CMake (iOS first), published as one release per Orca version with an archive per platform; SlicerKit builds on it; offered upstream once it builds cleanly (SlicerKit SK-21, `orca-fork.md`). PrusaSlicer the same way, before G2, which needs it: [`plans/prusacore.md`](plans/prusacore.md) ([h3ckman/OrcaCore#1](https://github.com/h3ckman/OrcaCore/issues/1), [#4](https://github.com/h3ckman/OrcaCore/issues/4))
- [ ] After SlicerKit 0.1.0 + golden parity, with Alex's OK: small upstream PRs, then a GitHub Discussion with the OrcaSlicer maintainers; PrusaSlicer after G2
- [ ] SlicerKitOrca's iOS build re-expressed in Orca's CMake (`deps-ios.cmake`, iOS toolchain); the patch set keeps shrinking

## Spikes (time-boxed; record results in log/)
| ID | Question | Box | Phase |
|---|---|---|---|
| S4 | Moonraker client in Swift: identify, auth, subscribe, upload with checksum, reconnect | 1 session | 1 |
| S7 | = SlicerKit M0 track A: local engine build from day one; first light on OrcaSlicer 2.4.2, then 2.5.3, as one engine framework; speed/memory on the iPhone 18 Pro; G-code parity with desktop Orca of the same version; CI engine build | 2–3 sessions + build time | 0 → 2a |
| S2 | USDZ → STL units/axes/watertightness; scale accuracy of guided LiDAR capture | 1 session | 4 |
| S8 | Mac `.raw`/`.full` reconstruction from phone captures via iCloud: detail, time, memory, sync delay on Alex's Mac | 1 session | 4 |
| S1 | OrcaSlicer 2.5.x CLI on the Pi (arm64): the `guides/orca-cli.md` recipe (per-job datadir, statistics, progress pipe, limits), timing, temp-file size | 1 session | 5 |
| S3 | OpenSCAD on arm64: native snapshot with Manifold vs openscad-wasm; render times | 1 session | 5 |
| S6 | Claude → OpenSCAD quality on the eval set; best prompt/critique loop | 1–2 sessions | any |
| S9 | OrcaSlicer 2.5 Design-tab kernel (OCCT + SolveSpace) on iOS through SlicerKitOrca: binary size, memory, 3MF recipe round-trip with desktop Orca | 2 sessions | 5 |
| S10 | Foundation Models guided generation → template + parameters: accuracy on the eval set, latency on the floor device | 1 session | 5 |
| S11 | Device budgets: each engine's fixtures on an iPhone 15 Pro (floor) and Alex's iPad; thermal behavior on a long slice | 1 session | 2b |
| S12 | Two engines in one iOS app: symbol isolation, app size, launch time (SlicerKit M2) | 1 session | 2c |
| S13 | Android: portable packages on the Swift SDK for Android; one Skip screen (the engine `.so` through JNI moved to *Engines everywhere*, after G1) | 1–2 sessions | Later |
| S14 | Web: engine in WebAssembly served by forge-hub; WebGPU G-code preview | 2 sessions | Later |
| S16 | Catalogue sources (D-33): official APIs, terms, keys, rate limits, license data per site | 1 session | Before Discover search |
| S17 | 3MF metadata: do desktop OrcaSlicer, PrusaSlicer and Bambu Studio keep a Forge namespace on re-save? (D-42) | 1 session | Phase 2b |
| S18 | iPad USB serial through a USBDriverKit extension (CDC-ACM) to a Marlin board; entitlements; store review (D-39 tier 2) | 2 sessions | After 1.0 |
| S15 | Our engine N0 (D-32): spiral vase mode and walls-only slicing in Rust through `sk_engine.h`; speed, memory, size vs Orca; a vase and a cube shell printed; measurements that set scope and pace (no longer a go/no-go) | A few sessions | Now, in parallel |
