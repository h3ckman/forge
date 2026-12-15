# iPad windows and the menu bar

How the app lives on iPad: in one or more resizable windows beside other apps, with window controls and a menu bar that lists every command and its keyboard shortcut.

**SwiftUI:** `WindowGroup` (with `id:` for extra kinds of window), `@Environment(\.openWindow)`, `.defaultSize(width:height:)` and `.windowResizability(_:)` on scenes, `.commands { }` with `CommandMenu`, `CommandGroup(replacing:)` / `(after:)` and `.keyboardShortcut(_:modifiers:)`; `@Environment(\.horizontalSizeClass)` for layout. **UIKit:** `UIMenuBuilder` in `buildMenu(with:)` or `UIMainMenuSystem.shared.setBuildConfiguration(_:buildHandler:)`, `UIKeyCommand`, `UICommand`, `UIWindowScene` with `preferredWindowingControlStyle(for:)` (`.automatic`, `.unified`, `.minimal`), `UISceneSessionActivationRequest`. **Roles:** none: windows, controls and menus are the system's.

## When to use
- **Every screen works at every window size** (D-25): lay out by size class, never by device. A window can be as narrow as an iPhone or as wide as the screen, and change at any time.
- **Several windows** when people want two things side by side: a second window for the printer's live camera beside the plate, or two models open at once. Each window keeps its own state; open one with `openWindow` or by dragging.
- **The menu bar** lists every command the app has, grouped like the Mac (File, Edit, View, plus app menus such as Printer), with keyboard shortcuts. Anything in a toolbar or context menu that people use often also gets a menu command and a shortcut.
- Use the system's groups: New, Open, Close, Undo, Find, Sidebar and Toolbar commands come from the system when you use the standard views; add yours next to them, don't rebuild them.
- Commands that start a print or move the printer don't get single-key shortcuts; they open the preflight (D-17).

## How it works
- **Windowing (iPadOS 26 and 27):** apps open full screen; the reader can switch to windowed apps, where each window is resizable and movable with window controls (close, minimize, tile) at its top leading corner. Stage Manager groups windows; tiling snaps them to halves and quarters. The app doesn't choose the mode and can't stop it.
- **Window controls** sit in the toolbar's leading space. The scene's `preferredWindowingControlStyle` can ask for `.unified` (controls share the toolbar row) or `.minimal` (as little space as possible); toolbars leave room for them automatically.
- **The menu bar** appears when the pointer moves to the top of the screen or the reader swipes down from the top; it shows the front window's app menus. With a hardware keyboard, holding Command shows the shortcuts overlay.
- **SwiftUI commands** are declared on the scene with `.commands`. `CommandMenu` adds a menu; `CommandGroup` adds to or replaces a system group. Buttons in them act on the focused window through `@FocusedValue`.
- **UIKit menus** are built once in `buildMenu(with:)` (or the `UIMainMenuSystem` build handler) by inserting `UIMenu`s of `UIKeyCommand`s and `UICommand`s; the responder chain enables and routes them.
- **Size classes:** compact width in narrow windows and slide-over-like sizes; regular in wider ones. Sidebars collapse to a tab bar or a stack in compact width; `NavigationSplitView` and `TabView` with `.sidebarAdaptable` do this for you.
- **iPhone:** none of this applies, but declared commands still work with a hardware keyboard and appear in the Command-hold overlay.

## How it appears and leaves
- New windows grow out of the button or the dragged item that opened them; closing a window shrinks it away; resizing reflows the layout live, so keep transitions simple and let the size classes do the work.
- The menu bar slides down from the top edge in glass; menus grow from their title and fade away.
- **Haptic:** none.
- **Reduce Motion:** window and menu transitions become fades.

## Accessibility
- Every command has a title VoiceOver can read and a shortcut shown in the menu. Use the standard modifiers (Command, Shift, Option) and the system's shortcuts for system actions.
- Full Keyboard Access moves through windows and menus; make sure focus order in each window follows the visual order.
- Dynamic Type applies inside windows; test the narrowest window at the largest text size.
- Pointer: buttons get the system's hover effect; give custom controls `.hoverEffect()`.

## SwiftUI and UIKit
App menus and shortcuts, and a second window for the printer's camera:

```swift
import SwiftUI

struct PrinterCommands: Commands {
    @Environment(\.openWindow) private var openWindow

    var body: some Commands {
        CommandGroup(after: .newItem) {
            Button("New Scan") {}
                .keyboardShortcut("n", modifiers: [.command, .shift])
        }
        CommandMenu("Printer") {
            Button("Show Camera") { openWindow(id: "printer-camera") }
                .keyboardShortcut("k", modifiers: [.command, .option])
            Button("Preheat…") {}
                .keyboardShortcut("p", modifiers: [.command, .shift])
            Divider()
            Button("Printer Settings…") {}
        }
    }
}

struct WindowsSceneExample: Scene {
    var body: some Scene {
        WindowGroup {
            AdaptiveRootExample()
        }
        .commands { PrinterCommands() }

        WindowGroup("Printer Camera", id: "printer-camera") {
            Color.black.overlay { Text("Live camera").foregroundStyle(.white) }
        }
        .windowResizability(.contentMinSize)
    }
}

struct AdaptiveRootExample: View {
    @Environment(\.horizontalSizeClass) private var sizeClass

    var body: some View {
        TabView {
            Tab("Discover", systemImage: "sparkles") { Text("Discover") }
            Tab("Create", systemImage: "plus.square") { Text("Create") }
            Tab("Projects", systemImage: "folder") { Text("Projects") }
            Tab("Printer", systemImage: "printer") { Text(sizeClass == .compact ? "Compact" : "Regular") }
            Tab(role: .search) { Text("Search") }
        }
        .tabViewStyle(.sidebarAdaptable)
    }
}
```

UIKit: the same menu built with `UIMenuBuilder`, and a window scene that asks for unified window controls:

```swift
import UIKit

final class MenuAppDelegate: UIResponder, UIApplicationDelegate {
    override func buildMenu(with builder: any UIMenuBuilder) {
        super.buildMenu(with: builder)
        guard builder.system == .main else { return }
        let showCamera = UIKeyCommand(
            title: "Show Camera",
            image: UIImage(systemName: "web.camera"),
            action: #selector(showPrinterCamera(_:)),
            input: "k",
            modifierFlags: [.command, .alternate]
        )
        let printer = UIMenu(title: "Printer", identifier: UIMenu.Identifier("app.thingforge.printer"), children: [showCamera])
        builder.insertSibling(printer, afterMenu: .view)
    }

    @objc func showPrinterCamera(_ sender: Any?) {
        let activity = NSUserActivity(activityType: "app.thingforge.printer-camera")
        let request = UISceneSessionActivationRequest(role: .windowApplication, userActivity: activity, options: nil)
        UIApplication.shared.activateSceneSession(for: request) { error in
            print("Couldn't open the camera window:", error)
        }
    }
}

final class UnifiedControlsSceneDelegate: NSObject, UIWindowSceneDelegate {
    var window: UIWindow?

    func preferredWindowingControlStyle(for windowScene: UIWindowScene) -> UIWindowScene.WindowingControlStyle {
        .unified
    }
}
```
