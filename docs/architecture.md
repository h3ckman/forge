# Architecture

_Status: proposed (2026-12-09). Decisions referenced as D-xx live in `decisions/README.md`._

Components, package boundaries, and the contracts between them. The rest of the architecture: [`flows.md`](flows.md) (how the pieces work together, step by step), [`data-layout.md`](data-layout.md) (what Forge writes in a project folder), [`operations.md`](operations.md) (deployment, security, failure modes, spikes).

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
| AGPL-3.0 | The engine packages (SlicerKitOrca, SlicerKitPrusa), the Forge app, `ModelViewer`/other app code |
| MPL-2.0 (written from scratch) | SlicerKit's core, GCodeKit, GCodeKitUI (SlicerKit repo); PrinterKit, ProjectFormat, ForgeTokens, CaptureKit (`forge-ios/Packages/`) |

## Components

```mermaid
flowchart LR
  subgraph Phone["iPhone 18 Pro / iPad: Forge app (SwiftUI, iOS 27)"]
    UI["Discover · Create · Projects · Printer · Search"]
    CAP["Object Capture<br/>photos + LiDAR"]
    DES["Design on device<br/>generators · on-device model · geometry core"]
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
Discover · Create · Projects · Printer plus Search, a tab bar that becomes a sidebar on iPad (D-33), and a Workspace for each project (`forge-ios/docs/app/overview.md`, `ui-design.md`). Talks to Moonraker through `PrinterHost`; slices with **SlicerKit** and the engine packages it links (published releases from their own repos); captures with Object Capture; creates models on device with sampo-3d's geometry core and generators (`Sampo3DGeometry`, D-61); keeps projects in **ProjectStore**; calls the optional hub for free-form design, repairs too big for the device, and estimates via a client generated from `api/openapi.yaml`. Credentials in the Keychain.

### ProjectFormat and ProjectStore (`forge-ios/Packages/`)
`ProjectFormat` (portable, MPL-2.0) defines the folder layout, `forge.json`, slice records, and G-code header parsing; `ProjectStore` (Apple-only) finds, coordinates, and indexes the folders on iOS:
- `ProjectLocation` picks the root (D-12): a folder Alex chose (his *Documents › Interests › 3d Printing*, kept as a security-scoped bookmark) → the app's iCloud container `Documents/` (public scope, *iCloud Drive › Forge*; resolve it with `url(forUbiquityContainerIdentifier:)` off the main thread) → the local Documents folder (*On My iPhone › Forge*).
- **Adoption without mapping:** projects, groups, and "Unsorted" are inferred from the folders (rules in D-12 rev 5: a project keeps its iteration, `stl/`, `files/`, and slice folders; a folder of project folders is a group, with its own files loose). Forge never moves, renames, or deletes existing files; it adds `forge.json` and its own subfolders only to projects it saves into.
- Writes go through `NSFileCoordinator`; changes are noticed with `NSMetadataQuery` (app container) or an `NSFilePresenter` plus a rescan on activation (chosen folder); evicted files are downloaded before reading.
- SwiftData is only an index and can be rebuilt from the folders.

### SlicerKit and the engine packages (external, D-21, D-27)
Its own repo (`~/Development/SlicerKit`: the core plus `engines/orca`, later `engines/prusa`) and design (SlicerKit's `docs/design/overview.md`, `docs/design/api.md` and `docs/engines.md`). Forge uses their **published releases** (D-31) and sees only the Swift API:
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
- **Built with:** Python 3.12+, `uv`, FastAPI, Pydantic v2; Ruff, mypy and pytest. Packages: `forge_hub/agent`, `forge_hub/api`, `forge_hub/jobs`, `forge_hub/engines/{orca,openscad,mesh}`, `forge_hub/llm`, `forge_hub/push`.
- **Agent:** reconnects to Moonraker with backoff. **Engines** (Orca CLI, OpenSCAD, mesh tools) run as subprocesses, each with its own temp dir, a timeout, a memory cap, no network, and not as root.
- **Later,** it may serve the web app too, on Moonraker's origin ([`platforms.md`](platforms.md)).
- **Later, extensions:** plug-ins on the hub (printer integrations, post-processing, workflows), with the app drawing their screens inside frames it owns ([h3ckman/forge#371](https://github.com/h3ckman/forge/issues/371); the precedent, Apple's rules and the design rules: [`research/plugins-and-downloaded-code.md`](research/plugins-and-downloaded-code.md)).

### Mac helper (`apps/mac-helper`, optional)
Swift CLI/menu-bar app watching the projects folder on the Mac (Alex's `~/Documents/Interests/3d Printing`; macOS asks once for access to Documents). Watches for captures marked "detailed", runs `PhotogrammetrySession` at `.raw`/`.full`, writes `model_raw.usdz` + a status file next to the capture, and optionally asks the hub to push "scan ready" (D-19).

## Package boundaries
```mermaid
flowchart TB
  APP["Forge app target<br/>composition root: registers engines"]
  subgraph Apple["Apple-only packages (forge)"]
    FUI["ForgeUI<br/>tokens · layout classes · controls"]
    MV["ModelViewer<br/>RealityKit canvases"]
    PST["ProjectStore<br/>coordination · bookmarks · index"]
    CK["CaptureKit (MPL-2.0)"]
    LAS["LiveActivityShared"]
  end
  subgraph Portable["Portable packages (forge, Foundation only, Linux CI)"]
    PK["PrinterKit (MPL-2.0)<br/>connectors · capabilities"]
    PF["ProjectFormat (MPL-2.0)<br/>folders · forge.json · slice.json"]
  end
  subgraph Core["SlicerKit repo (core)"]
    SKC["SlicerKit"]
    GKUI["GCodeKitUI"]
    GK["GCodeKit (MPL-2.0)"]
  end
  subgraph VK["sampo-3d repo (MPL-2.0)"]
    VKG["Sampo3DGeometry<br/>geometry core · generators (D-61)"]
  end
  subgraph Eng["SlicerKit engines (AGPL)"]
    ORCA["SlicerKitOrca"]
    PRUSA["SlicerKitPrusa"]
  end
  APP --> FUI
  APP --> MV
  APP --> PST
  APP --> CK
  APP --> VKG
  APP --> LAS
  APP --> ORCA
  APP -.-> PRUSA
  MV --> GKUI
  PST --> PF
  APP --> PK
  APP --> SKC
  GKUI --> GK
  SKC --> GK
  ORCA --> SKC
  PRUSA --> SKC
