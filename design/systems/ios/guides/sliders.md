# Sliders

A track with a knob that picks a value from a continuous range, or from a few marked steps.

**SwiftUI:** `Slider` (iOS 26 adds `ticks`, `neutralValue` and `enabledBounds`). **UIKit:** `UISlider` (iOS 26 adds `trackConfiguration` with ticks and `sliderStyle`). **Roles:** `tint` (the filled part of the track), `text-primary` (the label), `text-secondary` (the current value and end icons).

## When to use
- A value where the feel matters more than the exact number: fan speed, a speed or flow factor, playback position in a layer preview or a timelapse.
- Show the current value next to the label when it matters (a percentage, a temperature). When the exact number matters most, use a stepper or a number field (the number-entry pattern), or pair the slider with one.
- A few named stops (Off, Half, Full) use ticks, so the knob snaps to them.
- A factor that has a "normal" in the middle (100 % flow) uses `neutralValue`, so the track fills from that point outwards.
- Not for choosing among unrelated options (use a segmented control or a picker), and not for a value that applies only after a confirmation.
- In a list row (the slider-row pattern), the label sits above or leading and the slider takes the row's width.

## How it works
- A capsule track, filled with the accent from the minimum (or from the neutral value) up to the knob; the rest is a grey fill.
- Optional end icons or labels (`minimumValueLabel`, `maximumValueLabel`), such as a small and a large fan, explain the direction.
- **While dragging,** the knob becomes a Liquid Glass lens that magnifies the track beneath it, and settles back to a solid knob on release (iOS 26).
- **Ticks** (iOS 26): marks along the track at given values, optionally with labels. In SwiftUI, give the slider a `step` and a `tick` for each step so the knob snaps to the marks; the `ticks` builder marks any values you list. In UIKit, `allowsTickValuesOnly` (on by default) makes the knob snap to the ticks.
- **`enabledBounds`** (iOS 26): part of the range is shown but can't be selected, so a limit is visible (the printer's maximum fan speed under the full scale).
- **Thumbless** (UIKit, iOS 26, `sliderStyle = .thumbless`): a track with no knob, for media playback, where the fill alone shows the position.
- A disabled slider is dimmed and keeps its value visible.
- SwiftUI sizes and draws all of this; designs place the system's slider as it is.
- **iPhone and iPad:** the same control. On iPad, give it a readable width in a wide form rather than stretching it across the window; with a pointer, the knob highlights on hover.

## How it appears and leaves
- It doesn't present: it sits in its row and appears with it.
- **Dragging:** the knob grows into the glass lens as the finger lands and shrinks back on release, on a spring.
- **Haptic:** with ticks or steps, the system plays a light tick as the knob snaps to each one. Without them, no haptic. Don't add `sensoryFeedback` on top.
- **Reduce Motion:** the lens appears and leaves without the grow and overshoot; the fill still follows the finger.

## Accessibility
- VoiceOver reads the label, the value and "adjustable"; swiping up or down moves it by a step (or by about a tenth of the range). Give it a value description in the right units with `.accessibilityValue` ("60 percent", "215 degrees").
- Without a visible label, keep one for VoiceOver (`Slider(…) { Text("Fan speed") }` with `.labelsHidden()`).
- The row is the hit target, at least 44 points tall. The knob itself is small; dragging anywhere along it works.
- Dynamic Type grows the label and the value; put the value on its own line at the largest sizes rather than squeezing the track.
- Increase Contrast darkens the unfilled track; the system draws it.
- Colour isn't the only cue: the knob's position and the value text say where it is.

## SwiftUI and UIKit
A slider row with ticks, end icons and its value, and a factor that fills from 100 %:

```swift
import SwiftUI

struct FanAndFlowSlidersExample: View {
    @State private var fanSpeed = 100.0
    @State private var flowFactor = 100.0

    var body: some View {
        Form {
            Section {
                VStack(alignment: .leading) {
                    LabeledContent("Part-cooling fan", value: fanSpeed / 100, format: .percent)
                    Slider(
                        value: $fanSpeed,
                        in: 0...100,
                        step: 25,
                        label: { Text("Part-cooling fan") },
                        minimumValueLabel: { Image(systemName: "fan.slash") },
                        maximumValueLabel: { Image(systemName: "fan") },
                        tick: { value in SliderTick(value) }
                    )
                    .labelsHidden()
                    .accessibilityValue("\(Int(fanSpeed)) percent")
                }

                VStack(alignment: .leading) {
                    LabeledContent("Flow", value: flowFactor / 100, format: .percent)
                    Slider(
                        value: $flowFactor,
                        in: 80...120,
                        neutralValue: 100,
                        label: { Text("Flow") }
                    )
                    .labelsHidden()
                }
            } footer: {
                Text("Changes apply to the print that's running now.")
            }
        }
    }
}
```

Named marks with the `ticks` builder, and a top end that's shown but can't be reached:

```swift
import SwiftUI

struct SpeedLimitSliderExample: View {
    @State private var speedFactor = 100.0

    var body: some View {
        Slider(
            value: $speedFactor,
            in: 50...200,
            enabledBounds: 50...150,
            label: { Text("Speed") },
            currentValueLabel: { Text(speedFactor / 100, format: .percent) },
            ticks: {
                SliderTick("Slow", 50.0)
                SliderTick("Normal", 100.0)
                SliderTick("Fast", 150.0)
            }
        )
        .padding()
    }
}
```

UIKit, with ticks and a thumbless playback track:

```swift
import UIKit

final class FanSliderViewController: UIViewController {
    private let fanSlider = UISlider()
    private let playbackSlider = UISlider()

    override func viewDidLoad() {
        super.viewDidLoad()
        fanSlider.value = 1
        fanSlider.trackConfiguration = UISlider.TrackConfiguration(
            ticks: [
                .init(position: 0, title: "Off"),
                .init(position: 0.5, title: "Half"),
                .init(position: 1, title: "Full"),
            ]
        )
        fanSlider.accessibilityLabel = "Part-cooling fan"
        fanSlider.addAction(UIAction { [weak self] _ in
            guard let self else { return }
            print("Fan:", self.fanSlider.value)
        }, for: .valueChanged)

        playbackSlider.sliderStyle = .thumbless
        playbackSlider.accessibilityLabel = "Timelapse position"

        let stack = UIStackView(arrangedSubviews: [fanSlider, playbackSlider])
        stack.axis = .vertical
        view.addSubview(stack)
    }
}
```
