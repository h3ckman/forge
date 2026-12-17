# Plan: kit releases, pinned in every repo ([h3ckman/forge#220](https://github.com/h3ckman/forge/issues/220))

**Status:** proposed (2026-12-17), waiting for Alex to pick an option in [D-66](../decisions/D-66-kit-releases-pinned-in-every-repo.md) · **Updated:** 2026-12-17

**Goal:** no Forge repo runs forge *live*. Each repo carries a released, pinned copy of the kit and the docs check; one release reaches `main` and every live branch in every repo in one run, with no hand steps but merging; after `kit-v1.0.0`, the kit changes only by release. This plan builds option 1 of D-66; if Alex picks another, it's rewritten first.

## What Alex creates, in order
1. **A GitHub App,** under his account (Settings › Developer settings › GitHub Apps › New), named for instance "Thingforge kit". No webhook, no callback URL. Repository permissions:
   - **Contents:** read and write (the `kit/…` branches);
   - **Pull requests:** read and write (the PRs, auto-merge);
   - **Metadata:** read (always on);
   - **Administration:** read, only if step 3 finds that listing a repo's rulesets needs it (to verify);
   - no **Workflows** permission: the App never edits `.github/`.

   Install it on only these repositories: forge, forge-ios, forge-android, SlicerKit, ViewportKit, forge-business.
2. **Its key in forge:** generate a private key on the App's page; in forge, add the variable `KIT_APP_ID` and the secret `KIT_APP_PRIVATE_KEY` (Settings › Secrets and variables › Actions). Nothing goes in the other repos.
3. **Nothing else on GitHub:** the App pushes only `kit/…` branches, which no ruleset covers, and its PRs pass the required checks like anyone's ("Bot PRs pass" the release-note check). Auto-merge is already on in every repo.
4. **After the first release** (step 8): `~/Development/forge/tools/claude/install.sh --release kit-v1.0.0`, which installs `guard-bash` in `~/.claude/hooks/`, then D-65's one-time registration (`install.sh --managed`, with sudo) and the switch-over's last steps ([`guides/claude-config.md`](../guides/claude-config.md), "The switch-over").

## Steps, in order
| # | Step | Issue | State |
|---|---|---|---|
| 1 | Alex picks an option in D-66 | forge#220 | not started |
| 2 | The release's contents: `tools/claude/CHANGELOG.md`; `sync-check.sh` also copies `tools/docs/check.py` and `checks/` to `scripts/docs-check/`, writes `.claude/kit.json`, and treats forge like the other repos (copies, not links); `test.sh` cases | forge#220 | not started |
| 3 | Reading the pin: `check.sh` runs `scripts/docs-check/` (then forge's `tools/docs/`, then nothing; no sibling fallback) and a new `kit` check; `session-start` compares with `kit.json`, not forge's `origin/main`; `install.sh --release <tag>` and a `--check` that compares with the recorded tag. Check whether the App can list rulesets with Metadata read | forge#220 | not started |
| 4 | The crossing guard, as D-66 specifies it, in the one `guard-bash` script D-65 builds (its generic and Forge sections), by whoever builds that script. Check in a test that the hook's input carries `tool_input.dangerouslyDisableSandbox` | forge#217, forge#220 | not started |
| 5 | The Kit release workflow (below) | forge#220 | not started |
| 6 | Docs: `guides/claude-config.md` ("Copy it out" and "Drift" become "Releases"), `guides/releases.md` (forge's row), D-64's update line, `tools/claude/README.md`, the rules' lines on syncs and protected crossings | forge#220 | not started |
| 7 | Alex creates the App and its key ("What Alex creates", 1 to 3) | forge#220 | not started |
| 8 | `kit-v1.0.0`, cut once D-65 is picked, so the first release also lands the switch-over's hooks blocks without `guard-bash` (D-65: the repos stop registering and carrying it), replacing the switch-over's six hand PRs | forge#185, forge#220 | not started |
| 9 | One hand PR per repo: its docs-check workflow runs `scripts/check.sh --only docs,kit` on Linux instead of forge's workflow `@main` (the App can't edit workflows). After step 8, so the vendored check exists | each repo | not started |
| 10 | The freeze starts: a dated note on forge#220 and forge#185 | forge#220 | not started |

Steps 2 to 4 and 6 touch `tools/claude/` and docs only, so one engineer builds them on one branch and one PR; step 5 can be a second engineer, since it adds only `.github/workflows/kit-release.yml`.

## The Kit release workflow
`.github/workflows/kit-release.yml` in forge, run by hand (`workflow_dispatch`) with a version:
1. **Check** on Linux: `tools/claude/test.sh`, the docs check's tests, the version is newer than the last `kit-v*` tag, and `CHANGELOG.md` has an entry for it.
2. **Tag and release:** tag `kit-vX.Y.Z` on `main`, with the GitHub release's body from the changelog entry (`tools/release/notes.py --write-changelog` turns a hand-written `## Unreleased` section into the version's entry, [`guides/releases.md`](../guides/releases.md)).
3. **Find the targets,** with an installation token from `actions/create-github-app-token` (MIT, checked 2026-12-17): for each of the six repos, `main` plus every branch in its "Shared branches" ruleset.
4. **For each target** (a matrix job, Linux): check it out; run `tools/claude/sync-check.sh --to <checkout>` from the tag; run `scripts/check.sh --only docs,kit --all` there; commit `Kit X.Y.Z` with `Refs h3ckman/forge#<the release's issue>`; push `kit/X.Y.Z/<branch>`; open a PR into that branch with the release note `Under the hood: Kit X.Y.Z.` and the check's result. If the check passed, turn on auto-merge (squash). If it failed, leave the PR open and fail the job.
5. **Report:** the run's summary lists each PR and its state. A target with no change gets no PR.

## Cutting a release (the director's checklist)
1. The changelog's next entry lists every change since the last tag; pick major, minor or patch by D-66's rule. During the freeze, a patch carries fixes only.
2. Minor and major releases wait for a wave boundary: no child is part-way through work on a branch older than the release.
3. Run the Kit release workflow with the version; watch its summary until every PR has merged or been handled.
4. Pull each main checkout (plain `git pull --ff-only`, outside the sandbox), then `tools/claude/sync-check.sh --check`: every line `same`.
5. If the release changed the user part, ask Alex to run `install.sh --release kit-vX.Y.Z`.
6. One progress note on the release's issue, linking the PRs.

## How we'll know it's done
- `kit-v1.0.0` exists, and in each of the six repos `.claude/kit.json` names it on `main` and on every live branch; `scripts/check.sh --only kit` passes in each.
- Nothing reads forge live: `rg -n 'Development/forge|forge/tools/docs|docs-check.yml@main' scripts .githooks .github .claude` in each repo finds nothing (forge itself excepted, which runs its own source).
- A docs-only fix released as a patch reaches every repo's `main` and live branches in one workflow run, with no hand PRs.
- In a worktree on a branch from before a release, a sandboxed `git merge` across it is refused with the fix, and the same command with the sandbox off goes through.
- `install.sh --check` reports the installed tag and whether a newer release changed the user part.
