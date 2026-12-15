# Share sheets

The system's sheet for sending something out of the app: to another person, another app, Files, or an action like Print or Save.

**SwiftUI:** `ShareLink` (with `item:` or `items:`, `subject:`, `message:` and `preview: SharePreview(…)`); the item is a `URL`, a `String`, or any `Transferable`. **UIKit:** `UIActivityViewController(activityItems:applicationActivities:)`, presented from its source with `popoverPresentationController?.sourceItem`. **Roles:** the sheet is the system's; `tint` for the share button.

## When to use
- Sending a model, a print's G-code, a capture, a photo of a finished print, or a project link somewhere else.
- One Share button per thing, in the toolbar (`square.and.arrow.up`), and the same Share command in the item's context menu.
- Not for saving inside Thingforge, sending to a printer (that's our own flow with its preflight), or exporting with options to choose first: ask for the options (format, which parts) in a sheet or menu, then share the result.
- Share what the person expects to receive: the file in a common format (3MF or STL for models), with a clear name. Offer only what works without Thingforge on the other side.

## How it works
- **Parts:** a header with the item's preview (title and image), a row of people and devices (AirDrop and recent conversations), a row of apps, and a list of actions (Copy, Save to Files, Print, and app extensions). The system builds all of it from the item's type.
- **The preview:** `SharePreview("Dice tower", image: …)` sets the title and picture in the header. For files, use the file's real name.
- **Items:** a `URL` to a file shares the file; a `Transferable` type can offer several representations (a 3MF file, an STL, a link) and the receiver picks. `items:` shares several things at once.
- **Large files:** make the file on demand through `Transferable`'s `FileRepresentation`, so the button stays quick and the work happens only if someone shares.
- **iPhone and iPad:** on iPhone it's a sheet from the bottom with a medium and large detent. On iPad and in wide windows it's a popover pointing at the Share button; in UIKit, set `sourceItem` or it fails on iPad.

## How it appears and leaves
- **Appearing:** on iPhone it rises from the bottom as a glass sheet at its medium detent; it can be pulled up to large. On iPad it grows out of the Share button as a popover.
- **Leaving:** it slides down (iPhone) or shrinks back into the button (iPad) after a share or a tap outside. Some destinations (Messages, Mail) push their own composer over it first.
- **Haptic:** none from the sheet; the system handles AirDrop's feedback.
- **Reduce Motion:** it fades in and out.

## Accessibility
- The Share button needs a label when it's icon-only (`ShareLink(item:)` labels itself "Share").
- VoiceOver moves into the sheet, reads the preview's title, then the rows; the escape gesture closes it.
- The preview title is what VoiceOver and the recipient read: make it the item's name, not "File".
- Text grows with Dynamic Type; the sheet scrolls. Reduce Transparency and Increase Contrast are handled by the system.

## SwiftUI and UIKit
A Share button in the toolbar and in a context menu, sharing a model file with a preview:

```swift
import SwiftUI

struct ShareModelExample: View {
    private let modelFile = URL.documentsDirectory.appending(path: "Dice tower.3mf")

    var body: some View {
        NavigationStack {
            Label("Dice tower", systemImage: "cube")
                .contextMenu {
                    ShareLink(item: modelFile, preview: SharePreview("Dice tower", image: Image(systemName: "cube")))
                }
                .navigationTitle("Dice tower")
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        ShareLink(
                            item: modelFile,
                            subject: Text("Dice tower"),
                            message: Text("Printed on an Ender 3 Pro at 0.12 mm."),
                            preview: SharePreview("Dice tower", image: Image(systemName: "cube"))
                        )
                    }
                }
        }
    }
}
```

A `Transferable` model that makes its file only when someone shares it:

```swift
import SwiftUI
import CoreTransferable
import UniformTypeIdentifiers

struct ExportedModel: Transferable {
    var name: String

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(exportedContentType: .threeDContent) { model in
            let url = URL.temporaryDirectory.appending(path: "\(model.name).stl")
            try Data().write(to: url)
            return SentTransferredFile(url)
        }
    }
}

struct ShareTransferableExample: View {
    private let model = ExportedModel(name: "Cable clip")

    var body: some View {
        ShareLink(item: model, preview: SharePreview(model.name, image: Image(systemName: "cube")))
    }
}
```

UIKit, presented from its bar button so it works as a popover on iPad:

```swift
import UIKit

final class ModelDetailViewController: UIViewController {
    private let modelFile = URL.documentsDirectory.appending(path: "Dice tower.3mf")

    override func viewDidLoad() {
        super.viewDidLoad()
        navigationItem.rightBarButtonItem = UIBarButtonItem(
            systemItem: .action,
            primaryAction: UIAction { [weak self] action in
                self?.share(from: action.sender as? UIBarButtonItem)
            }
        )
    }

    private func share(from item: UIBarButtonItem?) {
        let activity = UIActivityViewController(activityItems: [modelFile], applicationActivities: nil)
        activity.popoverPresentationController?.sourceItem = item
        present(activity, animated: true)
    }
}
```
