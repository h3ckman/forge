# Plan: one command guard for every folder ([h3ckman/forge#217](https://github.com/h3ckman/forge/issues/217))

**Status:** proposed, waiting for Alex's pick (2026-12-17) · **Updated:** 2026-12-17

**Goal:** after the switch-over, every Claude Code session on this Mac runs the same `guard-bash`, in every folder. Forge's own checks run as a layer inside it, and the guard fails closed. Two copies of the guard can't drift, because there is only one. The design is [D-65](../decisions/D-65-one-command-guard-for-every-folder.md), and the research behind it is [`research/command-guards.md`](../research/command-guards.md).

## The gap table
Who covers each risk the research lists. "Today" means a Forge repo before the switch-over. "Other folders, B" means a folder outside the six repos after the switch-over as #214 has it, with no user-level guard. "Proposed" holds for every folder. Hook check numbers are `guard-bash`'s.

| Risk | Today (Forge repo) | Other folders, B | Proposed |
|---|---|---|---|
| `rm -rf` of home, `/` or a critical path | Claude Code's built-in rm check; sandbox; classifier | Same | Same (no new check) |
| `rm -rf` of another repo or worktree in `~/Development` | Classifier only: the sandbox allows writes in `~/Development` | Same | Same; a candidate if it ever goes wrong |
| Writes outside the project | Sandbox (except `excludedCommands`) | Same | Same |
| `reset --hard`, `checkout --`, `restore`, `stash drop`/`clear` over uncommitted work | Classifier only | Same | Alex's pick: a hook check that refuses them only when they'd discard changes |
| `git clean` | Ask rule | Ask rule | Ask rule |
| Force push with `-f`, `--force`, `+<ref>` | Ask rules; GitHub on `main` and shared branches | Ask rules; GitHub only where a ruleset exists | Same as today |
| Force push in a cluster (`-uf`); delete as `:<branch>` or `-d` | Hook check 7; GitHub | GitHub only where a ruleset exists | Hook check 7, every folder |
| Remote branch delete with `--delete` | Ask rule; GitHub on `main` | Ask rule | Ask rule |
| Pushes to `main`, merge methods | GitHub rulesets | GitHub, where set | GitHub |
| Mirror push, bare `git push`, pushes to `claude/` | Deny rules | Deny rules | Deny rules |
| Forced `git worktree remove` that loses commits | Hook check 6 | Nothing | Hook check 6, every folder |
| `git config` writes, `git -c`, `--config-env`, `GIT_*` (git runs a program) | Hook checks 3–5; deny rules for `git clone -c`/`--template` | Deny rules only | Hook checks 3–5, every folder |
| `gh pr merge --admin` past CI | Hook check 2; GitHub bypass for pull requests only | GitHub, where set | Hook check 2 in `h3ckman` repos |
| A build filling the disk | Hook check 1 | Nothing | Hook check 1, every folder |
| Scripts run from temp folders; a shell plus a path | Deny rules | Deny rules | Deny rules |
| `curl \| sh`, package publishes | Classifier | Classifier | Classifier; a candidate if it goes wrong |
| Secrets in commands or commits | gitleaks in the repo check; the sandbox hides credentials | The sandbox hides credentials | Same |
| Database and cloud deletes | Classifier; nothing reaches a database today | Same | Same |
| The guard missing, crashing or timing out | Opens: the user-level entry has no `onFailure`. #214's repo entry blocks a missing script but opens on a crash or timeout | Nothing to fail | Fails closed: `"onFailure": "block"` and `exit 2` inside |
| A project or session turns the guard off (`disableAllHooks`, a settings edit) | With #214: deny rules and `denyWrite` on main checkouts' settings; worktrees and folders outside `~/Development` are open | Nothing to turn off | Managed registration: nothing below it can turn it off |
| A mod approves what a hook refused | Possible: no managed settings (none installed) | Same | Closed by the managed file, if a hooks-only file counts (checked in step 2) |
| Evasion: `/usr/bin/git`, `sh -c`, interpreters, dynamic targets | The hook unwraps `sh -c` and `eval`; GitHub and the sandbox hold the rest | Deny rules only | Same as today: the guard stops mistakes, not a determined model |

## The options compared
| Option | What it checks | How it fails | Speed | Upkeep | Tested by | Fit with the switch-over |
|---|---|---|---|---|---|---|
| 1. Adopt cc-safety-net (MIT; dcg's rider and secguard's Commons Clause rule them out by D-23) | Broad generic set, no disk check, no Forge checks | Open by default; closed with an environment variable | Not measured; starts Node on every command | Upstream, through npm; pinned in `third_party/`; its rules refuse `branch -D` and `reset --hard`, which sessions use to clean up | Its own suites | Needs `guard-bash` beside it for Forge's checks: two guards |
| 2. A generic guard with a Forge layer: `guard-bash` reshaped (**recommended**) | Six generic checks everywhere; `--admin` in `h3ckman` repos; optionally the dirty-tree check | Closed | About 21 ms (10-run average, this Mac, 2026-12-17); no network on the common path | One script in forge, `test.sh` | `test.sh`, plus the corpus in step 4 | The repos drop it; one user-level copy |
| 3. Option A: user-level `guard-bash` that steps aside where a repo registers its own | Today's seven checks | Open at user level; #214's repo entry blocks only a missing script | About 21 ms | Two copies and a step-aside test | `test.sh` | #214 unchanged, plus a user copy |
| 4. Managed settings | A delivery level, not a guard: pairs with 1, 2 or 3 | Nothing below it can turn it off; a broken file stops Claude Code at startup | No change | `sudo` once per registration change | A manual check at install | Fits any option |
| 5. Option B: accept the loss | Deny and ask rules, the sandbox and the classifier only | n/a | n/a | None | n/a | #214 as it stands |

