# Live scanner

VisionKit's live camera view that finds text and codes as people point the camera, highlights them, and hands them to the app; Thingforge uses it as it is to read QR codes and spool labels.

**SwiftUI:** none of its own: host VisionKit's `DataScannerViewController` in a `UIViewControllerRepresentable`. **UIKit:** `DataScannerViewController` (`init(recognizedDataTypes:qualityLevel:recognizesMultipleItems:isHighFrameRateTrackingEnabled:isPinchToZoomEnabled:isGuidanceEnabled:isHighlightingEnabled:)`, `startScanning()`, `stopScanning()`, `regionOfInterest`, `recognizedItems`, `overlayContainerView`, `isSupported`, `isAvailable`) with `DataScannerViewControllerDelegate`. **Roles:** `tint` (the one primary action over the camera); the highlights and guidance are drawn by the system.

## When to use
- **Codes:** add a printer by scanning a QR code (a printer's setup code or one Thingforge shows on another device), or open a model from a QR on a printed part's tag.
- **Text:** read a filament spool's label (brand, material, temperature range, diameter) to fill in a filament profile, with every field still editable afterwards.
- Present it as a sheet or a full-screen cover with a clear task in its title ("Scan Printer Code"), a Cancel, and a manual entry fallback ("Enter Address").
- Not for photographing pages (use the document camera) or for 3D (use Object Capture).

## How it works
- The scanner shows the live camera and, with highlighting on, outlines each recognized item as it's found. With guidance on, it shows short system hints when the camera needs to move or slow down.
- **Data types:** `.barcode(symbologies: [.qr])` for codes; `.text(textContentType:)` for text, optionally narrowed to URLs, addresses or numbers. Ask only for what the task needs: it's faster and makes fewer mistakes.
- **One or many:** `recognizesMultipleItems: false` reads the item nearest the centre; turn it on for a spool label with several lines, then let the reader tap the one they want (`didTapOn`).
- **Region of interest** limits recognition to part of the view; draw a matching frame in `overlayContainerView` so people can see it.
- `isSupported` is false on older devices (it needs an A12 chip or later); `isAvailable` is false when camera access is denied or restricted. Check both, and show the manual fallback when either fails.
- Needs `NSCameraUsageDescription` and a permission screen with a privacy note (convention 17): images stay on the device.
- **iPhone and iPad:** the same; on iPad it works in any window size, but the camera preview letterboxes in narrow windows.

## How it appears and leaves
- It slides up as a sheet or a full-screen cover; the camera fades in once it starts.
- Highlights grow round items as they're found and follow them as the camera moves; when the app accepts a result, stop scanning and dismiss with the sheet's own motion.
- **Haptic:** play `.sensoryFeedback(.success, trigger:)` once when a code is accepted.
- **Reduce Motion:** highlights appear without growing.

## Accessibility
- VoiceOver can't see the preview, so announce each accepted result ("Printer code found: Ender 3 Pro") and give the manual entry button a clear label.
- Always offer manual entry; never make the camera the only way to add a printer.
- Dynamic Type applies to your title, buttons and the result sheet; the system's guidance text follows it too.
- Contrast: any frame you draw in the overlay must show over bright and dark scenes; use `.regular` glass for labels on the camera.

## SwiftUI and UIKit
Scanning a printer's QR code in a sheet, with a manual fallback:

```swift
import SwiftUI
import VisionKit

struct ScanPrinterCodeExample: View {
    @Environment(\.dismiss) private var dismiss
    @State private var payload: String?

    var body: some View {
        NavigationStack {
            Group {
                if DataScannerViewController.isSupported && DataScannerViewController.isAvailable {
                    QRScannerView(payload: $payload)
                        .ignoresSafeArea(edges: .bottom)
                } else {
                    ContentUnavailableView("Camera Not Available", systemImage: "camera", description: Text("Enter the printer's address instead."))
                }
            }
            .navigationTitle("Scan Printer Code")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", systemImage: "xmark") { dismiss() }
                }
                ToolbarItem(placement: .bottomBar) {
                    Button("Enter Address") {}
                }
            }
            .sensoryFeedback(.success, trigger: payload)
        }
    }
}

struct QRScannerView: UIViewControllerRepresentable {
    @Binding var payload: String?

    func makeCoordinator() -> Coordinator { Coordinator(payload: $payload) }

    func makeUIViewController(context: Context) -> DataScannerViewController {
        let scanner = DataScannerViewController(
            recognizedDataTypes: [.barcode(symbologies: [.qr])],
            qualityLevel: .balanced,
            isHighlightingEnabled: true
        )
        scanner.delegate = context.coordinator
        try? scanner.startScanning()
        return scanner
    }

    func updateUIViewController(_ scanner: DataScannerViewController, context: Context) {}

    static func dismantleUIViewController(_ scanner: DataScannerViewController, coordinator: Coordinator) {
        scanner.stopScanning()
    }

    final class Coordinator: DataScannerViewControllerDelegate {
        @Binding var payload: String?

        init(payload: Binding<String?>) {
            _payload = payload
        }

        func dataScanner(_ dataScanner: DataScannerViewController, didAdd addedItems: [RecognizedItem], allItems: [RecognizedItem]) {
            for item in addedItems {
                if case .barcode(let code) = item, let value = code.payloadStringValue {
                    payload = value
                    dataScanner.stopScanning()
                    UIAccessibility.post(notification: .announcement, argument: "Printer code found")
                    return
                }
            }
        }
    }
}
```

UIKit: reading a spool label's lines, letting the reader tap the one they want:

```swift
import UIKit
import VisionKit

final class SpoolLabelScannerViewController: UIViewController, DataScannerViewControllerDelegate {
    var onText: ((String) -> Void)?

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        guard DataScannerViewController.isSupported, DataScannerViewController.isAvailable else { return }
        let scanner = DataScannerViewController(
            recognizedDataTypes: [.text()],
            recognizesMultipleItems: true,
            isHighlightingEnabled: true
        )
        scanner.delegate = self
        present(scanner, animated: true) {
            try? scanner.startScanning()
        }
    }

    func dataScanner(_ dataScanner: DataScannerViewController, didTapOn item: RecognizedItem) {
        guard case .text(let text) = item else { return }
        dataScanner.stopScanning()
        dataScanner.dismiss(animated: true)
        onText?(text.transcript)
    }
}
```
