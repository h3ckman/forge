# Strategy review: what to change in the structure now

_2026-12-10 (h3ckman/forge#18). Frozen report. Proposals for Alex to accept, change, or drop. The accepted ones become decisions (new D-files or updates), and this report stays as the record of why. Market facts: [`research/market-gaps.md`](../research/market-gaps.md). (unverified) marks single-source claims._

**Starting point:** on-device slicing alone stopped being rare in 2026 (three hobby iOS Orca ports), and OrcaSlicer upstream neither builds mobile nor rejects it. Forge's lasting edge has to come from what the others are structurally bad at: **reaching any printer**, the **shared engine layer**, and the **record that joins idea, model, slice, and print**. Ten proposals follow, ordered by how much it costs to wait. The first two get more expensive every week the app binds more code to today's shapes.

## P1 · Printers: from "a Klipper app" to "any printer, best on open ones" (do now)
**Why now:** `PrinterKit` is Moonraker-shaped. `PrinterHost` exposes `objectNames`, `queryObjects`, Klipper lifecycle events, Moonraker file roots, and a `runGCode` that "returns when Klipper has finished". `PrinterState`'s fields follow Klipper's object reference. Only two app files (`PrinterStore`, `PrinterView`) use those types today, so this is the cheapest it will ever be to change.

**The facts that change the picture:**
- **A Pi isn't the minimum any more.** Many printers ship Klipper with Moonraker on board: Qidi (X-Max 3, Plus 4, Q1 Pro), Sovol (SV06 Ace, SV07, SV08), Elegoo's Neptune 4 series, and the Snapmaker U1 (modified Klipper, Moonraker and Fluidd, published under GPL in March 2026). Creality's K1/K2 run Klipper behind their own WebSocket (port 9999); Moonraker needs root or a community build (unverified). **Forge's Moonraker code already reaches all of them with no setup**, but the docs and onboarding talk as if it means "build a Pi".
- **The market is closed at the top:** Bambu had about 37% of entry-level shipments in 2025, and the top four (Bambu, Creality, Elegoo, Anycubic) had 87–88% in 2026 (CONTEXT). Bambu allows third parties only through Bambu Connect, or through LAN-only Developer Mode (MQTT, FTPS, camera; no cloud).
- **Other local APIs exist:** PrusaLink (official OpenAPI; MK4, Core One, Mini, XL), OctoPrint (any Marlin printer plus a host), Elegoo SDCP (Centauri Carbon WebSocket on port 3030 with UDP discovery, documented by the community; the CC2 uses MQTT instead).
- **Printers with no network at all:** Android can drive USB serial directly (`usb-serial-for-android`, MIT; OctoPrint even runs on Android through octo4a). iPadOS 16+ allows a USBDriverKit extension inside the app, but Apple ships no serial sample and we found no 3D-printing app that did it. ESP3D-style Wi-Fi boards add a network to a Marlin board for a few dollars.

**Proposal, tiered by setup cost:**
| Tier | Setup | Connectors | Covers |
|---|---|---|---|
| 0 | None | **Export:** Files, a USB-C SD-card reader, the share sheet, AirDrop. Records the hardware snapshot anyway | Every printer, from first launch |
| 1 | Printer on Wi-Fi | **Moonraker** (stock Klipper printers, any Pi), **OctoPrint**, **PrusaLink**, **Elegoo SDCP**, **Bambu LAN** (Developer Mode only, opt-in, never bypassing Bambu's authorization) | Most networked printers |
| 2 | A cable or a $5 board | **USB serial** (Android first; iPad DriverKit as a spike), ESP3D | Older Marlin printers |
| 3 | A host | `infra/pi` (Klipper on a Pi), presented as an **upgrade** ("make your Ender a Klipper printer"), not a prerequisite | People who want the best experience |

**Model changes in `PrinterKit` (MPL):**
- **A small core every connector implements:** connect and disconnect, a state stream, `capabilities`. Plus **capability protocols** a connector adopts only where they're real: `FileUploading`, `JobControlling`, `EmergencyStopping`, `TemperatureControlling`, `GCodeConsole`, `MacroRunning`, `Webcams`, `ExcludingObjects`, `MaterialSystem` (AMS, CFS, MMU), `JobHistory`. The UI shows what the capabilities allow, so the Printer tab degrades gracefully, from full Klipper down to "export only".
- **A neutral `PrinterSnapshot`:** heaters as a list with roles (nozzle *n*, bed, chamber), job and progress, position, fans, material slots, and a `vendorRaw` escape hatch. Klipper object names stay inside the Moonraker connector, and the macro and console UI uses `GCodeConsole` and `MacroRunning`.
- **Three things a "printer" record joins and currently blurs:** the **machine definition** (bed, kinematics, G-code flavour, from the engine's profile), the **connection** (connector plus address plus credentials in the Keychain), and the **hardware snapshot** (`hardware.md`). Discovery fills in the first: Moonraker's `axis_maximum`, PrusaLink's printer type, or Bambu's model can pick the Orca profile automatically.
- **Discovery:** Bonjour/mDNS (Moonraker, OctoPrint, PrusaLink), SSDP (Bambu), UDP probes (SDCP).
- **Safety stays per capability:** D-17's preflight asks only for what the connector can check, and E-stop shows only when `EmergencyStopping` is immediate. A queued `M112` doesn't count (rule in `CLAUDE.md`).
- **A printer conformance kit,** like `SlicerKitConformance`: a recorded-session mock per connector plus shared tests. Each new connector then becomes a self-contained contribution.

**Decisions affected:** D-04 (Moonraker first → connectors and capabilities), D-03 (the Pi becomes the upgrade path), D-36 (already requires that the app works without the Pi; this makes it true), D-17 (preflight per capability). Watch-out: Bambu has threatened legal action against a fork that re-enabled access. Use only the official Developer Mode, keep the connector separate and opt-in, and never ship code that defeats authorization.

## P2 · Make OrcaCore *the* libslic3r distribution (do now)
Nobody publishes prebuilt Orca or Prusa cores per platform, and every port rebuilds Boost, TBB and CGAL alone (`market-gaps.md` §1). OrcaCore already has one recipe and one release per Orca version.
- **Publish where developers look:** SwiftPM binary targets (planned); an **Android AAR on Maven Central** (NDK arm64-v8a and x86_64, 16 KB pages; SlicerKit's roadmap already has the Android spike); **npm** for a WebAssembly build. Bring the Android and WASM archives forward: they cost little on top of the recipe, and nobody else ships them.
- **Turn `sk_engine.h` into a published spec** (versioned, CC BY in `spec/`, with `SlicerKitConformance` as its test). Invite OrcaPad, Orca Slicer Mobile and SliceBeam to use the ABI. Each maintains its own bridge today, so a shared one saves them work, and their adoption is free distribution for SlicerKit.
- **Keep the upstream offer small and regular:** one platform-scoped commit at a time, starting with the `deps` and CMake changes that don't touch desktop code. #8406 shows upstream has never been offered something mergeable.

## P3 · A public slicing scoreboard (next)
Turn the conformance and golden tests into **published results** per engine and version: the same fixtures, normalised G-code statistics, time and filament estimates against the desktop CLI, and later timings and memory on real devices. It draws contributors (a public test suite to improve against), keeps us honest, and is the **oracle the native engine needs** (D-32): native versus Orca, measured automatically on every commit.

**Crowdsourced print validation (opt-in):** Forge's records already join slice, hardware and outcome. A user who opts in could share an anonymised record (profile hashes, settings, printer, outcome, photo). That answers D-32's biggest unknown ("there's one printer") and feeds better default profiles and honest ETAs. It must stay strictly opt-in (D-24), and the shared schema goes in `spec/`.

## P4 · The native engine: licence it MPL-2.0 and aim it where it wins (decide before S15)
- **Licence:** D-32 recommends "permissive (MIT or Apache-2.0)". **MPL-2.0 fits better**: it matches SlicerKit's core, includes a patent grant, keeps improvements to our files shared (the "some protection" Alex wants), still lets closed apps and App Store builds embed it (Firefox for iOS is MPL), and contains no AGPL code. Clean-room discipline stays the same.
- **First targets, where libslic3r structurally can't follow:** instant draft previews while dragging a setting, quick time and filament estimates for Discover's "fits your printer", and streaming slices with bounded memory for huge models on phones. Leave final G-code to Orca until the scoreboard (P3) says otherwise.
- **The payoff:** an App Store build whose on-device engine is native (D-38 route 1), with Orca slicing kept in the open build and on the hub.

## P5 · The project format as an open standard (next)
Put `forge.json`, `slice.json` and print records in `spec/` (D-29 already plans this), and **also write the provenance into the 3MF's metadata**, so a project opened in desktop Orca or Prusa keeps its history. Whether they preserve unknown metadata on re-save still has to be checked. Import Orca, Prusa and Bambu 3MF projects losslessly. Openness is the selling point: "your files, your history, in any slicer". It's the opposite of the vendor clouds.

## P6 · How money could come in (keep D-38; add three routes)
D-38 stands: the AGPL app stays free; services, support and the brand can be charged for. Additions:
1. **Hosted conveniences**, ranked by how much users will pay for them: remote access without Tailscale (a relay), push without a hub, backup and sync of project records, heavy cloud slicing or repair for models too big for the phone, AI design credits. Each is optional behind a seam (D-38 already requires this).
2. **Hardware kits:** a pre-flashed Pi image or kit, or a USB or Wi-Fi bridge for Marlin printers (tier 2–3 in P1). Selling GPL software on hardware is fine with the source offered. This is the one revenue line that also removes the setup overhead.
3. **A store build on the native engine** (P4) as the paid or subscription app, while the open AGPL build with Orca stays free.

**Protection, realistically:** AGPL stops closed clones of the app but not free rebuilds. The real moats are the **name and trademark** (an "ObjectForge" app is already on the App Store), the hosted services, and being the project others build on (P2, P3). Pick the name soon (D-23).

## P7 · Contributors and developer users (next)
- **Easy entry points:** printer connectors (P1, each with a mock and conformance tests), printer profiles and calibration data, translations, scoreboard fixtures.
- **Publish PrinterKit on its own soon,** not "later" (D-23): we found no multi-vendor printer library for Swift. Pair it with GCodeKit as "Swift packages for 3D printing".
- **Forge's own "good first issue" labels** on GitHub, and a `CONTRIBUTING.md` per repo explaining the DCO (libraries) versus the CLA (apps). The track-work skill already structures the issues.

## P8 · Platform order: bring Android's engine forward, not the app (adjust D-29)
iOS has three competing Orca ports, while Android has one stale one (SliceBeam), plus USB serial, which iOS lacks. Keep the Android *app* after 1.0, but bring forward **OrcaCore's Android archive and SlicerKit's core built with the Swift SDK for Android** (P2), so a Compose app later only needs a UI. Re-check the order at G1. If the iOS ports mature quickly, Android could be where Forge leads.

## P9 · Things no competitor does, to keep in sight
Several are already in the docs. Listed so they shape the models now:
- **Closed loop:** outcome, photo and rating at the end of a print, joined to the slice, then used for ETA drift ("usually 8% over") and profile hints (`ux-landscape.md`).
- **Scan to fit:** scan the object a part attaches to, then design against it (`scanning.md`).
- **Preflight with the camera** (D-17).
- **App Intents and Shortcuts:** "slice the latest iteration and send it to the Ender" as one Siri or Shortcuts action, which only an on-device slicer can do.
- **Apple Intelligence filling template parameters on the device** (`design-pipeline.md`).

## P10 · Speed: what can run in parallel
G1 (first OrcaCore and SlicerKit releases, the app on published versions) stays the critical path. Independent of it, each in its own session and repo:
1. P1's `PrinterKit` refactor (forge-ios; app code is small today).
2. OrcaCore's Android and WASM archives (OrcaCore, SlicerKit).
3. `spec/` schemas for the project format and `sk_engine.h` (forge, SlicerKit).
4. One tier-1 connector at a time after the refactor (PrusaLink or OctoPrint first: official documented APIs, no legal risk).

## Asks for Alex
| # | Decide | Becomes |
|---|---|---|
| P1 | Connectors and capabilities in PrinterKit; tiers 0–3; the Pi as an upgrade | New decision; D-03, D-04, D-17 updated |
| P2 | OrcaCore publishes Android (Maven) and WASM (npm) archives early; `sk_engine.h` as a spec | D-28 update; SlicerKit roadmap |
| P3 | Public scoreboard; opt-in shared print records | New decision (privacy wording, D-24) |
| P4 | Native engine under MPL-2.0 rather than MIT or Apache | D-32 update |
| P5 | Provenance inside 3MF as well as `forge.json` | D-12 or D-29 update after a spike |
| P6 | Hardware kits and a native-engine store build as revenue routes | D-38 update |
| P7 | Publish PrinterKit early | D-23 and D-35 update |
| P8 | Android engine archive before the Android app | D-29 update |

## Sources (accessed 2026-12-10)
- Stock Klipper printers: https://helixscreen.org/printers/ · https://skynett81.github.io/3dprintforge/en/getting-started/setup (community guides; vendor pages not checked)
- Market share (CONTEXT data): https://www.tomshardware.com/3d-printing/bambu-lab-overtakes-creality-as-the-worlds-top-selling-budget-3d-printer-brand · https://all3dp.com/4/beyond-bambu-lab-and-creality-inside-the-53-surge-in-budget-3d-printer-sales/
- Bambu Developer Mode and Bambu Connect: https://wiki.bambulab.com/en/knowledge-sharing/enable-developer-mode · https://wiki.bambulab.com/en/software/third-party-integration · https://all3dp.com/2/bambu-lab-lan-only-mode-explained/
- PrusaLink: https://help.prusa3d.com/article/co-jsou-prusalink-a-prusaconnect_302608 · https://hexdocs.pm/prusa_link/api-reference.html
- Elegoo SDCP: https://suchmememanyskill.github.io/OpenCentauri/software/api · https://pypi.org/project/pycentauri/
- iPad DriverKit serial: https://developer.apple.com/documentation/driverkit/creating-drivers-for-ipados · https://developer.apple.com/forums/thread/803273 · https://developer.apple.com/forums/thread/826070
- Android USB serial: https://github.com/mik3y/usb-serial-for-android · https://github.com/schmttc/octo4a
- OrcaSlicer's issues and PRs on mobile: see `market-gaps.md` §1 · Code: `forge-ios/Packages/PrinterKit/Sources/PrinterKit/PrinterHost.swift`, `Models/PrinterState.swift` (2026-12-10)
