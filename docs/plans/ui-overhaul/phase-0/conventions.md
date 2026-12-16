# Baseline: conventions

**Status:** Agreed with Alex, 2026-12-15; nearly done on forge-ios `feat/phase-0c`. Baseline: Gallery and Baseline: themes and patterns are on `main`. Every session below has merged into the wave, with Baseline: checks (h3ckman/forge-ios#259); the review against Apple's guidelines (#260) has its docs fixes, rule 52 and its three fix packages merged (#266, #269, #267, #270, #268); the Picker-shaped pieces (UO-16) are still to do · **Updated:** 2026-12-16 · **Part of:** [Phase 0](../00-phase-0.md) of [the UI overhaul](../README.md)

**Goal:** the kit (ForgeUI) and the Gallery follow the conventions Apple teaches, written in today's APIs, so that every Thingforge screen later rebuilt from the kit inherits them.

**Scope: the baseline, not Thingforge (Alex, 2026-12-16, UO-8).** Phase 0 builds the baseline that guides Thingforge: the kit and the Gallery. No Thingforge screen is rebuilt in Phase 0. The one app change, Conventions: app shell (UO-4, UO-5), is done; the app's own checks wait for Phase 1. Thingforge's screens start in Phase 1, once Alex calls the baseline done.

**The mantra (Alex, 2026-12-15), for every session:** "I love the way the Gallery app works right now. I don't want to lose functionality. It even looks and feels native / correct. Just bring it in line with Apple's conventions as documented in the plan (and our docs/design). No crazy spaghetti code. Keep in-code comments minimal."

**Why:**
- Alex asked on 2026-12-15 for an in-depth pass on Apple's tutorials, after the Browse cards turned out to be built outside convention.
- The research is in [`docs/research/apple-tutorials.md`](../../../research/apple-tutorials.md). Most of our code already follows Apple; the departures are cards, lists drawn by hand, and the app's code from before the kit.

## Decisions
The decisions, UO-1 to UO-10 from this plan and UO-11 to UO-18 from the review against Apple's guidelines, are in one table in [the main plan](../00-phase-0.md#decisions). The detail behind some of them follows.

### Naming the card (UO-10)
`GroupBox` is a struct, so there's no subclass; there are two ways to have "card" in the code.
- **A. Name the look, not the container (recommended).** The styles are called `.card`: `.groupBoxStyle(.card)` for a static card and `.buttonStyle(.card)` for a tappable one. This is how Apple names looks (`.buttonStyle(.bordered)`, `.labelStyle(.iconOnly)`), and tvOS's tappable-card style is literally `.buttonStyle(.card)`. The containers keep their native names, so anyone who knows SwiftUI reads the code at once. If the SDK's tvOS `CardButtonStyle` makes `.card` ambiguous on iOS, the session keeps today's name, `.surface`, and tells us.
- **B. A typealias:** `public typealias Card = GroupBox`, so a static card reads `Card { … } label: { … }`. It's the same type with no runtime cost, but it only covers static cards (a tappable card is still a link with `.buttonStyle(.card)`), the style is still `.groupBoxStyle`, and searching for `GroupBox` misses it.

### UO-4 in detail: the app's stores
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
- **Also in UO-4:** sheets and alerts driven by an optional (`.sheet(item:)`) rather than hand-made `Binding(get:set:)`s.
- **Recommendation: yes, now.** It touches only `App/Sources`, so it runs beside the kit work, and Phase 1's Printer rebuild starts with sample stores in its previews.

### UO-5 in detail: the tab bar you liked
Three of the kit's wrappers do it (ForgeUI `Kit/Adaptations.swift`); the Gallery uses all three, and the app none:
- **Search in its own circle:** `Tab(role: .search)` marks Search as the search tab, and the kit's `searchTabInOwnCircle()` (`tabViewSearchActivation(.searchTabSelection)`) sets it apart at the bar's trailing end, where tapping the circle turns it into the search field above the keyboard. In iOS 27, without that modifier, the search tab sits in the capsule like any other. The app today has an ordinary fifth tab.
- **The bar shrinks as you scroll:** the kit's `minimizesTabBarOnScroll()` (`tabBarMinimizeBehavior(.onScrollDown)`).
- **The status moves inline:** the kit's `statusAccessory(isEnabled:)` (`tabViewBottomAccessory`). The accessory sits above the bar and moves inline beside it once the bar shrinks; while hidden it keeps its place, so pages don't jump. The app calls `tabViewBottomAccessory` directly today.

Search keeps its Browse page before anything is typed (categories, sources, your library, the printer, help). Android keeps Material's own pattern; D-33 says so.

## Where the work happens, and what moves where
- **Nothing moves out of the Gallery.** The Gallery (`Gallery/`) is a separate app from Thingforge (`App/`). Baseline: conventions changes the kit (`Packages/ForgeUI`) and the Gallery's own code. The Thingforge app's shell and stores changed once, in Conventions: app shell; nothing else in `App/` changes in Phase 0 (UO-8).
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
- **"`kit.card`"** is the id of the registry entry the cards session adds: one page showing the card look in every style, edge and state. Its snapshots are recorded in the final snapshot pass (UO-9). It replaces `kit.preview-card`.

## Speed mode (UO-9)
Alex wants this done properly but fast, with quick iterations. Until `feat/ui-overhaul` goes to `main`:
- **No snapshot or screenshot work.** Sessions don't run, record or look at snapshot tests, and take no screenshots. References that drift meanwhile are expected; one snapshot pass before Ship records them all (h3ckman/forge-ios#251).
- **Build once, test once, push once.** A session builds the schemes it touches, runs the `Unit` plan once before its one push, and runs package tests only for the packages it changed.
- **Nothing waits on CI.** Session pull requests merge into `feat/phase-0c` after the coordinator's quick read (UO-7); CI's full run comes at Ship.
- **Decide, don't ask.** Sessions decide gray areas and minor things themselves, list them in their PR body one line each, and message the coordinator only when blocked. Only the decisions above, and anything that changes what Alex sees, wait for him, at checkpoints.
- **Medium effort with a detailed sub-plan each**, now finished in [`plans/done/ui-overhaul/`](../../done/ui-overhaul/). The sub-plans carry the thinking, so the sessions follow steps.
- **Fewer prompts for Alex:** sessions start in the coordinator's permission mode, so its messages reach them, and run builds and tests as plain background commands, never through the Terminal or Simulator panels.

## References and where the docs live
[The Phase 0 plan](../00-phase-0.md) is the main plan; its "Plan files and references" section lists every plan file and Apple design doc. For Baseline: conventions:
- **forge `docs/research/apple-tutorials.md`:** what Apple teaches, topic by topic, with links. Research, kept here because it's shared by every repo.
- **forge `docs/research/apple-frameworks.md`:** the Apple frameworks worth building on, and in what order.
- **forge-ios `docs/conventions/swiftui.md` (new, session Conventions: docs):** how we write SwiftUI: each convention as a short rule with its Apple link, the spellings to avoid, and an "Apple's references" list (Develop in Swift, App Dev Training, the style-protocol pages, the HIG pages behind our rules, current sample code). Later apps get their own: forge-android a Material page.
- **forge-ios `docs/conventions/ui.md`:** what people see; its rules link the HIG page behind them, and new rules cover cards and lists.
- **forge-ios `CLAUDE.md`:** one line pointing at `docs/conventions/ui.md` and `docs/conventions/swiftui.md`, to read before UI work. A pointer costs a line; the pages load only when a session reads them.
- **Apple's samples:** Alex may fork them into one private repo later (Apple's sample code is MIT-licensed; keep its notice), so sessions can read them by path.

