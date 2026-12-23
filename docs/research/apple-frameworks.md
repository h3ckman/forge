# Apple frameworks worth building on (2026-12-11)

Alex wants tight hardware and system integration where it helps (D-25, D-24). What Forge uses already, what to add, and in what order. Android equivalents come with the Android app (D-29). Check each against the current SDK before building.

## Already in use or decided
SwiftUI, Metal (G-code preview), ARKit and RealityKit Object Capture (D-45, scan to model), TipKit (app guides, D-49), Foundation Models (D-51), Background Assets (the on-device model download), Network framework and Bonjour (printer discovery), Core Haptics, StoreKit (later, D-38), App Intents (planned, D-51).

## Add, in order
| Framework | What it gives Forge | Notes |
|---|---|---|
| **ActivityKit** (Live Activities, Dynamic Island) | Print progress, layer, time left and temperatures on the Lock Screen and in the Dynamic Island, also on a paired Watch and in CarPlay's dashboard | Local updates while the app runs; remote updates need push (the hub's APNs, D-24 opt-in). The single most visible integration for a printing app | **First version built (forge-ios#50).**
| **UserNotifications** (time-sensitive) | "Print done", "print failed: heater fault" (with the printer doctor's finding), "first layer done, check it" | Local while connected; push through the hub when away | **First version built (forge-ios#50).**
| **WidgetKit** | Printer status widgets (Home Screen, Lock Screen, StandBy), Control Center controls such as "Pause print" | No control may start a print (D-17); stop needs the hold-to-confirm rule, so maybe not a control at all |
| **App Intents** | Siri, Shortcuts, Spotlight and Apple Intelligence: "how long is left on my print", "slice this for the Ender", "pause the printer" | Also how a user's own AI drives Forge (D-51) | **First version built (forge-ios#50).**
| **Quick Look** (preview and thumbnail extensions) | STL, 3MF and G-code previews and thumbnails in Files, Mail and Messages, system-wide | Uses GCodePreview and the mesh renderer; a big everyday win | **First version built (forge-ios#47).**
| **Share extension** | "Open in Forge" / "Slice in Forge" from Safari, Files, Printables and MakerWorld pages | Imports into a project (D-12) | **First version built (forge-ios#47).**
| **AR Quick Look / RealityKit** | See a model life-size on your desk before printing; check fit against the real object | Exports a USDZ of the model; no new code path for viewing | **First version built (forge-ios#47).** View in AR exports a life-size USDZ (USDKit `exportPackage`, metres Y-up) and hands it to AR Quick Look (forge-ios#65); our own RealityKit view returns only for *check fit*.
| **Vision / VisionKit** | Read filament spool labels and printer QR codes (DataScanner); measure from photos (D-45) | On device |
| **Core NFC** | Tap a spool's NFC tag to set the material (OpenPrintTag and similar open spool-tag formats) | Check the formats' licences and readers |
| **Core ML / Vision on the webcam** | Failure detection ("spaghetti") from the printer's camera, feeding the printer doctor (D-50) | Opt-in; a model with a suitable licence; runs on the phone or the hub |
| **BGContinuedProcessingTask** (Background Tasks) | Long slices and reconstructions keep going with system progress UI when the app is left | Already relevant to real slicing and scan to model |
| **PencilKit** (iPad) | Sketch an outline on a photo or blank page and extrude it in Create | A natural Custom-mode tool |
| **Handoff / NSUserActivity** | Start on iPhone, continue the same project on iPad or the Mac | Cheap once projects are in iCloud Drive |
| **Matter (MatterSupport, Home)** | Power the printer off after a print through a smart plug the user already has | Safety rules apply: never power off while hot or printing |

## Watch, not yet
AccessorySetupKit (privacy-preserving pairing; matters if a Bluetooth or Wi-Fi accessory printer appears), Wi-Fi Aware, watchOS app beyond Live Activities, visionOS (inspect models in space), CloudKit (only if print-record sync needs more than iCloud Drive; D-24), JavaScriptCore (only if plug-ins ever need scripting in the app, under guideline 4.7's rules; [`plugins-and-downloaded-code.md`](plugins-and-downloaded-code.md)).

## Metal, beyond the G-code preview
Metal already draws the G-code preview and runs the on-device model (llama.cpp). Further uses, roughly by value:
- **Print-risk heatmaps on the model:** overhang angles, thin walls, small features below the nozzle width and bridge lengths, computed per face on the GPU and painted on the mesh before slicing (feeds the printer doctor's "before you print" side and the AI's advice).
- **Live template and edit previews:** rebuild and draw parts as sliders move, with GPU tessellation of curves.
- **Print simulation:** play the G-code back with deposited material growing layer by layer, the time-lapse of a print before it happens.
- **Our engine on the GPU (D-32):** slicing a mesh into layers and filling infill are data-parallel; Metal compute (and the same on Vulkan for Android) could speed N2/N3 on large models. A research item for the engine, measured on the scoreboard.
- **Capture:** fusing LiDAR depth and photo features for coverage checks and measurements in real time.
