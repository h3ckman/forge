# Conventions: audit · what's still off Apple's conventions

**Status:** Done: read-only; its findings are on h3ckman/forge-ios#255 · **Updated:** 2026-12-16 · **Part of:** [the conventions plan](../../ui-overhaul/phase-0/conventions.md); from [conventions-sessions.md](../../ui-overhaul/phase-0/conventions-sessions.md) only "Read first" and the don'ts apply, since it builds nothing

**Outcome:** 16 quick fixes, 2 for the lints, 2 for Ship and 10 to leave (h3ckman/forge-ios#255); the quick fixes became Conventions: follow-ups.

- **Session:** `forge-ios · read-only · Conventions: audit · Medium`, on a cheaper model.
- **Worktree:** its own, from forge-ios `feat/phase-0c`. It changes nothing in the repo, and has no branch to push and no PR.
- **Issue:** h3ckman/forge-ios#255.

**Goal:** before the conventions review, a list of every place in ForgeUI and the Gallery that still departs from our written Apple conventions, after Conventions: docs, Conventions: cards and Conventions: app shell and beside Conventions: controls. Each place gets a fix and a home, so Alex sees what's left and the next steps are clear.

## The yardstick
- forge-ios `docs/swiftui-conventions.md`: every convention.
- forge-ios `docs/ui-rules.md`: every rule, especially those whose check is "Review" or "(Baseline: checks)".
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
- **Skip what Conventions: controls owns:**
  - `NumberEntry`, `HoldToConfirmButton`, `HUDToggleStyle`;
  - the Gallery's `Settings/`, `Environment/` and `Rules/`;
  - the old spellings in `ChartComposites.swift` and `StatusAndData.swift`.

  Note one of these only if the Conventions: controls session's sub-plan misses it.
- **For each finding:**
  - `path:line`;
  - the convention or rule, with its link;
  - what's off;
  - the fix, in one line;
  - size: S, M or L;
  - its bucket:
    - **(a)** a quick fix in Baseline: conventions, in a follow-up session after Conventions: controls;
    - **(b)** the checks step's lints should catch it;
    - **(c)** Ship, because it needs a simulator or snapshots;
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
