<!-- Copy to AGENTS.md at the repo's root (forge DOC-14), then delete this comment.
Replace every <placeholder>, and drop the rows and bullets that don't apply. Filled in, it stays
under 80 lines (the docs check's `cap`): detail goes in docs/ and is linked from here.
Paths are in backticks: make each one a link once its file exists, since a link to a missing file
fails the docs check. forge-ios's AGENTS.md is a filled-in example.
This is the repo's one instructions file (forge DOC-14): every instruction goes here, Claude's
included, and CLAUDE.md stays the one line @AGENTS.md (the claude-md.md template). -->
# Agent guide: <repo>

<One or two sentences: what this repo is, its language, and what it builds or ships.> This file is the start for every agent, and for people too. The plan and decisions for every Forge repo live in [forge](https://github.com/h3ckman/forge) (its `docs/`, decisions `D-nn`); clone it beside this repo as `../forge`. Read it by path; changes there run in a session there.

## Start here
1. **The kickoff steps** in forge's `.claude/skills/kickoff/SKILL.md` (in Claude Code, `/kickoff`): read the docs, check them against this machine, and write your reading, plan and doubts before changing anything. The order of work across repos: forge `docs/guides/working-with-claude.md`.
2. This file, then `CONVENTIONS.md`: the repo-wide rules and the index of rulebooks.
3. The rulebook for what you touch:
   - <a kind of file or an area>: `docs/conventions/<subject>.md`;
   - <another kind of file>: `docs/conventions/<subject>.md`;
   - docs: forge's [shared doc rules](https://github.com/h3ckman/forge/blob/main/docs/conventions/docs.md), and this repo's own in `docs/conventions/docs.md` if it has them.
4. The map of the docs, `docs/README.md`; find a doc as `CONV-<n>` says.
5. Your task's issue, and its plan in this repo's `docs/plans/` or forge's.

## Hard rules
One line each; the rule itself is in `CONVENTIONS.md`.
- **Ask Alex first** for anything on the list in `CONV-<n>`.
- **Session rules are forge's kit** (forge D-66): this repo's `.agents/rules/`, written by a kit release; read the ones that apply before you act (Claude Code loads them through `.claude/rules/` links). Track work with the `track-work` skill and forge's `tools/github/track.py`.
- **Hooks** (Claude Code): `guard-bash` and the settings' deny rules refuse a mistake with its fix, and `check-before-stop` runs `scripts/check.sh` before a session finishes. Follow a denial's reason; never reword a command to get past it. Without them, run `./scripts/check.sh` yourself before you say you're done.
- **Never weaken a check.** `scripts/check.sh`, `scripts/check.repo.sh` and `.githooks/` come from forge; fix what they report.
- **Nothing secret in git:** `CONV-<n>`.
- **Licenses:** an SPDX line first in every source file; check new dependencies, code and assets against forge D-23 (`CONV-<n>`).
- **No Claude attribution** in commits or pull requests (`CONV-<n>`).
- **<A rule specific to this repo>** (`CONV-<n>`).

## Where things live
| What | Where |
|---|---|
| The repo's rules, the rulebooks | `CONVENTIONS.md`, `docs/conventions/` |
| The kit's session rules; skills | `.agents/rules/`; `.claude/skills/<name>/SKILL.md`, step lists any agent can follow |
| <An area of the docs> | `docs/<area>/` |
| What's next, plans, frozen reports | `docs/roadmap.md`, `docs/plans/`, `docs/reports/` |
| <The code> | `<path>` |
| <Tests> | `<path>` |
| Decisions, doc templates | forge `docs/decisions/`, forge `docs/templates/` |

<One or two sentences on anything about the layout that surprises newcomers, or delete this line.>

## Build
<What opens or builds straight from a clone, and any local file to copy first (from its `.example`).>

```bash
<the build command, as one plain line>
```

## Test
```bash
<the test command, as one plain line>
./scripts/check.sh
```

<Where the rest of the commands live, such as a rulebook's *Commands* section, or delete this line.>

## Done means
`CONV-<n>` in `CONVENTIONS.md`, and `scripts/check.sh` passing.
