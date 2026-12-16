# Templates

Copy one to start a doc of that kind (D-46). Every repo uses these; the docs check (`tools/docs/check.py`) looks for the header lines they carry.

| Template | Copy to | Header the check needs |
|---|---|---|
| [`plan.md`](plan.md) | `docs/plans/<topic>.md` | `**Status:**`; when finished, `**Outcome:**` and a move to `docs/plans/done/` |
| [`decision.md`](decision.md) | `docs/decisions/<ID>-<short-name>.md`, plus a row in the index | `**Status:** … · **Updated:** <date>` |
| [`research.md`](research.md) | `docs/research/<topic>.md` | The date it was researched |
| [`report.md`](report.md) | `docs/reports/<yyyy-mm-dd>-<topic>.md` | The date, and "frozen" |

**The front door and the layout** (DOC-12–15). A repo adopts them in the order [`guides/adopting-the-docs-layout.md`](../guides/adopting-the-docs-layout.md) gives. The two agent files are named `-md.md` here so Claude Code doesn't load them as live instructions.

| Template | Copy to | What the check needs |
|---|---|---|
| [`agents-md.md`](agents-md.md) | `AGENTS.md` | At most 80 lines (`cap`) |
| [`claude-md.md`](claude-md.md) | `CLAUDE.md` | `@AGENTS.md` after the title, at most 30 lines (`front-door`, `cap`) |
| [`conventions.md`](conventions.md) | `CONVENTIONS.md` | Every rulebook listed (`rules-index`), at most 150 lines |
| [`rulebook.md`](rulebook.md) | `docs/conventions/<subject>.md` | `### N. Title` rules ending in `**Check:**` (`rule`), at most 400 lines |
| [`docs-map.md`](docs-map.md) | `docs/README.md` | No status line (`readme`) |
| [`layout.toml`](layout.toml) | `docs/layout.toml` | The format in forge's `tools/docs/checks/config.py` |

Keep each doc under about 1000 lines; link instead of copying ([`conventions/docs.md`](../conventions/docs.md), DOC-1 and DOC-6).
