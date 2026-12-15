# Alerts

A small modal box in the middle of the screen that tells the person something important and waits for an answer.

**SwiftUI:** `.alert(_:isPresented:actions:message:)`, `.alert(_:isPresented:presenting:actions:message:)`, and `.alert(error:actions:message:)` (iOS 27, for an `Error` in a binding). **UIKit:** `UIAlertController(title:message:preferredStyle: .alert)` with `UIAlertAction`s and `addTextField`. **Roles:** the alert's surface is the system's; `tint` (ordinary and default buttons), `destructive` (a destructive button), `text-primary` (title), `text-secondary` (message).

## When to use
- Something went wrong that the person must know about now and can act on: the printer didn't accept the file, the slice failed, iCloud is full.
- Confirming a destructive action that was not started from a specific control, or that can't be undone and needs the reason spelled out ("Delete this project? Its prints and captures are deleted too.").
- Asking for one short piece of text in place (rename, a printer's address) when a sheet would be too much.
- Not for information that isn't urgent (use an inline message or a banner), not for choices tied to a button (use an action sheet, which grows from its source; see [action sheets](action-sheets.md)), and not for success ("Saved!"). Too many alerts teach people to dismiss them unread.
- Destructive buttons are red, and the safe choice is Cancel (convention 6 for the colour; the system places Cancel).
- Buttons sit side by side only in alerts and small cards (convention 4); with more than two, the system stacks them.

## How it works
- **Parts:** a title (bold, short), an optional message (one or two sentences: what happened and what to do), optional text fields, and one to three buttons.
- **Buttons:** a `Button` with `role: .cancel` is the safe choice, and the system places it; `role: .destructive` turns a button red. `.keyboardShortcut(.defaultAction)` marks the default, shown with more weight. Every button dismisses the alert after its action runs. With no buttons, the system adds OK.
- **Text fields:** put `TextField` or `SecureField` in the actions; the alert grows to hold them and shows the keyboard.
- **Errors (iOS 27):** `.alert(error: $error)` shows the alert whenever the binding holds an error and clears it on dismissal. The title comes from the error's `localizedDescription` (`errorDescription` for a `LocalizedError`); the message closure can show the recovery suggestion.
- **iPhone and iPad:** the same centred alert. In iOS 26 and later the alert is Liquid Glass, its text leads (left-aligned in left-to-right languages), and its buttons are capsules.
- The system draws all of it. Designs never redraw an alert or put custom views inside one: only text, text fields and buttons are allowed.

## How it appears and leaves
- **Appearing:** the alert fades in and settles from a slightly larger scale on a quick spring, and the page behind dims.
- **Leaving:** it fades out as the dim lifts; the chosen button highlights first.
- **Haptic:** the system plays a warning haptic for some alerts it presents itself. For your own, add `.sensoryFeedback(.error, trigger:)` only for a failure the person didn't cause by a tap.
- **Reduce Motion:** a plain fade without the scale.

## Accessibility
- VoiceOver moves focus to the alert, reads the title and message, then the buttons. The escape gesture triggers Cancel.
- Write button labels as verbs that say what happens ("Delete", "Try Again"), not "Yes" and "No", so they make sense on their own.
- The text grows with Dynamic Type; at accessibility sizes the buttons stack and the alert scrolls.
- Buttons meet the 44-point hit target.
- Reduce Transparency makes the alert solid; Increase Contrast strengthens the separators and the dim. Both are automatic.

## SwiftUI and UIKit
A destructive confirmation with a message, and an alert with a text field:

```swift
import SwiftUI

struct ProjectAlertsExample: View {
    @State private var confirmsDelete = false
    @State private var renames = false
    @State private var name = "Dice tower"

    var body: some View {
        VStack {
            Button("Delete Project", role: .destructive) { confirmsDelete = true }
            Button("Rename") { renames = true }
        }
        .alert("Delete this project?", isPresented: $confirmsDelete) {
            Button("Delete", role: .destructive) {}
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Its prints and captures are deleted too. This can't be undone.")
        }
        .alert("Rename Project", isPresented: $renames) {
            TextField("Name", text: $name)
            Button("Rename") {}
                .keyboardShortcut(.defaultAction)
            Button("Cancel", role: .cancel) {}
        }
    }
}
```

An alert driven by an error (iOS 27):

```swift
import SwiftUI

struct UploadFailure: LocalizedError {
    var errorDescription: String? { "The printer didn't accept the file" }
    var recoverySuggestion: String? { "Check that the printer is on and connected, then try again." }
}

struct UploadErrorAlertExample: View {
    @State private var error: UploadFailure?

    var body: some View {
        Button("Send to Printer") { error = UploadFailure() }
            .alert(error: $error) { _ in
                Button("Try Again") {}
                Button("Cancel", role: .cancel) {}
            } message: { failure in
                Text(failure.recoverySuggestion ?? "")
            }
    }
}
```

UIKit:

```swift
import UIKit

final class RenameAlertViewController: UIViewController {
    func askForName() {
        let alert = UIAlertController(
            title: "Rename Project",
            message: nil,
            preferredStyle: .alert
        )
        alert.addTextField { field in
            field.placeholder = "Name"
            field.text = "Dice tower"
        }
        let rename = UIAlertAction(title: "Rename", style: .default) { [weak alert] _ in
            print("New name:", alert?.textFields?.first?.text ?? "")
        }
        alert.addAction(rename)
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.preferredAction = rename
        present(alert, animated: true)
    }
}
```
