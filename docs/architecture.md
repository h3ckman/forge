# Architecture

_Status: proposed (2026-12-09). Decisions referenced as D-xx live in `decisions/README.md`._

## What changed

## Principles
1. **Reuse engines, own the glue.** Klipper/Moonraker, slicer engines (OrcaSlicer, later PrusaSlicer, through SlicerKit), OpenSCAD, and Apple frameworks do the heavy lifting.
2. **On device and private by default (D-24).** Capture, model creation, slicing, preview, and project editing happen on the iPhone or iPad, even offline. Only printing needs the network (LAN or Tailscale to Moonraker). The hub, the Mac helper, and cloud models are opt-in helpers. The Pi stays light so Klipper's timing never suffers.
3. **Any printer, through connectors (D-39).** The app talks to printers through `PrinterKit` connectors and shows what their capabilities allow: export for every printer, Moonraker (stock Klipper printers or a Pi), OctoPrint, PrusaLink, and more. On Klipper, the hub joins Moonraker as an agent.
4. **Adapters at every seam:** `PrinterConnection` + capability protocols (one connector per printer API, D-39), `SlicingEngine` (SlicerKit's protocol: one package per slicer; Orca CLI for hub estimates), `LLMProvider`, `CADEngine`, `ProjectLocation` (chosen folder, iCloud folder, or on device).
5. **Everything is a versioned, append-only artifact:** project → iteration → slice → print, with a hardware snapshot per slice.
6. **Libraries stay app-agnostic and engine-neutral.** SlicerKit knows nothing about Forge, printers on the network, or project folders (D-21); Forge knows no slicer's setting names (they come from the engine's schema).
7. **Private by default, public code:** no public ports, Tailscale for remote access, secrets only in local files. All repos are public, so nothing personal or secret gets committed.
8. **Built to be adopted.** Each engine package follows its upstream's conventions so pieces can go upstream; SlicerKit's core follows Apple's Kit pattern so it feels native; anything that doesn't need an engine is an MPL-2.0 package others can use, closed apps included (D-22, D-23).
9. **iPhone and iPad together (D-25).** Layout follows the window size class, not the device; features are layout-agnostic components (`ui-design.md`).
10. **Native everywhere, shared underneath (D-29).** Each platform gets its own native UI; engines, file formats, API contracts, design tokens, and test vectors are shared. Portable packages use Foundation only (`platforms.md`).
11. **Dependencies point one way.** Apps → feature packages → portable core → SlicerKit; nothing points back up, and only the app target knows which engines exist (see *Package boundaries*).

| License | Packages |
|---|---|
| AGPL-3.0 | The engine packages (SlicerKitOrca, SlicerKitPrusa), the Forge app, `ModelViewer`/`DesignKit`/other app code |
| MPL-2.0 (written from scratch) | SlicerKit's core, GCodeKit, GCodeKitUI (SlicerKit repo); ForgeCore, PrinterKit, ProjectFormat, ForgeTokens, CaptureKit (`forge-ios/Packages/`) |

## Components

```mermaid
flowchart LR
  subgraph Phone["iPhone 18 Pro / iPad: Forge app (SwiftUI, iOS 27)"]
    UI["Discover · Create · Projects · Printer · Search"]
    CAP["Object Capture<br/>photos + LiDAR"]
    DES["Design on device<br/>templates · Foundation Models · geometry kernel"]
    SK["SlicerKit + engine packages<br/>OrcaSlicer · PrusaSlicer"]
    PS["ProjectStore"]
    LA["Live Activity · Widgets"]
  end
  ICL[("iCloud Drive › Forge<br/>projects")]
  subgraph Pi["Raspberry Pi beside the printer"]
    MR["Moonraker API"]
    KL["Klipper host"]
    FL["Fluidd · Crowsnest webcam"]
    HUB["forge-hub (Docker)<br/>Moonraker agent · AI design · OpenSCAD · mesh repair · Orca CLI"]
  end
  PRN["Ender 3 Pro<br/>V1.1.5 running Klipper MCU firmware"]
  MAC["Mac (optional)<br/>reconstruction helper · Orca/Cura desktop"]
  LLM[("Claude or Apple PCC model<br/>opt-in")]
  APNS[("Apple push (APNs)")]

  CAP --> UI
  DES --> UI
  UI --> SK
  UI --> PS
  PS <--> ICL
  UI -- "JSON-RPC WebSocket + HTTP upload" --> MR
  MR --> KL
  KL -- "USB serial" --> PRN
  HUB -- "agent connection" --> MR
  UI -- "HTTPS: design, repair, estimate jobs" --> HUB
  HUB --> LLM
  HUB --> APNS
  APNS --> LA
  MAC <--> ICL
  MAC -. "scan ready" .-> HUB
  FL -. "webcam stream" .-> UI
```

