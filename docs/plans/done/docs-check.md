# Plan: a docs check that fails on the obvious and warns on the rest ([h3ckman/forge#41](https://github.com/h3ckman/forge/issues/41))

**Status:** done (2026-12-17) · started 2026-12-11 · **Updated:** 2026-12-17

**Outcome:** the check runs before every commit (`scripts/check.sh --staged`) and in every repo's CI, and learns each repo's layout from `docs/layout.toml`: forge ([h3ckman/forge#180](https://github.com/h3ckman/forge/pull/180)) and forge-ios ([h3ckman/forge-ios#303](https://github.com/h3ckman/forge-ios/pull/303)) have one, and its tests run in forge's repo check. The rules live in [`conventions/docs.md`](../../conventions/docs.md); the checks in `tools/docs/`. Left: the optional doc-map and a week without a failed docs check, in [h3ckman/forge#208](https://github.com/h3ckman/forge/issues/208).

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

## The layout checks ([h3ckman/forge#179](https://github.com/h3ckman/forge/issues/179))
The rules the docs already state, enforced so a regroup can't drift back (Alex, 2026-12-16). They run only in a repo with a `docs/layout.toml`, so the other repos see no change until they opt in. The file names the repo's folders, asset trees, caps and exemptions, and which checks fail rather than warn; its format is the docstring of [`tools/docs/checks/config.py`](../../../tools/docs/checks/config.py). Each check warns until the file's `fail` list names it.

| Check | What it enforces | Module |
|---|---|---|
| `loose`, `folder` | only the listed docs and folders sit directly in `docs/` | `checks/layout.py` |
| `area`, `depth` | an area folder holds at least three docs; written docs sit at most two folders below `docs/`; asset trees exempt | `checks/layout.py` |
| `name`, `dated`, `stutter` | lowercase kebab-case names, uppercase exceptions aside; reports named `YYYY-MM-DD-topic.md` with a real past date, image folders matching; no name repeating its folder's | `checks/naming.py` |
| `docpath`, `sibling` | a `docs/…` path in backticks, a code comment, a workflow or the Xcode project exists (plans and frozen docs may name what's gone or to come); a link into a sibling repo resolves when the sibling is cloned beside it | `checks/paths.py` |
| `rule`, `rules-index` | every rule in a rulebook is `### N. Title`, unique, under a `## ` topic, ending with a `**Check:**` line, as the Gallery's `RulesDocument` reads it; `CONVENTIONS.md` lists every rulebook and nothing else | `checks/rulebooks.py` |
| `cap`, `front-door`, `length` | `AGENTS.md` ≤ 80 lines, `CLAUDE.md` ≤ 30 and starting with `@AGENTS.md`, `CONVENTIONS.md` ≤ 150, rulebooks ≤ 400, other docs warn past 700; only a first-line marker or a `generated` frontmatter key makes a doc generated | `checks/rulebooks.py` |
| `frozen` | with `--staged` or `--since`, a change to `reports/` or `plans/done/` beyond link targets | `checks/frozen.py` |
| `path-space`, `import-space`, `import-quoted`, `rule-size` | in every repo, with or without a layout file: no tracked path with a space; `@` imports in `CLAUDE.md`, `AGENTS.md`, `.claude/rules/` and what they import neither split by an unescaped space nor quoted; none of those files over 40,000 characters (Claude Code's memory docs) | `checks/claude.py` |

`check.py` stays the entry point with the same command line; today's checks live in `checks/core.py`. The tests are `python3 -m unittest discover tools/docs/tests`, with a passing and a failing fixture per check, run on Linux by `.github/workflows/docs-check-tests.yml`.

## Running it
1. **Before commit:** `.githooks/pre-commit` runs `scripts/check.sh --staged`, which runs the docs check (fail rules block, warnings print), gitleaks on the staged changes and the parse checks (D-64, [`guides/claude-config.md`](../../guides/claude-config.md)). `core.hooksPath .githooks` turns it on; forge's `tools/claude/install.sh` and its SessionStart hook set it, and worktrees and session clones share that setting. Each repo's CLAUDE.md or AGENTS.md says so.
2. **In CI:** the shared `docs-check.yml` runs the same check: fail rules fail the job, warnings become annotations.

## Steps
| # | Step | Repo | State |
|---|---|---|---|
| 1 | Fail/warn tiers, index and status consistency, merge markers, related docs found from the docs' own references, log and README-date warnings, wording drift | forge | done |
| 2 | `.githooks/pre-commit` (docs check plus gitleaks), `.gitattributes` union rule, CLAUDE.md note; turn it on in the checkout | forge, forge-ios, forge-android, SlicerKit, ViewportKit (not OrcaCore: upstream's docs, own layout) | done (forge 03f4436; forge-ios#84, forge-android#5, SlicerKit#57, ViewportKit#15) |
| 3 | SlicerKit: split its session log into monthly files | SlicerKit | dropped: no session log anywhere (D-46, [h3ckman/forge#115](https://github.com/h3ckman/forge/issues/115)) |
| 4 | The layout checks: `check.py` over a `checks/` package (output unchanged without a layout file), twelve checks, tests and their workflow, forge's `docs/layout.toml` | forge ([#179](https://github.com/h3ckman/forge/issues/179)) | done ([#180](https://github.com/h3ckman/forge/pull/180)) |
| 5 | forge-ios opts in with its `docs/layout.toml` | forge-ios ([#303](https://github.com/h3ckman/forge-ios/pull/303)) | done |
| 6 | The tests run in forge's repo check (`scripts/check.repo.sh`) | forge | done ([#180](https://github.com/h3ckman/forge/pull/180)) |
| 7 | Only if the related-docs warnings are noisy: an optional `docs/doc-map.json` to add or silence pairs | any | later ([h3ckman/forge#208](https://github.com/h3ckman/forge/issues/208)) |

## How we'll know it's done
- A commit with a broken link or a missing status line is stopped before it's pushed.
- GitHub's docs check goes a week without failing.
- forge and forge-ios are clean against their layout files with `--strict`; the other repos' output is unchanged until they add one.
