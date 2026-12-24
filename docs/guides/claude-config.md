# Claude Code's hooks, rules and the repo check

How the safeguards around Claude Code sessions work in the Forge repos, how to change and install them, and how to answer a hook's denial. The rule for what goes where is [D-64](../decisions/D-64-checks-live-in-the-layer-that-fits.md); the files are in [`tools/claude/`](../../tools/claude/README.md).

## The layers
Each check sits in the layer that fits it. CI is the authority; the local layers give feedback sooner and save CI runs.

| Layer | Where | Runs for | When | What belongs there |
|---|---|---|---|---|
| Repo settings | GitHub | every PR | at merge | Squash merges only, titled with the PR title; merged branches deleted; auto-merge ([`github.md`](github.md)) |
| CI | GitHub Actions | every author | Linux on PRs and pushes; the Mac on releases, weekly and dispatch (D-70) | Required checks nobody can skip |
| Git hooks | each repo's `.githooks/`, on through `core.hooksPath` | everyone who commits | commit | `pre-commit` runs `scripts/check.sh --staged`: seconds, not minutes |
| The repo check | each repo's `scripts/check.sh` and its layer, `scripts/check.repo.sh` | people, the git hook, the Stop hook | on demand | What a change must pass: docs, secrets, parse checks, builds, the repo's quick tests |
| Claude Code hooks | `tools/claude/hooks/`: `guard-bash` installed once for the user (D-65), the others copied into each repo's `.claude/hooks/` by a kit release | Claude only | tool events | Command hygiene, workflow lint, the repo check before finishing, setup at session start |
| Settings | `tools/claude/settings-fragment.json`, merged into `~/.claude/settings.json` with `guard-bash`'s registration; `settings-hooks.json`, the other hooks' registration, in each repo's `.claude/settings.json` | Claude on this Mac | always | What can run at all: the sandbox, permissions, the hooks' registration |
| Rules | `tools/claude/rules/`, copied into each repo's `.agents/rules/` by a kit release, with `.claude/rules/` linking to them | every agent; Claude through the links | every session | Anything that needs judgment |
| Agents and skills | `tools/claude/agents/` and `skills/`, copied into each repo's `.claude/` | Claude | when a session calls them | The read-only role agents, and the steps a parent repeats: starting a child, checking its hand-back |

