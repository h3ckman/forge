# Search

A field that finds things as people type, placed where the page's search makes most sense: its own tab, the bottom bar, or under the title.

**SwiftUI:** `.searchable(text:placement:prompt:)` and its `tokens:` form, `.searchSuggestions` with `.searchCompletion`, `.searchScopes`, `.searchFocused`, `.searchToolbarBehavior(.minimize)`, `DefaultToolbarItem(kind: .search, placement: .bottomBar)`, `Tab(role: .search)` with `.tabViewSearchActivation`, and `ContentUnavailableView.search` for no results. **UIKit:** `UISearchController` on `navigationItem.searchController`, `preferredSearchBarPlacement` (`.integrated`, `.integratedButton`, `.integratedCentered`, `.stacked`), `searchBarPlacementAllowsToolbarIntegration`, `UISearchTab`, `UISearchToken` on `searchTextField.tokens`. **Roles:** `text-primary` (typed text), `text-secondary` (the prompt and suggestion details), `tint` (the cursor and token selection).

## When to use
Convention 8 sets where search goes:
- **Its own circle in the tab bar** for the app-wide search: Thingforge's Search tab (`Tab(role: .search)`), which searches the catalogue, the library, the printer's files, captures and Settings together. It opens on a landing page (Browse) before anything is typed (`tab-bars.md`).
- **At the bottom for long lists** without a tab bar: filament and profile pickers, a printer's files. `DefaultToolbarItem(kind: .search, placement: .bottomBar)` beside the page's tools (`toolbars.md`).
- **Under the title on search-first pages,** where finding is the point of the page: `.navigationBarDrawer(displayMode: .always)`.
- **Above the keyboard when focused,** with a close circle: the system moves it there.
- Each tab's own search is scoped to that tab and ends its results with *Search everywhere*, which hands the query to the Search tab.
- Start searching as people type. Show recent searches and suggestions before and while they type. Group results by source, most likely first.
- Tokens for filters people pick from a known set (a material, a source, "Fits Ender 3"); scopes for a few broad categories (All, Models, Prints). Default to the broader scope.
- Not for filtering a short list that fits on screen: use a picker or chips.

