# Navigation bars

The bar at the top of a page that says where you are, takes you back, and holds the page's few most important actions.

**SwiftUI:** `NavigationStack` with `.navigationTitle`, `.navigationSubtitle`, `.navigationBarTitleDisplayMode` (or `.toolbarTitleDisplayMode`), `.toolbarTitleMenu`, and `.toolbar` items at `.topBarLeading`, `.topBarTrailing`, `.topBarPinnedTrailing` (iOS 27), `.cancellationAction` and `.confirmationAction`, grouped with `ToolbarItemGroup` and `ToolbarSpacer`; `.toolbarTitleAlignment` (iOS 27.2) and `.toolbarMinimizationBehavior(_:for: .navigationBar)` (iOS 27). **UIKit:** `UINavigationController` and `UINavigationItem` (`title`, `subtitle`, `largeTitleDisplayMode`, `titleMenuProvider`, `rightBarButtonItems`, `pinnedTrailingGroup`, `titleAlignment`, `navigationBarMinimization`). **Roles:** `text-primary` (the title), `text-secondary` (the subtitle), `tint` (the one prominent action, such as a sheet's check).

## When to use
- Every page in a `NavigationStack` has one, including pages inside sheets. Tab roots use a large title; pages pushed below use an inline title (the settings drill-down in the pattern catalog).
- **Live status goes in the subtitle** (convention 13): the Printer tab's title is the printer, its subtitle "Printing · 42%". Only short, current state; never a sentence.
- **A title menu switches between peers** of the page: the Printer tab's title menu picks the printer. Not for actions on the page (those go in the trailing items or the overflow menu).
- **The sheet's top bar** (convention 1):
  - Task sheets (add a printer, save a profile): Close leading (`Button(role: .close)` in `.cancellationAction`), a centred inline title, the check trailing (`Button(role: .confirm)` in `.confirmationAction`). The check is grey until the form is valid and changed, then filled with `tint` (convention 2).
  - Browse sheets (a model's files, help): a large leading title and Close trailing.
  - Pages pushed inside a sheet: the system's back circle leading; the Close button stays trailing if the sheet can be left from there.
- **Back is an icon circle** (convention 5): always the system's back button, never a text "Back" or a custom chevron. The last step of a flow drops Close and shows Done.
- Keep the trailing items to what people use most on that page, in one or two groups. The rest go in the overflow menu (`toolbars.md`).
- Detail pages (a model, the live printer view) float their controls with no bar behind them: toolbar items only, over content that runs to the top edge (pattern catalog §1, "No bar, floating controls").
- Not for switching tabs (the tab bar does that) or for a long row of filters (a pinned chip row in a `safeAreaBar`, `scroll-edge-effects.md`).
- Glass is the system's (convention 14): never give the bar a background, a tint or a `.glassEffect`.

## How it works
- **Parts:** the back button (leading), the title and its subtitle, leading items, trailing items, the pinned trailing item, the overflow ("…") menu, and a search button when the page is searchable.
- **No bar background.** Since iOS 26 the bar draws no backdrop. Its items sit in Liquid Glass capsules over the content, and a scroll edge effect softens content that scrolls beneath them (`scroll-edge-effects.md`).
- **Large and inline titles.** A large title sits at the leading edge below the bar and folds into the inline title as the page scrolls; it returns at the top. `.toolbarTitleDisplayMode(.inlineLarge)` puts a large title inside the bar itself and moves leading and centred items into the overflow menu. Inline titles are usually centred; the system may lead-align them by context.
- **Subtitle.** `.navigationSubtitle` shows a second, smaller line under the title, inline or large. A custom view can take the place of either line with `ToolbarItem(placement: .subtitle)` or `.largeSubtitle`; plain text is almost always enough.
- **Title menu.** `.toolbarTitleMenu` adds a chevron to the title; tapping the title opens the menu.
- **Groups.** Items next to each other in one placement share a glass capsule. A `ToolbarItemGroup` keeps related items together; `ToolbarSpacer(.fixed)` splits two groups into separate capsules; `.sharedBackgroundVisibility(.hidden)` takes one item out of the shared glass (an avatar, a progress ring).
- **Prominent action.** `Button(role: .confirm)` in `.confirmationAction` draws the tinted check. Any other single main action can use `.buttonStyle(.glassProminent)`. One per bar, on the trailing side.
- **Close.** `Button(role: .close)` draws the standard X with its own accessibility label. Don't draw an X yourself.
- **iOS 27:** `.topBarPinnedTrailing` pins an item past the overflow and search items; it only moves into the overflow menu when search is active and there's no room. `.toolbarMinimizationBehavior(.onScrollDown, for: .navigationBar)` shrinks the bar as the page scrolls down (a top tab bar on iPad shrinks with it); `.toolbarMinimizationRestoration(.atScrollEdge, for: .navigationBar)` brings it back only at the top. By default the bar minimizes only on pages whose search sits in the centre of the bar (`.toolbarPrincipal`).
- **iOS 27.2:** `.toolbarTitleAlignment(.leading | .center | .automatic)` overrides where the title sits. `.center` never falls back to leading: a long title shifts towards the leading edge to clear the trailing items and truncates only after that. Leave it `.automatic` unless a sheet's title isn't where convention 1 puts it.
- **iPhone and iPad.** On iPad, a sidebar-adaptable tab bar shares the top of the window with the bar, centre items (`.secondaryAction`) can show in the bar, and items that don't fit move into the overflow menu as the window narrows. The same code serves both; nothing branches on the device.

## How it appears and leaves
- **Push and pop:** the new page slides in from the trailing edge while the titles cross-fade and the back circle appears; the glass capsules morph between the two pages' items. People can swipe back from the leading edge, or from anywhere in the content since iOS 26.
- **Scrolling:** the large title folds into the bar on a spring and unfolds at the top. A minimizing bar shrinks on the way down and grows back on the way up (or at the top edge).
- **Title menu:** the menu grows out of the title without dimming the page (convention 6) and shrinks back into it.
- **Haptic:** none of its own. The confirm button doesn't add one; a successful save can play `.sensoryFeedback(.success, trigger:)` once.
- **Reduce Motion:** the system replaces the glass morphs and zoom transitions with cross-fades. Don't add custom motion to the bar.

## Accessibility
- VoiceOver reads the title as a header, then the subtitle. The back button reads the previous page's title and "back button". The close and confirm buttons carry the system's labels; buttons with only a symbol need a text label (`Button("Camera", systemImage: "video")` gives one).
- The subtitle changes as a print runs. Don't rely on it alone to tell someone a print finished: the notification and an accessibility announcement do that.
- At accessibility text sizes, bar items keep their size and a long press shows the Large Content Viewer; give every item a title so the viewer has words to show. Large titles grow with Dynamic Type and wrap; keep titles short (the HIG suggests under 15 characters).
- Each item is its own hit target, at least 44 points, even inside a shared capsule.
- Reduce Transparency makes the glass frostier; Increase Contrast adds borders. The system handles both. Check legibility of items over the page's own art (renders, the webcam) in light and dark.

## SwiftUI and UIKit
The Printer tab's root: a large title, live status in the subtitle, a title menu that switches printers, two groups split by a fixed spacer, and a pinned menu:

```swift
import SwiftUI

struct PrinterTitleExample: View {
    @State private var printer = "Ender 3 Pro"
    private let printers = ["Ender 3 Pro", "Voron 0.2"]

    var body: some View {
        NavigationStack {
            List {
                Section("Temperatures") {
                    LabeledContent("Nozzle", value: "205 °C")
                    LabeledContent("Bed", value: "60 °C")
                }
            }
            .navigationTitle(printer)
            .navigationSubtitle("Printing · 42%")
            .toolbarTitleMenu {
                Picker("Printer", selection: $printer) {
                    ForEach(printers, id: \.self) { Text($0) }
                }
            }
            .toolbar {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button("Pause", systemImage: "pause.fill") { }
                    Button("Camera", systemImage: "video") { }
                }
                ToolbarSpacer(.fixed, placement: .topBarTrailing)
                ToolbarItem(placement: .topBarPinnedTrailing) {
                    Menu("More", systemImage: "ellipsis") {
                        Button("Open Fluidd", systemImage: "arrow.up.right.square") { }
                        Button("Cancel Print", systemImage: "xmark.octagon", role: .destructive) { }
                    }
                }
            }
        }
    }
}
```

A task sheet's top bar (convention 1): Close leading, centred title, the check trailing and disabled until the form is valid and changed:

```swift
import SwiftUI

struct RenamePrinterSheetExample: View {
    @Environment(\.dismiss) private var dismiss
    let savedName: String
    @State private var name: String

    init(savedName: String) {
        self.savedName = savedName
        _name = State(initialValue: savedName)
    }

    private var canSave: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty && name != savedName
    }

    var body: some View {
        NavigationStack {
            Form {
                TextField("Name", text: $name)
            }
            .navigationTitle("Rename Printer")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(role: .confirm) { dismiss() }
                        .disabled(!canSave)
                }
            }
        }
    }
}
```

A browse sheet: a large leading title, Close trailing, and a pushed page that gets the system's back circle:

```swift
import SwiftUI

struct ModelFilesSheetExample: View {
    @Environment(\.dismiss) private var dismiss
    private let files = ["tower.stl", "lid.stl", "base.3mf"]

    var body: some View {
        NavigationStack {
            List(files, id: \.self) { file in
                NavigationLink(file) {
                    Text(file)
                        .navigationTitle(file)
                        .navigationBarTitleDisplayMode(.inline)
                }
            }
            .navigationTitle("Files")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(role: .close) { dismiss() }
                }
            }
        }
    }
}
```

iOS 27 and 27.2: a bar that minimizes on scroll and comes back only at the top, with a leading title:

```swift
import SwiftUI

struct MinimizingBarExample: View {
    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(alignment: .leading) {
                    ForEach(0..<60, id: \.self) { index in
                        Text("Print \(index + 1)")
                    }
                }
            }
            .navigationTitle("History")
            .toolbarTitleAlignment(.leading)
            .toolbarMinimizationBehavior(.onScrollDown, for: .navigationBar)
            .toolbarMinimizationRestoration(.atScrollEdge, for: .navigationBar)
        }
    }
}
```

UIKit: the same title, subtitle, title menu, groups and pinned item, and a sheet's close and done items:

```swift
import UIKit

final class PrinterTitleViewController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        navigationItem.title = "Ender 3 Pro"
        navigationItem.subtitle = "Printing · 42%"
        navigationItem.largeTitleDisplayMode = .always
        navigationItem.titleMenuProvider = { suggested in
            UIMenu(children: suggested + [UIAction(title: "Voron 0.2") { _ in }])
        }

        let pause = UIBarButtonItem(title: "Pause", image: UIImage(systemName: "pause.fill"), primaryAction: UIAction { _ in })
        let camera = UIBarButtonItem(title: "Camera", image: UIImage(systemName: "video"), primaryAction: UIAction { _ in })
        navigationItem.rightBarButtonItems = [camera, pause]

        let more = UIBarButtonItem(title: "More", image: UIImage(systemName: "ellipsis"), menu: UIMenu(children: [
            UIAction(title: "Cancel Print", image: UIImage(systemName: "xmark.octagon"), attributes: .destructive) { _ in }
        ]))
        navigationItem.pinnedTrailingGroup = UIBarButtonItemGroup(barButtonItems: [more], representativeItem: nil)

        navigationItem.titleAlignment = .leading
        navigationItem.navigationBarMinimization.minimizationBehavior = .onScrollDown
    }
}

final class RenamePrinterViewController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        navigationItem.title = "Rename Printer"
        navigationItem.largeTitleDisplayMode = .never
        navigationItem.leftBarButtonItem = UIBarButtonItem(systemItem: .close, primaryAction: UIAction { [weak self] _ in
            self?.dismiss(animated: true)
        })
        let done = UIBarButtonItem(systemItem: .done, primaryAction: UIAction { [weak self] _ in
            self?.dismiss(animated: true)
        })
        done.style = .prominent
        done.isEnabled = false
        navigationItem.rightBarButtonItem = done
    }
}
```
