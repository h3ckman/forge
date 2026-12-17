# D-67 · Code moves in one layer, into `main`, in the tools' own worktrees

**Status:** Decided (Alex, 2026-12-17), option 3: "Go with this but ensure that PRs marked ready are truly ready"; its five follow-on questions answered the same day · **Updated:** 2026-12-17

## For Alex, on one page
**The decision in five lines** (option 3, Alex, 2026-12-17):
1. **Every change goes straight to `main` in one PR.** No wave or umbrella branches. Big work lands in small pieces, with unfinished screens behind a switch until they're ready to show.
2. **Every writing session gets the app's own worktree, cut fresh from `origin/main`, and never moves it to another branch.** Reviewers read the PR's diff; verifiers check the PR's head out in a throwaway worktree.
3. **One session, one deliverable, one PR.** The app archives the session when its PR merges; any follow-up work gets a new session.
4. **Two levels at most:** the director, then its workers (engineers, reviewers, verifiers, researchers). A manager only for an effort with more than four workers running at once.
5. **Later, your call:** move the five public repos to a free GitHub organization. Then `main` can use a merge queue, which tests a batch of PRs together on one macOS run.

**The cost:** without a merge queue, each ready app PR takes one macOS run (15 to 40 minutes), where today a whole project takes one. So "ready" is the last step, after review and local checks at the exact SHA, never a way to find out whether it passes ("Ready means ready", below).

**Before and after** (one change to the app):
```
Today: 3 branch layers, 1 app build per project, found late
  worktree (cut from main) --switch--> feat/<piece> --PR--> feat/baseline-finish --PR--> feat/ui-overhaul --PR--> main
                                        squash        no app build           no app build          the one app build

Proposed: 1 layer, each change tested on top of main
  worktree (cut from origin/main) --> feat/<piece> --PR--> main
                                       app build when the PR is ready (or once per batch, with a merge queue)
```

**Decided:** option 3, one layer into `main` (Alex, 2026-12-17), with PRs marked ready only when they're truly ready.

**The five follow-on questions, decided** (Alex, 2026-12-17):
1. **The UI overhaul** goes to `main` at the checkpoint after the baseline finish. Phase 1 runs on `main`, behind a switch.
2. **When:** the switch-over to these rules happens at that checkpoint, so nothing in flight moves. Never switching a worktree applies now.
3. **The organization move,** for a merge queue: later, and only if the macOS CI wait hurts.
4. **Briefs** live in `docs/briefs/` in each parent's own folder, whatever the repo, ignored by Alex's global git ignore: "why not have all sessions just use docs/briefs for whatever repo they're in?" Not the tracking issue, not a private repo.
5. **Settings stay Alex's:** auto-archive after merge stays on; no sandbox, permission or `worktree.*` setting changes.

## Why
Alex asked how code should move between many sessions, "without any pre-conceptions about our setup", and how to get "out of the multiple layer deep". The research is in [`research/parallel-agents-code-state.md`](../research/parallel-agents-code-state.md), with our setup compared at its end. Four findings drive this decision:
- **Every agent vendor hands work back as one branch and one PR into the base you pick, usually the default branch.** None puts integration branches between an agent and `main`; of the open-source tools, only ccpm groups agents on one branch per epic. Trunk-based development now says so for agents: "each of those agent sessions is a short-lived feature branch".
- **Claude Code cuts a worktree only from the default branch or from local `HEAD`** ("You can't set `worktree.baseRef` to a branch name"), and the app cuts each session's worktree from `origin/main` (as observed; its base isn't documented). Our children start on `main` and then switch to a wave branch. Moving a worktree from one branch to another is what went wrong in incident 1.
- **The limit is review and verification, not agent count.** Each extra level is another relay and another message queue (incident 4). The published hierarchies have one coordinator over the workers.
- **The safe way to land many small changes is to test each one on top of the newest base.** A merge queue does that in batches, but GitHub offers it only to repos owned by an organization.

**The incidents tested** (2026-12-14 to 17):
1. A reviewer's worktree switched between branches that differed in protected `.claude` files; the switch stopped halfway in the sandbox (h3ckman/forge-ios#328, #329).
2. An unarchived session came back on its old scratch branch.
3. A local `feat/baseline-finish` fell behind GitHub's within hours.
4. Messages between sessions queued, and instructions crossed.
5. Each worktree's Xcode DerivedData (about 2.2 GB) ran the disk low.
6. Wave PRs skip the app build, so a project is tested once, at the end.
7. Screenshots were taken at one commit while a fix PR changed the same code.
8. A chained `cd … && git pull` in a main checkout ran in the sandbox and stopped halfway.
9. Three branch levels for one change.

