# Conventions: follow-ups from the audit

**Status:** Done: merged into `feat/phase-0c` (h3ckman/forge-ios#261), with Alex's three calls · **Updated:** 2026-12-16 · **Part of:** [the conventions plan](../../ui-overhaul/phase-0/conventions.md) (Baseline: conventions); how sessions work: [conventions-sessions.md](../../ui-overhaul/phase-0/conventions-sessions.md)

**Outcome:** The audit's quick fixes and the lint's pending departures, with Alex's three calls (h3ckman/forge-ios#261).

- **Session:** `forge-ios · feat/conventions-follow-ups · Conventions: follow-ups, #258 · Medium`
- **Branch:** `feat/conventions-follow-ups`, from forge-ios `feat/phase-0c`. The PR targets `feat/phase-0c` and merges after Baseline: checks (h3ckman/forge-ios#235). **Issue:** h3ckman/forge-ios#258.
- **Builds:** yes. **Subagents:** yes, in the three disjoint groups at the end.

**Goal:** the audit's quick fixes (h3ckman/forge-ios#255, bucket a) are done, along with the real departures the checks step's lints allowlist as pending (bucket b). Then the kit and the Gallery follow our written Apple conventions, apart from what the audit says to leave. Read the audit comment first:

```
gh api repos/h3ckman/forge-ios/issues/comments/7757533447 --jq .body
```

Each item below names its finding (a1 to a16, b1, b2), which has the exact `path:line`.

## Alex's three calls
Alex chose the recommended option for all three (2026-12-16). He'll check `ImageCardRow` on screen at the conventions review, and for `GlassCard` he asked to "keep it nice": the look doesn't change.
- **a8 · `GlassCard`:**
  - *Recommended:* a `GroupBoxStyle` (`.groupBoxStyle(.glass(.clear))`), with the enum renamed `GlassCardKind`, so it sits on Apple's container (rule 50);
  - *Or:* keep it, and name it in rule 50 as the one exception.
- **a9 · `ImageCardRow`:**
  - *Recommended:* plain content in its `List` row, with the surface from `.listRowBackground`;
  - *Or:* move it out of the list as a `.groupBoxStyle(.card)`.
- **The HUD toggle** (#256 dropped `HUDToggleStyle`'s selection haptic, its filled symbol when on, and its tinted on-state):
  - *Recommended:* bring the look back as `GlassToggleStyle` (`.toggleStyle(.glass)`), iOS's own toggle restyled from iOS's glass buttons, with the haptic and the filled symbol, as rule 49 asks;
  - *Or:* keep iOS's plain `.toggleStyle(.button)` in `.buttonStyle(.glass)`, as now.

## Decided by the coordinator (small, docs only)
- **Previews:** a kit view's Gallery entry is its preview, because the Gallery shows every variant at every layout class. `#Preview` stays optional in ForgeUI. Say so in `docs/swiftui-conventions.md`.
- **Numbers in views:** the lint covers colors and font sizes. Spacing comes from `Tokens.Spacing`, and the Gallery's stage sizes are exempt. Say exactly that, in place of "never a number in a view".
- **`RowsCard`:** a few rows inside a card. Name it in rule 51 as the card exception (audit, bucket e).
- **Alerts and confirmation dialogs** use a `@State` Bool with `presenting:`, since they have no `item:` form (a11). One line in `docs/swiftui-conventions.md`.

## The work
1. **Navigation** (a2, a3, a10, a11, a12):
   - the 28 destination links become `NavigationLink(value:)`, with a small `Hashable` route enum per stack and `navigationDestination(for:)` at the stack's root. Do the `native.*` navigation entries first: they teach the pattern;
   - a3: the spellings table's `NavigationLink(destination:)` row moves under "Links are data-driven", as our rule that a review catches, not the build;
   - a10: `GalleryRoot`'s What's New sheet uses `.sheet(item:)`;
   - a11: dialogs use a Bool with `presenting:`;
   - a12: the three browse sheets close with `Button(role: .close)` at `.topBarTrailing`.
2. **Rows** (a4, a5):
   - the hand-drawn row stacks become `RowsCard` with `.cardRow` or `.cardLinkRow`, and Discover's Top list a `List` with `.listStyle(.plain)`;
   - then retire `.linkRow` (`LinkRowButtonStyle`) and its entry text.
3. **Color** (a6, a7, b2):
   - the printing placeholder and the Gallery's decorations read the tint (`.tint`, or the kit's `tintColor` value), not `Tokens.Color.accent` or `Color.accentColor`. `ColorPage.swift` and `FoundationsView.swift:163` stay;
   - b2: the PETG color comes from ForgeTokens or `Samples.filaments`.
4. **Type** (b1):
   - the 9-point text in `DeveloperOptions.swift` uses a text style;
   - the hero symbols use `.font(.largeTitle)` with `.imageScale(.large)`, or `@ScaledMetric`;
   - the spacing token used as a font size becomes `@ScaledMetric(relativeTo: .largeTitle)`.
5. **Cards:** a8 and a9, as Alex decided.
6. **Strings, state and entries:**
   - a13: `Text("Done", bundle: .module, comment: …)` in `Adaptations.swift`;
   - a14: `Section { } header: { } footer: { }` in `SettingsFormEntry`'s `builtFrom`, and the camera tile's snippet opens with a `Button`;
   - a15: `ScreenRenderer` comes through `.environment` from the Gallery's root;
   - a16: `DeveloperSettings` uses `@AppStorage`.
7. **The HUD toggle,** as Alex decided.
8. **Docs:**
   - `docs/swiftui-conventions.md`: a3, the alerts line, previews, and numbers in views;
   - `docs/ui-rules.md`: only the text of rule 51 (the `RowsCard` line) and rule 50 (if `GlassCard` stays as the exception). Baseline: checks owns the **Check:** lines;
   - `docs/components.md` and `docs/gallery.md` where an entry or style changes.
9. **Before you push:**
   - merge `origin/feat/phase-0c`. Once Baseline: checks has merged, delete its "fix pending (Conventions: follow-ups)" allowlist entries you fixed, and run its tests;
   - build both schemes, ForgeUI's tests, and `Unit` once (UO-9).

   Then finish as [conventions-sessions.md](../../ui-overhaul/phase-0/conventions-sessions.md) says.

## Subagents
Three disjoint groups, after you've read the audit and listed each finding's files. Move a file that two groups need into one of them.
- **Kit:** ForgeUI only. a4's `WhatsNewSheet` and a5's style, a6, a8, a9, a13, and the HUD toggle.
- **Navigation and sheets:** the Gallery's entries, `Settings/` and `Shell/` files for a2, a10, a11, a12, a14 and a16.
- **Gallery rows, color and type:** the Gallery's `Foundations/`, `Scenes/` and the remaining entries for a4, a7, b1, b2 and a15.

They edit and don't build; you build and test after they report, then do the docs.

## Not yours
- `App/`, which waits for Phase 1 (UO-8).
- `Gallery/Tests/`, which belongs to Baseline: checks, except deleting its pending allowlist entries after it merges.
- The audit's bucket (c), which waits for Ship, and bucket (e), which stays.

## Done when
- [ ] Every bucket-a finding is fixed, or named in the PR as not done with why
- [ ] b1's and b2's real departures are fixed, and their pending allowlist entries removed
- [ ] Alex's three calls are carried out
- [ ] The docs say what the code does: spellings, alerts, previews, numbers, rules 50 and 51
- [ ] Builds, ForgeUI's tests and `Unit` pass; the PR is open into `feat/phase-0c`, after Baseline: checks