Away from home, the same connections run over **Tailscale** (`forge-pi.<tailnet>.ts.net`, HTTPS via `tailscale serve`).

### iOS app (`forge-ios` repo, D-35)
Discover · Create · Projects · Printer plus Search, a tab bar that becomes a sidebar on iPad (D-33), and a Workspace for each project (`forge-ios/docs/ios-app.md`, `ui-design.md`). Talks to Moonraker through `PrinterHost`; slices with **SlicerKit** and the engine packages it links (published releases from their own repos); captures with Object Capture; creates models on device (`DesignKit`); keeps projects in **ProjectStore**; calls the optional hub for free-form design, repairs too big for the device, and estimates via a client generated from `api/openapi.yaml`. Credentials in the Keychain.

### ProjectFormat and ProjectStore (`forge-ios/Packages/`)
`ProjectFormat` (portable, MPL-2.0) defines the folder layout, `forge.json`, slice records, and G-code header parsing; `ProjectStore` (Apple-only) finds, coordinates, and indexes the folders on iOS:
- `ProjectLocation` picks the root (D-12): a folder Alex chose (his *Documents › Interests › 3d Printing*, kept as a security-scoped bookmark) → the app's iCloud container `Documents/` (public scope, *iCloud Drive › Forge*; resolve it with `url(forUbiquityContainerIdentifier:)` off the main thread) → the local Documents folder (*On My iPhone › Forge*).
- **Adoption without mapping:** projects, groups, and "Unsorted" are inferred from the folders (rules in D-12 rev 5: a project keeps its iteration, `stl/`, `files/`, and slice folders; a folder of project folders is a group, with its own files loose). Forge never moves, renames, or deletes existing files; it adds `forge.json` and its own subfolders only to projects it saves into.
- Writes go through `NSFileCoordinator`; changes are noticed with `NSMetadataQuery` (app container) or an `NSFilePresenter` plus a rescan on activation (chosen folder); evicted files are downloaded before reading.
- SwiftData is only an index and can be rebuilt from the folders.

