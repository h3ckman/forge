# Segmented controls

A row of two to five segments, one selected, that switches a view or a value at once.

**SwiftUI:** `Picker` with `.pickerStyle(.segmented)`. In a toolbar on iOS 27, `.pickerStyle(.tabs)` for switching a page's top-level view (see [Pickers](pickers.md)). **UIKit:** `UISegmentedControl`. **Roles:** `text-primary` (segment labels). The track and the selected pill are the system's own greys; no accent, segmented controls stay neutral.

## When to use
- **Instant switches (convention 16):** a choice that takes effect the moment it's tapped, with every option visible: Models or Prints, Status or Camera, D, W, M, Y on a chart.
- Two to five short segments on iPhone; a few more fit on iPad, but keep the same set on both. Labels are one or two words, or symbols; never mix text and symbols in one control.
- **Top segmented capsule:** switching whole pages from the top (Library: Models or Prints). On iOS 27, put it in the toolbar's principal place with `.tabs`, which draws like a small tab bar; `.segmented` in a `safeAreaBar` under the title also works.
- **Time-range picker:** segments above a chart; the chart rescales when the range changes.
- Not for options that need explanation (push a list with a footer), long lists (a menu picker), or visual options (picture cards) (convention 16). Not for actions: a segment selects, it doesn't do.
- Not for on/off: that's a toggle.

## How it works
- A capsule track with the segments in a row; the selected segment sits in a raised pill. All segments share the width equally unless the labels differ a lot.
- Tapping a segment selects it. Dragging the selected pill slides it to a neighbour; while it's held, the pill becomes Liquid Glass that magnifies the label beneath (iOS 26).
- A disabled segment dims and can't be selected; the rest still work.
- In a list row or in content, `.segmented` and iOS 27's `.tabs` look the same; in a toolbar, `.tabs` draws its own glass capsule (see [Pickers](pickers.md)).
- SwiftUI sizes the control, fits the labels and draws the pill. Designs place the system's control as it is.
- **iPhone and iPad:** the same control. On iPad, a segmented control in content keeps a readable width instead of spanning the window. When a page switcher would need more than five segments on iPhone, it's a menu or a tab, not a wider control.

## How it appears and leaves
- It appears with its row or its bar. A toolbar control sits in the bar's glass and scrolls with nothing.
- **Switching:** the pill slides to the new segment on a spring and the labels cross-fade their weight. Content below changes in place with a cross-fade; don't slide pages sideways for a segmented switch.
- **Haptic:** leave it to the system; don't add `sensoryFeedback`.
- **Reduce Motion:** the pill moves without overshoot, or cross-fades; the content cross-fades.

## Accessibility
- VoiceOver reads each segment as a button with its label, "selected" on the current one, and "1 of 3". With `.tabs`, VoiceOver announces the segments as tabs. Symbol-only segments need text for VoiceOver: an `Image` with `.accessibilityLabel`. Don't count on a `Label` to show its symbol: `.tabs` shows the text only.
- Each segment is a hit target at least 44 points tall; the system pads the control in rows and bars.
- Dynamic Type grows the labels; at the largest sizes long labels truncate, so keep them short, and test every size. If a label no longer fits, switch to a menu picker at accessibility sizes.
- Contrast: the selected pill differs from the track by fill and by label weight, not by colour alone. Increase Contrast adds borders; the system draws them.
- Reduce Transparency turns the glass pill and toolbar capsule solid.

## SwiftUI and UIKit
A page switcher at the top, and segments over a chart:

```swift
import SwiftUI

struct LibraryScopeExample: View {
    enum Scope: Hashable { case models, prints }
    enum Range: Hashable { case day, week, month, year }

    @State private var scope = Scope.models
    @State private var range = Range.week

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Picker("Range", selection: $range) {
                        Text("D").tag(Range.day)
                        Text("W").tag(Range.week)
                        Text("M").tag(Range.month)
                        Text("Y").tag(Range.year)
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                }
                Section(scope == .models ? "Models" : "Prints") {
                    Text("Benchy")
                }
            }
            .animation(.default, value: scope)
            .navigationTitle("Library")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Picker("Show", selection: $scope) {
                        Text("Models").tag(Scope.models)
                        Text("Prints").tag(Scope.prints)
                    }
                    .pickerStyle(.tabs)
                }
            }
        }
    }
}
```

Symbol segments with labels for VoiceOver, pinned under the title in a `safeAreaBar`:

```swift
import SwiftUI

struct PrinterViewSwitchExample: View {
    enum Pane: Hashable { case status, camera }

    @State private var pane = Pane.status

    var body: some View {
        NavigationStack {
            ScrollView {
                Text(pane == .status ? "Printing, 42 %" : "Camera")
                    .frame(maxWidth: .infinity)
                    .padding()
            }
            .safeAreaBar(edge: .top) {
                Picker("View", selection: $pane) {
                    Image(systemName: "gauge.with.dots.needle.33percent")
                        .accessibilityLabel("Status")
                        .tag(Pane.status)
                    Image(systemName: "web.camera")
                        .accessibilityLabel("Camera")
                        .tag(Pane.camera)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .padding(.horizontal)
            }
            .navigationTitle("Ender 3 Pro")
        }
    }
}
```

UIKit:

```swift
import UIKit

final class LibraryScopeViewController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        let models = UIAction(title: "Models") { _ in print("Models") }
        let prints = UIAction(title: "Prints") { _ in print("Prints") }
        let control = UISegmentedControl(frame: .zero, actions: [models, prints])
        control.selectedSegmentIndex = 0
        control.accessibilityLabel = "Show"
        navigationItem.titleView = control
    }
}
```
