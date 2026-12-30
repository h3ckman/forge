# Plan: trusted Mac CI on a managed runner ([h3ckman/forge#376](https://github.com/h3ckman/forge/issues/376))

**Status:** parked (Alex, 2026-12-23: "I'm not ready to pay for a dedicated managed runner"). He had chosen Blacksmith (option A) that day, and the trial's third run passed every check but one known flake. What stays set up and how to restart: *Parked*, below. Since 2026-12-29, Alex's own Mac is planned as an optional runner, apart from this plan: [`local-mac-runner.md`](local-mac-runner.md) · **Updated:** 2026-12-29

**Goal:** the Forge repos' trusted Mac jobs run on a faster managed macOS runner that's affordable, capped and safe for secrets, while pull requests from forks stay on GitHub's free runner. Switching vendor or going back to GitHub is one variable. The decision on the Mac runner ([D-72](../decisions/D-72-managed-mac-runner.md)) holds what Alex chose; this plan holds the evidence, the interfaces, the trial and the move.

Every vendor fact below was read on its vendor's own page on 2026-12-23, unless a date says otherwise; few of those pages carry a date of their own.

## Steps, in order
| # | Step | Issue | State |
|---|---|---|---|
| 1 | This proposal: options, costs, one recommendation | [h3ckman/forge#376](https://github.com/h3ckman/forge/issues/376) | done |
| 2 | Alex chooses (decision on the Mac runner, D-72) | [h3ckman/forge#376](https://github.com/h3ckman/forge/issues/376) | done (2026-12-23): Blacksmith, "This one" |
| 3 | The trial on `thingforge/forge-ios` (section 4) | [h3ckman/forge#376](https://github.com/h3ckman/forge/issues/376) | parked after trial 3, which passed but for a known flake (section 4); trial 4, a green full run, is the first step on restart |
| 4 | Alex decides the move to `thingforge` (section 5) | to open | parked |
| 5 | The CI-budget cut to forge-ios's pull-request run, before that run moves (section 6) | [h3ckman/forge#377](https://github.com/h3ckman/forge/issues/377) | goes ahead on GitHub's free runner, in the CI-minutes plan |
| 6 | Kit 1.6: the seam, the guard, the Xcode step, the weekly report's watch | [h3ckman/forge#377](https://github.com/h3ckman/forge/issues/377)'s release | parked, except the weekly minutes report, which the CI-minutes plan carries |
| 7 | forge-ios on the managed runner, then SlicerKit and sampo-3d | to open per repo | parked |
| 8 | Signing and release builds move, once Blacksmith answers in writing (section 2, *Security*) | to open | parked |

## Parked (2026-12-23)
Alex, 2026-12-23: "I'm not ready to pay for a dedicated managed runner." So every Mac job stays on GitHub's free runner, and none of this plan's moves happen until he takes it up again on [h3ckman/forge#376](https://github.com/h3ckman/forge/issues/376).
- **What's left set up:** the `thingforge` organization, with Blacksmith's App installed for one repository and a spend limit in block mode. That repository is the fork [thingforge/forge-ios](https://github.com/thingforge/forge-ios), with `MAC_RUNNER` and `APP_RUNNER` set to `blacksmith-6vcpu-macos-27` and a `TestFlight` environment. Nothing runs there unless someone dispatches its `apple.yml`. The three trial runs used about 26 Mac minutes, of the roughly 150 free each month.
- **forge-ios's runner change,** [h3ckman/forge-ios#443](https://github.com/h3ckman/forge-ios/pull/443) (a draft):
  - the fork guard and `MAC_RUNNER`, unset there, so GitHub's runner;
  - Xcode chosen by version, and the Metal toolchain checked by running it;
  - the iOS runtime's build checked;
  - the TestFlight upload behind its environment's approval.

  It moves nothing to a paid runner. It lands only on Alex's yes.
- **The evidence to restart from:** the options and prices (section 2; they were read on 2026-12-23, so read them again first), the trial (section 4), the volume and costs (section 6, with its correction), Gemini's points checked one by one (section 8) and the gaps (section 9). Alex keeps the Gemini analysis itself privately, out of git.
- **To restart:** Alex's word on forge#376. Then:
  1. trial 4, a green full run on the fork, after the fix for [h3ckman/forge-ios#381](https://github.com/h3ckman/forge-ios/issues/381) merges;
  2. the move to `thingforge` (section 5);
  3. the steps above from step 4.

  The CI-minutes plan ([h3ckman/forge#395](https://github.com/h3ckman/forge/pull/395)) keeps forge-ios's pull-request runs on GitHub's free runner, so nothing there waits on this one.

## How we'll know it's done
- The trial run is green on the managed runner, with its time and queue beside GitHub's and the snapshots matching (or recorded once).
- `gh variable list --org thingforge` shows `MAC_RUNNER`; each repo's Mac jobs show that label in their run's job list, and a fork's pull request run shows `xcode-27`.
- The vendor's spend limit is set to block at $200, and the weekly report shows the month's spend.

## 1. The question
Which managed macOS runner should the trusted Mac jobs move to, and how do we get there: forge-ios first, then SlicerKit, sampo-3d and OrcaCore in Kit 1.6?

**Constraints** (Alex, 2026-12-23, and the decisions):
- Managed runners only: no cloud Macs we'd run ourselves, none of Alex's own hardware, no infrastructure code.
- Pull requests from forks never run on the new runner.
- Every other Mac job moves, signing and TestFlight included, if the vendor's privacy and security hold up.
- Xcode 27.2 with the iOS 27.2 simulator runtime (24B8117), which forge-ios's snapshot references were recorded on.
- The shape of the decision on Mac CI ([D-70](../decisions/D-70-mac-ci-for-releases-weekly-and-dispatch.md)) stays: four workflow files, Mac jobs only in `apple.yml`, and its triggers.
- Nothing secret in git (the decision on public repos, [D-14](../decisions/D-14-public-repos-agpl-3-0.md)); licenses of anything we add are read from their LICENSE file (the decision on licenses, [D-23](../decisions/D-23-license-boundaries.md)).
- On device and private by default ([D-24](../decisions/D-24-positioning.md)) concerns the app, not CI: no user data reaches CI. The CI concern is our own secrets and code.
- Keep the door open to selling ([D-38](../decisions/D-38-a-commercial-path-for-the-apps.md)): nothing here ties a store build to one vendor.
- Kit releases ([D-66](../decisions/D-66-kit-releases-pinned-in-every-repo.md)) carry the seam to every repo.

**Out of scope:** the CI-minutes budget and cuts ([h3ckman/forge#377](https://github.com/h3ckman/forge/issues/377)), the workflow edits themselves, and cloud or self-hosted Macs.

## 2. The options
### Today's Mac jobs
| Repo | License (its LICENSE file) | Mac jobs, file | Runner variable today | Triggers |
|---|---|---|---|---|
| forge-ios | AGPL-3.0 | `test`, `size`, `slicerkit`, `testflight` in `apple.yml` | `APP_RUNNER`; Xcode by path, `testflight` guarded by `if [ -d … ]` | a PR into `main` opened ready or marked ready; dispatch; called by `weekly.yml` and `release.yml` |
| SlicerKit | MPL-2.0 at the root; AGPL-3.0 in `engines/native`, `engines/orca`, `engines/prusa` | `core`, `gpu`, `native`, `golden`, `engine-slice`, `engine`, `docs` in `apple.yml` | `CORE_RUNNER` | dispatch; called |
| sampo-3d | MPL-2.0 | `swift`, `sample`, `rust` (`xcode-27` written in) and `binaries` in `apple.yml` | `MACOS_RUNNER`, `binaries` only | dispatch; called |
| OrcaCore | AGPL-3.0 (`LICENSE.txt`) | `build`, three slices, in `core.yml` | `MACOS_RUNNER`, default `macos-26` | `core-v*` tags, weekly schedule, dispatch |

Read from each repo's `origin/main` (OrcaCore's `origin/core/v2.5.4`) on 2026-12-23. Only forge-ios's `apple.yml` has a `pull_request` trigger; every other Mac job starts by dispatch, schedule, tag or a call, which only people with write access can do.

### The options side by side
A: Blacksmith on the `thingforge` organization. B: Namespace on the `h3ckman` personal account. C: GitHub's larger runners. D: today, GitHub's free `xcode-27`. WarpBuild and Depot need an organization, as Blacksmith does ([WarpBuild FAQ](https://www.warpbuild.com/faq), [Depot docs](https://depot.dev/docs/github-actions/overview)); Cirrus Runners takes no new customers since 2026-04-07 ([cirruslabs.org](https://cirruslabs.org/)). None of the three was checked further.

| | A: Blacksmith | B: Namespace | C: GitHub larger | D: GitHub free (today) |
|---|---|---|---|---|
| **Account** | Organizations only: "not available for personal repositories" ([quickstart](https://docs.blacksmith.sh/introduction/quickstart)) | "either a personal account or an organization" ([GitHub Actions](https://namespace.so/docs/solutions/github-actions)) | Set up "for your organization or enterprise", through runner groups ([manage larger runners](https://docs.github.com/en/actions/how-tos/manage-runners/larger-runners/manage-larger-runners)); no page offers them to a personal account | Any |
| **Machine** | M4, 6 vCPU, 24 GB RAM, 150 GB disk; 12 vCPU, 48 GB, 250 GB ([runners overview](https://docs.blacksmith.sh/blacksmith-runners/overview)) | M4 Pro or M5 Max; 6 vCPU, 14 GB, 104 GB, up to 16 vCPU, 56 GB ([macOS](https://namespace.so/docs/architecture/compute/macos), [machine shapes](https://namespace.so/docs/architecture/compute/machine-shapes)) | M2 Pro, 5 cores, 14 GB RAM, 14 GB disk (`xcode-27-xlarge`; the runners page says M2, the pricing page M2 Pro) ([larger runners](https://docs.github.com/en/actions/reference/runners/larger-runners)) | M1, 3 cores, 7 GB RAM, 14 GB disk ([GitHub-hosted runners](https://docs.github.com/en/actions/reference/runners/github-hosted-runners)) |
| **macOS, label** | `blacksmith-6vcpu-macos-27` (also `-macos-26`, `-macos-15`, `-macos-latest`) | a profile you name, `namespace-profile-<name>`; macOS 14, 15, 26, 27 | `xcode-27-xlarge` | `xcode-27`: macOS 27.0.1, image 20261216.0451.1 ([readme](https://github.com/actions/runner-images/blob/main/images/macos/xcode-27-arm64-Readme.md)) |
| **Xcode 27.2, path** | "macOS 27 runners ship Xcode 27, selected by default"; no published image list ([overview](https://docs.blacksmith.sh/blacksmith-runners/overview)). A third-party probe, not Blacksmith's, finds Xcode 27.2 (27B52) at `/Applications/Xcode_27.2.app` and 27.1 as the default, at `/Volumes/XC271/…` ([RanduSoft/blacksmith-xcode-check](https://github.com/RanduSoft/blacksmith-xcode-check), checked 2026-12-23) | "Xcode 27.2 (27B52)" on the `tahoe` images (macOS 26.7.4), under `/Applications/Xcode_*.app`, not on `tahoe-slim` ([image feed](https://global.namespaceapis.com/feed/images/githubrunner.rss), entry of 2026-12-20) | Same image as D | 27.2 (27B52) at `/Applications/Xcode_27.2.app`; 27.1 is the default ([readme](https://github.com/actions/runner-images/blob/main/images/macos/xcode-27-arm64-Readme.md)) |
| **iOS 27.2 runtime (24B8117)** | Not published; the trial checks | "iOS 27.2 (24B8117)" ([image feed](https://global.namespaceapis.com/feed/images/githubrunner.rss)) | Same as D | iOS 27.2 simulators listed, no build number ([readme](https://github.com/actions/runner-images/blob/main/images/macos/xcode-27-arm64-Readme.md)); our references were recorded on 24B8117 there |
| **Speed, queue** | "sped up beta customers' builds by over 2x" ([blog, 2026-04-16](https://www.blacksmith.sh/blog/how-we-shipped-mac-runners-in-3-weeks)); no macOS queue figures | single-core "2.5x higher than GitHub" on M5 Max ([GitHub Actions page](https://namespace.so/github-actions)); no macOS queue figures | none stated | measured: up to 59 minutes' wait (section 6) |
| **Price per minute** | $0.08 for 6 vCPU ([pricing](https://www.blacksmith.sh/pricing)); 12 vCPU not stated | 6 vCPU/14 GB: $0.06 within a prepaid plan, $0.09 beyond it or pay as you go ([pricing](https://namespace.so/pricing)) | $0.102 (`macos_xl`) ([runner pricing](https://docs.github.com/en/billing/reference/actions-runner-pricing)) | free |
| **Free minutes, for Mac** | 3,000 "x64 2vCPU minutes" a month per organization; "1 macOS 6vCPU minute = 20 x64 2vCPU minutes", so about 150 Mac minutes ([overview](https://docs.blacksmith.sh/blacksmith-runners/overview)) | 30-day trial of the Developer plan, no card; Mac counts 10× in unit minutes; the Team plan is $100 a month for 100,000 unit minutes, about 1,666 Mac minutes at 6 vCPU ([pricing](https://namespace.so/pricing)) | "not free for public repositories" ([runner pricing](https://docs.github.com/en/billing/reference/actions-runner-pricing)) | unlimited for public repos |
| **Open-source program** | "Permissive OSS license", "Clear community usage" ([pricing](https://www.blacksmith.sh/pricing)); "permissive" undefined, macOS not mentioned. AGPL repos (forge-ios, OrcaCore) likely don't qualify; MPL repos (SlicerKit's root, sampo-3d) unclear | "Every feature… compute, caching, observability" ([open source](https://namespace.so/opensource)); no terms, macOS not mentioned | none | n/a |
| **GitHub App asks for** | Repos: Actions, Contents, Workflows, Pull requests and Checks read and write; Issues, Metadata read. Org: self-hosted runners read and write; Members read ([GitHub App](https://docs.blacksmith.sh/blacksmith-administration/github-app)). No secrets or Administration | Actions read and write, **Administration read and write** (for its default repository-level runners), organization self-hosted runners read and write, Metadata read ([GitHub Actions](https://namespace.so/docs/solutions/github-actions)) | none (GitHub's own) | none |
| **Fork pull requests** | Not covered in its docs; its runners register with GitHub as self-hosted | Not covered in its docs | GitHub's runner-group rules | GitHub's free runner; no secrets |
| **Spend cap, alerts** | One limit per product, "Block new jobs, or notify only"; alerts by email, Slack or PR comment at chosen percentages and at 100%; blocked jobs fail before their first step, no fallback ([spend limits](https://docs.blacksmith.sh/blacksmith-administration/spend-limits)) | None documented; real-time usage and a forecast ([billing](https://namespace.so/docs/workspaces/billing-and-limits)); concurrency caps per profile ([runner controls](https://namespace.so/docs/solutions/github-actions/runner-controls)) | GitHub budgets; a card on file is required ([GitHub Actions billing](https://docs.github.com/en/billing/concepts/product-billing/github-actions)) | n/a |
| **Concurrency** | "Blacksmith has no concurrency limits" ([concurrency](https://docs.blacksmith.sh/blacksmith-runners/concurrency)) | 12 vCPU on the Developer plan (two 6-vCPU Macs), 24 on Team; jobs up to 3 h on Developer, 5 h on Team ([pricing](https://namespace.so/pricing)) | shared with the standard limit, 5 macOS jobs on Free ([limits](https://docs.github.com/en/actions/reference/limits)) | 5 macOS jobs |
| **Lock-in** | The standard `actions/cache` works with "Zero code changes"; its own `useblacksmith/cache` is archived ([caching](https://docs.blacksmith.sh/blacksmith-caching/dependencies-actions)) | Its cache volumes and `nscloud-cache-action`, which has no LICENSE file ([namespacelabs/nscloud-cache-action](https://github.com/namespacelabs/nscloud-cache-action)): D-23 rules it out, so we'd use `actions/cache` | runner groups | none |
| **Security** | "SOC 2 Type 2", "ISO 27001 data centers"; own bare-metal hardware in US and EU data centers; its App isn't granted secrets, though its Contents and Workflows write could commit a workflow that reads them; a one-hour single-job runner token; secrets masked in logs ([security](https://www.blacksmith.sh/security), updated 2025-08-08). macOS jobs run on Apple's Virtualization framework, each VM on "its own isolated copy-on-write filesystem" ([blog](https://www.blacksmith.sh/blog/how-we-shipped-mac-runners-in-3-weeks)); the per-job VM teardown it describes is for Linux and Windows | "SOC 2 Type II", a 2026 penetration test ([trust center](https://trust.namespace.so)); own Macs in a data center ([blog, 2026-11-03](https://namespace.so/blog/mac-at-any-scale)); a Swiss data center among its subprocessors; each instance "backed by a virtual machine" ([macOS](https://namespace.so/docs/architecture/compute/macos)) | GitHub's own | GitHub's own |
| **Data and log retention** | Not stated on its security or logs pages | "Customer data deleted upon leaving" ([trust center](https://trust.namespace.so)) | GitHub's | GitHub's |

**Signing and TestFlight:** forge-ios's `testflight` job writes the App Store Connect API key to a private folder of the job and lets Xcode make or fetch certificates through it (`-allowProvisioningUpdates`). That key can manage the app's signing, so it goes only where we know the machine is wiped after each job. Neither vendor states that for macOS in writing, and neither states how long it keeps job data and logs. So: **not yet, for either.** `testflight` stays on GitHub's runner, now in a `testflight` environment that needs Alex's approval (SlicerKit's `ci.md` already asks for that for any signing identity). It moves once the chosen vendor answers two questions in writing: (1) does every macOS job get a fresh VM, destroyed after the job, with nothing from one job readable by the next; (2) how long are job logs, caches and disk images kept, and where. **Release builds wait with it.** SlicerKit's engine build and DocC inside a release, and sampo-3d's `binaries`, make what we publish, so a machine that may keep state between jobs could alter a binary before it's uploaded; they run on GitHub's runner when called by `release.yml` until the same two answers arrive. **The rest moves now:** the test jobs, which hold no secret. Two of forge-ios's jobs hold a token that can write: `size` comments on the pull request (`pull-requests: write`) and `slicerkit` pushes a branch and opens a pull request (`contents` and `pull-requests: write`); GitHub's token for a job expires when the job ends, and its scope is that repo, so they move, named here so the choice is seen.

**What follows for each option:**
- **A, Blacksmith:** the documented spend block, the most RAM at 6 vCPU, no concurrency limit and the standard cache. Against it: the repos must move to `thingforge`; no published macOS image list, so its Xcode can lag GitHub's; and its App can write code and workflows in every repo it's installed on, so it could reach secrets through a workflow it writes.
- **B, Namespace:** no move, the same Xcode and runtime published (on a macOS 26 host), the lowest prepaid price. Against it: no spend cap, the Administration permission on each repo (repository settings, which can also reach secrets indirectly), 14 GB of RAM at 6 vCPU, at most two Macs at once on the Developer plan, and a 3-hour job limit on that plan (a cold SlicerKit engine build can run up to six hours, per its `docs/ci.md`).
- **C, GitHub larger:** GitHub's own image and security, but no evidence a personal account can use it, M2 hardware and the highest price.
- **D, today:** free and known, with the queue and 3 cores.

## 3. The interfaces
**One variable, `MAC_RUNNER`,** in every Apple repo, replacing `APP_RUNNER` (forge-ios), `CORE_RUNNER` (SlicerKit) and `MACOS_RUNNER` (sampo-3d, OrcaCore), and the `xcode-27` written into sampo-3d's other three jobs. Unset, it means GitHub's free runner. After the move it's one organization variable on `thingforge`; a repository variable overrides it (OrcaCore pins `macos-26`, section 6).

**The fork guard,** the same expression in every Mac job's `runs-on`:

```yaml
runs-on: ${{ (github.event_name == 'pull_request' && github.event.pull_request.head.repo.full_name != github.repository) && 'xcode-27' || vars.MAC_RUNNER || 'xcode-27' }}
```

`runs-on` may read the `github` and `vars` contexts ([contexts](https://docs.github.com/en/actions/reference/workflows-and-actions/contexts)). The guard doesn't rely on whether `vars` reach a fork's run, which GitHub's docs don't say. It isn't enough alone: a pull request's workflow runs as the pull request edits it, so a fork could write the vendor's label into its own copy. Three more layers close that:
1. **Approval:** on every public repo, *Settings › Actions › General › Approval for running fork pull request workflows from contributors*: "Require approval for all external contributors" ([repository Actions settings](https://docs.github.com/en/repositories/managing-your-repositorys-settings-and-features/enabling-features-for-your-repository/managing-github-actions-settings-for-a-repository)). Alex reads the changed files, workflows first, before he approves a run.
2. **No secrets:** a fork's run gets none but a read-only `GITHUB_TOKEN` ([events that trigger workflows](https://docs.github.com/en/actions/reference/workflows-and-actions/events-that-trigger-workflows)).
3. **The spend limit** blocks new jobs at the cap.

Signing adds a fourth: the `testflight` environment's required reviewer. On an organization, its runner group must allow public repositories, since "By default, only private repositories can access runners in a runner group" ([runner groups](https://docs.github.com/en/actions/how-tos/manage-runners/self-hosted-runners/manage-access)); a free organization has only the default group.

**Xcode chosen by version, not by path:** one step, the same in each repo, that selects the Xcode whose `CFBundleShortVersionString` equals `XCODE_VERSION`, looking in `/Applications/Xcode*.app` and `/Volumes/*/Xcode*.app` (where the third-party probe finds Blacksmith's default), and fails with the list it found when none matches. It replaces the `xcode-select -s /Applications/Xcode_${XCODE_VERSION}.app` lines, and `testflight`'s `if [ -d … ]`, which carries on silently with the default Xcode when the path is missing. Written once as a composite action in forge, pinned by SHA in each repo, since four repos would otherwise copy it. The same step checks that `metal` runs and, when it doesn't, runs `xcodebuild -downloadComponent MetalToolchain` and then `xcrun --kill-cache` (Blacksmith's image has no Metal toolchain installed, section 4). forge-ios's existing check for the iPhone 18 Pro Max on the `SNAPSHOT_IOS` runtime stays; it gains the runtime's build (24B8117), so a different 27.2 build fails loudly instead of drawing different snapshots.

**The fallback to GitHub:** none automatic, by design: a blocked or missing vendor runner fails the job before its first step. Going back is one command for Alex, `gh variable set MAC_RUNNER --org thingforge --body xcode-27`, and the weekly report names the failure (section 7).

**What each repo's Mac workflow changes:**
| Repo, file | Change |
|---|---|
| forge-ios `apple.yml` | `test`, `size`, `slicerkit`: the guard and `MAC_RUNNER`; `testflight`: `runs-on: xcode-27` and `environment: testflight` until signing moves; the Xcode step in all four; the runtime build in the destination check; the header comment |
| SlicerKit `apple.yml` | its seven Mac jobs: the guard (a no-op today, kept so a later `pull_request` trigger can't skip it) and `MAC_RUNNER`; `engine-slice`, `engine` and `docs` take `xcode-27` when called by `release.yml` (until the signing answers); the Xcode step; `docs/ci.md` as in section 7 |
| sampo-3d `apple.yml` | `swift`, `sample`, `rust`: the guard and `MAC_RUNNER`; `binaries` (release only) stays on `xcode-27` until the signing answers; the Xcode step |
| OrcaCore `core.yml` | the matrix's three `runner:` values read `MAC_RUNNER`; its repository variable pins `macos-26`; the Xcode step |

**What the Kit 1.6 rollout carries:** the Xcode-selection action (forge); the kit rule `ci.md`'s *One Xcode* line, from "named with its runner image in each workflow" to "the runner `MAC_RUNNER` names, Xcode chosen by version"; the weekly report's checks (section 7); and the per-repo workflow PRs above, forge-ios first.

## 4. The trial on a `thingforge` fork
Nothing moves until this passes. It runs before the move, so a failure costs nothing but the trial.

**What Alex sets up:**
1. Fork `h3ckman/forge-ios` to `thingforge/forge-ios`.
2. Turn on Actions in the fork (a fork has them off; its schedules stay off).
3. Install Blacksmith on `thingforge` for "selected repositories", that repo only; set its spend limit to block at $10 for the trial.
4. In the fork, set the repository variable `APP_RUNNER` to `blacksmith-6vcpu-macos-27` (today's workflow reads `APP_RUNNER`; the rename comes later).

**The one run** (a paid macOS run, inside Blacksmith's free 150 minutes):

```bash
gh workflow run apple.yml --repo thingforge/forge-ios --ref main
```

It runs the full plan, the Gallery's matrix included, as the weekly run does.

**What it must show, beside GitHub's weekly run of 2026-12-21** ([run 50869965303](https://github.com/h3ckman/forge-ios/actions/runs/50869965303): test job queued 22 s, ran 52.9 min):
- green;
- the `Select Xcode` step prints Xcode 27.2 (27B52), and the destination step finds the iPhone 18 Pro Max on iOS 27.2; the runtime's build number is read from `xcrun simctl list runtimes` in the job's log;
- the test job's queue and run time;
- the snapshot suites pass against the references. If they fail on rendering alone, the references are recorded once on the new runner, in their own PR, and GitHub's runner is checked against them for drift.

**If it fails:** an Xcode or runtime mismatch, or snapshots that differ, go to Blacksmith's support with the log. A second trial on Namespace in the same fork (`APP_RUNNER=namespace-profile-<name>`, within its 30-day trial) is the fallback's proof. It's another macOS run, so Alex hears before it starts.

### The result (2026-12-23)
Trial 3, [run 51451152328](https://github.com/thingforge/forge-ios/actions/runs/51451152328) at `57441a52`, the full plan on `blacksmith-6vcpu-macos-27`, read from its job log:

| Check | GitHub, [run 50869965303](https://github.com/h3ckman/forge-ios/actions/runs/50869965303) | Blacksmith, trial 3 | Passes? |
|---|---|---|---|
| Queue | 22 s | 26 s | yes |
| Test job | 52.9 min | 23.0 min: build 81 s with no package cache, simulator boot 29 s, tests 20.2 min | yes: **2.3× faster** |
| Xcode | 27.2 (27B52) | 27.2 (27B52), found at both `/Applications/Xcode_27.2.app` and `/Volumes/XC272/Xcode_27.2.app` | yes |
| iOS runtime | 27.2 (24B8117) | iPhone 18 Pro Max on iOS 27.2 (24B8117) | yes |
| Snapshots | green | 1 of 1,162 Gallery cases failed: the Photos sheet (`native.photo-file-pickers--photos-sheet--full--iphone-light-system`), a known flake ([h3ckman/forge-ios#381](https://github.com/h3ckman/forge-ios/issues/381)); every other case matched, so no re-recording | yes, but for the flake |
| Unit and UI tests | green | 485 tests in 88 suites passed | yes |

**What the trial found to fix:** the image has no Metal toolchain installed. Trials 1 and 2 failed on our Metal step ([run 51443237234](https://github.com/thingforge/forge-ios/actions/runs/51443237234), [run 51450354982](https://github.com/thingforge/forge-ios/actions/runs/51450354982)); trial 3's step downloads it (27B47) and then runs `xcrun --kill-cache` so `metal` finds it, about 10 s. That goes into the Xcode step (section 3).

**Still to come:** trial 4, a green full run, after the fix for [h3ckman/forge-ios#381](https://github.com/h3ckman/forge-ios/issues/381) merges. The 2.3× is one run of the full plan; the pull-request run (the Forge plan without the Gallery's matrix) may speed up by a different factor, and the first month's bill shows it.

## 5. Moving to `thingforge`
Blacksmith needs it; Namespace doesn't. This is Alex's to decide, after the trial, and carried out later.

**Why it may be worth it beyond Blacksmith:** organization variables and secrets (one `MAC_RUNNER` for every repo), organization-level runner installs (Namespace asks fewer permissions there), WarpBuild and Depot become possible, and the merge queue the decision on moving code ([D-67](../decisions/D-67-one-layer-into-main.md)) mentions. `thingforge` exists: created 2026-12-12, free plan, no repos (`gh api orgs/thingforge`, 2026-12-23).

**What a transfer moves, from GitHub's [transferring a repository](https://docs.github.com/en/repositories/creating-and-managing-repositories/transferring-a-repository):**
| Moves | Doesn't, or not stated |
|---|---|
| Issues, pull requests, wiki, stars, watchers, commit history; forks stay attached; LFS objects | Pages aren't redirected: SlicerKit's DocC and scoreboard move to `thingforge.github.io` |
| "webhooks, services, secrets, or deploy keys … will remain associated" | Issue assignees who aren't organization members are dropped |
| Web links, `git clone`, `fetch` and `push` redirect | Packages "may be transferred, or may lose their link" |
| | Not stated, so checked after each transfer: Actions variables, environments (forge's `kit-release`), rulesets, GitHub App installations (Blacksmith, the kit's release app), Dependabot settings and alerts, and items in Alex's user-level Forge Project |

A public repo's old name is retired if it had "100 or more uses of GitHub Actions in the week prior"; the redirect still works, but the old name can't be reused. Creating a repo or fork at an old name deletes its redirect.

**Steps, in order:**
1. **Record** each repo's settings: rulesets (`gh api repos/h3ckman/<repo>/rulesets`), variables, secret names, environments, installed apps, webhooks, Pages, Dependabot.
2. **Kit release first, accepting both owners,** so nothing silently stops working and nothing breaks while repos move one at a time: `guard-bash`'s `h3ckman_origin` check would no longer match a `thingforge` origin, which turns off its `--admin` check (check 9) in those repos; `track.py`'s `OWNER` and its user-level Project query; the kit's sync targets and the release workflow's repo list; the weekly run's callers. Each accepts `h3ckman` and `thingforge` for the length of the move; a second release drops `h3ckman` after step 4.
3. **Transfer** in dependency order: sampo-3d and OrcaCore, then SlicerKit, forge-ios, forge-android, forge. forge-business is private and has no Mac CI; moving it too keeps one owner for `track.py`. **Stay under `h3ckman`:** the upstream forks sampo-3d builds from, `h3ckman/wgpu` (Alex's upstream pull requests to wgpu come from it) and `h3ckman/manifold-rust`, both pinned by git URL in sampo-3d's `rust/Cargo.toml`; `track.py` and the kit must keep accepting them.
4. **Re-check** each repo against step 1 and re-create what didn't move; re-install the kit's release app on `thingforge`, and Blacksmith for selected repositories only: forge-ios, SlicerKit and sampo-3d, never all repositories.
5. **Update,** in the same wave as each repo's move, what names `h3ckman/<repo>`: package URLs in `Package.swift`, `Package.resolved` and `project.pbxproj` (forge-ios and SlicerKit pin sampo-3d, forge-ios pins SlicerKit); the XCFramework's release URL in sampo-3d's `rust/ffi.lock.json`, which its `Package.swift` reads; docs links; rules and skills; reusable-workflow `uses:` lines. A count on 2026-12-23: files naming `h3ckman` in forge 263, forge-ios 164, sampo-3d 114, SlicerKit 82. Redirects cover web and git; `uses:` and Swift packages aren't confirmed, so they're updated, not left to redirects. Release tags already published keep the old URLs inside them (sampo-3d 0.8.0's points at `h3ckman/sampo-3d/releases/download/…`), so older versions depend on GitHub redirecting release downloads, which its page doesn't state: checked on the first repo moved, before the rest.
6. **Each Mac workflow** gets its PR (section 3), and `MAC_RUNNER` is set on the organization.

**Risks:** every app installed on the organization widens what the private forge-business is exposed to, if it moves too, so each is installed for selected repositories only; a check that silently stops applying (step 2 exists for this); broken Pages links; the Project losing items; a release in flight during the move (none should be); the kit's release app needing a new installation. Every transfer can be undone by transferring back, but retired names can't be reused.

## 6. The recommendation, and what it costs
### Our Mac volume
Measured from the Actions API on 2026-12-23: every macOS job's run time (start to finish; queue time isn't billed), in every workflow of each repo, 2026-11-23 to 2026-12-23. Most of that month is before the decision on Mac CI (D-70) cut Mac jobs from every push; its `apple.yml` files took over around 2026-12-21 (forge-ios's and SlicerKit's first runs are that day).

| Repo | Mac job minutes, 30 days | Waiting for a runner, total | Longest wait | Since the D-70 workflows (to 2026-12-23) |
|---|---|---|---|---|
| forge-ios | 2,312 | 539 min | 57 min | 563 min in 28 runs |
| SlicerKit | 1,192 | 868 min | 50 min | 281 min (these two include runs called by `weekly.yml` and `release.yml`) |
| sampo-3d | 1,546 | 323 min | 59 min | 321 min |
| OrcaCore | 1,609 | 116 min | 30 min | (no change: tags, weekly, dispatch) |
| **Total** | **6,659** | 1,846 min | | |

**Correction (2026-12-23):** these totals run high. They count a job that finished in one attempt again in each re-run attempt, since GitHub lists it there with a new id but the same start and end times; and they count jobs that waited 15 minutes for a runner and never got one. Counted once each, and only when they ran, OrcaCore's runs come to about 970 Mac minutes, not 1,609 (recomputed from the Actions API on 2026-12-23; run [48602437905](https://github.com/h3ckman/OrcaCore/actions/runs/48602437905) lists one 70-minute build in four attempts). The CI-minutes plan counts that way ([h3ckman/forge#395](https://github.com/h3ckman/forge/pull/395)), for 2026-12-10 to 2026-12-23: forge-ios 2,237, sampo-3d 1,338, SlicerKit 1,020, OrcaCore 970. The volume and costs below rest on per-run times, not these totals, so only OrcaCore's saving changes.

Per run, on GitHub's runner: forge-ios's weekly full run 63 minutes (test 53, size 10, [run 50869965303](https://github.com/h3ckman/forge-ios/actions/runs/50869965303)); a pull request's run 37 minutes on the Forge plan ([run 51282126164](https://github.com/h3ckman/forge-ios/actions/runs/51282126164)); sampo-3d's weekly full run 83 minutes ([run 50896603022](https://github.com/h3ckman/sampo-3d/actions/runs/50896603022)). forge-ios merged 160 pull requests into `main` in those 30 days, and D-70 keeps one Mac run for each, so that run sets the bill.

**The volume to plan for,** for the three repos that move (OrcaCore stays): **about 2,000 to 7,000 minutes a month at GitHub's speed**. The low end is the weekly runs (about 930 minutes: forge-ios 270, sampo-3d 360, SlicerKit about 300), releases and a slower pull-request pace. The high end is last month's pull-request pace kept under D-70's one run each: 160 × 37 minutes is about 5,900 for forge-ios's pull-request runs alone, plus the weekly runs; forge-ios's 563 minutes in its first 28 runs under D-70, over about two and a half days, would run higher still if that pace held. On the managed runner that's **about 870 to 3,040 minutes**, at the trial's measured speedup of 2.3× (52.9 minutes on GitHub against 23.0 on Blacksmith, the full plan, section 4).

### Cost per month
| Option | At 870 managed minutes | At 2,000 | At 3,040 | How it's worked out |
|---|---|---|---|---|
| A: Blacksmith 6 vCPU | $58 | $148 | $231 | (minutes − 150 free) × $0.08 |
| B: Namespace 6 vCPU/14 GB, Team plan | $100 | $130 | $224 | $100 for 1,666 minutes, then $0.09 |
| B: Namespace, pay as you go | $78 | $180 | $274 | × $0.09 |
| C: GitHub `xcode-27-xlarge` | about $136 to $476 | | | 2,000 to 7,000 minutes × $0.102 at an unknown speedup over the M1, taken as 1.5×; plus any GitHub plan an organization might need, which the pages read don't state (section 8) |
| D: GitHub free | $0 | $0 | $0 | the queue stays |

The B rows assume Namespace runs as fast as Blacksmith; it wasn't trialed. OrcaCore staying free saves about $35 to $80 over the period measured (about 970 Mac minutes counted once, at $0.08, with or without the 2.3× speedup).

### The recommendation: A, Blacksmith on `thingforge`, after the trial
- **Why A over B:** a spend limit that blocks, which a monthly bill for CI needs and Namespace doesn't document; 24 GB of RAM at 6 vCPU against 14 GB; no concurrency limit, where Namespace's Developer plan allows two Macs and 3-hour jobs; and the standard cache. On permissions it's a wash: both Apps hold write access that could reach secrets indirectly, Blacksmith's over code and workflows, Namespace's over repository settings. The price is $20 to $42 below B's at 870 minutes, $18 above Namespace's Team plan at 2,000, and $7 above it at 3,040, below pay as you go throughout. The move it needs also opens WarpBuild, Depot and Namespace's lighter organization install as fallbacks, so we aren't tied to one vendor.
- **Why not C:** no evidence a personal account can use it, older hardware, the highest price.
- **Why not stay on D:** the queue (1,846 minutes of waiting last month, up to an hour for one job) and the 53-minute weekly test job against a 55-minute timeout.
- **Cost:** about $60 to $230 a month at the measured 2.3×. The top is forge-ios's pull-request run at last month's pace; the CI-budget work ([h3ckman/forge#377](https://github.com/h3ckman/forge/issues/377)) is what brings it toward the middle.
- **Spend limit:** **$200 a month, in block mode,** with alerts at 50% and 80% by email. Past about 2,650 managed minutes in a month (about 6,100 at GitHub's speed), new jobs are blocked, and the estimate's top ($231 at 3,040) is above that. So **forge-ios's pull-request run moves last,** after the CI-budget work ([h3ckman/forge#377](https://github.com/h3ckman/forge/issues/377)) has cut it and a month under D-70 shows its real pace (step 5); its weekly, dispatch and release test runs move first. If that pace still points past $200, the limit is Alex's call, with the 80% alert (about 2,150 minutes) as the warning. A blocked job fails before its first step; Alex then raises the limit or sets `MAC_RUNNER` back to `xcode-27`.
- **What moves:** forge-ios's `test` (its pull-request run last, as above), `size` and `slicerkit`; SlicerKit's and sampo-3d's Mac test jobs. **What stays:** OrcaCore (its own `MAC_RUNNER=macos-26`); forge-ios's `testflight` and the release builds (SlicerKit's engine and DocC inside a release, sampo-3d's `binaries`), until the two signing questions are answered (section 2).
- **If Alex declines the move:** B, Namespace on `h3ckman`, with a per-profile cap of two concurrent Macs, the Team plan's $100 commitment, and a weekly spend check, since there's no cap to block it.

## 7. Where it fits
**Amendments, made after Alex decides:**
- **The decision on Mac CI (D-70):** "The same Xcode everywhere: CI uses GitHub's `xcode-27` image, named in each workflow, and the Mac matches it" becomes "CI uses the runner `MAC_RUNNER` names (GitHub's `xcode-27` when unset; a fork's pull request always gets `xcode-27`), with Xcode 27.2 chosen by version, and the Mac matches it". Alternative 4 (a self-hosted runner on Alex's Mac) stands.
- **SlicerKit's [`docs/ci.md`](https://github.com/h3ckman/SlicerKit/blob/main/docs/ci.md):** line 48 ("on a GitHub-hosted macOS runner" becomes "on the runner `MAC_RUNNER` names"); line 110 (`CORE_RUNNER` becomes `MAC_RUNNER`); the limits table's lines 117 ("Standard runners only; no larger runners"), 118 (the runner's size) and 120 (concurrency), which gain the managed runner's figures; line 125 (the runner image paragraph); line 128 ("No self-hosted runners" gains: a managed runner registers as self-hosted, runs only trusted jobs, and fork pull requests stay on GitHub's runner); line 130 (the signing identity's protected environment, now named `testflight` in forge-ios).
- **forge's [`operations.md`](../operations.md) › *Security model*:** a line after line 16: "CI: trusted Mac jobs on the managed runner `MAC_RUNNER` names; fork pull requests on GitHub's free runner, behind approval for all outside contributors; signing only in a protected environment, on a runner that's wiped after each job (D-72)."
- **The front-desk plan's line 86** ([`plans/front-desk.md`](front-desk.md)): "a dispatched CI run on GitHub's runners after Alex has read the diff" becomes "a dispatched CI run on GitHub's free runner, from a branch in the main repo, after Alex has read the diff (D-72)". The dispatch passes no managed label: code an agent wrote stays off the managed runner, as signing does, until the vendor confirms a fresh VM per macOS job.
- **The decision on repos and forks ([D-28](../decisions/D-28-repos-and-forks.md)),** if the move goes ahead: OrcaCore, the fork that builds Orca's core, moves to `thingforge`; the upstream forks sampo-3d builds from (`h3ckman/wgpu`, `h3ckman/manifold-rust`) stay under `h3ckman`.
- **The kit rule `ci.md`'s *One Xcode*** (Kit 1.6): as in section 3.

**A roadmap line,** under the infrastructure tasks: "- [ ] Trusted Mac CI on a managed runner (D-72): the trial, the move to `thingforge`, then forge-ios, SlicerKit and sampo-3d ([h3ckman/forge#376](https://github.com/h3ckman/forge/issues/376))".

**The weekly report** ([`guides/weekly-run.md`](../guides/weekly-run.md)) gains, in Kit 1.6:
- **Runner offline or blocked:** Mac jobs that failed before their first step, or waited more than 15 minutes on the managed runner's label.
- **Spend:** the month's spend against the limit. Blacksmith's alerts arrive by email meanwhile; whether it has an API for the report is a gap (section 9). The minutes per repo belong to the CI-budget work ([h3ckman/forge#377](https://github.com/h3ckman/forge/issues/377)).
- **Image:** its check for "an image older than GitHub's newest `xcode-*` image" reads `MAC_RUNNER` too, and flags a managed runner whose Xcode is older than GitHub's.
- **Forks:** a fork pull request's Mac job on any label but `xcode-27` fails the week.

**Kit 1.6 items:** the Xcode-selection action; the `ci.md` rule; the weekly report's four checks; the per-repo workflow PRs (section 3); and, if the move is decided, the owner changes of section 5, step 2.

## 8. Gemini's analysis, point by point
Alex's Gemini analysis of macOS runners, kept with Manager · Forge's briefs outside the repo.

| Gemini's point | Agree? | Source |
|---|---|---|
| Moving to M4 or M5 cuts compile time 1.5 to 2× | Plausible, unproven for us; the trial measures it | Blacksmith: "over 2x" ([blog](https://www.blacksmith.sh/blog/how-we-shipped-mac-runners-in-3-weeks)) |
| Volume of 200 to 1,500 minutes a month | No: we measured 6,659 in 30 days, 5,050 in the repos that move, and plan for 2,000 to 7,000 | section 6 |
| Tuist Runners at $0.05 a minute | Not checked: its source is a Reddit thread | none primary |
| Namespace $0.06 a minute, 6 vCPU, 14 GB, 30-day trial | Yes, prepaid; $0.09 beyond the plan | [pricing](https://namespace.so/pricing) |
| Namespace has an open-source program | Yes, with no stated terms or macOS coverage | [open source](https://namespace.so/opensource) |
| Avrea's $12 monthly credit, per-second billing | Not checked: its source is Avrea's blog, and it was out of this budget | none read |
| Blacksmith $0.08 a minute, 6 vCPU M4, 24 GB | Yes | [pricing](https://www.blacksmith.sh/pricing), [overview](https://docs.blacksmith.sh/blacksmith-runners/overview) |
| Blacksmith's free OSS plan at $0 for qualifying repos | Unclear: "Permissive OSS license" excludes AGPL forge-ios by its plain meaning, and macOS isn't mentioned | [pricing](https://www.blacksmith.sh/pricing) |
| Blacksmith gives about 150 free macOS minutes | Yes, by the 20× multiplier on 3,000 minutes | [overview](https://docs.blacksmith.sh/blacksmith-runners/overview) |
| Blacksmith's cache: `useblacksmith/cache@v5` | No: archived; the standard `actions/cache` works | [caching](https://docs.blacksmith.sh/blacksmith-caching/dependencies-actions) |
| WarpBuild $0.08, $10 trial | Price not checked; it needs an organization | [FAQ](https://www.warpbuild.com/faq) |
| Tenki, Depot, Buildkite, CircleCI | Not checked; Depot's runners need an organization | [Depot docs](https://depot.dev/docs/github-actions/overview) |
| GitHub larger runners $0.102, M2 Pro, not free on public repos, Team or Enterprise | Price, hardware and billing: yes. The plan requirement isn't stated on the pages read | [runner pricing](https://docs.github.com/en/billing/reference/actions-runner-pricing), [larger runners](https://docs.github.com/en/actions/reference/runners/larger-runners) |
| Avoid cloud and bare-metal Macs at this volume | Agree, and Alex ruled them out | Alex, 2026-12-23 |
| Tart on your own Mac | No: Alex ruled out his own hardware, and the decision on Mac CI (D-70) rules out a self-hosted runner in a public repo. Changed on 2026-12-29: Tart runs throwaway virtual Macs on Alex's Mac, for an optional runner that's off by default ([`local-mac-runner.md`](local-mac-runner.md)) | D-70, alternative 4 |
| Keep Linux checks on free Linux; cancel stale runs; `paths-ignore` | Already so (D-70, the `concurrency` groups in `apple.yml`) | forge-ios `apple.yml` |
| `HOMEBREW_NO_AUTO_UPDATE`, single destination, `-skipPackagePluginValidation` | Belongs to the CI-budget work | [h3ckman/forge#377](https://github.com/h3ckman/forge/issues/377) |
| Select Xcode by path (`/Applications/Xcode_16.2.app`) | No: by version (section 3) | Blacksmith's default sits under `/Volumes/…` ([probe](https://github.com/RanduSoft/blacksmith-xcode-check)) |
| Approval for outside collaborators' pull requests | Yes, for all external contributors | [repository Actions settings](https://docs.github.com/en/repositories/managing-your-repositorys-settings-and-features/enabling-features-for-your-repository/managing-github-actions-settings-for-a-repository) |

## 9. The gaps
**Not confirmed, and what would change the pick:**
- **Whether Blacksmith's macOS image keeps up with GitHub's** (the probe saw Xcode 26.5 missing). The trial settled the runtime: 24B8117, as GitHub's. A later mismatch that support can't fix makes Namespace, which publishes its images, the fallback.
- **A fresh VM per macOS job, and retention,** for both vendors. A "no" or no answer keeps signing on GitHub's runner for good; it doesn't change the pick for the other jobs.
- **Blacksmith's open-source program** for MPL-2.0 repos (SlicerKit's root, sampo-3d) and for macOS. Blacksmith publishes no criteria that we found: applications go through its [pricing page](https://www.blacksmith.sh/pricing#oss) and its team reviews them. A third-party listing, [OSS Perks](https://www.ossperks.com/programs/blacksmith), gives "Permissive open source license" as a requirement, and its eligibility check marks sampo-3d ineligible ("Requires a permissive license (detected: MPL-2.0)", Alex, 2026-12-23). Alex chose not to ask Blacksmith (2026-12-23).
- **Whether `vars` reach a fork's run,** and the payload field names in the guard; the guard doesn't rely on the first, and the engineer checks the second against GitHub's `pull_request` webhook docs.
- **What a transfer keeps:** variables, environments, rulesets, app installations, Dependabot, and the user-level Project's items. Step 1 of section 5 records them; a surprising loss would cost an afternoon, not the move.
- **GitHub's larger runners on a personal account:** not stated either way. It wouldn't change the pick: older hardware, higher price.
- **Namespace's spend cap:** none documented. One documented later would make B the cheaper path with no move.
- **A spend API** for the weekly report, from either vendor.
- **Blacksmith's job time limit:** not stated on the pages read; a cold SlicerKit engine build can run up to six hours.
- **The speedup on other runs:** the trial measured 2.3× on one full-plan run. The pull-request run, SlicerKit's and sampo-3d's jobs may differ; the first month's bill gives the real figure.
- **Our volume:** the month measured is mostly before D-70's cut. A month under it, with the CI-budget work, gives the number the cap should follow.
