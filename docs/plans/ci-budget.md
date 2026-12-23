# Plan: a CI-minutes budget for every Forge repo ([h3ckman/forge#377](https://github.com/h3ckman/forge/issues/377))

**Status:** proposed, waiting for Alex's approval (started 2026-12-23) · **Updated:** 2026-12-23

**Goal:** every Forge repo's Actions minutes are measured the same way each week, each repo has a weekly budget and a warning threshold for Mac and Linux apart, and the cuts below bring CI down without weakening any check. It answers the two questions the Kit 1.6 plan ([`kit-1-6-0.md`](kit-1-6-0.md), *Two design questions*) left open: the pull request `edited` event, and where the thresholds live.

Part of Kit 1.6 ([h3ckman/forge#378](https://github.com/h3ckman/forge/issues/378)), with the CI-noise items of [h3ckman/forge#364](https://github.com/h3ckman/forge/issues/364). The managed Mac runner, its price and spend cap are out of scope: they're the draft decision on the Mac runner (D-72, [h3ckman/forge#376](https://github.com/h3ckman/forge/issues/376)).

## What needs Alex
<!-- DECISIONS -->

## Steps, in order
| # | Step | Issue | State |
|---|---|---|---|
| 1 | This plan: minutes measured, consumers ranked, cuts, budgets and thresholds proposed, the `edited` question answered | [forge#377](https://github.com/h3ckman/forge/issues/377) | done, waiting for Alex |
| 2 | The thresholds file, its schema and the weekly minutes report (Engineer · CI watch) | [forge#377](https://github.com/h3ckman/forge/issues/377) | not started |
| 3 | forge's `ci.yml` and its `edited` answer (Engineer · forge CI) | [forge#364](https://github.com/h3ckman/forge/issues/364) | not started, after Alex picks |
| 4 | Each other repo's cuts and its `edited` answer (Engineer · CI per repo, `chore/ci-1.6`) | [forge#364](https://github.com/h3ckman/forge/issues/364), [forge#209](https://github.com/h3ckman/forge/issues/209) | not started |
| 5 | A week of minutes before and after each repo's cuts, from the weekly report | [forge#377](https://github.com/h3ckman/forge/issues/377) | not started |

## How it was measured
**Job wall time, not billable minutes.** These repos are public, and GitHub's run-usage ("timing") endpoint reports nothing useful for them: for a forge-ios Apple run with Mac jobs ([run 51408194550](https://github.com/h3ckman/forge-ios/actions/runs/51408194550)) it returned `"billable": {"UBUNTU": {"total_ms": 0, …}}` and no Mac entry at all. GitHub's docs say "Billable minutes only apply to workflows in private repositories" and that the endpoint "is in the process of closing down" ([GitHub Docs, *Get workflow run usage*](https://docs.github.com/en/rest/actions/workflow-runs#get-workflow-run-usage)). So every number here is job wall time: each job's `completed_at − started_at`, from its jobs list, summed. Queue time before a job starts isn't counted. A paid runner bills each job rounded up to the minute, so wall time is a slight under-count of what a managed runner would bill; the column "jobs" lets you add that rounding back (at most one minute per job).

**Mac or Linux** comes from each job's runner labels: `macos-*` or `xcode-*` is Mac, everything else (`ubuntu-latest`, `ubuntu-24.04`, `ubuntu-slim`) is Linux.

**The window** is the 30 days to 2026-12-23 (runs created on or after 2026-11-23), measured on 2026-12-23. But the oldest run left in any repo is from 2026-12-10, and a clean-up on 2026-12-23 deleted 3,091 runs across the six repos ([h3ckman/forge#364](https://github.com/h3ckman/forge/issues/364)); deleted runs can't be measured. So the measured totals cover about 13 days, and they're a floor: the deleted runs were mostly skipped or cancelled noise, but they include the hourly Orca watch's runs, which this plan estimates from the ones left (*Gaps*).

**Two layouts.** Each repo moved to D-70's four workflow files between 2026-12-20 and 2026-12-21 (forge's `ci.yml` first ran 2026-12-20, forge-ios's `ci.yml` and `apple.yml` 2026-12-21, SlicerKit's, sampo-3d's and forge-android's `ci.yml` on 2026-12-21). Most of the 13 days ran the old files (`app.yml`, `portable.yml`, `docs-check.yml`, `core.yml`, `gpu.yml` and the rest), which no longer exist. So the tables below split each repo's minutes into the old files and the current ones, and the budgets are built from the current files' cost per run times how often each runs, not from the old totals.

**The calls,** for the weekly run to repeat:

```bash
gh api "repos/h3ckman/<repo>/actions/runs?per_page=100&page=<n>&created=>=2026-11-23"
gh api "repos/h3ckman/<repo>/actions/runs/<run id>/jobs?filter=all&per_page=100"
gh api "repos/h3ckman/OrcaCore/actions/workflows?per_page=100"
```

The first is paged until a page holds fewer than 100 runs: 20 calls for 1,709 runs across the six repos. The second is one call per completed, non-skipped run (`filter=all` includes every attempt's jobs): <!-- JOBCALLS --> calls. In all, about <!-- TOTALCALLS --> calls, paced at no more than about 1,200 an hour, under the 1,500 the brief allows; a throwaway script (`scripts/ci_minutes.py`, deleted before the commit) made the calls and cached each answer, so nothing was fetched twice.

## Minutes, per repo
<!-- MINUTES -->

## The biggest consumers, ranked
<!-- RANKED -->

## Cuts
<!-- CUTS -->

## Weekly budgets and warning thresholds
<!-- BUDGETS -->

## Question 1: the pull request `edited` event
**The problem.** Every repo's `ci.yml` runs on `pull_request` types `opened, edited, synchronize, reopened` (forge-ios adds `ready_for_review`), so a title or body edit re-runs all of CI on a commit that already has results, and cancels the run in progress. Only the release-note check reads the title and body. The plain fix, skipping the other jobs on `edited`, weakens a check: GitHub's newest run of a workflow on a commit replaces the older one's check runs, and "a skipped job will report its status as 'Success'" and "will not prevent a pull request from merging, even if it is a required check" ([GitHub Docs, *Using conditions to control job execution*](https://docs.github.com/en/actions/how-tos/write-workflows/choose-when-workflows-run/control-jobs-with-conditions)). forge's `ci.yml` header says the same, and is why every job runs on an edit today.

**What an edit costs.** <!-- EDITCOST -->

**A second thing `edited` does.** GitHub also sends `edited` when a pull request's base branch changes (`github.event.changes.base`), and that one matters: the merge commit CI tests is against the new base. Our own rules retarget stacked pull requests when their base merges (`.claude/rules/worktrees-branches-prs.md`, *Stacking*). Whatever we pick has to keep testing against the new base.

| Option | What changes | Keeps a failed result showing? | Saves | Costs |
|---|---|---|---|---|
| **A. The release-note check in a fifth workflow file, `pr-text.yml`** (recommended) | Each repo gets `pr-text.yml` on `pull_request` types `opened, edited, synchronize, reopened`, holding only the release-note job (job id `release-note`, calling forge's reusable `release-note.yml`, so the required check stays "release-note / check"). `ci.yml` drops `edited` and its release-note job. On a base change, `pr-text.yml` fails the check with "The base branch changed: push or update the branch so CI tests against it", which blocks the merge until a push re-runs CI | Yes: an edit no longer starts `ci.yml` at all, so its last results (pass or fail) stay on the commit. The release-note check still runs on every edit. A base change can't slip through: the failed check blocks until CI runs again | every edit's `ci.yml` run, less one small job | An amendment to the decision on Mac CI (D-70): five files per repo, the fifth only for checks that read a pull request's text. Five small callers, one per repo. A retarget needs a push or "Update branch" where today it re-runs CI by itself |
| B. Keep every job on `edited`; cut minutes elsewhere | Nothing in `ci.yml`; the cuts below carry the saving | Yes, as today | nothing from edits | Edit runs stay; each one also cancels a run in progress, so CI often runs twice on one commit |
| C. Replay on edit | `ci.yml` keeps `edited`; on an edit that isn't a base change, each job skips its work and repeats its own last result on the same commit, read from the checks API | Yes: the job runs and passes or fails as it did | most of each edit run; a runner still starts for every job | Logic in every job of five repos and in forge's reusable `docs-check.yml`; `checks: read` for each; harder to read and to keep right than A |

**Recommendation: A.** It's the only option that removes edit runs outright without hiding a result, it changes no required check name (so no ruleset change, as D-70 requires), and its one cost is a fifth file per repo. That bullet of D-70 is Alex's: the amendment text would read "At most five workflow files per repo: `ci.yml`, `apple.yml`, `release.yml`, `weekly.yml`, and `pr-text.yml` for the checks that read a pull request's title and body, which alone run on `edited`." If Alex prefers not to amend D-70, B costs nothing to build and the other cuts below still land. No repo's `ci.yml` changes until Alex picks.

forge is the one special case: its `release-note.yml` is already the reusable workflow every repo calls, so forge's caller is `pr-text.yml` too (the reusable files forge publishes don't count toward its four, D-70).

## Question 2: where the thresholds live
**Confirmed, with the paths named:** one kit data file, read by the weekly run, so a threshold changes in one line of a kit release rather than in five callers.

| What | Path |
|---|---|
| The schema (JSON Schema draft 2020-12, contract first) | `spec/ci-budget.schema.json` |
| A valid example, checked by the existing `spec` job in forge's `ci.yml` (`tools/spec/check.py` reads `spec/examples/<name>.json` with no new code) | `spec/examples/ci-budget.json` |
| The live thresholds the weekly run reads, at the kit release its caller names (`tools-ref`) | `tools/claude/weekly/ci-budget.json` |

The fields, format 1:

| Field | Type | Meaning |
|---|---|---|
| `format` | integer, `1` | The file's version; a reader accepts older formats, and a change that isn't additive is format 2 |
| `source` | string | Where the numbers come from: `docs/plans/ci-budget.md` |
| `repos` | array | One entry per repo |
| `repos[].repo` | string, `h3ckman/<name>` | The repo |
| `repos[].reported_by` | string, `h3ckman/<name>` | The repo whose weekly run reports it: itself, or `h3ckman/forge` for OrcaCore |
| `repos[].mac`, `repos[].linux` | object | Per runner family: `budget_minutes` (integer, what a normal week should use) and `warn_minutes` (integer, at least the budget: the weekly report warns past it) |

The weekly run's scripts are standard-library Python, so the reader checks the fields it needs itself and fails loudly naming a missing or wrong one. `tools/spec/check.py`, which already has `jsonschema`, validates the live file as well as the example (one line naming it), so the file and its schema can't drift. Engineer · CI watch owns the three files and that line.

## The weekly minutes report
A new job, `minutes`, in the kit's reusable `weekly-run.yml`, beside `dependencies`, `branches`, `issues` and `links` ([`weekly-run.md`](../guides/weekly-run.md)).

- **What it measures:** the seven days to the run, from the same two list calls as this plan (*How it was measured*): the repo's runs created in the window, then each completed run's jobs. Per job, `completed_at − started_at`, counted Mac when its runner labels name `macos` or `xcode`, Linux otherwise; summed per workflow file and per runner family. Skipped runs need no jobs call.
- **What it says:** one line per runner family, "Mac: 212 min this week (budget 300, warning past 400)", then the three biggest workflows, then the week before for comparison. Past the warning threshold, the line starts **Warning** and names the workflow that grew most. It never fails the run: minutes are a finding to read at the plan pass, not a broken build. A missing entry in `ci-budget.json` is a **Not checked** line.
- **Where it runs:** in each repo's own weekly run, with that repo's token. forge's weekly run also reports OrcaCore, which has no weekly run (`weekly-run.md`, its first line); OrcaCore is public, so reading its runs needs no permission forge's token lacks.
- **Pacing:** the run's token has its own limit, 1,000 requests an hour per repository ([GitHub Docs, *Rate limits for the REST API*](https://docs.github.com/en/rest/using-the-rest-api/rate-limits-for-the-rest-api)), apart from the 5,000 an hour every session shares, so the weekly run never spends Alex's. A week is at most <!-- WEEKCALLS --> calls per repo at today's rate; the job stops at 600 calls, reports what it counted, and says "Not checked: stopped at the call limit" for the rest. It sleeps 0.2 s between calls.
- **Permissions:** `actions: read` for the job, which every caller then grants in its `weekly.yml` (a called workflow gets no more than its caller gives, `weekly-run.md`). That's a caller change in each repo, made by its CI engineer with the cuts.
- **The calls, to repeat by hand** (the same as this plan's):

  ```bash
  gh api "repos/h3ckman/sampo-3d/actions/runs?per_page=100&page=1&created=>=2026-12-16"
  gh api "repos/h3ckman/sampo-3d/actions/runs/<run id>/jobs?filter=all&per_page=100"
  ```

## OrcaCore's upstream workflow files
OrcaCore's default branch, `core/v2.5.4`, holds Forge's `core.yml` beside 28 of upstream OrcaSlicer's workflow files. Asked on 2026-12-23 (`gh api "repos/h3ckman/OrcaCore/actions/workflows?per_page=100"`), every one of the 28 is `disabled_manually`; only `core.yml` and GitHub's own Dependabot graph update are active. So upstream's files cost nothing now, and turning them off isn't a cut: it's done.

Two of them did run in the window before they were turned off: `pr-label-bot.yml` (13 runs on issue comments, one startup failure on `pull_request_target`) and `pr-merge-bot.yml` (5 skipped runs), all between 2026-12-12 and 2026-12-21. <!-- ORCABOTS -->

One thing for Alex, not a cut: a disabled workflow comes back on if someone enables it in the Actions tab, and a rebase onto a new upstream tag can add new upstream files, which start enabled. The weekly minutes report (above) would show either within a week, since forge reports OrcaCore's runs by workflow.

## Gaps
- **Deleted runs.** The clean-up of 2026-12-23 deleted 3,091 runs before this plan measured, and no run older than 2026-12-10 is left in any repo. Its report (`ci-cleanup-report-2026-12-23.md`, named in [h3ckman/forge#364](https://github.com/h3ckman/forge/issues/364)) wasn't in either shared notes folder, so what the deleted runs cost isn't known. The first-estimate numbers in [h3ckman/forge#377](https://github.com/h3ckman/forge/issues/377) (forge-ios's Mac about 2,800 minutes, SlicerKit up to about 2,000) were run wall times before the clean-up, an upper bound that also counted queue time; they can't be checked now.
- **The current layout is two to three days old.** Each repo's four files have run since 2026-12-20 or 2026-12-21, and no Monday has passed with them except 2026-12-21's dispatches. The weekly Mac runs in the budgets are each repo's one dispatched or scheduled run so far, not an average. The first two weekly reports will show whether the budgets hold.
- **Edit runs are inferred.** A run's payload doesn't say which pull request action started it, so an "edit run" here is a `ci.yml` pull-request run on a head commit that already had one: edits, plus reopens and (forge-ios) ready-for-review. Reopens are rare; ready-for-review isn't, in forge-ios.
- **Jobs that never got a runner** are left out: a job cancelled with no runner name (after 15 minutes waiting, in OrcaCore's Monday runs) used no runner time, though it held the run up.
- **Wall time, not billing.** No figure here is what GitHub would bill; see *How it was measured*.
- **Re-runs.** A re-run of failed jobs lists the earlier attempts' passed jobs again; they're counted once.

## How we'll know it's done
- Alex has approved this plan, the budgets and thresholds, and picked an answer to question 1, on this plan's pull request.
- The weekly report in each of forge, forge-ios, SlicerKit, sampo-3d and forge-android shows that repo's minutes for the week, Mac and Linux apart, and forge's report shows OrcaCore's too; a week over its threshold shows a warning line.
- Each repo's cuts have merged, and its report shows a week of minutes before and after them.
- No check that ran before a cut runs less after it, except where this plan says why the result still shows (question 1).
