# Pickers

A control that chooses one option from a set, drawn as a menu, a checkmark list, a pushed page, a wheel, a palette or tabs.

**SwiftUI:** `Picker` with `.pickerStyle(.menu)`, `.inline`, `.navigationLink`, `.wheel`, `.palette`, `.segmented` (see [Segmented controls](segmented-controls.md)) or iOS 27's `.tabs`. **UIKit:** `UIButton` with a `UIMenu` and `showsMenuAsPrimaryAction`/`changesSelectionAsPrimaryAction`, `UIPickerView` for wheels, and a `UITableView` checkmark list. **Roles:** `text-primary` (options), `text-secondary` (the current value in a row), `tint` (checkmarks and a menu picker's value), `separator` (between list options).

## When to use
Pick the style by how many options there are and what they need (convention 16):
- **A few options → `.menu` in the row.** The row shows the current value with up-and-down chevrons; tapping opens a menu from it. Slicing presets, materials, units.
- **Options that need explanation → `.navigationLink`.** The row pushes a checkmark list with a footer under the options. Printer model, nozzle size.
- **A short list that should stay visible → `.inline`.** The options are rows of the section, the selected one checked. Use it inside a `Menu` for sort and view options (the checkmark picker in a menu).
- **Visual options → picture cards**, a custom style, not a picker style. Infill pattern, seam.
- **Instant switches → `.segmented`** in content.
- **Switching a page's top-level view from the toolbar → `.tabs`** (iOS 27.0 and later), the way Safari, Books and Journal switch views.
- **Two or three options heading a menu → `.palette`**, a row of segments or icons at the top of the menu (Sort: Added or Printed).
- **`.wheel` only when the options are an ordered run** that people scroll through (hours, a numeric series) and there's room, usually inside an expanding row. Most choices are better as a menu.
- Menus grow from their trigger; destructive items go last, in red; unavailable items stay, dimmed (convention 6).
- Not for actions (a `Menu` of buttons) or for on/off (a toggle).

## How it works
- **`.menu`:** in a `Form` row the label leads and the value trails, in the accent with chevrons. The menu lists the options with a check on the current one. Sections and dividers group long menus; past a dozen options, push a list instead.
- **`.inline`:** each option is a row; the selected one shows a checkmark in the accent. In a `Menu`, it becomes a checkmark group, with an optional title.
- **`.navigationLink`:** the row shows the value and a chevron; the pushed page lists the options with checks and goes back on its own after a choice. Needs a `NavigationStack`.
- **`.wheel`:** a spinning drum with the selection in a highlighted band. It takes a lot of height; give it a row of its own.
- **`.palette`:** in a menu, the options sit side by side as a segmented row or as symbols; `paletteSelectionEffect` chooses how the selection shows (for example a filled symbol variant).
- **`.tabs` (iOS 27.0+, checked in the iOS 27.2 Simulator):**
  - **In a toolbar** (`ToolbarItem(placement: .principal)`), it draws as a small Liquid Glass capsule with the selected option in a grey pill (a dark pill in Dark), body-size text and no tint, like a mini tab bar.
  - **In a list row or in content,** it draws exactly like `.segmented`.
  - **`Label`s show their text only;** the symbol is dropped. Use short text options.
- SwiftUI draws every style. Designs use the system's picker as it is.
- **iPhone and iPad:** the same styles. On iPad, menus open beside their trigger, and a pushed checkmark list opens in the same column as its form. A wheel on iPad is rarely right; use a menu.

## How it appears and leaves
- **Menu:** grows out of its trigger as a glass card, with no dimming, and shrinks back into it on a choice or a tap outside. The row's value cross-fades to the new one.
- **Inline:** the checkmark moves to the tapped row at once.
- **Pushed list:** slides in as a push, and back after the choice.
- **Wheel:** the drum spins with momentum and settles on a row.
- **Tabs and palette:** the pill moves to the new option on a spring.
- **Haptic:** the wheel ticks as each row passes; the rest is left to the system. Don't add `sensoryFeedback`.
- **Reduce Motion:** menus fade in place instead of growing; pushes cross-fade; the wheel still scrolls under the finger.

