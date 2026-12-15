# Widgets and Live Activities

Glanceable views of the app that live outside it: widgets on the Home Screen, Lock Screen and in StandBy, and Live Activities that follow one task (a print) on the Lock Screen and in the Dynamic Island until it ends.

**SwiftUI:** WidgetKit's `Widget` with `StaticConfiguration` or `AppIntentConfiguration`, `TimelineProvider`, `.supportedFamilies(_:)`, `.containerBackground(_:for: .widget)`, `@Environment(\.widgetRenderingMode)` (`.fullColor`, `.accented`, `.vibrant`), `.widgetAccentable()`, `AccessoryWidgetBackground`; ActivityKit's `ActivityAttributes`, `Activity`, `ActivityContent`; WidgetKit's `ActivityConfiguration`, `DynamicIsland`, `DynamicIslandExpandedRegion`. **UIKit:** none: widgets and Live Activities are SwiftUI only (they're drawn by the system from your views). **Roles:** `background` and `surface` (the container background in full colour), `tint` (one accent element, marked accentable), `text-primary` and `text-secondary`, `destructive` (a failed print only).

## When to use
- **Widget:** information people check again and again without opening the app: the printer's state and the current print, the last print's result, a model to finish. Each size shows one idea; don't squeeze the app in.
- **Live Activity:** one task with a clear start and end that people want to follow live: a print from start to done, a slice or a long scan reconstruction. Start it from an explicit user action (starting the print in the app); end it when the task ends.
- **Lock Screen accessories** (`.accessoryCircular`, `.accessoryRectangular`, `.accessoryInline`): one number or one line, the print's percent or time left.
- Not for ads, tips or anything that needs typing. Not for alerts: a finished print is a notification (see the notifications guide); the Live Activity updates and then ends.
- Widgets and Live Activities work without the hub: the app updates them while it runs and, when the reader opts in, through pushes from the hub (D-24).
- Data colours stay separate from the accent (convention 7); red only for a failed print.

## How it works
- **Families:** `.systemSmall`, `.systemMedium`, `.systemLarge` and (iPad) `.systemExtraLarge` on the Home Screen; the accessory families on the Lock Screen, in StandBy and on Apple Watch. A small widget is a single tap target (`widgetURL`); medium and larger can hold several links or App Intent buttons and toggles.
- **Timelines:** a `TimelineProvider` gives a placeholder (redacted shapes), a snapshot for the gallery, and a timeline of entries with dates. The system decides when to refresh; use `Text(date, style: .timer)` or `.relative` for countdowns so they tick without new entries.
- **Container background:** `.containerBackground(for: .widget)` gives the system the widget's background, so it can remove it in StandBy, on the Lock Screen and when the Home Screen is tinted or clear. Never paint a background with `.background` instead.
- **Rendering modes** (read `widgetRenderingMode`):
  - `.fullColor`: the default Home Screen, with your colours and images.
  - `.accented`: the tinted and clear Home Screen looks (and Apple Watch). The system splits the view into an accent group (views marked `.widgetAccentable()`) and the rest, and colours each itself. Images can choose `.widgetAccentedRenderingMode(_:)`.
  - `.vibrant`: the Lock Screen and StandBy at night. Content is turned into a monochrome vibrant layer over the wallpaper; use opacity and `AccessoryWidgetBackground`, not colour, to show hierarchy.
