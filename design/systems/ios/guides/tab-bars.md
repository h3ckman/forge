# Tab bars

The floating bar that switches between the app's main sections and keeps each section's place.

**SwiftUI:** `TabView(selection:)` with `Tab`, `Tab(role: .search)`, `Tab(role: .prominent)` (iOS 27), `TabSection`, `.tabViewStyle(.sidebarAdaptable)`, `.tabBarMinimizeBehavior(.onScrollDown)`, `.tabViewBottomAccessory(isEnabled:)` with `@Environment(\.tabViewBottomAccessoryPlacement)`, `.defaultAdaptableTabBarPlacement` (iPad) and `.defaultTabBarPlacement` (iOS 27, everywhere else), `.tabViewSearchActivation`. **UIKit:** `UITabBarController(tabs:)` with `UITab`, `UISearchTab`, `mode = .tabSidebar`, `tabBarMinimizeBehavior`, `bottomAccessory` (`UITabAccessory`), `prominentTabIdentifier` (iOS 27). **Roles:** `tint` (the selected tab's symbol and label), `text-primary` (unselected tabs, monochrome), `surface` (the accessory's own content stays on the glass; no fill of ours).

## When to use
- **Thingforge's shell.** Discover · Create · Library · Printer in the tab capsule, and Search split off into its own circle at the trailing end (`Tab(role: .search)`, convention 8). That's the five tabs. Settings isn't a tab: it opens from a toolbar button, and from the bottom of the iPad sidebar (`sidebars.md`).
- **The print-status accessory.** While something prints, the tab bar's bottom accessory shows the print (name, progress, time left) and opens the live printer view. It shrinks with the bar when the page scrolls. It isn't there when nothing prints, and the camera page in Create covers it.
- For navigation only (HIG): never an action in a tab. Actions go in toolbars.
- Keep the tab bar visible on every page of a section. Editors take over the bottom only while they're open (`toolbars.md`); sheets and full-screen covers sit above it.
- Never disable or hide a tab because its content is unavailable: show the empty state on its page (convention 11).
- A badge (`.badge`) only for something that needs attention (a failed print), not counts of new things.
- **`Tab(role: .prominent)`** (iOS 27) gives one tab extra emphasis. Thingforge doesn't use it: no section outranks the others, and with no prominent tab the Search tab can take that treatment by default.

