# Text fields

A field that takes typed text: a name, an address, a number, a note or a secret.

**SwiftUI:** `TextField` (one line, or growing with `axis: .vertical`), `SecureField`, and iOS 27's `.textFieldStyle(.bordered)` with `.textInputBorderShape(.capsule)` or `.roundedRectangle`; `.submitLabel`, `.keyboardType`, `.textContentType`, `@FocusState`. **UIKit:** `UITextField` (`borderStyle = .roundedRect`), `UITextView` for long text. **Roles:** `text-primary` (typed text), `text-tertiary` (placeholder, drawn by the system), `tint` (the cursor and selection), `outline` (the bordered style's edge, drawn by the system).

## When to use
- Any value people type: a printer's name and address, an API key, a project name, a note on a print, a temperature.
- **In a form,** a field sits plain in its row, with the label in the placeholder or leading the row (`LabeledContent`). No border: the row is the field.
- **Outside a form** (a sheet's single field, a field beside a button, the field-with-trailing-action pattern), use the iOS 27 bordered style with a capsule shape, so it matches the capsule buttons beside it.
- **Numbers:** a `TextField` with a `format` and `.keyboardType(.decimalPad)`, with an example value as the placeholder; pair it with a stepper for nudging (the number-entry pattern).
- **Secrets** (a Moonraker API key): `SecureField`, stored in the Keychain only. Never show a secret in plain text by default.
- **Long text** (a note on a print): `TextField(…, axis: .vertical)` with a `lineLimit` range, which grows as people type and keeps a placeholder. `TextEditor` has no placeholder; use it only for a full-page editor.
- Search uses `.searchable`, not a text field (convention 8).
- Not for choosing from a known set (use a picker), and not for a value with a fixed format the system can pick (use a date picker or a colour picker).

## How it works
- **Placeholder:** shown in a light grey until there's text. It's an example or a hint ("Ender 3 Pro", "printer.local"), never the only label for something that needs one.
- **Bordered style (iOS 27):** `.textFieldStyle(.bordered)` draws a system border around the field; `.textInputBorderShape(.capsule)` makes it a capsule and `.roundedRectangle` a rounded box. The shape applies to every text input inside the view it's set on, so set it once on a container. It replaces the older `.roundedBorder` style.
- **Clear button:** appears at the trailing end while editing (UIKit `clearButtonMode = .whileEditing`).
- **Keyboard:** `.keyboardType` picks the layout (`.URL`, `.numberPad`, `.decimalPad`, `.asciiCapable` for keys). `.textContentType` lets the system suggest the right thing (`.URL`, `.username`, `.password`, `.oneTimeCode`). Turn off autocorrection and capitalisation for addresses, keys and codes.
- **Return key:** `.submitLabel` names it (`.next`, `.done`, `.go`, `.join`, `.search`), and `.onSubmit` runs when it's pressed. In a multi-field form, Next moves focus to the next field; Done on the last field submits.
- **Focus:** `@FocusState` with `.focused` moves the cursor between fields and dismisses the keyboard (set it to `nil`). A sheet with one field focuses it when it opens.
- **Number pads have no Return key** on iPhone: add a Done button to the keyboard's toolbar (`ToolbarItemGroup(placement: .keyboard)`).
- **Validation:** check as people type, but show errors only after they leave the field or submit; say what's wrong under the field in `destructive` text, and keep the Save check grey until the form is valid (convention 2).
- A disabled field dims its text and can't be focused.
- **iPhone and iPad:** on iPad the number pads show the full keyboard on its numbers page, and many people use a hardware keyboard, so every field must handle Return and Tab (`.onSubmit`), never only a toolbar button. The keyboard toolbar shows above the software keyboard on both.

## How it appears and leaves
- It appears with its row. The keyboard slides up from the bottom when a field is focused and the content scrolls to keep the field visible; it slides down when focus clears.
- Drag the content to dismiss the keyboard: `.scrollDismissesKeyboard(.interactively)`.
- Controls pinned at the bottom (a button stack, a bottom search capsule) ride on top of the keyboard.
- **Haptic:** the keyboard's own feedback only; don't add `sensoryFeedback` to typing.
- **Reduce Motion:** the keyboard still slides; the content scrolls to the field without bouncing.

## Accessibility
- VoiceOver reads the field's label, its value or placeholder, and "text field" (or "secure text field"). A field without a visible label keeps one for VoiceOver (`TextField("Name", text:)` uses its title; or add `.accessibilityLabel`).
- The row is at least 44 points tall and grows with Dynamic Type; vertical fields grow with their text.
- The placeholder isn't the label: it disappears when people type, and its grey isn't meant to carry meaning.
- Errors are text, not just a red border; post an announcement for errors shown on submit.
- Increase Contrast darkens the bordered style's edge; the system draws it.
- Support dictation and the hardware keyboard: never block paste, and let Return submit.

## SwiftUI and UIKit
A printer form: plain fields in rows, focus moving on Next, a secret, and a Done button over the number pad:

```swift
import SwiftUI

struct AddPrinterFormExample: View {
    enum Field: Hashable { case name, address, apiKey, port }

    @State private var name = ""
    @State private var address = ""
    @State private var apiKey = ""
    @State private var port = 7125
    @FocusState private var focus: Field?

    var body: some View {
        Form {
            Section {
                TextField("Name", text: $name, prompt: Text("Ender 3 Pro"))
                    .focused($focus, equals: .name)
                    .submitLabel(.next)
                    .onSubmit { focus = .address }

                TextField("Address", text: $address, prompt: Text("printer.local"))
                    .focused($focus, equals: .address)
                    .keyboardType(.URL)
                    .textContentType(.URL)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .submitLabel(.next)
                    .onSubmit { focus = .apiKey }

                SecureField("API key", text: $apiKey)
                    .focused($focus, equals: .apiKey)
                    .submitLabel(.next)
                    .onSubmit { focus = .port }

                LabeledContent("Port") {
                    TextField("Port", value: $port, format: .number.grouping(.never), prompt: Text("7125"))
                        .focused($focus, equals: .port)
                        .keyboardType(.numberPad)
                        .multilineTextAlignment(.trailing)
                        .onSubmit { focus = nil }
                }
            } footer: {
                Text("The API key stays in this device's Keychain.")
            }
        }
        .scrollDismissesKeyboard(.interactively)
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { focus = nil }
            }
        }
        .onAppear { focus = .name }
    }
}
```

The iOS 27 bordered style with a capsule shape, a field with a trailing action, and a note that grows:

```swift
import SwiftUI

struct BorderedFieldsExample: View {
    @State private var address = ""
    @State private var note = ""

    var body: some View {
        VStack(alignment: .leading) {
            HStack {
                TextField("Printer address", text: $address)
                    .keyboardType(.URL)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                Button {
                } label: {
                    Label("Scan", systemImage: "qrcode.viewfinder")
                        .labelStyle(.iconOnly)
                }
                .buttonStyle(.bordered)
                .buttonBorderShape(.circle)
            }

            TextField("Add a note about this print", text: $note, axis: .vertical)
                .lineLimit(2...6)
        }
        .textFieldStyle(.bordered)
        .textInputBorderShape(.capsule)
        .padding()
    }
}
```

UIKit:

```swift
import UIKit

final class PrinterAddressViewController: UIViewController, UITextFieldDelegate {
    private let addressField = UITextField()

    override func viewDidLoad() {
        super.viewDidLoad()
        addressField.borderStyle = .roundedRect
        addressField.placeholder = "printer.local"
        addressField.accessibilityLabel = "Printer address"
        addressField.keyboardType = .URL
        addressField.textContentType = .URL
        addressField.autocapitalizationType = .none
        addressField.autocorrectionType = .no
        addressField.returnKeyType = .done
        addressField.clearButtonMode = .whileEditing
        addressField.font = .preferredFont(forTextStyle: .body)
        addressField.adjustsFontForContentSizeCategory = true
        addressField.delegate = self
        view.addSubview(addressField)
    }

    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        textField.resignFirstResponder()
        return true
    }
}
```