### SlicerKit and the engine packages (external, D-21, D-27)
Its own repo (`~/Development/SlicerKit`: the core plus `engines/orca`, later `engines/prusa`) and design (SlicerKit's `docs/design.md` and `docs/engines.md`). Forge uses their **published releases** (D-31) and sees only the Swift API:
```swift
import SlicerKit

// The app target registers the engines it links (the only place that imports them):
//   import SlicerKitOrca; import SlicerKitPrusa
//   let engines: [any SlicingEngine] = [OrcaSlicerEngine(), PrusaSlicerEngine()]
let engine = engines.first { $0.descriptor.id == plate.slicerID } ?? engines[0]

let library = try await engine.profiles(contentsOf: profilesURL)  // Forge's profiles/, in that engine's format
let printer = try library.printer(named: "Ender 3 Pro (Alex)")
var configuration = SlicingSession.Configuration(
    printer: printer,
    process: try library.process(named: "0.12 Detail", for: printer),
    filament: try library.filament(named: "PLA+", for: printer))
configuration.common[.infillDensity] = .percent(15)               // portable across engines

let session = try SlicingSession(engine: engine, plate: plate, configuration: configuration)
let estimate = try await session.estimate()                       // warn before a big plate
try session.process(requests: [.gcode(to: gcodeURL), .resolvedSettings])
for try await output in session.outputs { /* progress, results, warnings → Workspace */ }
// GCodeFile: url, estimate (time, grams), layerCount, thumbnails, warnings,
// engine (id, version, binary revision), kitVersion, profileHashes → slice.json

// Switching slicers on a plate:
let (moved, report) = try configuration.carried(to: otherEngineLibrary)  // report → carry-over sheet
```
Forge keeps a small seam around the session so tests use a fake `SlicingEngine`. `session.progress` is a Foundation `Progress`, attached to a `BGContinuedProcessingTask` when a slice outlives the foreground. Under the hood, each engine package ships one prebuilt framework (the slicer's libslic3r, its dependencies, and the ABI shim) exporting a single entry symbol, so two engines coexist in one app. Object labels are on for Klipper's exclude-object; thumbnails are embedded. The settings inspector is rendered from `engine.settingsSchema`. A native engine written in Swift may join later as a third option (D-32, SlicerKit's `docs/native-engine.md`); it plugs in the same way.

### Printers (existing software we connect to)
Whatever the printer runs, reached through a connector (D-39, *Printer connectors* below). Alex's Ender, and anyone who takes the upgrade path, runs **Klipper** (motion planning on the Pi, MCU firmware on the board), **Moonraker** (API), **Fluidd** (web admin) and **Crowsnest** (webcam), set up by `infra/pi`. Moonraker's `[octoprint_compat]` keeps desktop-slicer uploads working. Stock Klipper printers (Qidi, Sovol, Elegoo Neptune 4, Snapmaker U1…) expose the same Moonraker API with no Pi.

### forge-hub (`services/hub`)
Python service in Docker, CPU-capped:
- **Agent:** connects to Moonraker as `type: agent`, subscribes to print state, registers `forge_notify` for macros, sends APNs alerts and Live Activity updates.
- **Jobs (HTTP):** AI design loop, OpenSCAD render, mesh repair, Orca CLI estimates.
- **Push relay:** `POST /v1/notify` for the Mac helper's "scan ready".
- **State:** SQLite (jobs, devices) + job artifacts. No project files; those live in iCloud Drive.

### Mac helper (`apps/mac-helper`, optional)
Swift CLI/menu-bar app watching the projects folder on the Mac (Alex's `~/Documents/Interests/3d Printing`). Watches for captures marked "detailed", runs `PhotogrammetrySession` at `.raw`/`.full`, writes `model_raw.usdz` + a status file next to the capture, and optionally asks the hub to push "scan ready" (D-19).

## Package boundaries
```mermaid
flowchart TB
  APP["Forge app target<br/>composition root: registers engines"]
  subgraph Apple["Apple-only packages (forge)"]
    FUI["ForgeUI<br/>tokens · layout classes · controls"]
    MV["ModelViewer<br/>RealityKit canvases"]
    PST["ProjectStore<br/>coordination · bookmarks · index"]
    CK["CaptureKit (MPL-2.0)"]
    DK["DesignKit"]
    LAS["LiveActivityShared"]
  end
  subgraph Portable["Portable packages (forge, Foundation only, Linux CI)"]
    FC["ForgeCore<br/>domain models · flows"]
    PK["PrinterKit (MPL-2.0)<br/>connectors · capabilities"]
    PF["ProjectFormat (MPL-2.0)<br/>folders · forge.json · slice.json"]
  end
  subgraph Core["SlicerKit repo (core)"]
    SKC["SlicerKit"]
    GKUI["GCodeKitUI"]
    GK["GCodeKit (MPL-2.0)"]
  end
  subgraph Eng["SlicerKit engines (AGPL)"]
    ORCA["SlicerKitOrca"]
    PRUSA["SlicerKitPrusa"]
  end
  APP --> FUI
  APP --> MV
  APP --> PST
  APP --> CK
  APP --> DK
  APP --> LAS
  APP --> ORCA
  APP -.-> PRUSA
  FUI --> FC
  MV --> GKUI
  MV --> FC
  DK --> FC
  PST --> PF
  FC --> PK
  FC --> PF
  FC --> SKC
  GKUI --> GK
  SKC --> GK
  ORCA --> SKC
  PRUSA --> SKC
```
Rules (CI checks what it can):
- **Arrows point down only.** No package imports one above it; no cycles.
- **Portable packages** (ForgeCore, PrinterKit, ProjectFormat, and SlicerKit's SlicerKit and GCodeKit) import Foundation and Swift concurrency only, and build on Linux in CI. Apple frameworks (SwiftUI, RealityKit, SwiftData, ActivityKit, Foundation Models) appear only in the Apple-only packages and the app target.
- **Engines are plug-ins.** Only the app target imports `SlicerKitOrca` or `SlicerKitPrusa`; everything else sees `any SlicingEngine`. Adding an engine is one dependency and one line in the app.
- **No engine names in feature code.** Settings, labels, and limits come from the engine's schema; common settings go through SlicerKit's mapping.
- **Contracts are files.** Anything that crosses a process, device, or platform boundary (project files, slice records, hub API, preview data) has a schema in `spec/` or `api/`.
- **Tokens, not literals.** Colors, spacing, and G-code feature colors come from `ForgeUI`'s generated tokens.

## Key flows

### 1. Model → slice on the phone → print
```mermaid
sequenceDiagram
  actor A as Alex
  participant App as Forge app
  participant SK as SlicerKit (on device)
  participant MR as Printer connector (e.g. Moonraker)
  participant PS as ProjectStore
  A->>App: open STL/3MF, or pick an iteration
  App->>SK: slice(model, printer, process, filament)
  SK-->>App: G-code, estimates, thumbnails, layer model
  A->>App: Print (preflight checklist)
  App->>MR: upload and start (Moonraker: POST /server/files/upload, print=true, checksum)
  MR-->>App: PrinterSnapshot stream (progress, temps)
  App->>PS: write slice folder, slice.json, hardware.md
  Note over App,PS: iCloud Drive syncs the folder to the Mac
```

### 2a. Describe → design on device → slice → print (default)
```mermaid
sequenceDiagram
  actor A as Alex
  participant App as Forge app
  participant FM as Foundation Models (on device)
  participant GK as Geometry kernel (on device)
  A->>App: describe the part, pick a template or let the app suggest one
  App->>FM: request + template schema (guided generation)
  FM-->>App: template + parameter values (or questions)
  App->>GK: build the mesh from template + parameters
  GK-->>App: model + checks (fits bed, walls, overhangs)
  A->>App: adjust sliders (instant rebuild), then slice and print (flow 1)
```
Nothing leaves the device. When a request doesn't fit any template, the app offers flow 2b (opt-in).

### 2b. Describe → design on the hub → slice on device → print (opt-in)
```mermaid
sequenceDiagram
  actor A as Alex
  participant App as Forge app
  participant Hub as forge-hub
  participant LLM as Claude
  participant Eng as OpenSCAD, validators, Orca CLI
  A->>App: describe part, photos, key dimensions
  App->>Hub: POST /v1/design-jobs (DesignRequest)
  Hub->>LLM: request + printer constraints + calibration
  LLM-->>Hub: clarifying questions OR plan + OpenSCAD source
  opt clarification needed
    Hub-->>App: questions
    A->>App: answers
    App->>Hub: POST /v1/design-jobs/{id}/answers
  end
  loop up to 3 rounds
    Hub->>Eng: render, check mesh, estimate print
    Eng-->>Hub: STL, PNG views, report
    Hub->>LLM: renders + report (critique)
    LLM-->>Hub: fixes, or done
  end
  Hub-->>App: SCAD, STL, previews, parameter schema
  App->>App: save as a new iteration in ProjectStore
  A->>App: tweak sliders (hub re-renders, no LLM), then slice on device and print (flow 1)
```

### 3. Scan: quick path and detailed path
```mermaid
sequenceDiagram
  actor A as Alex
  participant App as Forge app
  participant OC as Object Capture (device)
  participant ICL as iCloud project folder
  participant MAC as Mac helper
  participant Hub as forge-hub
  A->>App: Scan (guided, over-capture on)
  App->>OC: capture photos + LiDAR point cloud
  OC-->>App: images folder + checkpoint
  App->>OC: quick reconstruction (.reduced)
  OC-->>App: preview model to confirm coverage
  App->>ICL: save capture folder (marked detailed if needed)
  alt detailed part
    ICL-->>MAC: capture syncs to the Mac
    MAC->>MAC: PhotogrammetrySession .raw or .full
    MAC->>ICL: write model_raw.usdz + status
    MAC->>Hub: POST /v1/notify (scan ready)
    ICL-->>App: high-detail model arrives
  end
  App->>App: convert to STL (mm, Z-up), caliper scale check
  App->>App: repair + decimate on device (watertight, floor removal, triangle budget)
  opt mesh too big or broken for the device
    App->>Hub: POST /v1/repair
    Hub-->>App: printable mesh + report
  end
  A->>App: slice on device and print, or design something around it
```

### 4. Notifications and Live Activities
```mermaid
sequenceDiagram
  participant KL as Klipper
  participant MR as Printer connector (e.g. Moonraker)
  participant Hub as forge-hub (agent)
  participant APNs
  participant Phone as Lock Screen / Dynamic Island
  Hub->>MR: server.connection.identify (type agent)
  Hub->>MR: connection.register_remote_method (forge_notify)
  Hub->>MR: printer.objects.subscribe (print_stats, display_status, heaters)
  MR-->>Hub: notify_status_update
  KL->>MR: macro calls forge_notify (e.g. print end, runout)
  MR->>Hub: remote method call
  Hub->>APNs: alert or Live Activity update
  APNs-->>Phone: update
```

## Hub API sketch (v1)
Auth: `Authorization: Bearer <device-token>` from pairing (QR code with a one-time code). The Mac helper pairs the same way if you want its pushes.

| Method | Path | Purpose |
|---|---|---|
| GET | `/v1/health` | Liveness, engine versions, Moonraker link status |
| POST | `/v1/pair` | One-time code → device token |
| POST | `/v1/devices` | APNs device token + Live Activity push(-to-start) tokens |
| POST | `/v1/design-jobs` · `/{id}/answers` · `/{id}/revise` | AI design loop |
| POST | `/v1/render` | SCAD + params → STL + previews (fast, no LLM) |
| POST | `/v1/repair` | Mesh → printable mesh + report |
| POST | `/v1/estimate` | Model + profiles → time, grams, support need (Orca CLI) |
| POST | `/v1/notify` | Push a short alert to paired phones (Mac helper: "scan ready") |
| GET | `/v1/jobs/{id}` · `/v1/jobs/{id}/events` | Status · SSE progress |
| GET | `/v1/jobs/{id}/artifacts/{name}` | Download job outputs (SCAD, STL, previews, reports) |

Contract in `api/openapi.yaml`; Swift clients (app and Mac helper) via `swift-openapi-generator`.

## Data layout
What Forge writes inside a project, wherever the projects folder lives (for Alex, *Documents › Interests › 3d Printing*). Existing files stay where they are and show up alongside (D-12).
```
<project folder>/                    # existing folder name kept, e.g. "Castle Dice Tower"
  forge.json                         # name, tags, source, iterations (can point at existing files)
  …your existing files and folders, untouched…
  v003 taller arches/                # iterations Forge creates; the label is optional
    model.scad | model.stl | model.3mf
    params.json                      # OpenSCAD parameters, if any
    design.json                      # DesignRequest + summary, if AI-designed
    previews/*.png
    slices/2026-12-08T1530_orca-2.5.3_0.12-detail_pla+/   # engine id + version in every slice folder name
      model.gcode  slice.json  hardware.md   # auto-written hardware snapshot
    prints/2026-12-08T1600/
      photos/  notes.md  outcome.json
  captures/2026-12-09T1010/
    images/  checkpoint/  request.json  preview.usdz  model_raw.usdz  status.json
_printer/<printer>/
  hardware.json  calibration.json    # current snapshot, clearance/flow/PA results
```
- **slice.json:** engine (id, version, binary revision), SlicerKit version, profile names + content hashes, common settings and overrides, estimates, printer, Moonraker filename. Schema in `spec/`.
- **hardware.md:** printer, board/firmware (Klipper version), nozzle, hotend, extruder, bed, material/spool.
- **request.json / status.json:** "detailed reconstruction wanted" and the Mac helper's progress.
- Print projects are user data, never committed to any repo.

## Printer connectors (`PrinterKit`, D-39)
The UI asks for **capabilities**, never for a connector type. Every connector implements `PrinterConnection` (connect, state, a `PrinterSnapshot` stream, `capabilities`, identity) and adopts only the capability protocols that are real for it. Klipper object names stay inside the Moonraker connector. A printer record joins the machine definition (from the engine's profile), the connection, and the hardware snapshot. Each connector passes the printer conformance kit (`PrinterKitConformance` in forge-ios: recorded sessions, replayed by a mock).

| Capability | Export | Moonraker | OctoPrint | PrusaLink | Elegoo SDCP | Bambu LAN (Developer Mode) |
|---|---|---|---|---|---|---|
| Discovery | — | mDNS | mDNS | mDNS | UDP `M99999` (3000) | SSDP |
| Auth | — | API key or JWT | AppKeys → API key | Digest / API key | none on LAN | access code |
| `PrinterSnapshot` stream | — | `printer.objects.subscribe` | SockJS push | polling REST | WebSocket (3030) | MQTT/TLS |
| `FileUploading` | Files, SD reader, share sheet | `POST /server/files/upload` + checksum | `POST /api/files/local` | `PUT /api/v1/files/…` | upload over HTTP | FTPS |
| `JobControlling` | — | `printer.print.*`, queue | `POST /api/job` | `/api/v1/job` | SDCP commands | MQTT commands |
| `EmergencyStopping` (immediate only) | — | `printer.emergency_stop` | ○ (`M112` is queued) | ○ | ? | ? |
| `TemperatureControlling`, `MotionControlling` | — | G-code, tunes | printer endpoints | limited | limited | MQTT |
| `GCodeConsole`, `MacroRunning` | — | `printer.gcode.script`, `gcode_macro` objects | `/api/printer/command` | ○ | ○ | ○ |
| `Webcams` | — | `server.webcams.list` | `/api/settings` webcam | ○ (Core One camera goes through Connect) | ? | RTSPS / JPEG |
| `ExcludingObjects` | — | `EXCLUDE_OBJECT` | plugin | ○ | ○ | per-object skip |
| `MaterialSystem` | — | MMU / Spoolman | ○ | ○ | ○ | AMS |
| `JobHistory` | records only | `server.history.list` | file stats (`prints.last`) | ○ | ? | ○ |
| Order (D-39) | public beta | public beta | public beta | next | later | later, opt-in |

○ none · ? not checked yet. Each connector's README records its API source and the date checked. USB serial (Android, iPad DriverKit) and ESP3D come after 1.0 (tier 2).

## Slicer engine contract
Same request/result shape on both sides:
- **Device:** SlicerKit with the engine chosen for the plate (every user-initiated slice).
- **Hub:** OrcaSlicer CLI 2.5.x for design-loop estimates and mesh checks: per-job `--datadir`, `--load-settings "machine.json;process.json"` (machine first), `--load-filaments`, `--slice 0 --export-statistics --outputdir out/`, with `--mtcpp`/`--mstpp` limits and `--pipe` progress → `plate_1.gcode`, `plate_1.statistics.json`, `result.json`. Recipes, exit codes, and gotchas: `guides/orca-cli.md` (verify in spike S1).
- **Same version on both sides** from SlicerKit 0.1.0 (OrcaSlicer 2.5.x). The Orca engine's CI builds an engine release for each new Orca release; the hub's CLI moves when Forge moves to that SlicerKitOrca version.
- **PrusaSlicer plates** are estimated on device only; the hub adds the PrusaSlicer CLI of the same version only if a hub job ever needs it (D-06).
- Both record engine id, version, and profile hashes. Each engine package's golden tests guard upgrades.

## Deployment
- **Mac:** three repos side by side in `~/Development`: `forge`, `forge-ios`, and `SlicerKit`; `Forge-dev.xcworkspace` (in `forge-ios`) builds the app against the local `forge` and SlicerKit checkouts (D-21, D-35). Engine build deps in `~/Development/SlicerKit-deps/<engine>` (only needed when building an engine binary); Xcode 27. The Mac helper runs from the Forge build.
- **Pi:** Raspberry Pi OS Lite 64-bit. Klipper, Moonraker, and Fluidd installed natively by `infra/pi` (first boot or `deploy.sh`, D-34); Crowsnest added when a camera is. forge-hub via Docker Compose; worker capped (`cpus: 1.5`, `mem_limit: 1g`) with `HEAVY_JOBS_WHILE_PRINTING=defer`.
- **Backups:** a copy of `~/printer_data/config` + Klipper config versioned (templated, no secrets) in `infra/pi`; nightly copy of the hub's data. Projects: iCloud Drive syncs but isn't a backup; Time Machine on the Mac covers the Forge folder when it's kept downloaded.
- Runbook: `guides/print-server.md`.

## Security model
- No port forwarding. Tailscale MagicDNS + HTTPS (`tailscale serve`) for remote access, or the home VPN.
- Moonraker: API key for the app; `trusted_clients` limited to the LAN and Tailscale range; CORS limited to local and Tailscale hostnames.
- Hub: revocable device tokens (phone, Mac helper); job sandbox (no network, temp dir, timeouts, memory caps, non-root); LLM/APNs keys in `.env`.
- iOS: Keychain; ATS allows local networking only; HTTPS for Tailscale names; Local Network permission; iCloud container entitlement; security-scoped bookmarks for a chosen folder.
- Public repos: secret scanning in pre-commit + CI; local-only config for signing and network details (D-14).

## Failure modes and safety
- **Heater faults:** Klipper's `verify_heater` checks stay at defaults; smoke detector near the printer.
- **Remote-start preflight** (D-17).
- **Hub down:** printing, control, slicing, design on device, projects, and Mac reconstructions all still work. Only notifications and opt-in hub jobs pause.
- **Plate too big for the device:** SlicerKit's `estimate()` warns before slicing; decimate, split the plate, or slice that job with the desktop slicer on the Mac. A memory-pressure cancel shows the same advice instead of a crash.
- **Phone away mid-print:** Klipper keeps printing; the app resubscribes on reconnect.
- **iCloud offline or off:** the app works on local copies and iCloud catches up later; with iCloud off, projects stay on the phone (D-12).
- **iCloud conflicts:** folders are append-only; a conflicting small file becomes a visible conflict copy, never an overwrite.
- **Mac asleep:** detailed captures wait in iCloud until it wakes.

## Spikes that de-risk this
S7 engine build (in SlicerKitOrca, SlicerKit milestone M0; critical path; the first local engine build starts on day one) · S12 two engines in one app · S4 Moonraker client in Swift · S2 USDZ → STL units/axes/scale · S8 Mac `.raw` reconstruction · S1 Orca CLI on arm64 · S3 OpenSCAD on arm64 · S6 LLM → OpenSCAD on the eval set · S13–S14 Android and web proofs. Details in `roadmap.md`.
