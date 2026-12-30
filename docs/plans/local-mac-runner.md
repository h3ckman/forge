# Plan: a throwaway virtual Mac on this Mac, with its own build cache ([h3ckman/forge#376](https://github.com/h3ckman/forge/issues/376))

**Status:** in progress (started 2026-12-29); approved by Alex the same day ("Yes, build it"). Steps 1 and 3 are written, in [h3ckman/forge#425](https://github.com/h3ckman/forge/pull/425); nothing has run in a real copy yet · **Updated:** 2026-12-29

**Goal:** when GitHub has no free Mac, one command, without a password, runs one chosen Mac job in a fresh copy of a virtual Mac on Alex's Mac and deletes the copy, whatever happens. It's off the rest of the time, and no pull request's job can reach it ([D-70](../decisions/D-70-mac-ci-for-releases-weekly-and-dispatch.md)). How to use it: [`guides/mac-runner.md`](../guides/mac-runner.md).

## Context
GitHub's free Macs are often missing: the app's required test found none twice on 2026-12-29. The first design ran jobs on Alex's real Mac, in a locked-down hidden account. It needed a password for each run, about 650 lines of set-up and guard scripts, and still had a known gap (background downloads that outlive a job). Its set-up never finished, and nothing of it is installed.

Alex wants no Tuist ("I don't want to rely on their servers."): Xcode's own cache stays on this Mac.

The new design: each job runs in a fresh copy of a virtual Mac, and the copy is deleted afterwards. A job never touches the real Mac's files, accounts or processes, so most of the guard code goes away.

## The image
**`ghcr.io/cirruslabs/macos-golden-gate-xcode:27.2`**, pinned to its fingerprint `sha256:d7641b1d985fd53fbac071c663bf249007b9b387e16b7d576144588acb1d93f9` so it can't change under us.

- **Why 27.2 and not `latest`:** `latest` has Xcode 27.3. Our workflows and this Mac use 27.2.
- **Size:** 77 GB to download, 93.5 GB on disk (read from the registry on 2026-12-29). The disk inside it is 140 GB.
- **Already in it, by its recipe** (https://github.com/cirruslabs/macos-image-templates): macOS 27, Xcode 27.2 at the same path as on GitHub's Macs, Apple's Metal tools, simulators, Homebrew, automatic sign-in, administrator rights without a password, xcbeautify, and Tart's helper for running commands from outside.
- **Used as it is.** We don't slim it or keep a recipe of our own. One command makes a prepared copy of it for the app (see *The build cache*).
- **Not used from it:** its copy of GitHub's runner. The image dates from 2026-10-31, and GitHub wants a runner updated within 63 days of a new release (https://docs.github.com/en/actions/reference/runners/self-hosted-runners). We bring our own pinned one.
- **To check on the first start:** that its simulator is iOS 27.2, build 24B8117, the one the app's pictures were made with.
- **A new Xcode:** they publish an image soon after each release. We change the tag and fingerprint in `config.json`, download it, and delete the old one.

If it proves too big, their `macos-golden-gate-base` (33.7 GB to download, 40.5 GB on disk) plus this Mac's Xcode is the lighter way. It would mean keeping an image script of our own.

## How a run works
1. `./tools/mac-runner/mac_runner.py start SlicerKit core` (no password).
2. It checks first: a branch of our own repo, safe workflows, enough disk.
3. It copies the image, or the app's prepared copy (`tart clone`: takes space only for what the job writes) and starts the copy without a window, sound or shared clipboard, and with no folder of this Mac shared.
4. It waits until the copy's desktop is signed in and ready, up to 2 minutes, because simulator tests need a desktop session. Then it turns off remote login and screen sharing in the copy, whose password is public, and puts our pinned runner in.
5. It checks from inside the copy that the home network, the printer and this Mac can't be reached. It also checks that name lookups work and that GitHub answers, including `broker.actions.githubusercontent.com`, which hands out the jobs. If any check fails, it stops.
6. It starts the GitHub run with a one-time label and asks GitHub for a single-use runner pass ("just-in-time" config). Only that pass enters the copy, never on a command line; Alex's GitHub login never does.
7. The runner does one job and GitHub removes it. The command waits up to 30 seconds for GitHub to show the result, saves the runner's log on this Mac, and deletes the copy. If no job arrives, it removes the runner at GitHub before deleting the copy: GitHub refuses that when a job has just been handed over, and then the job goes on.

**The copy is always deleted:** after success, failure, Ctrl-C or the 45-minute limit. Every step before the job has its own time limit too. If the copy won't shut down, it's forced off and deleted anyway. The next start and `stop` delete any copy a crash left, found by its name. A copy counts as deleted only once `tart list` no longer shows it; otherwise the command ends with an error that names it.

**A frozen copy ends early.** Once a minute the command asks the copy for a sign of life. After 5 minutes without one it ends the run and says the copy froze, instead of waiting out the 45 minutes.

**A quiet exit isn't a success.** The result comes from GitHub, never from the runner's exit status. A runner that ends without having had a job is reported as a failure, with the likely cause (GitHub no longer accepts its version) and the fix.

## What we take from ephemerd
https://github.com/ephemerd/ephemerd (MIT) is a service with the same idea: a fresh copy of a Cirrus Labs image for each Mac job. We don't run it, but its bug reports show what goes wrong in practice.

| Its lesson | In our plan |
|---|---|
| A shutdown that hung left a 38 GB copy behind (`pkg/vm/macos_clones.go`) | The forced shutdown and the clean-up at the next start, above |
| A start that got stuck blocked every Mac job for 28 hours while it said it was healthy (https://github.com/ephemerd/ephemerd/issues/196) | A time limit on every step, and `status` lists the copies that really exist, not what the script remembers |
| GitHub stopped accepting its runner version; each runner ended with exit status 0 and no job, for about a day (`docs/arch/self-healing-runner.md`) | "A quiet exit isn't a success", and `check` warns when GitHub has a newer runner than ours |
| The old runner inside the image got used by mistake | Ours always replaces it |
| `ephemerd doctor` checks the machine | `check` also reports free disk, Tart, Softnet, the image's fingerprint and leftover copies |

**Why not ephemerd itself:**
- It's a service that starts with the Mac, runs as administrator, keeps a GitHub login on disk, and picks up any waiting job. Ours is off until one command starts one job, which matters for public repos.
- Its network block is set inside the copy, where a job has administrator rights and could turn it off, and it leaves the way to this Mac open. Softnet works from outside the copy.
- It downloads whatever `latest` is, where we pin a fingerprint.
- It's young: created 2026-04-04, version 0.3.0, nearly all by one person.

**Also not taken:** its shared download cache. *The build cache* says what we do instead.

## What we take from tartci
https://github.com/danielraffel/tartci (MIT) runs throwaway Tart copies for GitHub jobs on its author's own group of Macs. Studied on 2026-12-29: its docs, its list of known problems, and its code for starting, watching and deleting copies.

| Its lesson | In our plan |
|---|---|
| Softnet changes two network settings of the real Mac, both about how virtual machines get their addresses (they keep one for 10 minutes instead of a day). Nothing puts them back (`docs/reference.md`; confirmed in Softnet's `src/main.rs`) | `setup.sh` saves the settings file first, and `setup.sh --remove` restores it |
| Its Softnet copy belongs to the administrator, outside Homebrew, and is checked by fingerprint before it gets administrator rights (`docs/reference.md`) | `setup.sh` does it in that order, and each start checks the fingerprint again |
| A command sent over remote login isn't part of the signed-in desktop, so graphics fail (`guest-aqua-runner.sh`) | We use `tart exec`. The image starts its helper as part of the signed-in desktop, and step 4 of a run checks it |
| A frozen copy held its place for two hours (`docs/gotchas.md`) | "A frozen copy ends early", above |
| A wait meant to last 3 minutes ran for over an hour, because it counted tries and each try could hang (`docs/gotchas.md`) | Every wait has a deadline by the clock, and each try inside it has its own |
| A delete that failed quietly (`providers/tart-macos/runner.sh`) | A copy counts as deleted only once it's gone from the list |
| GitHub's website answered, but the runner stayed offline: its job server was blocked (`docs/gotchas.md`) | Step 5 of a run tests that server too |
| A job stopped halfway can leave broken files in the shared cache; its newer, optional mode gives jobs a read-only cache and keeps new files only from jobs that passed (`ccache-layer.lib.sh`) | Our jobs never write to the prepared cache at all |

**Why not tartci itself:**
- It's built to keep a group of Macs serving a queue all day: it watches GitHub for waiting jobs and shares host folders with the copies. It can also take a single job (`serve macos --once`), but that's whichever waiting job matches its labels. Ours takes only the run it just started.
- Its copies for GitHub's Mac jobs use Tart's normal network, which can reach this Mac. Softnet is for its Linux jobs with untrusted code, and optional for commands run by hand.
- It has nothing for Xcode's cache, and no code that runs the iPhone simulator (searched on 2026-12-29). Its images and cache are made for the author's own C++ project.
- It's large and changes daily: its script for Mac jobs alone is 243 KB. There are no releases, and nearly all of it is by one person.

We take ideas, not code. Anything copied later keeps its MIT notice.

## The build cache
**Xcode's own cache, kept in a prepared copy of the image on this Mac.** Apple documents it as an opt-in setting (https://developer.apple.com/documentation/xcode-release-notes/xcode-26-release-notes). It needs no account and no other company's server. Measured on this Mac on 2026-12-29: clean `build-for-testing` of the app with 8 jobs, packages already downloaded, one run each, other work running.

| Build | No cache | With the cache |
|---|---|---|
| `main`, cache still empty | 80 s | 77 s |
| `main` again | 80 s | **23 s** (every cacheable step reused) |
| The SlicerKit 0.8.0 pull request (66 files), after `main` | 75 s | **53 s** (82% reused) |

These times are from the real Mac. In a copy they aren't measured yet. The cache speeds up building only: running the app's tests took 11 to 35 minutes on GitHub's Macs, and it doesn't change that.

### How it works
1. `./tools/mac-runner/mac_runner.py prepare forge-ios` copies the image, takes the app's `main`, downloads its packages, builds it with the cache on, starts the simulator once, shuts down and keeps the result.
2. Each job of the app starts from a fresh copy of that. It can add to the cache in its own copy, which is deleted with it. **A job can never change the prepared copy,** so one bad job can't affect the next.
3. The workflow turns the cache on only where the prepared cache is present. On GitHub's Macs the build runs as it does today.
4. The build uses the same project and build folders as `prepare` did. On a small test package, the same folders reused 100% of the pieces, and a different build folder 81%.
5. **Refreshing it:** run `prepare` again when `main` has moved a lot. `check` shows its age and commit. A failed refresh keeps the old one, and a missing one means a slower build, never a failed job.

It takes little space: the cache was 1.1 to 1.3 GB and the packages 0.6 GB, on top of the image it shares its disk space with.

**Settings,** passed on the command line so the project doesn't change:
- `COMPILATION_CACHE_ENABLE_CACHING=YES`, with `COMPILATION_CACHE_CAS_PATH` naming the prepared cache's folder. Without that, the cache follows `-derivedDataPath`, which our workflow sets.
- `COMPILATION_CACHE_ENABLE_DIAGNOSTIC_REMARKS=YES` while measuring in step 7: it says which pieces were reused.
- `COMPILER_INDEX_STORE_ENABLE=NO`: skips search data for Xcode's editor, which a test job doesn't need. Kept only if step 7 shows it's faster.
- `SWIFT_ENABLE_PREFIX_MAPPING` isn't needed while the folders stay the same.

**Its size** is Xcode's job: by default it keeps the cache under half the free disk space (`CASOptions.swift` in https://github.com/swiftlang/swift-build). Never delete single files from it.

**Tidier output** comes from xcbeautify, a free tool that runs on the Mac itself. It's already on GitHub's Xcode 27 Macs and in the image. It shows errors and failed tests on the pull request. It must run after `first-failure.sh`, which reads the raw output.

**For the other repos:** SlicerKit's main tests use `swift test`, which this cache doesn't cover. Its two `xcodebuild` steps took 55 s together on GitHub's Mac, so it isn't worth it there now.

### What we looked at and left out
| Option | Why not |
|---|---|
| Tuist's shared cache and its build, test and flaky-test reports | They live on Tuist's servers. Running that server ourselves needs a paid Enterprise license and two databases (https://tuist.dev/en/docs/guides/server/self-host/server) |
| Tuist's rented Macs | Their servers too, and they need a GitHub organization |
| omni-cache, by Cirrus Labs (https://github.com/cirruslabs/omni-cache) | It holds nothing itself: it passes Xcode's cache to an S3 storage bucket. That's a cloud account, or a storage server we'd run on this Mac and open to the copies. Jobs would need its key and could write to the cache. Its code last changed on 2026-02-26, and a fix for a crash on Macs under heavy load is still waiting (https://github.com/cirruslabs/omni-cache/pull/40). Worth another look only if GitHub's Macs should share a cache |
| One cache folder on this Mac, shared with the copies (Alex's guide, 2026-12-29) | One bad job could leave something behind for the next, and read-only isn't a way out: with a read-only cache the build failed in our test. The cache is a memory-mapped database with file locks, and Tart has open reports of shared folders showing damaged files (https://github.com/openai/tart/issues/1271) and of the whole Mac crashing during runs without a window, cause not proven (https://github.com/openai/tart/issues/1308) |
| The guide's clean-up by file age | It deletes pieces the cache still lists. With a third of them deleted in our test, the build failed |
| Saving the cache and restoring it for each job | An engineer who works on it says it isn't designed for that, and to measure first (https://forums.swift.org/t/about-swift-shared-cache-across-machines/81850). The prepared copy needs no restoring |
| This cache in GitHub's own cache, to speed up GitHub's Macs too | Not now: the app's is full, 10.5 GB of a free 10. Look again once step 6 has cleared the duplicates |

**What we give up without Tuist:** faster builds on GitHub's Macs, and charts over time of slow and flaky tests. Xcode still writes a full report for each run.

## The other choices
| Question | Choice | Why |
|---|---|---|
| VM tool | Tart 2.43.0, used directly | Active (released 2026-12-10), and what these images are made for. Its license (FSL-1.1-ALv2, https://github.com/openai/tart/blob/main/LICENSE) allows internal use for free. We use it, never ship it |
| sand, Tartelet, ephemerd or tartci | None of them | sand and Tartelet keep a runner waiting for jobs all the time, on lasting labels. GitHub warns against self-hosted runners on public repos. Ours is off until one command starts one job. ephemerd and tartci: see above |
| Network | Softnet 0.26.0 (Tart's own filter). It blocks home networks by itself; we also block this Mac, except for name lookups: `--net-softnet-block="@host"` and `--net-softnet-allow="out proto udp @host port 53,out proto tcp @host port 53"` | Tart's normal network can reach the printer and this Mac's services. The exception is needed because Softnet tells each copy to look names up through this Mac: with it fully blocked, the copy couldn't find github.com |
| Backups | Tart's folder is left out of Time Machine | Otherwise a backup could include more than 90 GB that can be downloaded again |
| Password | Once, at set-up | Softnet needs administrator rights to start; it drops them straight away. Our copy goes in a folder only an administrator can change |
| Size of each copy | 8 of 14 cores, 16 of 36 GB of memory, one at a time | Leaves room to work meanwhile. Apple's license allows two extra copies of macOS per Mac, for development and testing (seen quoted, not read in Apple's own text yet) |
| Tart's own clean-up | Off (`TART_NO_AUTO_PRUNE`) | Otherwise Tart may delete older images when space is short |
| Tart's folder | Always `~/.tart`, whatever `TART_HOME` says | A folder on a disk that's unplugged could count as deleted |
| The printer's address | In the file `home-addresses` on this Mac, not in git | It's a network detail. Without it, a run tries only the router |

## Steps
| # | Step | Who | Done when | State |
|---|---|---|---|---|
| 1 | `setup.sh`: downloads the tools and the image below unless they're there, checks each fingerprint, installs Softnet, saves the network settings Softnet changes | Engineer writes, an outside reviewer checks it, then Alex runs it once with a password, before the merge | It ends with "ready"; `setup.sh --remove` takes everything away and restores those settings | written, in review |
| 2 | Try the image by hand: the commands of SlicerKit's main test job and of the app's test, in a copy, without GitHub | Engineer | Each passes on the virtual Mac's graphics, or the cause is known and the fix follows the picture rule below | waiting for the image |
| 3 | `mac_runner.py` on copies; the old account, firewall and clean-up code removed | Engineer, tests first | Tests cover: copy always deleted, also when it won't shut down or a step hangs; a delete that didn't work is an error; a frozen copy ends early; a job handed over at the last moment isn't cut off; a runner that had no job is a failure; network check fails closed; pass never printed; a pull request's job refused; `prepare` builds only `main`, a failed one keeps the old copy, and a job never writes to it | written, with stand-ins for the virtual Mac |
| 4 | An outside blind review, then Alex's yes to merge | Reviewer, Alex | Approved at the final version | not started |
| 5 | First real job: SlicerKit's main test job on GitHub's page | Director | Green, and no copy left; [h3ckman/forge#376](https://github.com/h3ckman/forge/issues/376) closes | not started |
| 6 | The app's workflow: the cache where it's present, tidier output, and the full GitHub cache fixed (the same packages saved several times) | Engineer in forge-ios, one pull request, after [h3ckman/forge-ios#499](https://github.com/h3ckman/forge-ios/pull/499) | GitHub's Mac passes as before; a test broken on purpose still fails the job and shows on the pull request | not started |
| 7 | The app's test (`App / required`'s steps) on this Mac, from the prepared copy | Engineer in forge-ios, same pull request | A run started by hand on a branch passes, picture tests included; build time with and without the cache is in the pull request | not started |

Steps 1 to 5 are in forge and steps 6 and 7 in forge-ios.

**Step 7's limit:** a run started by hand doesn't count as GitHub's required check, so Alex still merges with an admin command, now with a real GitHub run as proof. `APP_RUNNER` must never name this Mac: pull requests from strangers read it.

The app's current pull request (https://github.com/h3ckman/forge-ios/pull/499) doesn't wait for this. If Claude usage gets tight, the app goes first.

## Files
- **Kept and changed:** `tools/mac-runner/mac_runner.py` (the workflow checks, one-time label, `start`/`stop`/`status`/`check`, and the new `prepare`), `gate.sh`, `config.json`, `test_mac_runner.py`, `setup.sh`.
- **New:** `virtual_mac.py` (Tart, this Mac and one copy), `guest.sh` (the steps inside a copy), `prepare-forge-ios.sh` (the app's build for `prepare`), `test_setup.py`.
- **Deleted:** `session.sh`, `one-job.sh`, `firewall.conf`.
- **Docs:** `docs/plans/local-mac-runner.md`, `docs/guides/mac-runner.md`, D-70's and D-72's lines on this Mac.
- **forge-ios:** `.github/workflows/apple.yml`, its CI docs.
- **SlicerKit:** nothing; [h3ckman/SlicerKit#181](https://github.com/h3ckman/SlicerKit/pull/181) already lets a start name the runner.

## Downloads Alex's yes covers
| File | From | Size |
|---|---|---|
| The Xcode 27.2 image | ghcr.io/cirruslabs | 77 GB (93.5 GB on disk) |
| Tart 2.43.0 | github.com/openai/tart | 24 MB |
| Softnet 0.26.0 | github.com/openai/softnet | 7 MB |
| GitHub's runner 2.339.1 | github.com/actions/runner | 87 MB |

**Space:** about 130 GB free to start with: 93.5 for the image, an allowance of 15 for the prepared copy and a running job, 20 kept free for builds. This Mac had about 137 GB free on 2026-12-29; removing the two old SlicerKit worktrees adds about 29.

## What could still go wrong
- **Picture tests always use the virtual Mac's graphics** (Alex, 2026-12-29: "I want to always use virtual Mac's graphics."). GitHub's Macs are virtual machines too (https://docs.github.com/en/actions/reference/runners/github-hosted-runners), and the app's pictures have passed there. If they differ here, we fix it here, in this order, and never loosen the tests or send the job back to GitHub:
  1. Find the cause: another simulator build, screen size, or a picture that moves on its own.
  2. Turn on the image's Metal helper for the test command (https://github.com/cirruslabs/macos-image-templates#metal-capabilities). It's experimental and off by default. It also needs one setting on the real Mac, so Alex gets the command first.
  3. Record the differing pictures again in the virtual Mac, and check that they still pass on GitHub's Macs. Alex looks at them first.
- **We trust Cirrus Labs' image.** macOS's app checks (Gatekeeper) are off in it and its password is public. That's fine for a copy that lives for one job on public code. Never use it for signing, releases or private repos.
- **The network rules are read, not tried.** Softnet 0.26.0's code (`lib/proxy/vm.rs`) lets a copy send only IPv4 and drops IPv6, and lets a rule for one port win over a wider one (its own tests cover our case: one address blocked, port 53 open). Step 5 of a run still tests both, and stops if either is wrong.
- **Softnet changes two settings of this Mac,** about how virtual machines and Internet Sharing hand out network addresses. `setup.sh --remove` puts them back.
- **A job still has the internet,** as on GitHub's Macs. It could misuse that until its copy is deleted.
- **The Mac must be awake and signed in,** lid open.
- **The cache in a copy** hasn't been tried. Step 7 finds out. Without it the job still builds, only slower.

## How we'll know it's done
1. `python3 -m unittest discover tools/mac-runner` and `./scripts/check.sh` pass.
2. In a copy: SlicerKit's `swift test` and both simulator builds pass; the router, the printer and a test server on this Mac don't answer, over IPv4 or IPv6; name lookups work and github.com answers.
3. Kill the command halfway through a job: `status` names the leftover copy, and after `stop`, `tart list` shows only the image.
4. Two runs in a row: a file written by the first isn't there in the second.
5. SlicerKit's job is green on GitHub, started with the one command.
6. The app's test passes from the prepared copy and without one, and fails when a test is broken on purpose.
7. Two jobs in a row from one prepared copy: its fingerprint is the same before and after, and the second build reports reused pieces.
