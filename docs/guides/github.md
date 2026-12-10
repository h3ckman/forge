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

## How a piece of work flows (every session, every repo)
1. **Find or open its issue** before starting, in the repo where the change lands: the matching form (task, bug, feature, research, idea), labels, a milestone if it belongs to one; it joins the Project. Big work gets sub-issues.
2. **Commit with a reference.** First line says what changed; the body ends with `Refs h3ckman/<repo>#N` (or `Fixes …` on the commit that finishes it). No Claude attribution lines.
3. **Close with an outcome comment:** what was done, what wasn't, links to the commits, the log entry, and any decision or doc it changed.
4. **The log entry and decisions link the issue.** Then commits, issues, docs, and the log tell the same story; anyone (including a future upstream reviewer) can follow it.

**In the OrcaSlicer fork** the commits will become a pull request to OrcaSlicer: one topic per commit, guarded so desktop builds are untouched, OrcaSlicer's own message style (check its `git log`), and the fork's own issues for that work. In a month, a PR is then a rebase onto upstream `main` plus a description written from the issue.

## Issues
- **Labels** (the same set in every repo, listed in `tools/github/labels.tsv`): one type (`type:task`, `type:bug`, `type:feature`, `type:research`, `type:docs`, `type:idea` for the backlog) plus areas as needed (`area:printer`, `area:pi`, `area:slicing`, `area:engine-build`, `area:discover`, `area:scanning`, `area:design`, `area:ui`, `area:ci`, `area:licensing`, `area:upstream`, `area:github`).
- **Milestones** per phase or gate, per repo (`tools/github/backlog.json`): forge `Phase 0`, `Phase 1`; forge-ios `Phase 1`, `Phase 2b`; SlicerKit `M0: First light`, `M1: SlicerKit 0.1.0 (G1)`; the Orca fork `iOS build (ios/v2.5.3)`.
- **Sub-issues** break a big issue into steps (shown as progress on the parent).
- **Issue forms** (`.github/ISSUE_TEMPLATE/`, from `tools/github/templates/`): task, bug, feature, research, idea; a few fields each. A PR template carries the checklist (issue linked, docs and log updated, other repos in sync, licenses, no secrets).

## The Project
One user-level Project, "Forge", with all repos' issues: a **board** (Backlog · Next · Doing · Done), a **table** grouped by milestone, and a **roadmap** view by milestone dates. Fields: Status, Size (S/M/L); milestones and labels come from the issues. Items added automatically from each repo (the Project's auto-add workflow).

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
Alex asked (2026-12-09) for this workflow to be followed for everything, even behind the scenes. Claude keeps the issues, labels, milestones, and Project current as routine bookkeeping on the h3ckman repos. Its sandbox can't reach GitHub with `gh`, so the commands run in Alex's terminal (the Terminal panel), from `tools/github/` (`setup.py` creates and backfills; safe to re-run). Posting anywhere outside these repos (OrcaSlicer upstream, other forks' authors) still needs Alex's OK.