## Options
| | 1. Keep the shape, fix the edges | 2. One project branch, no wave branches | **3. One layer into `main` (chosen)** | 4. Option 3 plus a merge queue |
|---|---|---|---|---|
| **Branch layers** for one change | 3 (piece → wave → umbrella → `main`) | 2 for a named project (piece → project → `main`); 1 for everything else | 1 (piece → `main`) | 1 |
| **Incidents prevented** | 1, 2, 7 fully; 3, 5, 8 partly | 1, 2, 7 fully; 3, 4, 5, 8, 9 partly | 1, 2, 3, 7, 9 fully; 4, 5, 6, 8 partly | as 3, and 6 fully |
| **macOS app builds** | One per project, at the end | One per checkpoint PR into `main` | One per ready app PR; drafts skip it. A wave of about 9 PRs takes about 9 runs of 15 to 40 minutes, where today it takes 1 | One per batch, on the combined result |
| **Disk** | As today, with DerivedData freed when a worktree goes | Fewer long-lived worktrees | Fewest: no integration worktrees | As 3 |
| **Migration** | Rule edits only | Phase 1's plan (h3ckman/forge#213) drops its wave branch | The overhaul goes to `main` at its next checkpoint; rules, skills and two guides change; the "Shared branches" ruleset empties | As 3, plus moving the repos (below) |
| **What changes for Alex** | Nothing visible | One shared branch to think about, not two | Checkpoints are reviewed on `main`, behind the switch; fewer merges to ask about | Plus one move, and a queue in place of auto-merge |
| **Stays Alex's** | Settings, sandbox, rulesets, kit releases | As 1 | As 1, plus emptying "Shared branches" | As 1, plus the move, the App and the queue rule |

**What each option fixes beyond its shape** (all four take these):
- **A worktree never moves to another branch.**
  - A reviewer reads `gh pr diff` and files at the SHA (`git show <sha>:<path>`), with no checkout.
  - Anything that must build or run goes to a verifier: a subagent with `isolation: worktree`, or a session whose fresh worktree moves only forward, from `main` to the PR's head.
  - Fixes incident 1. The guard D-65 and D-66 are building also refuses the crossing inside the sandbox.
- **Shared branches are named only as `origin/<branch>` plus a SHA.** Never a local branch of a shared name (incident 3).
- **One session, one PR.** No work after the merge, and no unarchiving to continue (incident 2).
- **Evidence names the SHA it was made at.** A reviewer rejects pictures older than the PR's head; CI's snapshot artifacts are preferred (incident 7).
- **DerivedData moves inside the worktree,** with `-derivedDataPath .build/DerivedData`, gitignored. Removing a worktree then frees its build, and the two build slots cap the peak (incident 5).
- **Instructions travel as files, not messages.** A message says only "read X at SHA Y", and the receiver reads it at its next refresh point (incident 4).
- **D-65's guard could refuse a chained `cd` and pull,** with the fix in its reason (incident 8). That's a kit change, for Alex to approve.

**Option 3, role by role:**
- **Director:** plans with Alex, writes each brief (in `docs/briefs/` in its own folder), starts workers, reviews and merges into `main`. It keeps no integration branch and does no `main` → umbrella merges.
- **Manager:** only for an effort with more than four workers at once. It merges its workers' PRs into `main` on the reviewer's "ok" at the head SHA.
- **Engineer:**
  - works in the app's worktree, cut from `origin/main`, with no switch;
  - pushes `feat/<name>` and opens a draft PR into `main`;
  - marks it ready once, by "Ready means ready", with Auto-fix on;
  - is archived when the PR merges.
- **Reviewer:** reviews the diff at a SHA, with no checkout, and posts one entry as today.
- **Verifier:** checks the PR's head out in its own fresh worktree, builds, runs and pictures it, and names the SHA it ran at.
- **Researcher:** unchanged.

**Option 4, the organization move:**
- Moving forge, forge-ios, forge-android, SlicerKit and ViewportKit to a free organization gives them merge queues (public repos only). Native stacked PRs then land through the queue as one group.
- **The costs:**
  - remotes and Swift package URLs follow GitHub's redirects, but should be updated;
  - D-66's GitHub App is reinstalled, and the rulesets recreated;
  - each workflow adds `merge_group`;
  - the Project stays yours, and its links need checking.
- **The benefit:** batched, combined macOS runs, which none of the other options offers.
- It's reversible: repos can move back.
- forge-business stays private, and private repos get no queue on the free plan.

