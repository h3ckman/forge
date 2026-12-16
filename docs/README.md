# Docs

The plan for every Forge repo. Licensed [CC BY 4.0](LICENSE): share and adapt with credit. App screens live in the app repos (`forge-ios/docs/`, `forge-android/docs/`); SlicerKit and ViewportKit keep their own docs.

## Map

**Kept current** (what's true now; edited in place)

| Doc | For |
|---|---|
| [`summary.md`](summary.md) | The whole project in one page, to share: goal, principles, what it solves, layers and why they're split, status |
| [`overview.md`](overview.md) | Vision, principles, scope ladder, glossary |
| [`roadmap.md`](roadmap.md) | Gates, phases, tasks, spikes, the 1.0 bar |
| [`architecture.md`](architecture.md) | Principles, components, package boundaries, printer connectors, the hub API and the slicer engine contract |
| [`flows.md`](flows.md) | The key flows step by step: slice and print, design, scan, notifications |
| [`data-layout.md`](data-layout.md) | What Forge writes inside a project folder |
| [`operations.md`](operations.md) | Deployment, security model, failure modes, the spikes that de-risk it |
| [`ui-design.md`](ui-design.md) | Layout classes, the Workspace, slicer picker, components, tokens (every app) |
| [`platforms.md`](platforms.md) | What's shared across iOS, Android, and the web, and what's native |
| [`design-pipeline.md`](design-pipeline.md) | Model creation on device and opt-in AI |
| [`scanning.md`](scanning.md) | Scan quality, quick vs detailed path, the Mac helper |
| [`content-policy.md`](content-policy.md) | What Discover shows and filters, reports and hiding, licences and credit for every source |

**Guides** (how-to, kept current)

| Doc | For |
|---|---|
| [`guides/print-server.md`](guides/print-server.md) | What the Pi setup does, step by step (the scripts are in `infra/pi`) |
| [`guides/orca-cli.md`](guides/orca-cli.md) | OrcaSlicer's command line, for the hub and tests; exact flags per version in [`guides/orca-cli-flags.md`](guides/orca-cli-flags.md) (generated) |
| [`guides/catalogue-sources.md`](guides/catalogue-sources.md) | Registering Thingforge with MyMiniFactory and Thingiverse, and the email to MyMiniFactory (Alex's steps, D-59) |
| [`guides/working-with-claude.md`](guides/working-with-claude.md) | Chat ↔ Code relay, start ritual, order of work across repos, kickoff prompts |
| [`guides/github.md`](guides/github.md) | Issues, the Project, labels, milestones, and the GitHub settings we use (D-37) |
| [`guides/releases.md`](guides/releases.md) | The release note in every PR, how releases and changelogs are built from it, versions, and the metrics (D-57) |
| [`guides/claude-config.md`](guides/claude-config.md) | Claude Code's hooks, rules and settings, and the repo check every repo runs: the layers, how to change, test and install them, and how to answer a denial (D-64) |

**Decisions and plans**

| Folder | For |
|---|---|
| [`decisions/`](decisions/README.md) | One file per decision (D-01 …), the index, and [open questions](decisions/questions.md) |
| [`plans/`](plans/README.md) | Plans for work spanning sessions, with a status line; moved to [`plans/done/`](plans/done/) with an outcome line when finished |
| [`templates/`](templates/README.md) | Templates for a plan, a decision, a research doc, a report: used by every repo (D-46) |

**Dated records** (written once, not updated)

| Folder | For |
|---|---|
| [`reports/`](reports/) | Point-in-time reviews, e.g. the first reality check (2026-12-09), the [strategy review](reports/2026-12-10-strategy-review.md) (2026-12-10) |
| [`research/`](research/) | Surveys of what exists (refreshed now and then, with a date): [`landscape.md`](research/landscape.md) (projects, APIs, licenses), [`ux-landscape.md`](research/ux-landscape.md) (how other apps design the same screens), [`catalogue-apis.md`](research/catalogue-apis.md) (model sites' official APIs), [`market-gaps.md`](research/market-gaps.md) (who serves each step, the gaps, and where Forge, SlicerKit and OrcaCore fit), [`sketch-mcp.md`](research/sketch-mcp.md) (Sketch's MCP server and Apple's kit in the design flow), [`printed-icon.md`](research/printed-icon.md) (drawing the icon as if it were being printed, for the welcome) |
- [`research/apple-frameworks.md`](research/apple-frameworks.md): Apple frameworks to build on (Live Activities, widgets, Quick Look, share extension, AR, NFC, App Intents…) and their order

## Rules (to stay accurate without getting long)
1. **One fact, one place.** Link to it; don't copy it. If two docs need it, one owns it.
2. **Kept-current docs say what's true now.** No revision histories inside them; history is in git, issues and release notes.
3. **One decision per file, about a page.** Change its status and date when it changes; when it's replaced, mark it Superseded and link the new one. Never delete one.
4. **Plans finish in `plans/done/`.** Write one in `plans/` (from the template) when work spans sessions, with a status line; when it lands, move anything lasting into a decision or a kept-current doc, add an outcome line, and move it to `plans/done/`. Never delete one.
5. **Reports are frozen.** Fold their corrections into the kept-current docs once; the report stays as history.
6. **About 1000 lines per doc, at most; the docs check warns past 700.** Past that, split it or move history out. Generated docs are exempt.
7. **Paths in backticks are relative to `docs/`** unless they start with a repo name (`forge-ios/docs/…`) or `infra/`.
8. **Start from a template** (`templates/`) for a plan, decision, research doc, or report.
9. **End every session with a docs pass** on what it touched: status lines, links, finished plans to `plans/done/`. No session log (D-46): learnings and cross-repo notes go in the issue's closing comment, version bumps in release notes, open questions in issues.
10. **American English, everywhere people read** (Alex, 2026-12-15). This covers docs, UI text, comments and code identifiers in every Forge-family repo: color, behavior, center, gray, license (noun and verb), catalog, canceled, and -ize endings. Third-party names, quotes and license texts keep their own spelling.
11. **Business detail stays private** (Alex, 2026-12-15). Business ideas, pricing, paid plans, partners, detailed rollout and launch timing, and anything a competitor shouldn't read go in the private forge-business repo. A public doc may say a business matter exists and name the repo, but gives no detail. General rollout is fine.

## The layout in every repo (D-46)
forge, forge-ios, forge-android, SlicerKit and ViewportKit share one layout and these rules. Each repo's `docs/README.md` maps its own docs and links here for the rules.

| Path | Holds |
|---|---|
| `README.md`, `CONTRIBUTING.md`, `CLAUDE.md` or `AGENTS.md` | What it is, how to help, how agents work here |
| `docs/README.md` | The repo's doc map (rules: this file) |
| `docs/*.md` | Kept-current docs: what's true now |
| `docs/roadmap.md` | The repo's next work (forge's holds the cross-repo gates) |
| `docs/decisions/` | One decision per file with an index (forge `D-nn`, SlicerKit `SK-nn`, forge-ios `FI-nn`), when the repo needs its own |
| `docs/plans/`, `docs/plans/done/` | Plans with a status line; finished ones with an outcome line |
| `docs/research/`, `docs/reports/` | Dated surveys; frozen reviews |

**Checked automatically:** `tools/docs/check.py` (in forge) finds broken relative links, docs over 700 lines (the rule's limit is 1000), plans and decisions without a status line, and finished plans still in `plans/`. It runs in each repo's CI through forge's reusable workflow `.github/workflows/docs-check.yml`; warnings for now, failures once the repos are clean. Run it locally with `python3 ~/Development/forge/tools/docs/check.py <repo>`.
