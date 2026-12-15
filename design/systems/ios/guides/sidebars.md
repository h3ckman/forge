# Sidebars

A column at the leading edge of a wide window that lists the app's sections or a collection, and drives what the rest of the window shows.

**SwiftUI:** `TabView` with `.tabViewStyle(.sidebarAdaptable)` and `TabSection` (`.defaultSectionExpansion` in iOS 27, `.sectionActions`, `.tabPlacement`, `.tabViewSidebarHeader`, `.tabViewSidebarBottomBar`, `@Environment(\.isTabViewSidebarAvailable)` in iOS 27); `NavigationSplitView` for a sidebar inside a section, with `.inspector` for a trailing panel and `.backgroundExtensionEffect()` for art that runs under it. **UIKit:** `UITabBarController` with `mode = .tabSidebar` and `UITabGroup`; `UISplitViewController(style: .doubleColumn | .tripleColumn)`; `UIBackgroundExtensionView`. **Roles:** `tint` (the selected row and sidebar symbols), `text-primary` (row labels), `text-secondary` (section headers, counts).

## When to use
- **The app's sections on iPad.** Thingforge's `TabView` is sidebar-adaptable: in regular-width windows the tabs can show as a sidebar, which also lists Library's sections, its folders and the printers directly. Settings sits at the bottom of the sidebar. In compact width the same `TabView` is the tab bar (`tab-bars.md`).
- **A collection beside its detail** inside one section: the plate's navigator (iterations, plates, objects) beside the canvas, or a long list of printers beside the selected one. That's a `NavigationSplitView`, and the inspector on the other side is `.inspector`.
- Two levels of hierarchy at most (HIG). Deeper data gets a content column (three columns) or a pushed list, not more indentation.
- Let people collapse sections; start the long ones collapsed (`.defaultSectionExpansion(.collapsed)`).
- Don't hide the sidebar by default; people can hide it with the edge swipe or the sidebar button.
- Not on iPhone or in compact windows: the sidebar becomes the tab bar or a pushed list there. Never branch on the device; the size class decides (`layout.md`).

## How it works
- **Parts:** an optional header (`.tabViewSidebarHeader`), rows with a symbol and label, section headers that collapse, optional section actions ("+" to add a folder, `.sectionActions`), and a bottom bar (`.tabViewSidebarBottomBar`) for Settings.
- **Glass.** Since iOS 26 the sidebar floats in Liquid Glass over the window's content. Content can run beneath it: a horizontal shelf scrolls under it, and a hero image can use `.backgroundExtensionEffect()` to mirror and blur its edges under the sidebar (`scroll-edge-effects.md`).
- **Sidebar-adaptable tab view:** a button in the tab bar turns it into the sidebar and back; people's choice is kept. Tabs in a `TabSection` show in the sidebar; `.tabPlacement(.pinned)` keeps a tab in the bar too, `.sidebarOnly` keeps it out of the bar. `.defaultSectionExpansion` (iOS 27) sets whether a section starts open; people's own choice then wins. `isTabViewSidebarAvailable` (iOS 27) tells a page whether a sidebar is possible here, so it can, say, drop a duplicate "All folders" button.
- **Split view:** `NavigationSplitView` with two columns (sidebar, detail) or three (sidebar, content, detail). In compact width it collapses into one stack: the sidebar becomes the root list and the detail is pushed. Selection drives the detail; it survives resizing (`docs/ui-design.md`, rule 3).
- **Inspector:** `.inspector(isPresented:)` adds a trailing column in regular width and becomes a sheet in compact width.
- **iPad windows** are freely resizable: the same window may show a sidebar, then a tab bar, then a single stack as it narrows. Test every width (`layout.md`).

## How it appears and leaves
- **Showing and hiding:** the sidebar slides in from the leading edge as glass, and the detail resizes alongside it on a spring; an edge swipe drags it in. When the window is too narrow to keep both, the sidebar overlays the detail and dismisses on a tap outside.
- **Tab bar to sidebar:** the tab bar's items morph into the sidebar's rows, and back.
- **Sections** open and close with their rows sliding in under the header.
- **Haptic:** none.
- **Reduce Motion:** the slides become cross-fades; the morph from tab bar to sidebar becomes a fade.