- **Live Activity parts:** an `ActivityAttributes` type with static data (the model's name, the printer) and a `ContentState` that changes (progress, layer, time left, state). The Lock Screen view shows the whole thing; the Dynamic Island shows a **compact** pair (leading and trailing, beside the camera), a **minimal** view (when two activities share the island), and an **expanded** view (on a long press) with leading, trailing, center and bottom regions.
- **Staleness and ending:** each update can carry a `staleDate`; past it, show that the data is old. End with a final state and a dismissal policy (`.default` keeps it on the Lock Screen for a while, `.immediate` removes it).
- **iPhone and iPad:** Live Activities in the Dynamic Island are iPhone only; iPad shows them on the Lock Screen. Widgets work on both, with the extra-large family on iPad. Live Activities can also appear on a paired Apple Watch and in CarPlay through `.supplementalActivityFamilies([.small])`.
- **iOS 26 and 27:** the clear and tinted Home Screen looks render widgets in `.accented` mode on glass; check every widget in all three modes.

## How it appears and leaves
- Widgets don't present: they sit where the reader placed them. New timeline entries cross-fade; numbers that change use `.contentTransition(.numericText())` so digits roll.
- A Live Activity appears on the Lock Screen and grows out of the Dynamic Island when it starts; updates animate in place; on a long press the island expands with a spring, and collapses back on release.
- An update with an alert configuration lights the screen and briefly expands the island, with the system sound and haptic. Use it only for moments that matter (first layer done, print failed); not for every progress tick.
- **Haptic:** only alerting updates, played by the system.
- **Reduce Motion:** cross-fades replace the island's grow and the numeric roll.

## Accessibility
- VoiceOver reads a widget as one element by default; give it a summary with `.accessibilityLabel` ("Ender 3 Pro, printing Benchy, 42 percent, 1 hour 10 minutes left") and combine children with `.accessibilityElement(children: .combine)`.
- Dynamic Type applies to widgets within limits; test the largest sizes and let text truncate with a meaningful prefix rather than overlap.
- Contrast: in `.accented` and `.vibrant` the system colours your content; use weight and opacity for hierarchy. In full colour, check text over any image.
- Never rely on colour alone for a failed print: add a symbol and a word.
- Smart Invert and Reduce Transparency are handled by the system's backgrounds, one more reason to use `.containerBackground`.

## SwiftUI and UIKit
A printer widget: small and medium families, the Lock Screen accessories, the container background and the three rendering modes:

```swift
import SwiftUI
import WidgetKit

struct PrinterEntry: TimelineEntry {
    let date: Date
    let modelName: String
    let progress: Double
}

struct PrinterProvider: TimelineProvider {
    func placeholder(in context: Context) -> PrinterEntry {
        PrinterEntry(date: .now, modelName: "Benchy", progress: 0.42)
    }

    func getSnapshot(in context: Context, completion: @escaping (PrinterEntry) -> Void) {
        completion(placeholder(in: context))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<PrinterEntry>) -> Void) {
        completion(Timeline(entries: [placeholder(in: context)], policy: .never))
    }
}

struct PrinterWidgetView: View {
    let entry: PrinterEntry
    @Environment(\.widgetFamily) private var family
    @Environment(\.widgetRenderingMode) private var renderingMode

    var body: some View {
        switch family {
        case .accessoryCircular:
            Gauge(value: entry.progress) {
                Image(systemName: "printer")
            } currentValueLabel: {
                Text(entry.progress, format: .percent.precision(.fractionLength(0)))
            }
            .gaugeStyle(.accessoryCircularCapacity)
        case .accessoryInline:
            Text("\(entry.modelName) · \(entry.progress, format: .percent.precision(.fractionLength(0)))")
        default:
            VStack(alignment: .leading) {
                Label("Printing", systemImage: "printer.fill")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(entry.modelName)
                    .font(.headline)
                ProgressView(value: entry.progress)
                    .tint(renderingMode == .fullColor ? .accentColor : nil)
                    .widgetAccentable()
            }
            .accessibilityElement(children: .combine)
            .containerBackground(for: .widget) {
                Color(uiColor: .systemBackground)
            }
        }
    }
}

struct PrinterStatusWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "app.thingforge.printer-status", provider: PrinterProvider()) { entry in
            PrinterWidgetView(entry: entry)
        }
        .configurationDisplayName("Printer")
        .description("The current print and how long it has left.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}
```

The print's Live Activity: attributes in ActivityKit, the Lock Screen view and the Dynamic Island in WidgetKit:

```swift
import ActivityKit
import SwiftUI
import WidgetKit

struct PrintActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var progress: Double
        var layer: Int
        var endsAt: Date
        var failed: Bool
    }

    var modelName: String
    var printerName: String
}

struct PrintLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: PrintActivityAttributes.self) { context in
            VStack(alignment: .leading) {
                Text(context.attributes.modelName).font(.headline)
                ProgressView(value: context.state.progress)
                Text(timerInterval: Date.now...context.state.endsAt, countsDown: true)
                    .foregroundStyle(.secondary)
            }
            .padding()
            .activityBackgroundTint(nil)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Label(context.attributes.printerName, systemImage: "printer.fill")
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text(context.state.progress, format: .percent.precision(.fractionLength(0)))
                }
                DynamicIslandExpandedRegion(.bottom) {
                    ProgressView(value: context.state.progress)
                }
            } compactLeading: {
                Image(systemName: context.state.failed ? "exclamationmark.triangle.fill" : "printer.fill")
            } compactTrailing: {
                Text(context.state.progress, format: .percent.precision(.fractionLength(0)))
            } minimal: {
                ProgressView(value: context.state.progress).progressViewStyle(.circular)
            }
        }
        .supplementalActivityFamilies([.small])
    }
}
```

Starting, updating and ending the activity from the app, after the reader starts a print (`PrintActivityAttributes` is the type above, shared by the app and the widget extension):

```swift
import ActivityKit
import Foundation

@MainActor
final class PrintActivityController {
    private var activity: Activity<PrintActivityAttributes>?

    func start(model: String, printer: String, endsAt: Date) throws {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        let state = PrintActivityAttributes.ContentState(progress: 0, layer: 0, endsAt: endsAt, failed: false)
        activity = try Activity.request(
            attributes: PrintActivityAttributes(modelName: model, printerName: printer),
            content: ActivityContent(state: state, staleDate: endsAt.addingTimeInterval(600))
        )
    }

    func update(progress: Double, layer: Int, endsAt: Date) async {
        let state = PrintActivityAttributes.ContentState(progress: progress, layer: layer, endsAt: endsAt, failed: false)
        await activity?.update(ActivityContent(state: state, staleDate: endsAt.addingTimeInterval(600)))
    }

    func finish(failed: Bool) async {
        guard let activity else { return }
        var state = activity.content.state
        state.progress = failed ? state.progress : 1
        state.failed = failed
        await activity.end(ActivityContent(state: state, staleDate: nil), dismissalPolicy: .default)
    }
}
```
