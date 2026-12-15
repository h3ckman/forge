# Notifications

Short messages iOS shows outside the app (on the Lock Screen, as banners and in Notification Center) to tell people something happened that they care about, with optional actions.

**SwiftUI:** UserNotifications' `UNUserNotificationCenter`, `UNMutableNotificationContent`, `UNNotificationRequest` with a trigger, `UNNotificationCategory`, `UNNotificationAction` and `UNTextInputNotificationAction` (with `UNNotificationActionIcon`), `interruptionLevel` (`.passive`, `.active`, `.timeSensitive`, `.critical`); the delegate `UNUserNotificationCenterDelegate`, set from a `UIApplicationDelegateAdaptor`. **UIKit:** the same framework, set up in `UIApplicationDelegate`. **Roles:** none: the system draws notifications in its own glass; the app icon identifies them.

## When to use
- Something the reader asked to hear about and would want to know while away from the app: **the print finished**, **the print failed or paused**, the first layer is done and worth a look, a long scan reconstruction is ready.
- Ask for permission when it's clearly useful (the first time the reader starts a print and turns on "Notify when a print finishes"), not on first launch. The screen that asks explains why, with a privacy note (convention 17).
- Every notification type has a toggle in Settings, explained by a footer (convention 10).
- **Time-sensitive** only for things that need attention now and break through Focus: a failed or paused print. A finished print is `.active`. Tips and summaries are `.passive`. Never `.critical` (it needs Apple's approval and is for safety alerts).
- Actions only when they save a trip into the app and are safe without seeing more: "View Camera", "Dismiss". Never an action that starts a print or moves the printer (D-17); "Stop Print" is destructive and opens the app to confirm.
- Not for marketing, and not for progress (use the Live Activity).
- Remote notifications come from the hub only when the reader opts in; local notifications from the app work without it (D-24).

## How it works
- **Content:** a title (the event: "Print finished"), an optional subtitle (the printer), a body (the detail: "Benchy took 2 h 14 min"), a sound, an optional attachment (a webcam snapshot), and a `threadIdentifier` so one print's notifications group together.
- **Categories and actions:** register categories once at launch; each notification names its category to get its actions. Actions can open the app (`.foreground`), require unlocking (`.authenticationRequired`), or be destructive (`.destructive`, shown in red). Each can carry an SF Symbol icon.
- **Delivery:** the system shows a banner, adds the notification to Notification Center and the Lock Screen, and may summarize it; the reader controls all of that in Settings. While the app is in the foreground, the delegate decides whether to show a banner.
- **Response:** tapping the notification or an action calls the delegate with the action identifier; route it to the right screen (the print, the camera).
- **Interruption levels** decide how it breaks through Focus and the summary; time-sensitive needs the Time Sensitive Notifications capability.
- **iPhone and iPad:** the same; banners on iPad appear at the top of the screen over whatever window is in front. Long-press (or pull down) expands a notification with its attachment and actions.

## How it appears and leaves
- A banner slides down from the top on a spring, waits, then slides up into Notification Center. Pulling it down expands it; swiping up dismisses it.
- On the Lock Screen, new notifications rise from the bottom and stack by app and thread.
- **Haptic and sound:** the system plays the default sound and haptic unless the content asks for none or a custom sound. Don't add your own feedback in the app when it arrives.
- **Reduce Motion:** banners fade in and out instead of sliding.

## Accessibility
- VoiceOver reads the app name, title, subtitle and body. Write them as complete thoughts that make sense alone; don't rely on an attachment to carry the message.
- Action titles are short verbs ("View Camera"); their icons are decoration.
- Dynamic Type and contrast are handled by the system.
- Say the problem in words, not only with an emoji or a colour ("Print failed: thermal runaway on the hotend").

## SwiftUI and UIKit
Asking for permission at a useful moment, with categories registered and the delegate set:

```swift
import SwiftUI
import UserNotifications

final class NotificationDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        let center = UNUserNotificationCenter.current()
        center.delegate = self
        let viewCamera = UNNotificationAction(
            identifier: "view-camera",
            title: "View Camera",
            options: [.foreground],
            icon: UNNotificationActionIcon(systemImageName: "web.camera")
        )
        let stop = UNNotificationAction(
            identifier: "stop-print",
            title: "Stop Print…",
            options: [.foreground, .destructive, .authenticationRequired],
            icon: UNNotificationActionIcon(systemImageName: "stop.circle")
        )
        center.setNotificationCategories([
            UNNotificationCategory(identifier: "print-finished", actions: [viewCamera], intentIdentifiers: []),
            UNNotificationCategory(identifier: "print-problem", actions: [viewCamera, stop], intentIdentifiers: []),
        ])
        return true
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        [.banner, .list, .sound]
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse) async {
        print("Open", response.actionIdentifier, response.notification.request.content.threadIdentifier)
    }
}

struct NotifyPermissionExample: View {
    @State private var notifyWhenDone = false

    var body: some View {
        Form {
            Section {
                Toggle("Notify when a print finishes", isOn: $notifyWhenDone)
            } footer: {
                Text("Thingforge tells this iPhone when the printer reports done or stops. Nothing leaves your network unless you turn on the hub.")
            }
        }
        .onChange(of: notifyWhenDone) { _, isOn in
            guard isOn else { return }
            Task {
                let granted = (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])) ?? false
                if !granted { notifyWhenDone = false }
            }
        }
    }
}
```

Sending a finished and a failed print, grouped by print, the failure time-sensitive:

```swift
import Foundation
import UserNotifications

enum PrintNotifications {
    static func printFinished(model: String, printer: String, printID: String, duration: String) async throws {
        let content = UNMutableNotificationContent()
        content.title = "Print finished"
        content.subtitle = printer
        content.body = "\(model) took \(duration)."
        content.sound = .default
        content.categoryIdentifier = "print-finished"
        content.threadIdentifier = printID
        content.interruptionLevel = .active
        try await UNUserNotificationCenter.current().add(
            UNNotificationRequest(identifier: "\(printID)-finished", content: content, trigger: nil)
        )
    }

    static func printFailed(model: String, printer: String, printID: String, reason: String) async throws {
        let content = UNMutableNotificationContent()
        content.title = "Print stopped"
        content.subtitle = printer
        content.body = "\(model): \(reason)"
        content.sound = .default
        content.categoryIdentifier = "print-problem"
        content.threadIdentifier = printID
        content.interruptionLevel = .timeSensitive
        content.relevanceScore = 1
        try await UNUserNotificationCenter.current().add(
            UNNotificationRequest(identifier: "\(printID)-failed", content: content, trigger: nil)
        )
    }
}
```

Hooking the delegate into a SwiftUI app:

```swift
import SwiftUI

struct NotificationsSceneExample: Scene {
    @UIApplicationDelegateAdaptor(NotificationDelegate.self) private var appDelegate

    var body: some Scene {
        WindowGroup {
            NotifyPermissionExample()
        }
    }
}
```
