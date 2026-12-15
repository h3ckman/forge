# Materials and Liquid Glass

The see-through layers iOS draws behind content and controls: blurred materials for content that must sit over something busy, and Liquid Glass for the control layer that floats above everything.

**SwiftUI:** `Material` (`.ultraThinMaterial`, `.thinMaterial`, `.regularMaterial`, `.thickMaterial`) as a `ShapeStyle`; `Glass` (`.regular`, `.clear`, `.identity`, `.tint(_:)`, `.interactive(_:)`) with `.glassEffect(_:in:)`; `GlassEffectContainer`, `.glassEffectID(_:in:)`, `.glassEffectUnion(id:namespace:)`, `.glassEffectTransition(_:)`; `.buttonStyle(.glass)` and `.glassProminent`; `ConcentricRectangle`. **UIKit:** `UIBlurEffect` in a `UIVisualEffectView`; `UIGlassEffect` and `UIGlassContainerEffect` in a `UIVisualEffectView`; `UIButton.Configuration.glass()`. **Roles:** `surface` and `surface-secondary` (solid content), `tint` (a tinted glass control, sparingly), `text-primary` and `text-secondary` (on any material, through the system's vibrant styles).

## When to use
- **Glass only on the control layer; content cards are solid** (convention 14). Bars, tab bars, toolbars, menus, popovers, sheets, alerts, search fields, sliders and toggles already wear Liquid Glass. Never add `.glassEffect` to them.
- Use `.glassEffect` only for **custom floating controls** that the system has no component for: the plate's vertical control capsule, a hint pill over the camera, a playback card over the layer preview (the "Full-screen canvas, floating chrome" paradigm, §1). Prefer `.buttonStyle(.glass)` or `.glassProminent` for a single floating button: it's the same glass with the press behaviour built in.
- Group nearby floating controls in one `GlassEffectContainer` so they read as one surface, blend when close and morph into each other.
- Use a **material** (not glass) when content must sit over an image or a 3D view and stay readable: a caption strip over a render, a legend over the G-code view. Pick the thinnest material that keeps the text readable: `.ultraThinMaterial` over calm backgrounds, `.thickMaterial` over busy ones.
- Content (model cards, print history rows, settings cards) uses the solid `surface` roles, not a material and not glass.
- One accent per app (convention 7): tint glass with `tint` only for the one primary floating action. Don't tint every capsule.
- Not for decoration. If a control isn't floating over content, it doesn't need glass.

## How it works
- **Materials** blur and desaturate what's behind them and add a light or dark wash that follows the colour scheme. The four weights run from `.ultraThinMaterial` (most see-through) to `.thickMaterial` (most opaque); `.ultraThickMaterial` and `.bar` also exist. Text and symbols on a material should use the hierarchical styles (`.primary`, `.secondary`, `.tertiary`), which turn vibrant on materials so they stay legible.
- **Liquid Glass** bends and reflects the content behind it, picks up its colour, and adapts its own shadow and tint to light and dark content scrolling under it. It isn't a blur: it's a lens.
  - `Glass.regular` is the default: adaptive, readable over anything.
  - `Glass.clear` is more transparent and lets rich media show through. Use it only over photos, video or the camera, with bold, bright content on top, and add a dimming layer under it if the content behind is bright.
  - `Glass.identity` turns the effect off without changing the view tree, for a control that loses its glass in some state.
  - `.tint(_:)` colours the glass, for the one primary action. `.interactive()` makes custom glass react to touch (it scales, bounces and shimmers), like system buttons do.
- **Containers and morphing.** Inside a `GlassEffectContainer`, glass shapes that come close blend like droplets. Give each a `.glassEffectID` in a shared `Namespace` and the system morphs one into another when views appear, disappear or move. `.glassEffectUnion` merges separate views into a single glass shape. `.glassEffectTransition(.materialize)` fades glass in and out in place instead of morphing.
- **Concentric shapes.** `ConcentricRectangle` takes its corners from its container (a sheet, a window, the screen), so a button near the edge of a sheet curves with the sheet. Use it for custom glass or backgrounds that sit inside another rounded shape, instead of picking a radius.
- **What the system draws for you:** bars, tab bars (with the floating capsule and its minimizing), toolbars and their grouped buttons, sheets (glass at partial detents, solid when full height), menus and popovers growing from their source, the keyboard, alerts, and the scroll edge effect under bars. Designs place these as they are.
- **iPhone and iPad:** the same materials and glass. On iPad, sidebars and inspectors float as glass panes over the content; with windows, glass also reflects the wallpaper and other windows behind it.
- **iOS 27: the Liquid Glass slider.** Settings (Display & Brightness) has a Liquid Glass slider with three stops: **More Clear, Default, More Tinted**. It changes how frosted and opaque every piece of glass is, system-wide. **It is a review setting with no API**: an app can't read it or override it, and doesn't need to. Review every screen with floating glass at both ends of the slider (over a bright render, over the webcam, in light and dark). Apps see only the two accessibility settings below.

## How it appears and leaves
- **Glass grows from its source.** A menu or popover springs out of the glass button that opened it; a toolbar button that gains a sibling splits into two capsules; a tab bar shrinks to a circle on scroll. Custom floating controls do the same through `GlassEffectContainer` and `glassEffectID`: wrap the change in `withAnimation` and the shapes morph.
- **Materialize:** glass that has no partner to morph from fades and sharpens in place (`.glassEffectTransition(.materialize)`). Use `.identity` to switch it off for views that should just appear.
- **Interactive glass** gives a small squash and a light flex on touch, then settles back on a spring.
- **Haptic:** none from glass itself. Controls keep their own (a toggle's tick, a slider's detents).
- **Reduce Motion:** morphs become cross-fades; the interactive flex and the light moving across the glass are toned down. Nothing to code: the system does it.

## Accessibility
- **Reduce Transparency** (Settings › Accessibility › Display & Text Size) makes glass and materials frosted and nearly opaque. Read it with `@Environment(\.accessibilityReduceTransparency)` only for custom backgrounds that aren't a material or glass; system glass adapts by itself.
- **Increase Contrast** adds a visible border to glass and darkens text on it. Read `@Environment(\.colorSchemeContrast)` (`.increased`) for custom shapes that need an outline.
- **Contrast:** text on glass or a material uses the hierarchical styles, never a fixed colour. Check custom floating controls over the brightest and darkest content they float over, at both ends of the Liquid Glass slider.
- **VoiceOver:** glass is decoration and isn't read. Floating controls need labels like any button.
- **Dynamic Type:** glass capsules grow with their content; don't fix their height.
- **Hit targets:** a floating glass control is at least 44 by 44 points; group small icons in one capsule rather than shrinking them.

## SwiftUI and UIKit
A caption strip on a material over a render, and a solid content card beside it (convention 14):

```swift
import SwiftUI

struct MaterialCaptionExample: View {
    var body: some View {
        VStack {
            Image(systemName: "cube.transparent")
                .resizable()
                .scaledToFit()
                .overlay(alignment: .bottom) {
                    Text("Benchy · 0.12 mm · PLA+")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .padding()
                        .frame(maxWidth: .infinity)
                        .background(.thinMaterial)
                }
            GroupBox("Last print") {
                Text("Finished in 2 h 14 min")
                    .foregroundStyle(.secondary)
            }
        }
        .padding()
    }
}
```

Floating canvas controls: a vertical glass group that grows a layers button when the G-code view is on, morphing in and out:

```swift
import SwiftUI

struct FloatingCanvasControlsExample: View {
    @Namespace private var glassNamespace
    @State private var showsGCode = false

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Color.gray.opacity(0.2).ignoresSafeArea()
            GlassEffectContainer {
                VStack {
                    Button {
                        withAnimation { showsGCode.toggle() }
                    } label: {
                        Image(systemName: showsGCode ? "cube" : "list.bullet.indent")
                            .frame(minWidth: 44, minHeight: 44)
                    }
                    .accessibilityLabel(showsGCode ? "Show model" : "Show G-code")
                    .glassEffect(.regular.interactive())
                    .glassEffectID("mode", in: glassNamespace)

                    if showsGCode {
                        Button {
                        } label: {
                            Image(systemName: "square.3.layers.3d")
                                .frame(minWidth: 44, minHeight: 44)
                        }
                        .accessibilityLabel("Layers")
                        .glassEffect(.regular.interactive())
                        .glassEffectID("layers", in: glassNamespace)
                    }
                }
            }
            .padding()
        }
    }
}
```

Two buttons merged into one capsule, a tinted primary action, and glass that materializes in place:

```swift
import SwiftUI

struct GlassUnionExample: View {
    @Namespace private var unionNamespace
    @State private var showsHint = true

    var body: some View {
        ZStack(alignment: .bottom) {
            Color.black.ignoresSafeArea()
            GlassEffectContainer {
                VStack {
                    if showsHint {
                        Text("Walk slowly around the object")
                            .font(.callout)
                            .padding()
                            .glassEffect(.clear)
                            .glassEffectTransition(.materialize)
                    }
                    HStack {
                        Button("Zoom out", systemImage: "minus.magnifyingglass") {}
                            .labelStyle(.iconOnly)
                            .padding()
                            .glassEffect()
                            .glassEffectUnion(id: "zoom", namespace: unionNamespace)
                        Button("Zoom in", systemImage: "plus.magnifyingglass") {}
                            .labelStyle(.iconOnly)
                            .padding()
                            .glassEffect()
                            .glassEffectUnion(id: "zoom", namespace: unionNamespace)
                        Button("Capture") {
                            withAnimation { showsHint = false }
                        }
                        .buttonStyle(.glassProminent)
                    }
                }
            }
            .padding()
        }
    }
}
```

A background that follows its container's corners, and a custom outline only when the reader asks for more contrast or less transparency:

```swift
import SwiftUI

struct ConcentricAndAccessibilityExample: View {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var contrast

    var body: some View {
        VStack {
            Spacer()
            Text("Slicing for Ender 3 Pro")
                .frame(maxWidth: .infinity)
                .padding()
                .background(
                    reduceTransparency ? AnyShapeStyle(Color(uiColor: .secondarySystemBackground)) : AnyShapeStyle(.regularMaterial),
                    in: ConcentricRectangle()
                )
                .overlay {
                    if contrast == .increased {
                        ConcentricRectangle().stroke(Color(uiColor: .separator))
                    }
                }
        }
        .padding()
        .presentationDetents([.medium])
    }
}
```

UIKit: two glass buttons in one container, so they blend when close, and a single glass button:

```swift
import UIKit

final class FloatingGlassViewController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        let container = UIVisualEffectView(effect: UIGlassContainerEffect())
        let stack = UIStackView(arrangedSubviews: [
            glassButton(symbol: "house", label: "Reset view"),
            glassButton(symbol: "square.3.layers.3d", label: "Layers"),
        ])
        stack.axis = .vertical
        stack.translatesAutoresizingMaskIntoConstraints = false
        container.contentView.addSubview(stack)
        container.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(container)

        var config = UIButton.Configuration.prominentGlass()
        config.title = "Slice"
        let slice = UIButton(configuration: config)
        slice.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(slice)

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: container.contentView.topAnchor),
            stack.bottomAnchor.constraint(equalTo: container.contentView.bottomAnchor),
            stack.leadingAnchor.constraint(equalTo: container.contentView.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: container.contentView.trailingAnchor),
            container.trailingAnchor.constraint(equalTo: view.layoutMarginsGuide.trailingAnchor),
            container.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            slice.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            slice.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor),
        ])
    }

    private func glassButton(symbol: String, label: String) -> UIView {
        let glass = UIGlassEffect(style: .regular)
        glass.isInteractive = true
        let piece = UIVisualEffectView(effect: glass)
        let button = UIButton(configuration: .plain())
        button.configuration?.image = UIImage(systemName: symbol)
        button.accessibilityLabel = label
        button.translatesAutoresizingMaskIntoConstraints = false
        piece.contentView.addSubview(button)
        NSLayoutConstraint.activate([
            button.widthAnchor.constraint(greaterThanOrEqualToConstant: 44),
            button.heightAnchor.constraint(greaterThanOrEqualToConstant: 44),
            button.topAnchor.constraint(equalTo: piece.contentView.topAnchor),
            button.bottomAnchor.constraint(equalTo: piece.contentView.bottomAnchor),
            button.leadingAnchor.constraint(equalTo: piece.contentView.leadingAnchor),
            button.trailingAnchor.constraint(equalTo: piece.contentView.trailingAnchor),
        ])
        return piece
    }

    /// Only custom, non-glass backgrounds need this; system glass adapts by itself.
    var needsSolidCustomBackground: Bool {
        UIAccessibility.isReduceTransparencyEnabled || UIAccessibility.isDarkerSystemColorsEnabled
    }
}
```
