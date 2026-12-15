# Steppers

A pair of − and + buttons that change a number by a fixed step.

**SwiftUI:** `Stepper` (with `value`, `in` and `step`, or `onIncrement`/`onDecrement`). **UIKit:** `UIStepper`. **Roles:** `text-primary` (the label and value), `text-secondary` (units). The capsule's grey fill is the system's own.

## When to use
- Small, exact changes to a number the user can see: copies, a temperature in 5-degree steps, a Z offset in hundredths, a fan percentage in tens.
- Always show the value beside it, in its units; the stepper itself shows no number.
- For numbers that can jump far (a temperature from 0 to 250), pair it with a number field (the number-entry pattern: a `TextField` with `.decimalPad` and a stepper in the same row), so people can type or nudge.
- For a value where feel matters more than the exact number, use a slider. For choosing among named options, use a picker.
- Live printer values (a Z offset while printing) apply at once; say so in the section footer, like toggles (convention 10).

## How it works
- A capsule split into − and + halves. The label leads the row, the stepper trails it.
- Each tap moves the value by one step. Holding a half repeats, speeding up the longer it's held.
- At a bound, that half dims and stops responding; the other half stays live. `UIStepper.wraps` wraps around instead (rarely right for printer values).
- A disabled stepper dims both halves.
- SwiftUI draws the capsule, the separator and the pressed state. Designs place the system's stepper as it is.
- **iPhone and iPad:** the same control. On iPad with a pointer, each half highlights on hover; with a hardware keyboard, the number field beside it is the faster path.

## How it appears and leaves
- It doesn't present: it sits in its row and appears with the row.
- **Press:** the pressed half darkens while held. The value text beside it should change with a numeric text transition (`.contentTransition(.numericText())`), so digits roll rather than swap.
- **Haptic:** none from the system. Don't add one per tap; a value that's held down would buzz continuously.
- **Reduce Motion:** the digits change without rolling.

## Accessibility
- VoiceOver reads the label and "adjustable"; swiping up or down increments and decrements. Set `.accessibilityValue` to the value with units ("215 degrees"), because the stepper itself has no number to read.
- Keep the stepper at its regular size so each half stays easy to hit, and keep the row at least 44 points tall. Don't shrink it with `controlSize(.small)` or `.mini` in a touch layout.
- Dynamic Type grows the label and the value text; at the largest sizes, put the stepper under the label rather than squeezing the row.
- Increase Contrast darkens the capsule's fill and separator; the system draws it.

## SwiftUI and UIKit
A stepper row with its value and units, and the number-entry row (field and stepper together):

```swift
import SwiftUI

struct NozzleTemperatureStepperExample: View {
    @State private var copies = 1
    @State private var nozzleTarget = 215.0

    var body: some View {
        Form {
            Section {
                Stepper(value: $copies, in: 1...20) {
                    LabeledContent("Copies", value: copies, format: .number)
                }
                .accessibilityValue("\(copies) copies")
            }

            Section {
                HStack {
                    Text("Nozzle")
                    Spacer()
                    TextField("215", value: $nozzleTarget, format: .number)
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.trailing)
                        .fixedSize()
                    Text("°C")
                        .foregroundStyle(.secondary)
                    Stepper("Nozzle target", value: $nozzleTarget, in: 0...260, step: 5)
                        .labelsHidden()
                        .accessibilityValue("\(Int(nozzleTarget)) degrees")
                }
            } footer: {
                Text("Sets the target now. The printer heats or cools straight away.")
            }
        }
    }
}
```

A stepper that sends steps rather than holding a value (a live Z offset, read back from the printer):

```swift
import SwiftUI

struct ZOffsetStepperExample: View {
    @State private var zOffset = 0.0

    var body: some View {
        Form {
            Stepper {
                LabeledContent("Z offset") {
                    Text(zOffset, format: .number.precision(.fractionLength(2)))
                        .contentTransition(.numericText(value: zOffset))
                }
            } onIncrement: {
                withAnimation { zOffset += 0.01 }
            } onDecrement: {
                withAnimation { zOffset -= 0.01 }
            }
            .accessibilityValue("\(zOffset.formatted(.number.precision(.fractionLength(2)))) millimetres")
        }
    }
}
```

UIKit:

```swift
import UIKit

final class CopiesStepperViewController: UIViewController {
    private let stepper = UIStepper()
    private let valueLabel = UILabel()

    override func viewDidLoad() {
        super.viewDidLoad()
        stepper.minimumValue = 1
        stepper.maximumValue = 20
        stepper.stepValue = 1
        stepper.value = 1
        stepper.accessibilityLabel = "Copies"
        valueLabel.font = .preferredFont(forTextStyle: .body)
        valueLabel.adjustsFontForContentSizeCategory = true
        valueLabel.text = "1"
        stepper.addAction(UIAction { [weak self] _ in
            guard let self else { return }
            self.valueLabel.text = String(Int(self.stepper.value))
            self.stepper.accessibilityValue = "\(Int(self.stepper.value)) copies"
        }, for: .valueChanged)

        let row = UIStackView(arrangedSubviews: [valueLabel, stepper])
        view.addSubview(row)
    }
}
```
