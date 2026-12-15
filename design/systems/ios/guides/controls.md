# Controls

Buttons and toggles the app offers to the system, which people place in Control Center, on the Lock Screen, on the Action button or on the Camera Control, and use without opening the app.

**SwiftUI:** WidgetKit's `ControlWidget` with `StaticControlConfiguration` or `AppIntentControlConfiguration`, `ControlWidgetButton`, `ControlWidgetToggle`, `ControlValueProvider`, `.controlWidgetActionHint(_:)`; App Intents for the action (`AppIntent`, `SetValueIntent`, `OpenIntent`, `CameraCaptureIntent`). **UIKit:** none: controls are declared in SwiftUI inside a widget extension. **Roles:** none in the control itself: the system draws it in its own glass and colours; the tint comes from `.tint(_:)` on the control (use `tint`, once).

## When to use
- One quick action or one on/off state people want from anywhere: open the printer's camera, toggle the printer's light, start a scan. Each control does one thing.
- **Button** (`ControlWidgetButton`) for an action or opening a screen. **Toggle** (`ControlWidgetToggle`) for a state that can be read back (light on or off).
- **Camera Control-style control:** a button whose action is a `CameraCaptureIntent` opens straight into the app's capture screen (Create › Scan). It's the kind of control people can put on the Camera Control and the Lock Screen camera spot.
- Never a control that starts a print or moves the printer: those go through the app's preflight (D-17). Pause and stop are also too consequential for a one-tap control.
- A control that needs the network (the printer's light) must fail visibly and quietly: it shows its last known state and opens the app if the printer can't be reached.
- Not a widget: a control shows only a symbol, a title and a short value.

## How it works
- A control has a **symbol**, a **title** (its name in the gallery and in large sizes) and, for toggles, a **value label** for on and off ("On", "Off", or a symbol variant). The system lays it out as a circle in Control Center (or larger tiles the reader picks), a circle on the Lock Screen, or a menu item on the Action button.
- **Actions run as App Intents.** A button runs its intent in the background, or opens the app if the intent asks to (`OpenIntent`, or `supportedModes` with a foreground mode). A toggle's intent receives the new value.
- **Current state** comes from a `ControlValueProvider`: the system asks for it when the control appears. Return quickly; use the last known value and refresh with `ControlCenter.shared.reloadControls(ofKind:)` when it changes.
- **Configurable controls** (`AppIntentControlConfiguration`) let the reader pick which printer a control targets.
- **Action hint:** `.controlWidgetActionHint` on the control's label gives the short phrase shown on the Action button ("Open Camera").
- **Camera capture:** a `CameraCaptureIntent` launches the app's capture experience; from the Lock Screen that needs a locked camera capture extension (LockedCameraCapture) that runs without unlocking and saves only into the app's own space.
- **iPhone and iPad:** controls are in Control Center on both; the Lock Screen and Action button placements and the Camera Control are iPhone only.

## How it appears and leaves
- The reader adds a control from the controls gallery; the system animates it into place.
- **Tap:** a button gives a brief press and runs; a toggle flips its symbol and value label with a symbol effect and tints when on.
- The value updates in place when the provider reports a change.
- **Haptic:** the system plays the control's feedback. Don't add any.
- **Reduce Motion:** symbol effects become simple swaps.

## Accessibility
- VoiceOver reads the title and, for toggles, the state. Titles are short and say the thing, not the action ("Printer Light", not "Toggle the light").
- Symbols: SF Symbols with an on and off variant (`lightbulb` and `lightbulb.fill`) so state isn't only colour.
- The system sizes controls and their hit targets; Dynamic Type applies to their titles in larger tiles.
- Contrast and Reduce Transparency are handled by the system's glass.

## SwiftUI and UIKit
A button control that opens the printer's camera, and a toggle for the printer's light with its current value:

```swift
import AppIntents
import SwiftUI
import WidgetKit

struct OpenPrinterCameraIntent: AppIntent {
    static let title: LocalizedStringResource = "Open Printer Camera"
    static let supportedModes: IntentModes = .foreground

    func perform() async throws -> some IntentResult {
        .result()
    }
}

struct SetPrinterLightIntent: SetValueIntent {
    static let title: LocalizedStringResource = "Set Printer Light"

    @Parameter(title: "Light on")
    var value: Bool

    func perform() async throws -> some IntentResult {
        .result()
    }
}

struct PrinterLightValueProvider: ControlValueProvider {
    var previewValue: Bool { false }

    func currentValue() async throws -> Bool {
        false
    }
}

struct PrinterCameraControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "app.thingforge.control.camera") {
            ControlWidgetButton(action: OpenPrinterCameraIntent()) {
                Label("Printer Camera", systemImage: "web.camera")
            }
        }
        .displayName("Printer Camera")
        .description("Opens the live view of your printer.")
    }
}

struct PrinterLightControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "app.thingforge.control.light", provider: PrinterLightValueProvider()) { isOn in
            ControlWidgetToggle("Printer Light", isOn: isOn, action: SetPrinterLightIntent()) { on in
                Label(on ? "On" : "Off", systemImage: on ? "lightbulb.fill" : "lightbulb")
                    .controlWidgetActionHint(on ? "Turn Off" : "Turn On")
            }
        }
        .displayName("Printer Light")
    }
}
```

A Camera Control-style control that opens straight into scanning:

```swift
import AppIntents
import SwiftUI
import WidgetKit

struct StartScanCaptureIntent: CameraCaptureIntent {
    static let title: LocalizedStringResource = "Scan an Object"

    func perform() async throws -> some IntentResult {
        .result()
    }
}

struct ScanObjectControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "app.thingforge.control.scan") {
            ControlWidgetButton(action: StartScanCaptureIntent()) {
                Label("Scan Object", systemImage: "cube.transparent")
                    .controlWidgetActionHint("Scan")
            }
        }
        .displayName("Scan Object")
        .description("Opens Thingforge's scanner.")
    }
}
```

Refreshing a control from the app when the state changes elsewhere:

```swift
import SwiftUI
import WidgetKit

struct LightStateRefreshExample: View {
    @State private var lightOn = false

    var body: some View {
        Toggle("Printer light", isOn: $lightOn)
            .onChange(of: lightOn) {
                ControlCenter.shared.reloadControls(ofKind: "app.thingforge.control.light")
            }
    }
}
```
