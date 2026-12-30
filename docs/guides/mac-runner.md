# Your Mac as an optional GitHub runner

_Status: written; not set up yet, and not tried in a real virtual Mac ([plan](../plans/local-mac-runner.md), [h3ckman/forge#376](https://github.com/h3ckman/forge/issues/376))._

When GitHub has no free Mac, this runs one chosen Mac job in a throwaway virtual Mac on Alex's Mac. It's off unless someone starts it. Each job gets a fresh copy of the same virtual Mac, and the copy is deleted afterwards. The decision: [D-70](../decisions/D-70-mac-ci-for-releases-weekly-and-dispatch.md). The scripts: `tools/mac-runner/`.

## Use it
Run these from forge's folder, in a terminal signed in to GitHub (`gh auth status`). None asks for a password.

Start one job, on `main` or with `--ref <branch>`:
```bash
./tools/mac-runner/mac_runner.py start SlicerKit core
```
End a run from another window, or delete what a crash left:
```bash
./tools/mac-runner/mac_runner.py stop SlicerKit
```
See which virtual Macs are here, and whether GitHub knows this Mac:
```bash
./tools/mac-runner/mac_runner.py status SlicerKit
```
Check the repo's workflows and this Mac:
```bash
./tools/mac-runner/mac_runner.py check SlicerKit
```
- **Keep the lid open** and the Mac plugged in and awake until the job ends.
- **It refuses to start** with under 20 GB free, while another run or `prepare` is going, when a hand-started run on that branch isn't finished (it would cancel it), or when `check` finds a problem.
- **The virtual Mac and its simulators are set to English only.** With the image's own 34 languages, iOS draws every line of text taller, and the app's pictures don't match.
- **It ends a job after 45 minutes,** or after 5 minutes without a sign of life from the virtual Mac.
- **It gives up** after 10 minutes without a job. Whenever it has no result, it prints the command that drops the waiting run.
- **Ctrl-C** ends the run and deletes the copy.
- **The result is GitHub's.** The runner's own log stays on this Mac; the command prints where.
- **It can't take over a canceled weekly run.** It starts the same job again, as a new run.

`check` says whether every job in the repo's own workflows asks for one of GitHub's runners, or for the one-time label a start gives it. It fails on anything it can't read, and names the workflows of other repos it didn't read. It also reports free disk space, the tools, the image, leftover copies, a newer version of GitHub's runner, and the prepared copy's age and commit.

## The app's build cache
`prepare` builds forge-ios's `main` once in a copy, with Xcode's own build cache on, and keeps that copy:
```bash
./tools/mac-runner/mac_runner.py prepare forge-ios
```
The app's jobs will start from copies of it, so they build less. A job can't change the kept one. Run it again when `main` has moved a lot; if it fails, the old one stays. Jobs for the app need a change to its workflow first ([plan](../plans/local-mac-runner.md), steps 6 and 7).

## Set it up, or take it away
Alex's step, once. It needs about 114 GB free, less what's already downloaded. It asks for his password once, for one file, and ends with "ready":
```bash
./tools/mac-runner/setup.sh
```
Take it all away. It first says what it will delete, and refuses while a run or a download is going:
```bash
./tools/mac-runner/setup.sh --remove
```
`config.json` pins every download by its fingerprint. What set-up puts on this Mac:

| What | Where |
|---|---|
| Tart, which runs virtual Macs, and GitHub's runner | `~/Library/Application Support/forge-mac-runner` |
| The virtual Mac's image, with Xcode 27.2: 94 GB, left out of Time Machine | `~/.tart` |
| Softnet, the filter that keeps a virtual Mac off the home network. It needs administrator rights, so it goes where only an administrator can change it | `/usr/local/libexec/forge-mac-runner` |

- **Network settings:** each run of Softnet changes one entry of this Mac's settings, about how long virtual machines keep an address. Set-up saves the entry first, and `--remove` puts it back.
- **If the image's download stops,** run set-up again and it goes on. Ctrl-C throws away what has arrived. So does any other Tart command except `clone`, and that includes `mac_runner.py`, until the download is whole.
- **The printer's address:** put it in the file `home-addresses` in the first folder, as `<address>|<port>`, one a line. Each run then checks that the virtual Mac can't reach it. Without the file it checks the router. It's a network detail, so never put it in git.
- Set-up registers nothing with GitHub, and nothing starts at login.

**Updating:** GitHub stops giving jobs to a runner more than 63 days behind a new version ([self-hosted runners](https://docs.github.com/en/actions/reference/runners/self-hosted-runners)). Change the version, address, size and fingerprint in `config.json`, then run `setup.sh` again. For a new Xcode, change the image's fingerprint and size the same way; the old image stays until `--remove`.

## What keeps strangers out
The repos are public, and GitHub advises against this kind of runner for public repos, because a pull request can carry its own workflow ([secure use](https://docs.github.com/en/actions/reference/security/secure-use)). So:
1. **Off by default,** and one job per start.
2. **A random label for each start.** It's visible on the run's public page while the job waits, so it isn't the only lock.
3. **The gate:** before the first step, it checks the run's number, repo and trigger against the run just started by hand, and kills any other job.
4. **A throwaway virtual Mac:** the job never touches the real Mac's files, accounts or clipboard. No folder is shared with it.
5. **The network:** Softnet works from outside the virtual Mac, so a job can't turn it off. It blocks the home network and this Mac, except for looking up names.
6. **No secrets** but GitHub's single-use pass for that one job, which is never printed, saved or put on a command line. Alex's GitHub login never goes in. No signing, TestFlight or release job runs here.

**Checked at every start,** before GitHub hears of it; one failure stops it:
- Softnet on this Mac is the pinned one, and only an administrator can change it;
- from inside the copy, the router and the addresses in `home-addresses` don't answer. Only addresses that answer this Mac count, and at least one must;
- nothing the copy sends reaches a test port on this Mac;
- github.com and the server that hands out jobs do answer;
- remote login and screen sharing are off in the copy, whose password is public.

**What's left:** a job can use the internet, as on GitHub's Macs, until its copy is deleted. It runs the branch's code and whatever that downloads, so start only branches you'd build yourself. We trust Cirrus Labs' image, which has macOS's app checks turned off; that's fine for one job on public code, and never for signing.
