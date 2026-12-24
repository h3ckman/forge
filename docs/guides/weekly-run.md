# The weekly run

_Kit 1.4 ([h3ckman/forge#283](https://github.com/h3ckman/forge/issues/283), [plan](../plans/done/kit-1-4-0.md), part A). Runs in forge, forge-ios, SlicerKit, sampo-3d and forge-android; not in forge-business (private, nothing to watch) or OrcaCore (a fork whose dependencies are upstream's)._

Every Monday, each repo's `weekly.yml` reports on its dependencies, its branches, its open issues and the web links in its docs, in one standing issue in that repo, and deletes old workflow runs on branches that are gone. It changes nothing else in the repo: no branch, PR, commit or lock file. What it reports is for the director to read at each plan pass and act on through ordinary issues and PRs.

## What runs, and when
| Job | Reports | Fails the run when |
|---|---|---|
| `dependencies` | Open Dependabot alerts, with severity and age; each `rust-toolchain.toml` two or more releases behind current stable Rust; per Cargo workspace, what its `rust-version` holds back (`cargo update --dry-run` with the resolver allowed past it) and hand-written upper bounds (`<4.2`); direct dependencies a major version behind crates.io; `.claude/kit.json` behind the latest `kit-v*` release; workflow jobs on a macOS or `xcode-*` runner that still run on `pull_request` or `push` (D-70; forge-ios's `test` job on every push to a pull request into `main`, `pull_request` types `opened`, `synchronize` and `reopened`, is the one exception; a job whose `if:` starts with `github.event_name != 'pull_request'`, alone or followed by `&&`, with or without `${{ }}` and with no `||`, doesn't count on `pull_request`, and any other guard does), or on an image older than GitHub's newest `xcode-*` image | a critical or high alert has been open more than 7 days, or a toolchain is 4 or more releases behind |
| `branches` | Remote branches with no open PR and no commit for 14 days, and those whose last PR was closed without merging. The default branch is left out. It deletes nothing | never, unless a call fails |
| `runs` | Workflow runs it deleted ([h3ckman/forge#364](https://github.com/h3ckman/forge/issues/364)): finished more than 14 days ago, from this repo (not a fork's pull request), on a ref that's neither a branch nor a tag now; oldest first, at most 300 a week, one second apart, so the run's token stays under its 1,000 calls an hour; the rest wait for next week. Counted per branch. A report-only run lists them and deletes nothing | never: a failed delete is a line, and a refused one (401 or 403) stops the deletes with a line naming `actions: write` |
| `issues` | Open issues that break the tracking rules (`track.py lint --repo <repo>`, [github.md](github.md#the-lint)): no issue type or a `type:` label left over, no parent, a milestone missing or one it shouldn't have, a label not in `tools/github/labels.tsv`. Report-only, with the run's own token: Project membership and Status are "Not checked", since that token can't see the private Project, and `--apply` never runs here. Both run on demand from a session | never, unless a call fails |
| `links` | Web links in the repo's Markdown that [lychee](https://github.com/lycheeverse/lychee) 0.24.2 couldn't reach (an error or a timeout), with a day's cache and the run's token for GitHub links. It leaves out private addresses, the private repos (forge-business, forge-private) and Project, templates' `<placeholder>` links, and whatever the repo lists in its own `.lycheeignore` (one regular expression per line); a site that refuses robots (403) or rate-limits them (429) counts as reachable. Section anchors are checked offline on every PR by the docs check instead | never: sites flake and rate-limit |
| `metrics` (forge only) | The Forge repos' numbers over time, on forge's `metrics` branch ([releases.md](releases.md), *Numbers over time*) | a call fails |

- **When:** Mondays at 05:23 UTC (`schedule`), and by hand: `gh workflow run weekly.yml --repo h3ckman/<repo> --ref main`. Both run only from the file on the default branch.
- **On a pull request** that changes the weekly files, forge's `weekly.yml` runs the same jobs in report-only mode (`report-only: true`): the report goes to the job summary, and nothing is written to the issue. `metrics` doesn't run.
- **Where it runs:** Linux (`ubuntu-latest`), no Mac minutes. The scripts are standard-library Python in `tools/claude/weekly/`, run at the kit release the caller names (`tools-ref`).
- **What it may change:** only the repo's `weekly-maintenance` label, its "Weekly maintenance" issue and that issue's comments, and the old runs the `runs` job deletes; forge's `metrics` job also commits to the `metrics` branch. Its permissions say so, per job: `contents: read` and `issues: write` for each, with `pull-requests: read` for `branches`, `vulnerability-alerts: read` for `dependencies` (below) and `actions: write` for `runs`. The `issues` and `links` jobs (kit 1.5) need nothing new from a caller.
- **One place opens the issue:** a first job, `issue`, finds the repo's open issue or opens it (and its label), and hands its number to the report jobs, which only comment on it. So a repo's first run opens one issue, not one per job, and the job runs once per repo at a time (a concurrency group), so a scheduled run and a dispatch can't each open one ([h3ckman/forge#312](https://github.com/h3ckman/forge/issues/312)). With `report-only: true` it opens nothing.

## The caller, in every repo but forge
A repo's `weekly.yml` calls the kit's reusable workflow at the release the repo has taken. A called workflow runs with its caller's token and gets no more permissions than the caller gives it, so the caller names them:

```yaml
# SPDX-License-Identifier: <the repo's licence>
# The kit's weekly run (forge docs/guides/weekly-run.md).
name: Weekly

on:
  schedule:
    - cron: "23 5 * * 1"   # Mondays at 05:23 UTC
  workflow_dispatch:

permissions: {}

jobs:
  weekly:
    permissions:
      actions: write   # the runs job deletes old runs on deleted branches
      contents: read
      issues: write
      pull-requests: read
      vulnerability-alerts: read
    uses: h3ckman/forge/.github/workflows/weekly-run.yml@kit-v1
    with:
      tools-ref: kit-v1
```

Apple repos add their weekly `apple.yml` call to the same file (D-70). forge's own `weekly.yml` calls `./.github/workflows/weekly-run.yml` with `tools-ref` set to its own commit, so a PR tests its own scripts.

**Deleting old runs needs `actions: write`,** in `weekly-run.yml`'s `runs` job and in each caller, from kit 1.6.0. A caller that doesn't grant it fails to start, and callers use the `kit-v1` tag, not their own pin, so every repo's `weekly.yml` has the grant before Kit 1.6.0 moves `kit-v1`.

**Dependabot alerts need `vulnerability-alerts: read`,** in `weekly-run.yml`'s `dependencies` job and in each caller, from kit 1.4.1. A caller that doesn't grant it fails to start, since a called workflow can't have more than its caller gives. A token without it (a personal `gh` token, say) gets a "Not checked" line naming the permission. actionlint (1.7.12) doesn't know that scope yet ([rhysd/actionlint#713](https://github.com/rhysd/actionlint/issues/713)), so each repo carries a narrow exception in `.github/actionlint.yaml` (that one message, in the weekly files only, as forge's does), and the repo check reads that file from kit 1.4.0. Remove the exception once actionlint knows the scope.

## Reading the report
**Where:** each repo's own open issue labeled `weekly-maintenance`, titled "Weekly maintenance". The first run's `issue` job creates the label and the issue; after that each report job edits its own comment in place, so the issue always shows this week's report. Read them all at once:

```bash
gh search issues --owner h3ckman --label weekly-maintenance --state open
```

Each comment is one line per finding, or "Nothing to report". A line marked **Fails the run** turned the run red. "**Not checked**" means a source couldn't be read (the reason follows); treat it as a finding, since the job couldn't vouch for that part.

## Acting on it
| Line | What to do |
|---|---|
| **Alert** | Take the fixed version (a Dependabot PR, or a bump of the dependency that pulls it in). A high or critical alert reaches Alex the same day through GitHub's own alert notifications; the weekly line is the backstop. |
| **Toolchain** | Move the pin to current stable (D-55's pin policy), in the repo's own PR. |
| **Held back by rust-version** | `rust-version` equals the toolchain pin, so this clears when the pin moves. If it can't move, open or update an issue naming what's held back (the `dependencies` rule). |
| **Capped by hand** | Make sure an issue link sits beside the bound, or remove the bound. |
| **Major version behind** | An issue in the repo, or a Dependabot PR, to take the new major with its API changes. |
| **Kit** | The repo takes the release through the Kit release workflow's PR (D-66), never by hand. |
| **Mac job on pull_request or push** | Move the job into `apple.yml` on dispatch, weekly and release only (D-70). |
| **Mac image** | Move the job to GitHub's newest `xcode-*` image, and the Mac to the same Xcode. |
| **Stale** or **Closed unmerged** | Delete the branch if its work is merged or dropped; nothing is deleted for you. |
| **Deleted** | Nothing: the runs are gone. **Not deleted** names the run and the error; a refusal means the caller's `weekly.yml` lacks `actions: write`. |
| **Issue** | Fix the issue by hand, or run `track.py lint --repo <repo> --apply` for what it can infer ([github.md](github.md#the-lint)). |
| **Link** | Fix or replace the link; a site that's fine but refuses robots goes in the repo's `.lycheeignore`. |

A red run is fixed before new work, as a red weekly Mac run is (D-70).

## Running it locally
From a forge checkout, with `gh` signed in (run it outside Claude's sandbox) and stable `cargo` on the `PATH`:

```bash
python3 tools/claude/weekly/dependencies.py --repo ../sampo-3d --slug h3ckman/sampo-3d --dry-run
python3 tools/claude/weekly/branches.py --slug h3ckman/sampo-3d --dry-run
python3 tools/claude/weekly/runs.py --slug h3ckman/sampo-3d --dry-run
python3 tools/github/track.py lint --repo sampo-3d
tools/claude/weekly/test.sh
```

`--dry-run` writes nothing to the issue; the run itself passes `--issue <number>` instead, from `issue.py`. Reading Dependabot alerts needs a token that may read them; a personal `gh` token without that scope gets a "Not checked" line. `test.sh` runs offline: HTTP from fixtures, stand-ins for `gh` and `cargo`, and a fixed clock, all through the one seam in `outside.py`.
