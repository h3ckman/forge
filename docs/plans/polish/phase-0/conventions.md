# 0c · Apple's conventions

**Status:** Agreed with Alex, 2026-12-15; in progress on forge-ios `feat/phase-0c`: 0c-4 and 0c-1 have merged, the 0b finish is taking #239 to checkpoint 0b, and 0c-2 starts once 0b is in · **Updated:** 2026-12-15 · **Part of:** [Phase 0](../00-phase-0.md) of [the polish pass](../README.md)

**Goal:** the kit, the Gallery and the app's shell follow the conventions Apple teaches, written in today's APIs, so that every screen Phases 1 and 2 rebuild from the kit inherits them.

**The mantra (Alex, 2026-12-15), for every session:** "I love the way the Gallery app works right now. I don't want to lose functionality. It even looks and feels native / correct. Just bring it in line with Apple's conventions as documented in the plan (and our docs/design). No crazy spaghetti code. Keep in-code comments minimal."

**Why:**
- Alex asked on 2026-12-15 for an in-depth pass on Apple's tutorials, after the Browse cards turned out to be built outside convention.
- The research is in [`docs/research/apple-tutorials.md`](../../../research/apple-tutorials.md). Most of our code already follows Apple; the departures are cards, lists drawn by hand, and the app's code from before the kit.

## Decisions
| | Decision | State |
|---|---|---|
| C1 | **Cards on Apple's two containers.** A card that opens something is a `NavigationLink` or `Button` with a card button style; a card that only shows something is a `GroupBox` with the kit's card group-box style. Both read one edge and one size from the environment. Replaces the `Card` + `CardStyle` plan | Alex, 2026-12-15 |
| D1 | **What the code calls a card:** the styles are named `.card` (`.groupBoxStyle(.card)`, `.buttonStyle(.card)`), with no typealias. See "Naming the card" below | As recommended; Alex accepted the plan, 2026-12-15 |
| C2 | Conventions are 0c; verification moves to 0d | Alex, 2026-12-15 |
| C3 | #239 merges at checkpoint 0b without waiting for CI. Sessions can't merge a code PR past its checks (`guard-bash` allows `--admin` only for docs-only PRs), so Alex merges it with GitHub's bypass | Alex, 2026-12-15 |
| C4 | The app's stores move into the SwiftUI environment in 0c, in session 0c-4, which starts at once. See "C4 in detail" | Alex, 2026-12-15 |
| C7 | **One integration branch per repo, `feat/phase-0c`,** with this plan committed in forge's. Each session's branch starts from forge-ios's and its PR merges into it. When 0c is done, the coordinator merges both into **`feat/ui-overhaul`**, the polish pass's umbrella branch, through one PR each; `feat/ui-overhaul` goes to `main` when Alex calls the overhaul done | Alex, 2026-12-15 |
| C5 | **The app's tab bar becomes the Gallery's:** Search in its own circle at the trailing end, the bar shrinking as a page scrolls, and the print status moving inline beside it. It's Alex's checkpoint 0a tab-bar pick, so D-33, forge `docs/ui-design.md` and forge-ios `docs/app-structure.md` change to match. See "C5 in detail" | Alex, 2026-12-15 |
| C6 | A small lint for the old spellings, in 0d's no-literals lint | Alex, 2026-12-15 |

### Naming the card (D1)
`GroupBox` is a struct, so there's no subclass; there are two ways to have "card" in the code.
- **A. Name the look, not the container (recommended).** The styles are called `.card`: `.groupBoxStyle(.card)` for a static card and `.buttonStyle(.card)` for a tappable one. This is how Apple names looks (`.buttonStyle(.bordered)`, `.labelStyle(.iconOnly)`), and tvOS's tappable-card style is literally `.buttonStyle(.card)`. The containers keep their native names, so anyone who knows SwiftUI reads the code at once. If the SDK's tvOS `CardButtonStyle` makes `.card` ambiguous on iOS, the session keeps today's name, `.surface`, and tells us.
- **B. A typealias:** `public typealias Card = GroupBox`, so a static card reads `Card { … } label: { … }`. It's the same type with no runtime cost, but it only covers static cards (a tappable card is still a link with `.buttonStyle(.card)`), the style is still `.groupBoxStyle`, and searching for `GroupBox` misses it.

