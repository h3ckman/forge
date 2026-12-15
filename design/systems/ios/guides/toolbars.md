# Toolbars

Rows of controls at the bottom of a page or above the keyboard, for the tools that act on what's on screen.

**SwiftUI:** `.toolbar` with `ToolbarItem` and `ToolbarItemGroup` at `.bottomBar` and `.keyboard`, `ToolbarSpacer(.flexible | .fixed, placement:)`, `DefaultToolbarItem(kind: .search, placement: .bottomBar)`, `ToolbarOverflowMenu` and `.visibilityPriority` (iOS 27), `.toolbarVisibility(.hidden, for: .tabBar)`; iOS 27.1's vertical bar: `.toolbarVerticalBehavior`, `.toolbarVerticalCompressionBehavior`, `.axisBehavior`. **UIKit:** `toolbarItems` with `UINavigationController.setToolbarHidden(_:animated:)`, `UIBarButtonItem.flexibleSpace()` and `.fixedSpace()`, `visibilityPriority` (iOS 27), `hidesBottomBarWhenPushed`, an `inputAccessoryView` for the keyboard. **Roles:** `text-primary` (item symbols and labels, monochrome by default), `tint` (the one prominent action), `destructive` (destructive menu items only).

## When to use
- **A bottom bar** holds the page's tools when the page has no tab bar under it: an editor, a long picker, a pushed page with its own actions. Tab roots keep the tab bar; they don't add a bottom toolbar above it.
- **Editors take over the bottom** (pattern catalog §1): the plate, Measure and the generators hide the tab bar and put their mode strip, tools or tray there. Push them with `.toolbarVisibility(.hidden, for: .tabBar)`, or present them with `fullScreenCover`.
- **Search at the bottom** for long lists without a tab bar (convention 8): `DefaultToolbarItem(kind: .search, placement: .bottomBar)` beside the page's own items (`search.md`).
- **Select mode** (convention 15): the bottom actions (Move, Share, Delete) appear with Select and wake when something is selected; the title becomes the count.
- **A floating add button** (one tinted circle for the main create action) is a bottom item with `.buttonStyle(.glassProminent)`. Sparingly, and never on tab roots.
- **A keyboard toolbar** for what typing needs: units, "Next field", a degree sign, Done for a number pad.
- **Three groups at most** (HIG); group by function and keep labelled buttons apart with a fixed spacer, so their labels don't run together.
- Use the system's symbols without borders; the capsule is the container. Text only for actions symbols don't say well ("Edit").
- Not for navigation between sections (the tab bar) or for status (the navigation bar's subtitle, convention 13, or the tab bar's accessory).

## How it works
- **Bottom bar:** items float in glass capsules above the bottom edge, over the content; there's no bar background. Each `ToolbarItem`, or the items of one `ToolbarItemGroup`, shares a capsule. `ToolbarSpacer(.flexible, placement: .bottomBar)` pushes groups apart (a leading group, a trailing group); `ToolbarSpacer(.fixed, placement: .bottomBar)` separates two capsules that stay close.
- **Search in the bottom bar:** the default search item is the leading-most bottom item; `DefaultToolbarItem` moves it among the others. `.searchToolbarBehavior(.minimize)` shows it as a button until tapped.
- **Overflow:** when the bar runs out of room, items move into a "…" menu. iOS 27 lets you choose who moves first: `.visibilityPriority(.low)` for secondary actions, `.high` for those that must stay. `ToolbarOverflowMenu` (or `.toolbarOverflowMenu`) puts actions in the overflow menu always; on iOS that's the navigation bar's overflow. Don't build your own "…" menu when the overflow will do; do build a More menu for a known set of secondary actions.
- **Minimizing:** in iOS 27.2 the bottom toolbar doesn't minimize on scroll. `toolbarMinimizationBehavior` supports only the navigation bar (`navigation-bars.md`); the tab bar has its own (`tab-bars.md`); bottom search collapses with `.searchToolbarBehavior(.minimize)`.
- **Keyboard toolbar:** `ToolbarItemGroup(placement: .keyboard)` shows above the keyboard while a field in the page is focused, and goes with the keyboard.
- **The vertical bar (iOS 27.1):** on some devices and states the system can host the tab bar and the toolbar items together in a vertical bar along one side, and turns the status bar to match. The system decides when (by device, locale and size class); `@Environment(\.toolbarVerticalEdge)` says which side it prefers, or `nil` where there's never one. `.axisBehavior(.horizontalOnly)` keeps an item out of it (it's hidden when only a vertical bar is showing); `.verticalPreferred` puts it there when both exist. `.toolbarVerticalCompressionBehavior(.prefersToolbarItems | .prefersTabBar)` says what shrinks first. `.toolbarVerticalBehavior(.disabled)` opts a screen out: only for layouts that need horizontal bars (a full-screen player, a non-scrolling control panel), and as a stable choice, not one that flips with state.
- **iPhone and iPad:** on iPad the same items may sit in the top bar's centre or trailing area, and the system adds the overflow menu as the window narrows. Size classes decide, not the device.