## Sessions
Each has a sub-plan, now in [`plans/done/ui-overhaul/`](../../done/ui-overhaul/), its own worktree, branch, pull request and issue, Medium effort, and the coordinator's permission mode. No two write the same files.

| Session | Sub-plan | Owns | Builds | Starts |
|---|---|---|---|---|
| **Themes and patterns: finish** | [themes-and-patterns-finish.md](../../done/ui-overhaul/themes-and-patterns-finish.md) | `feat/gallery-0b`: merge Baseline: Gallery's trim, trim Baseline: themes and patterns, confirm, #239's body and the #234 report | Yes | Done: #239 merged into `feat/gallery-0a`, and #236 took Baseline: Gallery and Baseline: themes and patterns to `main` (`23f8eaa`) |
| **Conventions: docs** | [conventions-docs.md](../../done/ui-overhaul/conventions-docs.md) | forge-ios `docs/`, `CLAUDE.md` | No | Merged into `feat/phase-0c` (h3ckman/forge-ios#249) |
| **Conventions: app shell** | [conventions-app-shell.md](../../done/ui-overhaul/conventions-app-shell.md) | forge-ios `App/Sources` only | Yes | Merged into `feat/phase-0c` (h3ckman/forge-ios#248); its app checks wait for Phase 1 (UO-8) |
| **Conventions: cards** | [conventions-cards.md](../../done/ui-overhaul/conventions-cards.md) | ForgeUI `Patterns/Collections`, `Kit/PreviewCard.swift`, `Kit/Styles/GroupBoxStyles.swift`, `Kit/Styles/ButtonStyles.swift`, `Patterns/Identity/IdentityViews.swift`, `Patterns/RowsAndStatus/Metrics.swift`; the Gallery's `Browse/`, `Shell/GalleryLibrary.swift`, card entries and `Foundations/FoundationsView.swift` | Yes | Merged into `feat/phase-0c` (h3ckman/forge-ios#254), finished by a fresh session |
| **Conventions: controls** | [conventions-controls.md](../../done/ui-overhaul/conventions-controls.md) | ForgeUI `Components/NumberEntry.swift`, `Components/HoldToConfirmButton.swift`, `HUDToggleStyle`; the Gallery's `Settings/`, `Environment/`, `Rules/`, and the entries with old spellings; three docs fixes | Yes | Merged into `feat/phase-0c` (h3ckman/forge-ios#256); its step 4 was dropped, since the `.cornerRadius` calls are Swift Charts' current API |
| **Baseline: checks** | [checks.md](../../done/ui-overhaul/checks.md) | `Gallery/Tests/` (new lint tests, rule 49's registry check); `docs/ui/gallery.md`'s checks and yearly pass; the check lines of rules 31, 35 and 49 | Yes | Merged into `feat/phase-0c` (h3ckman/forge-ios#259) |
| **Conventions: audit** (read-only) | [conventions-audit.md](../../done/ui-overhaul/conventions-audit.md) | Nothing: it reports on h3ckman/forge-ios#255 | No | Done: 16 quick fixes, 2 for the lints, 2 for Ship, 10 to leave |
| **Conventions: follow-ups** | [conventions-follow-ups.md](../../done/ui-overhaul/conventions-follow-ups.md) | The audit's quick fixes across ForgeUI and the Gallery, and the lint's pending departures | Yes | Merged into `feat/phase-0c` (h3ckman/forge-ios#261), with Alex's three calls (#258) |
| **Conventions: review** (read-only, High) | [conventions-review.md](../../done/ui-overhaul/conventions-review.md) | Nothing: it reports on h3ckman/forge-ios#260 | No | Done: its findings, work packages and Alex's calls (UO-11 to UO-18) are on #260 |
| **Conventions: review fixes** | None: the work packages on #260 | P1 navigation and lists, P2 cards and controls, P3 glass and motion: disjoint files across ForgeUI and the Gallery | Yes | Merged (h3ckman/forge-ios#267, #270, #268) |

The coordinator does the forge side in one docs pull request: this plan, the research page, D-33 and `docs/ui-design.md` for UO-5, and the status lines below. It also opens one forge-ios issue per session under forge#132.

**The conventions review (Alex):**
- Alex runs the Gallery in the Simulator and looks at `kit.card`, Browse, and the controls and sheets Conventions: controls changed, in Light and Dark, compact and expanded, and at the largest text size.
- He reads `docs/conventions/swiftui.md`.
- He reads the audit (h3ckman/forge-ios#255) and picks which of its quick fixes come before the baseline is called done.
- With Conventions: controls and Baseline: checks merged, the coordinator merges `feat/phase-0c` into `feat/ui-overhaul`, without waiting on CI (UO-9).

## Order
1. **Done:**
   - **Baseline: Gallery and Baseline: themes and patterns are on `main`** (h3ckman/forge-ios#236, `23f8eaa`). The forge side of Baseline: themes and patterns is h3ckman/forge#166.
   - **The decisions from the themes and patterns review** (Alex, 2026-12-15, all as recommended):
     - the complexion is Ember, the app as it is (its `AccentColor`, iOS's type, regular density), so it adds no tokens;
     - iOS's glass toggle replaces the HUD toggle;
     - the icon redesign and the style names stay;
     - the System theme's blue switches are accepted;
     - for now, the taller Slice button that the prominent button style from Baseline: themes and patterns gives the app's iPad inspectors; the overhaul revisits it (h3ckman/forge-ios#250).

     Removing Steel, Bronze and the complexion picker, and the glass toggle, are the Conventions: controls session's (#247).
   - **In the wave:** Conventions: app shell (the app's shell and stores, #248) and Conventions: docs (the conventions docs, #249) are merged into `feat/phase-0c`. Baseline: themes and patterns came in from its branch, before it reached `main`.
2. **Prep (the coordinator):**
   - merge `main` into `feat/phase-0c`; it brings only the repo check's sandbox fix, h3ckman/forge-ios#252;
   - move `feat/ui-overhaul` up to `main`;
   - put the speed rules (UO-9) into the sub-plans;
   - the App workflow runs only for pull requests into `main` (h3ckman/forge-ios#253, also merged into the wave), so session PRs use no macOS runner.

   All four are done.
3. **Conventions: cards merged** (#246, h3ckman/forge-ios#254), finished by a fresh session in the first one's worktree.
4. **In parallel** (Alex, 2026-12-16: more in parallel):
   - **Conventions: controls** (#247), kit and Gallery only, with three docs fixes;
   - **Baseline: checks** (#235, [checks.md](../../done/ui-overhaul/checks.md)): the old-spellings and no-literals lints and rule 49's registry check, as tests in `Unit`, and the yearly pass written down. It merges after Conventions: controls; checks that need snapshots move to Ship (UO-9);
   - **the conventions audit** (#255, [conventions-audit.md](../../done/ui-overhaul/conventions-audit.md)), read-only, for the conventions review.
5. **Conventions: follow-ups** (#258, [conventions-follow-ups.md](../../done/ui-overhaul/conventions-follow-ups.md)): the audit's 16 quick fixes and the lint's pending departures, with Alex's three calls (2026-12-16). Merged (h3ckman/forge-ios#261).
6. **Conventions: review** (#260, [conventions-review.md](../../done/ui-overhaul/conventions-review.md)), read-only, at High effort, beside the follow-ups: the baseline and our docs and links, measured against Apple's own sources. Done. Alex's calls on it are UO-11 to UO-18; its docs fixes merged in forge-ios (#266) and forge (h3ckman/forge#173), rule 52 merged (#269), and **Conventions: review fixes** P1, P2 and P3 merged (#267, #270, #268). The Picker-shaped pieces (UO-16) come after, in a package of their own.
7. **The conventions review** (above), covering the checks, the follow-ups and the review against Apple's guidelines too. Then Alex calls the baseline done, and Phase 1 starts.

**After Phase 0, not now (UO-8):** Phase 1 rebuilds Thingforge's Printer tab from the kit. These app items wait for it:
- Conventions: app shell's app checks (#244): `Unit` after the tab bar, and a live look at Search's circle and the inline print bar;
- `CLAUDE.md`'s Tabs line;
- rule 11's search-field placement against the app's Search page (#245).

## The rules changed with this plan (Alex, 2026-12-15 and 2026-12-16)
In forge `tools/claude/rules/`, now on forge `main` (h3ckman/forge#167, #168) and installed:
1. **Children run in the coordinator's exact permission mode;** sessions in different modes don't get each other's messages without Alex's approval (`coordinating-sessions.md`).
2. **Effort per wave:** High by default; Medium for procedural work with a detailed sub-plan (`coordinating-sessions.md`).
3. **Long builds and tests as plain background commands,** with the Terminal panel only when they can't run that way, and no Simulator panel tools unless a brief asks: both ask Alex (`sandbox-and-commands.md`, and the brief's checklist).
4. **Every brief points at its sub-plan** in forge `docs/plans/`, and restates the mantra and the don'ts (`coordinating-sessions.md`).
5. **One integration branch per repo for a wave, and one umbrella branch per project** (`feat/ui-overhaul` for the UI overhaul) before `main` (`worktrees-branches-prs.md`).
6. **The sandbox fixes** (2026-12-16, `sandbox-and-commands.md`):
   - `gh` and `git pull` leave the sandbox only as one plain line;
   - new branches don't track, so nothing writes `.git/config`;
   - the repo check skips its xcode build where Metal can't run.
