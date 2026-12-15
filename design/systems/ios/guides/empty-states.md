# Empty states

What a page shows when it has nothing to show yet: a symbol, a short title, a line of explanation, and at most one way forward.

**SwiftUI:** `ContentUnavailableView` (with `actions:`), `ContentUnavailableView.search` and `.search(text:)` for searches with no results; `.redacted(reason: .placeholder)` for loading placeholders. **UIKit:** `UIContentUnavailableConfiguration` (`.empty()`, `.search()`, `.loading()`) set as a view controller's `contentUnavailableConfiguration`. **Roles:** `text-secondary` (the symbol and the description), `text-primary` (the title), `tint` (the action).

## When to use
- A list, grid or tab root with no items yet (no projects, no printers, no prints), a search with no results, or content that can't load (offline, no permission).
- **Where it sits (convention 11):** centred on a tab root; top-aligned inside a sheet, under the sheet's header, so it doesn't float in the middle of a partial-height sheet. Where the page has a layout (a grid of cards, a printer dashboard), show the real shapes as placeholders instead of an empty state.
- **Loading isn't empty (convention 12):** while content loads, keep the layout with a spinner in place or placeholder shapes, then put the result, or the empty state, in the same spot. Never flash an empty state before the first load finishes.
- **The action (convention 3):** one main action, as a tinted button (`.buttonStyle(.bordered)`), and only when there's a clear next step ("Add Printer", "Try Again"). Any alternatives are text buttons under it; never two filled or tinted buttons. Search with no results has no actions. Our component spec: [`design/components/empty-state.md`](../../../components/empty-state.md).
- Not for errors that block a task the person started (use an alert), and not for a single empty field.
- Write the title as what's missing ("No Printers"), and the description as why and what to do, in one or two short sentences. No blame, no exclamation marks.

## How it works
- **Parts:** a large SF Symbol in secondary colour, a bold title, a description in secondary text, and an optional actions area. The system lays them out, centred, and sizes them for the window and Dynamic Type.
- **Search:** `ContentUnavailableView.search` shows the magnifying glass and "No Results"; `.search(text:)` includes the query ("No Results for "PETG""). Show it as soon as the query has no matches; don't wait for Return.
- **On a list:** put the empty state in an `.overlay` on the `List` when the data is empty, so the list's bars, search field and refresh stay in place.
- **Placeholders:** `.redacted(reason: .placeholder)` turns real views into grey shapes of the same size while their data loads.
- **iPhone and iPad:** the same view. In a split view, the detail column shows an empty state ("No Model Selected") until something is chosen; in a wide window the text stays at a readable width.
- **UIKit:** set `contentUnavailableConfiguration` and update it in `updateContentUnavailableConfiguration(using:)`; call `setNeedsUpdateContentUnavailableConfiguration()` when the data changes.

## How it appears and leaves
- It cross-fades in and out with the content it stands in for. Change the data inside `withAnimation` so the list's rows and the empty state trade places smoothly.
- A placeholder shape cross-fades into the real content; the layout doesn't move.
- The symbol may play one gentle effect on appear (`.symbolEffect(.bounce)`) where it helps, never on a loop.
- **Haptic:** none.
- **Reduce Motion:** a plain cross-fade; symbol effects don't play.

## Accessibility
- VoiceOver reads the title, then the description, then the action as a button. The symbol is decorative.
- The text wraps and grows with Dynamic Type; at the largest sizes the view scrolls rather than clipping (put it in a `ScrollView` or a list overlay).
- The action button meets the 44-point hit target and uses the system's contrast for tinted buttons.
- When search results change to none, VoiceOver users hear the new state if you post an announcement (`AccessibilityNotification.Announcement`) for live filtering.
- Increase Contrast and Reduce Transparency need nothing extra; system colours adapt.

## SwiftUI and UIKit
An empty tab root, centred over its list, with one tinted action, and the search variant:

```swift
import SwiftUI

struct PrintersEmptyExample: View {
    @State private var printers: [String] = []
    @State private var query = ""

    private var matches: [String] {
        query.isEmpty ? printers : printers.filter { $0.localizedCaseInsensitiveContains(query) }
    }

    var body: some View {
        NavigationStack {
            List(matches, id: \.self) { Text($0) }
                .overlay {
                    if printers.isEmpty {
                        ContentUnavailableView {
                            Label("No Printers", systemImage: "printer")
                        } description: {
                            Text("Add a printer to see its status and send it prints.")
                        } actions: {
                            Button("Add Printer") {
                                printers.append("Ender 3 Pro")
                            }
                            .buttonStyle(.bordered)
                        }
                    } else if matches.isEmpty {
                        ContentUnavailableView.search(text: query)
                    }
                }
                .searchable(text: $query)
                .navigationTitle("Printers")
        }
    }
}
```

Top-aligned in a sheet (convention 11), and a loading state that keeps the layout (convention 12):

```swift
import SwiftUI

struct CapturesSheetEmptyExample: View {
    @State private var isLoading = true
    @State private var captures: [String] = []

    var body: some View {
        NavigationStack {
            ScrollView {
                if isLoading {
                    VStack(alignment: .leading) {
                        ForEach(0..<3, id: \.self) { _ in
                            Label("Capture name", systemImage: "cube")
                        }
                    }
                    .redacted(reason: .placeholder)
                } else if captures.isEmpty {
                    ContentUnavailableView(
                        "No Captures",
                        systemImage: "camera.viewfinder",
                        description: Text("Scan an object to make a model from it.")
                    )
                }
            }
            .navigationTitle("Captures")
            .navigationBarTitleDisplayMode(.inline)
            .task {
                try? await Task.sleep(for: .seconds(1))
                withAnimation { isLoading = false }
            }
        }
    }
}
```

UIKit:

```swift
import UIKit

final class ProjectsViewController: UIViewController {
    private var projects: [String] = [] {
        didSet { setNeedsUpdateContentUnavailableConfiguration() }
    }

    override func updateContentUnavailableConfiguration(using state: UIContentUnavailableConfigurationState) {
        guard projects.isEmpty else {
            contentUnavailableConfiguration = nil
            return
        }
        var config = UIContentUnavailableConfiguration.empty()
        config.image = UIImage(systemName: "folder")
        config.text = "No Projects"
        config.secondaryText = "Make or import a model to start a project."
        var button = UIButton.Configuration.bordered()
        button.title = "New Project"
        config.button = button
        config.buttonProperties.primaryAction = UIAction { [weak self] _ in
            self?.projects.append("Untitled")
        }
        contentUnavailableConfiguration = config
    }
}
```
