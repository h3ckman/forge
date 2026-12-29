# Plan: Alex's Mac as an optional runner ([h3ckman/forge#376](https://github.com/h3ckman/forge/issues/376))

**Status:** in progress (started 2026-12-29); the second set-up ran every check, and only the one on background downloads failed; Alex accepted that gap the same day, so set-up runs again once this is on `main` · **Updated:** 2026-12-29

**Goal:** when GitHub has no free Mac, one command runs one chosen Mac job on Alex's Mac. It's off the rest of the time, and no pull request's job can reach it. Alex asked for it on 2026-12-29: "configure my local mac to be an optional github mac runner when set then we can settle some of these failed runs on the fly when we need to." That changes two earlier rulings, for an optional runner only ([D-70](../decisions/D-70-mac-ci-for-releases-weekly-and-dispatch.md), [D-72](../decisions/D-72-managed-mac-runner.md)). How to use it: [`guides/mac-runner.md`](../guides/mac-runner.md).

## Steps, in order
| # | Step | Where | State |
|---|---|---|---|
| 1 | The script, its gate, tests, this plan and the decisions | forge | done ([h3ckman/forge#422](https://github.com/h3ckman/forge/pull/422)) |
| 2 | A review by someone who didn't write it | forge | done for the first version and the fix to set-up; the accepted gap's change needs one |
| 3 | SlicerKit's change, below | SlicerKit, its own pull request | not started |
| 4 | Alex's yes, then he runs `setup.sh` | this Mac | tried twice on 2026-12-29: both stopped, and only an empty temporary folder that macOS keeps is left; again once the accepted gap is on `main` |
| 5 | One manual run of SlicerKit's `core` job on `main`: its tests on macOS, and the package and the sample built for the iOS Simulator | this Mac | not started |
| 6 | More jobs and repos, each in its own pull request | below | later |

## The choices
| Question | Choice | Why |
|---|---|---|
| How a job picks this Mac | An input on the manual start (`runner`), not a repository variable | A variable moves every job that reads it, weekly and release runs included, until someone unsets it. An input lasts for one run |
| The label | A new random one for each start, and none of GitHub's default labels | There's no lasting name for a stranger's workflow to ask for |
| Which run may use it | Only the run the command has just started, by its number; `gate.sh` checks before the first step | A pull request can edit its own copy of a workflow, so checks in the workflow files can't stop it |
| What a refusal does | It kills the runner's worker | A gate that only fails isn't enough: GitHub's runner still runs `if: always()` steps after it ([StepsRunner.cs, 2.339.1](https://github.com/actions/runner/blob/v2.339.1/src/Runner.Worker/StepsRunner.cs)) |
| Which account it runs as | A separate hidden one, `_forgerunner`, with no password or administrator rights | As Alex, a job could read what he can: his projects, documents, keys and signed-in tools |
| How the job is started | A temporary launchd job in the system's domain | `sudo -u` changes the account but can leave the job in Alex's login session, with the clipboard in reach |
| What it can reach | Public IPv4 addresses only, by temporary firewall rules for that account. The rules name macOS's background-download service too, which holds only while a job runs: a request a job leaves behind could run later, a gap Alex accepted on 2026-12-29 ([h3ckman/forge#376](https://github.com/h3ckman/forge/issues/376)) | A bad dependency could otherwise talk to the printer or to services on this Mac. If a build turns out to need localhost, we say so; we don't open it |
| How long it can run | 45 minutes, enforced on this Mac | With the network down, GitHub can't stop it |
| What stays afterwards | Nothing of the job's: the account's processes and files are cleared, and the next start refuses if anything is left. The empty temporary folder macOS makes for the account may stay, since macOS protects it ([the guide](../guides/mac-runner.md), *Set it up, or take it away*) | GitHub leaves cleaning a reused machine to its owner ([self-hosted runners](https://docs.github.com/en/actions/reference/runners/self-hosted-runners)) |

## What's different from GitHub's Macs
- **Xcode** is at `/Applications/Xcode.app`, not `/Applications/Xcode_27.2.app`. It's the same version, 27.2 (27B52).
- **No `sudo`.** Every Mac job in SlicerKit runs `sudo xcode-select`, which fails here.
- **No Rust or Homebrew tools** in the runner's account, so the `gpu` and `native` jobs and the engine builds don't run here yet.
- **Simulators:** only iOS 27.2 (24B8117) is installed. `core` builds for the simulator and doesn't start one; tests that start one are unproven in an account nobody is signed in to.
- **No caches:** every job starts clean.
- **Sleep:** the Mac is kept awake during a job, but closing the lid still puts it to sleep.

## Changes in other repos
- **SlicerKit, `apple.yml`, needed for step 5:**
  - a `runner` input (text, empty by default) under `workflow_dispatch` only, never under `workflow_call`;
  - `runs-on: ${{ inputs.runner || vars.CORE_RUNNER || 'xcode-27' }}` on `core`;
  - `sudo xcode-select` skipped when the wanted Xcode version is already selected;
  - the "No self-hosted runners" line in `docs/ci.md`.
- **sampo-3d, OrcaCore and PrusaCore, later:** the same, once their Rust and build tools have a safe way into the runner's account.
- **forge-ios: not planned.** Its pull request job reads `APP_RUNNER`, so that variable must never name this Mac.

## How we'll know it's done
- With no `runner` input, every workflow runs where it does today.
- `mac_runner.py start SlicerKit core` turns it on for one job, and it goes off by itself; `stop` turns it off early.
- One SlicerKit `core` run has passed on this Mac.
- `mac_runner.py check SlicerKit` passes, and the gate's tests show that a pull request's job is ended before its first step.
