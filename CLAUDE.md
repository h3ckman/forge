# CLAUDE.md

@AGENTS.md
@docs/README.md

## Claude Code only
- **Start with `/kickoff`** (`.claude/skills/kickoff/SKILL.md`): read the docs, check them against this machine, and write your reading, plan and doubts in plan mode before changing anything. The order of work across repos and the kickoff prompts: [`docs/guides/working-with-claude.md`](docs/guides/working-with-claude.md).
- **Session rules live in `tools/claude/rules/`,** linked from `.claude/rules/` and installed in `~/.claude/rules/`: worktrees, branches and pull requests; commands in the sandbox; plan and docs passes; coordinating sessions. `sync-check.sh` copies them into the other repos ([`docs/guides/claude-config.md`](docs/guides/claude-config.md)).
- **Hooks:** `guard-bash` and the settings' deny rules refuse a mistake with its fix; `check-before-stop` runs `scripts/check.sh` before a session finishes. Follow a denial's reason; never reword a command to get past it.
- **Changes to `tools/claude/`** do nothing until Alex installs them with `tools/claude/install.sh`; test them with `./tools/claude/test.sh`.
- **Skills:** `kickoff`, `track-work` (with `tools/github/track.py`), `start-child` and `child-handback`, the last three from `tools/claude/skills/`.
