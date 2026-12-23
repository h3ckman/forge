# Plan: a CI-minutes budget for every Forge repo ([h3ckman/forge#377](https://github.com/h3ckman/forge/issues/377))

**Status:** proposed, waiting for Alex's approval (started 2026-12-23) · **Updated:** 2026-12-23

**Goal:** every Forge repo's Actions minutes are measured the same way each week, each repo has a weekly budget and a warning threshold for Mac and Linux apart, and the cuts below bring CI down without weakening any check. It answers the two questions the Kit 1.6 plan ([`kit-1-6-0.md`](kit-1-6-0.md), *Two design questions*) left open: the pull request `edited` event, and where the thresholds live.

Part of Kit 1.6 ([h3ckman/forge#378](https://github.com/h3ckman/forge/issues/378)), with the CI-noise items of [h3ckman/forge#364](https://github.com/h3ckman/forge/issues/364). The managed Mac runner, its price and spend cap are out of scope: they're the decision on the managed Mac runner (D-72), which Alex parked on 2026-12-23 ([h3ckman/forge#398](https://github.com/h3ckman/forge/pull/398); [h3ckman/forge#376](https://github.com/h3ckman/forge/issues/376)), so every Mac job stays on GitHub's free runner.

## What needs Alex
1. **Approve this plan, its budgets and its thresholds.** Recommendation: approve; the numbers are first numbers, reviewed after four weekly reports. If you don't answer: no workflow changes, and the thresholds file and weekly minutes report wait.
2. **Question 1, the `edited` event: which option?** A: a fifth workflow file per repo, `pr-text.yml`, holding only the release-note check, which alone runs on edits (amends the decision on Mac CI, D-70; saves about 1,000 Linux minutes a week). B: keep every job on edits (no cost to build, saves nothing). C: each job repeats its last result on an edit (no D-70 change; logic in every job). Recommendation: A. If you don't answer: B, since nothing changes.
3. **forge-ios's Mac tests on every push (you chose this on 2026-12-23).** Two things follow: the amendment to the decision on Mac CI (D-70) that lets forge-ios run Mac jobs on pull-request pushes, and where those runs go. The decision on the managed Mac runner (D-72) is parked ("I'm not ready to pay for a dedicated managed runner", Alex, 2026-12-23, [h3ckman/forge#398](https://github.com/h3ckman/forge/pull/398)), so they run on GitHub's free `xcode-27` runner. Recommendation: approve the amendment. What every push would have cost on the managed runner: the runner plan's trial measured Blacksmith **2.3× faster** (a test job of 52.9 minutes on GitHub's runner took 23.0; [`mac-runner.md`](https://github.com/h3ckman/forge/blob/main/docs/plans/mac-runner.md), section 4), so 2,250 GitHub minutes a week is about 2,250 ÷ 2.3 ≈ 980 managed minutes, about $78 a week at $0.08; a month (× 4.33) is about 4,240 minutes, less the 150 free, about $327, over the $200 limit. If you don't answer: forge-ios's workflows stay as they are.
4. **SlicerKit's Orca core watch: daily or hourly?** Hourly costs about 15 minutes and 168 runs a week and gets a new core's pull request within the hour; daily, within a day. Recommendation: daily. If you don't answer: it stays hourly.
5. **OrcaCore builds on `macos-26`, not `xcode-27`.** The decision on Mac CI (D-70) says CI uses GitHub's `xcode-27` image everywhere, named in each workflow; OrcaCore's `core.yml` names `macos-26`, and that runner is where its Monday runs got no machine. Recommendation: an OrcaCore session checks whether the core builds on `xcode-27` and moves it, or records why not. If you don't answer: it stays on `macos-26`.

## Steps, in order
| # | Step | Issue | State |
|---|---|---|---|
| 1 | This plan: minutes measured, consumers ranked, cuts, budgets and thresholds proposed, the `edited` question answered | [forge#377](https://github.com/h3ckman/forge/issues/377) | done, waiting for Alex |
| 2 | The thresholds file, its schema and the weekly minutes report (Engineer · CI watch) | [forge#377](https://github.com/h3ckman/forge/issues/377) | not started |
| 3 | forge's `ci.yml` and its `edited` answer (Engineer · forge CI) | [forge#364](https://github.com/h3ckman/forge/issues/364) | not started, after Alex picks |
| 4 | Each other repo's cuts and its `edited` answer (Engineer · CI per repo, `chore/ci-1.6`) | [forge#364](https://github.com/h3ckman/forge/issues/364), [forge#209](https://github.com/h3ckman/forge/issues/209) | not started |
| 5 | A week of minutes before and after each repo's cuts, from the weekly report | [forge#377](https://github.com/h3ckman/forge/issues/377) | not started |

## How it was measured
**Job wall time, not billable minutes.** These repos are public, and GitHub's run-usage ("timing") endpoint reports nothing useful for them: for a forge-ios Apple run with Mac jobs ([run 51408194550](https://github.com/h3ckman/forge-ios/actions/runs/51408194550)) it returned `"billable": {"UBUNTU": {"total_ms": 0, …}}` and no Mac entry at all. GitHub's docs say "Billable minutes only apply to workflows in private repositories" and that the endpoint "is in the process of closing down" ([GitHub Docs, *Get workflow run usage*](https://docs.github.com/en/rest/actions/workflow-runs#get-workflow-run-usage)). So every number here is job wall time: each job's `completed_at − started_at`, from its jobs list, summed. Queue time before a job starts isn't counted. A paid runner bills each job rounded up to the minute, so wall time is a slight under-count of what a managed runner would bill; the per-job table's Jobs column lets you add that rounding back (at most one minute per job).

**Mac or Linux** comes from each job's runner labels: `macos-*` or `xcode-*` is Mac, everything else (`ubuntu-latest`, `ubuntu-24.04`, `ubuntu-slim`) is Linux.

**The window** is the 30 days to 2026-12-23 (runs created on or after 2026-11-23), measured on 2026-12-23. But the oldest run left in any repo is from 2026-12-10, and a clean-up on 2026-12-23 deleted 3,091 runs across the six repos ([h3ckman/forge#364](https://github.com/h3ckman/forge/issues/364)); deleted runs can't be measured. So the measured totals cover about 13 days, and they're a floor: the deleted runs were mostly skipped or cancelled noise, but they include the hourly Orca watch's runs, whose cost cut 5 estimates from the 10 left.

**Two layouts.** Each repo moved to the four workflow files of the decision on Mac CI (D-70) between 2026-12-20 and 2026-12-21 (forge's `ci.yml` first ran 2026-12-20, forge-ios's `ci.yml` and `apple.yml` 2026-12-21, SlicerKit's, sampo-3d's and forge-android's `ci.yml` on 2026-12-21). Most of the 13 days ran the old files (`app.yml`, `portable.yml`, `docs-check.yml`, SlicerKit's `core.yml` and `gpu.yml`, and the rest), which no longer exist. So the tables below split each repo's minutes into the old files and the current ones, and the budgets are built from the current files' cost per run times how often each runs, not from the old totals.

**The calls,** for the weekly run to repeat:

```bash
gh api "repos/h3ckman/<repo>/actions/runs?per_page=100&page=<n>&created=>=2026-11-23"
gh api "repos/h3ckman/<repo>/actions/runs/<run id>/jobs?filter=all&per_page=100"
gh api "repos/h3ckman/OrcaCore/actions/workflows?per_page=100"
```

The first is paged until a page holds fewer than 100 runs: 20 calls for 1,709 runs across the six repos. The second is one call per completed, non-skipped run (`filter=all` includes every attempt's jobs): 1,653 calls. In all, about 1,700 calls, paced so that no hour held more than about 1,420 of them, under the 1,500 the brief allows; a throwaway script (`scripts/ci_minutes.py`, deleted before the commit) made the calls and cached each answer, so nothing was fetched twice.

## Minutes, per repo
Job wall time in minutes, every run left from 2026-12-10 to 2026-12-23 (about 13 days):

| Repo | Mac | Linux | Runs |
|---|---|---|---|
| forge-ios | 2,237 | 1,081 | 492 |
| sampo-3d | 1,338 | 957 | 233 |
| SlicerKit | 1,020 | 294 | 399 |
| OrcaCore | 970 | 2 | 31 |
| forge | 0 | 300 | 517 |
| forge-android | 0 | 5 | 37 |
| **All six** | **5,565** | **2,639** | **1,709** |

**Per workflow file** (old files no longer exist; the current four are each repo's `ci.yml`, `apple.yml`, `release.yml`, `weekly.yml`, plus forge's `kit-release.yml` and OrcaCore's `core.yml`):

| Repo | Workflow | Runs | Mac | Linux |
|---|---|---|---|---|
| forge-ios | `app.yml` (old) | 70 | 1,369 | 5 |
| forge-ios | `ci.yml` | 64 | 0 | 674 |
| forge-ios | `apple.yml` | 27 | 440 | 5 |
| forge-ios | `portable.yml` (old) | 51 | 0 | 346 |
| forge-ios | `app-size.yml` (old) | 69 | 324 | 0 |
| forge-ios | `weekly.yml` | 1 | 63 | 1 |
| forge-ios | `update-slicerkit.yml` (old) | 31 | 41 | 4 |
| forge-ios | `docs-check.yml` (old) | 159 | 0 | 39 |
| sampo-3d | `swift.yml` (old) | 23 | 732 | 21 |
| sampo-3d | `rust.yml` (old) | 25 | 409 | 244 |
| sampo-3d | `ci.yml` | 73 | 0 | 610 |
| sampo-3d | `weekly.yml` | 1 | 96 | 25 |
| sampo-3d | `release.yml` | 9 | 72 | 4 |
| sampo-3d | `rust-formats.yml`, `rust-render.yml` (old) | 6 | 30 | 40 |
| SlicerKit | `orca-engine-build.yml` (old) | 12 | 402 | 0 |
| SlicerKit | `gpu.yml` (old) | 17 | 127 | 30 |
| SlicerKit | `docs.yml` (old) | 50 | 93 | 8 |
| SlicerKit | `core.yml` (old) | 35 | 89 | 38 |
| SlicerKit | `release.yml` | 10 | 86 | 10 |
| SlicerKit | `orca-golden.yml` (old) | 13 | 82 | 21 |
| SlicerKit | `ci.yml` | 26 | 0 | 81 |
| SlicerKit | `native-engine.yml` (old) | 18 | 36 | 48 |
| SlicerKit | `apple.yml` | 5 | 42 | 6 |
| SlicerKit | `weekly.yml` | 10 | 31 | 12 |
| SlicerKit | `scoreboard.yml`, `orca-release-watch.yml` (old) | 102 | 32 | 27 |
| OrcaCore | `core.yml` | 11 | 970 | 1 |
| forge | `ci.yml` | 164 | 0 | 172 |
| forge | `kit-release.yml` | 24 | 0 | 66 |
| forge | `docs-check.yml` (old caller) | 254 | 0 | 29 |
| forge | `weekly.yml` | 22 | 0 | 20 |
| forge-android | all files | 37 | 0 | 5 |

Workflows under 10 minutes in a repo (release-note, docs checks, Dependabot, metrics, OrcaCore's two upstream bots) are left out of the table but in the totals.

**Per job, the current files only**, with each repo's days on them (forge 3.0, forge-ios 2.7, SlicerKit 2.0, sampo-3d 2.0, forge-android 2.7; OrcaCore's `core.yml` all 13) and what a week at that rate would be:

| Repo | Workflow · job | Runner | Jobs | Minutes | Median | A week at this rate | Started by |
|---|---|---|---|---|---|---|---|
| forge-ios | `apple.yml` · Build and test | Mac | 13 | 440 | 36.1 | 1,128 | 10 pull request (ready), 3 dispatch |
| sampo-3d | `ci.yml` · Rust tests, header and snapshots | Linux | 59 | 280 | 5.3 | 969 | 43 pull request, 16 push |
| forge-ios | `ci.yml` · App / required (the gate) | Linux | 53 | 356 | 0.1, but 12 jobs of 15–50 | 912 | pull request |
| sampo-3d | `ci.yml` · Fuzz the G-code layer's bounds | Linux | 57 | 202 | 4.0 | 702 | 41 pull request, 16 push |
| forge-ios | `ci.yml` · Linux (portable packages) | Linux | 177 | 222 | 1.3 | 570 | 145 pull request, 32 push |
| OrcaCore | `core.yml` · Build (one per platform slice) | Mac | 18 | 970 | 59.0 | 514 | tag pushes, 1 dispatch |
| sampo-3d | `ci.yml` · Portable crates for WASM | Linux | 57 | 68 | 1.2 | 235 | pull request, push |
| sampo-3d | `release.yml` · Build the XCFramework | Mac | 5 | 48 | 10.2 | 167 | dispatch |
| forge-ios | `weekly.yml` · Apple | Mac | 2 | 63 | 31.5 | 162 | dispatch |
| SlicerKit | `release.yml` · Apple | Mac | 6 | 41 | 3.7 | 141 | dispatch |
| sampo-3d | `ci.yml` · Swift | Linux | 45 | 39 | 0.9 | 134 | pull request, push |
| forge | `ci.yml` · kit tests | Linux | 46 | 53 | 1.2 | 124 | pull request, push |
| forge | `kit-release.yml` · Check the release | Linux | 27 | 46 | 1.8 | 107 | dispatch |
| sampo-3d | `weekly.yml` · Apple | Mac | 1 | 29 | 29.2 | 101 | dispatch |
| SlicerKit | `ci.yml` · Native engine, tests and coverage | Linux | 14 | 28 | 2.3 | 98 | pull request, push |

"A week at this rate" overstates once-a-week jobs: a weekly run or a release dispatched once in two days counts three times. The budgets below count those once a week.

**At the current rate, a week:** forge-ios 1,289 Mac and 1,745 Linux; sampo-3d 579 Mac and 2,216 Linux; SlicerKit 555 Mac and 378 Linux; OrcaCore 514 Mac; forge 600 Linux; forge-android 3 Linux.

## The biggest consumers, ranked
By minutes a week at the current files' rate, Mac first (Mac runners are the scarce ones):

| # | What | Repo | Runner | A week | What starts it |
|---|---|---|---|---|---|
| 1 | The app's Mac tests (`apple.yml` · Build and test) | forge-ios | Mac | about 1,130 | a pull request into `main` opened ready or marked ready; dispatches to clear the gate |
| 2 | The core's three platform builds (`core.yml` · Build) | OrcaCore | Mac | about 510 | each `core-v*` tag push (a release), the Monday cache run, dispatch |
| 3 | The weekly and release Mac runs | forge-ios, sampo-3d, SlicerKit | Mac | about 50–60 each, once a week | schedule (Mondays), release dispatch |
| 4 | Rust tests, header and snapshots | sampo-3d | Linux | about 970 | every pull-request push, edit and `main` push touching Rust paths |
| 5 | The gate "App / required" waiting for the Mac | forge-ios | Linux | about 910 | pull request opened, ready for review, and edits |
| 6 | Fuzz the G-code layer's bounds (two minutes, plus a fresh build) | sampo-3d | Linux | about 700 | as row 4 |
| 7 | Edits re-running all of `ci.yml` | every repo | Linux | about 1,000 together, mostly sampo-3d's (below) | a pull request's title or body edit |
| 8 | The portable packages on Linux | forge-ios | Linux | about 570 | every pull-request push and edit, `main` push |

forge's own CI is about 600 Linux minutes a week, spread over many jobs of a minute or less (kit tests, tests, spec, docs, gitleaks); none is worth a cut. forge-android uses almost nothing.

## Cuts
Ranked by expected saving a week. Each stays within the files the decision on Mac CI (D-70) allows (a repo's `ci.yml`, `apple.yml`, `release.yml`, `weekly.yml`; OrcaCore's `core.yml`), except cut 2's fifth file, which is question 1. Savings are estimates from the rates above; the weekly report's week before and after each cut is the measurement ([forge#377](https://github.com/h3ckman/forge/issues/377)'s last box).

| # | Cut | Repo · file | Saves a week | Why it weakens no check | Owner |
|---|---|---|---|---|---|
| 1 | **The gate goes: the Mac tests run on every push, as the required check, and stop themselves** (next section) | forge-ios · `ci.yml`, `apple.yml` | about 910 Linux; **adds** about 1,120 Mac (pull-request runs about 2,250 a week, from about 1,130) | The Mac tests become the required check themselves, on every head commit, every suite still run on a passing push; a fork gets a real result on GitHub's runner | Engineer · forge-ios CI (Manager · Forge), after Alex's D-70 amendment and the two checks below |
| 2 | **Edits stop re-running CI:** the release-note check alone runs on `edited`, from `pr-text.yml` (question 1, option A) | every repo · `ci.yml`, new `pr-text.yml` | about 1,000 Linux (sampo-3d about 575, forge-ios about 340, SlicerKit 52, forge 47) | An edit doesn't start `ci.yml`, so its last results, failed or passed, stay on the commit; a base change fails the release-note check until a push re-runs CI | each repo's CI engineer, after Alex picks |
| 3 | **Cache Rust builds in sampo-3d's CI.** No job in sampo-3d's `ci.yml` caches Cargo's registry or `target/`; each Rust run compiles from scratch (in [run 51429252692](https://github.com/h3ckman/sampo-3d/actions/runs/51429252692): lint 49 s and the headers 35 s, mostly compiling; tests 4.8 min; the fuzz step 3.9 min, of which 2 is fuzzing). Restore and save `~/.cargo/registry` and the Rust workspace's `target/` (the fuzz crate's too) with `actions/cache`, already pinned in the family (`core.yml`, forge-ios `apple.yml`), keyed on the toolchain, `Cargo.lock` and the job | sampo-3d · `ci.yml` | about 635 Linux, an estimate (a third of the Rust, fuzz and WASM jobs' 1,906) | The same tests, lints, header checks and two minutes of fuzzing run on the same code; a cache holds build output only, keyed so a changed lock file or toolchain builds fresh. The weekly fuzz (every reader) is untouched | Engineer · CI sampo-3d |
| 4 | **OrcaCore's Monday cache run gets a runner.** Its scheduled runs on 2026-12-15 ([run 49439140539](https://github.com/h3ckman/OrcaCore/actions/runs/49439140539)) and 2026-12-21 ([run 50830072464](https://github.com/h3ckman/OrcaCore/actions/runs/50830072464)) failed because no `macos-26` runner picked up any of the three jobs within 15 minutes (each job has no runner name), not because a build broke. When the cache isn't refreshed, the next tag builds the dependencies from scratch: on 2026-12-12 a cold run's slices took 73, 75 and 88 minutes ([run 48948211409](https://github.com/h3ckman/OrcaCore/actions/runs/48948211409)) and a warm one's 32, 38 and 19 ([run 48956509591](https://github.com/h3ckman/OrcaCore/actions/runs/48956509591)). Fix: move the schedule off a busy hour, or add a Linux job with `actions: write` that re-runs the stuck jobs once (a job that never got a runner can't re-run itself); and see *What needs Alex* on `macos-26` | OrcaCore · `core.yml` | about 150 Mac per release that follows a missed Monday | The same build and licence checks run on every tag; only the cache's freshness changes | an OrcaCore session (Engineer · CI OrcaCore) |
| 5 | **SlicerKit's Orca core watch: daily instead of hourly** ([forge#364](https://github.com/h3ckman/forge/issues/364) item 4). Each hourly run is one job of about 6 seconds ("Newer Orca core?") | SlicerKit · `weekly.yml` line 35 | about 15 Linux minutes and 168 runs a week | The same check runs at 09:17 UTC daily (already scheduled) and on dispatch; a new core waits up to a day instead of an hour for its pull request | Engineer · CI SlicerKit, on Alex's word |
| 6 | **forge-ios's skipped draft runs** ([forge#364](https://github.com/h3ckman/forge/issues/364) item 2): `apple.yml` makes a skipped run for each draft pull request opened | forge-ios · `apple.yml` | 0 minutes; about one empty run per draft | Nothing runs in them. Cut 1 removes them: drafts then run the Mac tests on every push | Manager · Forge, with cut 1 |

**Looked at and not proposed:**
- **Testing only the screens a pull request touched** (cut 1's design runs them first instead): no map from a file to the screens that use it is reliable inside one app target, so skipping the rest would let a miss through to the weekly run.
- **Narrowing sampo-3d's G-code fuzz to changes in the G-code layer:** it would fuzz less often, which is a weaker check; cut 3 takes most of its build time instead.
- **forge's CI:** its jobs are each about a minute; 600 a week is the price of many small pull requests, not of one slow job.
- **Turning off OrcaCore's upstream workflow files:** already done (below).

## forge-ios's Mac tests: one job per push that stops itself
Alex chose this design on 2026-12-23 ("I'm ok running mac on every PR push"; then "Self-stopping job, ordered"), over keeping the gate and making it stop waiting. It's cut 1 above. The workflow change is Engineer · forge-ios CI's (Manager · Forge's lane), not this wave's.

**Why the gate goes.** "App / required" exists because a dispatched run's checks never count toward a required check, and the Mac tests ran only when a pull request was marked ready (forge-ios `ci.yml`, lines 7–11). So on every new commit a Linux job read the Mac result, and on "opened" and "ready for review" it sat on a Linux runner waiting for the Mac tests, up to 100 minutes. The point of Mac CI on a pull request is to learn early that it will fail; a Linux job that waits for the answer adds nothing.

**The design.**
- **Every push runs the Mac tests.** `apple.yml` runs on `pull_request` types `opened, synchronize, reopened`, for pull requests into `main` only (`branches: [main]`), as today's gate does (forge-ios `ci.yml` line 68). Drafts run too: a draft's push is a push, so marking it ready needs no second run on a commit already tested. A new push cancels the run still going for the same pull request (`concurrency` by pull request number, `cancel-in-progress: true`).
- **The Mac job is the required check,** named "App / required", so the ruleset on `main` doesn't change. `ci.yml`'s gate job and `apple.yml`'s "Re-check App / required" job are deleted.
- **It's skipped only on evidence.** A Linux step of a few seconds, which never waits, decides whether any app path changed (`.github/app-paths.yml`). The Mac job runs unless that step positively says no; if the step fails, everything runs. That needs the condition written out, `if: ${{ !cancelled() && needs.changes.outputs.app != 'false' }}`: by default a job whose `needs` failed is skipped, and a skipped required job reports success, which would let a pull request merge with no Mac tests.
- **Ordered, and it stops itself.** One job, in this order, the first failure ending it: build for testing; the Unit plan; the snapshot suites of the screens the pull request touched; then every other suite of the plan a pull request runs today (the Forge plan without the Gallery's matrix, or the Unit plan when no UI path changed; forge-ios `apple.yml`, the test job's comment). The Gallery's matrix stays in the weekly and release runs, as now. A watcher reads `xcodebuild`'s output and stops the run at the first failed test. `xcodebuild` has no flag that stops at the first failure: its test flags repeat tests (`-test-iterations`, `-run-tests-until-failure`, `-retry-tests-on-failure`; forge-ios `docs/plans/ios-testing.md`). The job's result still comes from `xcodebuild`'s exit code, so a watcher that misses a failure loses speed, never correctness.
- **Nothing is skipped to save time.** "The screens it touched" only orders the suites; every suite of that plan still runs on a passing push, so the check is as strong as today's pull-request run, on every push instead of once. Skipping unchanged screens was considered and not taken: no map from a file to the screens that use it is reliable inside one app target, so a miss would surface only at the weekly run.
- **Forks get a real result.** With the managed runner parked, every run, a fork's included, is on GitHub's `xcode-27`. If it's taken up again, `runs-on` picks it only when the pull request comes from this repository, otherwise `xcode-27`; the guard is the one in [h3ckman/forge-ios#443](https://github.com/h3ckman/forge-ios/pull/443). A fork's pull request runs the same job, slower; until a maintainer approves its run, the check stays pending, which is correct.

**What it costs.** One real job ([run 51408194550](https://github.com/h3ckman/forge-ios/actions/runs/51408194550), 2026-12-23): 29 minutes, for the Forge plan without the matrix ("Build and test (iOS Simulator, Forge)"), of which the build was 7.1, the simulator boot 1.3 and the tests 18.9; it waited about 5 minutes for a runner first. In the busy stretch measured (2.7 days), forge-ios had 30 distinct pull-request head commits, drafts and pull requests into other branches included, so about 30 × 29 ≈ 870 Mac minutes in 2.7 days, or about **2,250 a week** on GitHub's runner, against about 1,130 a week for today's pull-request Mac tests (the weekly run stays on top of both). Failing and cancelled runs are shorter, and pull requests into other branches won't run it, so that's an upper bound. It saves the gate's waits (cut 1) and every Mac dispatch made to clear the gate.

**The SlicerKit pin's pull requests** are opened with the built-in token, so they start no workflows; `apple.yml`'s `slicerkit` job posts their "App / required" status itself. That job stays.

**Two checks before it's built:**
1. A deliberately failing test on a branch, to prove the watcher stops the run and the result bundle is still kept.
2. The Unit plan's time against the snapshot suites', from one result bundle, so the order puts the fast signal first.

**What it changes in the decisions.** It reverses the Mac CI decision (D-70)'s "Mac jobs never run on PR pushes" for forge-ios, so that decision's text is amended with it, and so is the kit's rule `tools/claude/rules/ci.md` ("never on every PR push or merge"). The decision on the managed Mac runner (D-72) is parked ([h3ckman/forge#398](https://github.com/h3ckman/forge/pull/398)), so these runs are on GitHub's free `xcode-27` runner. Had it gone ahead, a run on every push there would have been about 2,250 GitHub minutes a week ÷ the trial's 2.3× ≈ 980 managed minutes, about $78 a week, about $327 a month after the 150 free minutes, over its $200-a-month limit. The amendment is Alex's.

## Weekly budgets and warning thresholds
Minutes of job wall time a week, Monday to Monday. **Budget** is a normal week after the cuts, from the rates above, with once-a-week jobs (the weekly run, a release) counted once, rounded up. **Warning** is 1.5 times the budget, and never under 30 minutes (OrcaCore's and forge-android's Linux), where a few extra runs aren't news; past it, the weekly report says so. A repo with no Mac jobs gets a Mac warning at 1 minute: any Mac job there breaks the decision on Mac CI (D-70).

| Repo | Linux budget | Linux warning | Mac budget | Mac warning | How the budget was set |
|---|---|---|---|---|---|
| forge | 600 | 900 | 0 | 1 | Today's rate (600); no cut is proposed |
| forge-ios, until cut 1 lands | 1,500 | 2,250 | 1,300 | 1,950 | Linux 1,745 less edits (cut 2, about 340 outside the gate's waits); Mac today's 1,290 |
| forge-ios, after cut 1 | 700 | 1,050 | 2,400 | 3,600 | Linux without the gate and edits; Mac 30 head commits in 2.7 days × 29 minutes, about 2,250, plus the weekly run |
| sampo-3d | 1,100 | 1,650 | 300 | 450 | Linux 2,216 less edits (about 575) and Rust caching (about 635); Mac the weekly run (about 100) and one release (about 70) with room for a dispatch |
| SlicerKit | 400 | 600 | 300 | 450 | Linux today's 378; Mac the weekly run (about 60) and releases, which ran six times in two days this week (141) |
| OrcaCore | 10 | 30 | 600 | 900 | Mac one release a week with a warm cache (3 slices, about 90) and one cold (about 240), plus the Monday cache run; Linux almost nothing |
| forge-android | 20 | 30 | 0 | 1 | Today's rate (3), with room |

These are first numbers from two to three days of the current files. Review them after the first four weekly reports; changing one is one line in the thresholds file (question 2) in a kit release.

## Question 1: the pull request `edited` event
**The problem.** Every repo's `ci.yml` runs on `pull_request` types `opened, edited, synchronize, reopened` (forge-ios adds `ready_for_review`), so a title or body edit re-runs all of CI on a commit that already has results, and cancels the run in progress. Only the release-note check reads the title and body. The plain fix, skipping the other jobs on `edited`, weakens a check: GitHub's newest run of a workflow on a commit replaces the older one's check runs, and "a skipped job will report its status as 'Success'" and "will not prevent a pull request from merging, even if it is a required check" ([GitHub Docs, *Using conditions to control job execution*](https://docs.github.com/en/actions/how-tos/write-workflows/choose-when-workflows-run/control-jobs-with-conditions)). forge's `ci.yml` header says the same, and is why every job runs on an edit today.

**What an edit costs.** A run's payload doesn't say which action started it, so an edit run here is a `ci.yml` pull-request run on a head commit that already had one (edits, reopens, and in forge-ios ready-for-review). In the current files' days: forge 22 such runs, 20 minutes (about 47 a week); SlicerKit 5 runs, 15 minutes (about 52); sampo-3d 15 runs, 166 minutes (about 575); forge-android none; forge-ios 20 runs, 454 minutes, of which 321 were the gate waiting for the Mac (about 340 a week without the gate). So about 1,000 Linux minutes a week, an upper bound, and each one also cancels a run in progress.

**A second thing `edited` does.** GitHub also sends `edited` when a pull request's base branch changes (`github.event.changes.base`), and that one matters: the merge commit CI tests is against the new base. Our own rules retarget stacked pull requests when their base merges (`.claude/rules/worktrees-branches-prs.md`, *Stacking*). Whatever we pick has to keep testing against the new base.

| Option | What changes | Keeps a failed result showing? | Saves | Costs |
|---|---|---|---|---|
| **A. The release-note check in a fifth workflow file, `pr-text.yml`** (recommended) | Each repo gets `pr-text.yml` on `pull_request` types `opened, edited, synchronize, reopened`, holding only the release-note job (job id `release-note`, calling forge's reusable `release-note.yml`, so the required check stays "release-note / check"). `ci.yml` drops `edited` and its release-note job. `ci.yml` records the base it tested in its run name (`run-name:` with `github.base_ref`, read back as the run's `display_title`). On an `edited` event, `pr-text.yml` reads the newest `ci.yml` pull-request run on the head commit and fails the check when that recorded base differs from the pull request's current base, or when no such run exists. It reads the run whatever its status, since the run name is set when the run starts; an unfinished or cancelled run's own checks still block the merge: "The base branch changed: push or update the branch so CI tests against it". So a retarget blocks the merge until a push re-runs CI, and a later title or body edit can't clear it, since every edit compares again. On `opened`, `synchronize` and `reopened`, `ci.yml` itself runs against the current base, so no comparison is needed | Yes: an edit no longer starts `ci.yml` at all, so its last results (pass or fail) stay on the commit. The release-note check still runs on every edit. A base change can't slip through: the check fails on every run, edits included, until CI has run against the new base | every edit's `ci.yml` run, less one small job | An amendment to the decision on Mac CI (D-70): five files per repo, the fifth only for checks that read a pull request's text. Five small callers, one per repo. A retarget needs a push or "Update branch" where today it re-runs CI by itself. `pr-text.yml` needs `actions: read` for the runs API |
| B. Keep every job on `edited`; cut minutes elsewhere | Nothing in `ci.yml`; the cuts below carry the saving | Yes, as today | nothing from edits | Edit runs stay; each one also cancels a run in progress, so CI often runs twice on one commit |
| C. Replay on edit | `ci.yml` keeps `edited`; on an edit that isn't a base change, each job skips its work and repeats its own last result on the same commit, read from the checks API; a job with no finished result of its own on the commit, or whose last was cancelled (an edit cancels the run in progress), runs its real work | Yes: the job runs and passes or fails as it did | most of each edit run; a runner still starts for every job | Logic in every job of five repos and in forge's reusable `docs-check.yml`; `checks: read` for each; harder to read and to keep right than A |

**Recommendation: A.** It's the only option that removes edit runs outright without hiding a result, it changes no required check name (so no ruleset change, as D-70 requires), and its one cost is a fifth file per repo. That bullet of D-70 is Alex's, and the kit's rule `tools/claude/rules/ci.md` ("at most four") changes with it: the amendment text would read "At most five workflow files per repo: `ci.yml`, `apple.yml`, `release.yml`, `weekly.yml`, and `pr-text.yml` for the checks that read a pull request's title and body, which alone run on `edited`." If Alex prefers not to amend D-70, B costs nothing to build and the other cuts below still land. No repo's `ci.yml` changes until Alex picks.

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
- **What it says:** one line per runner family, "Mac: 212 min this week (budget 300, warning past 450)", then the three biggest workflows, then the week before for comparison. Past the warning threshold, the line starts **Warning** and names the workflow that grew most. It never fails the run: minutes are a finding to read at the plan pass, not a broken build. A missing entry in `ci-budget.json` is a **Not checked** line.
- **Where it runs:** in each repo's own weekly run, with that repo's token. forge's weekly run also reports OrcaCore, which has no weekly run (`weekly-run.md`, its first line); OrcaCore is public, so reading its runs needs no permission forge's token lacks.
- **Pacing:** the run's token has its own limit, 1,000 requests an hour per repository ([GitHub Docs, *Rate limits for the REST API*](https://docs.github.com/en/rest/using-the-rest-api/rate-limits-for-the-rest-api)), apart from the 5,000 an hour every session shares, so the weekly run never spends Alex's. A busy week is about 300 to 600 calls for the busiest repo at today's rate (one per run, plus a few list pages); the job stops at 900 calls, reports what it counted, and says "Not checked: stopped at the call limit" for the rest. It sleeps 0.2 s between calls.
- **Permissions:** `actions: read` for the job, which every caller then grants in its `weekly.yml` (a called workflow gets no more than its caller gives, `weekly-run.md`). That's a caller change in each repo, made by its CI engineer with the cuts.
- **The calls, to repeat by hand** (the same as this plan's):

  ```bash
  gh api "repos/h3ckman/sampo-3d/actions/runs?per_page=100&page=1&created=>=2026-12-16"
  gh api "repos/h3ckman/sampo-3d/actions/runs/<run id>/jobs?filter=all&per_page=100"
  ```

## OrcaCore's upstream workflow files
OrcaCore's default branch, `core/v2.5.4`, holds Forge's `core.yml` beside 28 of upstream OrcaSlicer's workflow files. Asked on 2026-12-23 (`gh api "repos/h3ckman/OrcaCore/actions/workflows?per_page=100"`), every one of the 28 is `disabled_manually`; only `core.yml` and GitHub's own Dependabot graph update are active. So upstream's files cost nothing now, and turning them off isn't a cut: it's done.

Two of them did run in the window before they were turned off: `pr-label-bot.yml` (13 runs on issue comments, one startup failure on `pull_request_target`) and `pr-merge-bot.yml` (5 skipped runs), all between 2026-12-12 and 2026-12-21. Together they used about 1 Linux minute.

One thing for Alex, not a cut: a disabled workflow comes back on if someone enables it in the Actions tab, and a rebase onto a new upstream tag can add new upstream files, which start enabled. The weekly minutes report (above) would show either within a week, since forge reports OrcaCore's runs by workflow.

## Gaps
- **Deleted runs.** The clean-up of 2026-12-23 deleted 3,091 runs before this plan measured, and no run older than 2026-12-10 is left in any repo. Its report (`ci-cleanup-report-2026-12-23.md`, named in [h3ckman/forge#364](https://github.com/h3ckman/forge/issues/364)) wasn't in either shared notes folder, so what the deleted runs cost isn't known. The first-estimate numbers in [h3ckman/forge#377](https://github.com/h3ckman/forge/issues/377) (forge-ios's Mac about 2,800 minutes, SlicerKit up to about 2,000) were run wall times before the clean-up, an upper bound that also counted queue time; they can't be checked now.
- **The current layout is two to three days old.** Each repo's four files have run since 2026-12-20 or 2026-12-21, and no Monday has passed with them except 2026-12-21's dispatches. The weekly Mac runs in the budgets are each repo's one dispatched or scheduled run so far, not an average. The first two weekly reports will show whether the budgets hold.
- **Edit runs are inferred.** A run's payload doesn't say which pull request action started it, so an "edit run" here is a `ci.yml` pull-request run on a head commit that already had one: edits, plus reopens and (forge-ios) ready-for-review. Reopens are rare; ready-for-review isn't, in forge-ios.
- **Jobs that never got a runner** are left out: a job cancelled with no runner name (after 15 minutes waiting, in OrcaCore's Monday runs) used no runner time, though it held the run up.
- **Wall time, not billing.** No figure here is what GitHub would bill; see *How it was measured*.
- **Re-runs.** A re-run of failed jobs lists the earlier attempts' passed jobs again; they're counted once.
- **Estimates, not measurements:** cut 3's saving (no run with a Rust cache exists to compare), cut 1's Mac minutes (one timed job of 29 minutes, times 30 head commits), and the hourly watch's cost (its deleted runs, from the 10 left).
- **The managed runner is parked,** so cut 1's minutes are GitHub's free runner's, with its queue. The managed-runner cost in item 3 rests on the trial's one measurement, 2.3× on a full-plan test job ([`mac-runner.md`](https://github.com/h3ckman/forge/blob/main/docs/plans/mac-runner.md), section 4), which notes the pull-request run "may speed up by a different factor"; price ($0.08 a minute) and limit ($200 a month) are in the decision on the managed Mac runner (D-72).

## How we'll know it's done
- Alex has approved this plan, the budgets and thresholds, and picked an answer to question 1, on this plan's pull request.
- The weekly report in each of forge, forge-ios, SlicerKit, sampo-3d and forge-android shows that repo's minutes for the week, Mac and Linux apart, and forge's report shows OrcaCore's too; a week over its threshold shows a warning line.
- Each repo's cuts have merged, and its report shows a week of minutes before and after them.
- No check that ran before a cut runs less after it, except where this plan says why the result still shows (question 1).
