# Templates

Copy one to start a doc of that kind (D-46). Every repo uses these; the docs check (`tools/docs/check.py`) looks for the header lines they carry.

| Template | Copy to | Header the check needs |
|---|---|---|
| [`plan.md`](plan.md) | `docs/plans/<topic>.md` | `**Status:**`; when finished, `**Outcome:**` and a move to `docs/plans/done/` |
| [`decision.md`](decision.md) | `docs/decisions/<ID>-<short-name>.md`, plus a row in the index | `**Status:** … · **Updated:** <date>` |
| [`log-entry.md`](log-entry.md) | The top of `docs/log/<yyyy-mm>.md` | None (five to ten lines) |
| [`research.md`](research.md) | `docs/research/<topic>.md` | The date it was researched |
| [`report.md`](report.md) | `docs/reports/<yyyy-mm-dd>-<topic>.md` | The date, and "frozen" |

Keep each doc under about 300 lines; link instead of copying (`../README.md`, the rules).