```
Rules (CI checks what it can):
- **Arrows point down only.** No package imports one above it; no cycles.
- **Portable packages** (PrinterKit, ProjectFormat, and SlicerKit's SlicerKit and GCodeKit) import Foundation and Swift concurrency only, and build on Linux in CI. Apple frameworks (SwiftUI, RealityKit, SwiftData, ActivityKit, Foundation Models) appear only in the Apple-only packages and the app target.
- **Engines are plug-ins.** Only the app target imports `SlicerKitOrca` or `SlicerKitPrusa`; everything else sees `any SlicingEngine`. Adding an engine is one dependency and one line in the app.
- **No engine names in feature code.** Settings, labels, and limits come from the engine's schema; common settings go through SlicerKit's mapping.
- **Contracts are files.** Anything that crosses a process, device, or platform boundary (project files, slice records, hub API, preview data) has a schema in `spec/` or `api/`.
- **Tokens, not literals.** Colors, spacing, and G-code feature colors come from `ForgeUI`'s generated tokens.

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

## Printer connectors (`PrinterKit`, D-39)
The UI asks for **capabilities**, never for a connector type. Every connector implements `PrinterConnection` (connect, state, a `PrinterSnapshot` stream, `capabilities`, identity) and adopts only the capability protocols that are real for it. Klipper object names stay inside the Moonraker connector. A printer record joins the machine definition (from the engine's profile), the connection, and the hardware snapshot. Each connector passes the printer conformance kit (`PrinterKitConformance` in forge-ios: recorded sessions, replayed by a mock). Built so far (forge-ios #13, #24): Moonraker, OctoPrint and Export connectors; saved printer records (`PrinterRecord`: machine, connection with keys in the Keychain, hardware snapshot), Bonjour discovery for Moonraker, OctoPrint and PrusaLink (`PrinterDiscovery`), and the D-17 preflight (`Preflight`, then `PrintStart`, which refuses to start without a passed, confirmed preflight and re-checks the printer between upload and start). Moonraker announces itself only with its `[zeroconf]` component enabled.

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
| `LogReading` (read only) | — | `logs` file root (`klippy.log`, `moonraker.log`), tail by `Range` | `/api/logs` | ? | ? | ? |
| Order (D-39) | public beta | public beta | public beta | next | later | later, opt-in |

○ none · ? not checked yet. Each connector's README records its API source and the date checked. USB serial (Android, iPad DriverKit) and ESP3D come after 1.0 (tier 2).

## Slicer engine contract
Same request/result shape on both sides:
- **Device:** SlicerKit with the engine chosen for the plate (every user-initiated slice).
- **Hub:** OrcaSlicer CLI 2.5.x for design-loop estimates and mesh checks: per-job `--datadir`, `--load-settings "machine.json;process.json"` (machine first), `--load-filaments`, `--slice 0 --export-statistics --outputdir out/`, with `--mtcpp`/`--mstpp` limits and `--pipe` progress → `plate_1.gcode`, `plate_1.statistics.json`, `result.json`. Recipes, exit codes, and gotchas: `guides/orca-cli.md` (verify in spike S1).
- **Same version on both sides** from SlicerKit 0.1.0 (OrcaSlicer 2.5.x). The Orca engine's CI builds an engine release for each new Orca release; the hub's CLI moves when Forge moves to that SlicerKitOrca version.
- **PrusaSlicer plates** are estimated on device only; the hub adds the PrusaSlicer CLI of the same version only if a hub job ever needs it (D-06).
- Both record engine id, version, and profile hashes. Each engine package's golden tests guard upgrades.
