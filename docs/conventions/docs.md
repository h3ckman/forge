# The doc rules

**Status:** Current · **Updated:** 2026-12-16

The shared doc rules for every Forge-family repo: forge, forge-ios, forge-android, SlicerKit and sampo-3d (D-46). A repo's own `docs/conventions/docs.md` may add rules for its folders and names; it links here and restates none of these. Cite a rule as `DOC-n`. Numbers never change: a retired rule keeps its number and says so, and a new rule takes the next number. Each rule ends with the check that covers it; "Review" means a person looks in the PR.

## Staying accurate without getting long

### 1. One fact, one place
Link to it; don't copy it. If two docs need it, one owns it.
**Check:** Review.

### 2. Kept-current docs say what's true now
No revision histories inside them; history is in git, issues and release notes.
**Check:** Review.

### 3. One decision per file, about a page
Change its status and date when it changes; when it's replaced, mark it Superseded and link the new one. Never delete one.
**Check:** The docs check (`status`, `index`, `drift`).

### 4. Plans finish in `plans/done/`
Write one in `plans/` from the template when work spans sessions, with a status line. When it lands, move anything lasting into a decision or a kept-current doc, add an outcome line, and move it to `plans/done/`. Never delete one.
**Check:** The docs check (`status`, `plan-done`, `outcome`, `index`).

### 5. Reports are frozen
Fold their corrections into the kept-current docs once; the report stays as history.
**Check:** Review; the docs check (`frozen`, with `docs/layout.toml`).

### 6. About 1000 lines per doc, at most
Past that, split it or move history out. The docs check warns past 700. Generated docs are exempt.
**Check:** The docs check (`length`).

### 7. Paths in backticks are relative to `docs/`
Unless they start with a repo name (`forge-ios/docs/…`) or a top-level folder (`infra/`, `tools/`).
**Check:** Review.

### 8. Start from a template
Plans, decisions, research docs and reports start from [`templates/`](../templates/README.md).
**Check:** The docs check (`status`).

### 9. End every session with a docs pass
On what it touched: status lines, links, finished plans to `plans/done/`. No session log (D-46): learnings and cross-repo notes go in the issue's closing comment, version bumps in release notes, open questions in issues.
**Check:** Review; the docs check runs before every commit (`related`).

### 10. American English, everywhere people read
Docs, UI text, comments and code identifiers: color, behavior, center, gray, license (noun and verb), catalog, canceled, -ize endings (Alex, 2026-12-15). Third-party names, quotes and license texts keep their own spelling.
**Check:** Review.

### 11. Business detail stays private
Business ideas, pricing, paid plans, partners, detailed rollout and launch timing, and anything a competitor shouldn't read go in the private forge-business repo (Alex, 2026-12-15). A public doc may say a business matter exists and name the repo, but gives no detail. General rollout is fine.
**Check:** Review.

## Layout

### 12. Kept-current docs sit in area folders
A repo may group its kept-current docs in `docs/<area>/` once a folder would hold three or more. Only `README.md` (the map) and `roadmap.md` must sit at the top of `docs/`.
**Check:** The docs check, with the repo's `docs/layout.toml` (`loose`, `folder`, `area`, `depth`).

### 13. Rulebooks live in `docs/conventions/`
Each rule is `### N. Title`, at most three lines, and ends with a `**Check:**` line. Numbers are unique and never reused.
**Check:** The docs check (`rule`).

### 14. `AGENTS.md` is the one instructions file
It says what the repo is, how agents work here, and where the rules are (`.agents/rules/`, which `.claude/rules/` links to); instructions change only here. `CLAUDE.md` is the one line `@AGENTS.md`; a repo without an `AGENTS.md` creates one, moves `CLAUDE.md`'s content there, and leaves that line.
**Check:** The docs check (`cap`, `front-door`, `claude-md`, `rule-home`); `session-start` warns when either file or the import is missing.

### 15. `CONVENTIONS.md` indexes the rulebooks
It lists every rulebook in `docs/conventions/` with its prefix, and holds the repo-wide rules no rulebook owns.
**Check:** The docs check (`rules-index`).

### 16. Cite another repo's rules with its name first
A rule or decision from another repo carries the repo's name: forge DOC-6, forge D-46, forge-ios UI-22. A bare `DOC-n` or `D-nn` means this repo's own.
**Check:** Review.

