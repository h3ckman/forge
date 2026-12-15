# Object Capture

Apple's guided scanner that walks people round a real object with the camera, takes the photos a 3D model needs, and shows how much of the object is covered; Thingforge uses it as it is for Create › Scan.

**SwiftUI:** RealityKit's `ObjectCaptureSession` (`start(imagesDirectory:configuration:)`, `startDetecting()`, `startCapturing()`, `beginNewScanPass()`, `beginNewScanPassAfterFlip()`, `finish()`, `cancel()`, `state`, `feedback`, `userCompletedScanPass`), `ObjectCaptureView` (the live camera with its overlays), `ObjectCapturePointCloudView` (the review of what was captured); `PhotogrammetrySession` afterwards to build the model. **UIKit:** none: host the SwiftUI views in a `UIHostingController`. **Roles:** `tint` (the one primary floating action), `text-primary` on glass; the reticle, bounding box, points and dial are drawn by the system in its own colours.

## When to use
- Create › Scan, to turn a real object into a printable model, on an iPhone or iPad with LiDAR (`ObjectCaptureSession.isSupported`). On devices without it, hide the option and say why in one line; offer import instead.
- Use the system's views as they are. Thingforge adds only the floating controls around them (Continue, Finish, Flip, a hint pill) and the steps before and after (naming, review, reconstruction).
- Always on device (D-24). The detailed reconstruction on the Mac helper is an opt-in for later.
- Not for flat things (use the document camera) or for codes and labels (use the live scanner).

## How it works
- **States:** `.initializing` → `.ready` → `.detecting` (a box appears around the object; the reader adjusts it) → `.capturing` → `.finishing` → `.completed`, or `.failed`. The app moves the session along with buttons: Continue calls `startDetecting()`, Start calls `startCapturing()`, Finish calls `finish()`.
- **Ready:** a reticle in the middle of the view; the reader points it at the object on a plain, well-lit surface.
- **Detecting:** a bounding box snaps round the object; its edges and corners can be dragged to fit.
- **Capturing: the dial.** A ring of ticks sits on the ground round the object. As the reader walks slowly round, the ticks fill in where enough photos have been taken; the dial is full when one pass is done (`userCompletedScanPass`). The system shoots automatically.
- **More passes:** offer "Scan Again" (`beginNewScanPass()`) for a higher or lower angle, and "Flip" (`beginNewScanPassAfterFlip()`) when the object can be turned over to capture its underside. Three passes give the best models.
- **Feedback:** the session reports problems (`feedback`): too close, too far, moving too fast, too dark, out of view, not flippable. Show them one at a time in a hint pill over the camera.
- **Review:** after a pass, `ObjectCapturePointCloudView` shows the captured points as a 3D cloud the reader can spin, with `.showShotLocations()` for where photos were taken.
- **Output:** images and a checkpoint go into the folders you give; a `PhotogrammetrySession` then builds a USDZ. Object Capture's output is Y-up and in meters: convert to millimeters and Z-up before writing STL (CLAUDE.md, hard constraints).
- **iPhone and iPad:** the same flow; iPad Pro has LiDAR. Lay out the floating controls by size class: a bottom row on iPhone, a trailing column in wide iPad windows.

## How it appears and leaves
- The scan is a full-screen cover: the camera fills the screen, the tab bar and status bar hide (see the status bar guide), and the floating controls sit over it in one `GlassEffectContainer`.
- The bounding box animates in round the object when detection starts; the dial replaces it round the object when capturing starts and fills tick by tick.
- Between passes, the point cloud review slides up as a sheet; the camera resumes when it's dismissed.
- Controls change in place as the state moves on (Continue becomes Start, Start becomes Finish), morphing through `glassEffectID`.
- **Haptic:** add `.sensoryFeedback(.success, trigger:)` when a pass completes; leave the capture itself to the system.
- **Reduce Motion:** the box and dial appear without growing; the dial still fills.

## Accessibility
- VoiceOver can't see the camera, so the hint pill carries every instruction in words and is announced as it changes (`AccessibilityNotification.Announcement`). Announce pass completion and the shot count.
- Each floating control has a short label ("Start capturing", "Flip object", "Finish").
- Dynamic Type grows the hint pill and button labels; keep them inside the safe area.
- Contrast: hint text on `.clear` glass over a busy camera needs a dimming layer or `.regular` glass.
- Offer import from Files as an alternative for people who can't walk round an object.

## SwiftUI and UIKit
The scan screen: the session's view, controls that follow its state, and the hint pill:

```swift
import RealityKit
import SwiftUI

struct ScanObjectExample: View {
    @State private var session = ObjectCaptureSession()
    @State private var showsReview = false
    let imagesFolder: URL

    var body: some View {
        ObjectCaptureView(session: session) {
            VStack {
                if let hint {
                    Text(hint)
                        .font(.callout)
                        .padding()
                        .glassEffect()
                }
                Spacer()
                controls
            }
            .padding()
        }
        .ignoresSafeArea()
        .statusBarHidden()
        .task {
            guard ObjectCaptureSession.isSupported else { return }
            session.start(imagesDirectory: imagesFolder)
        }
        .sensoryFeedback(.success, trigger: session.userCompletedScanPass)
        .sheet(isPresented: $showsReview) {
            ObjectCapturePointCloudView(session: session)
                .showShotLocations()
        }
    }

    @ViewBuilder private var controls: some View {
        GlassEffectContainer {
            HStack {
                switch session.state {
                case .ready:
                    Button("Continue") { _ = session.startDetecting() }
                        .buttonStyle(.glassProminent)
                case .detecting:
                    Button("Start Capturing") { session.startCapturing() }
                        .buttonStyle(.glassProminent)
                case .capturing where session.userCompletedScanPass:
                    Button("Review") { showsReview = true }
                        .buttonStyle(.glass)
                    Button("Flip") { session.beginNewScanPassAfterFlip() }
                        .buttonStyle(.glass)
                    Button("Finish") { session.finish() }
                        .buttonStyle(.glassProminent)
                default:
                    EmptyView()
                }
            }
        }
    }

    private var hint: String? {
        if session.feedback.contains(.objectTooClose) { return "Move back a little" }
        if session.feedback.contains(.objectTooFar) { return "Move closer" }
        if session.feedback.contains(.movingTooFast) { return "Slow down" }
        if session.feedback.contains(.environmentTooDark) { return "Find more light" }
        if session.feedback.contains(.outOfFieldOfView) { return "Point the camera at the object" }
        if session.state == .capturing { return "Walk slowly around the object" }
        return nil
    }
}
```

Building the model on device once capturing has finished:

```swift
import Foundation
import RealityKit

enum ScanReconstruction {
    static func buildModel(from images: URL, to model: URL) async throws {
        let session = try PhotogrammetrySession(input: images)
        try session.process(requests: [.modelFile(url: model, detail: .reduced)])
        for try await output in session.outputs {
            switch output {
            case .requestProgress(_, let fraction):
                print("Building model:", fraction)
            case .processingComplete:
                return
            case .requestError(_, let error):
                throw error
            default:
                continue
            }
        }
    }
}
```
