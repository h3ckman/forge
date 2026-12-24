# D-46 · Docs and plans: one layout in every repo, checked automatically

**Status:** Decided (Alex, 2026-12-10–11: consolidate now, standardise, check automatically; no scheduled pass; 2026-12-13: no session log; 2026-12-16: area folders, rules in `docs/conventions/`) · **Updated:** 2026-12-23

**Why:** each repo grew its own habits. forge logs by month and keeps one decision per file; SlicerKit keeps one long `session-log.md` and all decisions in `decisions.md`; forge-ios has no roadmap or log and keeps plans on PR branches. Some kept-current docs are over the 300-line rule (forge `architecture.md` 386, SlicerKit `design.md` 352). Alex wants it consistent, concise, and kept that way without anyone remembering to.

**The layout, in every repo** (forge, forge-ios, forge-android, SlicerKit, sampo-3d; OrcaCore keeps OrcaSlicer's own layout plus its README)
| Path | Holds | Changes |
|---|---|---|
| `README.md`, `CONTRIBUTING.md` | What it is, how to help | Kept current |
| `AGENTS.md`, the one instructions file, with `CLAUDE.md` as the one line `@AGENTS.md` (DOC-14; Alex, 2026-12-23) | The agent front door: how agents work here | Kept current |
| `CONVENTIONS.md` | The index of the repo's rulebooks, when it has them | Kept current |
| `docs/README.md` | The map of this repo's docs; no rules | Kept current |
| `docs/conventions/` | Rulebooks; forge's `docs.md` holds the shared doc rules (`DOC-n`) | Kept current; rule numbers never reused |
| Kept-current docs at `docs/` top level or in area folders (`docs/<area>/`) | What's true now; no history | Edited in place |
| `docs/decisions/` | One decision per file with an index (forge `D-nn`, SlicerKit `SK-nn`, forge-ios `FI-nn` when needed) | Status and date updated; superseded, never deleted |
| `docs/roadmap.md` | This repo's next work; forge's roadmap holds the cross-repo gates | Ticked as work lands |
| `docs/plans/<topic>.md` | Plans for work spanning sessions, with a status line | **Moved to `docs/plans/done/` with an outcome line when finished**; kept, not deleted (Alex, 2026-12-10) |
| `docs/research/`, `docs/reports/` | Dated surveys; frozen reviews | Refreshed with a date / frozen |

**Rules (forge's [`docs/conventions/docs.md`](../conventions/docs.md), for every repo):** one fact in one place; about 1000 lines per doc at most, with the docs check warning past 700; kept-current docs carry no history; plans and decisions hold history, with git, issues and release notes; comments in code say how it is and why, or nothing (agent files). **Templates** for a plan, a decision, a research doc and a report live in forge `docs/templates/`.

**Automatic, three layers**
1. **A docs check in CI in every repo** (a small script in forge `tools/docs/`, called by each repo's workflow): broken links, doc length over the limit, missing status lines in plans and decisions, plans in `docs/plans/` marked done but not moved. Warnings first, then failures once the repos are clean.
2. **Every session does a docs pass on what it touched** before it ends: part of the track-work skill and the end-of-session rule in each agent file.
3. **A scheduled docs pass** (a weekly Claude run across the repos) that tidies, consolidates and opens one PR per repo for Alex to merge. Needs Alex's OK to schedule (it runs and costs on its own).

**First consolidation (one session):** apply the layout (SlicerKit's log to monthly files, forge-ios gets `docs/roadmap.md`, `docs/log/` and `docs/plans/` on `main`), split the over-long docs, add the templates and the CI check, and move finished plans to `done/`.

**Update (2026-12-11, Alex): no scheduled pass.** Clean up now while things are volatile; they'll calm. Keep the CI docs check and the per-session pass.

**Update (2026-12-13, Alex): no session log.** "Drop it. Remove the rules. Delete the files." `docs/log/` is gone from every repo, with its rule, template, union-merge lines and the docs check's log warning ([h3ckman/forge#115](https://github.com/h3ckman/forge/issues/115)). Issues, PR descriptions with their release notes, commits and plan status lines already tell the story; the log repeated them and caused most merge conflicts. What it carried goes elsewhere: learnings and cross-repo notes in the issue's closing comment (`track.py close`), version bumps in release notes (D-57), open questions in issues. Git history keeps the old logs.

**Update (2026-12-16, Alex): raised from about 300 to 1000 lines; the check warns at 700.** "Raise the global limit in rules to 1000 and warn in the check at 700." The 300-line limit split plans into companion files that were harder to follow than one longer plan ([h3ckman/forge#177](https://github.com/h3ckman/forge/issues/177)). `tools/docs/check.py` defaults to `--max-lines 700`, still a warning; the exemptions are unchanged.

**Update (2026-12-16, Alex): area folders, and the doc rules move to `docs/conventions/docs.md`.** "Move doc conventions out of the docs README into conventions/docs.md and let README be more of a 'find my way around the docs' type doc." Kept-current docs may sit in area folders (`docs/<area>/`) of three or more docs, so a repo with many docs can group them; only `README.md` and `roadmap.md` must stay at the top of `docs/`. The shared doc rules live in forge's [`docs/conventions/docs.md`](../conventions/docs.md), cited as `DOC-n` with today's numbers kept; each repo's `docs/README.md` is a map with no rules. The layout adds `AGENTS.md` as the agent front door (`CLAUDE.md` imports it), `CONVENTIONS.md` as the index of a repo's rulebooks, and `docs/conventions/` for the rulebooks. forge-ios is the first repo regrouped ([h3ckman/forge-ios#297](https://github.com/h3ckman/forge-ios/issues/297), [h3ckman/forge#179](https://github.com/h3ckman/forge/issues/179)); the docs check learns the layout from a per-repo `docs/layout.toml`.

**Update (2026-12-23, Alex, [h3ckman/forge#386](https://github.com/h3ckman/forge/issues/386)): `AGENTS.md` is the one instructions file.** Each repo's `CLAUDE.md` is the single line `@AGENTS.md`, and instructions change only in `AGENTS.md` (DOC-14): "Let's do it and add a rule to never change CLAUDE.md only AGENTS.md .. if there isn't one then create it and migrate." The rules live in `.agents/rules/`, with `.claude/rules/` linking to them (kit 1.6.0; [`plans/agents-layout.md`](../plans/agents-layout.md)).