## Accessibility
- VoiceOver reads each row's label and "selected" for the current one, and section headers as headers with "expanded" or "collapsed". Rows with only a symbol need a label.
- Rows grow with Dynamic Type and labels wrap; at accessibility sizes the sidebar may take more of the window. Long labels stay short anyway (HIG: succinct labels).
- Rows are at least 44 points tall. Full Keyboard Access and arrow keys move through the rows; Return opens one.
- Colour isn't the only cue for selection: the selected row is filled as well as tinted.
- Reduce Transparency makes the glass sidebar solid; Increase Contrast adds a border. The system draws both.

## SwiftUI and UIKit
The app's sections as a sidebar on iPad, with Library's folders and printers as their own sections, an add action, and Settings at the bottom:

```swift
import SwiftUI

struct SidebarShellExample: View {
    @State private var showsSettings = false
    private let folders = ["Minis", "Household", "Gifts"]
    private let printers = ["Ender 3 Pro", "Voron 0.2"]

    var body: some View {
        TabView {
            Tab("Discover", systemImage: "sparkles") { Text("Discover") }
            Tab("Create", systemImage: "cube") { Text("Create") }
            TabSection("Library") {
                ForEach(folders, id: \.self) { folder in
                    Tab(folder, systemImage: "folder") { Text(folder) }
                }
            }
            .sectionActions {
                Button("New Folder", systemImage: "folder.badge.plus") { }
            }
            .defaultSectionExpansion(.expanded)
            TabSection("Printers") {
                ForEach(printers, id: \.self) { printer in
                    Tab(printer, systemImage: "printer") { Text(printer) }
                }
            }
            .defaultSectionExpansion(.collapsed)
            Tab(role: .search) { Text("Search") }
        }
        .tabViewStyle(.sidebarAdaptable)
        .tabViewSidebarBottomBar {
            Button("Settings", systemImage: "gearshape") { showsSettings = true }
        }
        .sheet(isPresented: $showsSettings) { Text("Settings") }
    }
}

struct SidebarAwareLibraryExample: View {
    @Environment(\.isTabViewSidebarAvailable) private var sidebarAvailable

    var body: some View {
        List {
            if !sidebarAvailable {
                NavigationLink("Folders") { Text("Folders") }
            }
            Text("Recent models")
        }
    }
}
```

The plate's navigator in a split view, with the inspector trailing and a hero that extends under the sidebar:

```swift
import SwiftUI

struct PlateSplitExample: View {
    @State private var selection: String? = "Plate 1"
    @State private var showsInspector = true
    private let plates = ["Plate 1", "Plate 2"]

    var body: some View {
        NavigationSplitView {
            List(plates, id: \.self, selection: $selection) { plate in
                Label(plate, systemImage: "square.stack.3d.up")
            }
            .navigationTitle("v003 arches")
        } detail: {
            ZStack {
                Color.secondary.opacity(0.15)
                    .backgroundExtensionEffect()
                Text(selection ?? "No plate")
            }
            .inspector(isPresented: $showsInspector) {
                Form {
                    LabeledContent("Slicer", value: "OrcaSlicer 2.5")
                    LabeledContent("Printer", value: "Ender 3 Pro")
                }
            }
        }
    }
}
```

UIKit: a tab bar controller that adapts to a sidebar with a group, and a split view:

```swift
import UIKit

final class SidebarShellController: UITabBarController {
    override func viewDidLoad() {
        super.viewDidLoad()
        let folders = ["Minis", "Household"].map { name in
            UITab(title: name, image: UIImage(systemName: "folder"), identifier: "folder.\(name)") { _ in UIViewController() }
        }
        tabs = [
            UITab(title: "Discover", image: UIImage(systemName: "sparkles"), identifier: "discover") { _ in UIViewController() },
            UITabGroup(title: "Library", image: UIImage(systemName: "books.vertical"), identifier: "library", children: folders) { _ in UIViewController() },
            UISearchTab { _ in UIViewController() },
        ]
        mode = .tabSidebar
    }
}

final class PlateSplitController: UISplitViewController {
    init() {
        super.init(style: .doubleColumn)
        setViewController(UIViewController(), for: .primary)
        setViewController(UIViewController(), for: .secondary)
        preferredDisplayMode = .oneBesideSecondary
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }
}
```
