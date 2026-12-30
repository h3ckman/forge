# D-70 · Mac CI runs for releases, weekly and on demand, not on every PR

**Status:** Decided (Alex, 2026-12-20); forge-ios's exception amended (Alex, 2026-12-23: "Agreed", [h3ckman/forge#377](https://github.com/h3ckman/forge/issues/377)); an optional runner on Alex's Mac added (Alex, 2026-12-29: "configure my local mac to be an optional github mac runner", [h3ckman/forge#376](https://github.com/h3ckman/forge/issues/376)), in throwaway virtual Macs (Alex, 2026-12-29: "Yes, build it"), not set up yet · **Updated:** 2026-12-29

**Why:**
- GitHub's macOS runners cost nothing for these public repos, but they're scarce and small. On 2026-12-20, OrcaCore lost two jobs to "not acquired by Runner" ([run 50647321943](https://github.com/h3ckman/OrcaCore/actions/runs/50647321943)).
- They ran on every PR push and every merge that touched their paths, plus nightly. That's far more often than the risk calls for.
- The workflows had spread: 34 workflow files, with 17 Mac jobs across forge-ios, SlicerKit, sampo-3d and OrcaCore. Alex (2026-12-20): clean up old jobs, no "million workflows".
- This replaces the first design in [h3ckman/forge#286](https://github.com/h3ckman/forge/issues/286) ("macOS jobs on main, tags and an opt-in label").

**Decision:**
- **One `apple.yml` per Apple repo holds every Mac job.** It runs on dispatch, from `weekly.yml` every Monday on `main`, and inside releases: `release.yml` calls `apple.yml` before it builds or publishes. Mac jobs never run on PR pushes or merges, except forge-ios's below.
- **One exception, forge-ios's Mac tests** (amended 2026-12-23): they run on every push to a pull request into `main`, drafts included, as its required check `App / required`, on GitHub's free runner. The job stops at the first failure, and a new push cancels the run still going. Until 2026-12-23 the job ran once, when a PR became reviewable; the CI budget plan ([`plans/ci-budget.md`](../plans/ci-budget.md)) has why it changed.
- **Alex's Mac is an optional runner** (added 2026-12-29), off by default. One command runs one job that Alex or a session starts by hand, on a branch of our own repo, in a fresh copy of a virtual Mac that's deleted afterwards. Picture tests always use the virtual Mac's graphics (Alex, 2026-12-29). Never a pull request's job, a release, signing or TestFlight. Every other job stays on GitHub's Macs. How it's kept safe: [`guides/mac-runner.md`](../guides/mac-runner.md).
- **PRs run Linux checks.** Before "ready", the engineer runs on the Mac the Apple checks the change touches. The PR body lists each command, its result and the Xcode version.
- **Pin and Dependabot bump PRs** get one dispatched Mac run before they merge.
- **The same Xcode everywhere:** CI uses GitHub's `xcode-27` image, named in each workflow, and the Mac matches it.
- **At most four workflow files per repo:** `ci.yml`, `apple.yml`, `release.yml` and `weekly.yml`. forge also keeps the reusable files it publishes. New jobs go into one of these files, never into a new one.
- **Required check names stay the same,** so no ruleset has to change.

**Alternatives:**

| Option | Why not |
|---|---|
| 1. Mac CI for releases, weekly and dispatch (chosen) | Apple-only breakage shows up later than merge (see Consequences) |
| 2. No Mac CI at all: local checks post a required status, and releases are built on the Mac | Releases need a clean, repeatable build. It needs new machinery (a status script, a guard, ruleset changes), and the Mac has little free disk |
| 3. macOS on `main`, tags and an opt-in `macos` label ([forge#286](https://github.com/h3ckman/forge/issues/286)'s first design) | Still a Mac run on every merge, plus label logic to maintain |
| 4. A standing self-hosted runner on Alex's Mac (the optional one above is off between jobs) | In a public repo, any PR could run code on it. SlicerKit's [`docs/ci.md`](https://github.com/h3ckman/SlicerKit/blob/main/docs/ci.md) already rules it out |
| 5. Keep today's setup | Scarce runners on every push and merge, and 34 files to maintain |

**Consequences:**
- **Breakage can surface later.** If a session didn't check an Apple-only failure locally, it shows up at the weekly run, a release, or the dispatch after a wave, not at merge.
- **A red run comes first.** A red weekly or release run is fixed before new work starts.
- **Each repo's workflows are rewritten once,** in kit 1.4's wave B ([plan](../plans/done/kit-1-4-0.md), [h3ckman/forge#287](https://github.com/h3ckman/forge/issues/287)). The roughly 34 files become about 21.
- **The weekly report watches for regressions.** It flags any Mac job that's back on a PR or push trigger ([h3ckman/forge#283](https://github.com/h3ckman/forge/issues/283)).
- **Revisit** if Apple breakage reaches `main` more than rarely.

Raised in [h3ckman/forge#286](https://github.com/h3ckman/forge/issues/286), under [h3ckman/forge#287](https://github.com/h3ckman/forge/issues/287). Related: [D-66](D-66-kit-releases-pinned-in-every-repo.md), [D-67](D-67-one-layer-into-main.md).
