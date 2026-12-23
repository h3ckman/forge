# D-72 · Trusted Mac CI on a managed runner: Blacksmith, after a trial and a move to `thingforge`

**Status:** Parked (Alex, 2026-12-23). He decided Blacksmith on `thingforge` after the trial, then parked it the same day: "I'm not ready to pay for a dedicated managed runner." Every Mac job stays on GitHub's free runner, and nothing below is in force until Alex takes it up again on [h3ckman/forge#376](https://github.com/h3ckman/forge/issues/376). Where it stopped, and how to restart: [`plans/mac-runner.md`](../plans/mac-runner.md), *Parked* · **Updated:** 2026-12-23

**Alex's ruling (2026-12-23),** on the Blacksmith summary ($0.08 a minute, about $70 to $365 a month, the $200 limit that blocks new jobs, alerts at 50% and 80%, the repos moving to `thingforge` later): "This one". OrcaCore on GitHub's free runner, and signing and release builds there until Blacksmith answers in writing, stand as proposed unless he rules otherwise.

**Amends:** [D-70](D-70-mac-ci-for-releases-weekly-and-dispatch.md), the decision on Mac CI: its line "CI uses GitHub's `xcode-27` image" becomes "CI uses the runner `MAC_RUNNER` names, GitHub's `xcode-27` when it's unset, with Xcode chosen by version". Its triggers, its four workflow files and Mac jobs only in `apple.yml` stay. After Alex decides, these lines change too: SlicerKit's [`docs/ci.md`](https://github.com/h3ckman/SlicerKit/blob/main/docs/ci.md) lines 48, 110, 117, 118, 120, 125, 128 and 130; forge's [`operations.md`](../operations.md) › *Security model*, one new line after line 16; the front-desk plan's line 86 ([`plans/front-desk.md`](../plans/front-desk.md)); and, if the move goes ahead, [D-28](D-28-repos-and-forks.md) (OrcaCore moves; the wgpu and manifold-rust forks stay under `h3ckman`). The plan has the exact changes: [`plans/mac-runner.md`](../plans/mac-runner.md).

**For Alex:** move the trusted Mac jobs (dispatch, weekly, releases, and forge-ios's one run per pull request) to Blacksmith's 6-core M4 Macs, at $0.08 a minute: about $60 to $230 a month at our measured volume and the trial's measured 2.3× speedup (about $70 to $365 before the trial), with a spend limit of $200 that blocks new jobs. forge-ios's run on each pull request moves last, after the CI-budget work trims it, because at last month's pace it alone would pass the limit. Blacksmith works only on an organization, so it needs the Forge repos moved to `thingforge` first. Prove it before the move with one run on a `thingforge` fork of forge-ios. Pull requests from forks stay on GitHub's free runner. OrcaCore stays there too, because it's a quarter of our Mac minutes and nobody waits on its builds. Signing and release builds stay there until Blacksmith confirms two macOS facts in writing. If you'd rather not move the repos, Namespace works on your personal account; its catch is that it has no published spend cap.

**Why:** GitHub's free macOS runner for public repos is 3 cores, 7 GB of RAM and scarce ([GitHub-hosted runners](https://docs.github.com/en/actions/reference/runners/github-hosted-runners), fetched 2026-12-23). One forge-ios test job waited 603 s for a runner and then ran 2,224 s ([run 51282126164](https://github.com/h3ckman/forge-ios/actions/runs/51282126164)). The weekly full run's test job took 52.9 minutes, about two short of its 55-minute timeout ([run 50869965303](https://github.com/h3ckman/forge-ios/actions/runs/50869965303)). Alex (2026-12-23) wants a faster managed runner, no Macs we'd run ourselves, and fork pull requests kept off it.

**Decision:**
1. **One seam:** every Apple repo's Mac jobs run on `${{ vars.MAC_RUNNER || 'xcode-27' }}`, behind a fork guard, with Xcode chosen by version and a loud failure when it's missing. `MAC_RUNNER` replaces `APP_RUNNER`, `CORE_RUNNER` and `MACOS_RUNNER`. Unset, everything runs on GitHub's free runner, as today.
2. **The vendor:** Blacksmith, label `blacksmith-6vcpu-macos-27`, set once as an organization variable on `thingforge`, its App installed for selected repositories only, with a $200 monthly spend limit in block mode and alerts at 50% and 80%. The measured volume and what it costs are in the plan's section 6.
3. **What moves:** forge-ios, SlicerKit and sampo-3d's trusted Mac jobs; forge-ios's run on each pull request last, after the CI-budget work ([h3ckman/forge#377](https://github.com/h3ckman/forge/issues/377)) cuts it. OrcaCore pins `MAC_RUNNER` to GitHub's free `macos-26` in its own repository variables. forge-ios's `testflight` job runs on GitHub's runner, in a `testflight` environment that needs Alex's approval, and so do the release builds (SlicerKit's engine and DocC, sampo-3d's `binaries`) when `release.yml` calls them, until Blacksmith confirms in writing a fresh VM per macOS job and how long it keeps job data and logs.
4. **Forks never reach it:** the guard in `runs-on`; "Require approval for all external contributors" on every public repo; no secrets in fork runs (GitHub's rule); and the spend limit as the backstop.
5. **Order:** the trial on a `thingforge` fork; then Alex decides the move; then the move, the seam (Kit 1.6) and forge-ios first; then SlicerKit and sampo-3d.

**Alternatives:**

| Option | Why not chosen |
|---|---|
| Namespace on `h3ckman`, the personal account ($0.06 to $0.09 a minute; no move) | The fallback. It publishes the same Xcode 27.2 and iOS 27.2 (24B8117), on a macOS 26 host, but no spend cap in its docs, its GitHub App wants repository Administration (read and write) |
| GitHub's larger runners (`xcode-27-xlarge`, M2 Pro, $0.102 a minute) | Its docs set them up only for organizations and enterprises, through runner groups; older, smaller hardware at a higher price |
| Today: GitHub's free `xcode-27` | Free, but the queue and 3 cores stay |
| WarpBuild, Depot | Organizations only, like Blacksmith, and not checked further |
| Cirrus Runners | Took no new customers from 2026-04-07 ([cirruslabs.org](https://cirruslabs.org/)) |

**Consequences:**
- **A monthly bill,** about $60 to $230 at the trial's 2.3×, capped at $200, so a heavy month blocks unless the cap is raised; the weekly report watches spend and jobs that fail before their first step (the runner offline or blocked).
- **The move to `thingforge`** touches every Forge repo: package URLs, the kit's owner checks, `track.py`, the Project and the kit's release app. The plan lists what moves and what doesn't. It also gives organization variables, secrets and the merge queue [D-67](D-67-one-layer-into-main.md) mentions.
- **Lock-in stays low:** standard `actions/cache`, no vendor actions; switching vendor is one variable, plus that vendor's spend limit, alerts and the weekly report's spend check. The move to `thingforge` is the hard part to undo once old names are retired.
- **Snapshots** may need recording once on the new runner, if the trial shows they draw differently.
- **Revisit** after a month of bills, if spend hits the cap twice, or if Blacksmith's macOS image falls behind GitHub's Xcode.

Raised in [h3ckman/forge#376](https://github.com/h3ckman/forge/issues/376). Related: [D-23](D-23-license-boundaries.md), [D-24](D-24-positioning.md), [D-38](D-38-a-commercial-path-for-the-apps.md), [D-66](D-66-kit-releases-pinned-in-every-repo.md).