**Not proposed:**
- **Containers or cloud agents for the app:** it builds only with Xcode on macOS, so this would fit Linux-only work at best.
- **Separate clones:** they add drift and give nothing a worktree doesn't.
- **Adopting an open-source orchestrator:** each does what the app already does here. Their licenses (MIT, Apache-2.0, claude-squad's AGPL-3.0) are listed in the research.

## Decision (option 3, Alex, 2026-12-17)
- **Trunk:** every PR targets `main`, squash only. No wave, integration or umbrella branches.
  - A change too big for one PR lands as a native stacked PR, or in steps behind a switch: one launch setting the app and the Gallery read, removed when the work ships.
  - The "Shared branches" ruleset is emptied once `feat/ui-overhaul` merges. D-66's release workflow then writes to `main` only.
- **Worktrees as the tools make them:**
  - each writing session runs in the app's worktree, cut from `origin/main`;
  - no session switches a worktree to another branch, or runs `git worktree add`;
  - subagents use `isolation: worktree`;
  - the scratch branch is pushed as `<type>/<name>`, as today.
- **Sessions:** one deliverable each. Two levels below Alex: the director and its workers, with a manager only past four workers at once. Every worker's state lives in its issue and PR.
- **Reviews and evidence:** at a SHA, as today. Evidence names its SHA. Combined testing comes from each PR's checks on top of `main`, plus `main`'s nightly.
- **Briefs** live in `docs/briefs/` in each parent's own folder, its worktree's root or the main checkout it runs in, in whatever repo; `docs/briefs/` is in Alex's global git ignore (`~/.config/git/ignore`), so git ignores it everywhere (Alex, 2026-12-17: "why not have all sessions just use docs/briefs for whatever repo they're in?", then "I like it"; first "simpler for now", for forge's `docs/briefs/`). The child reads its brief by full path; only writing is limited to one's own folder. Local and unversioned, like `~/.claude/briefs` before; a brief lasts as long as its parent's folder, and the tracking issue keeps the summary. The options weighed:
  - **the tracking issue:** versioned, linked, readable anywhere, but public, so nothing private may go in a brief;
  - **a private `forge-briefs` repo:** versioned and private; one more repo, and no rulesets or auto-merge on the free plan.
## Ready means ready
Alex's condition (2026-12-17). Each ready app PR now costs one macOS run, so "ready" is the last step, never a way to see whether it passes.
- **Review happens while it's a draft.** The reviewer's `Approved at <sha>` comes first; only then does the author run `gh pr ready N`, then `gh pr merge N --auto --squash --match-head-commit <that sha>`. *Why:* CI then tests exactly what was reviewed, and a review never sends a ready PR back for another run.
- **Local checks at the exact head SHA, before ready:** the build; the tests the change touches (the `Unit` plan, plus only the snapshot suites it touches, through `GALLERY_SNAPSHOT_ONLY` or `-only-testing`); `scripts/check.sh`; the docs check. The PR body names that SHA, what ran and what's not done, and the Linux jobs that run on drafts are green. *Why:* a macOS run should confirm, not discover.
- **Up to date before ready:** merge `origin/main` into the branch just before the final local run, with the sandbox off if `guard-bash` says the merge crosses kit files. *Why:* CI then tests what will land. *What's left:* without a merge queue, two PRs can each pass and still break together. `main`'s nightly run catches that, and fixing a red `main` comes before new work. The merge queue (option 4) is the real fix, and this is the argument for the organization move.
- **After ready, no pushes except to fix CI.** A real change goes back to draft (`gh pr ready N --undo`), gets a new review at the new SHA, and is marked ready again. *Why:* every push to a ready PR starts another macOS run.
- **An infrastructure failure gets a re-run** (`gh run rerun <id> --failed`), never a push. *Why:* a push costs a full run and voids the review.
- **Measure it:** wasted macOS runs per wave, meaning ready runs that failed for code reasons. The director reports the count at each checkpoint, and above about 1 in 5 the rules tighten. *Why:* it shows whether "ready" means ready.
- **Proposed kit item, for Alex:** `scripts/ready-check.sh`, which runs the local checks and writes the SHA and results into the PR body, so "ready" carries its own evidence. Not built.

## Consequences
- **Rules and skills change** through one kit release, for Alex to approve:
  - `worktrees-branches-prs.md` loses its integration, umbrella and stacking sections and its `main` → umbrella merge exception, and its pull-request section takes "Ready means ready";
  - `coordinating-sessions.md` takes the two-level limit;
  - `start-child`: base always `origin/main`; its templates' finish steps follow "Ready means ready"; the brief goes in `docs/briefs/` in the parent's own folder, ignored by git;
  - `child-handback`: no integration state, no work after a merge;
  - [`guides/github.md`](../guides/github.md) and [`guides/claude-config.md`](../guides/claude-config.md) drop the merge-commit exception and the shared-branch entries.
- **CI:** more macOS runs per wave until option 4, kept down by "Ready means ready" and counted at each checkpoint. Snapshot matrices stay nightly on `main` (the `Unit` plan on PRs is the existing lever), and the 2-build limit is unchanged.
- **D-66** gets simpler: one live branch per repo. D-02 and D-64 are unchanged.
- **Revisit:** after the first wave on `main` (count layers, macOS runs and incidents), or when GitHub offers merge queues to personal accounts.
- **The switch-over:** [`plans/code-state-switch-over.md`](../plans/code-state-switch-over.md).

Raised in [h3ckman/forge#226](https://github.com/h3ckman/forge/issues/226).
