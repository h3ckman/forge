# Conventions sessions: how every one works

**Status:** In use, with [the conventions plan](conventions.md) · **Updated:** 2026-12-16 · **Part of:** [Phase 0](../00-phase-0.md)

**Outcome:** closed with the UI overhaul on 2026-12-24 ([its outcome](https://github.com/h3ckman/forge/issues/212#issuecomment-8021870552)). What this section planned and the overhaul didn't build is tracked in [h3ckman/forge-ios#393](https://github.com/h3ckman/forge-ios/issues/393).

Every Conventions session reads this page and its own sub-plan before anything else. The sub-plan says what to do; this page says how. The work is the baseline: the kit (ForgeUI) and the Gallery. Thingforge's own screens in `App/` aren't touched in Phase 0 (UO-8).

## The mantra (Alex, 2026-12-15)
> "I love the way the Gallery app works right now. I don't want to lose functionality. It even looks and feels native / correct. Just bring it in line with Apple's conventions as documented in the plan (and our docs/design). No crazy spaghetti code. Keep in-code comments minimal."

So, for every piece you touch:
1. **Before changing it,** list what it does today: every menu item, gesture, setting, state and variant. Put the list in your PR body as a checklist.
2. **After changing it,** check each item still works, from the code, the build and the tests, and tick it. Name what you couldn't check; Alex looks at the conventions review.
3. **Use Apple's shapes:** native containers (`List`, `Form`, `GroupBox`, `NavigationLink`, `Button`), style protocols with a short form (`extension LabelStyle where Self == …`), environment values for options. No new container types, and no "interim" environment values.
4. **Today's spellings:** `foregroundStyle`, `clipShape`, `Section("…")`, `topBarTrailing`; never `foregroundColor`, `cornerRadius`, `Section(header:)`, `navigationBarTrailing`.
5. **Comments:** how it is and why, in a line, or nothing. No history, plans or "changed from" notes.

## Read first
- The repo's `CLAUDE.md`, and `~/.claude/rules/*.md`.
- **The plan, on forge `main`.** Read it with `git -C ~/Development/forge show origin/main:<path>`:
  - `docs/plans/ui-overhaul/00-phase-0.md`: **the main plan** for Phase 0. Its "Plan files and references" section lists every plan file and Apple design doc;
  - `docs/plans/ui-overhaul/phase-0/conventions.md`: the conventions plan, with the decisions' detail (the decisions themselves, UO-1 to UO-18, are in the main plan);
  - your sub-plan, beside the conventions plan, or in `docs/plans/done/ui-overhaul/` once finished.
- **Apple's design, as we've written it down:**
  - forge `docs/research/apple-tutorials.md`: what Apple's tutorials and samples teach, with links;
  - forge `docs/research/apple-frameworks.md`: the Apple frameworks worth building on;
  - forge-ios `docs/conventions/swiftui.md` and `docs/conventions/ui.md`: how we write SwiftUI, and the rules, each with its Apple link;
  - forge-ios `docs/ui/gallery.md` and `docs/ui/components.md`: the Gallery and the kit.

## Your session
- **Effort:** Medium. **Permission mode:** the coordinator's, so its messages reach you.
- **Branch:** your worktree's branch starts from forge-ios `feat/phase-0c`, the wave's integration branch, and your PR targets it: `gh pr create --base feat/phase-0c`. The coordinator reviews and merges it there, and merges `feat/phase-0c` into `feat/ui-overhaul`, the UI overhaul's umbrella branch, once Baseline: conventions is done.
- **Folder:** your own worktree only. Never `cd` into another worktree or repo, never use the Terminal panel in one, and never run git there; read other repos with `git -C <path> log|show|diff`.
- **Tracking:** your issue (in your sub-plan). Every commit says `Refs h3ckman/forge-ios#<issue>`. No Claude attribution.
- **Refresh points:** each step of your sub-plan ends committed. At each one, check for a message from the coordinator before starting the next step.

## Builds and tests (speed mode, UO-9)
- **No snapshots and no screenshots.** Don't run, record or look at snapshot tests, and take no screenshots. References that drift are expected until the final snapshot pass (h3ckman/forge-ios#251). Your checks are the builds and the `Unit` plan.
- **Build once, test once:**
  - build the schemes you touch (Gallery, Forge) once at the start, to check the base, and once before you push;
  - run the `Unit` plan once, before you push. It includes the Gallery's registry tests and orphan check;
  - run package tests only for the packages you changed: `swift test --package-path Packages/<Name>`.
- **Plain commands only,** run in the background (`run_in_background`), then wait for the notice; don't poll. Plain means: one line, no `cd` before, no redirect or pipe after, no environment variable in front.
  - Build: `xcodebuild -project Forge.xcodeproj -scheme <Gallery|Forge> -destination 'platform=iOS Simulator,name=<your simulator>' ARCHS=arm64 build`
  - Test: `xcodebuild test -project Forge.xcodeproj -scheme Forge -testPlan Unit -destination 'platform=iOS Simulator,name=<your simulator>' ARCHS=arm64`
  - In that form they run outside Claude's sandbox, where the simulator and SwiftPM work. If one can't run that way, ask the coordinator before using a Terminal tab.
- **`gh` and `track.py`** run outside the sandbox only as one plain line. Put a long PR body in a file: `gh pr create … --body-file $TMPDIR/pr.md`.
- **Your own simulator,** so sessions don't collide. Make it at the start and delete it at the end:
  - find the runtime of the existing "iPhone 18 Pro Max" device: `xcrun simctl list devices -j`;
  - `xcrun simctl create "iPhone 18 Pro Max <your session>" "iPhone 18 Pro Max" <that runtime id>`;
  - `xcrun simctl delete "iPhone 18 Pro Max <your session>"` when you're done.
- **No Simulator panel tools** (they ask Alex).
- **No CI waits.** Your PR into `feat/phase-0c` has no required checks; your local build and `Unit` run are the check, and CI's full run comes at Ship.
- **Disk:** builds need 20 GB free (`guard-bash`). If one is refused, tell the coordinator; delete nothing.

## Finishing
1. Review your own diff with the `code-review` skill at low, and fix what it finds.
2. `./scripts/check.sh` passes. Forge-ios's check builds in the sandbox too; inside the sandbox it skips its xcode step when a one-line Metal compile fails (the toolchain's install or its asset lookup), naming the fix (Alex: `xcodebuild -downloadComponent MetalToolchain`); outside the sandbox it always builds.
3. Push once: `git push origin HEAD:refs/heads/<your branch>`, and check the PR's head SHA matches `git rev-parse HEAD`.
4. Open the PR against `feat/phase-0c`, ready (not a draft), short:
   - the release note;
   - `Refs` to your issue;
   - the checklist of what the touched pieces did before, each ticked as still working;
   - the gray-area calls you made, one line each;
   - what ran (builds, `Unit`, package tests) and what's not done.
5. `python3 /Users/incredibleheck/Development/forge/tools/github/track.py note forge-ios#<issue> "<summary>"`, on one line.
6. Send the coordinator a short message (`SendMessage` to `parent`) with links to the PR, the note and the last commit. Then stop. Don't merge.

## Don'ts (each went wrong before)
- Don't redesign. If the plan looks wrong, stop and ask the coordinator; don't build an alternative.
- Don't touch files outside your sub-plan's list. If you must, ask first.
- Don't work in another worktree or repo, and don't use the Terminal panel or the Simulator panel unless the coordinator says so.
- Don't poll a terminal or a run; wait for its notice.
- Don't run snapshot tests, re-record references or take screenshots (UO-9).
- Don't touch Thingforge's screens in `App/` (UO-8).
- Don't ask the coordinator about small calls: decide, and list them in the PR.
- Don't edit `CLAUDE.md`, `AGENTS.md`, `scripts/check.sh`, `.githooks/` or the rules, unless your sub-plan says so.
- Don't start sessions of your own; use subagents only as your sub-plan allows.
- Don't merge, and don't push more than once.

## Subagents
Only where your sub-plan allows. Each gets:
- this page and its slice of your sub-plan;
- one disjoint set of files;
- the rule that it edits and doesn't build: you build and test after it reports, so two builds never share your worktree;
- the helper-script rule: scripts in `./scripts/`, `chmod +x` when made, run as `./scripts/<name>.sh`, throwaway ones deleted before you commit.

You own its results and report them as yours.
