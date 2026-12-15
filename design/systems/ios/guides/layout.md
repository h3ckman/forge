# Layout

How a Thingforge screen fits its window: by the space it has, never by the device it's on.

**SwiftUI:** `@Environment(\.horizontalSizeClass)` and `verticalSizeClass`, `onGeometryChange` for the window's width, `AnyLayout` and `ViewThatFits` to rearrange without losing state, the safe area (`safeAreaInset`, `safeAreaBar`, `safeAreaPadding`, `ignoresSafeArea` for backgrounds only), `contentMargins(for: .container)` (iOS 27.1), `@Environment(\.toolbarVerticalEdge)` (iOS 27.1), and `onHingeChange` with `DeviceHinge` (iOS 27.1). **UIKit:** `traitCollection.horizontalSizeClass` with `registerForTraitChanges`, `safeAreaLayoutGuide`, `layoutMarginsGuide`, `readableContentGuide`, `UIHingeInteraction` (iOS 27.1). **Roles:** `background` (what fills the window edge to edge), `surface` (cards inside the margins), `separator` and `outline` (grouping without boxes).

## When to use
This guide applies to every screen. The rules come from `docs/ui-design.md` (D-25) and the HIG:
- **iPhone and iPad together.** No screen ships with one layout. Each is designed, previewed and, where it branches, snapshot-tested at every layout class (`docs/ui-design.md`, "Testing all sizes").
- **By window, never by device.** iPad windows resize freely and a large iPhone in landscape is wide, so `UIDevice.userInterfaceIdiom` never decides a layout. Two inputs do:
  - the **size classes** (compact or regular, per axis), for what the system's containers do (tab bar or sidebar, sheet or inspector);
  - Thingforge's **layout classes** (compact, medium, expanded, large, plus compact height), computed once from the window's width by `WorkspaceLayout`, for how our own screens arrange their regions. The breakpoints live in the design tokens and `docs/ui-design.md`; never write them into a view.
- **Same features at every size** (HIG). A wider window shows more at once (a sidebar instead of a tab bar, the inspector beside the canvas) but never gains or loses a feature.
- **Layout changes never lose state.** Resizing moves panels; it doesn't reset the selection, the camera or an unsaved edit. Rearrange with `AnyLayout` or by moving the same views between containers, not by swapping one view tree for another.
- **Respect the safe area.** Controls and text stay inside it; only backgrounds, hero art and the 3D canvas run under the bars and the Dynamic Island.
- **Use the system's margins.** Content lines up with the container's margins; let lists, forms and toolbars inset themselves. Don't write margin values.
- Readable width for long text (help pages, model descriptions): keep it in a column, not across a wide window.

## How it works
- **Size classes.** The system sets them from the window, not the device. An iPhone in portrait is compact width, regular height; most iPhones in landscape are compact height; a full-screen iPad is regular in both; an iPad window can be any combination. Every combination can happen; design for all of them (HIG).
- **System containers adapt on their own:** `TabView(.sidebarAdaptable)` is a tab bar in compact width and can be a sidebar in regular width (`tab-bars.md`, `sidebars.md`); `NavigationSplitView` collapses into one stack; `.inspector` becomes a sheet; popovers become sheets. Build with them and the size classes mostly take care of themselves.
- **Our layout classes** decide the plate's arrangement: compact puts the canvas full screen with the inspector in a detent sheet; medium puts canvas and inspector side by side; expanded and large add the navigator column; compact height puts a narrow inspector over the canvas instead of a sheet (`docs/ui-design.md`, "Layout classes").
- **Safe area.** The area not covered by the status bar, the Dynamic Island, the home indicator, bars and the keyboard. `safeAreaInset` and `safeAreaBar` add our own bars to it; `safeAreaPadding` pads by the system's default when given no length. `ignoresSafeArea` is for backgrounds that should bleed.
- **Margins.** The container's layout margins are the standard space between content and the window's edge. iOS 27.1's `contentMargins(for: .container, edges:)` insets a view by them, and `GeometryProxy.contentMargins(for:)` reads them. They change with the window's width and can differ per side.
- **Readable width.** UIKit's `readableContentGuide` keeps text lines to a comfortable length. SwiftUI in iOS 27.2 has no equivalent modifier: `List` and `Form` inset themselves on wide windows; for free-standing text, put it in a split-view column or a sheet rather than across the whole window.
- **Dynamic Type.** At accessibility sizes, side-by-side views stack (`dynamicTypeSize.isAccessibilitySize`), rows grow, and text wraps rather than truncating.
- **iPhone Duo (iOS 27.1).** A folding iPhone reports its hinge: `onHingeChange` delivers a `DeviceHingeContext` whose `hinge` has a `status` (`.closed`, `.partiallyOpen`, `.fullyOpen`) and an `angle`; the hinge is `nil` where there's none. Lay out by size class as always (open, the window is simply bigger); use the hinge status only for posture-specific choices, such as keeping the live camera above the fold and its controls below when it's partly open. Prefer `status` over `angle`: updates to the angle come at the system's pace.
- **The vertical bar (iOS 27.1).** On some devices and states (iPhone Duo among them) the system can move the bars into a vertical bar along one side and turn the status bar with it (`toolbars.md`). `toolbarVerticalEdge` says which side it prefers, and container margins can then differ left and right. Read them; don't assume symmetric margins.

