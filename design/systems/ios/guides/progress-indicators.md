# Progress indicators

A spinner, a bar or a gauge that shows work under way, how far it has got, or where a value sits in its range.

**SwiftUI:** `ProgressView` (a spinner without a value, a bar with one) and `Gauge` (`.accessoryCircular`, `.accessoryCircularCapacity`, `.accessoryLinear`, `.accessoryLinearCapacity`, `.linearCapacity`). **UIKit:** `UIActivityIndicatorView` and `UIProgressView`. **Roles:** `tint` (the bar's fill and a gauge's default tint), `text-secondary` (the spinner and status text), `text-primary` (values). Data colours, such as a temperature scale, stay separate from the accent (convention 7).

## When to use
- **Spinner:** work of unknown length: finding printers on the network, loading files, connecting. Show it where the result will appear.
- **Bar:** work with a known fraction: a print's progress, an upload, a slice, a download. Pair it with the number ("42 %", "1 h 12 min left").
- **Gauge:** a value in a range rather than work in progress: nozzle and bed temperature against their limits, spool left, Pi storage. Gauges belong in status tiles, chip rows and cards.
- **Loading keeps the layout (convention 12):** the group keeps its shape with a spinner in place, then the result text appears in the same spot. Don't swap the whole screen for a loading view, and don't block it with a modal spinner.
- **Live status goes in the subtitle (convention 13):** "Printing, 42 %" under the large title, with the bar in the content.
- Not for a value the user sets (that's a slider), and not for a few seconds of work that finishes before a spinner would be seen.

## How it works
- **Spinner:** a ring of fading spokes that turns. In a list row it sits trailing, or replaces the row's value; `controlSize(.large)` for a centred loading state. A label under it says what's happening ("Looking for printers…").
- **Bar:** a thin capsule track that fills from the leading edge. It has an optional label above and a current-value label below. Use one bar per task; don't stack bars for steps of one job.
- **Timer bar:** `ProgressView(timerInterval:)` runs by itself between two dates, for a countdown the system can animate without updates.
- **Gauges:**
  - `.accessoryCircular`: an open ring with a marker for the value, the value in the middle and the ends labelled. A temperature on its scale.
  - `.accessoryCircularCapacity`: a closed ring that fills, the value in the middle. Spool left, storage used.
  - `.accessoryLinear` and `.linearCapacity`: the same as a horizontal bar with a marker or a fill.
  - Tint a gauge with a `Gradient` for a heat scale (blue to red); the marker shows where the value sits.
- A finished task replaces the bar with its result text (Done, a check, the time it took); a failed one with what failed and a retry.
- SwiftUI draws all of these. Designs place the system's indicator; they never redraw a spinner or a ring.
- **iPhone and iPad:** the same controls. On iPad, a bar in a wide card keeps a readable width; status tiles with gauges flow into more columns.

## How it appears and leaves
- **Spinner:** appears in place, and only once the work has run for a moment, so quick work doesn't flash it. The result replaces it in the same spot with a cross-fade.
- **Bar:** updates with a short ease as new values arrive. Value text beside it changes with a numeric text transition so digits roll.
- **Gauge:** the marker or fill eases to new values.
- **Haptic:** none while running. A finished long task can play `sensoryFeedback(.success)` (or `.error`) once, if the user is likely watching.
- **Reduce Motion:** the spinner still turns (it stays in place); bars and gauges jump to new values without easing, and digits change without rolling.

## Accessibility
- VoiceOver reads a spinner as "in progress" with its label, and a bar or gauge as its label and value ("Print progress, 42 percent"). Give gauges an `.accessibilityValue` in their units ("215 degrees of 260").
- Announce the end of a long task (`AccessibilityNotification.Announcement`) when the user may not be looking at it.
- Dynamic Type grows the labels and value text; keep the value text outside a small circular gauge so it can grow.
- Contrast: the bar's fill against its track, and a gauge's marker against its gradient, must be visible in both appearances. Don't rely on colour alone: a temperature gauge shows the number too.
- Increase Contrast darkens tracks; Reduce Transparency affects nothing here unless the indicator sits on glass, where the system makes the glass solid.

## SwiftUI and UIKit
Loading in place, then the result in the same spot (convention 12), and a print's progress bar:

```swift
import SwiftUI

struct FindPrintersExample: View {
    @State private var found: [String]?
    @State private var progress = 0.42

    var body: some View {
        List {
            Section("On this network") {
                if let found {
                    if found.isEmpty {
                        Text("No printers found")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(found, id: \.self) { Text($0) }
                    }
                } else {
                    HStack {
                        Text("Looking for printers…")
                            .foregroundStyle(.secondary)
                        Spacer()
                        ProgressView()
                    }
                }
            }

            Section("Benchy") {
                ProgressView(value: progress) {
                    Text("Printing")
                } currentValueLabel: {
                    Text(progress, format: .percent)
                        .contentTransition(.numericText(value: progress))
                }
            }
        }
        .animation(.default, value: found)
        .task {
            try? await Task.sleep(for: .seconds(2))
            found = ["Ender 3 Pro"]
        }
    }
}
```

Gauges for a status tile row: a temperature on a heat scale and the spool left:

```swift
import SwiftUI

struct PrinterGaugesExample: View {
    var nozzle = 215.0
    var spoolLeft = 0.35

    var body: some View {
        HStack {
            Gauge(value: nozzle, in: 0...260) {
                Text("Nozzle")
            } currentValueLabel: {
                Text(nozzle, format: .number.precision(.fractionLength(0)))
            } minimumValueLabel: {
                Text("0")
            } maximumValueLabel: {
                Text("260")
            }
            .gaugeStyle(.accessoryCircular)
            .tint(Gradient(colors: [.blue, .orange, .red]))
            .accessibilityValue("\(Int(nozzle)) degrees of 260")

            Gauge(value: spoolLeft) {
                Text("Spool")
            } currentValueLabel: {
                Text(spoolLeft, format: .percent)
            }
            .gaugeStyle(.accessoryCircularCapacity)
        }
    }
}
```

UIKit:

```swift
import UIKit

final class UploadProgressViewController: UIViewController {
    private let spinner = UIActivityIndicatorView(style: .medium)
    private let bar = UIProgressView(progressViewStyle: .default)

    override func viewDidLoad() {
        super.viewDidLoad()
        spinner.hidesWhenStopped = true
        spinner.accessibilityLabel = "Connecting"
        spinner.startAnimating()

        bar.progress = 0.42
        bar.accessibilityLabel = "Upload"
        bar.accessibilityValue = "42 percent"

        let stack = UIStackView(arrangedSubviews: [spinner, bar])
        stack.axis = .vertical
        view.addSubview(stack)
    }

    func uploadDidProgress(to fraction: Float) {
        spinner.stopAnimating()
        bar.setProgress(fraction, animated: !UIAccessibility.isReduceMotionEnabled)
        bar.accessibilityValue = "\(Int(fraction * 100)) percent"
    }
}
```
