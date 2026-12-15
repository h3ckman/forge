# Toggles

A switch that turns one setting on or off, and takes effect at once.

**SwiftUI:** `Toggle` (the default `.switch` style; `.button` style in toolbars and chip rows). **UIKit:** `UISwitch`. **Roles:** `toggle-on` (the track when on), `text-primary` (the label).

## When to use
- One setting that is either on or off and applies straight away, in a settings row or a form.
- Every toggle is explained, by the section's footer or an inline line under the row (convention 10).
- Toggles stay system green in every theme (convention 7). Don't tint them with the accent.
- Not for an action (use a button) or for choosing among options (use a picker). In a toolbar or a row of chips, use a button-style toggle, which fills when on.
- A setting that needs a confirmation or takes time (connecting to a printer) isn't a toggle: use a button with a progress state.

## How it works
- In a list row, the label leads and the switch trails. The whole row toggles it.
- The switch is a capsule track with a round-ended knob. Off, the track is a grey fill; on, it's green and the knob sits at the trailing end.
- While a finger is down, the knob becomes a Liquid Glass lens that magnifies the track beneath it.
- A disabled toggle is dimmed and doesn't respond; it keeps its on or off state visible.
- SwiftUI sizes and draws all of this. Designs place the system's toggle as it is; they never redraw it.

## How it appears and leaves
- It doesn't present: it sits in its row, and appears with the row.
- **Switching:** the knob slides across on a spring and the track cross-fades between grey and green. The glass lens grows from the knob on touch and settles back on release.
- **Haptic:** the system plays a light tick when the value changes. Don't add `sensoryFeedback` on top.
- **Reduce Motion:** the knob moves without overshoot; the colour change stays.

## Accessibility
- VoiceOver reads the label, "switch button", and "on" or "off"; double-tap toggles it. A toggle without a visible label needs an accessibility label (`.labelsHidden()` keeps the label for VoiceOver).
- Settings › Accessibility › Display & Text Size › On/Off Labels adds a bar or ring inside the track. The system draws it; designs don't.
- The row is the hit target, at least 44 points tall, and grows with Dynamic Type; the label wraps rather than truncating.
- Colour isn't the only cue: the knob's side says on or off.

## SwiftUI and UIKit
A toggle in a form, explained by its footer:

```swift
import SwiftUI

struct NotifyToggleExample: View {
    @State private var notifyWhenDone = true

    var body: some View {
        Form {
            Section {
                Toggle("Notify when a print finishes", isOn: $notifyWhenDone)
            } footer: {
                Text("Sends a notification to this iPhone when the printer reports done.")
            }
        }
    }
}
```

A button-style toggle in a toolbar, and a toggle whose label only VoiceOver reads:

```swift
import SwiftUI

struct ToggleStylesExample: View {
    @State private var showsGrid = false
    @State private var locksAspect = true

    var body: some View {
        NavigationStack {
            Toggle("Lock aspect ratio", isOn: $locksAspect)
                .labelsHidden()
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Toggle(isOn: $showsGrid) {
                            Label("Grid", systemImage: "grid")
                        }
                        .toggleStyle(.button)
                    }
                }
        }
    }
}
```

UIKit:

```swift
import UIKit

final class NotifySwitchViewController: UIViewController {
    private let notifySwitch = UISwitch()

    override func viewDidLoad() {
        super.viewDidLoad()
        notifySwitch.isOn = true
        notifySwitch.accessibilityLabel = "Notify when a print finishes"
        notifySwitch.addAction(UIAction { [weak self] _ in
            guard let self else { return }
            print("Notify:", self.notifySwitch.isOn)
        }, for: .valueChanged)
        view.addSubview(notifySwitch)
    }
}
```