**The rules,** each loaded by every session in a Forge repo: `coordinating-sessions.md` (roles, limits), `worktrees-branches-prs.md`, `sandbox-and-commands.md`, `plan-and-docs-passes.md`, `files-and-output.md`, and since kit 1.4 `dependencies.md` (pins are flags; new dependencies start current) and `ci.md` (the Mac CI model of D-70, one Xcode, waiting on CI, four workflow files). One more, `engineering.md` (how we build code, and D-38's open door to selling), loads only when a session reads source files or manifests (its `paths:` frontmatter). Each says a fact once; `test.sh` holds each to 59 lines, `files-and-output.md` to 30 and `coordinating-sessions.md` to 3,596 bytes, and the detail and reasons live here. What each session loads, file by file, was measured on 2026-12-23 ([the prompt audit](../reports/2026-12-23-prompt-audit.md)).

**Where they live** (since kit 1.6, h3ckman/forge#386): each repo's `.agents/rules/`, which its `AGENTS.md` names for every agent. Claude Code reads nothing under `.agents/` itself ([memory](https://code.claude.com/docs/en/memory), "When Claude Code reads AGENTS.md"), so each `.claude/rules/<name>.md` is a link to `../../.agents/rules/<name>.md`. The link stays inside the checkout, so it isn't an external import that needs approval, and `engineering.md`'s `paths:` still load through it. A clone with `core.symlinks` off (Windows) gets each link as a one-line text file; the `kit` check names it.

**The instructions:** each repo's `AGENTS.md`, for every agent, and `CLAUDE.md` as the one line `@AGENTS.md`, which loads it in every Claude Code version and session ([DOC-14](../conventions/docs.md)). Instructions change only in `AGENTS.md`.

Until the switch-over ("The switch-over" below), `install.sh` also installs the hooks, rules, agents and skills in `~/.claude`, and the settings fragment registers the hooks there.

**Copies in each repo.** Every Forge repo carries the shared rules (in `.agents/rules/`, linked from `.claude/rules/`), the role agents, the hook scripts but `guard-bash` and the kit's skills (`start-child`, `child-handback`, `track-work`, `docs-lookup`, `merge-slice`, `kit-release`, `debugging`; the list is `sync-check.sh`'s) in its own `.claude/`, so a fresh clone has them, pinned to a kit release ("Releases" below). A repo's own files in those folders, such as forge-ios's `mockups` skill, are left alone. forge carries copies too, so a change in `tools/claude/` reaches its own sessions only in a release.

**Repo-only skills** (such as forge-ios's `mockups`) live in that repo's `.claude/skills/`. Edit them with the Edit and Write tools in a worktree and land them by PR: shell commands can't write there, and `sync-check` leaves them alone.

Until the switch-over, the installed copies in `~/.claude/` still run too, so a session loads the shared rules twice: once from `~/.claude/rules/` and once from the repo. Where a skill exists in both places, the installed one wins ([skills](https://code.claude.com/docs/en/skills), "Resolve skills that share a name"). Desktop worktree sessions read skills, agents, hooks and settings from the main checkout, and `CLAUDE.md` and `.claude/rules/` from the worktree ([worktrees](https://code.claude.com/docs/en/worktrees)).

## The repo check
Every repo has `scripts/check.sh`, a copy of forge's `tools/claude/check.sh`. It works out what applies from the files present, so a repo with no `gradlew` never runs a Gradle step.

```bash
scripts/check.sh                  # the whole branch against origin's default branch: what the Stop hook runs
scripts/check.sh --staged         # what's staged, fast checks only: what the pre-commit hook runs
scripts/check.sh --all            # every file, for instance after changing the check
scripts/check.sh --only docs,json # some checks, by name
scripts/check.sh --skip xcode     # leave some out
```

**The checks:** `docs` (the docs check from the kit release, `scripts/docs-check/`, or in forge its source, `tools/docs/`, in repos with `docs/README.md`; with neither it fails and names the fix), `kit` (the kit's copies match `.claude/kit.json`, offline, and each rule's link is that link to a file that's there; a note until the first release brings the file; and neither the committed `.claude/settings.json` nor the main checkout's `.claude/settings.local.json` sets `disableAllHooks: true`, which would turn off every hook, `guard-bash` included), `licenses` (`third-party.json` against what the repo tracks, [`licenses.md`](licenses.md): from the docs check's files, it runs with the fast checks and under `--staged`, and whenever `kit` runs; without a `third-party.json` its findings warn until kit 2.0.0; it fails, never skips, when `python3` is missing), `secrets` (gitleaks), `json`, `shell` (`bash -n` and shellcheck's errors), `workflows` (actionlint), `python` (parse only), `swift` (`swift build` per changed package), `xcode` (each shared scheme named after the app it builds, in a project at the root; inside the sandbox, a failure whose every error line is a package clone or fetch, the Metal toolchain or "Operation not permitted" is a `skip` line with its reason; warnings don't count, and any other error still fails, and `check-before-stop` builds it outside), `rust` (`cargo check` per changed workspace) and `gradle`. A check whose tool isn't installed says so and is skipped. `--staged` runs only docs, kit, licenses, secrets and the parse checks, on the staged copies of the files.

**Builds reuse the session's build.** The `xcode` check builds where Xcode last built this checkout's project: of the DerivedData folders whose `info.plist` names it (even one a session chose with `-derivedDataPath`), the one whose build log changed last. It falls back to Xcode's default folder. It builds only when files outside the repo's tooling folders changed, and it skips with a note while an `xcodebuild` for the same checkout is running, such as a session's test run, rather than wait on its locked build database.

**The layer,** `scripts/check.repo.sh`, is optional. The base sources it, so it sets variables and defines `repo_checks()`, which runs last except with `--staged`. [`check.repo.example.sh`](../../tools/claude/check.repo.example.sh) shows each variable and helper.

| Repo | Its layer |
|---|---|
| forge | `tools/claude/test.sh` when `tools/claude/` changed; the release-notes tests; the spec check when `jsonschema` is installed |
| forge-ios | the test simulator and `ARCHS=arm64`, so the check reuses the session's builds |
| SlicerKit | `swift test` for the core; `cargo clippy` and `cargo test` for its own engine |
| sampo-3d | `cargo clippy` and `cargo test` |
| forge-android, OrcaCore, forge-business | none |

**How long it takes** (measured when each repo got its check; cold means no build to reuse):

| Repo | Cold | Warm |
|---|---|---|
| forge | n/a (no builds) | about 10 s with `tools/claude/` changed |

**The cheap checks**, not a full build (`--only docs,kit,secrets,json,shell,workflows,python --all`: no builds, and in CI the same checks run on a pull request's changes; measured on Alex's Mac on Kit 1.6's branches, 2026-12-24):

| Repo | Cold | Warm |
|---|---|---|
| forge | 7.0 s (734 files) | 7.2 s |
| SlicerKit | 2.5 s (380 files) | 2.3 s |
| sampo-3d | 2.43 s (641 files) | 2.39 s |
| forge-android | 1.89 s | 1.82 s |
| OrcaCore | 1.06 s | 0.82 s (`./scripts/check.sh` in its default mode, which builds nothing there; `--all` fails only on upstream's `build_orca.yml`) |

## The hooks
| Hook | Event | What it does |
|---|---|---|
| `guard-bash` | before each shell command, in every folder | One guard for every folder (D-65), registered once in user settings, or in managed settings with `install.sh --managed`, with `"onFailure": "block"` ("Where `guard-bash` is registered" below). It refuses, with the fix. **Generic, every folder:** (1) a build (`xcodebuild`, `swift build`/`test`/`run`/`package`, `/usr/bin/swift`, `xcrun xcodebuild`, `xcrun swift`, `cargo build`…, `./gradlew`, `make`, `cmake --build`, `scripts/check.sh`) with under 20 GB free; (2) a `GIT_*` variable set for a command or exported; (3) `git --config-env`, or `git -c` with a key outside check 4's list; (4) a `git config` write to any key but `user.name`, `user.email`, `pull.rebase`, `pull.ff`, `push.default`, `push.autoSetupRemote`, `init.defaultBranch`, `branch.<name>.remote`, `branch.<name>.merge`, `core.autocrlf` and `fetch.prune`; (5) a forced `git worktree remove` that would lose commits on no remote and in no merged PR; (6) a force push in a cluster (`-uf`), a delete written `:<branch>` or `-d`, or `--mirror` by a prefix (`--m`); (7) **the crossing:** a `git switch`, `checkout`, `merge`, `rebase` or `reset` run inside the sandbox whose target changes a file the sandbox won't write (for a merge, a file the target changed since the merge base that differs from HEAD): `.claude/agents`, `hooks`, `skills` or `settings*.json` in every repo; `.githooks/`, `scripts/check.sh`, `scripts/check.repo.sh` and `scripts/docs-check/` in any repo under `~/Development`; `.mcp.json`, `tools/github/` and `tools/claude/` in a main checkout. Fix: re-run it with the sandbox off (`dangerouslyDisableSandbox: true`), or ask Alex; (8) **uncommitted work:** `git reset --hard`, `git checkout -f` or `git switch -f`/`--discard-changes` on a dirty tree, `git checkout [<ref>] -- <path>` or `git restore` of paths with changes (`restore --staged` alone passes, and so does `checkout` or `restore` with `--ours` or `--theirs` when every path is unmerged), and `git stash drop`/`clear` of an entry whose changes the tree doesn't hold, except a session's own scratch entry, whose message starts `scratch:<worktree folder name>:` for the worktree the session works in (never a `git -C` target). Fix: commit, or park throwaway edits with `git stash push -m "scratch:<worktree folder name>: <why>" -- <paths>`, read the entry's `stash@{n}` with `git stash list` just before, and drop it by that (git refuses a SHA), or ask the parent; (10) **a worktree remove without the sandbox off:** remove a worktree with `finish-worktree.sh` ("The roles kit" below); a raw `git worktree remove` (or `git -C <path> worktree remove`) must run with the sandbox off (`dangerouslyDisableSandbox: true`), and `guard-bash` refuses it otherwise. Numbered after 9 so the older checks keep their numbers; (11) **skipping the git hooks:** `git commit --no-verify` or `-n` (in a cluster too, `-an`), and `git push --no-verify`. Fix: fix what the check reports; (12) **`gh` or `track.py` that isn't one plain command** (after a `cd`, a `VAR=value`, `command` or a path to `gh`, or with a pipe, chain or redirect after it), unless the call runs with the sandbox off: only the plain form matches the sandbox's `excludedCommands`, and inside the sandbox `gh` can't read its login. Fix: run it plain, or with the sandbox off; (13) **an option that names a program git runs** (`--upload-pack`, `--receive-pack`, `--exec`, by any prefix git takes, and `clone -u`, in a short-option cluster too) on the git commands that run outside the sandbox (`fetch`, `pull`, `push`, `ls-remote`, `clone`, `remote`), and `git archive --exec`, which runs one inside it. Nothing after `--` counts, and a word is skipped as an option's value only where that subcommand's option takes the next word (such as `-o`, `clone -b`, `fetch -j`); git's global `--attr-source` takes the next word too. Fix: drop the option and use the remote's own, or ask Alex; (14) **`git clone -c`/`--config` with a key outside check 4's list, and `--template` on `clone` or `init`**, by any prefix git takes (`--co`, `--te`, `init --t`) and in a short-option cluster (`-qc<key=value>`): the key or the template's hooks set what the new repo runs; (15) **a command named by a variable or substitution** (`$G config`, `$(which git) config`, `"$(which git)" -c <key>=…`, `git -C $(pwd) push`) followed by a subcommand or option the git checks read: it may be git, unchecked. Fix: write `git` by name, and quote a substitution among its arguments (`git -C "$(pwd)" …`); (16) **a zsh glob qualifier that runs code**, `*(e:…:)`, `*(+func)` or `oe:…:`. Fix: list the files another way. These fifteen are generic, for every folder. **Forge, for `h3ckman` repos:** (9) `gh pr merge --admin` unless it's a squash merge of a docs-only PR, keyed on the PR's repo (`--repo`/`-R`, `GH_REPO`, a PR URL, else the folder's `origin`), from any folder. It reads commands by their leading words (h3ckman/forge#206), skipping leading shell keywords (`if`, `then`, `do`, `{` …) as it skips wrappers: the line is split at `;`, `&&`, `\|\|`, `\|`, `&`, parentheses, backticks and newlines outside quotes, assignments, leading redirections (`>/dev/null git …`, `2>&1 git …`) and wrappers named by any path (`/usr/bin/env`), with their options and values (`env -P <dir>`, `timeout -s KILL 5`) and `env -S`'s text read in its place, are skipped by a wrapper reader that `agent-guard` holds an identical copy of (h3ckman/forge#298), heredoc bodies are dropped, the bodies of `bash -c` and `eval` are checked as commands, git's dashed form (`git-config`, `libexec/git-core/git-push`) is read as `git <subcommand>`, and what follows a closing parenthesis or backtick is read as a command of its own (check 15). Text run later or elsewhere isn't followed: `$(…)` inside double quotes, `find -exec`, `xargs sh -c`, a heredoc fed to a shell, a script file (h3ckman/forge#199). After a `cd`, checks 7 and 8 read the folder the `cd` names; after one they can't follow, check 8's commands are refused. It fails closed: bad input, a missing `jq` or an internal error exits 2. Where each of the old checks went is in "Where each guard lives" below |

| `lint-workflows` | after an Edit or Write | actionlint on an edited GitHub workflow, its errors sent back to Claude |
| `check-before-stop` | before a session finishes | `scripts/check.sh`, when something other than docs changed and that tree hasn't passed; sends the session back up to three times |
| `agent-guard` | before each tool call of a role agent, from the agent's own frontmatter | Denies `git push` and `gh` to every role, and holds each role to its writes and git commands: an architect writes only plans and decisions, a reviewer writes nothing, a verifier writes only in `$TMPDIR` and the sandbox's `/tmp/claude-<uid>/` (not the harness's `claude-settings-*.json` or `tasks/` there) and changes no history. Every role may use the harness tools that write nothing: `SubagentHandback`, `ToolSearch`, `Skill` and `TodoWrite`. It reads `gh` by each command's leading words, past wrappers named by any path (`/usr/bin/env`), their options and `env -S`'s value, read as env splits it (`env -S'-u' X gh`, `\_`), FreeBSD's `env -L`/`-U`, shell keywords, leading redirections (`2>&1 gh`), and inside `watch`, `parallel` and `find -exec`, so a commit message or search pattern that names `gh` passes. The architect and reviewer may search with read-only `rg` and `git grep`: metacharacters only inside a quoted pattern, and never an option that runs a program (`rg --pre`, `--pre-glob`, `--hostname-bin`; `git grep -O`, `--open-files-in-pager`, `--textconv`). Found in `$CLAUDE_PROJECT_DIR/.claude/hooks/`, then `~/.claude/hooks/` until the switch-over removes it; with neither, or without `jq`, the call is denied. It runs only in a trusted workspace: Claude Code skips an agent's frontmatter hooks until the folder is trusted ([sub-agents](https://code.claude.com/docs/en/sub-agents), "Hooks in subagent frontmatter"), so in an untrusted folder the role agents run unguarded |
| `subagent-handback` | when a role agent stops (`SubagentStop`, matcher `^(architect\|engineer\|researcher\|reviewer\|verifier)$`) | Reads the agent's own transcript (`agent_transcript_path`) for a `SubagentHandback` call. With none, or when every one was refused (its `tool_result`, by the same `tool_use_id`, is an error), it blocks the stop once: "Deliver your report with SubagentHandback, then stop." A hand-back whose result isn't on disk yet counts as delivered. The second stop (`stop_hook_active`) goes through, and it never blocks when the input has no `stop_hook_active`; an unreadable transcript lets the agent stop, with a note to the user. Only the kit's five role agents: whether `general-purpose` or built-in agents carry `SubagentHandback` isn't known |
| `session-start` | when a session starts, and after a compaction | After a compaction, it says only to re-read the brief and the issue's latest note. Otherwise it sets `core.hooksPath`; fetches origin in the background with git hooks off; warns about a low disk (under 25 GB), a `guard-bash` that's missing or differs from the one `install.sh` recorded, a main checkout whose kit copies differ from its pin (`.claude/kit.json`: the files, the rules' links and the hooks block), a missing simulator, a Metal toolchain that can't compile, and a missing Rust toolchain, JDK or Android SDK; and says in one line when a kit repo has no pin yet. In a kit repo it also warns, to the person as well as to Claude (`systemMessage`), when the session's checkout has no `AGENTS.md`, no `CLAUDE.md`, or a `CLAUDE.md` that doesn't import `AGENTS.md` (DOC-14). It reads no forge checkout. It only reads the repo, so nothing from a repo runs when a session starts. Claude Code copies `.worktreeinclude`'s gitignored files into each worktree it creates ([worktrees](https://code.claude.com/docs/en/worktrees), "Copy gitignored files into worktrees"); a worktree made with `git worktree add` gets none |

**Answering a denial:** the reason is the rule, with the fix. Follow it. Never reword a command to get past a hook (`git -C`, `sh -c`, a variable, a split command, another tool). If a hook is wrong, stop, tell Alex the command and the reason, and propose the fix in a `tools/claude/` PR.

## Where each guard lives
Alex chose (2026-12-17, h3ckman/forge#199) to keep `guard-bash` to the checks that need logic, and to give every other guard the layer built for it: GitHub's rulesets enforce on the server, for everyone; the settings' deny rules refuse a command by its first words ([permissions](https://code.claude.com/docs/en/permissions)). Claude Code applies deny and ask rules to every subcommand: across `&&`, `;` and `|`, inside subshells, `$(…)` and loops, and after stripping `timeout`, `time`, `nice`, `nohup`, `stdbuf`, `command` and `builtin`. Quoted text isn't matched, so a mention in a grep pattern or a commit message never trips one. That's why rules replace the old tokenizer.

**What the rules don't cover** ("What a Bash rule doesn't match"): a rule matches the command as written, not the program. So every git deny rule has a `git -C *` form beside it, and `git -c` is the hook's (check 3), but `/usr/bin/git push`, `sh -c 'git push'` and the like pass the rules. Those spellings are left to:
- GitHub, which refuses force pushes, deletion and non-squash merges on `main` from any client;
- the sandbox, which holds every command that isn't on the excluded list;
- auto mode's classifier, which reviews each command.

The rules say which form to write; the hook and GitHub hold what matters.

**How the layers combine** ("Precedence among rules, hooks, and mods"): a hook's refusal stops a command even when an allow rule matches, and deny and ask rules still apply when a hook lets a command through. So `guard-bash` only ever blocks; it never allows. Alex's sessions sign in with an API key and have no managed settings, so an installed mod answering `tool.check` could approve what a hook or rule refused. None is installed (checked 2026-12-17); installing one is Alex's call. A managed registration (`install.sh --managed`) closes that, if a file holding only `guard-bash`'s entry counts, which Alex checks on his first run.

| Guard (old `guard-bash` check) | Now | How |
|---|---|---|
| 1. Scripts run from caches or temp folders | Deny rules | Each of `/tmp/`, `/private/tmp/`, `$TMPDIR/`, `${TMPDIR}/`, `"$TMPDIR"/`, `"$TMPDIR/`, `/var/folders/`, `/private/var/folders/` and `~/Library/Caches/`, run directly or after `source`, `.`, `exec`, `python` or `python3`; after `bash`, `sh` or `zsh`, guard 5's rules cover the absolute and `~/` ones |
| 2. Builds with under 20 GB free | Hook (check 1) | Reads the free space, which no rule can; it also sees builds through `xcrun`, `/usr/bin/swift`, `swift run`/`package`, `./gradlew`, `make` and `cmake --build` |
| 3. A worktree push without a refspec; branch names | Deny rules | `Bash(git push)`, `Bash(git push origin HEAD)`… and `Bash(git push * claude/*)`, each with its `git -C *` form; other names are checked in review |
| 4. Merge methods (squash only; merge commits only into umbrella branches) | GitHub | `main`'s ruleset allows squash only; merge commits stay on where umbrella branches need them (below) |
| 5. A shell plus an absolute or `~/` path | Deny rules | `Bash(bash /*)`, `Bash(bash ~/*)`, the same for `sh` and `zsh` |
| 6. `--admin` only for docs-only PRs | Hook | Reads the PR's files from GitHub; a bypass can't be scoped to paths |
| 7. `GIT_*` variables | Hook | A deny rule matches past a leading assignment, so it can't see one |
| 8. `git -c` and `--config-env` | Hook | Allows the keys of check 9, which a deny rule can't carve out |
| 9. `git config` writes | Hook | A key allowlist |
| 10. `git clone -c`/`--config`, `--template` | Deny rules and hook (check 14) | `Bash(git clone *-c *)`, `Bash(git clone *--con*)`, `Bash(git clone *--te*)`, `Bash(git init *--te*)`, each with its `git -C *` form; the hook also refuses the shorter prefixes (`--co`, `init --t`), a cluster (`-qc`) and a key outside check 4's list, which no rule can tell apart |
| 11. Force-push clusters and `:branch` deletes | Hook (check 6) and GitHub | The hook refuses a cluster with `f` (`-uf`), a `:<branch>` refspec and `-d`, which the asks can't see; `-f`, `--force`, `+<ref>` and `--delete` ask, with their `git -C *` forms. GitHub refuses force pushes and deletion on `main` and the shared `feat/` branches |
| Pushes to `main` | GitHub | `main`'s ruleset takes pull requests only; the stopgap deny rules are on `install.sh`'s `retired` list |
| A mirror push | Deny rules and hook (check 6) | `Bash(git push *--mirror*)` and its `git -C *` form: it would overwrite or delete every branch on the remote; the hook refuses its prefixes (`--m`, `--mirr`) |
| 12. A forced worktree remove that would lose commits | Hook | Compares the worktree's commits with the remotes and merged PRs |
| Sandboxed checkout over protected files, every folder | Hook (check 7) | Reads the target's changed files; the paths are Claude Code's own and the fragment's `denyWrite` |
| Reset, checkout, restore, stash drop over uncommitted work, every folder | Hook (check 8) | Reads `git status` and the stash |
| A worktree remove inside the sandbox, every folder | Hook (check 10) | Reads whether the call runs with the sandbox off (`dangerouslyDisableSandbox`), which no rule can |
| The tokenizer for quoted text | Dropped | The hook reads commands by their first words instead |
| `git commit --no-verify`/`-n` (in a cluster too), `git push --no-verify` | Hook (check 11) | A deny rule can't parse `-an` or tell a flag from a `-m` message |
| `gh` or `track.py` that isn't one plain command, inside the sandbox | Hook (check 12) | Only the plain form matches `excludedCommands`, and only the hook sees `dangerouslyDisableSandbox` |
| `git … --upload-pack`/`--receive-pack`/`--exec`, `clone -u`, every folder | Hook (check 13) | A deny rule can't tell which word is an option's value, or catch an abbreviated option |
| A role agent stopping without its report | `subagent-handback` (`SubagentStop`) | Only a stop hook sees the agent's transcript at the end |

## GitHub settings
What the repos have (applied by Alex, checked by the director, 2026-12-17, [h3ckman/forge#185](https://github.com/h3ckman/forge/issues/185)):
- **`main` takes pull requests only, squash only, no force pushes or deletion,** in forge, forge-ios, forge-android, SlicerKit and sampo-3d, with nobody allowed to bypass: the "Protect main" ruleset ("Main" in forge-ios) has the `deletion`, `non_fast_forward` and `pull_request` rules (squash only, 0 approvals: see "Reviews on GitHub" below). GitHub holds what `guard-bash` checks 4 and 11 held.
- **The required checks** ("Release note", and `App / required` in forge-ios) can be bypassed for pull requests only, so `gh pr merge --admin` still merges a docs-only PR, but nobody pushes past CI to `main`. `guard-bash` keeps `--admin` to docs-only squash merges.
- **Merge commits** stay on in forge-ios for `main` into `feat/ui-overhaul`: the repo allows them, and only `main`'s ruleset forbids them. Another repo turns them on the same way when it gets an umbrella branch.
- **Shared `feat/` branches** (today `feat/ui-overhaul` in forge and forge-ios) refuse force pushes and deletion, with no bypass, through the "Shared branches" ruleset. It names each branch: a pattern over all of `feat/*` would also stop merged branches from being deleted. **Update (2026-12-19, h3ckman/forge#273):** the ruleset is for that protection only; kit releases go to `main`, and a shared branch takes one when it merges `main`. `guard-bash` check 6 refuses the force-push clusters and `:<branch>` deletes the asks can't see; `-f`, `--force`, `+<ref>` and `--delete` ask Alex.
- **OrcaCore** takes direct pushes to its `core/<tag>` branches, one topic per commit (SK-21), and its default branch is `core/v2.5.4` (since 2026-12-20; it was `core/v2.5.3`). Its "Protect core branches" ruleset refuses force pushes and deletion on `core/*`, and nothing more.

**A new repo** gets the same `main` ruleset (Alex runs it):
```bash
gh api -X POST repos/h3ckman/<repo>/rulesets --input - <<'JSON'
{"name": "Protect main", "target": "branch", "enforcement": "active", "bypass_actors": [],
 "conditions": {"ref_name": {"include": ["~DEFAULT_BRANCH"], "exclude": []}},
 "rules": [{"type": "deletion"}, {"type": "non_fast_forward"},
   {"type": "pull_request", "parameters": {"allowed_merge_methods": ["squash"], "required_approving_review_count": 0,
     "dismiss_stale_reviews_on_push": false, "require_code_owner_review": false, "require_last_push_approval": false,
     "required_review_thread_resolution": false}}]}
JSON
```
Its required-checks ruleset gets a bypass for pull requests only (`<id>` from `gh api repos/h3ckman/<repo>/rulesets`):
```bash
gh api repos/h3ckman/<repo>/rulesets/<id> --jq '.bypass_actors = [{"actor_id": 5, "actor_type": "RepositoryRole", "bypass_mode": "pull_request"}] | {name, target, enforcement, bypass_actors, conditions, rules}' | gh api -X PUT repos/h3ckman/<repo>/rulesets/<id> --input -
```
**A new umbrella or integration branch** may go into "Shared branches" for its protection (no deletion, no force push); releases don't need it (since 2026-12-19): `gh api repos/h3ckman/<repo>/rulesets/<id>`, add `refs/heads/<branch>` to `include`, and PUT it back. A repo without that ruleset yet creates it:
```bash
gh api -X POST repos/h3ckman/<repo>/rulesets --input - <<'JSON'
{"name": "Shared branches", "target": "branch", "enforcement": "active", "bypass_actors": [],
 "conditions": {"ref_name": {"include": ["refs/heads/<branch>"], "exclude": []}},
 "rules": [{"type": "deletion"}, {"type": "non_fast_forward"}]}
JSON
```
**Check** with `gh api repos/h3ckman/<repo>/rules/branches/main --jq '[.[].type]'`: `main` lists `deletion`, `non_fast_forward`, `pull_request` and `required_status_checks`; a shared branch, and OrcaCore's `core/v2.5.4`, list `deletion` and `non_fast_forward`. A workflow that pushes to `main` itself would need a bypass entry of its own; none does today.

## The roles kit
Every session has a role (`rules/coordinating-sessions.md`, "Roles"). The kit makes the roles easy to follow:
- **Role agents,** in `agents/`: `architect`, `engineer`, `reviewer`, `researcher` and `verifier`, all on Opus: no Sonnet model was enabled on Alex's account (2026-12-19), and a `model: haiku` dispatch ran on Opus without an error (2026-12-23, [forge#354](https://github.com/h3ckman/forge/issues/354#issuecomment-8008532720)), so a `haiku` line would say one model and run another. Re-test with one small dispatch when the account offers Haiku. They run as Claude Code subagents a session hands a bounded piece to. The researcher has no `Bash` and no edit tools. The other four each run in a worktree of their own (`isolation: worktree`), and their frontmatter `hooks` call `agent-guard.sh <role>` before every tool call: no role may `git push` or run `gh`, and each is held to its own writes and git commands (the hook's header lists them). The parent pushes and opens PRs. When the app or the sandbox, not the guard, refuses a write in its worktree, an engineer or architect answers `BLOCKED` with the exact error and its whole change as a unified diff its parent can apply (L1, [forge#277](https://github.com/h3ckman/forge/issues/277)). A reviewer gives each must-fix a confidence, high, medium or low, and a low one is a note; it lists what it can't verify from the diff and what it declined to judge, and on a re-review marks each earlier must-fix ADDRESSED or NOT ADDRESSED ([forge#181](https://github.com/h3ckman/forge/issues/181)). Its evals are in [`agents/evals/reviewer.md`](../../tools/claude/agents/evals/reviewer.md), outside the folder a release copies. Tool lists and the guard enforce most of a role, not all of it; the role is the rule.
- **`start-child`,** in `skills/start-child/`: the director or a manager starts a child session in a role with it. It checks the family's limits, titles the session `<Role> · <keyword>`, fills the role's template in `templates/` (an architect's is [`templates/architect.md`](../../tools/claude/skills/start-child/templates/architect.md)) from facts checked that day, saves the brief to `<parent's folder>/docs/briefs/<file>`, in the parent's own folder (its worktree's root, or the main checkout it runs in, in whatever repo) with the Write tool, and the child reads it there by its full path, sets the role's model and effort, and starts it with `wake_when_done`, or proposes a card on a turn Alex didn't begin. `--dry-run` writes a sample brief to `$TMPDIR` and starts nothing. There's no director template: Alex directs the director.
- **`child-handback`,** in `skills/child-handback/`: the parent checks what each role hands back (an engineer's pushed diff with tests, a reviewer's verdict at a SHA, a verifier's evidence per check, a researcher's report with sources, an architect's plan or draft-decision PR, a manager's integration state), and keeps every child open until the director says it may be archived.
- **`kit-release`** and **`merge-slice`** (kit 1.4), in `skills/`: the kit release's checklist as a skill, which only Alex starts, and a parent's steps for merging a child's slice (diff scope, screenshots, merge, auto-merge at the SHA, `finish-worktree.sh`).
- **`debugging`,** in `skills/debugging/`: a session stuck on a bug reproduces it, narrows it to one place with logging at the boundaries (the sandbox among them), fixes it test first and confirms it, and stops to report after 3 failed fixes ([forge#181](https://github.com/h3ckman/forge/issues/181)); its evals are beside it.
- **`docs-lookup`,** in `skills/docs-lookup/`: any session looks up a library's API it's unsure of, in at most 2,000 tokens a lookup, from Apple's `.md` pages or Context7's REST API, with an optional key in the Keychain; `lookup.py` is standard-library Python, tested offline by `test.sh` (D-68).

**Reviews on GitHub:** every PR is opened from Alex's account, and GitHub won't take an author's own approval, so the repos' branch rules ask for 0 approvals. The gate is the reviewers' entries instead: each reviewer posts one comment review at the commit it reviewed, starting `Approved at <full SHA>` or `Changes requested at <full SHA>:`, and the director merges only when both named reviewers' latest entries approve the current head (`gh pr view N --json reviews,headRefOid`). Later, with a separate review account, a protected helper (the `gh` extension planned in [h3ckman/forge#184](https://github.com/h3ckman/forge/issues/184)) would post a real `--approve`, and Alex would raise the rule to 1 approval.

**What a session can't change:** `scripts/check.sh`, `scripts/check.repo.sh` and `.githooks/` are read-only in the sandbox in every checkout and worktree (`~/Development/**/…` in `denyWrite`), and editing them asks Alex, so a session can't loosen the checks it's held to. A main checkout's `tools/github/` can't be edited (`~/Development/*/…` in `deny` and `denyWrite`); a worktree's lands only by a reviewed PR. The hooks in `~/.claude/hooks/` can't be edited at all, and neither can a main checkout's `.claude/hooks/`, `.claude/settings.json`, `.claude/settings.local.json` (which can add hooks or set `disableAllHooks`), `.mcp.json` or the whole of `tools/claude/` (`~/Development/*/…` in the fragment's `deny` and `denyWrite`, and on `guard-bash`'s crossing list): its scripts run outside the sandbox, `finish-worktree.sh` and `prune-branches.sh` without a prompt. `settings.json` matters once it registers the hooks. A worktree's can, so a session can bring its copies in step there; Claude Code still guards its own folder's `.claude/hooks/` and `.claude/skills/`. The fragment runs `git fetch`, `pull`, `push`, `ls-remote`, `worktree` and `remote`, `git -C <path> fetch`, `ls-remote` and `worktree`, `gh`, `xcodebuild`, `swift`, `xcrun`, `cargo`, `track.py` typed by its `~/` path (`~/Development/forge/tools/github/track.py …`, with or without `python3`), and `finish-worktree.sh` and `prune-branches.sh` typed the same way (`~/Development/forge/tools/claude/finish-worktree.sh …`), outside the sandbox (`excludedCommands`), where `guard-bash` still checks them; other git commands stay inside it. An entry matches the command as typed, and `~` isn't expanded, so the absolute path to `track.py` isn't excluded; Alex's own settings carry that form, and the kit's never name his username. docker, brew, kubectl, avrdude, ffmpeg and `git branch` stay in his settings only. `guard-bash` refuses `git config` writes and `git -c` outside a short list of keys, and `GIT_*` variables, with or without the sandbox. The fragment's deny rules refuse scripts run from temp folders, a shell plus a path, a bare `git push`, pushes to `claude/`, a mirror push, and `git clone -c`/`--template` ("Where each guard lives"). The fragment allows a short list of read-only calls without a prompt (since kit 1.3.0, from `/fewer-permission-prompts` over 50 transcripts): `xcrun xcresulttool get`, `xcrun simctl list` and `gh event listen` (built into `gh`). It also allows the kit's two clean-up scripts, `~/Development/forge/tools/claude/finish-worktree.sh *` and `~/Development/forge/tools/claude/prune-branches.sh *`, typed by their `~/` paths as the sandbox exclusions are, though they delete things, because each refuses work it could lose: `finish-worktree.sh` uncommitted or unmerged work, `prune-branches.sh` anything not on a remote branch or in a PR. The auto-mode classifier had refused a `prune-branches.sh --apply` on 2026-12-20 (Alex, 2026-12-20). Each entry is reviewed by hand: `magick identify` is left out, since it runs Ghostscript on PS, EPS and PDF files, and so are the Claude app's own tools (`mcp__ccd_*`), which keep their prompts (Alex, 2026-12-19); `install.sh` removes them if an earlier install added them. The one exception is `mcp__ccd_pr__set_monitor`, which turns on Auto-fix for a session's own PR (Alex, 2026-12-23): the rules tell every child to turn it on, and auto mode refused it for children three times on 2026-12-22. The fragment asks before force pushes (`-f`, `--force`, `+refspec`), remote branch deletes (`--delete`; GitHub's ruleset keeps `main` from being deleted however it's spelled), `git remote remove` and `set-url`, `git clean`, `avrdude`, `xcrun altool` and `xcrun notarytool`, and edits to the check's files. A forced `git worktree remove` doesn't ask either: `guard-bash` refuses one that would lose commits no remote has, unless each is in a merged PR. Local branch deletes, `reset --hard`, amends and a plain `git worktree remove` don't ask, since a session cleans up its own branch and worktree once its PR has merged (`worktrees-branches-prs.md`, "A session cleans up after itself"). A session removes its worktree with `~/Development/forge/tools/claude/finish-worktree.sh <worktree>`, sandbox off; a raw `git worktree remove` must run with the sandbox off too, and `guard-bash` refuses it otherwise (check 10). The helper refuses a worktree with uncommitted changes, with commits that aren't in the base (a remote branch) or a merged PR, or with commits on no remote, and a run that can't write the protected files; then it removes the worktree (ignored files go with it), deletes its branch, removes the worktree's own Xcode DerivedData (each folder whose `info.plist` `WorkspacePath` is the worktree or under it, its size named first), and prints `git worktree list`. It touches no other branch (h3ckman/forge#339): repo-wide pruning is a deliberate run of `~/Development/forge/tools/claude/prune-branches.sh --apply` in the repo's main checkout, by hand, after reading the weekly report's branch list (a dry run first, without `--apply`; one `--apply` per repo at a time: a second says another prune is running and skips). Its last line says what happened, and it exits 3 when the worktree is gone but deleting the branch or its DerivedData failed. The ask on `set-url` can't stop a push to a raw URL, which needs no remote; it stays so a remote isn't quietly repointed. `install.sh` takes the retired asks out of `settings.json`. How a change to `tools/claude/` reaches the repos and `~/.claude` is "Changing them" below; the install's diff is Alex's review.

**What only Alex approves:** the `skip-snapshots` label. Mac CI runs for releases, weekly on `main` and on demand ([D-70](../decisions/D-70-mac-ci-for-releases-weekly-and-dispatch.md), `rules/ci.md`), and forge-ios's `test` job once more, when a PR into `main` becomes ready, for Alex's visual review. On that PR the label makes the run take the `Unit` plan instead of the full snapshot matrix (from Baseline: checks, [h3ckman/forge-ios#235](https://github.com/h3ckman/forge-ios/issues/235)). A session adds it only with his OK, asked through the director; no setting stops it.

## Changing them
1. **Edit the source** in `tools/claude/`: never `~/.claude` or a repo's `scripts/check.sh`.
2. **Test:** `./tools/claude/test.sh` runs every hook, the install and the check's modes against throwaway repos. Add a case for what you changed. For the check, also run `scripts/check.sh --all` in the repos it affects.
3. **Open a PR** in forge, like any other.
4. **Note it** under `## Unreleased` in [`tools/claude/CHANGELOG.md`](../../tools/claude/CHANGELOG.md), in the same PR.
5. **It reaches the repos and `~/.claude` only in a kit release** ("Releases" below). To try a change on this Mac first, `./tools/claude/install.sh` installs this checkout's user part; `--release` puts the released one back.

## Releases
The kit, `tools/claude/`, `tools/docs/` and `tools/github/templates/`, reaches the repos only in numbered releases, `kit-vX.Y.Z`, with one version for both ([D-66](../decisions/D-66-kit-releases-pinned-in-every-repo.md)). Nothing a repo runs reads forge live.

**What a repo carries:** `scripts/check.sh`, the docs check in `scripts/docs-check/` (not forge, which runs `tools/docs/`), the `.claude/` copies above, the issue forms and the PR template in `.github/` (since kit 1.5; OrcaCore keeps its own `config.yml`, [`github.md`](github.md), "Templates"), the hooks block in `.claude/settings.json`, the rules in `.agents/rules/` with `.claude/rules/` linking to them (since kit 1.6), and `.claude/kit.json`, the pin: its format (2 since kit 1.6), the version, forge's commit, each copy's mode and git blob, and each link's mode (`120000`), the blob of its text (what git records for it) and its target. A file a release drops is removed, and so is a repo's old `guard-bash.sh` copy. `session-start` and the `kit` check compare with the pin; CI runs `scripts/check.sh --only docs,kit` on Linux once each repo's workflow calls it ([`plans/done/kit-releases.md`](../plans/done/kit-releases.md), step 9).

**How a release goes out:** the director starts the **Kit release** workflow (`.github/workflows/kit-release.yml`) on `main` with the version, as the plan's "Cutting a release" says. `dry_run` is on by default.
- **Check** (no secrets): `test.sh` and the docs check's tests; the version is newer than the last tag and has its `CHANGELOG.md` entry; the targets, from `sync-check.sh --targets` (each public kit repo's `main`, and no other branch since 2026-12-19, h3ckman/forge#273; a live branch takes the release when it next merges `main`); and each target synced and checked (`scripts/check.sh --only docs,kit --all`) in the runner. Target code runs only there, with no secrets, and the step fails if it finds a token in its environment or git config; the release job runs no target code. The run's summary shows the drafted notes and what a release would do. A dry run ends here, and never names the environment.
- **Release** (the `kit-release` environment): waits for Alex's approval, which is the only way to the GitHub App's key, then in one job, so one approval: tags `kit-vX.Y.Z`, moves `kit-v<major>`, publishes the release, and per target pushes `kit/X.Y.Z/<branch>` on exactly the commit the check job checked (a branch that moved meanwhile is left out and fails the run) and opens a PR (`Under the hood: Kit X.Y.Z.`), or updates the one already open. It waits for each PR's checks and squash-merges it (`--match-head-commit`). A target with no change gets no PR; a PR whose checks fail stays open and fails the run.
- **forge-business and OrcaCore** are synced by hand: Alex runs `~/Development/forge/tools/claude/sync-check.sh --release kit-vX.Y.Z --hooks --to <the session's worktree>` from a terminal (no `--hooks` for OrcaCore), and the session opens the PR.

**Checking:** `./tools/claude/sync-check.sh --check` lists each checkout's copies against forge's working tree as same, differs, missing or remove (a link, and a hook without its executable bit, differ). `./tools/claude/install.sh --check` changes nothing: it reports the recorded release and whether a newer one changes the user part, `guard-bash`'s blob and registration, anything installed that differs from the recorded release, any fragment entry missing from the settings or retired one still in them, any repo without `core.hooksPath`, and any repo whose copies differ from its pin (before its first release, whose `scripts/check.sh` differs from the source). The director runs it at kickoff.

**Sessions run mixed versions:** a Code-tab worktree session reads settings, hooks, skills and agents from the repo's main checkout, but `CLAUDE.md` and `.claude/rules/` from its own worktree ([worktrees](https://code.claude.com/docs/en/worktrees#what-worktrees-share-with-the-main-checkout)). So pulling each main checkout is what ships a release's hooks and skills to running sessions, while a worktree cut before a release keeps the old rules until it's replaced.

**Crossing a release:** a worktree from before a release crosses it once, when it takes its base. Inside the sandbox that `git switch`, `checkout`, `merge`, `rebase` or `reset` would stop halfway on the protected files, so `guard-bash` refuses it with the fix: run it again with the sandbox off.

## Where `guard-bash` is registered
`guard-bash` runs for every Bash command in every folder, once, from one copy ([D-65](../decisions/D-65-one-command-guard-for-every-folder.md)). The repos neither carry nor register it.
- **For the user** (the default): `install.sh` puts it in `~/.claude/hooks/` and registers it in `~/.claude/settings.json`: `PreToolUse` on `Bash`, timeout 20, `"onFailure": "block"` (a crash, a timeout or bad output blocks the command, Claude Code v2.1.295 and later, [hooks](https://code.claude.com/docs/en/hooks)), behind a wrapper that exits 2 when the script is missing or not executable. `install.sh` records the release, the script's path and its blob in `~/.claude/kit-install.json`, and `install.sh --check` and `session-start` compare with it. `install.sh --release kit-vX.Y.Z` installs the user part from that tag.
- **Managed** (optional, Alex's call): `install.sh --managed` writes the template, `tools/claude/managed-settings.json`, into `/Library/Application Support/ClaudeCode/managed-settings.json` (0644) and the script into its `hooks/` (0755), both root:wheel, with `sudo`. It shows the diff, backs up what's there, keeps any other managed setting, validates the result, writes the script only when it changed, and removes the user copy and entry. Then no project or session can turn it off or replace it. Afterwards `--release` asks for `sudo` only when a release changes `guard-bash.sh`; the managed file changes only with `--managed`. `install.sh --check` confirms the file parses and is root's, and that this user can read it and run the script: Claude Code skips a file it can't read, which would fail open.
- **Undo:** `install.sh --managed --undo` puts back the file the last `--managed` replaced, or with none, removes the file and the script; then it registers `guard-bash` for the user again.
- **Not checked here:** that a mod can't approve a refused call when the managed file holds only this entry. Alex checks that by hand on his first `--managed` run.

## The switch-over
Step 6 of the repo-first config ([h3ckman/forge-ios#297](https://github.com/h3ckman/forge-ios/issues/297)): each session loads the kit once, from the repo, instead of from both the repo and `~/.claude`. Alex runs it once, from a terminal, after `kit-v1.0.0` reaches the repos ([h3ckman/forge#185](https://github.com/h3ckman/forge/issues/185), D-66).

**What it changes:**
- **Six repos register the hooks:** forge, forge-ios, forge-android, SlicerKit, sampo-3d and forge-business each get the `hooks` block of [`settings-hooks.json`](../../tools/claude/settings-hooks.json) in their `.claude/settings.json`. The block owns the hook events it defines; the repo's other events and the rest of the file stay. It is the fragment's hooks but `guard-bash` (`session-start`, `lint-workflows`, `check-before-stop`, and since kit 1.4 `subagent-handback`), each run from `"$CLAUDE_PROJECT_DIR/.claude/hooks/…"`; `test.sh` fails if the block and the fragment differ otherwise. `kit-v1.0.0` writes the block, so no hand PRs are needed. Desktop worktree sessions read hooks from the main checkout, where `$CLAUDE_PROJECT_DIR` points ([worktrees](https://code.claude.com/docs/en/worktrees), "What worktrees share with the main checkout"), so the hooks run from the main checkout's copies, which no session can edit.
- **forge** gets a `.claude/settings.json` of its own, holding only the block. Its `.claude/hooks/`, `rules/`, `agents/` and kit skills become copies at its pin, like every repo's, so a merged kit change reaches no forge session until it's released.
- **Every other folder** (OrcaCore, and every repo outside the Forge family on this Mac, such as ui-kit-toolkit) loses the kit's rules and repo hooks, but keeps `guard-bash`, which is registered for the user (D-65), and the fragment's permissions and sandbox.
- **`~/.claude` loses the kit but `guard-bash`:** `install.sh --switch-over` removes the other hooks in `~/.claude/hooks/`, the shared rules in `~/.claude/rules/`, the five role agents, the kit skills, and the fragment's repo hooks from `settings.json`; `guard-bash` and its entry stay (user or managed). It backs them up first, to `~/.claude/backups/<time>-switch-over/`, and leaves every personal rule, skill, hook and setting. It refuses while a repo beside forge lacks the block; `--dry-run` shows what it would do.
- **Afterwards:** forge's `.claude/settings.json` runs hooks from its `.claude/hooks/`, so `install.sh` merges only the fragment's permissions, sandbox and `guard-bash`. `install.sh --check` names any kit file or hook left in `~/.claude`, and any repo whose settings lack the block. `sync-check.sh` keeps each block in step with the other copies, and `session-start` warns when a main checkout's block differs.

**Steps, in order** (D-66: the first release lands the blocks, so the switch-over needs no hand PRs but forge-business's):
1. `kit-v1.0.0` goes out ("Releases" above): its PRs write the copies and the block into `main` and each shared branch of the five public repos. forge-business gets them by hand, as each release.
2. Alex installs the user part from the tag, from a terminal, so `~/.claude/settings.json` registers `guard-bash` with `"onFailure": "block"`:
   ```bash
   git -C ~/Development/forge fetch --tags origin
   ```
   ```bash
   ~/Development/forge/tools/claude/install.sh --release kit-v1.0.0
   ```
3. Pull each main checkout (plain `git pull --ff-only` in each, outside the sandbox), then check that every line says `same` and that the install matches:
   ```bash
   ~/Development/forge/tools/claude/sync-check.sh --check
   ```
   ```bash
   ~/Development/forge/tools/claude/install.sh --check
   ```
4. See what the switch-over removes, then run it. `guard-bash` and its entry stay:
   ```bash
   ~/Development/forge/tools/claude/install.sh --switch-over --dry-run
   ```
   ```bash
   ~/Development/forge/tools/claude/install.sh --switch-over
   ```
5. Check: in a new session, `/hooks` lists `guard-bash` once, from user settings, and the other repo hooks once each, from project settings; `get_usage`'s "Memory files" falls by the kit's always-loaded rules (seven since kit 1.4.0); `install.sh --check` says everything matches. Then move `~/.claude/hooks/guard-bash.sh` aside, see any Bash command refused, and put it back.
6. Update what still speaks of the `~/.claude` copies: forge's `CLAUDE.md` and `AGENTS.md`, D-64, and the instruction files listed on h3ckman/forge#185.

**To undo it,** copy the backup back, with the command the switch-over prints. It restores the whole `settings.json` as it was before the switch-over, so any change made to it since is lost; compare the two first if there might be one:
```bash
cp -Rp ~/.claude/backups/<time>-switch-over/. ~/.claude/
```
Each repo hook then runs twice until the repos' blocks are reverted by a release; once forge's is, `install.sh` installs the copies again.

## Messages between sessions
Alex's user settings set `"crossSessionInbound": "accept"` (2026-12-17), so a message reaches its session whatever either session's permission mode is, plan mode included ([cross-session-messaging](https://code.claude.com/docs/en/cross-session-messaging#control-inbound-messages)). Its limits:
- a session queues at most 50 accepted messages;
- repeats from one sender are rate-limited;
- an archived session can't receive;
- each message to an idle session starts a turn that re-sends its whole context ([costs](https://code.claude.com/docs/en/costs#why-usage-climbs-in-a-long-session)).

How sessions use them is `start-child`, "Messages".

## Writing files and output
The rule is `rules/files-and-output.md`; this section holds its reasons and examples (h3ckman/forge#275). Three things went wrong on 2026-12-19:
- a 52 KB, 545-line plan written in one `Write` call failed with "Couldn't write file";
- a nested fence cut a pasted command short;
- two commands for Alex broke when pasted.

**Big files in sections.** One tool call can be cut off at the model's per-reply output limit, and a cut-off `Write` fails whole. So a long doc is built in steps:
1. `Write` the file with its title, status line and first one or two sections.
2. `Edit` once per remaining section, matching the last line written so far and appending the next section after it.
3. Read it back by line range, or run the docs check, at the end.

A `~` path is a second suspect, so the file tools always get full paths (`/Users/…`).

**Docs stay in size** (DOC-6). A plan that will pass 700 lines is split before it's written: the plan keeps its decisions, steps and status, and an appendix or sub-doc takes the research tables and long examples.

**Body files.** An unsandboxed `gh` sees a `$TMPDIR` every session shares (`/var/folders/…/T/`), unlike a sandboxed command's (`/tmp/claude-<uid>`, with `<uid>` the number `id -u` prints). A shared file name once put one PR's body on another, so each body file gets a unique name that carries the session's role, `/tmp/claude-<uid>/<repo>-<issue>-<role>-<what>.md` (two sessions on one issue once wrote one file, and a review posted stale text). The number is written out in the `gh` line too: `guard-bash` check 12 refuses `$(…)` in a `gh` command, since only a plain one runs outside the sandbox. Writing it with the `Write` tool keeps it out of a heredoc, where quoting and fences go wrong.

**Fences that nest.** A fence closes at the first line with at least as many of the same character. So text that holds a ```` ``` ```` block needs a longer or different outer fence:

~~~markdown
````markdown
## Release note
```release-note
Fixed: the legend shows every line type.
```
````
~~~

The outer four backticks, or `~~~`, survive the inner three.

**Commands for a person.** A paste loses `\` continuations, so the rest of the command runs alone, and Alex's zsh doesn't treat `#` as a comment at the prompt (`interactive_comments` is off), so `git diff   # note` fails with `fatal: ambiguous argument '#'`. Instead of:

~~~text
gh pr create --repo h3ckman/forge \
  --title "Kit: x"   # then add the body
~~~

write one complete command per line, with the note in the text around the block (`<uid>` written out as the number `id -u` prints):

~~~text
gh pr create --repo h3ckman/forge --draft --title "Kit: x" --body-file /tmp/claude-<uid>/forge-275-body.md
~~~

Steps only Alex can run are numbered, so he can say which one failed.

## If a script ever runs Claude Code
Nothing in the kit runs `claude -p` today. If a script, CI job or scheduled task ever does ([headless](https://code.claude.com/docs/en/headless), [best practices](https://code.claude.com/docs/en/best-practices), "Run Claude from a script"):
- **Never `--bare` in a repo.** It skips the repo's hooks, skills and `CLAUDE.md`, and the user's hooks too, so `guard-bash` and the kit's checks don't run.
- **No prompts to wait on:** `--permission-mode dontAsk` or `--permission-prompts none`, with a tight `--allowedTools` (only the tools and commands the task needs). Anything else is denied, and the run continues.
- **`permissions.denyInsteadOfPrompting: true`** does the same for every run that reads the settings it's in (user or managed scope, or `--settings`). It's for unattended or scripted runs only, so it stays out of the kit's fragment (Alex, 2026-12-19), because it also:
  - removes `AskUserQuestion`, `EnterPlanMode` and `ExitPlanMode`, so a session can't ask, and one in plan mode can't leave it (`--permission-prompts none` removes `AskUserQuestion` for its run too);
  - turns every ask rule into a hard denial, as `--permission-prompts none` does: force pushes, `--delete`, edits to the check's files, `avrdude` and the other asks above can't be approved in that session.
- **A stop:** `--max-turns`, and `--max-budget-usd` or a spend limit. A run that hits the turn limit exits with an error.
- **The result goes somewhere a person signs off:** a draft PR or a comment, never a merge.
- **A paid API key** for scripted runs is Alex's call.

## Personal and machine-specific parts
forge is public, so the settings fragment holds only the kit's own entries (its hooks, permission rules and sandbox settings); Alex's full `settings.json` (certificates, cloud config, temp folders) stays on his Mac. Some of what's here is specific to his setup:
- **The rules** speak of Alex, the director, managers and their children, and the Claude desktop app's tools (Terminal tabs, side sessions, the Simulator). Session briefs go in `<parent's folder>/docs/briefs/`, never committed: Alex's global git ignore (`~/.config/git/ignore`) lists that folder for every repo, and forge's `.gitignore` lists it too, so forge ignores it without that file. A brief lasts as long as its parent's folder; the tracking issue keeps the summary.
- **The paths** assume the repos sit side by side in `~/Development`, with forge among them.
- **The thresholds:** 20 GB free for builds and 25 GB for the warning fit his disk.
