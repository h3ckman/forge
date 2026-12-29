# Docs

The plan for every Forge repo. Licensed [CC BY 4.0](LICENSE): share and adapt with credit. App screens live in the app repos (`forge-ios/docs/`, `forge-android/docs/`); SlicerKit and sampo-3d keep their own docs. The rules for writing docs in every repo are in [`conventions/docs.md`](conventions/docs.md).

## Where to start

| To find | Read |
|---|---|
| What Thingforge is, in one page | [`summary.md`](summary.md), then [`overview.md`](overview.md) |
| What's next, and the gates | [`roadmap.md`](roadmap.md) |
| Why something is the way it is | [`decisions/`](decisions/README.md) |
| How the pieces fit | [`architecture.md`](architecture.md) and [`flows.md`](flows.md) |
| How to work here with Claude | [`guides/working-with-claude.md`](guides/working-with-claude.md) and [`guides/github.md`](guides/github.md) |
| How to write or change a doc | [`conventions/docs.md`](conventions/docs.md) and [`templates/`](templates/README.md) |

## Map

**Kept current** (what's true now; edited in place)

| Doc | For |
|---|---|
| [`summary.md`](summary.md) | The whole project in one page, to share: goal, principles, what it solves, layers and why they're split, status |
| [`overview.md`](overview.md) | Vision, principles, scope ladder, glossary |
| [`glossary.md`](glossary.md) | The words people see in every Thingforge app, and the words never used |
| [`roadmap.md`](roadmap.md) | Gates, phases, tasks, spikes, the 1.0 bar |
| [`architecture.md`](architecture.md) | Principles, components, package boundaries, printer connectors, the hub API and the slicer engine contract |
| [`flows.md`](flows.md) | The key flows step by step: slice and print, design, scan, notifications |
| [`data-layout.md`](data-layout.md) | What Forge writes inside a project folder |
| [`operations.md`](operations.md) | Deployment, security model, failure modes, the spikes that de-risk it |
| [`ui-design.md`](ui-design.md) | Layout classes, the Workspace, slicer picker, components, tokens (every app) |
| [`platforms.md`](platforms.md) | What's shared across iOS, Android, and the web, and what's native |
| [`design-pipeline.md`](design-pipeline.md) | Model creation on device and opt-in AI, and [how photo to 3D works](design-pipeline.md#how-photo-to-3d-works) |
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
| [`guides/rust.md`](guides/rust.md) | How every repo with Rust sets it up: the toolchain pin and its policy, dependencies, bindings, checks and binary releases (D-55) |
| [`guides/releases.md`](guides/releases.md) | The release note in every PR, how releases and changelogs are built from it, versions, and the metrics (D-57) |
| [`guides/claude-config.md`](guides/claude-config.md) | Claude Code's hooks, rules and settings, and the repo check every repo runs: the layers, how to change, test and install them, and how to answer a denial (D-64) |
| [`guides/weekly-run.md`](guides/weekly-run.md) | The weekly run: what it reports on each repo's dependencies and branches, the caller for other repos, and how to read and act on its weekly-maintenance issue |
| [`guides/mac-runner.md`](guides/mac-runner.md) | Alex's Mac as an optional GitHub runner: start and stop it, set it up or remove it, and what keeps strangers' code out (D-70) |
| [`guides/adopting-the-docs-layout.md`](guides/adopting-the-docs-layout.md) | How a repo takes on the agent front door and the shared docs layout, step by step, with the check for each step |
| [`guides/licenses.md`](guides/licenses.md) | Third-party licenses: one checked list per repo (D-73), the format, the `licenses` check, the crate script, and each repo's list and notices |

**Rules, decisions and plans**

| Folder | For |
|---|---|
| [`conventions/`](conventions/docs.md) | The shared doc rules for every repo (`DOC-n`) and the layout they share (D-46) |
| [`decisions/`](decisions/README.md) | One file per decision (D-01 …), the index, and [open questions](decisions/questions.md) |
| [`plans/`](plans/README.md) | Plans for work spanning sessions, with a status line; moved to [`plans/done/`](plans/done/) with an outcome line when finished |
| [`templates/`](templates/README.md) | Templates for a plan, a decision, a research doc, a report: used by every repo (D-46) |

**Dated records** (written once, not updated)

| Folder | For |
|---|---|
| [`reports/`](reports/) | Point-in-time reviews, e.g. the first reality check (2026-12-09), the [strategy review](reports/2026-12-10-strategy-review.md) (2026-12-10), the [front desk's dry run](reports/2026-12-22-front-desk-dry-run.md) (2026-12-22) |
| [`research/`](research/) | Surveys of what exists (refreshed now and then, with a date): [`landscape.md`](research/landscape.md) (projects, APIs, licenses), [`ux-landscape.md`](research/ux-landscape.md) (how other apps design the same screens), [`catalogue-apis.md`](research/catalogue-apis.md) (model sites' official APIs), [`market-gaps.md`](research/market-gaps.md) (who serves each step, the gaps, and where Forge, SlicerKit and OrcaCore fit), [`sketch-mcp.md`](research/sketch-mcp.md) (Sketch's MCP server and Apple's kit in the design flow), [`printed-icon.md`](research/printed-icon.md) (drawing the icon as if it were being printed, for the welcome), [`apple-frameworks.md`](research/apple-frameworks.md) (Apple frameworks to build on, and their order), [`docs-mcp-servers.md`](research/docs-mcp-servers.md) (Context7, "Docs7" and other documentation MCP servers, and what they'd cost our sessions), [`parallel-agents-code-state.md`](research/parallel-agents-code-state.md) (how many agents and one person should hold and move code: worktrees, branches, reviews), [`scad-engine.md`](research/scad-engine.md) (what ScadBox shows, what the OpenSCAD language demands, and what we can build on), [`dimforge.md`](research/dimforge.md) (dimforge's Rust geometry, determinism and GPU work, and what the SCAD engine takes from it), [`dependency-currency.md`](research/dependency-currency.md) (how far each repo's toolchains and dependencies have fallen behind, and what catching up gives us), [`ai-models.md`](research/ai-models.md) (AI models for making things: what exists, what fits each device and license, with its [catalog](research/ai-models-catalog.md) and CSV data), [`photo-to-3d.md`](research/photo-to-3d.md) (TripoSR and the fast single-image models, for a printable mesh on an iPhone or iPad), [`3d-memory-and-reuse.md`](research/3d-memory-and-reuse.md) (memory limits on each platform, a device map, wgpu 31 and memory, and what Sampo3D could reuse, with its [candidates](research/3d-reuse-candidates.csv)), [`front-desk.md`](research/front-desk.md) (public chats, issue-to-PR agents, their incidents and the rules for an AI front desk), [`apple-silicon-ml.md`](research/apple-silicon-ml.md) (the Neural Engine, the GPU's matrix units and unified memory on Apple silicon: limits, timings and what they mean for our models), [`plugins-and-downloaded-code.md`](research/plugins-and-downloaded-code.md) (what Apple lets an app download, run and let people make; Paseo's plug-ins as precedent; AI-written generators, hub plug-ins and the design rules we borrow) |

