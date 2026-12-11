# How we track work on GitHub

_D-37. Applies to every repo: forge, forge-ios, forge-android, SlicerKit, ViewportKit, and the OrcaCore fork (h3ckman/OrcaCore). Claude follows this automatically (the `track-work` skill and each repo's agent file); it's written so a person can read it and do the same by hand. Free on public repos under a personal account._

## Where things live (one fact, one place)
| Kind of thing | Home |
|---|---|
| A piece of work: task, bug, feature, research question, idea for later | **An issue**, in the repo where the change lands. Work across repos: one issue where most of it happens, linking the others |
| Status across all repos, the roadmap timeline, the charts | **The Forge Project** ([users/h3ckman/projects/1](https://github.com/users/h3ckman/projects/1)) |
| Phases, gates, the order of work | `docs/roadmap.md` (each line links its issue) |
| Why we chose something | `docs/decisions/` (links the issue that raised it) |
| What happened in a session | `docs/log/` (links the issues it touched) |

Issues link to docs instead of repeating them.

## The lifecycle (every piece of work)
| Step | What happens | Command (`tools/github/track.py`) |
|---|---|---|
| 1. Open | Before the work starts (or as an idea for later): the right form, labels, milestone, Size; it joins the Project as **Backlog** or **Next** | `track.py open forge "Calibrate the Ender on Klipper" --type task --area printer --size M --milestone "Phase 0: Klipper on the Ender" --what "…" --done "PID hotend; PID bed; …"` |
| 2. Start | **In progress**, in this week's Iteration | `track.py start forge#8` |
| 3. Progress | For work over several sessions: a dated progress note | `track.py note forge#8 "PID done: hotend 22.1/1.08/113, bed 70.3/1.2/1028"` |
| 4. Commit | Every commit references it (format below) | — |
| 5. Close | Work that lands through a pull request: its body says `Fixes h3ckman/<repo>#N`, so merging closes the issue (repo setting below). Work pushed straight to `main`: the finishing commit's `Fixes` trailer closes it. Either way, then a closing comment in the standard format; **Done**, counted in this week's Iteration (`close` only comments if the issue is already closed) | `track.py close forge#8 --did "…" --commits "abc123 def456" --docs "infra/pi/README.md" --followups "forge#9"` |
| 6. Log | The session's log entry links the issues it touched | — |

Run from the forge repo: `python3 tools/github/track.py …`. Claude's sandbox can't reach GitHub with `gh`, so it runs these in Alex's Terminal panel (or hands him the line).

## Fields and labels
| Field | Values | Set by |
|---|---|---|
| **Status** | Backlog · Next · In progress · Done | `track.py`; closing moves to Done |
| **Size** (number) | S = 1 (a session or less), M = 3 (a few sessions), L = 8 (multi-week) | On open; the form's "Rough size" |
| **Iteration** | Weekly, Monday to Sunday, from 2026-12-07 | Set when work starts and when it closes |
| **Start date / Target date** | Dates | Phase-level issues only (the ones with sub-issues), for the Roadmap view |
| **Milestone** (repo) | forge: Phase 0, Phase 1 · forge-ios: Phase 1, Phase 2b, Public beta (TestFlight) · forge-android: After 1.0 · SlicerKit: M0, M1 (G1) · ViewportKit: 0.1.0 · OrcaCore: core builds | On open, if it belongs to one |
| **Labels** | One `type:` (task, bug, feature, research, docs, idea) + any `area:` (printer, pi, slicing, engine-build, discover, scanning, design, ui, ci, licensing, upstream, github) | On open; list in `tools/github/labels.tsv` |

Big work gets **sub-issues** (GitHub shows progress on the parent). Phase-level issues are parents.

## Formats
**Issue title:** what changes, in plain words, no prefix (the repo and labels carry the category). "Calibrate the Ender on Klipper", not "[printer] calibration".

**Issue body:** the form's sections: *What and why* · *Done when* (a checklist) · *Links* (decisions, docs, related issues as `h3ckman/<repo>#N`). Short; link rather than copy.

**Progress note:** `**Progress (2026-12-09):** what moved, what's next, what's blocking.`

**Closing comment:**
```
**Done (2026-12-09):** what was achieved, in a sentence or two.
**Commits:** abc1234, def5678 (or h3ckman/<repo>@sha for another repo)
**Docs and decisions:** files changed, D-xx touched
**Not done:** anything left out, and why
**Follow-ups:** h3ckman/<repo>#N
```

**Commit message:** a first line under ~72 characters saying what changed (the Marlin repo keeps its gitmoji prefix); a body saying why; then the reference trailer: `Refs h3ckman/<repo>#N`, or `Fixes h3ckman/<repo>#N` on the commit that finishes it. No Claude attribution lines. In the OrcaSlicer fork: one topic per commit, in OrcaSlicer's own message style, guarded so desktop builds are untouched; those commits become a pull request to OrcaSlicer.

**Branch name:** `<type>/<short-slug>`, with the type from Conventional Commits: `feat/` (a new capability), `fix/`, `docs/`, `chore/` (housekeeping, dependencies), `refactor/`, `test/`, `ci/`, `perf/`, `build/`. For example `feat/real-slicing`, `fix/g90-extrusion`, `docs/guidance-plan`. Push under that name whatever the local branch is called (Claude's worktrees get an app-chosen name): `git push -u origin HEAD:feat/real-slicing`, then open the PR from it. The OrcaSlicer fork keeps its own `core/<tag>` branches.

**Merge commit:** the PR's title and number, never the branch: `gh pr merge N --merge --subject "<PR title> (#N)"`.

**Log entry:** `## yyyy-mm-dd (part of day): title ([h3ckman/<repo>#N](…))`, then Context · Changed · Findings · Next, five to ten lines.

## Templates (the single source)
`tools/github/templates/` holds the issue forms (task, bug, feature, research, idea) and the PR template; every repo's `.github/` is a copy. Forms add new issues to the Forge Project automatically (`projects: ["h3ckman/1"]`). Change a template there, then copy it to the four repos in the same commit series.

## The Project: set up once by hand
GitHub has no API for views, charts, or workflows, so these are clicks (about 10 minutes). `tools/github/setup.py --apply` has already made the fields, statuses, README, and public visibility.

**Repo settings** (each repo › Settings), on in forge, forge-ios, forge-android, SlicerKit, ViewportKit and OrcaCore:
- *Auto-close issues with merged linked pull requests* (General): merging a PR closes the issues it links.
- *Allow GitHub Actions to create and approve pull requests* (Actions › General › Workflow permissions), in SlicerKit and forge-ios: the release-watch and Update SlicerKit workflows open PRs.

**Workflows** (Project › ⋯ › Workflows):
1. *Auto-add to project*: turn on for each repo (forge, forge-ios, forge-android, SlicerKit, ViewportKit, OrcaCore), filter `is:issue,pr is:open`.
2. *Item closed* → Status Done; *Pull request merged* → Done; *Item reopened* → In progress: turn on.
3. *Auto-archive items*: off (the history is the point).

**Views** (the tabs at the top; "+ New view", then rename):
1. **Now**, Board: Column by Status; Filter `iteration:@current OR status:"In progress"`; Slice by Repository; show Size and Labels on cards.
2. **Roadmap**, Roadmap: Dates = Start date → Target date; Group by Milestone; Markers: milestones and iterations; Filter `has:sub-issues` (or a parent's label later).
3. **Backlog**, Table: Filter `is:open`; Group by Milestone; columns Title, Repository, Status, Size, Labels, Sub-issue progress; Sort by Status, then Size.
4. **Shipped**, Table: Filter `is:closed`; Group by Iteration (newest first); columns Title, Repository, Size, Labels.

**Insights** (the chart icon; "New chart"):
1. **Throughput**: Column chart, X-axis Iteration, Y-axis Count of items, filter `is:closed`.
2. **Effort shipped**: Column chart, X-axis Iteration, Y-axis Sum of Size, filter `is:closed`.
3. **Work by area**: Bar chart, X-axis Labels, Group by Status.
4. **By repo**: Stacked bar, X-axis Repository, Group by Status.
5. The built-in burn-up chart over time, if your account offers historical charts.

**Status updates** (Project › Status update): a short dated note, On track / At risk, at each milestone or every couple of weeks.

## Repo settings (done by setup.py)
Secret scanning with push protection · Dependabot alerts and security updates · private vulnerability reporting · a ruleset on `main` (no deletion, no force-push; require CI once CI exists) · wiki off · Issues on in the OrcaSlicer fork. Releases with generated notes, GitHub Pages for SlicerKit's DocC, and Discussions come when they're needed.

## Who does what
Alex asked (2026-12-09) for this to be followed for everything, automatically. Claude opens, starts, notes, and closes issues and keeps the Project fields current as routine bookkeeping on the h3ckman repos, using `track.py`. Alex can add comments, issues, or ideas any time; nothing else needs him. Posting outside these repos (OrcaSlicer upstream, other forks' authors) still needs Alex's OK.