## The layout in every repo
Each repo's `docs/README.md` maps its own docs and links here for the rules. A repo adopts this layout by the steps in [`guides/adopting-the-docs-layout.md`](../guides/adopting-the-docs-layout.md), from the templates in [`templates/`](../templates/README.md).

| Path | Holds |
|---|---|
| `README.md`, `CONTRIBUTING.md` | What it is, how to help |
| `AGENTS.md`, `CLAUDE.md` | How agents work here: the one instructions file, and the line that loads it in Claude Code |
| `CONVENTIONS.md` | The index of rulebooks, when the repo has them |
| `docs/README.md` | The repo's doc map |
| `docs/roadmap.md` | The repo's next work (forge's holds the cross-repo gates) |
| `docs/*.md`, `docs/<area>/` | Kept-current docs: what's true now |
| `docs/conventions/` | Rulebooks, one per subject |
| `docs/decisions/` | One decision per file with an index (forge `D-nn`, SlicerKit `SK-nn`, forge-ios `FI-nn`), when the repo needs its own |
| `docs/plans/`, `docs/plans/done/` | Plans with a status line; finished ones with an outcome line |
| `docs/research/`, `docs/reports/` | Dated surveys; frozen reviews |

## Checked automatically
`tools/docs/check.py` (in forge) runs before every commit and in each repo's CI, as `scripts/check.sh --only docs,kit`, the repo's own pinned copy (D-66); forge's `ci.yml` runs it through the reusable `.github/workflows/docs-check.yml`. Run it locally with `python3 ~/Development/forge/tools/docs/check.py <repo>`. Each finding names its check in brackets.

In every repo:
- **Fail:** a relative link to a missing file (`link`); merge markers (`conflict`).
- **Warn:** a plan or decision with no status line (`status`); a finished plan outside `plans/done/` (`plan-done`) or without an outcome line (`outcome`); an index that misses a plan or decision or disagrees on its status (`index`); a doc calling a settled decision proposed (`drift`); a status line in the README (`readme`); a doc that mentions a changed file but wasn't changed (`related`); a doc over 700 lines (`length`).
- **Warn, for Claude Code** (its [memory docs](https://code.claude.com/docs/en/memory)): a tracked file or folder with a space in its name (`path-space`); an `@` import in `CLAUDE.md`, `AGENTS.md`, `.claude/rules/`, `.agents/rules/` or a file they import that reads as a path with an unescaped space (`import-space`) or sits in quotes (`import-quoted`); such a file over 40,000 characters, counted once however it's reached (`rule-size`); a plain file in `.claude/rules/` that the kit's pin doesn't list, since a rule's home is `.agents/rules/` or `docs/conventions/` (`rule-home`).

In a repo with `docs/layout.toml` (format: `tools/docs/checks/config.py`; forge's own `docs/layout.toml` is the example), also these, each a warning unless the file's `fail` list names it:
- `loose`: only the listed docs, by default `README.md` and `roadmap.md`, sit directly in `docs/`.
- `folder`: only the listed folders sit in `docs/`.
- `area`, `depth`: an area folder holds at least three docs; written docs sit at most two folders below `docs/`. Asset trees are exempt.
- `name`: lowercase kebab-case ASCII; `README`, `AGENTS`, `CLAUDE`, `CONVENTIONS`, `CONTRIBUTING`, `LICENSE` and `NOTICE` excepted.
- `dated`: a report is `YYYY-MM-DD-topic.md`, a real date not in the future; its image folder shares its name.
- `stutter`: a name doesn't repeat its folder's.
- `docpath`: a `docs/…` path in backticks or a code comment exists.
- `sibling`: a link into a sibling repo resolves when that repo is cloned beside this one.
- `rule`: every rule in a rulebook is `### N. Title`, numbered uniquely under a `## ` topic, and ends with a `**Check:**` line.
- `rules-index`: `CONVENTIONS.md` lists every rulebook in `docs/conventions/`, and nothing else.
- `claude-md`: `CLAUDE.md` is only the line `@AGENTS.md`, and an `AGENTS.md` has one beside it (a warning until every repo has moved its lines; a repo makes it fail by naming it in `fail`).
- `cap`, `front-door`: `AGENTS.md` ≤ 80 lines; `CLAUDE.md` starts with `@AGENTS.md` (and holds nothing else: `claude-md`); `CONVENTIONS.md` ≤ 150; rulebooks ≤ 400. A doc whose first line says it's generated is exempt from `length`.
- `frozen`: with `--staged` or `--since`, a change to `reports/` or `plans/done/` beyond link targets.
