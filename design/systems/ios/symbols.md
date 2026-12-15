# Symbols

How Thingforge uses SF Symbols on iOS: which style, which variant, which colour, which motion, and how each reads to VoiceOver.

**SwiftUI:** `Image(systemName:)`, `Label`, `.symbolVariant`, `.symbolRenderingMode`, `.symbolColorRenderingMode`, `.symbolEffect`. **UIKit:** `UIImage(systemName:withConfiguration:)`, `UIImage.SymbolConfiguration`, `UIImageView.addSymbolEffect` and `setSymbolImage(_:contentTransition:)`. **Roles:** `tint` (selected and interactive symbols), `text-primary` and `text-secondary` (symbols beside text take the text's colour), `destructive` (only on destructive actions), `on-tint` (a symbol on a filled accent shape).

Any SF Symbol can be used by name; check its availability in the SF Symbols app. Sketch sets symbols as text in SF Pro, as Apple's kit does, so mock-ups show the real symbols. SF Symbols' shapes are never committed.

## Two styles: what a thing is, what you do
A screen uses both, and each has one job.

- **Full colour marks what a thing is.** An icon tile in a settings row (a white symbol on a coloured rounded square, as in Settings), a category or source icon in Discover, a file type, a printer's state. Multicolour symbols belong here when the colour carries meaning: a red slash, a green check, an amber warning. The tile's colour names the category, like Settings does with system colours; it is never the accent (convention 7).
- **Flat, one-colour symbols mark what you do.** Share, add, more, sort, filter, edit, close, delete. They sit in bars, menus, buttons and swipe actions, take the colour of their control (the accent or `text-primary`), and never use multicolour.
- Don't mix them on one element: a toolbar button never gets a tile, and a settings tile never gets a toolbar's outline glyph.
- Glass is the control layer's, not the symbol's (convention 14). A symbol in a bar button sits on the bar's glass; don't add a circle enclosure or a `.glassEffect` to it.

## Variants
Most symbols come in an outline form and a fill form, and many also with a slash or inside a circle, square or rectangle. Pick the base name and let the variant follow the context; `.symbolVariant` changes it without changing the name.

- **Outline** is the default: toolbars, navigation bars, menus, list rows and anywhere a symbol sits beside text. It reads like a letter.
- **Fill** adds weight. Tab bars use it for the selected tab, and SwiftUI applies it for you; swipe actions use it; so does a symbol that shows a selection in the accent.
- **Slash** says off or unavailable: `bell.slash` for muted notifications, `wifi.slash` for no connection. Prefer the slash variant to hiding the symbol.
- **Circle, square, rectangle** enclosures make a small symbol easier to read or to tap as a standalone glyph (`xmark.circle.fill` clearing a field, `plus.circle.fill` in a row). In iOS 26 and later bars, the bar's glass button is already the enclosure: write `xmark`, not `xmark.circle` (convention 1).
- Variants combine: `.symbolVariant(.circle.fill)`.

## Rendering modes
Every symbol is built from layers; the rendering mode says how they're coloured. Use system colours or our roles so symbols follow Dark Mode, Increase Contrast and vibrancy.

- **Monochrome:** one colour for every layer. The default for actions.
- **Hierarchical:** one colour at falling opacities, for depth without a second colour. Good for larger status symbols and empty states.
- **Palette:** a colour per layer, set with `foregroundStyle(_:_:)`. For an icon tile's white glyph on its fill, or a badge that must be red on a neutral symbol.
- **Multicolor:** the symbol's own colours, where colour is meaning (a green leaf, a red slash). Symbols without multicolour layers fall back to monochrome.
- **Gradient** (iOS 26 and later): `.symbolColorRenderingMode(.gradient)` turns any mode's flat colours into a soft gradient from the same colour. It suits large symbols (heroes, empty states, tiles), not glyphs beside body text.

## Variable colour
Some symbols show a value from 0 to 1 by lighting their layers in steps: `wifi`, `speaker.wave.3`, `thermometer.medium`, `cellularbars`. Pass the value with `Image(systemName:variableValue:)`.

- Use it for a level that changes: signal, volume, a heater near its target. Not for depth (that's hierarchical) and not instead of a number where the number matters: show the temperature too.
- iOS 26 adds `.symbolVariableValueMode(.draw)`, which draws a layer's length along the value instead of switching layers on and off, on symbols built for it. `.color` is the stepped look.
- The SF Symbols app's Variable category lists the symbols that support it.

## Symbol effects
Motion on a symbol says something happened or is happening. Each effect has one meaning; use one at a time.

| Effect | Kind | Use it for |
|---|---|---|
| `.bounce` | once, on a value change | Confirming an action took effect: added, saved, sent |
| `.pulse` | while active | Waiting on something: connecting to the printer |
| `.breathe` | while active | Something live and ongoing: printing, recording |
| `.variableColor` | while active | Progress or activity in steps: searching for printers |
| `.rotate` | while active, or once | Something turning: a fan running, a refresh |
| `.wiggle` | once | A call to action people might miss |
| `.scale` | while active | Emphasis that holds until you remove it |
| `.replace` (Magic Replace) | content transition | One symbol becoming another: play to pause, bell to bell.slash |
| `.appear`, `.disappear` | transition or effect | A symbol entering or leaving |
| `.drawOn`, `.drawOff` | transition (iOS 26 and later) | Drawing a symbol along its strokes: a check when a slice finishes, an arrow showing direction |

- **Replace** prefers Magic Replace between related symbols (a slash drawing on, a badge appearing) and falls back to down-up between unrelated ones. Pick `.downUp`, `.upUp` (forward progress) or `.offUp` when the default doesn't fit.
- **Draw On and Off** suit the symbols Apple annotated for drawing (the SF Symbols app's Draw category).
- **Options:** `.repeat(.periodic(delay:))`, `.repeat(.continuous)`, `.nonRepeating` and `.speed(_:)`. Indefinite effects stop when `isActive` turns false; tie them to real state, never to a timer.
- **Haptics are separate.** An effect plays no haptic; a confirming bounce often pairs with `sensoryFeedback(.success, trigger:)`, but only where the action itself doesn't already give one.
- **Reduce Motion:** read `accessibilityReduceMotion`. Turn off indefinite movement (`pulse`, `breathe`, `rotate`, `wiggle`, `variableColor`) and skip one-off bounces; show the state in text and the symbol's still form instead. Swap `.replace` for an opacity cross-fade. The state must read the same with motion off.

## Weights and scales
Symbols are drawn like type, so they match the text around them.

- A symbol takes its size and weight from the font it sits in: a `Label` or a symbol in `Text` in `.body` matches body text, and grows with Dynamic Type. Set the font on the container, not a frame on the image.
- Nine weights, ultralight to black, match the system font's. Don't set a weight on a symbol unless you set the same one on its text (`.fontWeight(.semibold)` on both).
- Three scales, `.small`, `.medium` (default) and `.large`, change a symbol's emphasis against its text without breaking the weight match: `.imageScale(.large)` for a primary action glyph, `.small` for a trailing hint.
- Never `.resizable()` a symbol beside text. For a hero symbol on its own, use a large text style (`.largeTitle`) so it still scales with Dynamic Type.

## Combinations
- **Badges:** first look for the composed symbol (`folder.badge.plus`, `person.crop.circle.badge.checkmark`, `externaldrive.badge.xmark`); they're drawn to fit. Multicolour or palette colours the badge.
- **Counts** go in `.badge(_:)` on a tab or a list row, not drawn on the symbol.
- **Stacked:** when no composed symbol exists, overlay a small enclosed symbol at the bottom trailing corner with a palette that cuts it out from the base. Keep it rare; Phase 0b's custom symbols replace these for printer states.
- **Inside an icon tile:** a white, filled symbol centred on a coloured rounded square, sized from the row's text style. The tile is the "what it is" style; it never takes an action glyph.
- **Inline in text:** `Text("\(Image(systemName: "checkmark")) Fits the bed")` keeps the symbol on the baseline and in the sentence for VoiceOver.

## When to use
- Use an SF Symbol wherever iOS shows an icon: tabs, bars, menus, buttons, rows, swipe actions, empty states, inline in text.
- Use the system's own symbol for a system action (share is `square.and.arrow.up`, more is `ellipsis`); people know them. Most come free with SwiftUI's buttons and menus.
- Rows that leave the app show `arrow.up.forward.app` or the system's ↗, in-app rows a chevron, read-only rows nothing (convention 9). AI output carries its mark (convention 19).
- Not for the app icon, logos or anything trademarked: Apple's licence forbids symbols there. Not on Android or the web: those apps use our own SVG icons from `design/icons/`.
- Not as decoration with no meaning. If a symbol says nothing a word doesn't, leave it out.

## How it appears and leaves
- Symbols appear with their view. Use `.transition(.symbolEffect(.appear))` or `.drawOn` when a symbol arrives on its own (a status gaining a badge, a check after a task), and `.contentTransition(.symbolEffect(.replace))` when one symbol becomes another in place.
- Tab bars and toolbars animate their own symbols (selection fills, Liquid Glass morphing between bar states); don't add effects to them.
- **Haptic:** none from the symbol; the control that changed plays its own.
- **Reduce Motion:** effects off or cross-faded, as above; transitions become fades.

## Accessibility
- **VoiceOver:** a symbol in a `Label` or `Button` reads its text, so give every icon-only button a title (`Button("Share", systemImage: …)` with `.labelStyle(.iconOnly)`). A standalone symbol that carries meaning gets `.accessibilityLabel` in plain words ("Printer offline", not "printer slash"). A decorative symbol next to its own text is hidden (`.accessibilityHidden(true)`).
- **Colour isn't the only cue:** a state symbol differs in shape too (slash, badge, check), and sits beside text.
- **Dynamic Type:** symbols follow their text style; in UIKit, configure them with a text style. Large Content Viewer shows bar symbols at large sizes when they carry a title.
- **Hit targets:** at least 44 by 44 points for anything tappable; the button or row is the target, not the glyph.
- **Bold Text and Increase Contrast:** symbols that take the text's weight and system colours follow both. Check palette and multicolour symbols with Increase Contrast on.
- **Reduce Transparency:** symbols on glass keep their contrast because the bar turns solid; never put a thin symbol on a photo without a material.

## SwiftUI and UIKit
The two styles side by side: full-colour icon tiles for what each row is, a flat share action for what you do:

```swift
import SwiftUI

struct IconStylesExample: View {
    var body: some View {
        NavigationStack {
            List {
                Label {
                    Text("Printers")
                } icon: {
                    IconTile(systemName: "printer.fill", color: .blue)
                }
                Label {
                    Text("Notifications")
                } icon: {
                    IconTile(systemName: "bell.badge.fill", color: .red)
                }
                Label {
                    Text("Storage")
                } icon: {
                    IconTile(systemName: "internaldrive.fill", color: .gray)
                }
            }
            .navigationTitle("Settings")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    ShareLink(item: "Bracket v3")
                }
            }
        }
    }
}

private struct IconTile: View {
    let systemName: String
    let color: Color
    @ScaledMetric(relativeTo: .body) private var side = 28

    var body: some View {
        Image(systemName: systemName)
            .imageScale(.small)
            .foregroundStyle(.white)
            .frame(width: side, height: side)
            .background(color.gradient, in: .rect(cornerRadius: side * 0.25, style: .continuous))
            .accessibilityHidden(true)
    }
}
```

Variants: tabs fill on their own, toolbars stay outline, a slash for off, an enclosure for a standalone glyph, fill in swipe actions:

```swift
import SwiftUI

struct SymbolVariantsExample: View {
    @State private var notificationsOn = false
    @State private var search = ""

    var body: some View {
        TabView {
            Tab("Projects", systemImage: "folder") {
                NavigationStack {
                    List {
                        Label("Bracket v3", systemImage: "cube")
                            .swipeActions {
                                Button("Delete", systemImage: "trash", role: .destructive) {}
                                Button("Pin", systemImage: "pin") {}
                                    .tint(.orange)
                            }
                        HStack {
                            TextField("Name", text: $search)
                            Button("Clear", systemImage: "xmark") { search = "" }
                                .labelStyle(.iconOnly)
                                .symbolVariant(.circle.fill)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .navigationTitle("Projects")
                    .toolbar {
                        ToolbarItem(placement: .topBarTrailing) {
                            Button("Notifications", systemImage: "bell") {
                                notificationsOn.toggle()
                            }
                            .symbolVariant(notificationsOn ? .none : .slash)
                        }
                    }
                }
            }
            Tab("Printer", systemImage: "printer") {
                Text("Printer")
            }
        }
    }
}
```

Rendering modes, gradient, and variable colour with the draw mode:

```swift
import SwiftUI

struct RenderingModesExample: View {
    @State private var heaterLevel = 0.6

    var body: some View {
        Form {
            Section("Rendering modes") {
                Label("Monochrome", systemImage: "printer")
                    .symbolRenderingMode(.monochrome)
                Label("Hierarchical", systemImage: "square.stack.3d.up.fill")
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(.tint)
                Label("Palette", systemImage: "person.crop.circle.badge.checkmark")
                    .symbolRenderingMode(.palette)
                    .foregroundStyle(.green, .secondary)
                Label("Multicolor", systemImage: "externaldrive.badge.xmark")
                    .symbolRenderingMode(.multicolor)
            }
            Section("Gradient") {
                Image(systemName: "cube.transparent")
                    .font(.largeTitle)
                    .foregroundStyle(.tint)
                    .symbolColorRenderingMode(.gradient)
                    .accessibilityHidden(true)
            }
            Section("Variable colour") {
                Label {
                    Text("Nozzle \(Int(heaterLevel * 220)) °C")
                } icon: {
                    Image(systemName: "thermometer.medium", variableValue: heaterLevel)
                        .symbolVariableValueMode(.draw)
                }
                Slider(value: $heaterLevel, in: 0...1)
            }
        }
    }
}
```

Symbol effects tied to real state, with the Reduce Motion version:

```swift
import SwiftUI

struct SymbolEffectsExample: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isConnecting = true
    @State private var isPrinting = false
    @State private var fanOn = true
    @State private var saves = 0
    @State private var isPlaying = false
    @State private var sliceDone = false

    var body: some View {
        List {
            Label("Connecting to Ender 3 Pro", systemImage: "wifi")
                .symbolEffect(.variableColor.iterative, options: .repeat(.continuous), isActive: isConnecting && !reduceMotion)
            Label(isPrinting ? "Printing" : "Idle", systemImage: "printer.fill")
                .symbolEffect(.breathe, isActive: isPrinting && !reduceMotion)
            Label(fanOn ? "Part fan on" : "Part fan off", systemImage: "fan")
                .symbolEffect(.rotate.byLayer, options: .repeat(.continuous), isActive: fanOn && !reduceMotion)
            Button("Save", systemImage: "square.and.arrow.down") { saves += 1 }
                .symbolEffect(.bounce, value: reduceMotion ? 0 : saves)
                .sensoryFeedback(.success, trigger: saves)
            Button(isPlaying ? "Pause" : "Play", systemImage: isPlaying ? "pause.fill" : "play.fill") {
                isPlaying.toggle()
            }
            .contentTransition(reduceMotion ? .opacity : .symbolEffect(.replace))
            HStack {
                Text("Slice")
                Spacer()
                if sliceDone {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                        .transition(reduceMotion ? .opacity : AnyTransition(.symbolEffect(.drawOn)))
                        .accessibilityLabel("Sliced")
                }
            }
            Button("Finish slice") {
                withAnimation { sliceDone = true }
            }
        }
    }
}
```

Weights and scales follow the text; a hero symbol uses a text style, not a frame:

```swift
import SwiftUI

struct SymbolWeightScaleExample: View {
    var body: some View {
        VStack(alignment: .leading) {
            Label("Bed level", systemImage: "level")
                .font(.body)
            Label("Print ready", systemImage: "checkmark.seal")
                .font(.headline)
                .fontWeight(.semibold)
            Label("Add a part", systemImage: "plus")
                .imageScale(.large)
            Text("\(Image(systemName: "checkmark")) Fits the bed")
                .foregroundStyle(.secondary)
            Image(systemName: "square.stack.3d.up")
                .font(.largeTitle)
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(.tint)
                .accessibilityHidden(true)
        }
    }
}
```

Combinations: a composed badge, a count, and a stacked state when no composed symbol exists:

```swift
import SwiftUI

struct SymbolCombinationsExample: View {
    var body: some View {
        List {
            Label("New folder", systemImage: "folder.badge.plus")
                .symbolRenderingMode(.multicolor)
            Label("Alerts", systemImage: "bell.badge")
                .symbolRenderingMode(.multicolor)
                .badge(3)
            Label {
                Text("Last print")
            } icon: {
                Image(systemName: "printer")
                    .overlay(alignment: .bottomTrailing) {
                        Image(systemName: "checkmark.circle.fill")
                            .symbolRenderingMode(.palette)
                            .foregroundStyle(.white, .green)
                            .imageScale(.small)
                    }
                    .accessibilityHidden(true)
            }
            .accessibilityLabel("Last print finished")
        }
    }
}
```

Accessibility: icon-only buttons keep a title, meaningful symbols get a plain label, decorative ones are hidden:

```swift
import SwiftUI

struct SymbolAccessibilityExample: View {
    let isOnline = false

    var body: some View {
        NavigationStack {
            HStack {
                Image(systemName: isOnline ? "wifi" : "wifi.slash")
                    .accessibilityLabel(isOnline ? "Printer online" : "Printer offline")
                Text("Ender 3 Pro")
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Share", systemImage: "square.and.arrow.up") {}
                        .labelStyle(.iconOnly)
                }
            }
        }
    }
}
```

UIKit: a symbol configured from a text style, multicolour and gradient, a replace transition and a bounce that respect Reduce Motion:

```swift
import UIKit

final class PrinterStatusSymbolViewController: UIViewController {
    private let statusView = UIImageView()

    override func viewDidLoad() {
        super.viewDidLoad()
        let configuration = UIImage.SymbolConfiguration(textStyle: .title2)
            .applying(UIImage.SymbolConfiguration.preferringMulticolor())
            .applying(UIImage.SymbolConfiguration(colorRenderingMode: .gradient))
        statusView.preferredSymbolConfiguration = configuration
        statusView.image = UIImage(systemName: "printer.fill")
        statusView.adjustsImageSizeForAccessibilityContentSizeCategory = true
        statusView.isAccessibilityElement = true
        statusView.accessibilityLabel = "Printer ready"
        view.addSubview(statusView)

        navigationItem.rightBarButtonItem = UIBarButtonItem(
            title: "Share",
            image: UIImage(systemName: "square.and.arrow.up"),
            primaryAction: UIAction { _ in },
            menu: nil
        )
    }

    func showSignal(_ level: Double) {
        let configuration = UIImage.SymbolConfiguration(variableValueMode: .draw)
        statusView.image = UIImage(systemName: "wifi", variableValue: level, configuration: configuration)
    }

    func showFinished() {
        guard let done = UIImage(systemName: "checkmark.circle.fill") else { return }
        statusView.accessibilityLabel = "Print finished"
        if UIAccessibility.isReduceMotionEnabled {
            statusView.image = done
        } else {
            statusView.setSymbolImage(done, contentTransition: .replace)
            statusView.addSymbolEffect(.bounce)
        }
    }
}
```

## Coming in Phase 0b
Our own custom symbols (printer, nozzle, bed, filament, layers, slicer states) drawn to match SF Symbols, and the symbol language that says which symbol, variant, colour and effect each state uses: printer idle, heating, printing, paused, done, failed and offline, and slicing, scanning and AI states.
