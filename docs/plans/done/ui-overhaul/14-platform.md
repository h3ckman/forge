# 14 · Platform features: now, next, later

**Status:** Done, parked (2026-12-21) · **Part of:** [the UI overhaul](../../ui-overhaul/README.md) · **Updated:** 2026-12-21

**Outcome:** The "now" list is mostly built: the Live Activity and Siri (Phase 1), Spotlight (P2.4), zoom transitions, slicing in the background. "Next" and "later" wait for after the overhaul, as the file itself says.

Everything here works without our own server unless marked. The research is from 2026-12-14 (WWDC25 and WWDC26).

## Now (in the UI overhaul: it finishes things we have)
| Feature | What we do |
|---|---|
| Liquid Glass (26, refreshed in 27) | Standard controls everywhere. Glass only on floating tools (camera capture bar, canvas tools). Bars untinted. Ember checked at both ends of iOS 27's glass slider |
| Live Activity | The theme, the heat scale, time left in `numericDisplay`. Scan builds get one too. It shows on the Mac menu bar and CarPlay in 26, and in the landscape Dynamic Island in 27. **Updates while the app is away need APNs, so the hub** |
| `BGContinuedProcessingTask` (26) | Building a scan and long slices continue with system progress. GPU where iOS offers it (M-series iPads) |
| Foundation Models (26; images and OCR tools in 27) | Describe and Notes in Create ([05](05-create.md)), with `@Generable` template choices. Image input reads a photo of a broken part or a spool label |
| Camera Control (18, iPhone 16+) | Already in Create. Add a LockedCameraCapture extension so it opens Measure from the Lock Screen |
| Core Spotlight | Index models and projects with thumbnails ([08](08-sharing.md)). iOS 27's `SpotlightSearchTool` lets the on-device model answer "the hinge I printed in May" |
| App Intents and Siri (27: App Schemas, `LongRunningIntent`; 27.3: Siri AI) | "How long is left?", "Pause the print", "Open my hook project". Never start a print without the preflight (D-17). The Siri AI work has its own plan: [siri-ai.md](../../siri-ai.md) |
| iPadOS windows and menu bar (26) | Projects side by side; menu commands (Slice ⌘R, Print ⌘P, Add Model ⌘O). `UIRequiresFullScreen` is deprecated: check we don't set it |
| Zoom transitions (18) | Tiles into model pages ([03](03-type-icons-motion.md)) |
| `TabRole.prominent` (27, to confirm) | A candidate for the Create tab, if it reads as native |

## Next (after the pass; issues labelled `after-polish`)
| Feature | Why |
|---|---|
| Control Center controls (18) | Pause, the printer light, the webcam. Never start a print |
| Interactive widgets (17; push in 26) | Printer status, the current print with a camera frame, recent projects. Push updates need APNs (the hub) |
| Visual Intelligence (26) | Point the camera at a broken part and see matching templates, projects and catalogue models (`semanticContentSearch`) |
| NFC spools (OpenPrintTag) | Tap a spool to set the filament. iPhone only, as iPads have no NFC. Check the specification's licence (MIT or GPL reports) |
| AlarmKit | A countdown to "print done" that rings like an alarm |
| Swift Charts 3D `SurfacePlot` (26) | Bed mesh in Printer health |
| SwiftUI `WebView` (26) | Fluidd in the app (D-16), replacing the old web view |
| Local Push Connectivity | Printer alerts on the home network without APNs. Needs Apple's approval for the entitlement |
| Multicast entitlement | Needed for Elegoo and Bambu discovery. **Request it early** ([09](09-printers.md)) |
| AccessorySetupKit (18) | Pairing a Pi that advertises BLE or a setup hotspot, without the Bluetooth prompt. Only if `infra/pi` advertises |

## Later
| Feature | Note |
|---|---|
| visionOS | The iPad app runs there today. Look at models in space, and splats from 27 |
| ARKit object tracking (27) | Overlay a part on the real object to check the fit. Reference objects are trained on a Mac |
| App Clips | A printer QR without the app. Needs an App Store build (D-38) |
| Background Assets (Apple-hosted packs, 26) | Profile packs and the AI model. Needs App Store Connect |
| Wi-Fi Aware, Matter | No printers support them today |