## How it works
- **Parts:** the search symbol, the prompt (say what can be found: "Models, prints, settings"), the typed text, tokens before the text, the clear button, and Cancel or a close circle while active. Suggestions show in a list under the field; scopes show as a segmented row under it.
- **Placements:** `.automatic` lets the system choose (the bottom bar on iPhone when there's room; the trailing end of the top bar on iPad); `.toolbar` keeps it in the toolbar; `.navigationBarDrawer` puts it under the title; `.toolbarPrincipal` centres it in the top bar (and the bar then minimizes on scroll by default, `navigation-bars.md`); `.sidebar` puts it at the top of a sidebar column.
- **Minimized:** `.searchToolbarBehavior(.minimize)` shows search as a button-like circle until tapped, then expands it into the field. Use it where the bottom bar is crowded.
- **The search tab:** by default selecting it opens its landing page with the field at the top. `.tabViewSearchActivation(.searchTabSelection)` focuses the field at once and returns to the previous tab on cancel; Thingforge keeps the landing page, so Browse is there before typing.
- **Tokens:** `searchable(text:tokens:token:)` shows the selected tokens as capsules in the field; a suggestion made with `.searchCompletion(token)` adds one. Backspace at the start of the text selects and removes the last token.
- **No results:** `ContentUnavailableView.search(text:)` names what wasn't found. Suggest *Search everywhere* below it in a scoped search.
- **iPhone and iPad:** on iPad, top-bar search sits at the trailing end and resizes with the window; in a compact window it moves to where the iPhone puts it. The system decides from the size class.

## How it appears and leaves
- **Activating:** the field or circle morphs (Liquid Glass) into the full field above the keyboard as the keyboard rises; the rest of the bar fades. On the search tab, the circle expands into the field.
- **Results:** they replace the page's content in place as people type; suggestions slide in under the field.
- **Cancelling:** the field morphs back into its circle or bar slot, the keyboard falls, and the page returns where it was.
- **Haptic:** none. Typing plays the keyboard's own feedback.
- **Reduce Motion:** the morphs become cross-fades; the keyboard still slides (the system's own).

## Accessibility
- VoiceOver reads "Search field", the prompt, and the typed text; tokens read as their labels. Results change silently as people type: when typing pauses, post the number of results (`AccessibilityNotification.Announcement`).
- The prompt is not a label: the field has its own ("Search"). Don't put instructions only in the prompt.
- The field and its tokens grow with Dynamic Type. Suggestions are rows of at least 44 points.
- Dictation works in the field (`.searchDictationBehavior` can turn the microphone on or off where it fits).
- The field is glass; Reduce Transparency frosts it, Increase Contrast adds a border. Contrast of the prompt (`text-secondary`) is the system's.

## SwiftUI and UIKit
The Search tab's page: a landing page before typing, suggestions with recents, tokens for sources, and no results:

```swift
import SwiftUI

struct SearchSource: Identifiable, Hashable {
    let id: String
    let name: String
}

struct SearchTabPageExample: View {
    @State private var query = ""
    @State private var tokens: [SearchSource] = []
    private let sources = [SearchSource(id: "library", name: "Library"), SearchSource(id: "catalogue", name: "Catalogue")]
    private let recents = ["benchy", "cable clip"]
    private let results: [String] = []

    var body: some View {
        NavigationStack {
            Group {
                if query.isEmpty && tokens.isEmpty {
                    List {
                        Section("Browse") {
                            Label("Categories", systemImage: "square.grid.2x2")
                            Label("Sources", systemImage: "globe")
                        }
                    }
                } else if results.isEmpty {
                    ContentUnavailableView.search(text: query)
                } else {
                    List(results, id: \.self) { Text($0) }
                }
            }
            .navigationTitle("Search")
            .searchable(text: $query, tokens: $tokens, prompt: "Models, prints, settings") { token in
                Text(token.name)
            }
            .searchSuggestions {
                ForEach(recents, id: \.self) { recent in
                    Label(recent, systemImage: "clock.arrow.circlepath")
                        .searchCompletion(recent)
                }
                ForEach(sources) { source in
                    Label("In \(source.name)", systemImage: "line.3.horizontal.decrease")
                        .searchCompletion(source)
                }
            }
        }
    }
}
```

A long list with search at the bottom, minimized beside other tools, and a search-first page with the field under the title and scopes:

```swift
import SwiftUI

struct ProfilePickerSearchExample: View {
    @State private var query = ""

    var body: some View {
        NavigationStack {
            List(["0.12 mm Fine", "0.20 mm Standard", "0.28 mm Draft"], id: \.self) { Text($0) }
                .navigationTitle("Profiles")
                .searchable(text: $query)
                .searchToolbarBehavior(.minimize)
                .toolbar {
                    DefaultToolbarItem(kind: .search, placement: .bottomBar)
                    ToolbarSpacer(.flexible, placement: .bottomBar)
                    ToolbarItem(placement: .bottomBar) {
                        Button("New Profile", systemImage: "plus") { }
                    }
                }
        }
    }
}

enum PrinterFileScope: Hashable {
    case all, gcode, timelapses
}

struct PrinterFilesSearchExample: View {
    @State private var query = ""
    @State private var scope = PrinterFileScope.all
    @FocusState private var searching: Bool

    var body: some View {
        NavigationStack {
            List(["tower.gcode", "lid.gcode"], id: \.self) { Text($0) }
                .navigationTitle("Files")
                .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "File name")
                .searchFocused($searching)
                .searchScopes($scope) {
                    Text("All").tag(PrinterFileScope.all)
                    Text("G-code").tag(PrinterFileScope.gcode)
                    Text("Timelapses").tag(PrinterFileScope.timelapses)
                }
        }
    }
}
```

UIKit: a search controller that integrates as a button, kept out of the iPhone toolbar, and a token:

```swift
import UIKit

final class PrinterFilesSearchViewController: UIViewController, UISearchResultsUpdating {
    private let searchController = UISearchController(searchResultsController: nil)

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Files"
        searchController.searchResultsUpdater = self
        searchController.searchBar.placeholder = "File name"
        searchController.searchBar.scopeButtonTitles = ["All", "G-code", "Timelapses"]
        navigationItem.searchController = searchController
        navigationItem.preferredSearchBarPlacement = .integratedButton
        navigationItem.searchBarPlacementAllowsToolbarIntegration = false

        let token = UISearchToken(icon: UIImage(systemName: "printer"), text: "Ender 3 Pro")
        searchController.searchBar.searchTextField.tokens = [token]
    }

    func updateSearchResults(for searchController: UISearchController) {
        let query = searchController.searchBar.text ?? ""
        print("Search:", query)
    }
}
```
