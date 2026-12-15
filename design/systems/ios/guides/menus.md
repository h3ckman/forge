# Menus

A list of commands or options that grows from the control that opens it, and closes when you choose one.

**SwiftUI:** `Menu` (with `Section`, `Divider`, `ControlGroup`, `Picker` and nested `Menu`s), `.contextMenu { } preview: { }`, `Picker` with `.pickerStyle(.menu)`. **UIKit:** `UIMenu`, `UIAction`, `UIDeferredMenuElement`; `UIContextMenuInteraction`; `UIEditMenuInteraction` and `UITextViewDelegate`'s `textView(_:editMenuForTextInRanges:suggestedActions:)` (iOS 26) for the edit menu. **Roles:** the menu's glass is the system's; `text-primary` (items), `text-secondary` (subtitles, section titles), `destructive` (destructive items), `tint` (the trigger).

## When to use
- **Pull-down menus:** a toolbar's More (ellipsis) button, a Sort or Filter button, an Add button with several kinds of thing to add. Commands that don't need to be visible all the time.
- **Menu pickers:** choosing one of a few options in a row or toolbar; the chosen option gets a checkmark (convention 16 for when to use a menu picker).
- **Context menus:** the commands for one item (a model, a print, a printer), on touch and hold, with a preview of the item. Every context menu command is also reachable another way (a button, a swipe, the detail page).
- **The edit menu:** the system's Cut, Copy, Paste, Look Up and Share for selected text or content. Add only commands that act on the selection.
- **Convention 6:** menus grow from their trigger without dimming the page; context menus lift the item and dim the rest; destructive items go last, in red; unavailable items stay in the menu, dimmed, instead of disappearing.
- Not for a confirmation of a destructive action (use an [action sheet](action-sheets.md)), and not for navigation between pages (use a list or tabs).

## How it works
- **Items:** a `Button` with a title and an optional symbol (`Button("Duplicate", systemImage: "plus.square.on.square")`). A subtitle comes from a second `Text` in the label. `role: .destructive` makes an item red; `.disabled(true)` dims it but keeps it in place.
- **Groups:** `Section` groups related items with a separator and an optional title; `Divider` separates without a title. Order groups from the most used to the least, and put the destructive group last.
- **ControlGroup:** a row of two to four compact actions (Copy, Duplicate, Share) at the top of a menu. `.controlGroupStyle(.compactMenu)` makes it a row of icons with labels.
- **Pickers:** a `Picker` inside a menu shows its options inline with a checkmark on the selected one; with `.pickerStyle(.menu)` it becomes a submenu showing the current value.
- **Submenus:** a nested `Menu` opens in place of its parent on iPhone and beside it on iPad. Keep to one level.
- **Primary action:** `Menu { } label: { } primaryAction: { }` makes a tap run the action and a touch and hold open the menu.
- **Order:** in a toolbar at the top, the first item is nearest the trigger; `.menuOrder(.fixed)` keeps the written order when the menu opens upward.
- **Context menus:** `.contextMenu { } preview: { }` shows the preview (a larger render of the model) above or beside the menu. Without `preview`, the item itself lifts.
- **The edit menu:** appears above or below a text selection as a horizontal glass bar; extra commands come from the `UITextView` delegate's `textView(_:editMenuForTextInRanges:suggestedActions:)` (iOS 26, which handles several selected ranges) or a `UIEditMenuInteraction` on a custom view.
- **iPhone and iPad:** the same menus. On iPad with a pointer, a secondary click opens a context menu at the pointer without the preview, and submenus cascade sideways.

## How it appears and leaves
- **Growing from the trigger:** in iOS 26 and later the trigger's glass morphs into the menu, which expands from it on a spring; closing shrinks it back into the trigger. The page doesn't dim.
- **Context menus:** the item lifts and scales up slightly, the page blurs and dims behind it, and the menu grows beside it. Releasing over an item chooses it, so a person can touch, slide and lift in one motion.
- **Submenus:** the parent slides aside as the submenu expands in its place.
- **Haptic:** the system plays a light impact when a context menu opens and a selection tick as the finger slides between items. Don't add more.
- **Reduce Motion:** menus fade in and out at their place; context menus skip the lift and scale.

## Accessibility
- VoiceOver reads the trigger as a "button, pop-up" (`Menu`) and each item with its state ("selected" for the checkmark, "dimmed" for unavailable ones).
- A context menu is in the actions rotor of its item. Make sure every command is also reachable elsewhere for Switch Control and Voice Control.
- Every icon-only trigger has a label (`Label("More", systemImage: "ellipsis")`). Items keep their text; never icon-only items in a vertical menu.
- Items grow with Dynamic Type and wrap; the menu scrolls when it can't fit. Items meet the 44-point hit target.
- Destructive items say what they destroy; red is not the only cue.
- Reduce Transparency makes menus solid; Increase Contrast adds separators and borders.

## SwiftUI and UIKit
A toolbar menu with a control group, a sort picker with checkmarks, a submenu, an unavailable item, and destructive last (convention 6):

