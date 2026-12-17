<!-- Copy to CLAUDE.md at the repo's root (forge DOC-14), then delete this comment: the line after
the title must be `@AGENTS.md` (the docs check's `front-door`). Replace every <placeholder>. Keep it
under 30 lines (`cap`) and only what's Claude Code's: anything every agent needs goes in AGENTS.md.
forge-ios's CLAUDE.md is a filled-in example. -->
# CLAUDE.md

@AGENTS.md

## Claude Code only
- **Start with `/kickoff`** from forge (`~/Development/forge/.claude/skills/kickoff/SKILL.md`): read the docs, check them against this machine, and write your reading, plan and doubts in plan mode before changing anything. The order of work across repos: forge `docs/guides/working-with-claude.md`.
- **Session rules are forge's,** copied into this repo's `.claude/rules/` from forge's `tools/claude/rules/` by `sync-check.sh`: worktrees, branches and pull requests; commands in the sandbox; plan and docs passes; coordinating sessions. Track work with the `track-work` skill and forge's `tools/github/track.py`.
- **In the sandbox, run `<build tool>` as a plain command:** no `cd` before it and no redirect after it, so it runs outside Claude's sandbox. Point it at paths (`<the path option>`), and cut output with the tool's own options. Run it from your own worktree.
- **<A one-time setup or tool this repo needs on a Mac, or delete this bullet.>**
- **Skills:** `track-work` (forge)<, and this repo's own in `.claude/skills/<name>`>.
