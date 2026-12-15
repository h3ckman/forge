# Scroll edge effects

The soft or hard fade the system draws where scrolling content passes under floating controls, so the controls stay legible without a bar background.

**SwiftUI:** automatic on every `ScrollView` and `List` under bars; `.scrollEdgeEffectStyle(.soft | .hard | .automatic, for: edges)`, `.scrollEdgeEffectHidden(_:for:)`, `.safeAreaBar(edge:)` for a custom bar that takes part in the effect, and `.backgroundExtensionEffect()` for art that runs under a sidebar or inspector. **UIKit:** `UIScrollView.topEdgeEffect` and `bottomEdgeEffect` (`.style`, `.isHidden`), `UIScrollEdgeElementContainerInteraction` for custom overlays, `UIBackgroundExtensionView`. **Roles:** none of ours: the effect samples the content and the `background` beneath it. Never paint a `background` or `surface` strip behind bars instead.

## When to use
- **Always, by default.** Since iOS 26 bars have no background: navigation bars, toolbars, tab bars and floating controls rely on the edge effect to separate themselves from content (convention 14: glass only on the control layer). Leave it on.
- **Soft** (the iOS default): content blurs and fades gently under the controls. Right for almost every page.
- **Hard:** a nearly opaque, straight edge. For pages where content right under the bar must not be half-visible: a table with pinned column headers, dense text, or a canvas whose edge would read as part of a tool. Use it sparingly and on the edge that needs it.
- **A custom bar of ours** (the pinned chip row on Discover and Library, a segmented capsule under the title) goes in `.safeAreaBar(edge: .top)` so the scroll view insets under it and the edge effect extends behind it. Don't stack it in a `VStack` above the scroll view, and don't give it a background.
- **Hidden** (`.scrollEdgeEffectHidden`) only where nothing floats over that edge, or where the content is itself the background (a full-bleed hero at the top of a detail page with floating controls, if the hero is designed for it).
- **Background extension** for full-bleed art beside a sidebar or inspector on iPad: a model's hero image, a Discover banner. Once per screen at most (HIG; it costs rendering). Never on the live 3D canvas or the webcam: those draw their own full frame.

## How it works
- The effect lives at the edges of a scroll view where content meets the safe area inset by bars. It appears only while content is actually under the controls; at rest at the top, there's nothing to fade.
- **Shape:** the effect follows the controls above it. Over a navigation bar with two capsules, the blur is strongest behind the capsules and the title.
- **Styles:** `.automatic` (the system picks per platform and context; soft on iPhone), `.soft`, `.hard`. `nil` resets to the inherited style.
- **`safeAreaBar(edge:)`** works like `safeAreaInset(edge:)` (the bar's height insets the safe area, so content starts below it) and also extends the scroll edge effect under the bar. iOS 26 and later.
- **`backgroundExtensionEffect()`** copies the view into mirrored, blurred copies on every edge that has safe area to fill (under a sidebar, an inspector, the status bar) so the art seems to continue under the glass. The original stays where it is, uncropped.
- **iPhone and iPad:** the same API; on iPad the sidebar and inspector add edges that background extension can fill. Glass and edge effects adapt to light and dark.

## How it appears and leaves
- The effect fades in as content scrolls under a control and fades out as it leaves; it tracks the scroll, with no animation of its own.
- When a bar changes (a large title folding in, a tab bar minimizing), the effect's shape follows the controls.
- **Haptic:** none.
- **Reduce Motion:** no change; the effect follows scrolling directly.

## Accessibility
- The effect exists for legibility: keep it, especially over renders and photos. Check controls over the brightest and darkest content in both appearances.
- Reduce Transparency makes bars and controls frostier; Increase Contrast adds borders to the controls. The system does both.
- Content under the effect is still there: VoiceOver and scrolling reach it, and the safe area insets keep the first and last rows clear of the controls when scrolled to the ends.
- Don't put text people must read in the effect's zone at rest; the safe area keeps it out if layouts respect it.

## SwiftUI and UIKit
A pinned chip row in a `safeAreaBar` that joins the edge effect, with a hard bottom edge for a dense list:

```swift
import SwiftUI

struct DiscoverChipsExample: View {
    @State private var section = "Featured"
    private let sections = ["Featured", "Originals", "Minis", "Household", "Tools"]

    var body: some View {
        NavigationStack {
            List(0..<40, id: \.self) { index in
                Text("\(section) model \(index + 1)")
            }
            .navigationTitle("Discover")
            .safeAreaBar(edge: .top) {
                ScrollView(.horizontal) {
                    HStack {
                        ForEach(sections, id: \.self) { name in
                            SectionChip(name: name, isSelected: name == section) { section = name }
                        }
                    }
                }
                .scrollIndicators(.hidden)
                .safeAreaPadding(.horizontal)
            }
            .scrollEdgeEffectStyle(.hard, for: .bottom)
        }
    }
}

struct SectionChip: View {
    let name: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        if isSelected {
            Button(name, action: action)
                .buttonStyle(.glassProminent)
                .accessibilityAddTraits(.isSelected)
        } else {
            Button(name, action: action)
                .buttonStyle(.glass)
        }
    }
}
```

A model page with floating controls over a full-bleed hero, and the hero extended under an iPad inspector:

```swift
import SwiftUI

struct ModelHeroExample: View {
    @State private var showsDetails = true

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading) {
                    Rectangle()
                        .fill(.secondary.opacity(0.3))
                        .aspectRatio(4 / 3, contentMode: .fit)
                        .backgroundExtensionEffect()
                    Text("Articulated dragon")
                        .font(.title2.bold())
                }
            }
            .ignoresSafeArea(edges: .top)
            .scrollEdgeEffectStyle(.soft, for: .top)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Save", systemImage: "bookmark") { }
                }
            }
            .inspector(isPresented: $showsDetails) {
                Text("License: CC BY 4.0")
            }
        }
    }
}
```

UIKit: a hard top edge, a custom bottom overlay that shapes the effect, and background extension:

```swift
import UIKit

final class PrinterFilesEdgeViewController: UIViewController {
    private let scrollView = UIScrollView()
    private let buttonContainer = UIView()

    override func viewDidLoad() {
        super.viewDidLoad()
        scrollView.frame = view.bounds
        scrollView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        scrollView.topEdgeEffect.style = .hard
        view.addSubview(scrollView)

        let interaction = UIScrollEdgeElementContainerInteraction()
        interaction.scrollView = scrollView
        interaction.edge = .bottom
        buttonContainer.addInteraction(interaction)
        view.addSubview(buttonContainer)
    }
}

final class ModelHeroBackgroundView: UIView {
    let extensionView = UIBackgroundExtensionView()

    override init(frame: CGRect) {
        super.init(frame: frame)
        extensionView.contentView = UIImageView(image: UIImage(systemName: "cube"))
        addSubview(extensionView)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }
}
```
