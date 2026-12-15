# 0c-1 · Conventions docs

**Status:** Draft, 2026-12-15 · **Updated:** 2026-12-15 · **Part of:** [the 0c plan](conventions.md); how sessions work: [0c-sessions.md](0c-sessions.md)

- **Session:** `forge-ios · docs/swiftui-conventions · conventions docs, 0c · Medium`
- **Branch:** `docs/swiftui-conventions`, from forge-ios `feat/phase-0c` once 0a and 0b are in it; the PR targets `feat/phase-0c`. **Issue:** opened by the coordinator before you start.
- **PR:** docs only, so the coordinator merges it into `feat/phase-0c` at once.
- **Builds:** none.

**Goal:** forge-ios's docs carry Apple's conventions and the links behind them, so every later session reads one set of rules.

## You own
- `docs/swiftui-conventions.md` (new)
- `docs/ui-rules.md`
- `docs/app-structure.md`
- `docs/roadmap.md`
- `CLAUDE.md`: one line, step 4

Not yours: `docs/gallery.md` and `docs/components.md` (session 0c-2), all code.

## Steps
1. **`docs/swiftui-conventions.md`,** at most about 200 lines, in the repo's doc format: a status line, then short sections. Each convention is one to three lines with its Apple link. Take the content from forge's `docs/research/apple-tutorials.md` and [the 0c plan](conventions.md):
   - **How to use this page:** read it before UI work; `docs/ui-rules.md` says what people see, this page says how the SwiftUI is written.
   - **Files and previews:** one type per file; `Type+Purpose.swift`; sample data as statics on models, outside the shipped app; a `#Preview` for every view; sample stores through a `PreviewModifier` trait.
   - **Stacks and layout:** leading and trailing; `.padding()`'s default; spacing from ForgeTokens only where the default won't do; adaptive grids that reflow at the largest text sizes.
   - **Lists:** a list is a `List` (or a `Form`), with `Section`s, `Label` and `LabeledContent` rows, swipe actions and `ContentUnavailableView`; never stacks with dividers drawn by hand.
   - **Cards:** per decision C1 and D1 in the 0c plan: a static card is a `GroupBox` with the kit's card style; a tappable card is a `NavigationLink` or `Button` with the kit's card button style; the edge and size come from the environment; a card in a `List` row is plain content with `.listRowBackground`.
   - **Navigation and sheets:** data-driven links and `navigationDestination(for:)`; semantic toolbar placements; the presenter owns a sheet's stack; the kit's `TaskSheet` for tasks (rule 16); `.sheet(item:)` for optional models.
   - **Editing:** a `Form`; edit a copy and commit on Done; `TextField(value:format:)`, `Stepper` and `Slider` before anything custom.
   - **Data flow:** `@State` where a value is owned; `@Binding` or `@Bindable` below it; `@Observable` models handed down with `.environment(_:)` and read with `@Environment(Type.self)` (decision C4).
   - **Theming:** the tint is the `AccentColor` asset, read as `.tint`; product colors are ForgeTokens' named colors; per-item colors have Scrumdinger's `Theme` shape (`IdentityColor`), and a contrast color is never named `accentColor`.
   - **Accessibility:** combined rows, header traits, labels on icon buttons, spoken units, values on sliders.
   - **Spellings:** the four deprecated ones and their replacements.
   - **Apple's references:** Develop in Swift; App Dev Training (Scrumdinger and Today); the `LabelStyle`, `GroupBoxStyle`, `ButtonStyle`, `controlSize` and `backgroundStyle` pages; the HIG pages for tab bars, sheets, lists and materials. Check each link opens.
2. **`docs/ui-rules.md`:**
   - add **rule 50, Cards** (C1, one paragraph) and **rule 51, A list is a List**, in the existing format with a **Check:** line each;
   - rule 11 stays: decision C5 agrees with it;
   - where a rule rests on a HIG page, link it (11 tab bars, 16 sheets, 33 materials);
   - the checks that cite "the interaction tests (0c)" cite 0d.
3. **`docs/app-structure.md`:** the tab bar per C5. Search is the system search tab in its own circle (`Tab(role: .search)` with `searchTabInOwnCircle()`), still with Browse before anything is typed; the bar shrinks as a page scrolls; the print bar is the kit's `statusAccessory`. Update the diagram and the "Tabs" lines.
4. **`CLAUDE.md`,** one line in "Working agreements": **UI work:** read `docs/ui-rules.md` (what people see) and `docs/swiftui-conventions.md` (how the SwiftUI is written, with Apple's references) before changing a screen or the kit. Change nothing else there.
5. **`docs/roadmap.md`:** Phase 0's lines: 0a and 0b at their checkpoints, 0c the conventions pass, 0d verification beside Phase 1.
6. **Docs check:** `python3 ~/Development/forge/tools/docs/check.py .` is clean. Then finish as [0c-sessions.md](0c-sessions.md) says.

## Done when
- [ ] `docs/swiftui-conventions.md` exists, links work, and every convention has its Apple source
- [ ] rules 50 and 51 added; HIG links on rules 11, 16 and 33; "(0c)" checks say 0d
- [ ] `app-structure.md` describes the C5 tab bar
- [ ] the `CLAUDE.md` line
- [ ] the roadmap's Phase 0 lines
- [ ] docs check clean; PR open with its release note (`none`, or `Under the hood:` if you prefer)
