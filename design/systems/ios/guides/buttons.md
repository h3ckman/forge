# Buttons

A control that does one thing when tapped: saves, starts, opens or closes.

**SwiftUI:** `Button` with a `buttonStyle` (`.glassProminent`, `.glass`, `.glass(.clear)`, `.borderedProminent`, `.bordered`, `.borderless`, `.plain`), a `role`, `controlSize`, `buttonSizing` and `buttonBorderShape`. **UIKit:** `UIButton` with a `UIButton.Configuration` (`.prominentGlass()`, `.glass()`, `.clearGlass()`, `.filled()`, `.tinted()`, `.gray()`, `.plain()`). **Roles:** `tint` (filled and tinted buttons), `on-tint` (the label on a filled button), `tint-text` (text-only buttons), `text-primary` (labels on grey glass), `destructive` (destructive actions only).

## When to use
- An action that happens now. For a setting that stays on or off, use a toggle; for choosing among options, use a picker or a menu.
- **Three weights (convention 3):** one filled button (`.glassProminent` or `.borderedProminent`) for the screen's main action; a tinted button (`.bordered`) for an empty state's action; grey glass (`.glass`) for equal or secondary choices. A text-only "Not Now" (`.borderless`) sits under a filled button. Never two filled buttons side by side.
- **Button stack (convention 4):** in a sheet or an intro, buttons run full width, the primary above the secondary, pinned at the bottom with the content fading under them. Side by side only in alerts and small cards.
- **Save check (convention 2):** a task sheet's confirm button (`role: .confirm`, a check) stays grey until the form is valid and changed, then fills with the accent. Next, Begin and Send follow the same rule. Close is `role: .close`, an X (convention 1).
- Red only for destructive actions (convention 7): `role: .destructive`. A destructive row sits alone in its own section.
- Glass styles belong on the control layer: toolbars, floating controls over a canvas, the bottom stack (convention 14). Buttons inside a solid card use `.bordered` or `.borderless`.
- Not for navigation inside a list: a row that pushes a page is a `NavigationLink`.

## How it works
- **Styles:**
  - `.glassProminent`: Liquid Glass filled with the accent; the label is `on-tint`. The one main action.
  - `.glass`: grey Liquid Glass that takes on the colour of what's beneath; the label is `text-primary`. Secondary and equal choices, toolbar items, floating circles.
  - `.glass(.clear)`: a more transparent glass for controls over photos, renders and the webcam, where the content should show through. Use it only over rich content; over plain backgrounds it loses contrast.
  - `.borderedProminent`: a solid accent fill. For a main action inside content, where glass would sit on a card.
  - `.bordered`: a tinted fill with accent text. Empty-state actions and small trailing row actions (Download, Connect).
  - `.borderless`: accent text, no fill. Text buttons and "Not Now".
  - `.plain`: no styling at all; the label draws as you write it. For tappable custom content (a card, a swatch), never for a text button.
  - In a `List` row, a button with the default style draws as accent text across the row (an action row).
- **Roles:**
  - `.destructive` turns the label red and puts the action last in menus and action sheets.
  - `.cancel` marks the button that backs out; alerts and confirmation dialogs place it for you.
  - `.close` (iOS 26) draws an X and `.confirm` (iOS 26) a check when the button has no label of its own. In a toolbar they take the sheet's standard places and styles: close a grey glass circle, confirm a filled accent circle.
- **Sizes:** `controlSize(.mini)` to `.extraLarge`. `.large` for a bottom stack, `.small` for trailing row actions; the rest stay `.regular`. The label's text style grows with Dynamic Type at every size.
- **Width:** `buttonSizing(.flexible)` (iOS 26) lets a button fill the space its container offers, so a stack of buttons runs full width without a hand-set frame. `.fitted` hugs the label; `.automatic` lets the context decide.
- **Shape:** `buttonBorderShape(.capsule)`, `.circle` (icon-only), `.roundedRectangle` or `.automatic`. iOS 26 makes most buttons capsules already; set the shape only to make an icon button a circle or to match a field beside it.
- **States:** a pressed button dims or, on glass, bulges and brightens under the finger; a disabled button is greyed and ignores taps but stays in place.
- **iPhone and iPad:** the same styles. On iPad, a bottom stack in a wide sheet stays at a readable width; on a pointer, glass buttons lift and highlight on hover.

## How it appears and leaves
- A button appears with its screen. Toolbar buttons that come and go (Select mode, a Save check) morph in and out of the neighbouring glass: grouped glass shapes merge and split as items change.
- **Press:** glass buttons flex and glow from the touch point, then settle back on a spring. Solid styles dim.
- **Symbol changes:** a button whose icon changes state (play to pause) uses a symbol content transition, so the glyph morphs rather than swapping.
- **Haptic:** none for an ordinary tap. Add `sensoryFeedback(.success, trigger:)` only for an outcome worth feeling (a printer connected), never on every press.
- **Reduce Motion:** the glass flex and morphs become cross-fades; the button still responds visibly to a press.

