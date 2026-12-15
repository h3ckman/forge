# Keyboards

The on-screen keyboard iOS shows for a text field, with the layout, return key and accessory bar the field asks for.

**SwiftUI:** `.keyboardType(_:)`, `.submitLabel(_:)` with `.onSubmit`, `@FocusState`, `ToolbarItemGroup(placement: .keyboard)`, `.scrollDismissesKeyboard(_:)`, `.textContentType(_:)`. **UIKit:** `UITextInputTraits` (`keyboardType`, `returnKeyType`, `textContentType`), `inputAccessoryView`, `UIKeyboardLayoutGuide`. **Roles:** `tint` (the caret, selection and the Done button in the bar), `text-primary` (typed text); the keyboard's own colours are the system's.

## When to use
- Every text field asks for the keyboard that fits what's typed: numbers get a number or decimal pad, a printer address gets `.URL`, a name gets the default keyboard with words capitalized. Never make someone switch layouts to type a value.
- Set the return key to say what happens: `.next` moves to the next field, `.done` ends editing, `.search` searches, `.go` connects. The last field of a form uses `.done`.
- Use the keyboard bar (`ToolbarItemGroup(placement: .keyboard)`) for what the keyboard itself lacks: Done on a number pad (which has no return key), Previous and Next between fields, and a **unit switch** (mm or in, °C or °F) for the value being typed.
- Keep the bar short: a unit switch, a flexible space and Done. Not for actions unrelated to the field.
- Search fields focused in a tab or a sheet move above the keyboard with a close circle (convention 8). The system does this for `.searchable`.
- Every action in the bar is also reachable without it (a hardware keyboard can hide the bar): Return ends editing, and the unit also shows in the row.

