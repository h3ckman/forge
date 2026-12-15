# Sheets

A card that slides over the current page for a focused task or a supporting view, and goes away when the task is done.

**SwiftUI:** `.sheet(isPresented:)` or `.sheet(item:)`, shaped with `presentationDetents`, `.presentationBackgroundInteraction`, `presentationSizing`, `presentationPlacement` (iOS 27) and `dismissalConfirmationDialog` (iOS 27); `.inspector` for a side panel; `.fullScreenCover` for a takeover (iPhone and iPad only). **UIKit:** `UISheetPresentationController` (a view controller's `sheetPresentationController`), `modalPresentationStyle = .fullScreen`. **Roles:** the sheet's glass and its background are the system's; `text-primary` (title), `tint` (the confirm check once enabled), `destructive` (a discard action).

## When to use
- **Task sheets:** a short, self-contained task with a clear end: add a printer, rename a model, edit print settings. Header: X leading, centred title, check trailing (convention 1). The check stays grey until the form is valid and changed, then fills with the accent (convention 2).
- **Browse sheets:** a view that supports the page underneath: a filament picker, a model's info. Header: a large leading title with an X trailing (convention 1).
- **Detent sheets over a canvas:** a sheet that stays up at a small or medium height over the plate, the scanner or the webcam, while the canvas behind keeps working (`.presentationBackgroundInteraction`). It doesn't close by swiping all the way down.
- **Navigation inside a sheet:** a multi-step task (printer setup, slicing settings) pushes pages inside the sheet's own `NavigationStack`; pushed pages get a back circle (convention 5), and the last step drops the X and shows Done. Buttons for the step pin to the bottom, full width, primary above secondary (convention 4).
- **Inspector:** on iPad and wide windows, settings for the selected thing, beside the content (`.inspector`). On iPhone it becomes a sheet by itself.
- **Full-screen cover:** an editor or capture flow that replaces the whole screen, with its own way out (the plate, Object Capture). Not for forms.
- Not for a quick choice (use a menu or an action sheet), a message (use an alert), or for content that deserves its own page in the navigation.
- Unsaved changes: ask before a swipe-down discards them (`dismissalConfirmationDialog`, iOS 27). Don't block the swipe without saying why.

## How it works
- **Parts:** the sheet's surface, an optional grabber (shown automatically when there are several detents), a header (the toolbar of the sheet's `NavigationStack`), and the content. The header is a toolbar, not hand-drawn: `ToolbarItem(placement: .cancellationAction)` holds `Button(role: .close)` (the X) and `.confirmationAction` holds `Button(role: .confirm)` (the check). `.navigationTitle` gives the title; `.navigationBarTitleDisplayMode(.inline)` centres it.
- **Detents:** `.medium` and `.large`, plus `.fraction`, `.height` and custom detents when the content has a natural height. The person drags between them; `selection:` lets the app move between them.
- **Liquid Glass:** at a partial detent, the sheet floats inset from the screen edges as glass, and the content behind shows through its edges. Pulled to the large detent it becomes opaque and meets the edges. Don't add `.glassEffect` or a background to a sheet; it has its glass already.
- **Dimming:** a sheet dims the page behind by default. With `.presentationBackgroundInteraction(.enabled(upThrough: .medium))` the page stays bright and interactive up to that detent.
- **Swipe to close:** sheets close by swiping down unless `.interactiveDismissDisabled()` (canvas sheets) or a dismissal confirmation intervenes. With `dismissalConfirmationDialog(_:shouldPresent:actions:)`, the system asks when the person swipes the sheet away and `shouldPresent` is true; its own Cancel keeps the sheet, and a close action dismisses it.
- **Sizing on iPad:** sheets are centred cards by default; `presentationSizing(.form)` or `.page` picks the size class of card, `.fitted` sizes to the content. `presentationPlacement(.leading)`, `.center` or `.trailing` (iOS 27) moves a sheet to an edge so more of the page shows beside it. Only sheets respect it.
- **iPhone and iPad:** on iPhone sheets rise from the bottom edge; in landscape on iPhone a sheet covers most of the screen. On iPad they are cards over the page. An inspector is a trailing column on iPad and a sheet on iPhone.
- **iOS 27 additions:** `presentationPlacement`, `dismissalConfirmationDialog` on iOS, and the `.crossFade` navigation transition for sheets that should fade in over the content instead of rising.

## How it appears and leaves
- **Rising:** by default a sheet slides up from the bottom edge on a spring and settles at its first detent; dismissing slides it back down.
- **Growing from its source:** a sheet opened by a toolbar button or a card grows out of that control: mark the source with `.matchedTransitionSource(id:in:)` (on the view or the `ToolbarItem`) and the sheet's content with `.navigationTransition(.zoom(sourceID:in:))`. It shrinks back into the source when it closes, and can be pulled down interactively.
- **Cross-fade (iOS 27):** `.navigationTransition(.crossFade)` fades a sheet in over the page instead of moving it, for sheets that aren't tied to a control.
- **Detents:** dragging tracks the finger and snaps to the nearest detent on release; the glass edge insets grow or shrink as the sheet rises.
- **Full-screen cover:** slides up from the bottom and covers everything, including the tab bar.
- **Haptic:** none from the sheet itself. A confirm that saves may play `.sensoryFeedback(.success, trigger:)` once.
- **Reduce Motion:** sheets cross-fade instead of sliding or growing; detent changes still follow the finger.

