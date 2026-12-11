# D-46 · Docs, plans and logs: one layout in every repo, checked automatically

**Status:** Decided (Alex, 2026-12-10–11: consolidate now, standardise, check automatically; no scheduled pass) · **Updated:** 2026-12-11

**Why:** each repo grew its own habits. forge logs by month and keeps one decision per file; SlicerKit keeps one long `session-log.md` and all decisions in `decisions.md`; forge-ios has no roadmap or log and keeps plans on PR branches. Some kept-current docs are over the 300-line rule (forge `architecture.md` 386, SlicerKit `design.md` 352). Alex wants it consistent, concise, and kept that way without anyone remembering to.

**The layout, in every repo** (forge, forge-ios, forge-android, SlicerKit, ViewportKit; OrcaCore keeps OrcaSlicer's own layout plus its README)
| Path | Holds | Changes |
|---|---|---|
| `README.md`, `CONTRIBUTING.md`, the agent file (`CLAUDE.md` or `AGENTS.md`) | What it is, how to help, how agents work here | Kept current |
| `docs/README.md` | The map of this repo's docs and the doc rules (or a link to forge's) | Kept current |
| Kept-current docs at `docs/` top level | What's true now; no history | Edited in place |
| `docs/decisions/` | One decision per file with an index (forge `D-nn`, SlicerKit `SK-nn`, forge-ios `FI-nn` when needed) | Status and date updated; superseded, never deleted |
| `docs/roadmap.md` | This repo's next work; forge's roadmap holds the cross-repo gates | Ticked as work lands |
| `docs/plans/<topic>.md` | Plans for work spanning sessions, with a status line | **Moved to `docs/plans/done/` with an outcome line when finished**; kept, not deleted (Alex, 2026-12-10) |
| `docs/log/<yyyy-mm>.md` | Session entries, newest first, five to ten lines | Append only |
| `docs/research/`, `docs/reports/` | Dated surveys; frozen reviews | Refreshed with a date / frozen |

**Rules (from forge's `docs/README.md`, now for every repo):** one fact in one place; about 300 lines per doc at most; kept-current docs carry no history; plans, logs and decisions hold history; comments in code say how it is and why, or nothing (agent files). **Templates** for a plan, a decision, a log entry, a research doc and a report live in forge `docs/templates/`.

**Automatic, three layers**
1. **A docs check in CI in every repo** (a small script in forge `tools/docs/`, called by each repo's workflow): broken links, doc length over the limit, missing status lines in plans and decisions, plans in `docs/plans/` marked done but not moved, log files over a month old being edited. Warnings first, then failures once the repos are clean.
2. **Every session does a docs pass on what it touched** before it ends: part of the track-work skill and the end-of-session rule in each agent file.
3. **A scheduled docs pass** (a weekly Claude run across the repos) that tidies, consolidates and opens one PR per repo for Alex to merge. Needs Alex's OK to schedule (it runs and costs on its own).

**First consolidation (one session):** apply the layout (SlicerKit's log to monthly files, forge-ios gets `docs/roadmap.md`, `docs/log/` and `docs/plans/` on `main`), split the over-long docs, add the templates and the CI check, and move finished plans to `done/`.

**Update (2026-12-11, Alex): no scheduled pass.** Clean up now while things are volatile; they'll calm. Keep the CI docs check and the per-session pass.
