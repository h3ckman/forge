# Document camera

VisionKit's full-screen camera for flat pages: it finds the page's edges, straightens it and returns clean page images; Thingforge uses it as it is.

**SwiftUI:** none of its own: present VisionKit's `VNDocumentCameraViewController` from a `UIViewControllerRepresentable` in a `.fullScreenCover`. **UIKit:** `VNDocumentCameraViewController` with `VNDocumentCameraViewControllerDelegate` (`didFinishWith scan:`, `DidCancel`, `didFailWithError:`) and `VNDocumentCameraScan` (`pageCount`, `imageOfPage(at:)`, `title`); `VNDocumentCameraViewController.isSupported`. **Roles:** none: the camera's interface is the system's.

## When to use
- To bring a flat, printed or drawn page into the app: a hand sketch or a dimensioned drawing to trace into a model, a printed part's datasheet or a filament spec sheet to keep with a project.
- Use it as it is. The system handles edge finding, auto-capture, retakes, cropping and the page thumbnails; the app only receives the pages.
- Save the pages into the project the reader is in (never elsewhere in their files, CLAUDE.md "User files"), and say where they went.
- Not for 3D objects (Object Capture) or for reading a code or a single label (the live scanner).

## How it works
- It opens full screen with the camera, a shutter, an auto or manual capture switch, and a flash control. When it sees a page it outlines it and, in auto mode, captures it once steady.
- Each capture joins a strip of thumbnails at the bottom; tapping one lets the reader adjust its corners, rotate, retake or delete it.
- **Save** (labelled with the page count) returns a `VNDocumentCameraScan` to the delegate; **Cancel** returns nothing. The app dismisses the camera in every delegate callback.
- Pages come back as straightened `UIImage`s, one per page. Run text recognition on them later if needed (Vision), on device.
- `isSupported` is false on devices that can't run it; hide the option there.
- Needs `NSCameraUsageDescription` and a permission screen with a privacy note (convention 17).
- **iPhone and iPad:** the same interface; on iPad it fills the window it was presented from.

## How it appears and leaves
- Present it as a full-screen cover: it slides up from the bottom and slides back down on Save or Cancel.
- Captured pages fly from the preview into the thumbnail strip; that's the system's motion.
- **Haptic and sound:** the system plays the shutter sound and haptic. Don't add your own.
- **Reduce Motion:** the page-to-thumbnail flight becomes a fade.

## Accessibility
- VoiceOver reads the camera's controls and announces when a page is detected and captured. Announce the result once you're back ("3 pages added to Bracket").
- Offer import from Files or Photos as an alternative for people who can't hold a page steady.
- Dynamic Type and contrast inside the camera are handled by the system.

## SwiftUI and UIKit
Presenting the document camera from a project and saving the pages:

```swift
import SwiftUI
import VisionKit

struct AddDrawingExample: View {
    @State private var showsCamera = false
    @State private var pages: [UIImage] = []

    var body: some View {
        List {
            Section("Drawings") {
                ForEach(pages.indices, id: \.self) { index in
                    Image(uiImage: pages[index])
                        .resizable()
                        .scaledToFit()
                        .accessibilityLabel("Page \(index + 1)")
                }
                if VNDocumentCameraViewController.isSupported {
                    Button("Scan a Drawing", systemImage: "doc.viewfinder") { showsCamera = true }
                }
            }
        }
        .fullScreenCover(isPresented: $showsCamera) {
            DocumentCameraView { scanned in
                pages.append(contentsOf: scanned)
                showsCamera = false
            }
            .ignoresSafeArea()
        }
    }
}

struct DocumentCameraView: UIViewControllerRepresentable {
    let onFinish: ([UIImage]) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(onFinish: onFinish) }

    func makeUIViewController(context: Context) -> VNDocumentCameraViewController {
        let camera = VNDocumentCameraViewController()
        camera.delegate = context.coordinator
        return camera
    }

    func updateUIViewController(_ uiViewController: VNDocumentCameraViewController, context: Context) {}

    final class Coordinator: NSObject, VNDocumentCameraViewControllerDelegate {
        let onFinish: ([UIImage]) -> Void

        init(onFinish: @escaping ([UIImage]) -> Void) {
            self.onFinish = onFinish
        }

        func documentCameraViewController(_ controller: VNDocumentCameraViewController, didFinishWith scan: VNDocumentCameraScan) {
            onFinish((0..<scan.pageCount).map { scan.imageOfPage(at: $0) })
        }

        func documentCameraViewControllerDidCancel(_ controller: VNDocumentCameraViewController) {
            onFinish([])
        }

        func documentCameraViewController(_ controller: VNDocumentCameraViewController, didFailWithError error: Error) {
            onFinish([])
        }
    }
}
```

UIKit:

```swift
import UIKit
import VisionKit

final class DrawingScanViewController: UIViewController, VNDocumentCameraViewControllerDelegate {
    private(set) var pages: [UIImage] = []

    func scanDrawing() {
        guard VNDocumentCameraViewController.isSupported else { return }
        let camera = VNDocumentCameraViewController()
        camera.delegate = self
        present(camera, animated: true)
    }

    func documentCameraViewController(_ controller: VNDocumentCameraViewController, didFinishWith scan: VNDocumentCameraScan) {
        pages += (0..<scan.pageCount).map { scan.imageOfPage(at: $0) }
        controller.dismiss(animated: true) {
            UIAccessibility.post(notification: .announcement, argument: "\(scan.pageCount) pages added")
        }
    }

    func documentCameraViewControllerDidCancel(_ controller: VNDocumentCameraViewController) {
        controller.dismiss(animated: true)
    }

    func documentCameraViewController(_ controller: VNDocumentCameraViewController, didFailWithError error: Error) {
        controller.dismiss(animated: true)
    }
}
```