## Accessibility
- VoiceOver reads the label and "button". An icon-only button needs a text label: use `Label("Close", systemImage: "xmark")` with `.labelStyle(.iconOnly)`, or the role's own label, which VoiceOver reads.
- **Hit targets:** at least 44 by 44 points. A small icon needs a frame of at least 44 points; `.contentShape` only makes the whole frame tappable (transparent parts included), it doesn't make the frame bigger.
- Dynamic Type: button labels grow; let a bottom stack's buttons grow taller and wrap rather than truncate. At the largest sizes, side-by-side buttons stack.
- Contrast: `on-tint` on `tint` must meet 4.5:1 in both appearances. Check `.glass(.clear)` over the actual content (renders, the webcam).
- Reduce Transparency turns glass into a solid fill; Increase Contrast adds a border. The system does both; designs don't redraw them.
- Don't rely on red alone for destructive: the label says what it removes ("Remove Printer").

## SwiftUI and UIKit
A bottom stack with one main action and a text "Not Now":

```swift
import SwiftUI

struct NotifyPrimerExample: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            Text("Thingforge can tell you when a print finishes, fails or needs you.")
                .font(.title3)
                .padding()
        }
        .safeAreaBar(edge: .bottom) {
            VStack {
                Button("Turn On Notifications") {
                    dismiss()
                }
                .buttonStyle(.glassProminent)

                Button("Not Now") {
                    dismiss()
                }
                .buttonStyle(.borderless)
            }
            .controlSize(.large)
            .buttonSizing(.flexible)
            .padding()
        }
    }
}
```

A task sheet's toolbar: close, and a confirm check that stays grey until the form is valid and changed:

```swift
import SwiftUI

struct RenamePrinterSheetExample: View {
    @Environment(\.dismiss) private var dismiss
    let originalName: String
    @State private var name: String

    init(originalName: String) {
        self.originalName = originalName
        _name = State(initialValue: originalName)
    }

    private var canSave: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty && name != originalName
    }

    var body: some View {
        NavigationStack {
            Form {
                TextField("Name", text: $name)
            }
            .navigationTitle("Rename Printer")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(role: .confirm) {
                        dismiss()
                    }
                    .disabled(!canSave)
                }
            }
        }
    }
}
```

The other weights: a tinted empty-state action, a small trailing row action, a destructive row, and a floating icon circle over a canvas with a 44-point target:

```swift
import SwiftUI

struct ButtonWeightsExample: View {
    @State private var showsRemoveConfirmation = false

    var body: some View {
        List {
            Section {
                VStack {
                    Text("No printers yet")
                        .font(.headline)
                    Button("Connect a Printer") { }
                        .buttonStyle(.bordered)
                }
                .frame(maxWidth: .infinity)
            }

            Section {
                HStack {
                    Text("Benchy.3mf")
                    Spacer()
                    Button("Download") { }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                }
            }

            Section {
                Button("Remove Printer", role: .destructive) {
                    showsRemoveConfirmation = true
                }
            }
        }
        .overlay(alignment: .bottomTrailing) {
            Button {
            } label: {
                Label("Reset View", systemImage: "arrow.counterclockwise")
                    .labelStyle(.iconOnly)
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(.circle)
            }
            .buttonStyle(.glass(.clear))
            .buttonBorderShape(.circle)
            .padding()
        }
        .confirmationDialog("Remove this printer?", isPresented: $showsRemoveConfirmation) {
            Button("Remove Printer", role: .destructive) { }
            Button("Cancel", role: .cancel) { }
        }
    }
}
```

UIKit:

```swift
import UIKit

final class PrimerButtonsViewController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()

        var primary = UIButton.Configuration.prominentGlass()
        primary.title = "Turn On Notifications"
        let turnOn = UIButton(configuration: primary, primaryAction: UIAction { _ in
            print("Turn on")
        })

        var secondary = UIButton.Configuration.plain()
        secondary.title = "Not Now"
        let notNow = UIButton(configuration: secondary, primaryAction: UIAction { [weak self] _ in
            self?.dismiss(animated: true)
        })

        var remove = UIButton.Configuration.plain()
        remove.title = "Remove Printer"
        remove.baseForegroundColor = .systemRed
        let removeButton = UIButton(configuration: remove, primaryAction: UIAction { _ in
            print("Remove")
        })

        let stack = UIStackView(arrangedSubviews: [turnOn, notNow, removeButton])
        stack.axis = .vertical
        stack.alignment = .fill
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: view.layoutMarginsGuide.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: view.layoutMarginsGuide.trailingAnchor),
            stack.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor),
        ])
    }
}
```
