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
Check that no pull request's job can reach it:
```bash
./tools/mac-runner/mac_runner.py check SlicerKit
```
- **Keep the lid open** and the Mac plugged in until the job ends.
- **It refuses to start** with under 20 GB free, when a hand-started run on that branch isn't finished (it would cancel it), or when the check fails.
- **It gives up** after 10 minutes without a job, and prints the command that drops the waiting run.
- **It can't take over a canceled weekly run.** It starts the same job again, as a new run.

## Set it up, or take it away
Alex's steps, once. Set up:
```bash
sudo ./tools/mac-runner/setup.sh
```
Take it all away:
```bash
sudo ./tools/mac-runner/setup.sh --remove
```
`setup.sh` changes three things on the Mac:
1. It downloads GitHub's runner, the version `config.json` pins, and checks its size and checksum.
2. It makes a hidden account, `_forgerunner`, with its home in `/var/forge-runner`. It stops, and undoes what it did, if that account could read Alex's folders.
3. It puts the scripts in `/usr/local/libexec/forge-mac-runner`, where only an administrator can change them.

It registers nothing with GitHub, and nothing starts at login.

**Updating:** GitHub stops giving jobs to a runner more than 63 days behind a new version ([self-hosted runners](https://docs.github.com/en/actions/reference/runners/self-hosted-runners)). Change the version, address, size and checksum in `config.json`, then remove and set up again. The same goes after any change to the scripts; `start` says so.

## What keeps strangers out
The repos are public, and GitHub advises against this kind of runner for public repos, because a pull request can carry its own workflow ([secure use](https://docs.github.com/en/actions/reference/security/secure-use)). So:
1. **Off by default,** and one job per start.
2. **A random label for each start.** It's visible on the run's public page while the job waits, so it isn't the only lock.
3. **The gate:** before the first step, it checks the run's number, repo and trigger against the run just started by hand, and kills any other job.
4. **A separate account,** cleared after every job.
5. **No secrets** but the run's own token, and no signing, TestFlight or release job.

**What's left:** a job can use the network, and can read what every account on the Mac can, such as installed apps. It runs the branch's code and whatever that downloads, so start only branches you'd build yourself. If a flaw got a job past the gate, the separate account is what protects Alex's files.