```swift
import SwiftUI

struct ModelMoreMenuExample: View {
    enum SortOrder: String, CaseIterable, Identifiable {
        case name = "Name", date = "Date Added", size = "Size"
        var id: Self { self }
    }
    @State private var sort: SortOrder = .date

    var body: some View {
        NavigationStack {
            Text("Models")
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Menu("More", systemImage: "ellipsis") {
                            ControlGroup {
                                Button("Copy", systemImage: "doc.on.doc") {}
                                Button("Duplicate", systemImage: "plus.square.on.square") {}
                                Button("Share", systemImage: "square.and.arrow.up") {}
                            }
                            .controlGroupStyle(.compactMenu)

                            Section("Sort By") {
                                Picker("Sort By", selection: $sort) {
                                    ForEach(SortOrder.allCases) { Text($0.rawValue).tag($0) }
                                }
                            }

                            Menu("Export As", systemImage: "arrow.up.doc") {
                                Button("STL") {}
                                Button("3MF") {}
                            }
                            Button("Send to Printer", systemImage: "printer") {}
                                .disabled(true)

                            Divider()

                            Button("Delete Model", systemImage: "trash", role: .destructive) {}
                        }
                    }
                }
        }
    }
}
```

A menu with a primary action, and a context menu with a preview:

```swift
import SwiftUI

struct ModelCardMenusExample: View {
    var body: some View {
        VStack {
            Menu {
                Button("New Model from Template") {}
                Button("Import File") {}
            } label: {
                Label("Add", systemImage: "plus")
            } primaryAction: {
                print("New model")
            }

            Label("Dice tower", systemImage: "cube")
                .contextMenu {
                    Button("Rename", systemImage: "pencil") {}
                    Button("Print", systemImage: "printer") {}
                    Divider()
                    Button("Delete", systemImage: "trash", role: .destructive) {}
                } preview: {
                    Image(systemName: "cube.transparent")
                        .font(.largeTitle)
                        .padding()
                }
        }
    }
}
```

UIKit, a bar button menu and a context menu:

```swift
import UIKit

final class ModelsViewController: UIViewController, UIContextMenuInteractionDelegate {
    private var sortByName = true
    private let card = UIView()

    override func viewDidLoad() {
        super.viewDidLoad()
        navigationItem.rightBarButtonItem = UIBarButtonItem(
            image: UIImage(systemName: "ellipsis"),
            menu: makeMoreMenu()
        )
        card.addInteraction(UIContextMenuInteraction(delegate: self))
        view.addSubview(card)
    }

    private func makeMoreMenu() -> UIMenu {
        let sort = UIMenu(title: "Sort By", options: .displayInline, children: [
            UIAction(title: "Name", state: sortByName ? .on : .off) { [weak self] _ in self?.sortByName = true },
            UIAction(title: "Date Added", state: sortByName ? .off : .on) { [weak self] _ in self?.sortByName = false },
        ])
        let send = UIAction(title: "Send to Printer", image: UIImage(systemName: "printer"), attributes: .disabled) { _ in }
        let delete = UIAction(title: "Delete Model", image: UIImage(systemName: "trash"), attributes: .destructive) { _ in }
        return UIMenu(children: [sort, send, UIMenu(options: .displayInline, children: [delete])])
    }

    func contextMenuInteraction(_ interaction: UIContextMenuInteraction,
                                configurationForMenuAtLocation location: CGPoint) -> UIContextMenuConfiguration? {
        UIContextMenuConfiguration(actionProvider: { _ in
            UIMenu(children: [
                UIAction(title: "Rename", image: UIImage(systemName: "pencil")) { _ in },
                UIAction(title: "Delete", image: UIImage(systemName: "trash"), attributes: .destructive) { _ in },
            ])
        })
    }
}
```

UIKit, the edit menu: extra commands for selected text (iOS 26 delegate method), and an edit menu on a custom view:

```swift
import UIKit

final class NotesEditorViewController: UIViewController, UITextViewDelegate, UIEditMenuInteractionDelegate {
    private let textView = UITextView()
    private let canvas = UIView()
    private lazy var editMenu = UIEditMenuInteraction(delegate: self)

    override func viewDidLoad() {
        super.viewDidLoad()
        textView.delegate = self
        view.addSubview(textView)
        canvas.addInteraction(editMenu)
        canvas.addGestureRecognizer(UILongPressGestureRecognizer(target: self, action: #selector(showCanvasMenu(_:))))
        view.addSubview(canvas)
    }

    func textView(_ textView: UITextView,
                  editMenuForTextInRanges ranges: [NSValue],
                  suggestedActions: [UIMenuElement]) -> UIMenu? {
        let addNote = UIAction(title: "Add to Print Notes") { _ in }
        return UIMenu(children: suggestedActions + [addNote])
    }

    @objc private func showCanvasMenu(_ gesture: UILongPressGestureRecognizer) {
        guard gesture.state == .began else { return }
        let configuration = UIEditMenuConfiguration(identifier: nil, sourcePoint: gesture.location(in: canvas))
        editMenu.presentEditMenu(with: configuration)
    }

    func editMenuInteraction(_ interaction: UIEditMenuInteraction,
                             menuFor configuration: UIEditMenuConfiguration,
                             suggestedActions: [UIMenuElement]) -> UIMenu? {
        UIMenu(children: suggestedActions + [UIAction(title: "Measure Here") { _ in }])
    }
}
```
