# Landscape: what already exists, what to reuse

_Researched 2026-12-08. Prices and versions change; re-check before committing. Revision 2 adds Mobileraker, Moonraker's API (section H), verified PalmSlice details, and scanning technology (section I). Revision 3 adds a PalmSlice deep dive, including why it moved from PrusaSlicer to OrcaSlicer (section J). Revision 4: the PalmSlice reuse now happens in our separate SlicerKit repo (D-21). Revision 6 (2026-12-09): PalmSlice archived as prior art (SlicerKit owns its build now); OrcaSlicer 2.5's Design tab added to section E. Revision 7 (2026-12-09, night): PrusaSlicer becomes SlicerKit's second engine (D-27); section J notes how SlicerKit answers PalmSlice's two-engine problems; section L covers cross-platform UI options (details in `platforms.md`)._

_The slicer family (history from Skeinforge to Orca's vendor forks, where the algorithms came from, closed and cloud slicers, engines compared) lives in SlicerKit: [docs/slicers](https://github.com/h3ckman/SlicerKit/blob/main/docs/slicers/README.md)._

## TL;DR
- **No single product covers the whole loop** (scan or describe → model → slice → print) for an Ender 3 Pro from an iPhone. The pieces exist separately.
- **Closest wholes:** SimplyPrint (remote printing + browser cloud slicer + app, but no scanning or AI design) and the Bambu/Prusa ecosystems (phone-to-print, but locked to their printers).
- **Every hard piece has a strong engine to reuse:** Klipper + Moonraker (printer control and API), OrcaSlicer's and PrusaSlicer's libslic3r (slicing on the phone; Orca's CLI on the Pi), OpenSCAD + Manifold (parametric CAD), Apple Object Capture (scanning), Apple's on-device Foundation Models (design help on device), Claude (opt-in design reasoning). **Build the glue and the UX; don't build engines.**
- **Fastest fix for the SD-card problem, with zero code:** Klipper + Moonraker + Fluidd on the Pi, upload from OrcaSlicer or Cura, and Mobileraker (+ Companion) on the phone. If staying on Marlin instead: OctoPrint + OctoPod.

---

## A. Platforms covering big chunks

| Product | What it covers | License / cost | Fit |
|---|---|---|---|
| **SimplyPrint** | Cloud printer management via OctoPrint or Klipper (plus native Bambu/Prusa); browser cloud slicer that runs the real PrusaSlicer, OrcaSlicer, Bambu Studio, ElegooSlicer, CrealityPrint, Cura, and Kiri:Moto engines; iOS/Android app; AI failure detection | Commercial. Free tier (small printer count, ~15 cloud slices/month); API access only on higher paid tiers | Closest "remote print + slice" product. No scanning or AI design; cloud-dependent |
| **Obico** | Remote access tunnel, webcam streaming, AI failure detection, iOS/Android app; OctoPrint and Klipper | **Open source**, self-hostable (Docker). Cloud free plan (1 printer, 10 AI hours/month); AI Premium ~$6.99/mo billed annually | Great add-on for failure detection and remote access. Not a slicer or designer |
| **OctoEverywhere** | Remote access, notifications, AI failure detection; OctoPrint, Klipper, Bambu | Freemium | Alternative to Tailscale for remote access |
| **Printago** | Print-farm SaaS; cloud slicing that runs the official OrcaSlicer binary through its CLI | Commercial | Proves the "Orca CLI as a service" pattern |
| **Bambu Lab / Prusa apps** | Phone → print through their clouds. Prusa's app ("EasyPrint") slices on Prusa's servers with a 60-second limit per bed | Free with their hardware | Locked to their printers. UX reference only |
| **SpeakCAD** | Web app: AI + hand tools for functional parts; online slicer with OrcaSlicer profiles; doesn't talk to printers | Commercial web app | Same "describe a functional part" idea, no printer integration |

## B. Mobile apps

| App | What it does | License | Notes |
|---|---|---|---|
| **OctoPod** | Full OctoPrint client: unlimited printers, webcams (MJPEG/HLS), push notifications and Live Activities (needs its free OctoPrint plugin), widgets, Apple Watch, Siri/Shortcuts, remote via OctoEverywhere/Obico | Free, **open source** (github.com/gdombiak/OctoPod) | Best stopgap today. Swift reference implementation for OctoPrint (check its license before reusing code) |
| **Mobileraker** | Klipper/Moonraker client: multiple printers, webcams, macros, console, files, exclude object, job queue. Push notifications via **Mobileraker Companion** (Python service on the Pi; installer or Docker image); iOS Live Activities. Remote via OctoEverywhere/Obico or your own VPN/proxy | Free + supporter in-app purchases. "Source available" under the Mobileraker License v2 (non-commercial use and modification OK; commercial use needs the author's consent). Flutter/Dart; local builds need a separate `mobileraker_pro_pub` repo. ~650 GitHub stars | **Day-one app on the Klipper path** and the best reference for Moonraker client behavior. Not a base to fork for a native Swift app (D-18) |
| **Obico app** | Monitoring/control through Obico | Free + IAP | — |
| **SimplyPrint app** | Status and notifications for SimplyPrint | Free with account | — |
| **EFUGY 3D Slicer** | On-device slicing (STL/OBJ → G-code), toolpath preview, no account | Free | Shows on-device slicing works on iPhone |
| **PalmSlice** (formerly ISlicer) | Open-source SwiftUI iOS slicer. SwiftUI → thin C bridge (`slicer_bridge.h/.cpp`) → **libslic3r** compiled as a static library for arm64 and packaged as an XCFramework (Boost, TBB, CGAL, GMP/MPFR, Qhull, Clipper2, …). Engine: **OrcaSlicer 2.4.2** since 2026-11-07 (PrusaSlicer 2.9.6 before, kept on a branch; why: section J). Orca's ~1,000-printer library as presets; `.ini` import/export; SceneKit viewer with layer preview; exports to Files, the share sheet, OctoPrint, or Moonraker | **AGPL-3.0** (Adam Dickin). 98 commits, Apr–Nov 2026, built with Claude Code; README says real-print testing is ongoing; tested on an Ender-3 S1; targets iOS 16 / Swift 5.9 | Prior art, archived 2026-12-09. Its build scripts and 2.4.2 patch were adapted into SlicerKitOrca with AGPL notices; SlicerKit writes its own engine ABI and Swift layer and doesn't track it (SlicerKit SK-03; D-20 superseded). Section J |
| **Print To 3D**, **3D Printing (Techju)** | Slice on phone + upload to OctoPrint (Print To 3D also Moonraker) | Commercial | Older or limited |

## C. Printer hosts

| Host | What it is | License | Notes for this project |
|---|---|---|---|
| **OctoPrint 2.0** | Python web host. Mature REST + push API, AppKeys authorization flow for apps, huge plugin ecosystem. **2.0 (stable Nov 2026; 2.0.3 released 2026-12-08)** makes printer communication pluggable "connectors" (serial built in; Moonraker and Bambu connector plugins in progress). Requires Python 3.9+. New `X-OctoPrint-Api-Version` header | AGPL-3.0 | **Fallback only (D-03).** Works with the current Marlin today. OctoPi 1.1.0 ships OctoPrint 2.0.3; Pi 4B recommended, Pi 5B compatible; official Docker image `octoprint/octoprint` |
| **Klipper + Moonraker + Fluidd/Mainsail** | Klipper runs motion planning on the Pi and has its own API server (query/subscribe to any printer object, G-code scripts, remote methods callable from Jinja2 macros). Moonraker wraps it in a documented JSON-RPC/HTTP/MQTT API with agents (external extensions), a database, job queue, history, and webcams. `[octoprint_compat]` lets slicers upload as if it were OctoPrint | GPL-3.0 | **Chosen target (D-03).** Supported on the V1.1.5 board (ATmega1284P, Klipper's Ender 3 2018 config). See section H and `guides/print-server.md` Path A |

## D. Slicing engines and running them headless

| Engine | Headless? | ARM64 Linux (Pi) | Verdict |
|---|---|---|---|
| **CuraEngine** | CLI exists, but Cura's settings are Python formulas evaluated by the Cura frontend. The engine reads only defaults, so every derived setting must be resolved by hand | Build from source | Keeps Cura profiles only with lots of glue. **Not recommended** |
| **PrusaSlicer** | Mature, documented CLI (`prusa-slicer --export-gcode --load profile.ini -o out.gcode model.stl`) | No official build. Community ARM AppImage (davidk/PrusaSlicer-ARM.AppImage, recommends Pi 4 with 8 GB), distro packages (Debian, Arch Linux ARM) | **Second engine on device (D-27):** SlicerKitPrusa, PrusaSlicer 2.9.7, after G1. INI vendor bundles |
| **OrcaSlicer** | CLI documented on the orcaslicer.com wiki and in Printago's detailed third-party reference (71 flags, current to 2.5.3; our notes in `guides/orca-cli.md`); used in production by Printago | **Official aarch64 AppImage and Flatpak** since 2.5.x | **First engine (D-06):** libslic3r on the phone (SlicerKitOrca) + CLI on the hub for estimates. Rich Ender 3 Pro profiles and calibration tools |
| **Bambu Studio** | Same CLI as Orca (Orca is a fork) | — | No need |
| **Kiri:Moto** | Browser/JS slicer; everything runs locally; JS slicing APIs | Any (JS) | MIT. Fine for web; weaker FDM results |
| **libslic3r on iOS** | Embedded C++ inside the app (XCFramework + C API) | n/a | **Core of Phase 2** via SlicerKit's engine packages (own repos, D-21, D-28); the Orca build is documented in SlicerKit's `docs/engines/orca-build-notes.md`. AGPL-3.0 for each engine package and every app that embeds one (D-14) |

**Why not "port Cura"?** The hard part isn't the engine binary, it's Cura's settings system. The CLI path forces you to re-implement the settings resolution. Orca/Prusa CLIs take a complete profile and do everything themselves.

## E. Getting a model

| Tool | What it does | License / cost | Role here |
|---|---|---|---|
| **Apple Object Capture** | Guided capture (`ObjectCaptureSession`, iOS 17+) + reconstruction (`PhotogrammetrySession`). Fuses photos with a LiDAR point cloud. On iOS only `.reduced` (<50k triangles) is supported; the Mac goes up to `.full` (<250k) and `.raw` (~30M). On iOS it requires a LiDAR device. Guided captures are generally close to real-world scale | Apple API | Core of the scan flow; see section I and `scanning.md` |
| **Reality Composer Pro 3** | **Now a standalone download, no longer bundled with Xcode** (WWDC26). New AI assistant generates 3D objects/materials from text prompts | Free (Apple) | Asset tool, not an API. Corrects the turntable notes, which said RCP comes with Xcode |
| **ARKit object tracking (iOS 27)** | Track a known physical object using a `.referenceobject` trained in Create ML (`detectionObjects` / `trackingObjects`) | Apple API | The Apple link Alex shared. Not for making models; later AR fit-checks |
| **CADAM** | Open-source text/image → **OpenSCAD** web app (React + openscad-wasm) with parametric sliders | GPL-3.0 | Closest open-source match to the AI design step. Study it |
| **Open Source Text-to-CAD Harness** | Coding-agent harness producing build123d/OpenCascade scripts | MIT | Alternative CAD-kernel path |
| **Zoo Text-to-CAD** | API: text → B-rep CAD (STEP/glTF; STL export) | Free monthly credits, then pay-as-you-go | Optional backend for functional parts |
| **TRELLIS.2** (Microsoft, Dec 2025) | Image → 3D mesh, 4B params | MIT, self-host on a GPU | Organic/decorative path (minis, figurines) |
| **Hunyuan3D 2.x** (Tencent) | Image → 3D | Community license excludes EU/UK/South Korea | Alternative |
| **Meshy / Tripo** | Hosted text/image → 3D with APIs | Commercial | No-GPU option for decorative parts |
| **OrcaSlicer 2.5 Design tab** | Experimental sketch-first parametric CAD inside the slicer (sketch, constrain, extrude, fillet, shell, pattern, threads; STEP import/export); the feature recipe is saved in the 3MF, so a part reopens editable and can be re-dimensioned after slicing. Off by default | AGPL-3.0 (OCCT + SolveSpace inside libslic3r, `SLIC3R_CAD`) | Spike S9: bring it to iOS through SlicerKitOrca for Orca-compatible parametric design |
| **OpenSCAD (+ Manifold)** | Code-CAD. Manifold backend is the default in development snapshots (much faster). Last stable release is still 2021.01 | GPL-2.0+ | Render engine for LLM-written models. Use a recent snapshot |

## F. AI providers

| Option | Notes |
|---|---|
| **Claude via Anthropic API** | What Alex already uses for OpenSCAD design and slicing help. Code + vision (critique renders). |
| **Claude in Microsoft Foundry** | GA since 2026-06-29. Hosted on Azure with Azure auth, billing, governance, and a US data zone; works with the Anthropic SDK/Messages API. Azure-native path to Claude. Use a personal subscription, separate from any work tenant. |
| **Azure OpenAI** | Pluggable behind the same provider interface if wanted. |
| **Apple Foundation Models (iOS 27)** | On-device model gains image input; Private Cloud Compute model; can front cloud models such as Claude or Gemini via the `LanguageModel` protocol. Good for cheap on-device extraction (e.g., pull dimensions out of a description). Keep API keys on the hub, not in the app. |

## G. Notes on the references Alex shared

1. **Apple, "Using a reference object with ARKit in iOS"**: object *tracking* (iOS 27+) with `.referenceobject` files trained in Create ML, loaded via `ARReferenceObject(archiveURL:)` into `ARWorldTrackingConfiguration.detectionObjects` / `.trackingObjects`. It doesn't create printable models. Later idea: scan an object in-app → train a reference object on the Mac → AR overlay of a designed accessory on the real object to check fit before printing.
2. **octoprint.org/download**: OctoPi 1.1.0 + OctoPrint 2.0.3. Pi 4B recommended; Pi 5B compatible. Docker image, `octoprint_deploy`, and manual install options.
3. **OctoPrint REST API**: now the fallback integration surface (only if we stay on Marlin). Auth: `X-Api-Key` or `Authorization: Bearer`. Clients should implement the AppKeys workflow first. Upload with `POST /api/files/local` (multipart) and `select`/`print` flags; job, printer, and push APIs.
4. **config.yaml `slicing`**: only toggles OctoPrint's slicer framework and default slicer/profile. Actual slicing needs a slicer plugin (historically CuraEngine Legacy/Slic3r plugins), which lag modern engines. **We slice in the hub instead.**
5. **Community manual-install guide**: dated (Python 3.7–3.10, Bullseye, OctoPrint 1.4.x examples). OctoPrint 2.0 needs Python 3.9+. Use the Docker image or OctoPi 1.1.0 instead; the venv concept still applies.
6. **JS client library**: browser-oriented (needs jQuery, lodash, SockJS). Not usable from native Swift; a good reference for call patterns. The push socket needs an `auth` message.
7. **OctoPod**: free, open-source iOS client for OctoPrint. Only relevant on the Marlin fallback path; Mobileraker fills this role on Klipper.
8. **Fluidd**: free, open-source (GPL-3.0) Klipper web UI; responsive, multi-printer, Docker images; installable with Klipper and Moonraker via KIAUH (Forge's `infra/pi` installs it directly, D-34). Part of the Klipper path.
9. **Turntable notes (earlier session)**: fold in as "Turntable mode" (fixed camera, one shot per 15° click, 24 per ring). That path loses metric scale, so keep the caliper-scaling step. Two more takeaways: the fit-test idea (clearance coupons) becomes a per-printer **calibration profile** that feeds design tolerances; and Reality Composer Pro is now a separate download.
10. **mobileraker.com**: free Klipper app for iOS and Android; push notifications via Mobileraker Companion; Live Activities on iOS; remote access via OctoEverywhere/Obico (may need a subscription) or your own proxy/VPN; local-first, opt-out telemetry; "source available"; optional supporter package. → Day-one app (D-18).
11. **github.com/Clon1998/mobileraker**: Flutter/Dart, Mobileraker License v2 (non-commercial), ~3k commits; building it needs a separate `mobileraker_pro_pub` repo and Firebase setup; the Companion lives in its own repo. → Reference for Moonraker usage, not a base for a native app.
12. **Moonraker docs**: the API the app and hub target. See section H.

## H. Klipper + Moonraker as an integration platform (why D-03 changed)
- **Transports:** JSON-RPC over the primary WebSocket (`/websocket`); most methods also over HTTP and MQTT; a Unix socket; a "bridge" socket straight through to Klipper's API server. File upload/download is HTTP-only.
- **Identify + auth:** `server.connection.identify` with a client type (web, mobile, desktop, display, bot, agent, other). Untrusted clients send a JWT (Bearer) or `X-Api-Key`. `access/login` issues a 1-hour token + refresh token. One-shot tokens (5 s, single use) cover clients that can't set headers.
- **Live state:** `printer.objects.subscribe` → `notify_status_update` pushes for any Klipper printer object (documented in Klipper's Status Reference).
- **Files:** `POST /server/files/upload` with `print=true` and an optional SHA-256 checksum (mismatch → 422); `GET /server/files/{root}/{filename}` to download.
- **Jobs:** `printer.print.start/pause/resume/cancel`, a job queue, history; `printer.emergency_stop` (a queued `M112` isn't immediate).
- **App storage:** database namespaces (a few are read-only to clients).
- **Extensions (agents):** an external process identifies as `agent` and can (1) expose its own JSON-RPC methods that other clients call through `server.extensions.request`, (2) broadcast events with `connection.send_event`, and (3) register remote methods that Klipper G-code macros call. Agents are currently the only official way to extend Moonraker; this is how forge-hub plugs in (D-05).
- **Klipper underneath:** API server over a Unix socket (`objects/query`, `objects/subscribe`, `gcode/script`, `register_remote_method`). Macros are Jinja2 templates with state via `SET_GCODE_VARIABLE`. Behavior changes are config edits, not firmware rebuilds.
- **Versioning:** `server.info` reports `api_version` (1.0.0 at the time of writing).

**Compared with Marlin:** Marlin speaks serial G-code only; every integration goes through a host (OctoPrint) that parses text responses, and firmware features need a rebuild and reflash. Marlin's advantage is standalone printing without a Pi. Full comparison in `decisions/README.md` D-03.

## I. Scanning technology (details in `scanning.md`)
- **LiDAR** (rear): 256×192 depth map interpolated from ~576 laser points. Scale and coarse shape, not detail.
- **Photogrammetry** (rear cameras): where the detail comes from.
- **Object Capture** fuses both on the phone, but reconstructs only at `.reduced`. Lower levels lean on texture/normal maps that a printer ignores. The Mac's `.raw`/`.full` turns photo detail into geometry.
- **TrueDepth** (front): accurate at very close range (vendor figures ~15–30 cm). Used by some third-party apps, not by Object Capture.
- **Structured-light desktop scanners** (e.g., Creality's CR-Scan line): the hardware route for minis and fit-critical small parts.

## J. PalmSlice (prior art; reviewed 2026-12-08, archived 2026-12-09)
_Kept for history. Forge and SlicerKit no longer depend on it: its full history is archived as a git bundle outside the repos, its build scripts and 2.4.2 patch were adapted into SlicerKitOrca with AGPL notices, and what we learned lives in SlicerKit's `docs/engines/orca-build-notes.md` (SK-03, D-20 superseded)._

**Basics:** by Adam Dickin, AGPL-3.0. 98 commits from 2026-04-12 ("Initial commit of working slicer on ios") to 2026-11-25, built with Claude Code (commits carry Claude co-author trailers). Branches: `main`, `orcaslicer`, `PrusaSlicerVersion`. Targets iOS 16, Xcode 16, Swift 5.9 (XcodeGen project). Hardware-tested on an Ender-3 S1. A build has been uploaded to App Store Connect.

**Timeline**
| Date | Change |
|---|---|
| 2026-04-12 | First working slicer on iOS (PrusaSlicer's libslic3r) |
| 2026-09-22 → 10-22 | PrusaSlicer printer library imported; libslic3r updated to PrusaSlicer 2.9.6 (10-21); every slice based on PrusaSlicer vendor presets, lossless `.ini` conversion, All Settings screen (10-22) |
| 2026-10-29 | Plan: multi-tool printing, Snapmaker U1, ColorMix, color painting (`Plans/u1_colormix.md`) |
| 2026-10-31 | Multi-tool + U1 shipped on PrusaSlicer using a hand-ported U1 profile ("untested on hardware"); Moonraker uploads; G-code thumbnails |
| 2026-11-07 | Engine swapped to OrcaSlicer 2.4.2 (commit `9c2bd18`) |
| 2026-11-11 | ColorMix restored by porting PrusaSlicer 2.9.6's Full Spectrum code into Orca's libslic3r (patch) |
| 2026-11-25 | Full Orca printer library (~1,000) in the picker; App Store assets |

**Why it moved from PrusaSlicer to OrcaSlicer.** The commit says *what* changed but states no reason. The plan docs and changelog show the cause:
1. The next goal was multi-color printing on the **Snapmaker U1** (a 4-toolhead tool changer). PrusaSlicer has no U1 profile (its Snapmaker bundle "stops at J1/A-series/Artisan"); OrcaSlicer ships one. Snapmaker's own slicer, Snapmaker Orca, is an OrcaSlicer fork.
2. On PrusaSlicer, U1 support meant generating a vendor bundle from Orca's U1 JSON profile and translating its start/end/tool-change G-code from Orca's macro language to PrusaSlicer's. That shipped on 10-31, still untested on hardware, and would have been a permanent maintenance burden.
3. Running Orca as a **second** engine beside PrusaSlicer had already been ruled out (10-29 handoff): duplicate `Slic3r` symbols when linking both, a second build chain, and a settings layer keyed on PrusaSlicer names.
4. So a week later they **replaced** PrusaSlicer with OrcaSlicer 2.4.2 outright. Listed gains: native U1 profile, Orca's per-printer default qualities and filaments (e.g., 15 qualities for the U1, 2 for the Ender-3 S1), Orca's 1,001-printer vendor library, new import formats (DRC, PLY, USD/USDZ). Listed costs: ColorMix (PrusaSlicer-only; ported back four days later) and painting limited to 16 tools. PrusaSlicer `.ini`/3MF files still import through a Prusa → Orca key translation; the PrusaSlicer build is preserved on `PrusaSlicerVersion`.

In short, they followed the printer they were targeting. For us it's neutral to good: our engine choice was already OrcaSlicer (D-06), and an Ender 3 Pro on Klipper is mainstream Orca territory.

**Their reasons against two engines, and SlicerKit's answers (rev 7, D-27):** duplicate symbols → each engine is its own dynamic framework that exports only its entry symbol, so two libslic3r forks never meet at link time (SlicerKit SK-22; verified in spike S12 before Forge relies on it); a second build chain → each engine has its own repo, scripts, and CI, sharing only the recipe's shape; a settings layer keyed on one slicer's names → each engine resolves its own settings and publishes its schema, and only a small set of common settings is mapped across (SlicerKit's `docs/engines.md`).

**Build pipeline (adapted into SlicerKit's `engines/orca/scripts/`, SK-03).** macOS + full Xcode + Apple silicon + Homebrew. `./build.sh` runs 18 idempotent steps:
- ios-cmake toolchain.
- Clone OrcaSlicer at `ORCA_TAG` and apply `patches/orcaslicer_ios.patch` + shims.
- Shared deps: zlib, libpng, Boost (20–40 min), oneTBB, expat, GMP (pure C), MPFR, CGAL 5.6.2 headers (not Homebrew's 6.x), cereal, Qhull.
- Orca-only deps: Eigen 5, NLopt, libnoise, draco, libjpeg-turbo.
- libslic3r (~10 min, GUI off, `SLIC3R_IOS` on) → XCFramework.
- Orca vendor profiles (~12,000 JSON files, generated, not committed).

`build_device.sh` mirrors this for device builds. Upstream hardcodes sources at `~/ios-sources` and sysroots at `~/ios-sysroot-{sim,dev}` in `scripts/common.sh` (which also holds `ORCA_TAG`); SlicerKitOrca's adapted scripts use one sysroot per slice under `~/Development/SlicerKit-deps/orcaslicer` instead. Boost ABI defines must match between libslic3r and the bridge: PalmSlice compiles the bridge inside its app target (libslic3r's defines, ~13 sysroot header paths) and links each static library by hand, and `scripts/11_xcframework.sh` packages only `libslic3r.a`. SlicerKitOrca compiles the bridge into one prebuilt binary instead (D-21). Signing uses a gitignored `project.local.yml`.

**C bridge (`slicer_bridge.h`, ~74 functions):**
- Lifecycle: `slicer_create/destroy`.
- Presets and settings: `slicer_presets_load`, `slicer_apply_preset`, `slicer_apply_settings`, `slicer_get_setting`, `slicer_setting_info`, `slicer_check_slice_config`.
- Models: `slicer_import_model_file`, `slicer_add_model_object`, transforms, modifiers, per-object settings.
- Slicing: `slicer_slice_with_progress`, `slicer_cancel`.
- Output: `slicer_export_gcode`, `slicer_export_project_3mf`, `slicer_print_stats`, thumbnails.
- Multi-tool extras: wipe tower, painting, color mixing.
- Diagnostics: `slicer_last_error`, `slicer_path_conflict`.

**Watch-outs:** the Orca port is a month old and carries a large iOS patch (including the ported ColorMix). Upstream focus is multi-color and the App Store, not single-extruder polish. It targets iOS 16/Swift 5.9, so our Swift 6 layer is new work. Orca 2.5.x is out; upgrading means rebasing the patch. (For us: SlicerKitOrca ports its own patch series to 2.5.3; see its `patches/README.md`.)

Sources: commit https://github.com/adickin/PalmSlice/commit/9c2bd18fb52d467de5c526426088999a73ad0f1c and the repo's `CHANGELOG.md`, `Plans/u1_colormix.md`, `Plans/u1_colormix_handoff.md`, `BUILDING.md`, `LICENSE.md`, `app/PalmSlice/slicer_bridge.h`.

## K. Other OrcaSlicer-engine frontends (found 2026-12-09)
Several 2026 projects put OrcaSlicer's engine behind a new frontend. None replaces Forge, but each is worth reading before building the matching piece.

| Project | What it is | How it uses the engine | Worth reading for |
|---|---|---|---|
| **Orca Slicer Mobile** (SvenCarstensen; formerly "Bambu Studio for iPad", then "Open Bamboo Slicer") | Free iPad slicer with a Flutter UI; Android planned; early snapshot 0.4.0 (2026-12-05), TestFlight beta; Bambu LAN focus | OrcaSlicer **2.5.3** C++ engine compiled for iPadOS behind a C ABI/JSON bridge; upstream submodules unchanged, iOS adjustments generated at build time (`scripts/build_engine.py`, `prepare_sources.py`); AGPL-3.0 | **SlicerKitOrca:** an independent iOS port already on 2.5.3; read its build-time source adjustments when porting our patch series to 2.5.3 (M0) |
| **CubbySlicer** (JoshTheDerf) | Browser slicer that follows Orca's UI; Moonraker filament sync; Orca 2.5 Python plugins via Pyodide | OrcaSlicer 2.5.0 (and preFlight) compiled to WebAssembly (`orcaslicer-wasm`); AGPL-3.0-or-later | Its engine contract doc; a settings UI that mirrors Orca's |
| **PocketSlice** (westfrost) | Self-hosted PWA ("Bambu Handy for Voron"): upload from the phone, slice with your own Orca presets, send to Moonraker, control the print | Orca CLI in Docker; flattens `inherits` from Orca's `user/` + `system/` folders; parses G-code metadata | **forge-hub:** preset flattening, CLI runner, Moonraker client |
| **orclipper** (sebastianowy) | Self-hosted web UI: STL/3MF/SCAD in, Orca CLI, G-code to Moonraker; in-browser OpenSCAD with live preview; G-code layer viewer | Orca CLI | **Design loop:** SCAD → Orca CLI → Moonraker in one flow |
| **FarmSlicer** (cinderblock) | Upload a model, pick Orca profiles, get G-code | libslic3r linked into a Rust server and also compiled to WebAssembly; Orca vendor profiles with inheritance resolved server-side | Another way to embed libslic3r; profile resolution |
| **web-slicer** (clement-songis) | Multi-user browser slicer aiming at Orca parity (858 parameters, 21 tabs, 11,895 system presets), sends to Moonraker | Wraps libslic3r | How Orca's settings are organized, for Forge's slice screen |
| **PancakeSlicer** (ZimengXiong) | Self-hosted web UI with non-planar slicing; Docker (amd64/arm64) and desktop | OrcaSlicer C++ engine | An arm64 Docker packaging of the engine, relevant to the Pi |

## L. Cross-platform UI options (checked 2026-12-09)
For Android and the web after Forge 1.0 (D-29). Decision and rules: `platforms.md`.

| Option | Status | Fit for Forge |
|---|---|---|
| **Swift SDK for Android** | Official since Swift 6.3; Kotlin/Java interop through swift-java | Shared Swift logic (portable packages); UI stays Jetpack Compose |
| **Skip** | Free and open source since January 2026; SwiftUI → Jetpack Compose | Simple screens maybe; not the 3D canvas |
| **Kotlin + Compose Multiplatform** | Compose for iOS stable (1.8.0), for web Beta (1.9.0) | Not on iOS (would replace SwiftUI); possible for Android + web together |
| **Swift for WebAssembly** | Official SDKs since Swift 6.2 | Pure logic in the browser |
| **Flutter / React Native** | Mature | No: not SwiftUI-native; Orca Slicer Mobile (section K) chose Flutter |
| **Engines in WebAssembly** | OrcaSlicer 2.5 already compiled to WebAssembly (CubbySlicer, FarmSlicer in section K) | A web slicer is feasible; memory and threading limits apply |

## Licensing cheat sheet
- **AGPL-3.0:** OctoPrint, OrcaSlicer, PrusaSlicer (libslic3r), CuraEngine. Running them unmodified as separate processes on your own Pi is fine. If you modify one and offer it over a network, you must share those modifications. Embedding libslic3r in an iOS app makes the app AGPL, which conflicts with App Store terms. **Our iOS app embeds it via SlicerKit's engine packages → AGPL-3.0 (D-14).** PalmSlice is AGPL-3.0 too.
- **Source-available, non-commercial:** Mobileraker (Mobileraker License v2).
- **GPL-3.0:** Klipper, Moonraker, Fluidd, CADAM. **GPL-2.0+:** OpenSCAD (invoke as a CLI).
- **MIT / BSD / Apache:** Kiri:Moto (MIT), TRELLIS.2 (MIT), Manifold (Apache-2.0), BOSL2 OpenSCAD library (BSD-2-Clause), build123d/CadQuery (Apache-2.0).
- Our own code: all repos are public; the engine packages (SlicerKitOrca, SlicerKitPrusa) and the app are AGPL-3.0; SlicerKit's engine-neutral core is proposed MIT; standalone packages (GCodeKit, CaptureKit, PrinterKit, ProjectFormat) are MIT (D-14, D-23). SlicerKitOrca's build scripts and 2.4.2 patch adapted from PalmSlice keep its AGPL-3.0 notice (SlicerKit SK-03).

## Sources
- OrcaSlicer Design tab: https://www.orcaslicer.com/wiki/design/design_tab · 2.5.0 release notes: https://www.orcaslicer.com/wiki/releases/release_2_5_0.html
- OctoPrint download: https://octoprint.org/download/
- OctoPrint 2.0.0rc1 notes (connectors, Python 3.9+): https://octoprint.org/blog/2026/04/27/new-release-candidate-2.0.0rc1/
- OctoPrint 2.0 stable coverage: https://stack-archive.com/blog/octoprint-2-bambu-lab-connector-plugin-local-control-2026
- OctoPrint API general (auth, versioning, CORS): https://docs.octoprint.org/en/dev/api/general.html
- OctoPrint files API: https://docs.octoprint.org/en/main/api/files.html · Push API: https://docs.octoprint.org/en/dev/api/push.html
- OctoPrint AppKeys plugin: https://docs.octoprint.org/en/dev/bundledplugins/appkeys.html
- OctoPrint config.yaml (slicing): https://docs.octoprint.org/en/main/configuration/config_yaml.html#slicing
- OctoPrint JS client: https://docs.octoprint.org/en/main/jsclientlib/index.html
- OctoPrint manual install guide (dated): https://community.octoprint.org/t/setting-up-octoprint-on-a-raspberry-pi-running-raspberry-pi-os-debian/2337
- OctoPrint Moonraker connector (WIP): https://github.com/OctoPrint/OctoPrint-MoonrakerConnector
- OctoPod: https://apps.apple.com/us/app/octopod-for-octoprint/id1412557625
- Fluidd: https://github.com/fluidd-core/fluidd · Slicer uploads via `[octoprint_compat]`: https://docs.fluidd.xyz/features/slicer-uploads/
- Klipper features/benchmarks: https://www.klipper3d.org/Features · Bootloaders: https://www.klipper3d.org/Bootloaders.html
- Klipper Ender 3 2018 config (ATmega1284P): https://github.com/Klipper3d/klipper/blob/master/config/printer-creality-ender3-2018.cfg
- SimplyPrint: https://simplyprint.io/ · pricing: https://simplyprint.io/pricing
- Obico: https://www.obico.io/ · server: https://github.com/TheSpaghettiDetective/obico-server
- Mobileraker: https://apps.apple.com/us/app/mobileraker/id1581451248
- EFUGY: https://efugy.com/ · PalmSlice: https://github.com/adickin/PalmSlice
- CuraEngine CLI formula caveat: https://community.ultimaker.com/topic/42462-settings-to-reduce-size-of-g-code/
- OrcaSlicer CLI: https://www.orcaslicer.com/wiki/cli/cli_mode · 2.5.0 release (aarch64): https://www.orcaslicer.com/wiki/releases/release_2_5_0.html
- Printago Orca CLI guide: https://printago.io/blog/orca-slicer-cli-reference · full flag reference (current to 2.5.3): https://printago.io/slicer-cli/orca
- Other Orca-engine frontends (section K): https://github.com/SvenCarstensen/Orca-Slicer-Mobile · https://github.com/JoshTheDerf/cubbyslicer · https://github.com/westfrost/PocketSlice · https://github.com/sebastianowy/orclipper · https://github.com/cinderblock/FarmSlicer · https://github.com/clement-songis/web-slicer · https://github.com/ZimengXiong/PancakeSlicer
- PrusaSlicer ARM AppImage: https://github.com/davidk/PrusaSlicer-ARM.AppImage
- Kiri:Moto: https://github.com/GridSpace/grid-apps
- Object Capture detail levels: https://developer.apple.com/documentation/realitykit/photogrammetrysession/request/detail
- Creating 3D objects from photographs: https://developer.apple.com/documentation/realitykit/creating-3d-objects-from-photographs
- ModelIO MDLAsset export: https://developer.apple.com/documentation/modelio/mdlasset/export(to:)
- Reality Composer Pro 3 (WWDC26): https://developer.apple.com/videos/play/wwdc2026/280/
- ARKit reference objects on iOS: https://developer.apple.com/documentation/visionos/using-a-reference-object-with-arkit-in-ios
- CADAM: https://github.com/Adam-CAD/CADAM
- Zoo Text-to-CAD: https://zoo.dev/docs/developer-tools/api/ml
- TRELLIS.2 and open 3D models: https://app.cinevva.com/guides/ai-3d-model-generation-timeline-2026
- OpenSCAD Manifold default: https://lists.openscad.org/empathy/thread/TMJEJCZINIJNYJX2YF7IDNBAPQY66KIF
- Claude in Microsoft Foundry: https://claude.com/changelog/claude-in-microsoft-foundry-generally-available
- iOS 27 Foundation Models: https://developer.apple.com/wwdc26/guides/ios/
- SpeakCAD overview (incl. Prusa EasyPrint): https://speakcad.com/blog/best-3d-printing-apps-for-iphone-and-android-2026
- Mobileraker: https://mobileraker.com · repo: https://github.com/Clon1998/mobileraker · Companion: https://github.com/Clon1998/mobileraker_companion
- Moonraker docs: https://moonraker.readthedocs.io/en/latest/ · client API: https://moonraker.readthedocs.io/en/latest/web_api/ · extensions/agents: https://moonraker.readthedocs.io/en/latest/external_api/extensions/
- Klipper API server: https://www.klipper3d.org/API_Server.html · Status reference: https://www.klipper3d.org/Status_Reference.html
- Scanning sources: see `scanning.md`.