## Accessibility
- VoiceOver reads the picker's label and the current value ("Material, PLA+, pop-up button"). Options read their own text; give icon-only options text labels. `.tabs` options read as tabs.
- Every option row is at least 44 points tall, and grows with Dynamic Type; long option names wrap in lists and truncate in menus, so keep them short.
- A wheel is adjustable: swiping up or down moves one row.
- Selection isn't colour alone: the checkmark or the pill marks it.
- Reduce Transparency and Increase Contrast make menus and capsules solid and bordered; the system does it.

## SwiftUI and UIKit
A settings form with a menu row, a pushed list with a footer, and an inline list:

```swift
import SwiftUI

struct PrintSettingsPickersExample: View {
    enum Material: String, CaseIterable, Identifiable {
        case plaPlus = "PLA+", petg = "PETG", tpu = "TPU"
        var id: Self { self }
    }

    @State private var material = Material.plaPlus
    @State private var nozzle = 0.4
    @State private var units = "mm"

    var body: some View {
        NavigationStack {
            Form {
                Picker("Material", selection: $material) {
                    ForEach(Material.allCases) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.menu)

                Picker("Nozzle", selection: $nozzle) {
                    Section {
                        Text("0.2 mm").tag(0.2)
                        Text("0.4 mm").tag(0.4)
                        Text("0.6 mm").tag(0.6)
                    } footer: {
                        Text("Match the nozzle on the printer. 0.4 mm is the usual size.")
                    }
                }
                .pickerStyle(.navigationLink)

                Section("Units") {
                    Picker("Units", selection: $units) {
                        Text("Millimetres").tag("mm")
                        Text("Inches").tag("in")
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()
                }
            }
            .navigationTitle("Print Settings")
        }
    }
}
```

A sort menu with a palette heading it and a checkmark group, and iOS 27's tabs in the toolbar:

```swift
import SwiftUI

struct LibraryMenusExample: View {
    enum Sort: Hashable { case added, printed }
    enum Layout: Hashable { case grid, list }
    enum Scope: Hashable { case models, prints }

    @State private var sort = Sort.added
    @State private var layout = Layout.grid
    @State private var scope = Scope.models

    var body: some View {
        NavigationStack {
            Text(scope == .models ? "Models" : "Prints")
                .toolbar {
                    ToolbarItem(placement: .principal) {
                        Picker("Show", selection: $scope) {
                            Text("Models").tag(Scope.models)
                            Text("Prints").tag(Scope.prints)
                        }
                        .pickerStyle(.tabs)
                    }
                    ToolbarItem(placement: .topBarTrailing) {
                        Menu {
                            Picker("Sort", selection: $sort) {
                                Text("Added").tag(Sort.added)
                                Text("Printed").tag(Sort.printed)
                            }
                            .pickerStyle(.palette)

                            Picker("View as", selection: $layout) {
                                Label("Icons", systemImage: "square.grid.2x2").tag(Layout.grid)
                                Label("List", systemImage: "list.bullet").tag(Layout.list)
                            }
                            .pickerStyle(.inline)
                        } label: {
                            Label("Sort and View", systemImage: "ellipsis")
                        }
                    }
                }
        }
    }
}
```

A wheel, for an ordered run of values:

```swift
import SwiftUI

struct CopiesWheelExample: View {
    @State private var copies = 1

    var body: some View {
        Picker("Copies", selection: $copies) {
            ForEach(1...20, id: \.self) { Text("\($0)").tag($0) }
        }
        .pickerStyle(.wheel)
    }
}
```

UIKit, a menu picker on a button:

```swift
import UIKit

final class MaterialMenuViewController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        let materials = ["PLA+", "PETG", "TPU"]
        let actions = materials.map { name in
            UIAction(title: name, state: name == "PLA+" ? .on : .off) { _ in
                print("Material:", name)
            }
        }
        var configuration = UIButton.Configuration.plain()
        configuration.indicator = .popup
        let button = UIButton(configuration: configuration)
        button.menu = UIMenu(title: "Material", children: actions)
        button.showsMenuAsPrimaryAction = true
        button.changesSelectionAsPrimaryAction = true
        button.accessibilityLabel = "Material"
        view.addSubview(button)
    }
}
```
