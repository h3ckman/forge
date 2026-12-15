# Lists

A vertical column of rows, grouped into sections, for browsing items, drilling into detail, and changing settings.

**SwiftUI:** `List` with `Section { } header: { } footer: { }`, styled with `.listStyle(.insetGrouped)`, `.plain`, `.grouped` or `.sidebar`; `Form` for settings (an inset grouped list). **UIKit:** `UICollectionView` with `UICollectionLayoutListConfiguration` (`UITableView` for older code). **Roles:** `background` (behind grouped lists), `surface` (the grouped cards), `separator` (between rows), `text-primary` (row titles), `text-secondary` (values, subtitles, footers), `text-tertiary` (chevrons and ↗), `tint` (links and selected rows), `destructive` (Delete).

## When to use
- **Inset grouped** (`.insetGrouped`, and every `Form`): settings, a printer's details, any page of labelled values and controls. The settings drill-down uses it at every level.
- **Plain** (`.plain`): a long, uniform collection of one kind of thing: prints, models, filaments. Rows run edge to edge; section headers stick while scrolling.
- **Grouped** (`.grouped`): rarely; sections edge to edge with grouped spacing. Prefer inset grouped.
- **Sidebar** (`.sidebar`): the leading column of a `NavigationSplitView` on iPad and in wide windows, with collapsible sections. Not for content.
- Not for a grid of pictures (use a `LazyVGrid`) or a single block of text.
- **Row accessories (convention 9):** a › chevron for a row that opens a page in the app; ↗ for a row that leaves the app (Fluidd, a website, Settings); nothing for a read-only value.
- **Icon tiles:** coloured tiles mark settings sections and things with an identity (printers, connectors, materials). Generic actions get a flat symbol in one colour.
- **Every toggle in a list is explained** by its section footer or a line under the row (convention 10).
- **Select mode (convention 15):** the title becomes the count, and the bottom actions enable once something is selected.
- **Loading keeps the layout (convention 12):** a spinner in the row or the section, then the result in the same place.