The recommendation is 2, delivered by 4. If Alex declines `sudo`, use 2 with user registration.

## What's generic and what's Forge's (D-64 layers)
| Check | Scope | Layer |
|---|---|---|
| Builds with under 20 GB free | Generic | Hook: reads the disk |
| `GIT_*` variables, `git -c`, `--config-env`, `git config` writes | Generic: git can run a program from config in any repo | Hook: needs a key list, which a deny rule can't carve out |
| Forced `worktree remove` losing commits | Generic | Hook: compares commits with the remotes and, on GitHub, merged PRs |
| Force-push clusters, `:<branch>` and `-d` deletes | Generic | Hook, beside the ask rules and GitHub |
| `--admin` only for docs-only squash merges | Forge's (`h3ckman` remotes) | Hook: reads the PR's files from GitHub |
| Branch names, bare `git push`, temp-folder scripts, mirror pushes | Alex's conventions on this Mac | Deny rules, already per user |
| `main`, shared branches, merge methods | Forge's | GitHub rulesets |
| Discarding uncommitted changes (if Alex picks it) | Generic | Hook: reads `git status` |

The Forge layer is a section of the one script, keyed on `origin`. It isn't a file read from the repo: a guard that runs in every folder never runs code a cloned repo supplies.

## Steps, in order
| # | Step | Issue | State |
|---|---|---|---|
| 1 | Reshape `guard-bash.sh` into a generic section and a Forge section, keyed on an `h3ckman` origin. Make it fail closed: a missing `jq` or unreadable input exits 2 with a reason, where it exits 0 today. Add the dirty-tree check if Alex picked it | forge#217 | not started |
| 2 | Registration: `tools/claude/managed-settings.json` holds the guard's one entry (`"onFailure": "block"`, timeout 20). `install.sh --managed` shows the diff, backs up any existing file, writes it with `sudo`, and validates it. Without `--managed`, the fragment registers the same entry at user level. `install.sh --check` reports both. Then confirm by hand that a mod can't approve a refused call | forge#217 | not started |
| 3 | The switch-over: `settings-hooks.json` drops the `PreToolUse` entry; `sync-check.sh` stops copying `guard-bash.sh` and lists repo copies to remove; `install.sh --switch-over` keeps `~/.claude/hooks/guard-bash.sh` and its registration. The guide's "Where each guard lives" and "The switch-over" follow | forge#217, after #214 merges | not started |
| 4 | Tests in `test.sh`: every false positive logged on [h3ckman/forge#202](https://github.com/h3ckman/forge/issues/202) as a case that passes; the research's incident commands, for the checks in scope, as cases that are refused; a liveness pass where every refused case must pass with the guard stubbed out; the script's own fail-closed cases; and a timing case that fails above 50 ms on average | forge#217 | not started |
| 5 | Docs: [`guides/claude-config.md`](../guides/claude-config.md), D-64's update line, D-65 to Decided, and its index row | forge#217 | not started |
| 6 | Alex installs, then runs the switch-over (#214's step 4). Check: in a session, rename the installed script, run a command and see it refused, then put the script back | forge#217 | not started |

Steps 1, 2 and 4 are one engineer's single PR; step 3 joins it once #214 has merged.

**With kit releases ([h3ckman/forge#220](https://github.com/h3ckman/forge/issues/220), D-66 as proposed):**
- The guard ships in the kit's release tag, and `install.sh` installs it from that tag, so it has the kit's version number.
- The repos' pinned kit files leave it out, since they carry no copy.
- D-66's check is a sandboxed `git switch` or `merge` that would cross changed kit files. It goes into this same script:
  - its `.claude/` paths in the generic section;
  - `scripts/check.sh` and `scripts/docs-check` in the Forge section.
- Whoever builds `guard-bash` builds it too, from D-66's spec.

**How each option changes #214's switch-over steps:**
- **2 with 4 (recommended):** step 2's repo block has no `guard-bash` entry, and the repos carry no copy of it. Step 4's `--switch-over` keeps the guard in `~/.claude/hooks/`. Before step 4, Alex runs `install.sh --managed` once. "Alex's decision, before step 4" is settled.
- **2 alone:** the same, without `--managed`; the fragment keeps the user-level entry, with `onFailure`.
- **1:** as 2, with cc-safety-net installed beside it and vendored first.
- **3:** #214's steps stand; `--switch-over` keeps the user copy and its registration, and the guard gains a step-aside test.
- **5:** #214's steps stand as written.

## Not now
- A shared policy file for Codex, Gemini CLI and git hooks. Codex's `prefix_rule` and Gemini's TOML rules are prefix matchers like Claude's deny rules, so the deny rules could be generated for them later. The state-aware checks would stay a hook.
- Checks for `curl | sh`, package publishes, `rm -rf` of a repo with unpushed work, and database deletes: none has gone wrong here (D-64's rule).

## How we'll know it's done
- `./tools/claude/test.sh` passes, with the corpus, liveness and timing cases.
- In a folder outside the six repos (ui-kit-toolkit, say), a forced `git worktree remove` of a worktree with an unpushed commit is refused.
- With the installed script renamed, a Bash command in any folder is refused.
- `/hooks` lists the guard once, from managed (or user) settings, and the other three hooks from project settings.
- `install.sh --check` reports nothing.
