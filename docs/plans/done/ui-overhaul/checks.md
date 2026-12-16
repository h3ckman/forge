# Baseline: checks · The quick checks

**Status:** Done: merged into `feat/phase-0c` after Conventions: controls (h3ckman/forge-ios#259) · **Updated:** 2026-12-16 · **Part of:** [Phase 0](../../ui-overhaul/00-phase-0.md), Baseline: checks; how sessions work: [conventions-sessions.md](../../ui-overhaul/phase-0/conventions-sessions.md)

**Outcome:** The old-spellings and no-literals lints and rule 49's registry check run as tests in `Unit`, and the yearly iOS pass is written into forge-ios `docs/gallery.md` (h3ckman/forge-ios#259). The checks that need a simulator or snapshots wait for Ship.

- **Session:** `forge-ios · feat/gallery-checks · Baseline: checks, #235 · Medium`
- **Branch:** `feat/gallery-checks`, from forge-ios `feat/phase-0c`. The PR targets `feat/phase-0c`, and the coordinator merges it after Conventions: controls. **Issue:** h3ckman/forge-ios#235.
- **Builds:** yes. **Subagents:** no.

**Goal:** the baseline's rules become tests that run in seconds in the `Unit` plan, so every later session and CI catch a slip at once:
1. **Rule 49:** every public style in ForgeUI has a Gallery entry.
2. **The old spellings fail** (decision UO-6): `.foregroundColor(`, the view modifier `.cornerRadius(`, `Section(header:`, `.navigationBarLeading` and `.navigationBarTrailing`.
3. **No literals** in ForgeUI and the Gallery (rules 31 and 35): no hard-coded colors (`Color(red:`, `Color(hue:`, `Color(white:`, `UIColor(red:`, hex strings), no fixed font sizes (`.font(.system(size:`), with a short allowlist of deliberate exceptions.
4. **The yearly iOS pass** is written into forge-ios `docs/gallery.md`, with an issue for June 2027.

The checks that need a simulator UI or snapshots wait for Ship (UO-9): accessibility audits, contrast and stress, interaction tests, contact sheets and the CI change. They're not yours.

## You own
- **`Gallery/Tests/`:**
  - a new `SourceLintTests.swift` for checks 2 and 3, with its allowlist in the same file or a new `LintAllowlist.swift`;
  - new tests in `RegistryTests.swift` for check 1.
- **forge-ios `docs/gallery.md`:** a "Checks" section naming the new tests, and the "Yearly iOS pass" section.
- **forge-ios `docs/ui-rules.md`:** only the **Check:** lines of rules 31, 35 and 49, which now name the tests.

Not yours:
- anything on the Conventions: controls session's list (h3ckman/forge-ios#247, `conventions-controls.md`), including `docs/swiftui-conventions.md` and `docs/roadmap.md`;
- `App/` and `scripts/`. The tests run in `Unit`, which every session and CI already run, so the repo check needs no change.

## How the checks work
- **Source scans in a Swift Testing suite** in GalleryTests:
  - find the repository root from `#filePath`;
  - read every `.swift` file under `Packages/ForgeUI/Sources` and `Gallery/Sources`;
  - skip comments, and match each pattern line by line.

  They take seconds and need no simulator UI.
- **Each failure says** `path:line`, the rule, and the fix: "`.foregroundColor` → `.foregroundStyle` (`docs/swiftui-conventions.md`)".
- **The allowlist** holds deliberate exceptions only, each with a one-line reason.
- **Swift Charts' own `.cornerRadius`** on marks (`BarMark`, `SectorMark`) is current API, not the deprecated view modifier (Conventions: cards, Conventions: controls, audit a1). Match only `View.cornerRadius`, or allowlist each chart mark with that reason.
- **The audit's lint findings** (h3ckman/forge-ios#255, section b) are the starting list. Its real departures are allowlisted as "fix pending (Conventions: follow-ups)"; the follow-ups session fixes them and removes the entries.
- **Rule 49's check:**
  - find each `public struct <Name>: <Kind>Style` in ForgeUI, for every style protocol rule 49 names (`ButtonStyle`, `ToggleStyle`, `LabelStyle`, `GaugeStyle`, `ProgressViewStyle`, `GroupBoxStyle`, `LabeledContentStyle`, `ControlGroupStyle`, `DisclosureGroupStyle`, `TipViewStyle`, and any other `…Style` protocol ForgeUI conforms to);
  - check that each style's name, or its short form (`.card`, `.hud`), appears in some Gallery entry's `builtFrom` or `snippet`;
  - fail with the list of what's missing.

  A style that's private to one component isn't public, so it isn't checked.
- **Patterns stay narrow,** exact literal APIs, so the lint catches real literals and not token use.

## Steps
1. **Set up:** your own simulator (`conventions-sessions.md`, "Builds and tests"). Build the Gallery scheme once and run `Unit` once, to see the base pass.
2. **The old-spellings check.** Run it, and list what it finds today.
   - What Conventions: controls is fixing: leave it.
   - Anything else outside your files: allowlist it with the reason "fix pending", and list it in the PR for the coordinator.

   Commit.
3. **The no-literals check,** the same way. Commit.
4. **Rule 49's check.** For a public style that has no entry: allowlist it with "entry pending", and list it in the PR. Commit.
5. **Docs:**
   - in `docs/gallery.md`, a "Checks" section and the "Yearly iOS pass": in June, run the Gallery on the new iOS beta's simulator, then accept, fix or adopt each difference, from [the Phase 0 plan](../../ui-overhaul/00-phase-0.md), "Built to last";
   - open the June 2027 issue: `python3 /Users/incredibleheck/Development/forge/tools/github/track.py open h3ckman/forge-ios "Yearly iOS pass: the iOS 28 beta (June 2027)" --type task --area ui --size S --what "…" --done "…"`, on one line;
   - the **Check:** lines of rules 31, 35 and 49 in `docs/ui-rules.md`.

   Commit.
6. **Before you push:**
   - `git fetch origin` and merge `origin/feat/phase-0c`. If Conventions: controls has merged by then, run the checks again and remove any allowlist entry it fixed;
   - build the Gallery and Forge schemes, and run `Unit` once.
7. **Finish** as [conventions-sessions.md](../../ui-overhaul/phase-0/conventions-sessions.md) says. In the PR, say it merges after Conventions: controls, and list each allowlist entry with its reason.

## Done when
- [ ] The old-spellings and no-literals checks run in the `Unit` plan and pass; every allowlisted exception has a reason
- [ ] Rule 49's check passes: every public style has an entry, or is allowlisted as pending
- [ ] `docs/gallery.md` has the checks and the yearly pass; the June 2027 issue is open
- [ ] The **Check:** lines of rules 31, 35 and 49 name the tests
- [ ] Builds and `Unit` pass; the PR is open, to merge after Conventions: controls
