# Plan: code moves in one layer, into `main` ([h3ckman/forge#226](https://github.com/h3ckman/forge/issues/226))

**Status:** accepted (2026-12-17): Alex chose option 3 and answered D-67's five follow-on questions · **Updated:** 2026-12-17

**Goal:** every change reaches `main` through one PR from a worktree the app cut fresh from `origin/main`, with at most two session levels and no shared branches besides `main`, and every PR marked ready only when it's truly ready (D-67, "Ready means ready"). This applies D-67's option 3, Alex's pick.

## Steps, in order
Alex answered D-67's five questions on 2026-12-17: the switch-over happens at the checkpoint after the baseline finish (step 3), and never switching a worktree applies now. Steps 1 and 2 don't touch work in flight: the baseline finish and the kit build run to the end as planned today.

| # | Step | Who | Issue | State |
|---|---|---|---|---|
| 1 | Alex picks an option (option 3, 2026-12-17) and answers D-67's five follow-on questions (2026-12-17); D-67's status and index row follow | Alex, then the director | forge#226 | done |
| 2 | **Land the work in flight as planned:** the kit build (h3ckman/forge#224, #225) on forge `main`; `feat/baseline-finish` into `feat/ui-overhaul`, then the Phase 0 checkpoint | Their managers | their issues | in progress |
| 3 | **Take `feat/ui-overhaul` to `main`** at that checkpoint: the snapshot pass, full CI and Alex's review (UO-9), as a merge of the umbrella's PR (in forge as well as forge-ios). Then empty each repo's "Shared branches" ruleset and delete the umbrella and wave branches | Director; Alex reviews and edits the rulesets | forge-ios, under forge#132 | not started |
| 4 | **The switch for unfinished screens:** one launch setting that the app and the Gallery read, how to add and remove a switch, and a check that none outlives its ship | Engineer, forge-ios | new forge-ios issue | not started |
| 5 | **DerivedData inside each worktree:** `.build/DerivedData` gitignored, the `xcodebuild` lines in forge-ios's docs and scripts pass `-derivedDataPath`, and check that `scripts/check.sh` finds it | Engineer, forge-ios (with step 4) | same issue | not started |
| 6 | **Rules, skills and guides:** the edits listed in D-67's Consequences, as one forge PR in `tools/claude/` and `docs/guides/`. "Ready means ready" goes into `worktrees-branches-prs.md`'s pull-request section and into the finish steps of every `start-child` template that opens a PR (engineer, manager), and `child-handback` checks it: an `Approved at` entry before ready, the local checks at that SHA in the PR body, and no push after ready but CI fixes. Two more rule lines: kit releases go out when few PRs are open into the branches they touch; a branch a release strands is replayed onto a fresh branch from `main`, never merged across protected files. Also a guard case for a chained `cd` and pull, if Alex wants it (D-65's section) | Engineer, forge; Alex approves | new forge issue | not started |
| 7 | **A kit release** carrying step 6 into every repo (D-66), then Alex's install | Director; Alex approves the run | the release's issue | not started |
| 8 | **Phase 1 re-planned on `main`:** h3ckman/forge#213's plan loses its wave branch; its sessions cut from `origin/main` and land behind the switch | Director | forge#213 | not started |
| 9 | **Briefs move** to `docs/briefs/` in each parent's own folder, whatever the repo, ignored by Alex's global git ignore (Alex, 2026-12-17: "why not have all sessions just use docs/briefs for whatever repo they're in?"): `start-child` writes each new brief there, and the child reads it by full path. The files in `~/.claude/briefs/` stay where they are, as an archive | Engineer | forge#226 | done in the kit source; reaches the repos with step 7 |
| 9a | **Proposed kit item:** `scripts/ready-check.sh`, which runs the local checks at the head SHA and writes the SHA and results into the PR body. Built only if Alex says so, as its own kit release | Alex decides; then an engineer, forge | new forge issue, if wanted | not started |
| 10 | **Later, only if the macOS CI wait hurts (Alex, 2026-12-17), the organization:** move the five public repos to a free GitHub organization. Then reinstall the kit release App, recreate the rulesets with "Require merge queue" on `main`, add `merge_group` to every workflow a required check comes from, update remotes and Swift package URLs, and check the Project's links | Alex; a director session checks it after | new forge issue | not started |
| 11 | **Review after the first wave on `main`:** count the layers per change, the macOS runs, the wasted ones (ready runs that failed for code reasons; above about 1 in 5, tighten the rules) and the incidents from D-67's list, and revisit D-67. Then report the wasted-run count at every checkpoint | Director | forge#226 | not started |

## How we'll know it's done
- `gh api repos/h3ckman/<repo>/rulesets` shows no branch but `main` protected in each of the five public repos, and `git ls-remote --heads origin 'feat/*'` lists only open PRs' branches.
- A wave's PRs all have base `main` (`gh pr list --state merged --base main`), and none of their sessions ran `git switch` across `.claude/` files (the friction log, h3ckman/forge#202).
- `tools/claude/rules/` has no "integration branch", "umbrella" or "work after merge", and `./tools/claude/test.sh` passes on the release.
- The briefs of the first wave on `main` are in `docs/briefs/` in their parents' own folders, and `git status` doesn't list them.
- Every ready PR of that wave has an `Approved at <sha>` entry older than its ready event, and a PR body naming that SHA and its local checks; the wasted-run count is under about 1 in 5.
- Step 11's counts are written in forge#226's closing comment.
