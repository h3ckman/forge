# Research: what Apple's tutorials teach about building an iOS app

**Status:** Finished research, 2026-12-15; the basis of Phase 0c's conventions pass ([plan](../plans/polish/phase-0/conventions.md)) and of forge-ios `docs/swiftui-conventions.md` · **Updated:** 2026-12-15 · **Part of:** [the polish pass](../plans/polish/README.md)

**Question:** which conventions does Apple teach for structuring a SwiftUI app (stacks, lists, cards, navigation, editing, data flow, theming, accessibility), and where does Thingforge's code depart from them?

**Method:** three read-only passes on 2026-12-15: Apple's tutorial sites (read through their DocC JSON), six of Apple's sample projects (Scrumdinger's steps in SwiftUI, Today's list view in UIKit), and forge-ios at 0b's head (`6d4f818`).

**Answer in short:** our shells, navigation, task sheets, style protocols, per-item colors and data flow in the Gallery already follow Apple, in today's APIs. The departures are cards (one surface drawn four ways), lists drawn by hand, and the app's code from before the kit. The conventions below are what forge-ios now follows; the work is [Phase 0c](../plans/polish/phase-0/conventions.md).

## Sources
| Source | State | Use |
|---|---|---|
| [Develop in Swift](https://developer.apple.com/tutorials/develop-in-swift) | Maintained; mentions Liquid Glass and coding agents | Our first reference for today's SwiftUI |
| [App Dev Training](https://developer.apple.com/tutorials/app-dev-training) | Xcode 16, iOS 18. Scrumdinger is revised: `@Observable`, SwiftData, and its colors, timer and transcription in local packages (ThemeKit, TimerKit, TranscriptionKit) | Scrumdinger (SwiftUI) and Today (UIKit lists): the patterns, not every spelling |
| [SwiftUI tutorials](https://developer.apple.com/tutorials/swiftui) (Landmarks) | Apple's banner: no longer demonstrates current SwiftUI or Xcode practice | History only |
| API documentation and the [HIG](https://developer.apple.com/design/human-interface-guidelines) | Current | Spellings, deprecations and design rules |

Reading the tutorials with tools: the pages render in the browser, so a plain fetch gets only the title. The content is DocC JSON at `https://developer.apple.com/tutorials/data/tutorials/app-dev-training/<chapter>.json`.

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
- `NavigationStack` at the root; the pushed view sets its title. Two columns are `NavigationSplitView` with a placeholder detail. Data-driven links (`NavigationLink(value:)` with `navigationDestination(for:)`) for anything beyond a single list. ([Creating a navigation hierarchy](https://developer.apple.com/tutorials/app-dev-training/creating-a-navigation-hierarchy))
- Toolbars use semantic placements: `.cancellationAction`, `.confirmationAction`, `.primaryAction`. ([Working with toolbars](https://developer.apple.com/tutorials/app-dev-training/working-with-toolbars))
- The presenter owns the sheet's `NavigationStack`, its title and its Cancel and Done; the sheet dismisses with `@Environment(\.dismiss)`. `.sheet(item:)` for an optional model; `.interactiveDismissDisabled()` while creating something. ([Creating the edit view](https://developer.apple.com/tutorials/app-dev-training/creating-the-edit-view))

### Editing
- `Form` with `Section`s adapts its controls to the platform. A model property bridges types for a control (`lengthInMinutesAsDouble` for a `Slider`).
- Edit a copy and commit on Done (Scrumdinger's `editingScrum`, Today's `workingReminder`); Develop in Swift edits a SwiftData model directly through `@Bindable` and deletes an unsaved new item on Cancel. ([Passing data with bindings](https://developer.apple.com/tutorials/app-dev-training/passing-data-with-bindings))
- A picker of a model's options is its own view with a `@Binding`, `.pickerStyle(.navigationLink)`.

### Data flow
- One source of truth per value: `@State private` where it's owned, `@Binding` for a child that writes, a plain `let` for one that reads. ([Managing data flow between views](https://developer.apple.com/tutorials/app-dev-training/managing-data-flow-between-views))
- Reference models are `@Observable` classes owned by `@State` in their owner (often the `App`), passed with `.environment(_:)` and read with `@Environment(Model.self)`; children write through `@Bindable`. ([Making classes observable](https://developer.apple.com/tutorials/app-dev-training/making-classes-observable))
- Errors are an `Identifiable` wrapper shown with `.sheet(item:)`. ([Handling errors](https://developer.apple.com/tutorials/app-dev-training/handling-errors))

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
Apple's documentation marks these as deprecated: `foregroundColor` (use `foregroundStyle`), SwiftUI's view modifier `cornerRadius` (use `clipShape`; Swift Charts' own `cornerRadius` on marks such as `BarMark` and `SectorMark` is current), `Section(header:)` (use `Section("…")`), `navigationBarTrailing` and `navigationBarLeading` (use `topBarTrailing` and `topBarLeading`). The tutorials still use some of them, and destination-based `NavigationLink(destination:)`, which Apple hasn't deprecated (only its `isActive:` and `tag:selection:` forms are); value-based links are our rule.

## Tutorial shortcuts not to copy
- Sample data read by the shipped app's root (Scrumdinger) or behind `#if DEBUG` (Today), which a release build drops.
- Cells that look rows up by index, and titles as item identifiers (not unique).
- Mutable `static var` sample data, which Swift 6's concurrency checking rejects.
- Using a package's members without importing it.

## Where Thingforge stands (forge-ios at `6d4f818`)
| Topic | Verdict |
|---|---|
| Shells, typed routes, `navigationDestination(for:)` | Follows |
| The kit's `TaskSheet` (own stack, close and confirm roles, draft saved on confirm, asks before discarding) | Follows |
| About two dozen styles with short forms | Follows |
| The Gallery's data flow; `IdentityColor` (the `Theme` shape) | Follows |
| Today's APIs (no `foregroundColor`, `NavigationLink(destination:)`, `PreviewProvider`, `ObservableObject`) | Follows. The five `.cornerRadius` left are Swift Charts' own modifier, which is current; 28 destination links remain, against our rule rather than a deprecation (audit, h3ckman/forge-ios#255) |
| Cards: one surface drawn four ways | Departs; Phase 0c decision C1 |
| Lists drawn by hand (Browse's list mode, `RowsCard`, `CardRow`, `.linkRow`) | Departs |
| The app: 12 singletons held in `@State`, its own card, text-button sheets | Departs |
| The Search tab: the Gallery uses Apple's search role, the app an ordinary tab | Decided in 0c (C5) |

## Further references to add as they're checked
- Apple's sample code for the iOS 26 design (Landmarks rebuilt with Liquid Glass, if it ships as sample code) and other current sample apps.
- The HIG pages behind our rules: tab bars, sheets, materials, lists and tables.
- A private umbrella repo of Apple's samples (Alex, later), so sessions can read them by path.
