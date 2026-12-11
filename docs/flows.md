# Key flows

_Status: proposed (2026-12-09). How the pieces in [`architecture.md`](architecture.md) work together; decisions as D-xx in `decisions/README.md`._

## 1. Model → slice on the phone → print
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

## 2a. Describe → design on device → slice → print (default)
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

## 2b. Describe → design on the hub → slice on device → print (opt-in)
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

## 3. Scan: quick path and detailed path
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

## 4. Notifications and Live Activities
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
