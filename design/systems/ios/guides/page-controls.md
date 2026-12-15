# Page controls

A row of dots that shows how many peer pages there are and which one is showing.

**SwiftUI:** `TabView` with `.tabViewStyle(.page)` (its own dots) and `.indexViewStyle(.page(backgroundDisplayMode:))`. **UIKit:** `UIPageControl`, with `UIPageControlTimerProgress` or `UIPageControlProgress` for a page that advances on its own (iOS 17). **Roles:** `text-primary` (the current dot, by default), `text-tertiary` (the other dots). The system picks both; don't tint them with the accent.

## When to use
- Swiping between a few peers of the same kind: several printers on the Printer tab (later), the steps of a short intro, the photos of a model.
- The order is flat: no page is a parent of another. For a hierarchy, push; for different kinds of content, use tabs or a segmented control.
- Up to about ten pages. Past that the dots stop being countable; use a list or a grid with a detail view instead.
- **Paged peers with a dots capsule:** when the pages also have a map or list view, the dots can sit in the bottom bar between those buttons (a `UIPageControl` or custom dots in a bottom `ToolbarItem`).
- Not as navigation on its own: people swipe the content; the dots only show where they are.
- Pages that advance on their own (an intro that plays) use the timer progress, and stop when touched.

## How it works
- One dot per page; the current dot is solid, the others are dimmer. With many pages the dots at the ends shrink to show there's more.
- Tapping on either side of the current dot moves one page. Dragging along the dots scrubs through the pages (`allowsContinuousInteraction`, on by default).
- A dot can be a symbol instead (`setIndicatorImage(_:forPage:)`), such as a location arrow for "this printer"; keep it to one special page.
- `backgroundStyle` (UIKit) or `backgroundDisplayMode` (SwiftUI): `.automatic` shows a capsule behind the dots while they're touched; `.prominent`/`.always` always shows it, for dots over photos and renders.
- **Progress** (iOS 17): the current dot fills as a timer or your own progress runs, then the control moves on. Pause it when the user touches the page.
- `direction` turns the dots vertical for vertical paging.
- **iPhone and iPad:** the same control. On iPad, a paged view in a wide window should show more than one peer at a time where it can (a grid or a carousel), rather than one huge page.

## How it appears and leaves
- The dots appear with the paged view and stay while it's on screen. `hidesForSinglePage` hides them when there's only one page.
- **Paging:** the page follows the finger and settles on a spring; the current dot moves when the page passes halfway. With the background on touch, the capsule fades in while scrubbing and out after.
- **Haptic:** leave it to the system; don't add `sensoryFeedback` for page changes.
- **Reduce Motion:** pages still follow the finger. Don't auto-advance, and animate any page change you start yourself with a cross-fade instead of a slide.

## Accessibility
- VoiceOver reads "page 2 of 5" and "adjustable"; swiping up or down changes the page. Each page's content needs its own heading so people know what changed.
- Don't auto-advance while VoiceOver or Switch Control is running (`UIAccessibility.isVoiceOverRunning`, `isSwitchControlRunning`); don't move content out from under a reader.
- The dots are a small target; the whole paged area is the real control. Keep the control at least 44 points tall where it sits.
- Contrast: over photos or renders, turn the background on so the dots stay visible. Increase Contrast and Reduce Transparency make that background solid; the system draws it.
- Don't put essential actions only on the last page; people may never swipe that far.

## SwiftUI and UIKit
Paged printers with the system dots and a background behind them:

```swift
import SwiftUI

struct PrinterPagesExample: View {
    let printers = ["Ender 3 Pro", "Workshop Voron", "Office Prusa"]
    @State private var selection = "Ender 3 Pro"

    var body: some View {
        TabView(selection: $selection) {
            ForEach(printers, id: \.self) { name in
                VStack {
                    Text(name)
                        .font(.title2.bold())
                        .accessibilityAddTraits(.isHeader)
                    Text("Idle")
                        .foregroundStyle(.secondary)
                }
                .tag(name)
            }
        }
        .tabViewStyle(.page(indexDisplayMode: .always))
        .indexViewStyle(.page(backgroundDisplayMode: .always))
    }
}
```

UIKit, an intro that advances on a timer and stops when touched:

```swift
import UIKit

final class IntroPagesViewController: UIViewController, UIPageControlTimerProgressDelegate {
    private let pageControl = UIPageControl()

    override func viewDidLoad() {
        super.viewDidLoad()
        pageControl.numberOfPages = 3
        pageControl.backgroundStyle = .prominent
        pageControl.hidesForSinglePage = true

        let progress = UIPageControlTimerProgress(preferredDuration: 6)
        progress.delegate = self
        pageControl.progress = progress
        if !UIAccessibility.isVoiceOverRunning && !UIAccessibility.isSwitchControlRunning && !UIAccessibility.isReduceMotionEnabled {
            progress.resumeTimer()
        }

        pageControl.addAction(UIAction { [weak self] _ in
            guard let self else { return }
            (self.pageControl.progress as? UIPageControlTimerProgress)?.pauseTimer()
            print("Page:", self.pageControl.currentPage)
        }, for: .valueChanged)
        view.addSubview(pageControl)
    }

    func pageControlTimerProgress(_ progress: UIPageControlTimerProgress, shouldAdvanceToPage page: Int) -> Bool {
        true
    }
}
```

A "this printer" symbol on the first dot:

```swift
import UIKit

final class PrinterDotsViewController: UIViewController {
    private let pageControl = UIPageControl()

    override func viewDidLoad() {
        super.viewDidLoad()
        pageControl.numberOfPages = 4
        pageControl.setIndicatorImage(UIImage(systemName: "location.fill"), forPage: 0)
        pageControl.accessibilityLabel = "Printers"
        view.addSubview(pageControl)
    }
}
```
