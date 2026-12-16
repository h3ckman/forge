# Conventions: controls · Controls and sheets

**Status:** Done: merged into `feat/phase-0c` (h3ckman/forge-ios#256). Step 4 was dropped: the `.cornerRadius` calls are Swift Charts' own, current API (audit, h3ckman/forge-ios#255) · **Updated:** 2026-12-16 · **Part of:** [the conventions plan](../../ui-overhaul/phase-0/conventions.md); how sessions work: [conventions-sessions.md](../../ui-overhaul/phase-0/conventions-sessions.md)

**Outcome:** `NumberEntry` is built on `Stepper`, the kit takes the tint, sheets close as rule 16 said, only Ember is left, and iOS's glass toggle replaced the HUD toggle (h3ckman/forge-ios#256).

- **Session:** `forge-ios · feat/kit-controls · controls and sheets, Baseline: conventions · Medium`
- **Branch:** `feat/kit-controls`, from forge-ios `feat/phase-0c` once Conventions: cards is merged into it; the PR targets `feat/phase-0c`. **Issue:** h3ckman/forge-ios#247.
- **Builds:** yes. **Subagents:** no; it's small.

**Goal:** the kit's custom controls are built on system controls and take the app's tint; the Gallery's sheets close as rule 16 says; the last old spellings go. It also carries out two of Alex's decisions from the themes and patterns review (2026-12-15): the complexion is **Ember**, and the HUD toggle gives way to **iOS's glass toggle**. Kit and Gallery only: nothing in Thingforge's `App/` changes (UO-8). No snapshot runs or screenshots (UO-9).

## You own
- **ForgeUI:**
  - `Components/NumberEntry.swift`, `Components/HoldToConfirmButton.swift`;
  - `HUDToggleStyle` and its file (`git grep -n 'struct HUDToggleStyle' -- Packages/ForgeUI`).
- **The Gallery:**
  - `Settings/`, `Environment/` (the Tune sheet, `GalleryLook.swift`) and `Rules/`;
  - the entries of the two controls (find them with `git grep -l -E 'NumberEntry|HoldToConfirmButton' -- Gallery/Sources/Entries`);
  - the HUD toggle entries: `kit.hud-toggle` in `Entries/Kit/KitStyles.swift` (that file is the Conventions: cards session's until it merges) and `kit.capture-hud-toggles` in `Entries/Patterns/Capture/CaptureControlEntries.swift`;
  - wherever the per-complexion contact sheets are drawn;
  - `Entries/Native/ChartComposites.swift` and `Entries/Native/StatusAndData.swift`, for the spellings only.
- **Docs, for step 7's three fixes only:** forge-ios `docs/swiftui-conventions.md` and `docs/roadmap.md`.

## Steps
1. **`NumberEntry` on system controls.**
   - First list everything it does today: units, range, step, the keyboard, haptics, accessibility, every variant in its Gallery entry.
   - Rebuild it from `Stepper` and `TextField(value:format:)`, keeping each item (rule 49, "extend a native control before building one").
   - Where it sets `Tokens.Color.accent`, use the tint (`.tint`, rule 30), so the Gallery's System theme reaches it.

   Commit.
2. **`HoldToConfirmButton` takes the tint** instead of `Tokens.Color.accent`. Commit.
3. **The Gallery's sheets:**
   - Settings, Tune and the rules page are browse sheets, so they get a large title and an X on the trailing side (`Button(role: .close)`), not Done with a check (rule 16);
   - Settings' rows use the kit's `IconTileRow` instead of the Gallery's own `SettingsRow`.

   Check from the code that each still opens, scrolls and closes, on iPhone and iPad; Alex looks at the conventions review. Commit.
4. **Spellings: dropped.** The four `.cornerRadius` in `ChartComposites.swift` and `StatusAndData.swift`, and one in ForgeUI's `StatCard`, are Swift Charts' `ChartContent.cornerRadius` on marks: current API, which `clipShape` can't replace. `docs/swiftui-conventions.md` says so.
5. **The complexion is Ember** (Alex, 2026-12-15). Ember is the app as it is: the `AccentColor` asset, iOS's own type, regular density, with no overrides. So:
   - delete the Steel and Bronze candidates (`GalleryLook.swift`), the complexion picker in the Tune sheet, and the per-complexion contact sheets;
   - delete the type-override and density plumbing only if nothing else uses it. **The Foundations page's Type lab stays**, with whatever it needs;
   - keep the System and Thingforge themes, and every other Tune switch.

   Commit.
6. **iOS's glass toggle for the HUD toggle** (Alex, 2026-12-15).
   - First list where `HUDToggleStyle` (`.toggleStyle(.hud)`) is used: the capture HUD and its entries.
   - Replace it with iOS's own glass toggle (`Toggle` with `.toggleStyle(.button)` and `.buttonStyle(.glass)`, as the entry's `builtFrom` already names), keeping every place it works today.
   - Remove `HUDToggleStyle` if nothing uses it any more.

   Commit.
7. **Three docs fixes** (from session Conventions: docs, h3ckman/forge-ios#245, and decision UO-8):
   - `docs/swiftui-conventions.md`, near the top: it says our code already follows every convention. Say what's true: the kit and the Gallery follow them once Baseline: conventions is done.
   - `docs/swiftui-conventions.md`, the spellings section: it says the checks step's lint catches all six rows. Say which rows the lint checks, or that Baseline: checks adds the lint.
   - `docs/roadmap.md`: Baseline: checks is verification *before* Phase 1, not beside it, cut to the checks that run in seconds (lints and registry checks).

   Commit.
8. **Tests, then finish** as [conventions-sessions.md](../../ui-overhaul/phase-0/conventions-sessions.md) says, with no snapshot runs (UO-9): build the Gallery and Forge schemes; ForgeUI's package tests; the `Unit` plan once (the registry tests and orphan check are in it).

## Done when
- [ ] `NumberEntry` is built on `Stepper` and `TextField(value:format:)`, with every feature it had, listed in the PR
- [ ] Neither control sets `Tokens.Color.accent`
- [ ] The Settings, Tune and rules sheets close with an X; Settings uses `IconTileRow`
- [ ] No SwiftUI `.cornerRadius` left in the Gallery or ForgeUI; chart marks keep Swift Charts' own
- [ ] Only Ember is left: no Steel, Bronze or complexion picker; the Type lab works
- [ ] The HUD toggles are iOS's glass toggle, wherever they were used
- [ ] The three docs fixes are in
- [ ] Builds, package tests and `Unit` pass; PR open, with the feature checklist
