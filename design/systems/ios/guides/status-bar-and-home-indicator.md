# Status bar and home indicator

The system's strip of time, signal and battery at the top of the screen, and the bar at the bottom that takes you home; both sit over your content, outside its safe area.

**SwiftUI:** `.statusBarHidden(_:)`, `.persistentSystemOverlays(_:)`, `.defersSystemGestures(on:)`, the safe area (`.ignoresSafeArea`, `.safeAreaInset`, `.safeAreaPadding`, `.safeAreaBar`), `.preferredColorScheme(_:)` and `.toolbarColorScheme(_:for:)` for the status bar's style. **UIKit:** `prefersStatusBarHidden`, `preferredStatusBarStyle`, `prefersHomeIndicatorAutoHidden`, `preferredScreenEdgesDeferringSystemGestures` on `UIViewController`, with `setNeedsStatusBarAppearanceUpdate()` and `setNeedsUpdateOfHomeIndicatorAutoHidden()`. **Roles:** none: the system colours both to contrast with what's under them.

## When to use
- Leave both alone on almost every screen. The status bar tells people the time and battery; the home indicator tells them how to leave.
- **Hide the status bar** only for a full-screen, immersive view where it would distract or cover content: the live webcam full screen, a scan in progress, a model filling the screen in a one-up viewer. Bring it back when the chrome comes back (a tap that shows controls shows the status bar too).
- **Auto-hide the home indicator** (`.persistentSystemOverlays(.hidden)`) in the same immersive views: it fades after a moment and returns on touch near the bottom. It never goes away for good.
- **Defer the system's edge gestures** (`.defersSystemGestures(on:)`) only where a drag starts at an edge as part of the work: rotating the plate from the bottom edge, scrubbing the layer slider near it. The first swipe then goes to the app and a second swipe goes home. Never on ordinary screens.
- Content runs edge to edge under both (backgrounds, images, the 3D view), but text and controls stay inside the safe area.
- Not something to restyle: no custom status bar, no fake battery or clock in mock-ups beyond what the system shows.

## How it works
- **Safe area:** the status bar, the Dynamic Island or camera housing, the home indicator, bars and the keyboard each shrink the safe area. SwiftUI lays out inside it by default; backgrounds and `.backgroundExtensionEffect()` extend past it. Use `.ignoresSafeArea()` only for full-bleed backgrounds and canvases, never for text or buttons.
- **Insets you add:** `.safeAreaInset(edge:)` or `.safeAreaBar(edge:)` place your own strip (a chip row, a status capsule) and shrink the safe area for the content under it, so scrolling content clears it and the scroll edge effect applies.
- **Status bar style:** dark text on light content and light text on dark, chosen by the system from the colour scheme. A view that is always dark (the camera, the webcam) sets `.preferredColorScheme(.dark)` or `.toolbarColorScheme(.dark, for: .navigationBar)` so the status bar turns light.
- **Dynamic Island and the camera housing:** sit inside the top safe area. Nothing interactive goes under them. Live Activities appear there (see the widgets and Live Activities guide).
- **iPhone and iPad:** on iPad there's no Dynamic Island; the home indicator shows when an app fills the screen. When an iPad app runs in a resizable window, hiding the status bar or the home indicator only takes effect while it fills the screen; design windowed layouts with both showing. Landscape iPhone hides the status bar by default.
- **iOS 26 and 27:** bars are glass with a scroll edge effect that fades content under the status bar; let content scroll under it rather than adding a solid strip.

## How it appears and leaves
- Hiding and showing the status bar animates as a fade (`.statusBarHidden` follows the surrounding animation; in UIKit, `preferredStatusBarUpdateAnimation` picks `.fade` or `.slide`).
- The home indicator fades out a few seconds after the last touch when auto-hidden, and fades back on a touch near the bottom.
- Deferred edge gestures show the indicator first and act on a second swipe.
- **Haptic:** none.
- **Reduce Motion:** the fades stay; slides become fades.

## Accessibility
- Hidden status bars hide the time and battery; bring them back with the rest of the chrome, so a reader who needs them is one tap away.
- VoiceOver can still reach the status bar items when it's shown. Don't place your own elements under it.
- Dynamic Type doesn't affect either; it does make bars taller, which shrinks the safe area: never hard-code insets.
- Contrast: the system picks light or dark for the status bar from your colour scheme; a dark full-screen view must say it's dark, or the status bar can vanish against it.

## SwiftUI and UIKit
A full-screen webcam view: status bar and home indicator hide while the controls are hidden, and the bottom edge gesture is deferred while scrubbing:

```swift
import SwiftUI

struct WebcamFullScreenExample: View {
    @State private var showsChrome = true
    @State private var progress = 0.4

    var body: some View {
        ZStack(alignment: .bottom) {
            Color.black
                .ignoresSafeArea()
                .onTapGesture { withAnimation { showsChrome.toggle() } }
            if showsChrome {
                Slider(value: $progress) { Text("Timelapse position") }
                    .padding()
            }
        }
        .preferredColorScheme(.dark)
        .statusBarHidden(!showsChrome)
        .persistentSystemOverlays(showsChrome ? .automatic : .hidden)
        .defersSystemGestures(on: showsChrome ? .bottom : [])
    }
}
```

A chip row that sits under the navigation bar and shrinks the safe area for the list:

```swift
import SwiftUI

struct ChipRowSafeAreaExample: View {
    @State private var filter = "All"

    var body: some View {
        NavigationStack {
            List(1..<30) { Text("Model \($0)") }
                .navigationTitle("Library")
                .safeAreaBar(edge: .top) {
                    Picker("Filter", selection: $filter) {
                        ForEach(["All", "Models", "Prints"], id: \.self) { Text($0) }
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal)
                }
        }
    }
}
```

UIKit:

```swift
import UIKit

final class ImmersiveViewerViewController: UIViewController {
    private var chromeHidden = false {
        didSet {
            UIView.animate(withDuration: 0.25) { self.setNeedsStatusBarAppearanceUpdate() }
            setNeedsUpdateOfHomeIndicatorAutoHidden()
        }
    }

    override var prefersStatusBarHidden: Bool { chromeHidden }
    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }
    override var preferredStatusBarUpdateAnimation: UIStatusBarAnimation { .fade }
    override var prefersHomeIndicatorAutoHidden: Bool { chromeHidden }
    override var preferredScreenEdgesDeferringSystemGestures: UIRectEdge { chromeHidden ? [] : .bottom }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        view.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(toggleChrome)))
    }

    @objc private func toggleChrome() {
        chromeHidden.toggle()
    }
}
```
