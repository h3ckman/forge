# How we use GitHub

_D-37, 2026-12-09. Applies to every repo: forge, forge-ios, forge-android, SlicerKit, and the OrcaSlicer fork. Everything here is free on public repos under a personal account._

## Where things live (one fact, one place)
| Kind of thing | Home |
|---|---|
| A piece of work: a task, bug, feature, research question, idea for later | **An issue**, in the repo where the change lands. Work that spans repos: one issue where most of it happens, linking the others |
| Phases, gates, the order of work | `docs/roadmap.md` (a roadmap line links its issue once one exists) |
| Why we chose something | `docs/decisions/` (an issue may propose one; the decision file records it) |
| What happened in a session | `docs/log/` (links the issues it touched) |
| Status across all repos | **One GitHub Project** ("Forge", on the account), fed by issues from every repo |

Issues link to docs instead of repeating them. Close an issue with the commit or PR that finishes it (`Fixes #12` in the message).

## Issues
- **Labels** (the same set in every repo): `bug`, `feature`, `task`, `research`, `docs`, `idea` (backlog, not planned yet); areas as needed: `printer`, `slicing`, `discover`, `scanning`, `design`, `ui`, `pi`, `ci`, `licensing`, `upstream`.
- **Milestones** per gate or phase: `Phase 0`, `Phase 1`, `G1: SlicerKit 0.1.0`, and so on.
- **Sub-issues** break a big issue into steps (shown as progress on the parent).
- **Issue forms** (`.github/ISSUE_TEMPLATE/`): bug, feature, task; a few fields each, nothing mandatory beyond a title.

## The Project
One user-level Project, "Forge", with all repos' issues: a **board** (Backlog · Next · Doing · Done), a **table** grouped by milestone, and a **roadmap** view by milestone dates. Fields: Status, Phase, Size (S/M/L). Items added automatically from each repo (the Project's auto-add workflow).

## Also worth turning on
| Feature | Why | Where |
|---|---|---|
| Secret scanning + push protection | Blocks commits that contain keys (backs up gitleaks) | Settings › Code security (on by default for public repos; check) |
| Dependabot alerts and security updates | Known-vulnerable dependencies | Settings › Code security |
| Dependabot version updates for GitHub Actions | Keeps workflow actions current | `.github/dependabot.yml` (when a repo has workflows) |
| Private vulnerability reporting + `SECURITY.md` | A private way to report problems | Settings › Code security |
| Rulesets on `main` | Block force-pushes and deletion now; require CI to pass once CI exists | Settings › Rules |
| Releases with generated notes | Versioned downloads (SlicerKit's engine binaries) | Releases |
| GitHub Pages | SlicerKit's DocC documentation (D-31) | Settings › Pages |
| Discussions | Ideas and questions from other people, once there are any | Settings › Features (later) |
| Wiki | Off: docs live in the repos | Settings › Features |

## Who does what
Claude writes issue text, labels, and a setup script, but can't create anything on GitHub from its sandbox; Alex runs the `gh` commands (or approves them in his terminal). Creating, closing, or labelling issues on Alex's behalf happens only when he asks.
