# CLAUDE.md

@AGENTS.md

## Claude Code only
- **Start with `/kickoff`** (`.claude/skills/kickoff/SKILL.md`): read the docs, check them against this machine, and write your reading, plan and doubts in plan mode before changing anything. The order of work across repos and the kickoff prompts: [`docs/guides/working-with-claude.md`](docs/guides/working-with-claude.md).
- **Session rules are the kit's:** `tools/claude/rules/`, written into `.claude/rules/` here and in every repo by a kit release (D-66): worktrees, branches and pull requests; commands in the sandbox; plan and docs passes; coordinating sessions; CI; dependencies; and `engineering.md` when a session reads code ([`docs/guides/claude-config.md`](docs/guides/claude-config.md)).
- **Hooks:** `guard-bash` and the settings' deny rules refuse a mistake with its fix; `check-before-stop` runs `scripts/check.sh` before a session finishes. Follow a denial's reason; never reword a command to get past it.
- **Changes to `tools/claude/`** reach sessions only in a kit release; test them with `./tools/claude/test.sh`.
- **Skills:** `kickoff` (forge's own), and the kit's `track-work` (with `tools/github/track.py`), `start-child`, `child-handback`, `merge-slice`, `docs-lookup` and `kit-release`.
