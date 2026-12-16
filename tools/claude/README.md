# Claude Code's hooks, rules and the repo check ([h3ckman/forge#128](https://github.com/h3ckman/forge/issues/128))

The source of the safeguards around Claude Code sessions in the Forge repos (D-64). `~/.claude` holds an installed copy, and every repo's `scripts/check.sh` is a copy of `check.sh`. How they fit together, how to change and install them, and how to answer a denial: [`docs/guides/claude-config.md`](../../docs/guides/claude-config.md).

| File | What |
|---|---|
| `check.sh` | The repo check's base. Every repo's `scripts/check.sh` is a copy of it |
| `check.repo.example.sh` | An example of a repo's layer, `scripts/check.repo.sh` |
| `sync-check.sh` | Copies `check.sh` into forge and every Forge repo beside it (`--to <folder>` for one checkout); `--check` lists the copies that differ |
| `hooks/guard-bash.sh` | PreToolUse on Bash: denies mistakes that have already happened, with the fix |
| `hooks/lint-workflows.sh` | PostToolUse on Edit and Write: actionlint on edited GitHub workflows |
| `hooks/check-before-stop.sh` | Stop: runs `scripts/check.sh` and sends a failing session back, up to three times |
| `hooks/session-start.sh` | SessionStart: git hooks on, worktree setup, and short warnings |
| `rules/` | The rules files, installed in `~/.claude/rules/` |
| `agents/` | The read-only role agents (`reviewer`, `researcher`, `verifier`), installed in `~/.claude/agents/` |
| `skills/` | The skills, installed in `~/.claude/skills/`: `child-handback`, and `start-child` with a brief template per role |
| `settings-fragment.json` | The hook-related settings, merged into `~/.claude/settings.json` |
| `install.sh` | Installs all of it (Alex, from a terminal); `--check` reports drift and changes nothing |
| `test.sh` | Tests every hook, the install and the check's modes against throwaway repos |

```bash
./tools/claude/test.sh                # the tests
./tools/claude/install.sh --check     # does ~/.claude match this checkout?
cd ~/Development/forge && git pull && ./tools/claude/install.sh   # Alex installs
```