## How it appears and leaves
- A bottom bar slides up with its page and leaves with it. When an editor hides the tab bar, the tab bar slides away as the editor's bar arrives, and comes back on the way out.
- Items changing (entering select mode, switching an editor's mode) morph between capsules: glass splits and merges rather than popping.
- The keyboard toolbar rises and falls with the keyboard, on its curve.
- **Haptic:** none of its own. Buttons in it play none; a tool that snaps (a mode strip settling) can use `.sensoryFeedback(.selection, trigger:)`.
- **Reduce Motion:** morphs become cross-fades; slides stay short. Nothing to add.

## Accessibility
- Every item needs a text label, even if only the symbol shows: VoiceOver reads it, and the Large Content Viewer shows it when someone long-presses an item at accessibility text sizes (bar items don't grow with Dynamic Type).
- Items keep 44-point hit targets inside shared capsules. Don't squeeze in more items to fit; let them overflow.
- Disabled items stay in place, dimmed (convention 15's bottom actions before a selection), so the layout doesn't jump.
- Glass legibility over busy content (renders, the camera): check light and dark, Reduce Transparency (frostier glass) and Increase Contrast (borders). The system draws both; never add your own backing.
- Full Keyboard Access reaches every item in order, leading to trailing.

## SwiftUI and UIKit
A pushed list with bottom tools and search among them, the tab bar hidden while it shows:

```swift
import SwiftUI

struct FilamentPickerExample: View {
    @State private var query = ""
    private let filaments = ["PLA+", "PETG", "TPU 95A", "ASA"]

    var body: some View {
        NavigationStack {
            List(filaments, id: \.self) { Text($0) }
                .navigationTitle("Filaments")
                .searchable(text: $query)
                .toolbar {
                    ToolbarItem(placement: .bottomBar) {
                        Button("Sort", systemImage: "arrow.up.arrow.down") { }
                    }
                    DefaultToolbarItem(kind: .search, placement: .bottomBar)
                    ToolbarSpacer(.flexible, placement: .bottomBar)
                    ToolbarItem(placement: .bottomBar) {
                        Button("Add Filament", systemImage: "plus") { }
                            .buttonStyle(.glassProminent)
                    }
                }
                .toolbarVisibility(.hidden, for: .tabBar)
        }
    }
}
```

Select mode: the bottom actions wake with a selection, Delete is pushed to the trailing end, and iOS 27's priorities and overflow:

```swift
import SwiftUI

struct LibrarySelectExample: View {
    @State private var selection = Set<String>()
    @State private var editMode = EditMode.active
    private let models = ["Arches", "Tower", "Lid", "Knob"]

    var body: some View {
        NavigationStack {
            List(models, id: \.self, selection: $selection) { Text($0) }
                .environment(\.editMode, $editMode)
                .navigationTitle(selection.isEmpty ? "Select Models" : "\(selection.count) Selected")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItemGroup(placement: .bottomBar) {
                        Button("Share", systemImage: "square.and.arrow.up") { }
                            .disabled(selection.isEmpty)
                        Button("Move", systemImage: "folder") { }
                            .disabled(selection.isEmpty)
                    }
                    .visibilityPriority(.high)
                    ToolbarSpacer(.flexible, placement: .bottomBar)
                    ToolbarItem(placement: .bottomBar) {
                        Button("Delete", systemImage: "trash", role: .destructive) { }
                            .disabled(selection.isEmpty)
                    }
                    ToolbarOverflowMenu {
                        Button("Duplicate", systemImage: "plus.square.on.square") { }
                        Button("Export as 3MF", systemImage: "arrow.down.doc") { }
                    }
                }
        }
    }
}
```

A keyboard toolbar for a number field:

```swift
import SwiftUI

struct NozzleTemperatureExample: View {
    @State private var temperature = 205
    @FocusState private var editing: Bool

    var body: some View {
        Form {
            TextField("Nozzle", value: $temperature, format: .number)
                .keyboardType(.numberPad)
                .focused($editing)
        }
        .toolbar {
            ToolbarItem(placement: .keyboard) {
                Text("°C")
                    .foregroundStyle(.secondary)
            }
            ToolbarSpacer(.flexible, placement: .keyboard)
            ToolbarItem(placement: .keyboard) {
                Button("Done") { editing = false }
            }
        }
    }
}
```

iOS 27.1's vertical bar: an editor that keeps its tools over the tab bar, and a control that stays horizontal:

```swift
import SwiftUI

struct PlateToolsExample: View {
    @Environment(\.toolbarVerticalEdge) private var verticalEdge
    @State private var showsGrid = true

    var body: some View {
        NavigationStack {
            Text(verticalEdge == nil ? "No vertical bar here" : "Vertical bar available")
                .navigationTitle("Plate")
                .toolbar {
                    ToolbarItemGroup(placement: .bottomBar) {
                        Button("Move", systemImage: "arrow.up.and.down.and.arrow.left.and.right") { }
                        Button("Rotate", systemImage: "rotate.3d") { }
                        Button("Scale", systemImage: "arrow.up.left.and.arrow.down.right") { }
                    }
                    .axisBehavior(.verticalPreferred)
                    ToolbarItem(placement: .primaryAction) {
                        Toggle("Grid", systemImage: "grid", isOn: $showsGrid)
                    }
                    .axisBehavior(.horizontalOnly)
                }
                .toolbarVerticalCompressionBehavior(.prefersToolbarItems)
        }
    }
}
```

UIKit: bottom items with spacing and priorities, an editor that hides the tab bar, and a keyboard accessory:

```swift
import UIKit

final class FilamentToolbarViewController: UIViewController {
    private let temperatureField = UITextField()

    init() {
        super.init(nibName: nil, bundle: nil)
        hidesBottomBarWhenPushed = true
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    override func viewDidLoad() {
        super.viewDidLoad()
        let sort = UIBarButtonItem(title: "Sort", image: UIImage(systemName: "arrow.up.arrow.down"), primaryAction: UIAction { _ in })
        sort.visibilityPriority = .low
        let add = UIBarButtonItem(title: "Add Filament", image: UIImage(systemName: "plus"), primaryAction: UIAction { _ in })
        add.style = .prominent
        toolbarItems = [sort, .flexibleSpace(), add]

        let accessory = UIToolbar()
        accessory.items = [.flexibleSpace(), UIBarButtonItem(systemItem: .done, primaryAction: UIAction { [weak self] _ in
            self?.temperatureField.resignFirstResponder()
        })]
        accessory.sizeToFit()
        temperatureField.keyboardType = .numberPad
        temperatureField.inputAccessoryView = accessory
        view.addSubview(temperatureField)
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setToolbarHidden(false, animated: animated)
    }
}
```
