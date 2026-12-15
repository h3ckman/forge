# 0c-3 · Controls and sheets

**Status:** Draft, 2026-12-15 · **Updated:** 2026-12-15 · **Part of:** [the 0c plan](conventions.md); how sessions work: [0c-sessions.md](0c-sessions.md)

- **Session:** `forge-ios · feat/kit-controls · controls and sheets, 0c · Medium`
- **Branch:** `feat/kit-controls`, from forge-ios `feat/phase-0c` once 0c-2 is merged into it; the PR targets `feat/phase-0c`. **Issue:** opened by the coordinator.
- **Builds:** yes. **Subagents:** no; it's small.

**Goal:** the kit's custom controls are built on system controls and take the app's tint; the Gallery's sheets close as rule 16 says; the last old spellings go.

## You own
- **ForgeUI:** `Components/NumberEntry.swift`, `Components/HoldToConfirmButton.swift`.
- **The Gallery:**
  - `Settings/`, `Environment/` (the Tune sheet) and `Rules/`;
  - the entries of the two controls (find them with `git grep -l -E 'NumberEntry|HoldToConfirmButton' -- Gallery/Sources/Entries`);
  - `Entries/Native/ChartComposites.swift` and `Entries/Native/StatusAndData.swift`, for the spellings only;
  - the references of the entries you change.

## Steps
1. **`NumberEntry` on system controls.**
   - First list everything it does today: units, range, step, the keyboard, haptics, accessibility, every variant in its Gallery entry.
   - Rebuild it from `Stepper` and `TextField(value:format:)`, keeping each item (rule 49, "extend a native control before building one").
   - Where it sets `Tokens.Color.accent`, use the tint (`.tint`, rule 30), so the Gallery's System theme reaches it.

   Re-record and look at its references. Commit.
2. **`HoldToConfirmButton` takes the tint** instead of `Tokens.Color.accent`. Re-record its references. Commit.
3. **The Gallery's sheets:**
   - Settings, Tune and the rules page are browse sheets, so they get a large title and an X on the trailing side (`Button(role: .close)`), not Done with a check (rule 16);
   - Settings' rows use the kit's `IconTileRow` instead of the Gallery's own `SettingsRow`.

   Check each still opens, scrolls and closes, on iPhone and iPad (in the tests or the pictures). Commit.
4. **Spellings:** the four `.cornerRadius` in `ChartComposites.swift` and `StatusAndData.swift` become `.clipShape(.rect(cornerRadius:))`. Their pictures must not change; confirm with a filtered run. Commit.
5. **Tests, then finish** as [0c-sessions.md](0c-sessions.md) says: ForgeUI's package tests; filtered Gallery runs for the entries you changed, re-recorded and confirmed; the registry tests and orphan check.

## Done when
- [ ] `NumberEntry` is built on `Stepper` and `TextField(value:format:)`, with every feature it had, listed in the PR
- [ ] Neither control sets `Tokens.Color.accent`
- [ ] The Settings, Tune and rules sheets close with an X; Settings uses `IconTileRow`
- [ ] No `.cornerRadius` left in the Gallery or ForgeUI
- [ ] Tests pass; PR open
