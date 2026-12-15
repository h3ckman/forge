# Plan: a docs check that fails on the obvious and warns on the rest ([h3ckman/forge#41](https://github.com/h3ckman/forge/issues/41))

**Status:** in progress (started 2026-12-11) · **Updated:** 2026-12-13

**Goal:** `tools/docs/check.py` catches doc mistakes before they're pushed. It fails on things that are plainly wrong and warns when a change probably needs a doc touched. It runs before every commit, so GitHub's docs check almost never fails and costs no extra CI cycles.

## Fail (blocks the commit and CI)
- Relative link to a file that doesn't exist.
- Unresolved merge markers (`<<<<<<<`, `>>>>>>>`) in any doc.

## Warn (printed, never blocks)
- Plan or decision with no status line.
- Decision file without a row in `docs/decisions/README.md`, or a row whose status differs from the file's status line.
- Plan without a line in `docs/plans/README.md`, or a finished plan outside `docs/plans/done/` or without an outcome line.
- **Related docs, found automatically:** for each changed file, look for docs that already mention it: its path, its folder or package (`Packages/PrinterKit`), or its file name, in backticks or links. If none of those docs changed in the same commit or PR, warn and name up to three. Nothing to maintain: the docs' own references are the map. An optional `docs/doc-map.json` can add or silence pairs later, if the guesses are noisy.
- A doc over the length limit.
- A README with a status line (READMEs say what the thing is and how to use it; progress goes in the roadmap).
- A doc that still calls a decision "proposed" after the decision is Decided (wording drift like D-56's).

## Running it
1. **Before commit:** `.githooks/pre-commit` runs `scripts/check.sh --staged`, which runs the docs check (fail rules block, warnings print), gitleaks on the staged changes and the parse checks (D-64, [`guides/claude-config.md`](../guides/claude-config.md)). `core.hooksPath .githooks` turns it on; forge's `tools/claude/install.sh` and its SessionStart hook set it, and worktrees and session clones share that setting. Each repo's CLAUDE.md or AGENTS.md says so.
2. **In CI:** the shared `docs-check.yml` runs the same check: fail rules fail the job, warnings become annotations.

## Steps
| # | Step | Repo | State |
|---|---|---|---|
| 1 | Fail/warn tiers, index and status consistency, merge markers, related docs found from the docs' own references, log and README-date warnings, wording drift | forge | done |
| 2 | `.githooks/pre-commit` (docs check plus gitleaks), `.gitattributes` union rule, CLAUDE.md note; turn it on in the checkout | forge, forge-ios, forge-android, SlicerKit, ViewportKit (not OrcaCore: upstream's docs, own layout) | done (forge 03f4436; forge-ios#84, forge-android#5, SlicerKit#57, ViewportKit#15) |
| 3 | SlicerKit: split its session log into monthly files | SlicerKit | dropped: no session log anywhere (D-46, [h3ckman/forge#115](https://github.com/h3ckman/forge/issues/115)) |
| 4 | Only if the related-docs warnings are noisy: an optional `docs/doc-map.json` to add or silence pairs | any | later |

## How we'll know it's done
- A commit with a broken link or a missing status line is stopped before it's pushed.
- GitHub's docs check goes a week without failing.
