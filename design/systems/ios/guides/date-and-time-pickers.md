# Date and time pickers

A control that picks a date, a time or both, as capsules in a row, a calendar or a wheel.

**SwiftUI:** `DatePicker` with `.datePickerStyle(.compact)` (the default in forms), `.graphical` or `.wheel`, and `displayedComponents` (`.date`, `.hourAndMinute`). **UIKit:** `UIDatePicker` with `preferredDatePickerStyle` (`.compact`, `.inline`, `.wheels`) and `datePickerMode`. **Roles:** `text-primary` (the label), `tint` (the selected day and the value while its picker is open). The value capsules' grey is the system's own.

## When to use
- **Scheduling a print:** pick when it should happen. The picker only sets a time: a print never starts by itself (D-17). The user still starts it, through the preflight.
- **Filtering history by date** (prints since a day), and any date or time people set themselves.
- **`.compact` in a row (the capsule value buttons pattern):** the default. The row shows the date and the time as capsules; tapping one opens its picker. Use it in forms.
- **`.graphical` expanding in place (the inline expanding picker pattern):** when people look at the month to choose (a date a week out), open a calendar under the row, one row at a time.
- **`.wheel`:** only for times and durations in an expanding row, or where a calendar doesn't fit. It's compact in width but tall.
- Limit the range to what makes sense: a schedule can't be in the past (`in: Date.now...`).
- Not for durations that aren't clock times (a print's length): use a stepper or a picker of values. Not for relative times ("in 2 hours"): a menu picker of choices reads better.

## How it works
- **Compact:** the label leads the row; the date and time capsules trail it. Tapping the date opens a calendar card floating from the capsule; tapping the time opens a time picker the same way. The open capsule's text turns to the accent.
- **Graphical:** a month calendar with month and year navigation, the selected day in an accent circle and today in accent text; with `.hourAndMinute`, a time capsule sits under it.
- **Wheel:** spinning drums for each part (day, hour, minute, AM/PM), the selection in a highlighted band.
- **Expanding in place:** tap the row's value to show a `.graphical` or `.wheel` picker right under it; tap again (or open another row) to close it. Only one is open at a time, and the open row's value is in the accent.
- Dates and times follow the user's locale, calendar and 12- or 24-hour setting; never format them by hand.
- Dates outside the range are dimmed and can't be chosen.
- UIKit's `minuteInterval` steps the minutes (5 minutes for a schedule); SwiftUI has no step, so round the value you get.
- SwiftUI draws every style. Designs use the system's pickers as they are.
- **iPhone and iPad:** the same styles. On iPad, the compact capsules open their calendar as a popover beside the row; on iPhone, as a floating card over the dimmed screen.

## How it appears and leaves
- **Compact:** the calendar or time card grows out of its capsule as glass and shrinks back into it when dismissed (tap outside or choose).
- **Expanding in place:** the row below opens with the picker growing down and the rows under it moving down on a spring; closing reverses it.
- **Wheel:** the drums spin with momentum and settle on a row.
- **Haptic:** the wheel ticks as each row passes; the rest is the system's. Don't add `sensoryFeedback`.
- **Reduce Motion:** the cards fade in and out instead of growing; the expanding row opens without the spring.

## Accessibility
- VoiceOver reads the label and the full date and time ("Start, Tuesday 15 December, 9:00 PM"). The calendar's days read as buttons with the full date; the wheels are adjustable (swipe up or down).
- Rows are at least 44 points tall and grow with Dynamic Type; at the largest sizes the capsules move under the label.
- The selected day is marked by a filled circle, not by colour alone.
- Reduce Transparency and Increase Contrast make the floating cards solid and bordered; the system does it.

## SwiftUI and UIKit
Scheduling a print with compact capsules, only in the future:

```swift
import SwiftUI

struct SchedulePrintExample: View {
    @State private var startAt = Date.now.addingTimeInterval(60 * 60)

    var body: some View {
        Form {
            Section {
                DatePicker(
                    "Start",
                    selection: $startAt,
                    in: Date.now...,
                    displayedComponents: [.date, .hourAndMinute]
                )
            } footer: {
                Text("The print doesn't start by itself. You start it at this time, after the preflight checks.")
            }
        }
    }
}
```

A date row that expands in place into a calendar, one at a time:

```swift
import SwiftUI

struct HistorySinceExample: View {
    @State private var since = Calendar.current.date(byAdding: .day, value: -7, to: .now) ?? .now
    @State private var showsCalendar = false

    var body: some View {
        Form {
            Section {
                Button {
                    withAnimation { showsCalendar.toggle() }
                } label: {
                    LabeledContent("Since") {
                        Text(since, format: .dateTime.day().month().year())
                            .foregroundStyle(showsCalendar ? Color.accentColor : .secondary)
                    }
                }
                .foregroundStyle(.primary)

                if showsCalendar {
                    DatePicker("Since", selection: $since, in: ...Date.now, displayedComponents: .date)
                        .datePickerStyle(.graphical)
                        .labelsHidden()
                }
            }
        }
    }
}
```

UIKit, with five-minute steps:

```swift
import UIKit

final class SchedulePrintViewController: UIViewController {
    private let picker = UIDatePicker()

    override func viewDidLoad() {
        super.viewDidLoad()
        picker.datePickerMode = .dateAndTime
        picker.preferredDatePickerStyle = .compact
        picker.minimumDate = .now
        picker.minuteInterval = 5
        picker.accessibilityLabel = "Start"
        picker.addAction(UIAction { [weak self] _ in
            guard let self else { return }
            print("Start at:", self.picker.date)
        }, for: .valueChanged)
        view.addSubview(picker)
    }
}
```
