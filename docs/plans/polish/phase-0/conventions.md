# 0c · Apple's conventions

**Status:** Agreed with Alex, 2026-12-15; in progress on forge-ios `feat/phase-0c`. 0a and 0b are on `main`; 0c-4, 0c-1, 0c-2 and 0c-3 have merged into the wave, and the audit has reported (h3ckman/forge-ios#255). 0d's quick checks have merged (h3ckman/forge-ios#259); the follow-ups and a review against Apple's guidelines are running · **Updated:** 2026-12-16 · **Part of:** [Phase 0](../00-phase-0.md) of [the polish pass](../README.md)

**Goal:** the kit (ForgeUI) and the Gallery follow the conventions Apple teaches, written in today's APIs, so that every Thingforge screen later rebuilt from the kit inherits them.

**Scope: the baseline, not Thingforge (Alex, 2026-12-16, C8).** Phase 0 builds the baseline that guides Thingforge: the kit and the Gallery. No Thingforge screen is rebuilt in Phase 0. The one app change, 0c-4's shell and stores (C4, C5), is done; the app's own checks wait for Phase 1. Thingforge's screens start in Phase 1, once Alex calls the baseline done.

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
| C7 | **One integration branch in forge-ios, `feat/phase-0c`.** Each session's branch starts from it and its PR merges into it. When 0c is done, the coordinator merges it into **`feat/ui-overhaul`**, the polish pass's umbrella branch, through one PR; `feat/ui-overhaul` goes to `main` when Alex calls the overhaul done. forge's plan docs merge into forge `main` as docs-only PRs, so the plan is tracked in one place (Alex, 2026-12-16) | Alex, 2026-12-15 and 2026-12-16 |
| C5 | **The app's tab bar becomes the Gallery's:** Search in its own circle at the trailing end, the bar shrinking as a page scrolls, and the print status moving inline beside it. It's Alex's checkpoint 0a tab-bar pick, so D-33, forge `docs/ui-design.md` and forge-ios `docs/app-structure.md` change to match. See "C5 in detail" | Alex, 2026-12-15 |
| C6 | A small lint for the old spellings, in 0d's no-literals lint | Alex, 2026-12-15 |
| C8 | **Baseline first:** Phase 0 finishes the kit and the Gallery (0c, then 0d's checks) before any Thingforge screen is rebuilt. Phase 1 starts when Alex calls the baseline done | Alex, 2026-12-16 |
| C9 | **Speed until `feat/ui-overhaul` goes to `main`:** sessions do no snapshot or screenshot work; each builds, runs `Unit` and pushes once; nothing waits on CI. The one gate is `feat/ui-overhaul` → `main`: a snapshot pass (h3ckman/forge-ios#251), full CI and Alex's review. See "Speed mode" | Alex, 2026-12-16 |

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
- **Nothing moves out of the Gallery.** The Gallery (`Gallery/`) is a separate app from Thingforge (`App/`). 0c changes the kit (`Packages/ForgeUI`) and the Gallery's own code. The Thingforge app's shell and stores changed once, in 0c-4; nothing else in `App/` changes in Phase 0 (C8).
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
- **"`kit.card`"** is the id of the registry entry the cards session adds: one page showing the card look in every style, edge and state. Its snapshots are recorded in the final snapshot pass (C9). It replaces `kit.preview-card`.

## Speed mode (C9)
Alex wants this done properly but fast, with quick iterations. Until `feat/ui-overhaul` goes to `main`:
- **No snapshot or screenshot work.** Sessions don't run, record or look at snapshot tests, and take no screenshots. References that drift meanwhile are expected; one snapshot pass before the final gate records them all (h3ckman/forge-ios#251).
- **Build once, test once, push once.** A session builds the schemes it touches, runs the `Unit` plan once before its one push, and runs package tests only for the packages it changed.
- **Nothing waits on CI.** Session pull requests merge into `feat/phase-0c` after the coordinator's quick read (C7); CI's full run comes at the final gate.
- **Decide, don't ask.** Sessions decide gray areas and minor things themselves, list them in their PR body one line each, and message the coordinator only when blocked. Only the decisions above, and anything that changes what Alex sees, wait for him, at checkpoints.
- **Medium effort with a detailed sub-plan each**, in this folder. The sub-plans carry the thinking, so the sessions follow steps.
- **Fewer prompts for Alex:** sessions start in the coordinator's permission mode, so its messages reach them, and run builds and tests as plain background commands, never through the Terminal or Simulator panels.

## References and where the docs live
[The Phase 0 plan](../00-phase-0.md) is the main plan; its "Plan files and references" section lists every plan file and Apple design doc. For 0c:
- **forge `docs/research/apple-tutorials.md`:** what Apple teaches, topic by topic, with links. Research, kept here because it's shared by every repo.
- **forge `docs/research/apple-frameworks.md`:** the Apple frameworks worth building on, and in what order.
- **forge-ios `docs/swiftui-conventions.md` (new, session 0c-1):** how we write SwiftUI: each convention as a short rule with its Apple link, the spellings to avoid, and an "Apple's references" list (Develop in Swift, App Dev Training, the style-protocol pages, the HIG pages behind our rules, current sample code). Later apps get their own: forge-android a Material page.
- **forge-ios `docs/ui-rules.md`:** what people see; its rules link the HIG page behind them, and new rules cover cards and lists.
- **forge-ios `CLAUDE.md`:** one line pointing at `docs/ui-rules.md` and `docs/swiftui-conventions.md`, to read before UI work. A pointer costs a line; the pages load only when a session reads them.
- **Apple's samples:** Alex may fork them into one private repo later (Apple's sample code is MIT-licensed; keep its notice), so sessions can read them by path.

## Sessions
Each has a sub-plan in this folder, its own worktree, branch, pull request and issue, Medium effort, and the coordinator's permission mode. No two write the same files.

| Session | Sub-plan | Owns | Builds | Starts |
|---|---|---|---|---|
| **0b finish** | [0b-finish.md](0b-finish.md) | `feat/gallery-0b`: merge 0a's trim, trim 0b, confirm, #239's body and the #234 report | Yes | Done: #239 merged into `feat/gallery-0a`, and #236 took 0a and 0b to `main` (`23f8eaa`) |
| **0c-1 · Conventions docs** | [0c-1-docs.md](0c-1-docs.md) | forge-ios `docs/`, `CLAUDE.md` | No | Merged into `feat/phase-0c` (h3ckman/forge-ios#249) |
| **0c-4 · The app's shell and stores** | [0c-4-app.md](0c-4-app.md) | forge-ios `App/Sources` only | Yes | Merged into `feat/phase-0c` (h3ckman/forge-ios#248); its app checks wait for Phase 1 (C8) |
| **0c-2 · Cards and collections** | [0c-2-cards.md](0c-2-cards.md) | ForgeUI `Patterns/Collections`, `Kit/PreviewCard.swift`, `Kit/Styles/GroupBoxStyles.swift`, `Kit/Styles/ButtonStyles.swift`, `Patterns/Identity/IdentityViews.swift`, `Patterns/RowsAndStatus/Metrics.swift`; the Gallery's `Browse/`, `Shell/GalleryLibrary.swift`, card entries and `Foundations/FoundationsView.swift` | Yes | Merged into `feat/phase-0c` (h3ckman/forge-ios#254), finished by a fresh session |
| **0c-3 · Controls and sheets** | [0c-3-controls.md](0c-3-controls.md) | ForgeUI `Components/NumberEntry.swift`, `Components/HoldToConfirmButton.swift`, `HUDToggleStyle`; the Gallery's `Settings/`, `Environment/`, `Rules/`, and the entries with old spellings; three docs fixes | Yes | Merged into `feat/phase-0c` (h3ckman/forge-ios#256); its step 4 was dropped, since the `.cornerRadius` calls are Swift Charts' current API |
| **0d · The quick checks** | [0d-checks.md](0d-checks.md) | `Gallery/Tests/` (new lint tests, rule 49's registry check); `docs/gallery.md`'s checks and yearly pass; the check lines of rules 31, 35 and 49 | Yes | Merged into `feat/phase-0c` (h3ckman/forge-ios#259) |
| **0c audit** (read-only) | [0c-audit.md](0c-audit.md) | Nothing: it reports on h3ckman/forge-ios#255 | No | Done: 16 quick fixes, 2 for the lints, 2 for the final gate, 10 to leave |
| **Conventions: follow-ups** | [conventions-follow-ups.md](conventions-follow-ups.md) | The audit's quick fixes across ForgeUI and the Gallery, and the lint's pending departures | Yes | Running, with Alex's three calls (#258) |
| **Conventions: review** (read-only, High) | [conventions-review.md](conventions-review.md) | Nothing: it reports on h3ckman/forge-ios#260 | No | Running beside the follow-ups; its findings go to the conventions review |

The coordinator does the forge side in one docs pull request: this plan, the research page, D-33 and `docs/ui-design.md` for C5, and the status lines below. It also opens one forge-ios issue per session under forge#132.

**Checkpoint 0c (Alex):**
- Alex runs the Gallery in the Simulator and looks at `kit.card`, Browse, and the controls and sheets 0c-3 changed, in Light and Dark, compact and expanded, and at the largest text size.
- He reads `docs/swiftui-conventions.md`.
- He reads the audit (h3ckman/forge-ios#255) and picks which of its quick fixes come before the baseline is called done.
- With 0c-3 and 0d merged, the coordinator merges `feat/phase-0c` into `feat/ui-overhaul`, without waiting on CI (C9).

## Order
1. **Done:**
   - **0a and 0b are on `main`** (h3ckman/forge-ios#236, `23f8eaa`). 0b's forge side is h3ckman/forge#166.
   - **0b's decisions** (Alex, 2026-12-15, all as recommended):
     - the complexion is Ember, the app as it is (its `AccentColor`, iOS's type, regular density), so it adds no tokens;
     - iOS's glass toggle replaces the HUD toggle;
     - the icon redesign and the style names stay;
     - the System theme's blue switches are accepted;
     - for now, the taller Slice button that 0b's prominent button style gives the app's iPad inspectors; the overhaul revisits it (h3ckman/forge-ios#250).

     Removing Steel, Bronze and the complexion picker, and the glass toggle, are session 0c-3's (#247).
   - **In the wave:** 0c-4 (the app's shell and stores, #248) and 0c-1 (the conventions docs, #249) are merged into `feat/phase-0c`. 0b came in from its branch, before it reached `main`.
2. **Prep (the coordinator):**
   - merge `main` into `feat/phase-0c`; it brings only the repo check's sandbox fix, h3ckman/forge-ios#252;
   - move `feat/ui-overhaul` up to `main`;
   - put the speed rules (C9) into the sub-plans;
   - the App workflow runs only for pull requests into `main` (h3ckman/forge-ios#253, also merged into the wave), so session PRs use no macOS runner.

   All four are done.
3. **0c-2 merged** (#246, h3ckman/forge-ios#254), finished by a fresh session in the first one's worktree.
4. **In parallel** (Alex, 2026-12-16: more in parallel):
   - **0c-3** (#247), kit and Gallery only, with three docs fixes;
   - **0d's quick checks** (#235, [0d-checks.md](0d-checks.md)): the old-spellings and no-literals lints and rule 49's registry check, as tests in `Unit`, and the yearly pass written down. It merges after 0c-3; checks that need snapshots move to the final gate (C9);
   - **the conventions audit** (#255, [0c-audit.md](0c-audit.md)), read-only, for checkpoint 0c.
5. **The follow-ups** (#258, [conventions-follow-ups.md](conventions-follow-ups.md)): the audit's 16 quick fixes and the lint's pending departures. Running, with Alex's three calls (2026-12-16).
6. **The review against Apple's guidelines** (#260, [conventions-review.md](conventions-review.md)), read-only, at High effort, beside the follow-ups: the baseline and our docs and links, measured against Apple's own sources. Its findings go to the conventions review.
7. **Checkpoint 0c** (above), covering 0d, the follow-ups and the review too. Then Alex calls the baseline done, and Phase 1 starts.

**After Phase 0, not now (C8):** Phase 1 rebuilds Thingforge's Printer tab from the kit. These app items wait for it:
- 0c-4's app checks (#244): `Unit` after the tab bar, and a live look at Search's circle and the inline print bar;
- `CLAUDE.md`'s Tabs line;
- rule 11's search-field placement against the app's Search page (#245).

## The rules changed with this plan (Alex, 2026-12-15 and 2026-12-16)
In forge `tools/claude/rules/`, now on forge `main` (h3ckman/forge#167, #168) and installed:
1. **Children run in the coordinator's exact permission mode;** sessions in different modes don't get each other's messages without Alex's approval (`coordinating-sessions.md`).
2. **Effort per wave:** High by default; Medium for procedural work with a detailed sub-plan (`coordinating-sessions.md`).
3. **Long builds and tests as plain background commands,** with the Terminal panel only when they can't run that way, and no Simulator panel tools unless a brief asks: both ask Alex (`sandbox-and-commands.md`, and the brief's checklist).
4. **Every brief points at its sub-plan** in forge `docs/plans/`, and restates the mantra and the don'ts (`coordinating-sessions.md`).
5. **One integration branch per repo for a wave, and one umbrella branch per project** (`feat/ui-overhaul` for the polish pass) before `main` (`worktrees-branches-prs.md`).
6. **The sandbox fixes** (2026-12-16, `sandbox-and-commands.md`):
   - `gh` and `git pull` leave the sandbox only as one plain line;
   - new branches don't track, so nothing writes `.git/config`;
   - the repo check skips its xcode build where Metal can't run.