### C4 in detail: the app's stores
- **What's there.** The app has 13 shared objects (`static let shared`). Views hold five of them in their own state in 12 places, for example `@State private var router = AppRouter.shared` in `RootView`:
  - `AppRouter`, 4 places: the selected tab, the open project, Search's query, Library's filter;
  - `LibraryDetails`, 3 places: details and sizes of library items;
  - `ProjectsStore`, 2 places: the projects folder and its contents;
  - `ProblemReports`, 2 places: saved problem reports;
  - `DemoMode`, 1 place: whether the demo printer and library are on.

  The other eight (`DiscoverModel`, `DiscoverSites`, `PrinterLibrary`, `LibraryThumbnails`, `DiscoverSourcesRequest`, `AppServices`, `PrintNotifier`, `KeptPlates`) are reached as `.shared` from code. Some of that code isn't views at all: App Intents, notifications, background slicing.
- **What "the environment" means.** It's SwiftUI's way to hand an object down the view tree, the way the Gallery does today and Apple teaches in [Making classes observable](https://developer.apple.com/tutorials/app-dev-training/making-classes-observable). The app passes the object in once, at its root: `.environment(AppRouter.shared)`. Any view that needs it says `@Environment(AppRouter.self) private var router`.
- **What changes, and what doesn't.** The objects stay the same single objects, so App Intents and notifications keep using `.shared` and nothing changes while the app runs. Only views stop reaching for the global.
- **Why:**
  - previews and snapshot tests can pass a sample store (a library of three sample projects) instead of reading your real iCloud folder;
  - each object has one visible owner;
  - Swift 6's concurrency checking has fewer globals to worry about.
- **Also in C4:** sheets and alerts driven by an optional (`.sheet(item:)`) rather than hand-made `Binding(get:set:)`s.
- **Recommendation: yes, now.** It touches only `App/Sources`, so it runs beside the kit work, and Phase 1's Printer rebuild starts with sample stores in its previews.

### C5 in detail: the tab bar you liked
Three of the kit's wrappers do it (ForgeUI `Kit/Adaptations.swift`); the Gallery uses all three, and the app none:
- **Search in its own circle:** `Tab(role: .search)` marks Search as the search tab, and the kit's `searchTabInOwnCircle()` (`tabViewSearchActivation(.searchTabSelection)`) sets it apart at the bar's trailing end, where tapping the circle turns it into the search field above the keyboard. In iOS 27, without that modifier, the search tab sits in the capsule like any other. The app today has an ordinary fifth tab.
- **The bar shrinks as you scroll:** the kit's `minimizesTabBarOnScroll()` (`tabBarMinimizeBehavior(.onScrollDown)`).
- **The status moves inline:** the kit's `statusAccessory(isEnabled:)` (`tabViewBottomAccessory`). The accessory sits above the bar and moves inline beside it once the bar shrinks; while hidden it keeps its place, so pages don't jump. The app calls `tabViewBottomAccessory` directly today.

Search keeps its Browse page before anything is typed (categories, sources, your library, the printer, help). Android keeps Material's own pattern; D-33 says so.

## Where the work happens, and what moves where
- **Nothing moves out of the Gallery.** The Gallery (`Gallery/`) is a separate app from Thingforge (`App/`). 0c changes the kit (`Packages/ForgeUI`) and the Gallery's own code, and separately the Thingforge app's shell and stores.
- **The Gallery's scenes stay.** They're the kit's screens assembled with live sample data, and the reference for Phases 1 and 2: the Printer dashboard scene is what Phase 1's Printer tab becomes. They also test that the kit's pieces work together. When a real screen is rebuilt, its scene stays as the kit-only version unless it adds nothing.

## ForgeUI and the Gallery, briefly
- **ForgeUI** (forge-ios `Packages/ForgeUI`) is the kit: our components and patterns, built on SwiftUI's own controls (rule 1, "iOS is the base"; rule 49, "extend a native control before building one"), with values from ForgeTokens (generated from forge `design/tokens`).
  - `Kit/`: one wrapper of ours around each new or changing iOS API (`Adaptations.swift`), page surfaces (`Backdrop`), the layout classes (`WorkspaceLayout`), and `Styles/`, about two dozen styles in Apple's shape. The current card look is one of them:
    ```swift
    public struct SurfaceGroupBoxStyle: GroupBoxStyle {
        public func makeBody(configuration: Configuration) -> some View {
            VStack(alignment: .leading, spacing: spacing) {
                configuration.label.font(.headline)
                configuration.content
            }
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Backdrop.groupedSurface, in: .rect(cornerRadius: cornerRadius))
        }
    }
    public extension GroupBoxStyle where Self == SurfaceGroupBoxStyle {
        static var surface: SurfaceGroupBoxStyle { SurfaceGroupBoxStyle() }
    }
    ```
  - `Components/`: controls such as `NumberEntry` and `HoldToConfirmButton`.
  - `Patterns/`: larger pieces by family: `Collections` (the card kinds, `CardSize`, `CardState`, `CollectionBrowser`, shelves), `RowsAndStatus`, `Flows` (`TaskSheet`, the welcome), `Identity` (`IdentityColor`, which has the shape of Scrumdinger's `Theme`), `Reveal` (the printed reveal and `PrintedMark`), `GlassAndMedia`, `Capture`, `Symbols`.
  - `Resources/`: our custom symbols (`forge.nozzle`, `forge.spool` and 20 more) and the printed mark's toolpath.
- **The Gallery's registry:** every entry is one `GalleryEntry` value, declared once, and Browse, Search, the entry page, the snapshot matrix and the accessibility identifiers are all generated from it. Its fields: a stable `id` (`native.popover` for Apple's controls, `kit.horizontal-menu` for ours: 84 native and 112 kit entries today), a name and summary, group, layer, platforms, `variants`, `states`, `controls`, the rule numbers it follows, `builtFrom` (the native parts, as code), `usedIn`, when to use it and when not, its motion, a copyable `snippet`, its stage and backdrop, and `branchesAtRegularWidth`.
- **"`kit.card`"** is the id of the registry entry the cards session adds: one page showing the card look in every style, edge and state, with its snapshots. It replaces `kit.preview-card`.

## Speed mode
Alex wants this done properly but fast, to reach Phase 1. So:
- **Sessions decide gray areas and minor things themselves** and list them in their PR body. Only the open decisions above, and anything that changes what Alex sees, wait for him.
- **Medium effort with a detailed sub-plan each**, in this folder. The sub-plans carry the thinking, so the sessions follow steps.
- **Snapshots:** each session re-records and confirms only the entries it changes.
- **CI once per phase (C7):** the sessions' pull requests merge into `feat/phase-0c`, which has no required checks, after the coordinator's review. CI's full run happens once, on the pull request that merges `feat/phase-0c` into `feat/ui-overhaul`; anything it finds is fixed there before the merge.
- **0d runs beside Phase 1** rather than before it: its checks and CI change touch tests and workflows, not the screens Phase 1 rebuilds.
- **Fewer prompts for Alex:** sessions start in the coordinator's permission mode, so its messages reach them; they run long builds and tests as plain background commands and check pictures by reading the snapshot images, rather than through the Terminal panel or the Simulator panel, which ask Alex.

## References and where the docs live
- **forge `docs/research/apple-tutorials.md`:** what Apple teaches, topic by topic, with links. Research, kept here because it's shared by every repo.
- **forge-ios `docs/swiftui-conventions.md` (new, session 0c-1):** how we write SwiftUI: each convention as a short rule with its Apple link, the spellings to avoid, and an "Apple's references" list (Develop in Swift, App Dev Training, the style-protocol pages, the HIG pages behind our rules, current sample code). Later apps get their own: forge-android a Material page.
- **forge-ios `docs/ui-rules.md`:** what people see; its rules link the HIG page behind them, and new rules cover cards and lists.
- **forge-ios `CLAUDE.md`:** one line pointing at `docs/ui-rules.md` and `docs/swiftui-conventions.md`, to read before UI work. A pointer costs a line; the pages load only when a session reads them.
- **Apple's samples:** Alex may fork them into one private repo later (Apple's sample code is MIT-licensed; keep its notice), so sessions can read them by path.

