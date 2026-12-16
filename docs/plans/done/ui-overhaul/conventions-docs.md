# Conventions: docs · The conventions docs

**Status:** Done: merged into `feat/phase-0c` (h3ckman/forge-ios#249) · **Updated:** 2026-12-16 · **Part of:** [the conventions plan](../../ui-overhaul/phase-0/conventions.md); how sessions work: [conventions-sessions.md](../../ui-overhaul/phase-0/conventions-sessions.md)

**Outcome:** forge-ios `docs/swiftui-conventions.md`, rules 50 and 51, and the tab bar in `docs/app-structure.md` (h3ckman/forge-ios#249).

- **Session:** `forge-ios · docs/swiftui-conventions · conventions docs, Baseline: conventions · Medium`
- **Branch:** `docs/swiftui-conventions`, from forge-ios `feat/phase-0c` once Baseline: Gallery and Baseline: themes and patterns are in it; the PR targets `feat/phase-0c`. **Issue:** h3ckman/forge-ios#245.
- **PR:** docs only, so the coordinator merges it into `feat/phase-0c` at once.
- **Builds:** none.

**Goal:** forge-ios's docs carry Apple's conventions and the links behind them, so every later session reads one set of rules.

## You own
- `docs/swiftui-conventions.md` (new)
- `docs/ui-rules.md`
- `docs/app-structure.md`
- `docs/roadmap.md`
- `CLAUDE.md`: one line, step 4

Not yours: `docs/gallery.md` and `docs/components.md` (session Conventions: cards), all code.

## Steps
1. **`docs/swiftui-conventions.md`,** at most about 200 lines, in the repo's doc format: a status line, then short sections. Each convention is one to three lines with its Apple link. Take the content from forge's `docs/research/apple-tutorials.md` and [the conventions plan](../../ui-overhaul/phase-0/conventions.md):
   - **How to use this page:** read it before UI work; `docs/ui-rules.md` says what people see, this page says how the SwiftUI is written.
   - **Files and previews:** one type per file; `Type+Purpose.swift`; sample data as statics on models, outside the shipped app; a `#Preview` for every view; sample stores through a `PreviewModifier` trait.
   - **Stacks and layout:** leading and trailing; `.padding()`'s default; spacing from ForgeTokens only where the default won't do; adaptive grids that reflow at the largest text sizes.
   - **Lists:** a list is a `List` (or a `Form`), with `Section`s, `Label` and `LabeledContent` rows, swipe actions and `ContentUnavailableView`; never stacks with dividers drawn by hand.
   - **Cards:** per decision UO-1 and UO-10 in the conventions plan: a static card is a `GroupBox` with the kit's card style; a tappable card is a `NavigationLink` or `Button` with the kit's card button style; the edge and size come from the environment; a card in a `List` row is plain content with `.listRowBackground`.
   - **Navigation and sheets:** data-driven links and `navigationDestination(for:)`; semantic toolbar placements; the presenter owns a sheet's stack; the kit's `TaskSheet` for tasks (rule 16); `.sheet(item:)` for optional models.
   - **Editing:** a `Form`; edit a copy and commit on Done; `TextField(value:format:)`, `Stepper` and `Slider` before anything custom.
   - **Data flow:** `@State` where a value is owned; `@Binding` or `@Bindable` below it; `@Observable` models handed down with `.environment(_:)` and read with `@Environment(Type.self)` (decision UO-4).
   - **Theming:** the tint is the `AccentColor` asset, read as `.tint`; product colors are ForgeTokens' named colors; per-item colors have Scrumdinger's `Theme` shape (`IdentityColor`), and a contrast color is never named `accentColor`.
   - **Accessibility:** combined rows, header traits, labels on icon buttons, spoken units, values on sliders.
   - **Spellings:** the four deprecated ones and their replacements.
   - **Apple's references:** Develop in Swift; App Dev Training (Scrumdinger and Today); the `LabelStyle`, `GroupBoxStyle`, `ButtonStyle`, `controlSize` and `backgroundStyle` pages; the HIG pages for tab bars, sheets, lists and materials. Check each link opens.
2. **`docs/ui-rules.md`:**
   - add **rule 50, Cards** (UO-1, one paragraph) and **rule 51, A list is a List**, in the existing format with a **Check:** line each;
   - rule 11 stays: decision UO-5 agrees with it;
   - where a rule rests on a HIG page, link it (11 tab bars, 16 sheets, 33 materials);
   - the checks that cite the interaction tests under the conventions step cite the checks step.
3. **`docs/app-structure.md`:** the tab bar per UO-5. Search is the system search tab in its own circle (`Tab(role: .search)` with `searchTabInOwnCircle()`), still with Browse before anything is typed; the bar shrinks as a page scrolls; the print bar is the kit's `statusAccessory`. Update the diagram and the "Tabs" lines.
4. **`CLAUDE.md`,** one line in "Working agreements": **UI work:** read `docs/ui-rules.md` (what people see) and `docs/swiftui-conventions.md` (how the SwiftUI is written, with Apple's references) before changing a screen or the kit. Change nothing else there.
5. **`docs/roadmap.md`:** Phase 0's lines: the Gallery and themes and patterns steps at their reviews, the conventions step as the conventions pass, the checks step as verification beside Phase 1.
6. **Docs check:** `python3 ~/Development/forge/tools/docs/check.py .` is clean. Then finish as [conventions-sessions.md](../../ui-overhaul/phase-0/conventions-sessions.md) says.

## Done when
- [ ] `docs/swiftui-conventions.md` exists, links work, and every convention has its Apple source
- [ ] rules 50 and 51 added; HIG links on rules 11, 16 and 33; checks labeled with the conventions step name the checks step
- [ ] `app-structure.md` describes the UO-5 tab bar
- [ ] the `CLAUDE.md` line
- [ ] the roadmap's Phase 0 lines
- [ ] docs check clean; PR open with its release note (`none`, or `Under the hood:` if you prefer)
