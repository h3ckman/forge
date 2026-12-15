# AR coaching

The system's animated instructions that show people how to move the device until an AR session can track the world or find a surface; Thingforge uses it as it is before placing a model in the room.

**SwiftUI:** none of its own: host ARKit's `ARCoachingOverlayView` over a RealityKit `ARView` in a `UIViewRepresentable`. **UIKit:** `ARCoachingOverlayView` with `session`, `goal` (`.tracking`, `.horizontalPlane`, `.verticalPlane`, `.anyPlane`, `.geoTracking`), `activatesAutomatically`, `setActive(_:animated:)` and `ARCoachingOverlayViewDelegate`. **Roles:** none: the overlay draws itself; the app's floating controls keep `tint` for the one primary action.

## When to use
- Before anything that needs the device to understand the room: previewing a model at real size on a desk or the floor before printing, checking that a part fits a shelf, measuring a gap.
- Pick the goal for the task: `.horizontalPlane` to place a model on a desk or floor, `.verticalPlane` for a wall mount, `.anyPlane` when either will do, `.tracking` when you only need the device's position.
- Let it activate automatically: it appears when tracking is lost and goes away when it's back. Don't add your own "move your phone" text while it shows.
- Not for Object Capture: the scanner has its own guidance (see the Object Capture guide).

## How it works
- The overlay dims the camera view and shows an animated device moving in the way the reader should move theirs, with a short line of text ("Move iPhone to start", "Find a flat surface"). The animation and words come from the system and follow the goal.
- When the session finds what the goal needs, the overlay fades away and the delegate is told; then show the app's placement controls.
- If tracking is lost later (the camera is covered, the device moves too fast), the overlay comes back on its own. If relocalizing fails it offers a **Start Over** button; the delegate's `coachingOverlayViewDidRequestSessionReset` resets the session.
- Hide or disable the app's floating controls while it's active (`coachingOverlayViewWillActivate`) so nothing competes with it.
- **iPhone and iPad:** the same overlay; it names the right device in its text. Lay out the placement controls by size class.

## How it appears and leaves
- It fades in over the camera with the animated device; when the goal is met it fades out and the camera brightens.
- Coming back after a tracking loss is the same fade in.
- **Haptic:** none from the overlay. When the model lands on a surface, use `.sensoryFeedback(.impact, trigger:)` once.
- **Reduce Motion:** the system keeps the device animation short and calm.

## Accessibility
- VoiceOver reads the overlay's instructions. Announce when coaching ends ("Surface found. Tap to place the model.").
- The overlay's Start Over button is a system button with its own label.
- Offer a way to view the model without AR (the ordinary 3D viewer) for people who can't move the device freely.
- Contrast and Dynamic Type are handled by the overlay; keep your own controls out from under it.

## SwiftUI and UIKit
A real-size model preview with the coaching overlay looking for a horizontal surface:

```swift
import ARKit
import RealityKit
import SwiftUI

struct ARPlacementExample: View {
    @State private var coachingActive = true

    var body: some View {
        ZStack(alignment: .bottom) {
            ARPlacementView(coachingActive: $coachingActive)
                .ignoresSafeArea()
            if !coachingActive {
                Button("Place Model") {}
                    .buttonStyle(.glassProminent)
                    .padding()
            }
        }
        .statusBarHidden()
    }
}

struct ARPlacementView: UIViewRepresentable {
    @Binding var coachingActive: Bool

    func makeCoordinator() -> Coordinator { Coordinator(coachingActive: $coachingActive) }

    func makeUIView(context: Context) -> ARView {
        let arView = ARView(frame: .zero)
        let configuration = ARWorldTrackingConfiguration()
        configuration.planeDetection = [.horizontal]
        arView.session.run(configuration)

        let coaching = ARCoachingOverlayView()
        coaching.session = arView.session
        coaching.goal = .horizontalPlane
        coaching.activatesAutomatically = true
        coaching.delegate = context.coordinator
        coaching.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        arView.addSubview(coaching)
        return arView
    }

    func updateUIView(_ uiView: ARView, context: Context) {}

    final class Coordinator: NSObject, ARCoachingOverlayViewDelegate {
        @Binding var coachingActive: Bool

        init(coachingActive: Binding<Bool>) {
            _coachingActive = coachingActive
        }

        func coachingOverlayViewWillActivate(_ coachingOverlayView: ARCoachingOverlayView) {
            coachingActive = true
        }

        func coachingOverlayViewDidDeactivate(_ coachingOverlayView: ARCoachingOverlayView) {
            coachingActive = false
            UIAccessibility.post(notification: .announcement, argument: "Surface found. Tap Place Model.")
        }

        func coachingOverlayViewDidRequestSessionReset(_ coachingOverlayView: ARCoachingOverlayView) {
            guard let session = coachingOverlayView.session else { return }
            let configuration = ARWorldTrackingConfiguration()
            configuration.planeDetection = [.horizontal]
            session.run(configuration, options: [.resetTracking, .removeExistingAnchors])
        }
    }
}
```

UIKit:

```swift
import ARKit
import RealityKit
import UIKit

final class WallMountPreviewViewController: UIViewController, ARCoachingOverlayViewDelegate {
    private let arView = ARView(frame: .zero)
    private let coaching = ARCoachingOverlayView()

    override func viewDidLoad() {
        super.viewDidLoad()
        arView.frame = view.bounds
        arView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(arView)

        coaching.session = arView.session
        coaching.goal = .verticalPlane
        coaching.delegate = self
        coaching.frame = view.bounds
        coaching.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(coaching)
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        let configuration = ARWorldTrackingConfiguration()
        configuration.planeDetection = [.vertical]
        arView.session.run(configuration)
        coaching.setActive(true, animated: animated)
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        arView.session.pause()
    }
}
```
