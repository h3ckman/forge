# Tips

A short, dismissible hint that teaches one feature at the moment it's useful, inline in the content or in a popover pointing at a control.

**SwiftUI:** TipKit: a type that conforms to `Tip`, shown with an inline `TipView(_:)` or `.popoverTip(_:)` on its control; `Tips.configure()` once at launch; rules (`#Rule`), `Tips.Parameter`, events and `MaxDisplayCount` for when it shows; `tip.invalidate(reason:)` when it's done. **UIKit:** `TipUIView` (inline) and `TipUIPopoverViewController` (popover). **Roles:** the tip's surface is the system's; `tint` (the tip's symbol and its action), `text-primary` (title), `text-secondary` (message).

## When to use
- A feature people would miss and would value: touch and hold a model for its actions, swipe a print to pin it, the plate's measure tool.
- **Convention 18:** inline tips have only an X, or one link row under a divider (a "Learn More" that opens help); popover tips point at the control they describe.
- One tip on screen at a time. Show a tip only when its feature is in reach, after the person has done the basics (a rule or event), and stop once they use the feature (`invalidate(reason: .actionPerformed)`).
- An inline tip has no display count (`MaxDisplayCount`): it's drawn again each time it scrolls back into view, and each time counts, so a count would end it before it's read. It stays until the person closes it or uses its action or feature. A popover tip may have a count. (Our component spec: [`design/components/tips.md`](../../../components/tips.md).)
- Not for instructions needed to finish a task (put them in the UI or a footer), not for promotions, and not for errors.

## How it works
- **Parts:** an optional symbol (in the accent), a bold title, an optional message, an optional action row, and the X. The system lays it out and sizes it.
- **Inline (`TipView`):** sits in the content like a card, pushing the content below it down; in a list it can be a row of its own. Use `arrowEdge` only when it sits right beside the control it describes.
- **Popover (`.popoverTip`):** a popover with an arrow pointing at the control. On iPhone it stays a popover (it doesn't become a sheet). Tapping outside dismisses it for now.
- **Rules and frequency:** `#Rule` with a `Tips.Parameter` or an event count decides eligibility; `options` (`MaxDisplayCount` for popover tips only, `IgnoresDisplayFrequency`) and `Tips.configure([.displayFrequency(...)])` limit how often tips appear across the app. TipKit stores the state on the device and, if you choose, syncs it through iCloud.
- **Testing:** `Tips.showAllTipsForTesting()` and `Tips.resetDatastore()` help in previews and debug builds; never in release.
- **iPhone and iPad:** the same views. On iPad a popover tip has more room and may point from any side.

## How it appears and leaves
- **Inline:** it fades and expands into place, moving the content below on a spring; on dismissal it collapses and the content moves back.
- **Popover:** it grows from the control like any popover and shrinks back into it.
- The tip's symbol may play one effect on appear; don't loop it.
- **Haptic:** none.
- **Reduce Motion:** inline tips fade in place while the content repositions without a spring; popover tips fade.

## Accessibility
- VoiceOver reads the title, the message and the action, and offers the X as "Close". A popover tip moves focus to itself when it appears.
- Write the title as the benefit ("Pin your favourite prints") and the message as the how ("Swipe right on a print"). Don't rely on the arrow or the symbol to say which control is meant.
- Text grows with Dynamic Type; the tip wraps rather than truncating.
- The X and the action meet the 44-point hit target.
- Reduce Transparency and Increase Contrast are handled by the system.

## SwiftUI and UIKit
A tip with a rule, shown inline with an X only, and a popover tip on its control (convention 18):

```swift
import SwiftUI
import TipKit

struct PinPrintsTip: Tip {
    @Parameter static var hasFinishedPrint: Bool = false

    var title: Text { Text("Pin your favourite prints") }
    var message: Text? { Text("Swipe right on a print to keep it at the top.") }
    var image: Image? { Image(systemName: "pin") }

    var rules: [Rule] {
        #Rule(Self.$hasFinishedPrint) { $0 == true }
    }
}

struct MeasureTip: Tip {
    var title: Text { Text("Measure the model") }
    var message: Text? { Text("Tap two points on the plate to see the distance.") }
    var image: Image? { Image(systemName: "ruler") }
}

struct PrintTipsExample: View {
    private let pinTip = PinPrintsTip()
    private let measureTip = MeasureTip()

    var body: some View {
        NavigationStack {
            List {
                TipView(pinTip)
                Text("Dice tower")
                Text("Cable clip")
            }
            .navigationTitle("Prints")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Measure", systemImage: "ruler") {
                        measureTip.invalidate(reason: .actionPerformed)
                    }
                    .popoverTip(measureTip)
                }
            }
            .task {
                try? Tips.configure([.displayFrequency(.daily)])
                PinPrintsTip.hasFinishedPrint = true
            }
        }
    }
}
```

An inline tip with one link row under a divider (convention 18):

```swift
import SwiftUI
import TipKit

struct SupportsTip: Tip {
    var title: Text { Text("Supports for overhangs") }
    var message: Text? { Text("Turn on supports when parts of the model hang out over nothing.") }

    var actions: [Action] {
        Action(id: "learn-more", title: "Learn More")
    }
}

struct SupportsTipExample: View {
    private let tip = SupportsTip()
    @State private var showsHelp = false

    var body: some View {
        TipView(tip) { action in
            if action.id == "learn-more" { showsHelp = true }
        }
        .sheet(isPresented: $showsHelp) {
            Text("About supports")
        }
    }
}
```

UIKit, an inline tip view and a popover tip:

```swift
import UIKit
import TipKit

struct ReorderTip: Tip {
    var title: Text { Text("Reorder the queue") }
    var message: Text? { Text("Touch and hold a print, then drag it.") }
}

final class QueueViewController: UIViewController {
    private let tip = ReorderTip()

    override func viewDidLoad() {
        super.viewDidLoad()
        let tipView = TipUIView(tip)
        view.addSubview(tipView)

        let edit = UIBarButtonItem(systemItem: .edit)
        navigationItem.rightBarButtonItem = edit
    }

    func showPopoverTip() {
        guard let item = navigationItem.rightBarButtonItem else { return }
        let popover = TipUIPopoverViewController(tip, sourceItem: item)
        present(popover, animated: true)
    }
}
```