## How it works
- **Parts:** the tab capsule (each tab a symbol over a short label), the selection pill behind the current tab, the Search circle, and an optional accessory above the bar.
- **On iPhone** the bar floats over the content at the bottom, in Liquid Glass; content scrolls under it and tints it. `Tab(role: .search)` moves Search out of the capsule into its own circle. With `.tabViewSearchActivation(.searchTabSelection)`, tapping Search focuses the field and raises the keyboard straight away, and cancelling returns to the previous tab (the HIG's "button appearance"); without it, Search opens a landing page first. Thingforge uses the landing page: its Browse lists categories, sources and the printer before anything is typed.
- **Minimizing (iPhone only).** `.tabBarMinimizeBehavior(.onScrollDown)` shrinks the bar to a circle for the current tab as the page scrolls down; the accessory moves inline beside it, and Search keeps its circle. Tapping the circle, or scrolling back to the top, restores the bar. The default (`.automatic`) doesn't minimize on iOS.
- **The accessory** has two placements, read from `tabViewBottomAccessoryPlacement`: `.expanded` (above the full bar, or at the bottom of the page when there's no bottom bar) and `.inline` (beside the minimized bar). Show less when inline: the print's progress ring and time left, not its name. `.tabViewBottomAccessory(isEnabled:)` (iOS 26.1) keeps the accessory in place but hidden when there's nothing to show, so pages don't jump.
- **On iPad,** `.sidebarAdaptable` puts the tabs in a bar at the top of the window, with a button that turns it into a sidebar; the sidebar shows `TabSection`s and their tabs (`sidebars.md`). `.defaultAdaptableTabBarPlacement(.sidebar)` opens as the sidebar. In a compact-width window the same `TabView` becomes the bottom tab bar. `.defaultTabBarPlacement` (iOS 27) picks bar or sidebar on platforms that can't switch, and does nothing on iPad.
- **Sections and the bar:** tabs inside a `TabSection` show in the sidebar; mark the ones that also belong in the bar with `.tabPlacement(.pinned)`, or keep a tab to the sidebar with `.sidebarOnly`. Keep the bar to five or fewer so compact and regular windows show the same sections (HIG).
- Each tab keeps its own navigation stack and scroll position; switching tabs never resets them. Tapping the current tab pops it to its root, then scrolls it to the top.
- The system draws the glass, the selection pill, the tint and the badge. Designs never redraw a tab bar.

## How it appears and leaves
- It doesn't present: it's there from launch.
- **Switching tabs:** the selection pill stretches and slides from the old tab to the new one, like a liquid drop, and the symbol takes the `tint`. Pages swap without a slide.
- **Minimizing:** as the page scrolls down, the capsule shrinks into the current tab's circle on a spring, and the accessory slides down beside it; scrolling up reverses it.
- **Accessory:** it rises out of the bar when a print starts and sinks back when it ends. Tapping it opens the live printer view, which can zoom from the accessory (`.matchedTransitionSource` and `.navigationTransition(.zoom)`).
- **Hiding for an editor:** the bar slides down as the editor's tools come up, and back on the way out.
- **Haptic:** none for switching tabs. A print finishing is a notification's job, not the bar's.
- **Reduce Motion:** the pill moves without stretching, minimizing becomes a short cross-fade, and zooms become fades. The system handles all three.

## Accessibility
- VoiceOver reads each tab's label, "tab", its position, and "selected" for the current one; badges are read too. The Search circle reads "Search". Give tabs one-word labels; they are always shown.
- At accessibility text sizes the labels don't grow; a long press shows the Large Content Viewer with the symbol and label.
- Every tab and the accessory are at least 44 points tall. The accessory is one button with a combined label ("Printing tower.stl, 42 percent, 1 hour 12 minutes left") and opens the live view; give it `.accessibilityLabel` if its content is visual only.
- Colour isn't the only cue: the pill marks the selected tab as well as `tint`.
- Over bright renders, check contrast in light and dark. Reduce Transparency frosts the glass; Increase Contrast adds a border. The system draws both.

## SwiftUI and UIKit
Thingforge's shell: four tabs and Search split off, a bar that minimizes on scroll, and the print-status accessory that changes with its placement:

```swift
import SwiftUI

enum ShellTab: Hashable {
    case discover, create, library, printer, search
}

struct ThingforgeShellExample: View {
    @State private var selection = ShellTab.discover
    @State private var isPrinting = true
    @State private var lastPrintFailed = false

    var body: some View {
        TabView(selection: $selection) {
            Tab("Discover", systemImage: "sparkles", value: .discover) {
                NavigationStack { Text("Discover").navigationTitle("Discover") }
            }
            Tab("Create", systemImage: "cube", value: .create) {
                NavigationStack { Text("Create").navigationTitle("Create") }
            }
            Tab("Library", systemImage: "books.vertical", value: .library) {
                NavigationStack { Text("Library").navigationTitle("Library") }
            }
            Tab("Printer", systemImage: "printer", value: .printer) {
                NavigationStack { Text("Printer").navigationTitle("Printer") }
            }
            .badge(lastPrintFailed ? Text("!") : nil)
            Tab(value: .search, role: .search) {
                NavigationStack { Text("Browse").navigationTitle("Search") }
            }
        }
        .tabBarMinimizeBehavior(.onScrollDown)
        .tabViewBottomAccessory(isEnabled: isPrinting) {
            PrintStatusAccessory()
        }
    }
}

struct PrintStatusAccessory: View {
    @Environment(\.tabViewBottomAccessoryPlacement) private var placement

    var body: some View {
        Button {
        } label: {
            switch placement {
            case .inline:
                Label("42%, 1 h 12 m left", systemImage: "printer.fill")
            default:
                HStack {
                    Label("tower.stl", systemImage: "printer.fill")
                    Spacer()
                    Text("42% · 1 h 12 m")
                        .foregroundStyle(.secondary)
                }
            }
        }
        .accessibilityLabel("Printing tower.stl, 42 percent, 1 hour 12 minutes left")
    }
}
```

On iPad, the same tabs adapt to a sidebar with sections; iOS 27 adds a default expansion and a prominent role (shown here, not used by Thingforge):

```swift
import SwiftUI

struct AdaptableShellExample: View {
    var body: some View {
        TabView {
            Tab("Discover", systemImage: "sparkles") { Text("Discover") }
            Tab("Create", systemImage: "cube") { Text("Create") }
            TabSection("Library") {
                Tab("All Models", systemImage: "square.grid.2x2") { Text("All Models") }
                Tab("Prints", systemImage: "clock") { Text("Prints") }
                    .tabPlacement(.sidebarOnly)
            }
            .defaultSectionExpansion(.expanded)
            Tab("Printer", systemImage: "printer") { Text("Printer") }
            Tab(role: .search) { Text("Search") }
        }
        .tabViewStyle(.sidebarAdaptable)
        .defaultAdaptableTabBarPlacement(.tabBar)
    }
}

struct ProminentTabExample: View {
    var body: some View {
        TabView {
            Tab("Library", systemImage: "books.vertical") { Text("Library") }
            Tab("New Scan", systemImage: "camera.viewfinder", role: .prominent) { Text("Scan") }
        }
    }
}
```

UIKit: the same shell with `UITab`s, the search tab, minimizing and the accessory:

```swift
import UIKit

final class ShellTabBarController: UITabBarController {
    override func viewDidLoad() {
        super.viewDidLoad()
        tabs = [
            UITab(title: "Discover", image: UIImage(systemName: "sparkles"), identifier: "discover") { _ in UINavigationController(rootViewController: UIViewController()) },
            UITab(title: "Create", image: UIImage(systemName: "cube"), identifier: "create") { _ in UINavigationController(rootViewController: UIViewController()) },
            UITab(title: "Library", image: UIImage(systemName: "books.vertical"), identifier: "library") { _ in UINavigationController(rootViewController: UIViewController()) },
            UITab(title: "Printer", image: UIImage(systemName: "printer"), identifier: "printer") { _ in UINavigationController(rootViewController: UIViewController()) },
            UISearchTab { _ in UINavigationController(rootViewController: UIViewController()) },
        ]
        mode = .tabSidebar
        tabBarMinimizeBehavior = .onScrollDown

        let label = UILabel()
        label.text = "tower.stl · 42%"
        label.adjustsFontForContentSizeCategory = true
        label.font = .preferredFont(forTextStyle: .subheadline)
        setBottomAccessory(UITabAccessory(contentView: label), animated: true)
    }
}
```
