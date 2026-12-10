# Docs

The plan for every Forge repo. Licensed [CC BY 4.0](LICENSE): share and adapt with credit. App screens live in the app repos (`forge-ios/docs/`, `forge-android/docs/`); SlicerKit keeps its own docs.

## Map

**Kept current** (what's true now; edited in place)

| Doc | For |
|---|---|
| [`summary.md`](summary.md) | The whole project in one page, to share: goal, principles, what it solves, layers and why they're split, status |
| [`pitch.md`](pitch.md) | Explaining it by audience: what to say, which files to show, in what order |
| [`overview.md`](overview.md) | Vision, principles, scope ladder, glossary |
| [`roadmap.md`](roadmap.md) | Gates, phases, tasks, spikes, the 1.0 bar |
| [`architecture.md`](architecture.md) | Components, package boundaries, flows, data layout, security |
| [`ui-design.md`](ui-design.md) | Layout classes, the Workspace, slicer picker, components, tokens (every app) |
| [`platforms.md`](platforms.md) | What's shared across iOS, Android, and the web, and what's native |
| [`design-pipeline.md`](design-pipeline.md) | Model creation on device and opt-in AI |
| [`scanning.md`](scanning.md) | Scan quality, quick vs detailed path, the Mac helper |

**Guides** (how-to, kept current)

| Doc | For |
|---|---|
| [`guides/print-server.md`](guides/print-server.md) | What the Pi setup does, step by step (the scripts are in `infra/pi`) |
| [`guides/orca-cli.md`](guides/orca-cli.md) | OrcaSlicer's command line, for the hub and tests; exact flags per version in [`guides/orca-cli-flags.md`](guides/orca-cli-flags.md) (generated) |
| [`guides/working-with-claude.md`](guides/working-with-claude.md) | Chat ↔ Code relay, start ritual, order of work across repos, kickoff prompts |
| [`guides/github.md`](guides/github.md) | Issues, the Project, labels, milestones, and the GitHub settings we use (D-37) |

**Decisions and plans**

| Folder | For |
|---|---|
| [`decisions/`](decisions/README.md) | One file per decision (D-01 …), the index, and [open questions](decisions/questions.md) |
| [`plans/`](plans/README.md) | Short-lived plans for the next piece of work; deleted when it lands |

**Dated records** (written once, not updated)

| Folder | For |
|---|---|
| [`log/`](log/) | What happened, session by session; one file per month |
| [`reports/`](reports/) | Point-in-time reviews, e.g. the first reality check (2026-12-09), the [strategy review](reports/2026-12-10-strategy-review.md) (2026-12-10) |
| [`research/`](research/) | Surveys of what exists (refreshed now and then, with a date): [`landscape.md`](research/landscape.md) (projects, APIs, licenses), [`ux-landscape.md`](research/ux-landscape.md) (how other apps design the same screens), [`catalogue-apis.md`](research/catalogue-apis.md) (model sites' official APIs), [`market-gaps.md`](research/market-gaps.md) (who serves each step, the gaps, and where Forge, SlicerKit and OrcaCore fit) |

## Rules (to stay accurate without getting long)
1. **One fact, one place.** Link to it; don't copy it. If two docs need it, one owns it.
2. **Kept-current docs say what's true now.** No revision histories inside them; history is in git and `log/`.
3. **One decision per file, about a page.** Change its status and date when it changes; when it's replaced, mark it Superseded and link the new one. Never delete one.
4. **Plans are temporary.** Write one in `plans/` when work spans sessions; when it lands, move anything lasting into a decision or a kept-current doc, then delete the plan.
5. **Log entries are five to ten lines.** One file per month (`log/2026-12.md`), newest first.
6. **Reports are frozen.** Fold their corrections into the kept-current docs once; the report stays as history.
7. **About 300 lines per doc, at most.** Past that, split it or move history out. (`architecture.md` is over and due for a split.)
8. **Paths in backticks are relative to `docs/`** unless they start with a repo name (`forge-ios/docs/…`) or `infra/`.
