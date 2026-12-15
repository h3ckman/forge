# Popovers

A small floating panel that points at the control that opened it, for a few related controls or a bit of information.

**SwiftUI:** `.popover(isPresented:attachmentAnchor:arrowEdge:content:)` or `.popover(item:)`, with `.presentationCompactAdaptation(_:)` to choose what happens on iPhone. **UIKit:** `modalPresentationStyle = .popover` with `popoverPresentationController?.sourceItem`, and `UIPopoverPresentationControllerDelegate`'s `adaptivePresentationStyle(for:traitCollection:)`. **Roles:** the popover's glass is the system's; `text-primary`, `text-secondary`, `tint` and `toggle-on` for its content.

## When to use
- **iPad quick settings:** a handful of controls for the thing a toolbar button stands for: the printer's light, fan and camera from a Printer button; view options for the plate. Changes apply at once, so the popover has no Save.
- Short information tied to a control: a value's explanation, a legend.
- On iPhone, a popover normally becomes a sheet. Keep it a popover (`.presentationCompactAdaptation(.popover)`) only when the content is a few lines or controls; anything that scrolls or holds a form should be a sheet.
- Not for a list of commands (use a [menu](menus.md)), a confirmation (use an [action sheet](action-sheets.md)), or a task with steps (use a [sheet](sheets.md)). Never stack a popover on a popover.
- **Tips** that point at a control are popover tips ([tips](tips.md), convention 18).

## How it works
- **Parts:** the panel, its arrow pointing at the source, and your content. The system sizes the panel to the content's ideal size, within the window.
- **Anchor and arrow:** attach the modifier to the control; `attachmentAnchor` picks a point or rectangle of it, and `arrowEdge` says which edge of the popover the arrow sits on (the system may choose another edge if there's no room).
- **Closing:** a tap outside closes it, and so does the escape gesture. A popover with a toolbar inside (`NavigationStack`) can have a Done, but quick settings don't need one.
- **iPhone and iPad:** on iPad and in regular-width windows it's a popover. In compact width it adapts to a sheet unless `.presentationCompactAdaptation(.popover)` keeps it a popover; `.presentationCompactAdaptation(horizontal:vertical:)` sets each size class separately.
- **Content:** controls and text, laid out by SwiftUI. Don't give popover content its own background or glass; the panel has its glass.

## How it appears and leaves
- **Appearing:** in iOS 26 and later the popover grows out of its source control, the control's glass morphing into the panel on a spring. The page doesn't dim.
- **Leaving:** it shrinks back into the source.
- **Adapted to a sheet on iPhone:** it rises like a sheet, or grows from the source when you pair it with the zoom transition.
- **Haptic:** none from the popover; its controls play their own (a toggle's tick).
- **Reduce Motion:** it fades in and out at its place.

## Accessibility
- VoiceOver moves focus into the popover and back to the source on close; the escape gesture closes it.
- Content grows with Dynamic Type. If it no longer fits, the system lets it scroll; design for that, or use a sheet.
- Controls inside follow their own guides (toggles explained, 44-point targets).
- Reduce Transparency makes the panel solid; Increase Contrast adds a border.

## SwiftUI and UIKit
iPad quick settings from a toolbar button, kept as a popover on iPhone because the content is small:

```swift
import SwiftUI

struct PrinterQuickSettingsExample: View {
    @State private var showsQuickSettings = false
    @State private var lightOn = true
    @State private var fanOn = false

    var body: some View {
        NavigationStack {
            Text("Printer")
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Quick Settings", systemImage: "slider.horizontal.3") {
                            showsQuickSettings = true
                        }
                        .popover(isPresented: $showsQuickSettings, arrowEdge: .top) {
                            VStack(alignment: .leading) {
                                Toggle("Light", systemImage: "lightbulb", isOn: $lightOn)
                                Toggle("Part fan", systemImage: "fan", isOn: $fanOn)
                            }
                            .padding()
                            .presentationCompactAdaptation(.popover)
                        }
                    }
                }
        }
    }
}
```

UIKit, a popover from a bar button that stays a popover in compact width:

```swift
import UIKit

final class PrinterToolbarViewController: UIViewController, UIPopoverPresentationControllerDelegate {
    override func viewDidLoad() {
        super.viewDidLoad()
        navigationItem.rightBarButtonItem = UIBarButtonItem(
            image: UIImage(systemName: "slider.horizontal.3"),
            primaryAction: UIAction { [weak self] action in
                self?.showQuickSettings(from: action.sender as? UIBarButtonItem)
            }
        )
    }

    private func showQuickSettings(from item: UIBarButtonItem?) {
        let content = UIViewController()
        content.modalPresentationStyle = .popover
        content.popoverPresentationController?.sourceItem = item
        content.popoverPresentationController?.delegate = self
        present(content, animated: true)
    }

    func adaptivePresentationStyle(for controller: UIPresentationController,
                                   traitCollection: UITraitCollection) -> UIModalPresentationStyle {
        .none
    }
}
```
