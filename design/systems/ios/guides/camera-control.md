# Camera Control

The hardware button on the side of recent iPhones that takes a picture with a click and, with a light press and a slide, adjusts camera settings in a glass overlay beside it; apps offer it their own settings and receive its clicks.

**SwiftUI:** `.onCameraCaptureEvent(isEnabled:defaultSoundDisabled:action:)` (from AVKit, imported with SwiftUI) for the click, also sent by the volume buttons. **UIKit:** `AVCaptureEventInteraction` for the click; AVFoundation's `AVCaptureControl` subclasses added to an `AVCaptureSession`: `AVCaptureSystemZoomSlider`, `AVCaptureSystemExposureBiasSlider`, `AVCaptureSlider`, `AVCaptureIndexPicker`, with `supportsControls`, `maxControlsCount`, `canAddControl(_:)`, `addControl(_:)` and `setControlsDelegate(_:queue:)`. **Roles:** none in the overlay: it's the system's glass. Your own on-screen controls keep `tint` for the shutter.

## When to use
- On any capture screen with a live camera that Thingforge drives itself: photographing a finished print for its record, a reference photo before a scan, the inline viewfinder for a printer's QR code.
- **The click** always takes the screen's main capture (the photo). The volume buttons do the same. Never map it to anything else.
- **The slide:** offer the system zoom slider first (people expect it), then at most a few settings that matter for this screen: exposure, and perhaps a picker for a framing grid. Each control is one setting, with a symbol and a short name.
- Put every setting on screen as well: not every iPhone has Camera Control, and iPads don't.
- Not in Object Capture: it runs its own camera session; the scan's controls stay on screen.

## How it works
- **Light press** shows the overlay beside the button with the current control; **slide** adjusts it; **light double-press** shows the list of controls to switch between; a full **click** captures.
- **System controls** (`AVCaptureSystemZoomSlider`, `AVCaptureSystemExposureBiasSlider`) are tied to a capture device and change it directly, with the same look and behaviour as in the Camera app. Give them an action to keep your own UI in sync.
- **Custom controls:** `AVCaptureSlider` for one value over a range or a list of values (with a localized format such as "%.0f%%"), `AVCaptureIndexPicker` for one choice from a short list of named options. Their actions run on a queue you choose; update the device there and your UI on the main actor.
- **Limits:** check `supportsControls` (false on devices without the button) and add no more than `maxControlsCount`, each after `canAddControl`. Controls belong to the session; they're active while it runs.
- **Delegate:** `sessionControlsWillEnterFullscreenAppearance` tells you the overlay is taking over: hide on-screen controls that would duplicate it, and bring them back on `WillExitFullscreenAppearance`.
- **The click** arrives as a capture event with a phase: `.began` on press, `.ended` on release (capture here), `.cancelled` if the press was interrupted. Use `defaultSoundDisabled` only if you play your own shutter sound.
- **iPhone only:** the button is on iPhone 16 and later. Events from the volume buttons arrive on any iPhone and on iPad.

## How it appears and leaves
- The overlay slides out from the edge beside the button in glass on a light press, follows the finger as it slides, and slides back after a moment of no touch.
- While it shows, the system dims or hides parts of the camera UI; your own controls should step back too (see the delegate above).
- **Haptic:** the button itself gives the click and the detents as values change; don't add any. Add `.sensoryFeedback(.success, trigger:)` only when a capture is saved.
- **Reduce Motion:** the overlay fades in and out.

## Accessibility
- VoiceOver reads the overlay's control names and values; give custom controls clear localized titles and value formats.
- Every action on Camera Control also exists on screen (a shutter button, an on-screen zoom and exposure), so people without the button or who can't press it lightly lose nothing.
- Announce a saved capture ("Photo added to the print record").
- Dynamic Type and contrast in the overlay are handled by the system.

## SwiftUI and UIKit
A capture screen whose click takes the photo, with the camera session offering zoom, exposure, focus and a grid picker to Camera Control:

```swift
import AVFoundation
import AVKit
import SwiftUI

final class PrintPhotoCamera: NSObject, AVCaptureSessionControlsDelegate {
    let session = AVCaptureSession()
    private let photoOutput = AVCapturePhotoOutput()
    private let controlsQueue = DispatchQueue(label: "app.thingforge.camera-controls")
    var onGridChange: (@MainActor (Int) -> Void)?

    func configure() {
        guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
              let input = try? AVCaptureDeviceInput(device: device) else { return }
        session.beginConfiguration()
        if session.canAddInput(input) { session.addInput(input) }
        if session.canAddOutput(photoOutput) { session.addOutput(photoOutput) }

        if session.supportsControls {
            let zoom = AVCaptureSystemZoomSlider(device: device)
            let exposure = AVCaptureSystemExposureBiasSlider(device: device)

            let focus = AVCaptureSlider("Focus", symbolName: "camera.macro", in: 0...1)
            focus.setActionQueue(controlsQueue) { position in
                guard (try? device.lockForConfiguration()) != nil else { return }
                device.setFocusModeLocked(lensPosition: position)
                device.unlockForConfiguration()
            }

            let grid = AVCaptureIndexPicker("Grid", symbolName: "grid", localizedIndexTitles: ["Off", "Thirds", "Square"])
            grid.setActionQueue(controlsQueue) { [weak self] index in
                Task { @MainActor in self?.onGridChange?(index) }
            }

            for control in [zoom, exposure, focus, grid].prefix(session.maxControlsCount) where session.canAddControl(control) {
                session.addControl(control)
            }
            session.setControlsDelegate(self, queue: controlsQueue)
        }
        session.commitConfiguration()
        controlsQueue.async { [session] in session.startRunning() }
    }

    func capture() {
        photoOutput.capturePhoto(with: AVCapturePhotoSettings(), delegate: PhotoSaver.shared)
    }

    func sessionControlsDidBecomeActive(_ session: AVCaptureSession) {}
    func sessionControlsWillEnterFullscreenAppearance(_ session: AVCaptureSession) {}
    func sessionControlsWillExitFullscreenAppearance(_ session: AVCaptureSession) {}
    func sessionControlsDidBecomeInactive(_ session: AVCaptureSession) {}
}

final class PhotoSaver: NSObject, AVCapturePhotoCaptureDelegate {
    static let shared = PhotoSaver()

    func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: Error?) {
        print("Saved photo:", photo.fileDataRepresentation()?.count ?? 0, "bytes")
    }
}

struct PrintPhotoCaptureExample: View {
    @State private var camera = PrintPhotoCamera()
    @State private var grid = 0
    @State private var captures = 0

    var body: some View {
        ZStack(alignment: .bottom) {
            Color.black.ignoresSafeArea()
            Button {
                takePhoto()
            } label: {
                Image(systemName: "camera.circle.fill")
                    .font(.largeTitle)
                    .frame(minWidth: 44, minHeight: 44)
            }
            .accessibilityLabel("Take photo")
            .buttonStyle(.glass)
            .padding()
        }
        .onCameraCaptureEvent { event in
            if event.phase == .ended { takePhoto() }
        }
        .sensoryFeedback(.success, trigger: captures)
        .task {
            camera.onGridChange = { grid = $0 }
            camera.configure()
        }
    }

    private func takePhoto() {
        camera.capture()
        captures += 1
    }
}
```

UIKit: the click through `AVCaptureEventInteraction`:

```swift
import AVKit
import UIKit

final class QRViewfinderViewController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        let interaction = AVCaptureEventInteraction { [weak self] event in
            guard event.phase == .ended else { return }
            self?.captureFrame()
        }
        view.addInteraction(interaction)
    }

    private func captureFrame() {
        UIAccessibility.post(notification: .announcement, argument: "Photo taken")
    }
}
```