## How it appears and leaves
- **Resizing and rotating:** the system animates its own containers (a sidebar sliding in, a tab bar becoming a sidebar). Our rearrangements animate with them when they come from `AnyLayout` inside a `withAnimation` or the size change's own transaction; views keep their identity, so state and scroll positions stay.
- **Folding and unfolding:** the window changes size, and the same rules apply. A hinge change can drive an animated change of arrangement (`withAnimation(.smooth)`), never a jump to a different screen.
- **Haptic:** none for layout changes.
- **Reduce Motion:** rearrangements cross-fade instead of sliding; check `accessibilityReduceMotion` before adding any custom movement.

## Accessibility
- **Dynamic Type** is a layout input like width: every screen is previewed at a large accessibility size, and horizontal groups stack when the text needs the room.
- **Hit targets** stay at least 44 points at every size; compact layouts don't shrink controls to fit, they move them into menus or the overflow.
- **Reading order** follows the visual order, leading to trailing and top to bottom; with right-to-left languages, system layouts mirror on their own. Use `leading` and `trailing`, never `left` and `right`.
- **VoiceOver** moves through regions in a stable order when a layout rearranges: navigator, canvas, inspector.
- **Contrast** of content against `background` and `surface` holds in light, dark and Increase Contrast; Reduce Transparency turns glass solid but doesn't change layout.

## SwiftUI and UIKit
Our layout classes from the window's width, with the breakpoints passed in from the tokens rather than written here:

```swift
import SwiftUI

enum WorkspaceClass {
    case compact, medium, expanded, large
}

struct WorkspaceBreakpoints {
    let medium: CGFloat
    let expanded: CGFloat
    let large: CGFloat

    func layoutClass(forWidth width: CGFloat) -> WorkspaceClass {
        if width >= large { return .large }
        if width >= expanded { return .expanded }
        if width >= medium { return .medium }
        return .compact
    }
}

struct WorkspaceLayoutExample: View {
    let breakpoints: WorkspaceBreakpoints
    @State private var layoutClass = WorkspaceClass.compact
    @Environment(\.verticalSizeClass) private var verticalSizeClass

    var body: some View {
        Group {
            switch layoutClass {
            case .compact:
                Text(verticalSizeClass == .compact ? "Canvas, inspector beside it" : "Canvas, inspector in a sheet")
            case .medium:
                Text("Canvas and inspector side by side")
            case .expanded, .large:
                Text("Navigator, canvas and inspector")
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onGeometryChange(for: CGFloat.self) { proxy in
            proxy.size.width
        } action: { width in
            layoutClass = breakpoints.layoutClass(forWidth: width)
        }
    }
}
```

Rearranging without losing state: the same two views move from a row to a column when the width is compact or the text is large, and long text keeps to the container's margins (iOS 27.1):

```swift
import SwiftUI

struct PrintSummaryLayoutExample: View {
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var copies = 1

    private var stacks: Bool {
        horizontalSizeClass == .compact || dynamicTypeSize.isAccessibilitySize
    }

    var body: some View {
        let layout = stacks ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout(alignment: .top))
        ScrollView {
            layout {
                Rectangle()
                    .fill(.secondary.opacity(0.2))
                    .aspectRatio(1, contentMode: .fit)
                VStack(alignment: .leading) {
                    Text("Articulated dragon")
                        .font(.title2.bold())
                    Stepper("Copies: \(copies)", value: $copies, in: 1...10)
                    Text("Prints in one piece with no supports. The joints are printed in place, so the model moves straight off the plate.")
                }
            }
            .contentMargins(for: .container, edges: .horizontal)
        }
    }
}
```

iPhone Duo (iOS 27.1): the hinge's status, and a custom control kept on the side away from a vertical bar:

```swift
import SwiftUI

struct LiveCameraPostureExample: View {
    @State private var hingeStatus: DeviceHinge.Status?
    @Environment(\.toolbarVerticalEdge) private var verticalEdge

    var body: some View {
        Group {
            if hingeStatus == .partiallyOpen {
                VStack {
                    Text("Camera above the fold")
                    Text("Controls below the fold")
                }
            } else {
                Text("Camera with floating controls")
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .overlay(alignment: verticalEdge == .trailing ? .leading : .trailing) {
            Text("Layer scrubber")
        }
        .onHingeChange { _, newContext in
            withAnimation(.smooth) {
                hingeStatus = newContext.hinge?.status
            }
        }
    }
}
```

UIKit: size-class changes, the margin and readable guides, and the hinge:

```swift
import UIKit

final class HelpArticleViewController: UIViewController {
    private let stack = UIStackView()
    private let articleText = UILabel()

    override func viewDidLoad() {
        super.viewDidLoad()
        articleText.numberOfLines = 0
        articleText.adjustsFontForContentSizeCategory = true
        articleText.font = .preferredFont(forTextStyle: .body)
        stack.addArrangedSubview(UIImageView(image: UIImage(systemName: "printer")))
        stack.addArrangedSubview(articleText)
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: view.readableContentGuide.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: view.readableContentGuide.trailingAnchor),
            stack.topAnchor.constraint(equalTo: view.layoutMarginsGuide.topAnchor),
        ])
        updateAxis()

        registerForTraitChanges([UITraitHorizontalSizeClass.self, UITraitPreferredContentSizeCategory.self]) { (controller: HelpArticleViewController, _) in
            controller.updateAxis()
        }

        let hinge = UIHingeInteraction { [weak self] _, update in
            guard let self else { return }
            if update.hinge?.status == .partiallyOpen {
                self.stack.axis = .vertical
            } else {
                self.updateAxis()
            }
        }
        view.addInteraction(hinge)
    }

    private func updateAxis() {
        let compact = traitCollection.horizontalSizeClass == .compact
        let largeText = traitCollection.preferredContentSizeCategory.isAccessibilityCategory
        stack.axis = compact || largeText ? .vertical : .horizontal
    }
}
```
