# Claude Code's hooks, rules and the repo check ([h3ckman/forge#128](https://github.com/h3ckman/forge/issues/128))

The source of the safeguards around Claude Code sessions in the Forge repos (D-64). Every repo's `scripts/check.sh` is a copy of `check.sh`, and its `.claude/` holds copies of the rules, agents, hooks and kit skills (forge's `.claude/` links here instead); until the switch-over, `~/.claude` holds an installed copy too. How they fit together, how to change and install them, and how to answer a denial: [`docs/guides/claude-config.md`](../../docs/guides/claude-config.md).

| File | What |
|---|---|
| `check.sh` | The repo check's base. Every repo's `scripts/check.sh` is a copy of it |
| `check.repo.example.sh` | An example of a repo's layer, `scripts/check.repo.sh` |
| `sync-check.sh` | Copies `check.sh` into every Forge repo's `scripts/`, the rules, agents, hooks and kit skills into its `.claude/`, and the hooks block into its `.claude/settings.json` where it has one (`--hooks` adds it; `--to <folder>` for one checkout); `--check` lists each copy as same, differs or missing; `--no-check-script` leaves `scripts/check.sh` out, for a repo without the repo check |
| `hooks/guard-bash.sh` | PreToolUse on Bash: denies mistakes that have already happened, with the fix |
| `hooks/lint-workflows.sh` | PostToolUse on Edit and Write: actionlint on edited GitHub workflows |
| `hooks/check-before-stop.sh` | Stop: runs `scripts/check.sh` and sends a failing session back, up to three times |
| `hooks/session-start.sh` | SessionStart: git hooks on, a background fetch, and short warnings, such as copies that differ from forge's `origin/main` |
| `hooks/agent-guard.sh` | PreToolUse for the role agents, called from their frontmatter: no push or `gh` for any role, and each role's own limits |
| `rules/` | The rules files, copied into each repo's `.claude/rules/` |
| `agents/` | The role agents (`architect`, `engineer`, `reviewer`, `researcher`, `verifier`), copied into each repo's `.claude/agents/` |
| `skills/` | The skills, copied into each repo's `.claude/skills/`: `child-handback`, `track-work`, and `start-child` with a brief template per role |
| `settings-fragment.json` | The hook-related settings, merged into `~/.claude/settings.json` |
| `settings-hooks.json` | The hooks' registration for each repo's `.claude/settings.json`: the fragment's hooks, run from the repo's `.claude/hooks/` |
| `install.sh` | Merges the fragment into `~/.claude/settings.json`, and until the switch-over installs the hooks, rules, agents and skills there too (Alex, from a terminal); `--check` reports drift and changes nothing; `--switch-over` removes the `~/.claude` copies once the repos register the hooks |
| `test.sh` | Tests every hook, the install, the check's modes and `sync-check.sh` against throwaway repos |

```bash
./tools/claude/test.sh                # the tests
./tools/claude/install.sh --check     # does ~/.claude match this checkout?
./tools/claude/sync-check.sh --check  # do the repos' copies match?
cd ~/Development/forge && git pull && ./tools/claude/install.sh   # Alex installs
./tools/claude/install.sh --switch-over --dry-run                 # the switch-over, once (guide, "The switch-over")
```
