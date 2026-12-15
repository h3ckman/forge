# App icons and quick actions

The app's icon on the Home Screen, in the look the reader chose (default, dark, clear or tinted), and the short menu of shortcuts that opens when they touch and hold it.

**SwiftUI:** no view API: the icon is an asset (a layered Icon Composer `.icon` file or an app icon set in the asset catalog); quick actions are `UIApplicationShortcutItem`s, handled through a scene delegate set with `UIApplicationDelegateAdaptor`. **UIKit:** `UIApplicationShortcutItem` and `UIApplicationShortcutIcon` (static ones in Info.plist under `UIApplicationShortcutItems`, dynamic ones in `UIApplication.shared.shortcutItems`), `UIWindowSceneDelegate.windowScene(_:performActionFor:completionHandler:)`, `UIApplication.setAlternateIconName(_:)`. **Roles:** the icon uses the brand's own artwork (design/icons), not role colours; quick actions are drawn by the system.

## When to use
- **The icon:** one icon, designed as layers so the system can render every appearance. It's the brand mark (D-58), not a screenshot or a word.
- **Quick actions:** up to four shortcuts to the most common starting points: **Scan an Object**, **Search**, **Printer**, and one dynamic action for the most recent model or print ("Resume Benchy").
- Quick actions open a place in the app; they don't do something irreversible on their own. Never "Start Print" (D-17).
- Dynamic actions reflect real recent content and disappear when it's gone. Don't pad the list.
- **Alternate icons** only if they're a real choice people want (seasonal or a high-contrast variant); not for now.

## How it works
- **Icon appearances (iOS 26 and 27):** the reader picks Default, Dark, Clear (light or dark) or Tinted (light or dark) for the whole Home Screen. From one layered icon the system renders each: in Dark it darkens the background and keeps the foreground bright; in Clear and Tinted it turns the layers into Liquid Glass and colours them. Design the foreground layers so the mark still reads as a monochrome glass shape.
- The system adds the rounded mask, the specular highlight and the shadow. Never bake corners, gloss or a border into the artwork.
- **Quick actions** have a title, an optional subtitle and an SF Symbol (`UIApplicationShortcutIcon(systemImageName:)`). The menu shows the app's actions above the system's (Edit Home Screen, Share App, Remove App).
- Static actions are declared in Info.plist and are there from install; dynamic ones are set by the app (usually when it moves to the background) and show after the first launch.
- The scene delegate receives the chosen action, either at launch (`connectionOptions.shortcutItem`) or when the app is already running (`windowScene(_:performActionFor:)`). Route it to the right tab or flow.
- **iPhone and iPad:** the same on both Home Screens. On iPad, quick actions also show in the Dock and the App Library.

## How it appears and leaves
- Touch and hold the icon: the icon lifts, the background blurs and the menu grows out of the icon on a spring. Choosing an action launches the app straight into that place.
- On launch, the icon zooms into the app's first screen; there's no separate splash animation to design.
- **Haptic:** the system plays a press haptic when the menu opens.
- **Reduce Motion:** the menu and the launch fade instead of zooming.

## Accessibility
- VoiceOver reads the app's display name on the icon; actions appear in the rotor (Actions) on the icon and are read by title and subtitle.
- Titles are short and start with a verb ("Scan an Object").
- Icon contrast: check the icon in every appearance and with Increase Contrast, where the system adds outlines in Clear and Tinted.
- Dynamic Type scales the quick action menu.

## SwiftUI and UIKit
Setting a dynamic quick action as the app goes to the background, and routing the chosen action:

```swift
import SwiftUI
import UIKit

@Observable
final class QuickActionRouter {
    static let shared = QuickActionRouter()
    var pending: String?
}

final class QuickActionSceneDelegate: NSObject, UIWindowSceneDelegate {
    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options connectionOptions: UIScene.ConnectionOptions) {
        if let item = connectionOptions.shortcutItem {
            QuickActionRouter.shared.pending = item.type
        }
    }

    func windowScene(_ windowScene: UIWindowScene, performActionFor shortcutItem: UIApplicationShortcutItem, completionHandler: @escaping (Bool) -> Void) {
        QuickActionRouter.shared.pending = shortcutItem.type
        completionHandler(true)
    }
}

final class QuickActionAppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication, configurationForConnecting connectingSceneSession: UISceneSession, options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        let configuration = UISceneConfiguration(name: nil, sessionRole: connectingSceneSession.role)
        configuration.delegateClass = QuickActionSceneDelegate.self
        return configuration
    }
}

struct QuickActionsExample: View {
    @Environment(\.scenePhase) private var scenePhase
    private let router = QuickActionRouter.shared
    let recentModel: String?

    var body: some View {
        Text(router.pending ?? "Home")
            .onChange(of: scenePhase) { _, phase in
                guard phase == .background else { return }
                UIApplication.shared.shortcutItems = recentModel.map { name in
                    [UIApplicationShortcutItem(
                        type: "app.thingforge.open-recent",
                        localizedTitle: "Open \(name)",
                        localizedSubtitle: "Last edited",
                        icon: UIApplicationShortcutIcon(systemImageName: "cube"),
                        userInfo: nil
                    )]
                } ?? []
            }
    }
}
```

The fixed actions. Declare them in Info.plist under `UIApplicationShortcutItems` so they exist from install; the same items in code look like this:

```swift
import UIKit

enum StaticQuickActions {
    static let items: [UIApplicationShortcutItem] = [
        UIApplicationShortcutItem(
            type: "app.thingforge.scan",
            localizedTitle: "Scan an Object",
            localizedSubtitle: nil,
            icon: UIApplicationShortcutIcon(systemImageName: "cube.transparent"),
            userInfo: nil
        ),
        UIApplicationShortcutItem(
            type: "app.thingforge.search",
            localizedTitle: "Search",
            localizedSubtitle: nil,
            icon: UIApplicationShortcutIcon(type: .search),
            userInfo: nil
        ),
        UIApplicationShortcutItem(
            type: "app.thingforge.printer",
            localizedTitle: "Printer",
            localizedSubtitle: nil,
            icon: UIApplicationShortcutIcon(systemImageName: "printer"),
            userInfo: nil
        ),
    ]
}
```
