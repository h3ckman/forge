# Claude Code's hooks, rules and the repo check ([h3ckman/forge#128](https://github.com/h3ckman/forge/issues/128))

The source of the safeguards around Claude Code sessions in the Forge repos (D-64), released with `tools/docs/` as `kit-vX.Y.Z` (D-66). Every repo pins a release: its `scripts/check.sh` is a copy of `check.sh`, `scripts/docs-check/` of the docs check, and its `.claude/` holds copies of the rules, agents, hooks but `guard-bash` and kit skills, listed in `.claude/kit.json`. `guard-bash` is installed once, for the user (D-65); until the switch-over, `~/.claude` holds the rest too. How they fit together, how to change and install them, and how to answer a denial: [`docs/guides/claude-config.md`](../../docs/guides/claude-config.md).

| File | What |
|---|---|
| `check.sh` | The repo check's base. Every repo's `scripts/check.sh` is a copy of it |
| `check.repo.example.sh` | An example of a repo's layer, `scripts/check.repo.sh` |
| `sync-check.sh` | Writes a kit release into a repo: `check.sh` and the docs check into `scripts/`, the rules, agents, hooks but `guard-bash` and kit skills into `.claude/`, the hooks block into `.claude/settings.json` where it has one (`--hooks` adds it), and the pin, `.claude/kit.json`; removes what the release dropped. `--version` or a `kit-v*` tag at HEAD names it; `--release <tag>` writes that tag's files (the hand syncs); `--to <folder>` for one checkout; `--check` lists each copy as same, differs, missing or remove; `--no-check-script` leaves `scripts/` out; `--targets` lists the release workflow's targets |
| `finish-worktree.sh` | Removes a finished session's worktree (sandbox off, typed by its `~/` path): refuses uncommitted or unmerged work, then removes the worktree, deletes its branch and its own Xcode DerivedData, and touches no other branch. Its last line says what happened: exit 0 done, 1 refused, 3 removed but a later step failed |
| `prune-branches.sh` | Deletes local branches whose every commit off remote branches is in a merged or open PR, naming why each goes or stays (with `gh`'s or git's own error when a call fails): a dry run by default, `--apply` to delete, `--all` for the family's repos. Run by hand, after reading the weekly report's branch list (no session's finish runs it). One `--apply` per repo at a time: a second says another prune is running and skips |
| `hooks/guard-bash.sh` | PreToolUse on Bash, for the user in every folder (D-65): denies mistakes that have already happened, with the fix. Not copied into the repos |
| `hooks/lint-workflows.sh` | PostToolUse on Edit and Write: actionlint on edited GitHub workflows |
| `hooks/check-before-stop.sh` | Stop: runs `scripts/check.sh` and sends a failing session back, up to three times |
| `hooks/session-start.sh` | SessionStart: git hooks on, a background fetch, and short warnings, such as copies that differ from the repo's pin or a `guard-bash` that differs from the installed one |
| `hooks/agent-guard.sh` | PreToolUse for the role agents, called from their frontmatter: no push or `gh` for any role, and each role's own limits |
| `hooks/subagent-handback.sh` | SubagentStop for the five role agents: sends one back once when it stopped without a delivered `SubagentHandback` |
| `rules/` | The rules files, copied into each repo's `.agents/rules/`, with `.claude/rules/` linking to them: `coordinating-sessions`, `worktrees-branches-prs`, `sandbox-and-commands`, `plan-and-docs-passes`, `files-and-output`, `dependencies` and `ci`, and `engineering`, which loads only for source files and manifests |
| `agents/` | The role agents (`architect`, `engineer`, `reviewer`, `researcher`, `verifier`), copied into each repo's `.claude/agents/` |
| `skills/` | The skills: `child-handback`, `track-work`, `docs-lookup` (library docs, D-68) and `start-child` with a brief template per role, copied into each repo's `.claude/skills/`; `kit-release` (only Alex starts it), `merge-slice` (kit 1.4) and `debugging` |
| `weekly/` | The weekly maintenance run's scripts, standard-library Python with offline tests, which forge's reusable `weekly-run.yml` runs in each repo |
| `settings-fragment.json` | The hook-related settings, merged into `~/.claude/settings.json`, with `guard-bash`'s registration (`"onFailure": "block"`) |
| `managed-settings.json` | The template `install.sh --managed` writes into Claude Code's managed settings: `guard-bash`'s registration only |
| `settings-hooks.json` | The hooks' registration for each repo's `.claude/settings.json`: the fragment's hooks but `guard-bash`, run from the repo's `.claude/hooks/` |
| `install.sh` | Installs the user part (Alex, from a terminal): merges the fragment into `~/.claude/settings.json`, installs `guard-bash`, and until the switch-over the hooks, rules, agents and skills too; records it in `~/.claude/kit-install.json`. `--release <tag>` from a release; `--check` reports drift and changes nothing; `--managed` (and `--undo`) registers `guard-bash` in managed settings; `--switch-over` removes the `~/.claude` copies but `guard-bash` once the repos register the hooks |
| `CHANGELOG.md` | What each kit release changes, and its release notes; every kit PR adds a line under `## Unreleased` |
| `test.sh` | Tests every hook, the install, the check's modes and `sync-check.sh` against throwaway repos, also on Linux (the release workflow's check) |

```bash
./tools/claude/test.sh                # the tests
./tools/claude/install.sh --check     # does ~/.claude match its recorded release?
./tools/claude/sync-check.sh --check  # do the repos' copies match?
./tools/claude/install.sh --release kit-vX.Y.Z                    # Alex installs a release's user part
./tools/claude/install.sh --switch-over --dry-run                 # the switch-over, once (guide, "The switch-over")
```