## Accessibility
- VoiceOver moves focus into the sheet when it opens and back to the source when it closes. The page behind is hidden from VoiceOver while the sheet is modal.
- The escape gesture (a two-finger Z) closes a sheet; it runs the same dismissal and confirmation as a swipe.
- The X and the check are labelled by their roles ("Close", "Done"); give a custom label when the check means something specific ("Save", "Add").
- Content grows with Dynamic Type; at large sizes the sheet's content scrolls and the header stays.
- Reduce Transparency makes the sheet solid; Increase Contrast adds a border to its edge. Both are automatic.
- A canvas sheet that never closes must leave a way back to the canvas behind it for VoiceOver (it stays in the accessibility order because the background is interactive).

## SwiftUI and UIKit
A task sheet with the toolbar header (conventions 1 and 2), and a confirmation before discarding changes (iOS 27):

```swift
import SwiftUI

struct RenameModelSheetExample: View {
    @State private var isPresented = false

    var body: some View {
        Button("Rename") { isPresented = true }
            .sheet(isPresented: $isPresented) {
                RenameModelForm(original: "Dice tower")
            }
    }
}

struct RenameModelForm: View {
    let original: String
    @State private var name = ""
    @Environment(\.dismiss) private var dismiss

    private var hasChanges: Bool { !name.isEmpty && name != original }

    var body: some View {
        NavigationStack {
            Form {
                TextField("Name", text: $name)
            }
            .navigationTitle("Rename Model")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(role: .confirm) { dismiss() }
                        .disabled(!hasChanges)
                }
            }
        }
        .onAppear { name = original }
        .dismissalConfirmationDialog("Discard the new name?", shouldPresent: hasChanges) {
            Button("Discard Changes", role: .destructive) {}
        }
    }
}
```

A detent sheet over a canvas that keeps working behind it, with navigation inside the sheet:

```swift
import SwiftUI

struct PlateSheetExample: View {
    @State private var detent: PresentationDetent = .medium

    var body: some View {
        Color.secondary
            .ignoresSafeArea()
            .sheet(isPresented: .constant(true)) {
                NavigationStack {
                    List {
                        NavigationLink("Layer height") { Text("Layer height") }
                        NavigationLink("Supports") { Text("Supports") }
                    }
                    .navigationTitle("Print Settings")
                }
                .presentationDetents([.fraction(0.25), .medium, .large], selection: $detent)
                .presentationBackgroundInteraction(.enabled(upThrough: .medium))
                .interactiveDismissDisabled()
            }
    }
}
```

A sheet that grows from its toolbar button, one that cross-fades in (iOS 27), and one placed at the trailing edge on iPad (iOS 27):

```swift
import SwiftUI

struct SheetTransitionsExample: View {
    @Namespace private var namespace
    @State private var showsInfo = false
    @State private var showsTips = false
    @State private var showsLayers = false

    var body: some View {
        NavigationStack {
            VStack {
                Button("Tips") { showsTips = true }
                Button("Layers") { showsLayers = true }
            }
            .navigationTitle("Model")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Info", systemImage: "info.circle") { showsInfo = true }
                }
                .matchedTransitionSource(id: "info", in: namespace)
            }
            .sheet(isPresented: $showsInfo) {
                Text("Model info")
                    .presentationDetents([.medium])
                    .navigationTransition(.zoom(sourceID: "info", in: namespace))
            }
            .sheet(isPresented: $showsTips) {
                Text("Printing tips")
                    .navigationTransition(.crossFade)
            }
            .sheet(isPresented: $showsLayers) {
                Text("Layers")
                    .presentationSizing(.form)
                    .presentationPlacement(.trailing)
            }
        }
    }
}
```

An inspector beside the content on iPad (a sheet on iPhone), and a full-screen cover:

```swift
import SwiftUI

struct InspectorAndCoverExample: View {
    @State private var showsInspector = true
    @State private var showsCapture = false

    var body: some View {
        NavigationStack {
            Button("Scan an Object") { showsCapture = true }
                .navigationTitle("Plate")
                .inspector(isPresented: $showsInspector) {
                    Form {
                        LabeledContent("Scale", value: "100 %")
                    }
                }
                .toolbar {
                    Button("Inspector", systemImage: "sidebar.trailing") {
                        showsInspector.toggle()
                    }
                }
                .fullScreenCover(isPresented: $showsCapture) {
                    NavigationStack {
                        Text("Capture")
                            .toolbar {
                                Button(role: .close) { showsCapture = false }
                            }
                    }
                }
        }
    }
}
```

UIKit, a sheet with detents that grows from its button:

```swift
import UIKit

final class PlateViewController: UIViewController {
    private let settingsButton = UIButton(configuration: .glass())

    override func viewDidLoad() {
        super.viewDidLoad()
        settingsButton.configuration?.image = UIImage(systemName: "slider.horizontal.3")
        settingsButton.accessibilityLabel = "Print Settings"
        settingsButton.addAction(UIAction { [weak self] _ in self?.showSettings() }, for: .primaryActionTriggered)
        view.addSubview(settingsButton)
    }

    private func showSettings() {
        let settings = UINavigationController(rootViewController: UIViewController())
        settings.preferredTransition = .zoom { [weak self] _ in self?.settingsButton }
        if let sheet = settings.sheetPresentationController {
            sheet.detents = [.medium(), .large()]
            sheet.prefersGrabberVisible = true
            sheet.largestUndimmedDetentIdentifier = .medium
        }
        present(settings, animated: true)
    }
}
```
