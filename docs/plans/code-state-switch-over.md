# Plan: code moves in one layer, into `main` ([h3ckman/forge#226](https://github.com/h3ckman/forge/issues/226))

**Status:** proposed (2026-12-17), waiting on Alex's choice in D-67 · **Updated:** 2026-12-17

**Goal:** every change reaches `main` through one PR from a worktree the app cut fresh from `origin/main`, with at most two session levels and no shared branches besides `main`. This applies D-67's option 3; if Alex picks another option, this plan is rewritten before anything starts.

## Steps, in order
Nothing starts until Alex has decided. Steps 1 and 2 don't touch work in flight: the baseline finish and the kit build run to the end as planned today.

| # | Step | Who | Issue | State |
|---|---|---|---|---|
| 1 | Alex picks an option and answers D-67's five questions; D-67's status and index row are updated to match | Alex, then the director | forge#226 | not started |
| 2 | **Land the work in flight as planned:** the kit build (h3ckman/forge#224, #225) on forge `main`; `feat/baseline-finish` into `feat/ui-overhaul`, then the Phase 0 checkpoint | Their managers | their issues | in progress |
| 3 | **Take `feat/ui-overhaul` to `main`** at that checkpoint: the snapshot pass, full CI and Alex's review (UO-9), as a merge of the umbrella's PR (in forge as well as forge-ios). Then empty each repo's "Shared branches" ruleset and delete the umbrella and wave branches | Director; Alex reviews and edits the rulesets | forge-ios, under forge#132 | not started |
| 4 | **The switch for unfinished screens:** one launch setting that the app and the Gallery read, how to add and remove a switch, and a check that none outlives its ship | Engineer, forge-ios | new forge-ios issue | not started |
| 5 | **DerivedData inside each worktree:** `.build/DerivedData` gitignored, the `xcodebuild` lines in forge-ios's docs and scripts pass `-derivedDataPath`, and check that `scripts/check.sh` finds it | Engineer, forge-ios (with step 4) | same issue | not started |
| 6 | **Rules, skills and guides:** the edits listed in D-67's Consequences, as one forge PR in `tools/claude/` and `docs/guides/`. Also a guard case for a chained `cd` and pull, if Alex wants it (D-65's section) | Engineer, forge; Alex approves | new forge issue | not started |
| 7 | **A kit release** carrying step 6 into every repo (D-66), then Alex's install | Director; Alex approves the run | the release's issue | not started |
| 8 | **Phase 1 re-planned on `main`:** h3ckman/forge#213's plan loses its wave branch; its sessions cut from `origin/main` and land behind the switch | Director | forge#213 | not started |
| 9 | **Briefs move to issues:** `start-child` writes each new brief as a comment on its tracking issue. The files in `~/.claude/briefs/` stay where they are, as an archive | Engineer (with step 6) | same as step 6 | not started |
| 10 | **Optional, the organization:** move the five public repos to a free GitHub organization. Then reinstall the kit release App, recreate the rulesets with "Require merge queue" on `main`, add `merge_group` to every workflow a required check comes from, update remotes and Swift package URLs, and check the Project's links | Alex; a director session checks it after | new forge issue | not started |
| 11 | **Review after the first wave on `main`:** count the layers per change, the macOS runs and the incidents from D-67's list, and revisit D-67 | Director | forge#226 | not started |

## How we'll know it's done
- `gh api repos/h3ckman/<repo>/rulesets` shows no branch but `main` protected in each of the five public repos, and `git ls-remote --heads origin 'feat/*'` lists only open PRs' branches.
- A wave's PRs all have base `main` (`gh pr list --state merged --base main`), and none of their sessions ran `git switch` across `.claude/` files (the friction log, h3ckman/forge#202).
- `tools/claude/rules/` has no "integration branch", "umbrella" or "work after merge", and `./tools/claude/test.sh` passes on the release.
- The briefs of the first wave on `main` are comments on their issues.
- Step 11's counts are written in forge#226's closing comment.
