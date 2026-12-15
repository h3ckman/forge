# Colour pickers

A colour well that opens the system's colour picker, for choosing any colour.

**SwiftUI:** `ColorPicker` (with `supportsOpacity`). **UIKit:** `UIColorWell` in a row, `UIColorPickerViewController` presented on its own (iOS 26 adds `supportsEyedropper` and `maximumLinearExposure`). **Roles:** `text-primary` (the label), `outline` (the ring around a swatch, so light colours show on light backgrounds). The colours people pick are data colours, never the accent (convention 7).

## When to use
- **A filament's colour:** so a spool, a model preview and a print in the history show the real colour. Usually picked from a few common swatches, with the colour picker for anything else (the identity editor pattern).
- **A printer's or collection's identity colour,** from the same swatch-plus-picker pattern.
- Offer swatches first when a few colours cover most cases; put the colour well last in the swatch row ("Other…").
- Opacity off for filament (`supportsOpacity: false`): a spool isn't see-through in the UI, even if the plastic is.
- Not for themes or the accent: Thingforge has one accent (convention 7), and people don't pick UI colours.
- Not for choosing between a few named colours with meaning (a status): use a picker with names.

## How it works
- **Colour well:** a small circle showing the current colour inside a ring of hues. In a `Form` row, the label leads and the well trails.
- Tapping the well opens the system colour picker: a grid of colours, a spectrum, and sliders (RGB, hex), with the eyedropper and a row of saved colours. The system draws and runs all of it.
- **Eyedropper:** picks a colour from anywhere on screen, such as a photo of the spool. `supportsEyedropper` (UIKit, iOS 26) can turn it off where it makes no sense.
- **Swatches:** our own row or grid of circles (`LazyVGrid` of buttons), each the colour with an `outline` ring; the selected one gets a second, wider ring. Swatches are content, drawn by us; the colour well and the picker are the system's.
- **iPhone and iPad:** on iPhone the picker opens as a sheet with detents; on iPad, as a popover from the well.

## How it appears and leaves
- **Picker:** on iPhone it rises as a sheet at a medium detent and can be pulled to large; on iPad it grows from the well as a popover. It closes with its X, by swiping down, or by tapping outside on iPad.
- The colour well and any preview update live as the colour changes, without waiting for the picker to close.
- **Swatches:** the selection ring moves to the tapped swatch with a short spring.
- **Haptic:** the system's own in the picker. Add a selection haptic to custom swatches (`sensoryFeedback(.selection, trigger:)`), as the system does for its own controls.
- **Reduce Motion:** the sheet fades instead of sliding; the ring moves without a spring.

## Accessibility
- VoiceOver reads the colour well's label and the colour's name ("Filament colour, dark red"). Name each swatch for VoiceOver by the filament's or colour's name, and mark the selected one with the selected trait.
- Every swatch is a 44-point target, even when drawn smaller.
- Colour is never the only information: the filament's name sits beside its swatch everywhere it appears.
- Swatches carry an `outline` ring so white filament shows on a white background and black on black; Increase Contrast makes the ring stronger.
- Reduce Transparency makes the picker's sheet solid; the system does it.

## SwiftUI and UIKit
A filament's colour: common swatches, then the system picker for anything else:

```swift
import SwiftUI

struct FilamentColourExample: View {
    struct Swatch: Identifiable {
        let name: String
        let color: Color
        var id: String { name }
    }

    let swatches = [
        Swatch(name: "Black", color: .black),
        Swatch(name: "White", color: .white),
        Swatch(name: "Grey", color: .gray),
        Swatch(name: "Red", color: .red),
        Swatch(name: "Orange", color: .orange),
        Swatch(name: "Blue", color: .blue),
    ]

    @State private var colour = Color.black
    @State private var selectedName: String? = "Black"

    var body: some View {
        Form {
            Section {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 44))]) {
                    ForEach(swatches) { swatch in
                        Button {
                            colour = swatch.color
                            selectedName = swatch.name
                        } label: {
                            Circle()
                                .fill(swatch.color)
                                .overlay(Circle().strokeBorder(.separator))
                                .padding(4)
                                .overlay {
                                    if selectedName == swatch.name {
                                        Circle().strokeBorder(.primary, lineWidth: 2)
                                    }
                                }
                                .frame(minWidth: 44, minHeight: 44)
                                .contentShape(.circle)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(swatch.name)
                        .accessibilityAddTraits(selectedName == swatch.name ? .isSelected : [])
                    }
                }
                .sensoryFeedback(.selection, trigger: selectedName)

                ColorPicker("Other colour", selection: $colour, supportsOpacity: false)
                    .onChange(of: colour) {
                        if !swatches.contains(where: { $0.color == colour }) {
                            selectedName = nil
                        }
                    }
            } header: {
                Text("Filament colour")
            } footer: {
                Text("Used for the spool, the model preview and this print's history.")
            }
        }
    }
}
```

UIKit, a colour well in a row and the picker presented on its own:

```swift
import UIKit

final class FilamentColourViewController: UIViewController, UIColorPickerViewControllerDelegate {
    private let well = UIColorWell()

    override func viewDidLoad() {
        super.viewDidLoad()
        well.title = "Filament colour"
        well.supportsAlpha = false
        well.selectedColor = .black
        well.accessibilityLabel = "Filament colour"
        well.addAction(UIAction { [weak self] _ in
            guard let self else { return }
            print("Colour:", String(describing: self.well.selectedColor))
        }, for: .valueChanged)
        view.addSubview(well)
    }

    func presentPicker() {
        let picker = UIColorPickerViewController()
        picker.title = "Filament colour"
        picker.supportsAlpha = false
        picker.supportsEyedropper = true
        picker.selectedColor = well.selectedColor ?? .black
        picker.delegate = self
        present(picker, animated: true)
    }

    func colorPickerViewController(_ viewController: UIColorPickerViewController, didSelect color: UIColor, continuously: Bool) {
        well.selectedColor = color
    }
}
```
