# Your Mac as an optional GitHub runner

_Status: written, not set up yet ([plan](../plans/local-mac-runner.md), [h3ckman/forge#376](https://github.com/h3ckman/forge/issues/376))._

When GitHub has no free Mac, this runs one chosen Mac job on Alex's Mac. It's off unless someone starts it, it does one job, and then it's off again. The decision: [D-70](../decisions/D-70-mac-ci-for-releases-weekly-and-dispatch.md). The scripts: `tools/mac-runner/`.

## Use it
Alex runs `start` and `stop`: they ask for his password, and `start` gets a one-hour registration token from GitHub, which is never shown or saved. Run them from forge's folder, in a terminal.

Start one job, on `main` or with `--ref <branch>`:
```bash
./tools/mac-runner/mac_runner.py start SlicerKit core
```
Turn it off early:
```bash
./tools/mac-runner/mac_runner.py stop SlicerKit
```
See whether it's on:
```bash
./tools/mac-runner/mac_runner.py status SlicerKit
```
Check that every job in the repo's own workflows asks for one of GitHub's runners, or for the one-time label a start gives it. It fails on anything it can't read, and names the workflows of other repos it didn't read:
```bash
./tools/mac-runner/mac_runner.py check SlicerKit
```
- **Keep the lid open** and the Mac plugged in until the job ends.
- **It refuses to start** with under 20 GB free, when a hand-started run on that branch isn't finished (it would cancel it), when `check` finds a problem, or when one of this Mac's own checks fails (below).
- **It stops a job after 45 minutes,** or as soon as the network block is gone.
- **It gives up** after 10 minutes without a job, and prints the command that drops the waiting run.
- **It can't take over a canceled weekly run.** It starts the same job again, as a new run.

## Set it up, or take it away
Alex's steps, once, from a clean, up-to-date `main`, since these scripts run as root. Set up:
```bash
sudo ./tools/mac-runner/setup.sh
```
Take it all away. Run `stop` first; `--remove` refuses while a job runs, goes on past a step that fails, and lists anything left:
```bash
sudo ./tools/mac-runner/setup.sh --remove
```
`setup.sh` changes three things on the Mac:
1. It downloads GitHub's runner, the version `config.json` pins, and checks its size and checksum.
2. It makes a hidden account, `_forgerunner`, with its home in `/var/forge-runner`.
3. It puts the scripts in `/usr/local/libexec/forge-mac-runner`, where only an administrator can change them.

**What may stay for good:** macOS gives every account a temporary folder under `/private/var/folders`, and protects it so that even an administrator may not be able to delete it. After `--remove`, the runner account's folder may still be there, with up to four folders in it (`0`, `C`, `T` and `X`). They're empty, except that macOS may keep protected folders of its own in `0` and `C`, such as `com.apple.nsurlsessiond`. Set-up says this before it makes anything, `--remove` names whatever stayed, and neither stops a later set-up.

Then it runs the checks every start runs, lists every one that fails, and undoes everything if any did. If the account can read or enter Alex's home folder, it says so; closing the folder to other accounts is Alex's step.

It registers nothing with GitHub, and nothing starts at login.

**Updating:** GitHub stops giving jobs to a runner more than 63 days behind a new version ([self-hosted runners](https://docs.github.com/en/actions/reference/runners/self-hosted-runners)). Change the version, address, size and checksum in `config.json`, then remove and set up again. The same goes after any change to the scripts; `start` says so.

## The first time
1. Turn the VPN off: one that changes the firewall can hide the block.
2. Turn the printer off, and leave it off until the after-job test below is done.
3. Copy a harmless word. The clipboard check can't tell an empty clipboard from one it can't read.
4. Note the firewall's state, and compare it after set-up and after the first job. The `Status` line should be the same:
```bash
sudo pfctl -s info
```
5. Run set-up from Apple's Terminal app, and read what its checks print. If macOS asks whether Terminal may administer your computer, click Allow: after a Deny, set-up can make the account but can't delete it.
6. During a first job, press Ctrl-C once; during another, run `stop` from a second window. `status` should say `off` each time.
7. Do the after-job test: can a request that a job leaves behind arrive once the block is gone?
   - A SlicerKit session makes a test branch whose `core` job asks for a background download from port 47102 on this Mac's home-network address.
   - Before starting that branch, listen on the port in a second window, and leave it open until an hour after the job:
```bash
nc -k -l 47102
```
   - Nothing printed: no request arrived in that hour. Anything printed: start no more jobs, and leave the printer off until that's fixed.

## What keeps strangers out
The repos are public, and GitHub advises against this kind of runner for public repos, because a pull request can carry its own workflow ([secure use](https://docs.github.com/en/actions/reference/security/secure-use)). So:
1. **Off by default,** and one job per start.
2. **A random label for each start.** It's visible on the run's public page while the job waits, so it isn't the only lock.
3. **The gate:** before the first step, it checks the run's number, repo and trigger against the run just started by hand, and kills any other job.
4. **A separate account,** outside Alex's login session: the job is a temporary launchd job of the system, not of the desktop.
5. **A network block:** while a job runs, the account can reach public IPv4 addresses only. This Mac's own services, the home network (the printer too), Tailscale and all of IPv6 are blocked. macOS's background-download service (`_nsurlsessiond`), which a job might ask to carry a request, can't reach this Mac or private addresses in that time either. Its internet downloads go on, since Alex's apps use it too. The rules sit in a place of their own in the Mac's firewall (pf), which is on for that time, and they go away after the job without touching any other rule.
6. **Clearing up:** after every job, the account's processes, crontab and files go, in the shared folders too. If anything is left, the next start refuses. If a process is left, the block stays. Two things are passed over, because macOS keeps them:
   - the account's own temporary folder, when it's empty but for protected folders that macOS won't even describe. Each one is printed after the job;
   - other folders that macOS keeps closed even to an administrator, if they're someone else's and their permissions don't let others write, or if macOS won't describe them. An access list that lets others write isn't noticed, and nor can it be for a folder macOS won't describe.
7. **No secrets** but the run's own token, and no signing, TestFlight or release job.

**Checked at every start,** as the runner's account and before anything is registered; one failure stops it:
- it can neither read nor enter Alex's home folder;
- it runs in the system's session, not the desktop's, and reads nothing from the clipboard;
- it reaches github.com, but not test ports on this Mac, or the router if it has an open one; both answer an administrator at that moment;
- no request it sends with `nscurl`, directly or as a background download, arrives at the test ports;
- macOS doesn't carry a background download from github.com for this account. If it does, no job runs, since a job could leave one behind that runs after it, when the block is gone. No switch turns that off. If it doesn't, the start goes on and says that the background tries prove nothing: the block's rules name that service, but that wasn't tested. A try waits only about 10 seconds, so a later request would be missed;
- the block's rules are exactly the expected ones, and nothing is left from an earlier job.

**What's left:** a job can use the internet, and can read what every account on the Mac can, such as installed apps. The block goes by which account opened a connection, so of the macOS services that might act for the account, its rules name only the one for background downloads, and that hasn't been tested; looking up names isn't covered, and nor is a ping. If macOS is slow to carry a background download, the start's try misses it, and one that a job left behind could run after the block is gone. The after-job test above looks for that. It runs the branch's code and whatever that downloads, so start only branches you'd build yourself. If a flaw got a job past the gate, the separate account is what protects Alex's files.