## Sessions
Each has a sub-plan in this folder, its own worktree, branch, pull request and issue, Medium effort, and the coordinator's permission mode. No two write the same files.

| Session | Sub-plan | Owns | Builds | Starts |
|---|---|---|---|---|
| **0b finish** | [0b-finish.md](0b-finish.md) | `feat/gallery-0b`: merge 0a's trim, trim 0b, confirm, #239's body and the #234 report | Yes | Running |
| **0c-1 · Conventions docs** | [0c-1-docs.md](0c-1-docs.md) | forge-ios `docs/`, `CLAUDE.md` | No | Merged into `feat/phase-0c` (h3ckman/forge-ios#249) |
| **0c-2 · Cards and collections** | [0c-2-cards.md](0c-2-cards.md) | ForgeUI `Patterns/Collections`, `Kit/PreviewCard.swift`, `Kit/Styles/GroupBoxStyles.swift`, `Kit/Styles/ButtonStyles.swift`, `Patterns/Identity/IdentityViews.swift`, `Patterns/RowsAndStatus/Metrics.swift`; the Gallery's `Browse/`, `Shell/GalleryLibrary.swift`, card entries and `Foundations/FoundationsView.swift` | Yes | Once 0b is in `feat/phase-0c`. It may split work across subagents with disjoint files once the styles land (its sub-plan says how) |
| **0c-4 · The app's shell and stores** | [0c-4-app.md](0c-4-app.md) | forge-ios `App/Sources` only | Yes | Merged into `feat/phase-0c` (h3ckman/forge-ios#248); its checks are left for step 5 below |
| **0c-3 · Controls and sheets** | [0c-3-controls.md](0c-3-controls.md) | ForgeUI `Components/NumberEntry.swift`, `Components/HoldToConfirmButton.swift`; the Gallery's `Settings/`, `Environment/`, and the entries with old spellings | Yes | After 0c-2 merges (two builds at a time, and the card style rename) |

The coordinator does the forge side in one docs pull request: this plan, the research page, D-33 and `docs/ui-design.md` for C5, and the status lines below. It also opens one forge-ios issue per session under forge#132.

**Checkpoint 0c:**
- Alex looks at the kit's `kit.card` page, Browse and the app's tab bar, in Light and Dark, compact and expanded, and at the largest text size.
- He reads `docs/swiftui-conventions.md`.
- The pull requests merge, and Phase 1 starts.

## Order
1. **0a and 0b reach their checkpoints.** #236 merges after Alex's review. The 0b sessions were archived before checkpoint 0b, so the **0b finish** session takes #239 there ([0b-finish.md](0b-finish.md)): it merges 0a's trim, trims 0b's own pictures, confirms, and writes the body and the checkpoint report. Then Alex decides 0b's open questions and merges #239 (C3). It can start before the clean-up, since it only builds once.
   - **0b's decisions** (Alex, 2026-12-15, all as recommended): the complexion is Ember, iOS's glass toggle replaces the HUD toggle, the icon redesign and the style names stay, and the System theme's blue switches are accepted. Ember is the app as it is (its `AccentColor`, iOS's type, regular density), so it adds no tokens. Removing Steel, Bronze and the complexion picker, and the glass toggle, are session 0c-3's (#247). Alex also accepted, for now, the taller Slice button that 0b's prominent button style gives the plate inspector on iPad; Phase 2 revisits it (h3ckman/forge-ios#250).
   - **0b's forge side** is h3ckman/forge#166 (the icon variants and motion steps, the first custom symbols, and color and motion tokens), set to merge to forge `main`. The 0b finish session then regenerates ForgeTokens from forge's `main`.
2. **The clean-up**, before new sessions: archive the finished sessions, and remove their worktrees and build folders (the list went to Alex; unique work is kept until he decides).
3. **0c-4 at once**, from forge-ios `feat/phase-0c`, beside the 0b finish. The branch was cut from `main`, and 0a's branch was merged into it, because the app's tab bar uses the kit's wrappers in `Kit/Adaptations.swift`, which arrive with 0a.
4. **0b into the wave.** Once the coordinator has reviewed the 0b finish, it merges `feat/gallery-0b` into `feat/phase-0c`, as it did 0a, so 0c-2 doesn't wait for #236 and #239 to reach `main`. When they do, it merges `main` into `feat/phase-0c`, keeping the wave's side wherever 0a and 0b, squashed on `main`, meet the wave's later changes. **0c-1** ran first (docs only), then **0c-2**, then **0c-3** after 0c-2 merges into `feat/phase-0c`.
5. **Before checkpoint 0c,** two small passes on `feat/phase-0c`:
   - **the app's checks** left from 0c-4 (#244): the `Unit` plan, the re-recorded tab-bar snapshots, and a live check of Search's circle and the inline print bar;
   - **a closing docs pass** from 0c-1 (#245): two wording nits in `swiftui-conventions.md`, `CLAUDE.md`'s stale Tabs line, rule 11's field placement against the app's Search page, and rule 49's check once 0b is in.
6. **Checkpoint 0c:** the coordinator merges both `feat/phase-0c` branches into `feat/ui-overhaul` (one CI run). Then **Phase 1** (the Printer tab) on its own phase branch, with **0d** beside it.

## The rules changed with this plan (Alex, 2026-12-15)
In forge `tools/claude/rules/`, committed on `feat/phase-0c` and installed before the 0c sessions start:
1. **Children run in the coordinator's exact permission mode;** sessions in different modes don't get each other's messages without Alex's approval (`coordinating-sessions.md`).
2. **Effort per wave:** High by default; Medium for procedural work with a detailed sub-plan (`coordinating-sessions.md`).
3. **Long builds and tests as plain background commands,** with the Terminal panel only when they can't run that way, and no Simulator panel tools unless a brief asks: both ask Alex (`sandbox-and-commands.md`, and the brief's checklist).
4. **Every brief points at its sub-plan** in forge `docs/plans/`, and restates the mantra and the don'ts (`coordinating-sessions.md`).
5. **One integration branch per repo for a wave, and one umbrella branch per project** (`feat/ui-overhaul` for the polish pass) before `main` (`worktrees-branches-prs.md`).
