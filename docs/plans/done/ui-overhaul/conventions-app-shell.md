# Conventions: app shell · The app's shell and stores

**Status:** Done: merged into `feat/phase-0c` (h3ckman/forge-ios#248), with Alex's go for UO-4; its app checks wait for Phase 1 (UO-8) · **Updated:** 2026-12-16 · **Part of:** [the conventions plan](../../ui-overhaul/phase-0/conventions.md); how sessions work: [conventions-sessions.md](../../ui-overhaul/phase-0/conventions-sessions.md)

**Outcome:** The app's views read its shared stores from the SwiftUI environment, and its tab bar is the Gallery's (h3ckman/forge-ios#248). Its app checks wait for Phase 1.

- **Session:** `forge-ios · feat/app-shell · the app's shell and stores, Baseline: conventions · Medium`
- **Branch:** `feat/app-shell`, from forge-ios `feat/phase-0c`; the PR targets `feat/phase-0c`. **Issue:** h3ckman/forge-ios#244.
- **Builds:** yes, beside session Conventions: cards (it doesn't touch `App/`). **Subagents:** no; the steps build on each other.

**Goal:**
- **UO-4:** the app's views get its shared stores from the SwiftUI environment, as the Gallery does.
- **UO-5:** the app's tab bar becomes the Gallery's: Search in its own circle, the bar shrinking as a page scrolls, and the print bar moving inline.

Nothing changes while the app runs, except the tab bar.

## You own
- `App/Sources`;
- the app's snapshot references (`App/Tests/Snapshots/`) for the suites your changes touch;
- `docs/ios-app.md`, where it describes the shell.

Not yours: `Packages/`, `Gallery/`, other docs.

## Steps
1. **The stores in the environment** (UO-4).
   - **`ForgeApp.swift`:** pass the five shared stores in, beside the `.environment(AppServices.shared.printer)` that's already there: `.environment(AppRouter.shared)`, `.environment(ProjectsStore.shared)`, `.environment(LibraryDetails.shared)`, `.environment(ProblemReports.shared)` and `.environment(DemoMode.shared)`.
   - **The 12 views** change `@State private var x = T.shared` to `@Environment(T.self) private var x`:

     | File | Line | Store |
     |---|---|---|
     | `DiscoverView.swift` | 16 | `AppRouter` |
     | `Placeholders.swift` | 11, 12 | `DemoMode`, `ProblemReports` |
     | `LibraryBrowser.swift` | 44 | `LibraryDetails` |
     | `LibraryInfoView.swift` | 19 | `LibraryDetails` |
     | `ProjectDetailView.swift` | 15 | `LibraryDetails` |
     | `ProjectsView.swift` | 39, 40, 272 | `ProjectsStore`, `AppRouter`, `ProjectsStore` |
     | `RootView.swift` | 38, 61 | `AppRouter`, `ProblemReports` |
     | `SearchBrowseView.swift` | 17 | `AppRouter` |

     Where a view needs a binding into one (`$router.tab`), add `@Bindable var router = router` at the top of `body`.
   - **Non-view code keeps `.shared`:** App Intents, notifications, commands, background work, and the `ForgeApp.init` calls.
   - **Previews:** each `#Preview` of a view you changed passes the stores in with `.environment(…)`, using the demo content where a store would otherwise read the real folder. Follow how the app's preview files already build their data.
   - Build, and run the `Unit` plan. Commit.
2. **Sheets and alerts from optionals,** in the files you touched in step 1 only: where a hand-made `Binding(get:set:)` decides whether a sheet, alert or confirmation dialog shows, use `.sheet(item:)` or the `presenting:` form with an optional. The other hand-made bindings in the app wait for their screen's rebuild. List each change in the PR. Commit.
3. **The tab bar** (UO-5), in `RootView.swift`:
   - **Search** is `Tab(…, value: .search, role: .search)`, and the searchable `TabView` gets the kit's `.searchTabInOwnCircle()`. Search keeps its Browse page before anything is typed, its grouped results, and the router's `searchQuery` deep link.
   - **The bar** gets the kit's `.minimizesTabBarOnScroll()`.
   - **The print bar:** `.tabViewBottomAccessory(isEnabled:)` becomes the kit's `.statusAccessory(isEnabled: showsPrintBar) { … }`. `PrintAccessory` keeps reading `tabViewBottomAccessoryPlacement`, so it moves inline when the bar shrinks.
   - **Tab titles:** `TabRoot(title:)` takes a `LocalizedStringResource`, so its titles come from the String Catalog (rule 29).
   - **Spacing:** drop the hand-set `.padding(.vertical, 8)` near the accessory.
   - **Check:** on iPhone and iPad, through the app's tests and pictures (not the Simulator panel), that every tab opens, Search opens from its circle and from a deep link, and the print bar shows while printing in demo mode. Commit.
4. **Discover's `.orange`** (`CatalogCards.swift`, line 114) becomes the warning status color from ForgeTokens. Commit.
5. **Docs:** `docs/ios-app.md`'s shell lines, if it describes the tab bar. Commit.
6. **Tests, then finish** as [conventions-sessions.md](../../ui-overhaul/phase-0/conventions-sessions.md) says:
   - the `Forge` scheme builds;
   - the `Unit` plan passes;
   - every app snapshot suite your changes touch runs with `-only-testing:ForgeTests/<Suite>`; re-record only what changed, and look at each picture;
   - any UI test that opens Search passes.

   Five Discover and Search sign-in-tip snapshot tests already fail locally on `main` on this Mac (#236's body). Say so if you meet them, and don't chase them.

## Left for the screen rebuilds (don't touch)
- **Printer** (Phase 1, forge `docs/plans/ui-overhaul/09-printers.md`): the Printer tab's own `Card`, its temperature sheet, and the printer form in a `TaskSheet`.
- **Library** ([06](../../ui-overhaul/06-library.md)): adaptive columns and margins.
- **Discover** ([07](../../ui-overhaul/07-discover.md)): its margins.
- Everywhere: the remaining hand-made bindings.

## Done when
- [ ] No view holds a shared store in `@State`; `ForgeApp` passes all five; non-view code is unchanged
- [ ] The touched views' previews pass their stores in
- [ ] Presentation bindings in the touched files use optionals
- [ ] The tab bar: Search in its own circle with Browse kept, the bar shrinking, the print bar through `statusAccessory`, localized tab titles
- [ ] Discover's warning color
- [ ] Builds and tests pass; PR open with the list of changes and the pictures looked at
