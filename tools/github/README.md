# GitHub tracking tools (D-37)

The process and every format: [`docs/guides/github.md`](../../docs/guides/github.md). Claude runs these automatically (skill `track-work`); a person can too.

| File | What |
|---|---|
| `track.py` | One command per step of an issue's life: `open`, `start`, `note`, `close`, `status`, `dates`, plus `sync`. Sets labels, milestone, and the Project's Status, Size, Iteration, Product and dates (start and close set the dates; `sync` backfills them) |
| `setup.py` | One-time (re-runnable) setup: repo settings, labels, milestones, the Forge Project's fields and README, and the issues in `backlog.json`. Dry run by default; `--apply` to do it |
| `ghlib.py` | Shared helpers over the GitHub CLI (project fields, items, references) |
| `templates/` | Issue forms and the PR template: the source for every repo's `.github/` |
| `labels.tsv` | The shared labels, including the `note:` labels the release-note check sets (D-57) |
| `../release/notes.py` | Release notes from each PR's `release-note` block: the CI check and the release assembly (D-57, `docs/guides/releases.md`) |
| `../metrics/collect.py` | The daily numbers (stars, traffic, downloads, app size) for the Metrics workflow |
| `backlog.json` | Milestones per repo, and the issues `setup.py` created (today's work backfilled) |

```bash
gh auth refresh -h github.com -s project               # once
python3 tools/github/setup.py --apply                  # once, and after editing labels or backlog
python3 tools/github/track.py start forge#8            # day to day
```
