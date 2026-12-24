# Research: what Apple's tutorials teach about building an iOS app

**Status:** Finished research, 2026-12-15, corrected after the review against Apple's guidelines (h3ckman/forge-ios#260); the basis of Baseline: conventions ([plan](../plans/done/ui-overhaul/phase-0/conventions.md)) and of forge-ios `docs/conventions/swiftui.md` · **Updated:** 2026-12-16 · **Part of:** [the UI overhaul](../plans/done/ui-overhaul/README.md)

**Question:** which conventions does Apple teach for structuring a SwiftUI app (stacks, lists, cards, navigation, editing, data flow, theming, accessibility), and where does Thingforge's code depart from them?

**Method:** three read-only passes on 2026-12-15: Apple's tutorial sites (read through their DocC JSON), six of Apple's sample projects (Scrumdinger's steps in SwiftUI, Today's list view in UIKit), and forge-ios at the head of Baseline: themes and patterns (`6d4f818`).

**Answer in short:** our shells, task sheets, the shape of our style protocols, per-item colors and data flow in the Gallery already follow Apple, in today's APIs. The departures were cards (one surface drawn four ways), lists drawn by hand, routes typed as a bare `String` or `Int`, styles that didn't read their configuration and environment, and the app's code from before the kit. The review against Apple's guidelines (h3ckman/forge-ios#260) qualified the verdicts below, and its fixes closed all but the app's code, which waits for Phase 1. The conventions below are what forge-ios now follows; the work is [Baseline: conventions](../plans/done/ui-overhaul/phase-0/conventions.md).

## Sources
| Source | State | Use |
|---|---|---|
| [Develop in Swift](https://developer.apple.com/tutorials/develop-in-swift) | Maintained; mentions Liquid Glass and coding agents, but doesn't teach the glass API (see the glass sources below) | Our first reference for today's SwiftUI |
| [App Dev Training](https://developer.apple.com/tutorials/app-dev-training) | Xcode 16, iOS 18. Scrumdinger is revised: `@Observable`, SwiftData, and its colors, timer and transcription in local packages (ThemeKit, TimerKit, TranscriptionKit) | Scrumdinger (SwiftUI) and Today (UIKit lists): the patterns, not every spelling |
| [SwiftUI tutorials](https://developer.apple.com/tutorials/swiftui) (Landmarks) | Apple's banner: no longer demonstrates current SwiftUI or Xcode practice | History only |
| API documentation and the [HIG](https://developer.apple.com/design/human-interface-guidelines) | Current | Spellings, deprecations and design rules |
| Apple's current apps | Current | Evidence of practice, the third source after the SwiftUI documentation and the HIG (forge-ios rule 52). Alex's reference screenshots are private: cite them by app and screen in words, never the file |

Reading the tutorials with tools: the pages render in the browser, so a plain fetch gets only the title. The content is DocC JSON at `https://developer.apple.com/tutorials/data/tutorials/app-dev-training/<chapter>.json`. API pages also come as Markdown at `https://developer.apple.com/documentation/<framework>/<symbol>.md`, the cheapest exact form ([`docs-mcp-servers.md`](docs-mcp-servers.md), 2026-12-17).

Licence: Apple's sample code is MIT-licensed (keep its notice if code is ever copied). We take patterns, not code (D-23).

## The conventions, topic by topic
### Files and previews
- One type per file, named after it; views are named `…View`. Extensions go in `Type+Purpose.swift` (`DailyScrum+Sample`, `Date+Today`). A `Models` folder; views at the root or in feature folders. ([Navigating the sample project](https://developer.apple.com/tutorials/app-dev-training/navigating-the-sample-project))
- Sample data is a static on the model (`static let sampleData`), kept out of the shipped app.
- Every view has a `#Preview`. Bindings come from `@Previewable @State`; stores come from a `PreviewModifier` exposed as a trait (`#Preview(traits: .dailyScrumsSampleData)`); a pushed view's preview wraps it in a `NavigationStack`.
- Spacing constants live in one place (the tutorials' `Design.swift`; ours is ForgeTokens).

### Stacks and layout
- `.leading` and `.trailing`, never left and right; `Spacer()` pushes groups apart; a bare `.padding()` takes the platform default, and edge sets only for exceptions. ([Using stacks to arrange views](https://developer.apple.com/tutorials/app-dev-training/using-stacks-to-arrange-views))
- Modifiers on a container apply to its children (`HStack { … }.font(.caption)`); modifier order matters.

### Lists
- `List` over `Identifiable` data (`let id: UUID` with a defaulted initializer), `Section`s, rows of `Label` and value, `.listRowBackground(_:)` for a row's color, `.onDelete`, and `ContentUnavailableView` for empty states. ([Displaying data in a list](https://developer.apple.com/tutorials/app-dev-training/displaying-data-in-a-list))

### Cards
- Scrumdinger's `CardView` is plain content: a `VStack` of a headline and `Label`s, padded, with no background of its own. The list row gives it its color (`.listRowBackground(scrum.theme.mainColor)`). ([Creating a card view](https://developer.apple.com/tutorials/app-dev-training/creating-a-card-view))
- Variants are styles on native protocols with a static short form: `TrailingIconLabelStyle: LabelStyle`, used as `.labelStyle(.trailingIcon)` through `extension LabelStyle where Self == TrailingIconLabelStyle`.
- Develop in Swift draws a card outside a list as content with `.background(.tint, in: RoundedRectangle(cornerRadius: 12))`.
- SwiftUI has no card container. Its only card API is tvOS's `CardButtonStyle`: a tappable card is a button style.

### Navigation and sheets
- `NavigationStack` at the root; the pushed view sets its title. Two columns are `NavigationSplitView` with a placeholder detail. Apple's tutorials teach destination links ([Creating a navigation hierarchy](https://developer.apple.com/tutorials/app-dev-training/creating-a-navigation-hierarchy), Develop in Swift's [Navigate sample data](https://developer.apple.com/tutorials/develop-in-swift/navigate-sample-data)). Value-based links (`NavigationLink(value:)` with [`navigationDestination(for:)`](https://developer.apple.com/documentation/swiftui/view/navigationdestination(for:destination:))) are our own rule, for deep links, restoration and the router. A route is the model, a typed id or a route enum, never a bare `String` or `Int`, since destinations match by the pushed value's type.
- Toolbars use semantic placements: `.cancellationAction`, `.confirmationAction`, `.primaryAction`. ([ToolbarItemPlacement](https://developer.apple.com/documentation/swiftui/toolbaritemplacement), Develop in Swift's [Create, update, and delete data](https://developer.apple.com/tutorials/develop-in-swift/create-update-and-delete-data))
- A sheet is its own view: it owns its `NavigationStack`, its title and its close and confirm buttons, and dismisses with `@Environment(\.dismiss)`. The presenter owns whether it's shown and the data it's given, with `.sheet(item:)` and `.alert(_:item:)` for an optional model; a confirmation dialog takes a Bool with `presenting:`. ([Updating app data](https://developer.apple.com/tutorials/app-dev-training/updating-app-data), which moves the sheet out of the presenter that [Creating the edit view](https://developer.apple.com/tutorials/app-dev-training/creating-the-edit-view) built it in; the [ButtonRole.close](https://developer.apple.com/documentation/swiftui/buttonrole/close) and [confirm](https://developer.apple.com/documentation/swiftui/buttonrole/confirm) examples)
- Swipe to dismiss stays on, and asks when there are changes: [`dismissalConfirmationDialog`](https://developer.apple.com/documentation/swiftui/view/dismissalconfirmationdialog(_:shouldpresent:actions:)) (iOS 27), as the [HIG](https://developer.apple.com/design/human-interface-guidelines/sheets) says. `.interactiveDismissDisabled()` only while saving, or for a first launch that must end with its button.

### Editing
- `Form` with `Section`s adapts its controls to the platform. A model property bridges types for a control (`lengthInMinutesAsDouble` for a `Slider`).
- Edit a copy and commit on Done (Scrumdinger's `editingScrum`, Today's `workingReminder`); Develop in Swift edits a SwiftData model directly through `@Bindable` and deletes an unsaved new item on Cancel. ([Passing data with bindings](https://developer.apple.com/tutorials/app-dev-training/passing-data-with-bindings))
- A picker of a model's options is its own view with a `@Binding`, `.pickerStyle(.navigationLink)`.

### Data flow
- One source of truth per value: `@State private` where it's owned, `@Binding` for a child that writes, a plain `let` for one that reads. ([Managing data flow between views](https://developer.apple.com/tutorials/app-dev-training/managing-data-flow-between-views))
- Reference models are `@Observable` classes owned by `@State` in their owner (often the `App`), passed with `.environment(_:)` and read with `@Environment(Model.self)`; children write through `@Bindable`. ([Making classes observable](https://developer.apple.com/tutorials/app-dev-training/making-classes-observable))
- Errors that need an answer: [`.alert(error:actions:message:)`](https://developer.apple.com/documentation/swiftui/view/alert(error:actions:message:)) with a `LocalizedError`. Scrumdinger's `Identifiable` wrapper shown with `.sheet(item:)` ([Handling errors](https://developer.apple.com/tutorials/app-dev-training/handling-errors)) is the older way.

### Theming
- The app's tint is the `AccentColor` asset, read as `.tint`.
- Scrumdinger's `Theme` is not an app theme. It's a per-item color: a `String`, `CaseIterable`, `Identifiable`, `Codable` enum whose raw values name 16 color sets in the ThemeKit package (`Color(rawValue, bundle: .module)`), each with a black or white contrast color for text on it. The colors are fixed in both appearances. Its contrast color is named `accentColor`, which reads like SwiftUI's tint: a name to avoid.
- Today's UIKit colors are named asset colors with light and dark variants, prefixed with the app's name and a role (`TodayPrimaryTint`).

### Accessibility
- From the first lesson: a group summarized with `.accessibilityElement(children: .ignore)` plus a label and value; label-and-value rows combined (`children: .combine`); card titles with `.accessibilityAddTraits(.isHeader)`; spoken units ("10 minute meeting"); labels on icon-only buttons; a slider's value spoken, its visible duplicate hidden. Contrast at least 4.5:1 in both appearances; text scales and layouts reflow.

### UIKit lists (Today)
- [Adopting collection views](https://developer.apple.com/tutorials/app-dev-training/adopting-collection-views): separate the data, the layout and the presentation. A list-style compositional layout; a diffable data source whose items are IDs; cells from a `CellRegistration`.
- A cell is three things: a content configuration (`defaultContentConfiguration()`, changed and assigned back), a background configuration (a preset matching its container, `listPlainCell` or `listGroupedCell`, then single values such as `cornerRadius`), and its configuration state (selected, highlighted). Updates are new snapshots, applied and animated by the system.
- Large view controllers split into `+DataSource`, `+Actions`, `+Row` and `+Section` files.

## Spellings Apple now flags
Apple's documentation marks these as deprecated, but most are soft deprecations (`deprecated: 100000` in the SDK) that the compiler doesn't flag, so forge-ios's spelling lint (`SourceLintTests`) is what catches them: `foregroundColor` (use `foregroundStyle`), SwiftUI's view modifier `cornerRadius` (use `clipShape`; Swift Charts' own `cornerRadius` on marks such as `BarMark` and `SectorMark` is current), `Section(header:)` (use `Section("…")`), `navigationBarTrailing` and `navigationBarLeading` (use `topBarTrailing` and `topBarLeading`). The tutorials still use some of them, and destination-based `NavigationLink(destination:)`, which Apple hasn't deprecated (only its `isActive:` and `tag:selection:` forms are); value-based links are our rule. `PreviewProvider` is deprecated from iOS 27.0; `ObservableObject` isn't deprecated, and avoiding it is our rule.

## Tutorial shortcuts not to copy
- Sample data read by the shipped app's root (Scrumdinger) or behind `#if DEBUG` (Today), which a release build drops.
- Cells that look rows up by index, and titles as item identifiers (not unique).
- Mutable `static var` sample data, which Swift 6's concurrency checking rejects.
- Using a package's members without importing it.

## Where Thingforge stands (forge-ios at `6d4f818`, updated after the review's fixes, h3ckman/forge-ios#260)
| Topic | Verdict |
|---|---|
| Shells, typed routes, `navigationDestination(for:)` | Follows since h3ckman/forge-ios#267; before it, 14 stacks routed on a bare `String` or `Int` (#260, 1.2) |
| The kit's `TaskSheet` (own stack, close and confirm roles, draft saved on confirm, asks before discarding) | Follows: a sheet is its own view (above) |
| About two dozen styles with short forms | Follows in shape; their use of the configuration and environment was fixed in h3ckman/forge-ios#270 and #268 (#260, 4.4–4.6) |
| The Gallery's data flow; `IdentityColor` (the `Theme` shape) | Follows |
| Today's APIs (no `foregroundColor`, `NavigationLink(destination:)`, `PreviewProvider`, `ObservableObject`) | Follows. The five `.cornerRadius` left are Swift Charts' own modifier, which is current; 28 destination links remain, against our rule rather than a deprecation (audit, h3ckman/forge-ios#255) |
| Cards: one surface drawn four ways | Fixed: Apple's two containers (UO-1 in [the main plan](../plans/done/ui-overhaul/00-phase-0.md), h3ckman/forge-ios#254) |
| Lists drawn by hand (Browse's list mode, `CardRow`, `.linkRow`) | Fixed: they're `List`s (h3ckman/forge-ios#254, #261) |
| `RowsCard` | Not a departure: rule 51's card exception, built on `Group(subviews:)` (h3ckman/forge-ios#258) |
| The app: 12 singletons held in `@State`, its own card, text-button sheets | Departs |
| The Search tab: the Gallery uses Apple's search role, the app an ordinary tab | Decided in Baseline: conventions (UO-5) |

## Further references to add as they're checked
- Apple's sample code for the iOS 26 design: [Landmarks: Building an app with Liquid Glass](https://developer.apple.com/documentation/swiftui/landmarks-building-an-app-with-liquid-glass) ships, marked iOS 27, and other current sample apps.
- Apple's glass sources, since Develop in Swift teaches no glass API: [Adopting Liquid Glass](https://developer.apple.com/documentation/technologyoverviews/adopting-liquid-glass), [Applying Liquid Glass to custom views](https://developer.apple.com/documentation/swiftui/applying-liquid-glass-to-custom-views) and WWDC25's [Meet Liquid Glass](https://developer.apple.com/videos/play/wwdc2025/219/).
- The HIG pages behind our rules: tab bars, sheets, materials, lists and tables.
- A private umbrella repo of Apple's samples (Alex, later), so sessions can read them by path.