## How it works
- The keyboard slides up from the bottom and the safe area shrinks with it, so SwiftUI scrolls the focused field into view. Forms and lists do this for you; a custom layout should stay inside the safe area rather than ignoring the keyboard.
- **Layouts:** `.default`, `.numberPad` (digits only), `.decimalPad` (digits and the locale's decimal separator), `.numbersAndPunctuation` (for signed values such as a Z offset), `.URL`, `.emailAddress`, `.asciiCapable`. On iPad, number pads show the full keyboard on its numbers layer.
- **Return key:** `.submitLabel` changes the label; `.onSubmit` runs when it's pressed. Number and decimal pads have no return key, which is why they need Done in the bar.
- **The bar** sits on top of the keyboard and moves with it. Items laid out with `Spacer()` spread across it. Its buttons are drawn by the system.
- **Dismissing:** Done, Return on the last field, a tap outside (for custom layouts), or scrolling with `.scrollDismissesKeyboard(.interactively)`, where the keyboard follows the finger down.
- **Autofill and suggestions:** `.textContentType` lets iOS offer passwords, one-time codes, addresses and URLs above the keyboard. Turn autocorrection off for values like hostnames and G-code (`.autocorrectionDisabled()`, `.textInputAutocapitalization(.never)`).
- **iPhone and iPad:** on iPad the keyboard can float as a small panel or split; the bar's items then show in the shortcuts row. With a hardware keyboard, the on-screen keyboard is replaced by a small bar, or nothing, so never rely on the bar alone.
- **iOS 26 and 27:** the keyboard is drawn in Liquid Glass, so content shows through it faintly. Nothing to do: don't put a background behind it.

## How it appears and leaves
- The keyboard slides up from the bottom edge on the system's keyboard curve as the field gains focus, and slides back down as focus leaves. Content above it moves with the same timing; don't animate it separately.
- Moving focus between fields keeps the keyboard up and swaps its layout in place.
- Interactive dismissal tracks the finger and settles up or down on release.
- **Haptic:** keys play the system's keyboard feedback if the reader turned it on in Settings. Don't add any.
- **Reduce Motion:** the keyboard still slides; it's a short, direct movement already.

## Accessibility
- VoiceOver reads each key and the field's label and value. Every field needs a visible label or prompt, and a unit the reader can hear ("Nozzle temperature, 215, degrees Celsius").
- The unit switch in the bar is a segmented picker with an accessibility label ("Unit"), so VoiceOver reads its options.
- Dynamic Type grows the field's text; the keyboard itself has its own sizes.
- Full Keyboard Access and hardware keyboards move focus with Tab; make sure `@FocusState` order matches the visual order.
- Contrast: the bar's buttons are system buttons and meet contrast in every scheme.

## SwiftUI and UIKit
A number field with a unit switch and Done in the keyboard bar:

```swift
import SwiftUI

struct NozzleOffsetFieldExample: View {
    enum Unit: String, CaseIterable, Identifiable {
        case millimeters = "mm"
        case inches = "in"
        var id: Self { self }
    }

    @State private var offset = 0.0
    @State private var unit = Unit.millimeters
    @FocusState private var isEditing: Bool

    var body: some View {
        Form {
            LabeledContent("Z offset") {
                TextField("0.00", value: $offset, format: .number.precision(.fractionLength(2)))
                    .keyboardType(.numbersAndPunctuation)
                    .multilineTextAlignment(.trailing)
                    .focused($isEditing)
                Text(unit.rawValue)
                    .foregroundStyle(.secondary)
            }
        }
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Picker("Unit", selection: $unit) {
                    ForEach(Unit.allCases) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)
                .fixedSize()
                Spacer()
                Button("Done") { isEditing = false }
            }
        }
    }
}
```

Fields that move focus with the return key, and a hostname field with no autocorrection:

```swift
import SwiftUI

struct PrinterAddressFormExample: View {
    enum Field { case name, address, port }

    @State private var name = ""
    @State private var address = ""
    @State private var port = "7125"
    @FocusState private var focus: Field?

    var body: some View {
        Form {
            TextField("Name", text: $name)
                .textInputAutocapitalization(.words)
                .submitLabel(.next)
                .focused($focus, equals: .name)
            TextField("Address", text: $address, prompt: Text("ender.local"))
                .keyboardType(.URL)
                .textContentType(.URL)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.next)
                .focused($focus, equals: .address)
            TextField("Port", text: $port)
                .keyboardType(.numberPad)
                .focused($focus, equals: .port)
        }
        .scrollDismissesKeyboard(.interactively)
        .onSubmit {
            switch focus {
            case .name: focus = .address
            case .address: focus = .port
            default: focus = nil
            }
        }
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { focus = nil }
            }
        }
    }
}
```

UIKit: a decimal field with an accessory bar holding a unit switch and Done:

```swift
import UIKit

final class TemperatureFieldViewController: UIViewController, UITextFieldDelegate {
    private let field = UITextField()
    private let unitControl = UISegmentedControl(items: ["°C", "°F"])

    override func viewDidLoad() {
        super.viewDidLoad()
        field.placeholder = "215"
        field.keyboardType = .decimalPad
        field.accessibilityLabel = "Nozzle temperature"
        field.translatesAutoresizingMaskIntoConstraints = false

        unitControl.selectedSegmentIndex = 0
        unitControl.accessibilityLabel = "Unit"

        let bar = UIToolbar()
        bar.items = [
            UIBarButtonItem(customView: unitControl),
            .flexibleSpace(),
            UIBarButtonItem(systemItem: .done, primaryAction: UIAction { [weak self] _ in
                self?.field.resignFirstResponder()
            }),
        ]
        bar.sizeToFit()
        field.inputAccessoryView = bar

        view.addSubview(field)
        NSLayoutConstraint.activate([
            field.leadingAnchor.constraint(equalTo: view.layoutMarginsGuide.leadingAnchor),
            field.trailingAnchor.constraint(equalTo: view.layoutMarginsGuide.trailingAnchor),
            field.bottomAnchor.constraint(lessThanOrEqualTo: view.keyboardLayoutGuide.topAnchor),
            field.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
        ])
    }
}
```
