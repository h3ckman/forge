# GitHub setup (D-37)

How we track work: [`docs/guides/github.md`](../../docs/guides/github.md).

| File | What |
|---|---|
| `templates/` | Issue forms and the PR template; the source for every repo's `.github/` (copy them over when they change) |
| `labels.tsv` | The labels every repo shares |
| `backlog.json` | Milestones per repo, and issues to create (including work done before tracking moved to GitHub) |
| `setup.py` | Applies all of it with the GitHub CLI: repo settings, labels, milestones, the "Forge" Project, issues. Shows the plan by default; `--apply` makes the changes; safe to re-run |

```bash
gh auth refresh -h github.com -s project   # once: lets gh manage Projects
python3 tools/github/setup.py              # dry run
python3 tools/github/setup.py --apply
```
