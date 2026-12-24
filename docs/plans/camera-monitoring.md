# Plan: cameras from anywhere ([h3ckman/forge#141](https://github.com/h3ckman/forge/issues/141))

**Status:** proposed (Alex asked 2026-12-14) · **Updated:** 2026-12-14

**Goal:** watch a print with the camera you already have, wherever it lives (Apple Home, the printer's host, a home server, a plain IP camera), linked to any printer, with the print's status on top. No second camera, and nothing to set up on the printer host.

## The problem
- **Alex's printer camera is in Apple Home and nowhere else,** so Thingforge can't show it today.
- **Thingforge only sees cameras the printer host knows about.** That's PrinterKit's `Webcams` capability: Moonraker's webcam list and OctoPrint's webcam settings ([D-39](../decisions/D-39-printers-connectors-and-capabilities.md)). Fluidd, Mainsail, Mobileraker and OctoApp work the same way.
- **Most cameras that already watch a printer live in a smart-home app:** Apple Home, Google Home, Ring, or a home server (Home Assistant, Frigate, Scrypted). Printer software can't see them, so people buy a second camera for the printer host, or go without.
- **Without a camera, features degrade:**
  - [D-17](../decisions/D-17-remote-start-safety.md)'s remote-start preflight loses its latest frame of the bed and falls back to a plain checkbox;
  - there's no live view;
  - there's nothing to put in a notification, a timelapse, or failure detection.

## The fix: cameras are their own sources, linked to printers
- **A camera source** finds cameras and gives a live view, snapshots, or both. A printer's host is one source among several, so nothing is lost.
- **Any camera links to any printer:** a main camera, plus extras such as a nozzle camera. The link lives on the device, and any credentials go in the Keychain.
- **Screens ask for capabilities, never the source,** the way printers work (D-39). The capabilities are:
  - a live view;
  - snapshots;
  - **images we can keep** (the app can read the pixels);
  - away from home;
  - audio;
  - Picture in Picture.

  A feature that needs images we can keep (timelapse, failure detection, a snapshot in a notification) only offers cameras that have them.
- **[D-36](../decisions/D-36-use-as-much-or-as-little-as-you-want.md):** a camera works without the Pi, without a printer connection (watch an export-only printer), and without any other feature.
- **[D-24](../decisions/D-24-positioning.md):** local sources stay local. HomeKit stays on the device, and Apple's own home hub carries it away from home. Cloud sources are explicit opt-ins.

## Sources
From research on 2026-12-14. Entries marked "to verify" weren't confirmed against official docs.

| Source | Live view | Images we can keep | Away from home | Needs | When |
|---|---|---|---|---|---|
| **Apple Home (HomeKit)** | Yes, drawn by iOS (`HMCameraView`) | **No.** iOS draws HomeKit video in a separate system process, so the app can show it but never read it. | Through a home hub (Apple TV or HomePod); to verify for third-party apps | The HomeKit capability and a permission prompt | **First:** Alex's camera |
| **Printer host: Moonraker** (Crowsnest with ustreamer or camera-streamer) | MJPEG; WebRTC or HLS where served | Yes (`snapshot_url`) | Over Tailscale | The Moonraker connector | **First** (already in PrinterKit) |
| **Printer host: OctoPrint** | MJPEG | Yes | Tailscale, or OctoEverywhere (an opt-in cloud) | The API key | **First** (already in PrinterKit) |
| **By address:** an MJPEG stream or a JPEG snapshot URL (IP cameras, go2rtc, Frigate, Home Assistant, Scrypted, ustreamer) | MJPEG, or snapshots refreshed every second or two | Yes | Tailscale or a VPN | The URL, and a token if it needs one | **First** |
| **HLS** (go2rtc, Home Assistant, camera-streamer) | Yes, with `AVPlayer` (3 to 10 s behind) | Through its snapshot URL | Tailscale | The URL | Next |
| **PrusaLink cameras, Prusa Connect** | Snapshots | Yes | Connect (cloud, opt-in) | A token | With the PrusaLink connector; to verify |
| **Bambu, in LAN mode** | RTSPS (X1); JPEG over TLS (P1, A1) | Yes | No (LAN only) | The access code | With the Bambu connector (D-39), later; to verify |
| **RTSP or ONVIF, directly** | Needs a player library (VLC or FFmpeg: large, LGPL) | — | A VPN | The multicast entitlement, for discovery | Through a bridge instead |
| **Google Nest** (Device Access, or the Google Home APIs) | WebRTC | Limited | Yes (Google's cloud) | A $5 developer registration, an OAuth review, and a WebRTC library | Later, opt-in |
| **Ring, Blink** (Amazon) | No official API | — | — | — | Only through a bridge; never in the app, because of their terms |

**Bridges make it universal.** A camera Thingforge can't reach directly can still be used in either of two ways:
- bridge it into Apple Home, with Scrypted or Homebridge;
- re-serve it as MJPEG, HLS and snapshots, with go2rtc (MIT), Frigate or Home Assistant.

The camera guide documents both recipes. `infra/pi` can offer go2rtc as an optional step, never a required one (D-36).

## Steps, in order
| # | Step | Issue | State |
|---|---|---|---|
| 1 | **The Live camera pattern** in the kit: family 17 in [the Gallery spec](done/ui-overhaul/phase-0/gallery.md), built in Baseline: themes and patterns with sample footage | h3ckman/forge-ios#234 | planned |
| 2 | **WebcamKit**, a new package beside PrinterKit. It's named with the 3D-printing world's own word for a printer's camera (Moonraker's and OctoPrint's `webcams`), so nobody reads it as the phone's camera. Its core is Foundation only and builds on Linux: the camera, source, capability and link models; MJPEG and snapshot sources; mapping from PrinterKit's `Webcam`. Apple-only parts go in `WebcamKitApple`: the HomeKit source and the players (ours for MJPEG and snapshots, `HMCameraView` wrapped for HomeKit). No new dependencies | to open in forge-ios | not started |
| 3 | **Add a camera** in printer settings: the source picker, grouped as This Printer, Apple Home and By Address | to open | not started |
| 4 | **The Printer tab** shows the camera tile, which opens the live view with the print status on top. It ships with Phase 1, the Printer pilot, kit first | to open | not started |
| 5 | **D-17's preflight** uses any linked camera: a live HomeKit view, or the latest frame | to open | not started |
| 6 | **Test HomeKit with Alex's camera,** at home and away through his hub | — | not started |
| 7 | **HLS,** and the camera guide's bridge recipes (go2rtc, Scrypted, Homebridge) | to open | not started |

Step 2 can be built beside the UI overhaul, because it's a new package. Steps 3 to 5 land with the Printer pilot.

## Next: a spare iPhone as the printer camera
This also reaches older hardware, and a bigger App Store audience (Alex, 2026-12-14).
- **A small separate app, Thingforge Camera,** with its own App Store listing (Alex, 2026-12-14: a simple separate app is fine). It's kept apart from Thingforge so it can support much older iOS versions than the main app's iOS 27. A phone from the drawer becomes a printer camera.
- **It serves MJPEG and snapshots** on the local network, behind a pairing token. It announces itself over Bonjour, so Thingforge finds it with no typing.
- **It can register with Moonraker as a webcam** (`server.webcams.post_item`). Then Fluidd, Mainsail and Mobileraker see it too, so it's useful to everyone, not only Thingforge users.
- **It owns its pixels,** so it can do what HomeKit cameras can't:
  - a timelapse at each layer change;
  - snapshots for notifications, through forge-hub;
  - later, failure detection on the phone itself.
- **Cool and awake:**
  - the screen dims to black while it stays plugged in;
  - frame rate and resolution are capped;
  - focus and exposure lock on the bed;
  - it watches its thermal state.
- **The pitch:** "Turn an old iPhone into a printer camera." The listing needs Alex's OK before it ships ([`guides/working-with-claude.md`](../guides/working-with-claude.md), *Ask Alex first*).
- **Its lowest iOS version** is set by what it needs (AVFoundation, Network.framework) and by which old iPhones we want to reach; pick it when the app is planned.
- **Its icon is a variant of Thingforge's:** the anvil and spark, a small camera-lens mark over them, and a background tint of its own.
  - `tools/icons/build.py` gets a variants table, so every icon is built from the same source layers plus a few settings: an overlay drawn by the script, colours, and the glow. There's no new art, and nothing is hand-edited.
  - Each variant gets every output the main icon has: Icon Composer layers, light, dark and tinted (mono), the App Store icon, and the Android, web and GitHub icons.
  - The same table makes the Gallery's own icon, and the alternate icons people can pick in an app's Settings (Light, Dark, Mono).
- **Not an App Clip.** Apple says App Clips support the same devices as the full app, can't use Bonjour, can't run in the background, and are removed after a while unused. A low-minimum version of Thingforge itself would mean lowering every package and gating all its iOS 27 code.
- **Cheap to do now:** keep WebcamKit's serving side free of iOS 27-only APIs, so the camera app can reuse it.

## Monitor mode, and HomeView
- **Monitor mode:** an old iPad or iPhone becomes a dedicated print monitor. It shows the live camera, status and alerts, always on, and it can run timelapses for cameras the hub can't reach.
- **HomeView,** Apple's home hub with a screen: $299, on sale since 2026-11-13, not sold in the EU. As of 2026-12-14:
  - **No native apps yet.** There's no App Store, SDK or simulator. The only third-party route Apple names is CarPlay audio and video apps, run from a paired iPhone, and a printer monitor fits neither.
  - **Widgets appear to be allowed.** Apple's licence agreement and widget guidelines mention HomeView, according to developer reports. So Thingforge's printer widgets should come in large sizes that read from across a room.
  - **Siri on HomeView** acts across apps through a paired iPhone. Whether it runs third-party intents isn't confirmed; if it does, the [Siri AI plan](siri-ai.md) carries over.
  - **Cameras:** HomeView's Home Camera view already shows HomeKit cameras, so Alex's printer camera is on it today, through Apple Home.
  - **Watch WWDC 2027** for a HomeView SDK. Until then, monitor mode on an iPad is the native route.

## Later
- **Timelapse from any camera that gives images we can keep.** Take a snapshot at each layer change (Moonraker sends the event) and assemble them on the device. forge-hub can keep capturing while the phone sleeps.
- **Snapshots in notifications** when a print finishes, fails or pauses. forge-hub grabs one from a camera on the network and attaches it; opt-in.
- **Failure detection on the device** (opt-in). A small Core ML model watches snapshots for spaghetti or a detached print and asks "Pause?". It never acts alone unless the person turns that on (D-17's spirit). The model's licence gets checked first (D-23).
- **More:**
  - several cameras per printer, and a grid of all printers;
  - Picture in Picture, for MJPEG and HLS;
  - Siri and Shortcuts ([siri-ai.md](siri-ai.md));
  - a widget with the latest snapshot;
  - Google Nest as an opt-in source.

## Checks before building
- **HomeKit away from home** through a hub, for a third-party app: test it with Alex's camera.
- **App Store guideline 2.5.1** says the HomeKit framework "should provide home automation services". A plain description of the use is enough (Alex, 2026-12-14): "watch your printer with your Home camera".
- **Picture in Picture with `HMCameraView`:** assume it isn't possible.
- **The OctoPrint 1.9+ webcam API and PrusaLink's camera endpoints:** verify them when those connectors are built.
- **ONVIF discovery** needs Apple's multicast entitlement. Skip it while bridges are enough.

## How we'll know it's done
- Alex's Apple Home camera shows on the Printer tab and in the preflight, at home and away from home, with the print status on top.
- A Crowsnest webcam and an MJPEG or snapshot address work the same way, with no setup on the printer host.
- The Gallery shows the Live camera pattern in every state, and its checks pass.
