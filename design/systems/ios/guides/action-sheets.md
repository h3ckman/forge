# Action sheets

A short set of choices about an action the person just started, growing from the control they tapped.

**SwiftUI:** `.confirmationDialog(_:isPresented:titleVisibility:actions:message:)`, attached to the control that opens it. **UIKit:** `UIAlertController(title:message:preferredStyle: .actionSheet)`, with `popoverPresentationController?.sourceItem` set to the control. **Roles:** the surface is the system's glass; `tint` (ordinary choices), `destructive` (the destructive choice), `text-secondary` (title and message).

## When to use
- Confirming a destructive action started from a button or a row: Delete Print, Remove Printer, Discard Changes.
- Offering two to four ways to do the action just tapped: "Save as New Version" or "Replace".
- **Destructive last, in red (convention 6).** Cancel is the system's and is always there.
- Not for choosing a value or setting (use a menu or a picker), not for many options (use a menu, or a sheet with a list), and not for messages (use an [alert](alerts.md)). If the action is easy to undo, skip the confirmation and offer Undo instead.

## How it works
- **Parts:** an optional title and message (hidden by default; show them with `titleVisibility: .visible` when the consequence needs saying), the action buttons, and Cancel.
- **Anchoring:** in iOS 26 and later the dialog appears as a small glass panel anchored to the view the modifier is attached to, on iPhone as well as iPad. Attach `.confirmationDialog` to the button itself, not to the page, so it grows from the right place.
- **Cancel:** a `Button` with `role: .cancel` replaces the system's Cancel. Where the panel is a popover, Cancel is implied by tapping outside, and the system may hide the button.
- **Destructive:** `role: .destructive` makes the button red. Place it last in the actions; the system may reorder by role.
- **`presenting:`** passes the item the dialog is about (the print to delete) into the actions and message.
- **iPhone and iPad:** the same API. With no room to anchor (an action from a keyboard shortcut), it appears as a sheet at the bottom on iPhone and centred on iPad.

## How it appears and leaves
- **Appearing:** the panel grows out of its source control on a spring, morphing from the button's glass, and the page dims lightly.
- **Leaving:** it shrinks back into the source; a chosen action highlights first.
- **Haptic:** none from the dialog. A completed destructive action can play `.sensoryFeedback(.impact, trigger:)` once, if anything.
- **Reduce Motion:** the panel fades in and out at its place, without growing.

## Accessibility
- VoiceOver moves focus to the dialog, reads the title and message if visible, then each action; the escape gesture cancels.
- Labels are verbs with their object ("Delete Print"), so they make sense alone.
- Colour isn't the only cue for the destructive action: its label says what it destroys.
- Text grows with Dynamic Type; the panel scrolls if it must. Buttons meet the 44-point hit target.
- Reduce Transparency makes the panel solid; Increase Contrast adds borders. Both are automatic.

## SwiftUI and UIKit
A confirmation anchored to its button, destructive last:

```swift
import SwiftUI

struct PrintRow: Identifiable {
    let id = UUID()
    var name: String
}

struct DeletePrintDialogExample: View {
    @State private var confirming: PrintRow?
    @State private var isPresented = false
    private let record = PrintRow(name: "Dice tower")

    var body: some View {
        Button("Delete Print", systemImage: "trash", role: .destructive) {
            confirming = record
            isPresented = true
        }
        .confirmationDialog(
            "Delete this print?",
            isPresented: $isPresented,
            titleVisibility: .visible,
            presenting: confirming
        ) { item in
            Button("Save G-code First") {}
            Button("Delete \(item.name)", role: .destructive) {}
        } message: { _ in
            Text("Its photos and notes are deleted too.")
        }
    }
}
```

UIKit, anchored to a bar button:

```swift
import UIKit

final class PrintDetailViewController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        navigationItem.rightBarButtonItem = UIBarButtonItem(
            systemItem: .trash,
            primaryAction: UIAction { [weak self] action in
                self?.confirmDelete(from: action.sender as? UIBarButtonItem)
            }
        )
    }

    private func confirmDelete(from item: UIBarButtonItem?) {
        let sheet = UIAlertController(
            title: "Delete this print?",
            message: "Its photos and notes are deleted too.",
            preferredStyle: .actionSheet
        )
        sheet.addAction(UIAlertAction(title: "Delete Print", style: .destructive) { _ in })
        sheet.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        sheet.popoverPresentationController?.sourceItem = item
        present(sheet, animated: true)
    }
}
```
