# 0c audit · what's still off Apple's conventions

**Status:** Ready; read-only, beside 0c-3 and 0d (Alex, 2026-12-16: more in parallel) · **Updated:** 2026-12-16 · **Part of:** [the 0c plan](conventions.md); from [0c-sessions.md](0c-sessions.md) only "Read first" and the don'ts apply, since it builds nothing

- **Session:** `forge-ios · read-only · 0c conventions audit · Medium`, on a cheaper model.
- **Worktree:** its own, from forge-ios `feat/phase-0c`. It changes nothing in the repo, and has no branch to push and no PR.
- **Issue:** h3ckman/forge-ios#255.

**Goal:** before checkpoint 0c, a list of every place in ForgeUI and the Gallery that still departs from our written Apple conventions, after 0c-1, 0c-2 and 0c-4 and beside 0c-3. Each place gets a fix and a home, so Alex sees what's left and the next steps are clear.

## The yardstick
- forge-ios `docs/swiftui-conventions.md`: every convention.
- forge-ios `docs/ui-rules.md`: every rule, especially those whose check is "Review" or "(0d)".
- forge `docs/research/apple-tutorials.md`: its verdict table, the topics where our code departs.
- forge `docs/research/apple-frameworks.md`: only where the kit redraws something a framework already does.

## What to look at
- **Navigation:**
  - `NavigationStack` or `NavigationSplitView` with value-based links (`navigationDestination(for:)`);
  - no `NavigationView`;
  - no hand-made back buttons.
- **Rows:** `List`, `Form` and `Section` for rows (rule 51), not a `ScrollView` and `VStack` of hand-drawn rows.
- **Presentation:**
  - sheets, popovers, alerts and confirmation dialogs driven by `item:` or `isPresented:`, not hand-made `Binding(get:set:)`;
  - close buttons as rule 16 says;
  - detents where a sheet is partial.
- **State:**
  - `@Observable` with `@Environment` and `@Bindable`;
  - no `ObservableObject`, `@StateObject`, `@EnvironmentObject` or `@Published` in kit or Gallery code;
  - no singletons reached from views.
- **Styles:**
  - every reusable look is a style protocol with a short form (rule 49);
  - no view type that redraws a native control.
- **Spellings:** anything deprecated in iOS 27, beyond the four `docs/swiftui-conventions.md` lists.
- **Color and type:** system colors and the tint, text styles and Dynamic Type (rules 30, 31 and 35); no literals.
- **Accessibility:**
  - labels on icon-only buttons;
  - `accessibilityElement(children:)` where a row reads as one;
  - layouts that break at the largest text sizes (rule 44).
- **Toolbars and glass:** `ToolbarItem` placements (`topBarTrailing`, `.confirmationAction`); glass only on the control layer (rule 33).
- **Previews:** `#Preview` with sample data, at the layout classes a view branches at.

## How
- **Read only:** use `git grep` and the Read tool. No builds, no simulator, no edits, no commits.
- **Skip what 0c-3 owns:**
  - `NumberEntry`, `HoldToConfirmButton`, `HUDToggleStyle`;
  - the Gallery's `Settings/`, `Environment/` and `Rules/`;
  - the old spellings in `ChartComposites.swift` and `StatusAndData.swift`.

  Note one of these only if 0c-3's sub-plan misses it.
- **For each finding:**
  - `path:line`;
  - the convention or rule, with its link;
  - what's off;
  - the fix, in one line;
  - size: S, M or L;
  - its bucket:
    - **(a)** a quick fix in 0c, in a follow-up session after 0c-3;
    - **(b)** 0d's lints should catch it;
    - **(c)** the final gate, because it needs a simulator or snapshots;
    - **(d)** Phase 1 or later, because it's Thingforge's `App/`;
    - **(e)** leave it, and say why.
- **Report real departures, not taste.** Where Apple's own pages disagree with ours, say so; that's a finding too.

## Output
- **One comment on the audit issue:** `gh issue comment 255 -R h3ckman/forge-ios --body-file $TMPDIR/audit.md`, on one line. It holds:
  - at the top, a short table with the count per bucket and the five findings that matter most;
  - the findings, grouped by bucket and then by area.
- **Then** a short `SendMessage` to `parent` with the comment's link, and stop.

## Don'ts
- No edits, commits, pushes or PRs; no builds; no Terminal or Simulator panel.
- Don't redesign or fix: report.
- `gh` only as one plain line.
