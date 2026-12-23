# GitHub tracking tools (D-37)

The process and every format: [`docs/guides/github.md`](../../docs/guides/github.md). Claude runs these automatically (skill `track-work`); a person can too.

| File | What |
|---|---|
| `track.py` | One command per step of an issue's life: `open`, `start`, `note`, `close`, `land`, `status`, `dates`, `milestone`, `goal`, `block`, plus `sync` and `lint`. Sets labels, milestone, and the Project's Status, Size, Iteration, Product and dates (start, close and land set the dates; `sync` backfills them, and lists In progress issues whose PRs have all merged; `lint` lists open issues that break the tracking rules, and `--apply` fixes what it can infer, moving `type:` labels to issue types) |
| `family.json` | The family's repos (product, earlier names, fork, private, folder in `~/Development`) and the Project's settings; read by `ghlib.py`, `setup.py`, `track.py` and `tools/claude/prune-branches.sh`. Its shape: `family.schema.json` |
| `setup.py` | One-time (re-runnable) setup: repo settings, labels, milestones, the Forge Project's fields and README, and the issues in `backlog.json`. Dry run by default; `--apply` to do it |
| `ghlib.py` | Shared helpers over the GitHub CLI (project fields, items, references) |
| `templates/` | Issue forms and the PR template: the source for every repo's `.github/` |
| `labels.tsv` | The one label table, including the `note:` labels the release-note check sets (D-57); an optional fourth column limits a label to some repos. `track.py lint` lists any label on an issue that isn't here |
| `../release/notes.py` | Release notes from each PR's `release-note` block: the CI check and the release assembly (D-57, `docs/guides/releases.md`) |
| `../metrics/collect.py` | The daily numbers (stars, traffic, downloads, app size) for the Metrics workflow |
| `test_*.py`, `standin.py`, `testing/gh` | Offline tests: a stand-in `gh` on `PATH` answers from fixtures and records each call. `python3 -m unittest discover -s tools/github` |
| `backlog.json` | Milestones per repo, and the issues `setup.py` created (today's work backfilled) |

```bash
gh auth refresh -h github.com -s project               # once
python3 tools/github/setup.py --apply                  # once, and after editing labels or backlog
python3 tools/github/track.py start forge#8            # day to day
```
