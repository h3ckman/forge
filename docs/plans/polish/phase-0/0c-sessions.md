# 0c sessions: how every one works

**Status:** Draft, 2026-12-15, with [the 0c plan](conventions.md) · **Updated:** 2026-12-15 · **Part of:** [Phase 0](../00-phase-0.md)

Every 0c session reads this page and its own sub-plan before anything else. The sub-plan says what to do; this page says how.

## The mantra (Alex, 2026-12-15)
> "I love the way the Gallery app works right now. I don't want to lose functionality. It even looks and feels native / correct. Just bring it in line with Apple's conventions as documented in the plan (and our docs/design). No crazy spaghetti code. Keep in-code comments minimal."

So, for every piece you touch:
1. **Before changing it,** list what it does today: every menu item, gesture, setting, state and variant. Put the list in your PR body.
2. **After changing it,** check each item still works, and say how you checked.
3. **Use Apple's shapes:** native containers (`List`, `Form`, `GroupBox`, `NavigationLink`, `Button`), style protocols with a short form (`extension LabelStyle where Self == …`), environment values for options. No new container types, and no "interim" environment values.
4. **Today's spellings:** `foregroundStyle`, `clipShape`, `Section("…")`, `topBarTrailing`; never `foregroundColor`, `cornerRadius`, `Section(header:)`, `navigationBarTrailing`.
5. **Comments:** how it is and why, in a line, or nothing. No history, plans or "changed from" notes.

## Read first
- The repo's `CLAUDE.md`, and `~/.claude/rules/*.md`.
- [The 0c plan](conventions.md) and your sub-plan. They're on forge's `feat/phase-0c` branch until 0c is done: `git -C ~/Development/forge show origin/feat/phase-0c:docs/plans/polish/phase-0/<file>` (and `…:docs/research/apple-tutorials.md`).
- forge `docs/research/apple-tutorials.md`: what Apple teaches, with links.
- forge-ios `docs/ui-rules.md`, `docs/gallery.md`, `docs/components.md`, and `docs/swiftui-conventions.md` once session 0c-1 has merged it.

## Your session
- **Effort:** Medium. **Permission mode:** the coordinator's, so its messages reach you.
- **Branch:** your worktree's branch starts from forge-ios `feat/phase-0c`, the wave's integration branch, and your PR targets it: `gh pr create --base feat/phase-0c`. The coordinator reviews and merges it there, and merges `feat/phase-0c` into `feat/ui-overhaul`, the polish pass's umbrella branch, once 0c is done.
- **Folder:** your own worktree only. Never `cd` into another worktree or repo, never use the Terminal panel in one, and never run git there; read other repos with `git -C <path> log|show|diff`.
- **Tracking:** your issue (in your sub-plan). Every commit says `Refs h3ckman/forge-ios#<issue>`. No Claude attribution.
- **Refresh points:** each step of your sub-plan ends committed. At each one, check for a message from the coordinator before starting the next step.

## Builds and tests
- **Plain commands only,** run in the background (`run_in_background`), then wait for the notice; don't poll. Plain means: no `cd` before, no redirect or pipe after, no environment variable in front.
  - Build: `xcodebuild -project Forge.xcodeproj -scheme <Gallery|Forge> -destination 'platform=iOS Simulator,name=<your simulator>' ARCHS=arm64 build`
  - Test: the same with `test` (add `-testPlan Unit` or `-only-testing:<Target>/<Suite>` as your sub-plan says).
  - In that form they run outside Claude's sandbox, where the simulator and SwiftPM work. If one can't run that way, ask the coordinator before using a Terminal tab.
- **Your own simulator,** so sessions don't collide. Make it at the start and delete it at the end:
  - find the runtime of the existing "iPhone 18 Pro Max" device: `xcrun simctl list devices -j`;
  - `xcrun simctl create "iPhone 18 Pro Max <your session>" "iPhone 18 Pro Max" <that runtime id>`;
  - `xcrun simctl delete "iPhone 18 Pro Max <your session>"` when you're done.
- **No Simulator panel tools** (they ask Alex). Look at pictures by reading the PNGs the snapshot tests write, with the Read tool.
- **Snapshots** (Alex, 2026-12-15): re-record and confirm only the entries you change, and look at every picture you re-record. The Gallery's filter is a build setting on the plain command: `xcodebuild test -project Forge.xcodeproj -scheme Gallery … GALLERY_SNAPSHOT_ONLY=<entry ids>` (set up by the 0b finish session). If that doesn't work yet, run the whole Gallery suite once at the end instead. The orphan check must pass. Your PR into `feat/phase-0c` has no required checks, so your local runs are the check; CI's full run happens once, on the pull request that merges `feat/phase-0c` into `feat/ui-overhaul`.
- **Disk:** builds need 20 GB free (`guard-bash`). If one is refused, tell the coordinator; delete nothing.

## Finishing
1. Review your own diff with the `code-review` skill at medium, and fix what it finds.
2. `./scripts/check.sh` passes. If its only failure is the Gallery build saying the Metal Toolchain is missing, that's the sandbox: the toolchain is installed, in a system mount the sandboxed check can't reach. Your plain background `xcodebuild` runs are the Gallery's check then; say so in the PR.
3. Push once: `git push origin HEAD:refs/heads/<your branch>`, and check the PR's head SHA matches `git rev-parse HEAD`.
4. Open the PR against `feat/phase-0c`, ready (not a draft), with:
   - the release note;
   - `Refs` to your issue;
   - what the touched pieces did before, and that they still do;
   - the gray-area calls you made, one line each;
   - what you checked, with the paths of the pictures you looked at;
   - what's not done.
5. `python3 ~/Development/forge/tools/github/track.py note forge-ios#<issue> "<summary>"`.
6. Send the coordinator a short message (`SendMessage` to `parent`) with links to the PR, the note and the last commit. Then stop. Don't merge.

## Don'ts (each went wrong before)
- Don't redesign. If the plan looks wrong, stop and ask the coordinator; don't build an alternative.
- Don't touch files outside your sub-plan's list. If you must, ask first.
- Don't work in another worktree or repo, and don't use the Terminal panel or the Simulator panel unless the coordinator says so.
- Don't poll a terminal or a run; wait for its notice.
- Don't run the full snapshot matrix more than once.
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