## How it works
- **Sections:** an optional header above (short, in the system's header style), rows, and an optional footer below (explanations, in secondary text). In inset grouped lists, each section's rows sit on one rounded card.
- **Rows:** a leading icon or tile, a title, an optional subtitle, and a trailing accessory: a value in secondary text, a chevron, ↗, a toggle, a menu picker, or a checkmark for the chosen option. `NavigationLink` adds the chevron itself; `LabeledContent` lays out a title with a trailing value.
- **Swipe actions:** swipe left for trailing actions (Delete last, in red, and a full swipe performs the first); swipe right for leading actions (Pin, Mark as Printed). Only one row shows its actions at a time, and scrolling closes them. Every swipe action is also in the row's context menu or the edit mode, because swipes are hidden.
- **Edit mode:** `EditButton` (or the `editMode` environment) shows delete and reorder handles. With `List(selection:)`, edit mode becomes select mode: checkmark circles lead each row, the title shows the count, and the bottom bar's actions enable with a selection.
- **Section index:** in long, alphabetical plain lists, a column of letters on the trailing edge jumps between sections. Give each section `.sectionIndexLabel("A")` and the list `.listSectionIndexVisibility(.visible)` (iOS 26).
- **Pull to refresh:** `.refreshable` adds the spinner at the top; the list waits for your `async` work and settles back.
- **The system draws:** row heights, insets, separators (which start under the text, not the icon), the cards, chevrons, the checkmark circles, the index, the refresh spinner, highlights on tap, and the selected row in a sidebar.
- **iPhone and iPad:** the same list adapts. In a wide window an inset grouped list gets wider margins; a sidebar list sits in a split view's leading column and keeps its selection highlighted. A list that pushes on iPhone selects into the detail column on iPad (`List(selection:)` in `NavigationSplitView`).
- **iOS 27 additions:** `.reorderable()` with `.reorderContainer(for:move:)` for drag-to-reorder across containers, `swipeActions(edge:allowsFullSwipe:content:onPresentationChanged:)` to react when a row's actions open, and `swipeActionsContainer()` for swipe actions in a `ScrollView` of rows (a `List` coordinates them already).

## How it appears and leaves
- **Pushing:** tapping a chevron row highlights it and the next page slides in from the trailing edge; the row unhighlights as you come back. In a split view the detail column changes in place.
- **Inserting and deleting:** rows slide and fade into place on the system's spring when the data changes inside `withAnimation`. A full swipe stretches the red action across the row before the row collapses.
- **Edit mode:** the selection circles and handles slide in from the edges; the bottom bar's actions appear as the tab bar steps aside.
- **Refresh:** the spinner appears as you pull, holds while the work runs, and the list settles back on a spring.
- **Haptic:** the system plays a light tick when a pull crosses the refresh threshold, when a full swipe commits, and when a reordered row is picked up and dropped. Don't add your own.
- **Reduce Motion:** pushes and insertions cross-fade instead of sliding; swipes and refresh keep their direct tracking of the finger.

## Accessibility
- VoiceOver reads a row as one element: its title, value and kind ("button", "link"). Combine custom rows with `.accessibilityElement(children: .combine)`. Mark section headers with `.accessibilityAddTraits(.isHeader)` if they're custom.
- Swipe actions appear in the VoiceOver actions rotor. Add `.accessibilityAction` for anything only a gesture reaches.
- The ↗ symbol is decorative: say "Opens in Fluidd" in the row's hint, or use `Link`, which VoiceOver reads as a link.
- Rows are at least 44 points tall and grow with Dynamic Type. At accessibility sizes, `LabeledContent` stacks the value under the title; don't truncate titles.
- Icon tiles carry meaning by their symbol and the row's title, never by colour alone.
- Increase Contrast darkens separators and secondary text; Reduce Transparency makes the bars over a list solid. Both are automatic with system colours and our roles.

## SwiftUI and UIKit
A settings page in an inset grouped form: icon tiles, chevrons, a value, a toggle explained by its footer, and a row that leaves the app:

```swift
import SwiftUI

struct PrinterSettingsListExample: View {
    @State private var notifyWhenDone = true
    private let fluiddURL = URL(string: "http://printer.local")!

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    NavigationLink {
                        Text("Network")
                    } label: {
                        Label {
                            Text("Network")
                        } icon: {
                            Image(systemName: "wifi.square.fill")
                                .symbolRenderingMode(.palette)
                                .foregroundStyle(.white, .blue)
                                .imageScale(.large)
                        }
                    }
                    LabeledContent("Firmware", value: "Klipper v0.13")
                }

                Section {
                    Toggle(isOn: $notifyWhenDone) {
                        Label {
                            Text("Notify when done")
                        } icon: {
                            Image(systemName: "bell.square.fill")
                                .symbolRenderingMode(.palette)
                                .foregroundStyle(.white, .red)
                                .imageScale(.large)
                        }
                    }
                } footer: {
                    Text("Sends a notification to this iPhone when the printer reports done.")
                }

                Section {
                    Link(destination: fluiddURL) {
                        HStack {
                            Text("Open Fluidd")
                            Spacer()
                            Image(systemName: "arrow.up.right")
                                .foregroundStyle(.tertiary)
                                .accessibilityHidden(true)
                        }
                    }
                    .foregroundStyle(.primary)
                    .accessibilityHint("Opens the printer's web interface")
                } header: {
                    Text("Advanced")
                }
            }
            .navigationTitle("Ender 3 Pro")
        }
    }
}
```

A plain list with swipe actions, pull to refresh, and select mode whose title becomes the count (convention 15):

```swift
import SwiftUI

struct PrintRecord: Identifiable, Hashable {
    let id = UUID()
    var name: String
}

struct PrintHistoryListExample: View {
    @State private var prints = [PrintRecord(name: "Dice tower"), PrintRecord(name: "Cable clip")]
    @State private var selection = Set<PrintRecord.ID>()
    @State private var editMode: EditMode = .inactive

    var body: some View {
        NavigationStack {
            List(selection: $selection) {
                ForEach(prints) { record in
                    NavigationLink(record.name, value: record)
                        .swipeActions(edge: .leading) {
                            Button("Pin", systemImage: "pin") {}
                                .tint(.orange)
                        }
                        .swipeActions {
                            Button("Delete", systemImage: "trash", role: .destructive) {
                                prints.removeAll { $0.id == record.id }
                            }
                        }
                }
                .onDelete { prints.remove(atOffsets: $0) }
                .onMove { prints.move(fromOffsets: $0, toOffset: $1) }
            }
            .listStyle(.plain)
            .refreshable {
                try? await Task.sleep(for: .seconds(1))
            }
            .navigationDestination(for: PrintRecord.self) { Text($0.name) }
            .navigationTitle(editMode.isEditing ? "\(selection.count) Selected" : "Prints")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    EditButton()
                }
                if editMode.isEditing {
                    ToolbarItem(placement: .bottomBar) {
                        Button("Delete", role: .destructive) {
                            prints.removeAll { selection.contains($0.id) }
                            selection.removeAll()
                        }
                        .disabled(selection.isEmpty)
                    }
                }
            }
            .environment(\.editMode, $editMode)
        }
    }
}
```

A long alphabetical list with a section index (iOS 26):

```swift
import SwiftUI

struct FilamentIndexListExample: View {
    private let groups: [(letter: String, names: [String])] = [
        ("A", ["ABS", "ASA"]),
        ("N", ["Nylon"]),
        ("P", ["PETG", "PLA", "PLA+"]),
        ("T", ["TPU"]),
    ]

    var body: some View {
        NavigationStack {
            List {
                ForEach(groups, id: \.letter) { group in
                    Section(group.letter) {
                        ForEach(group.names, id: \.self) { Text($0) }
                    }
                    .sectionIndexLabel(group.letter)
                }
            }
            .listStyle(.plain)
            .listSectionIndexVisibility(.visible)
            .navigationTitle("Filaments")
        }
    }
}
```

A sidebar list in a split view (iPad and wide windows; on iPhone it collapses to a stack):

```swift
import SwiftUI

struct LibrarySidebarExample: View {
    enum Place: String, Hashable, CaseIterable {
        case models = "Models", prints = "Prints", captures = "Captures"
    }
    @State private var place: Place? = .models

    var body: some View {
        NavigationSplitView {
            List(Place.allCases, id: \.self, selection: $place) { item in
                Label(item.rawValue, systemImage: "folder")
            }
            .listStyle(.sidebar)
            .navigationTitle("Library")
        } detail: {
            Text(place?.rawValue ?? "Choose a place")
        }
    }
}
```

UIKit, an inset grouped list with a chevron and a trailing Delete swipe:

```swift
import UIKit

final class PrintsListViewController: UIViewController {
    private var names = ["Dice tower", "Cable clip"]
    private var dataSource: UICollectionViewDiffableDataSource<Int, String>!

    override func viewDidLoad() {
        super.viewDidLoad()
        var config = UICollectionLayoutListConfiguration(appearance: .insetGrouped)
        config.trailingSwipeActionsConfigurationProvider = { [weak self] indexPath in
            let delete = UIContextualAction(style: .destructive, title: "Delete") { _, _, done in
                self?.delete(at: indexPath)
                done(true)
            }
            return UISwipeActionsConfiguration(actions: [delete])
        }
        let layout = UICollectionViewCompositionalLayout.list(using: config)
        let collectionView = UICollectionView(frame: view.bounds, collectionViewLayout: layout)
        collectionView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(collectionView)

        let registration = UICollectionView.CellRegistration<UICollectionViewListCell, String> { cell, _, name in
            var content = cell.defaultContentConfiguration()
            content.text = name
            cell.contentConfiguration = content
            cell.accessories = [.disclosureIndicator()]
        }
        dataSource = UICollectionViewDiffableDataSource(collectionView: collectionView) { view, indexPath, name in
            view.dequeueConfiguredReusableCell(using: registration, for: indexPath, item: name)
        }
        apply()
    }

    private func delete(at indexPath: IndexPath) {
        names.remove(at: indexPath.item)
        apply()
    }

    private func apply() {
        var snapshot = NSDiffableDataSourceSnapshot<Int, String>()
        snapshot.appendSections([0])
        snapshot.appendItems(names)
        dataSource.apply(snapshot)
    }
}
```
