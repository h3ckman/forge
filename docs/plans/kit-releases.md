# Plan: kit releases, pinned in every repo ([h3ckman/forge#220](https://github.com/h3ckman/forge/issues/220))

**Status:** accepted (Alex, 2026-12-17: option 1 of [D-66](../decisions/D-66-kit-releases-pinned-in-every-repo.md), with D-65); Manager · Kit build builds it together with D-65 ([h3ckman/forge#217](https://github.com/h3ckman/forge/issues/217)) · **Updated:** 2026-12-17

**Goal:** no Forge repo runs forge *live*. Each repo carries a released, pinned copy of the kit and the docs check. Once Alex approves a release, it reaches `main` and every live branch of the five public kit repos in one run, with forge-business synced by hand. After `kit-v1.0.0`, the kit changes only by release. This plan builds option 1 of D-66.

## Alex's asks (2026-12-17)
- **The workflow stays short and readable** and follows GitHub's conventions: named steps, pinned actions, the least permissions, no clever shell.
- **Survey before writing it:** how others sync files across repos with a GitHub App, and what's worth copying. At least:
  - the examples in `actions/create-github-app-token`'s README;
  - GitHub's docs on authenticating with an App in a workflow;
  - `peter-evans/create-pull-request`;
  - BetaHuhn's `repo-file-sync-action`;
  - one large project's own file-sync bot, such as googleapis' `repo-automation-bots`;
  - our own `update-slicerkit.yml` in forge-ios.

  For each: how it authenticates, opens and merges PRs, handles a PR that's already open, and its license (D-23). The survey's findings go in the workflow PR's description, not a new doc.
- **One list of commands for Alex,** when everything is built and ready: every click and command he runs, in order, in one message (step 7).

## What Alex creates, in order
1. **A GitHub App,** under his account (Settings › Developer settings › GitHub Apps › New), named for instance "Thingforge kit". No webhook, no callback URL. Repository permissions:
   - **Contents:** read and write (the `kit/…` branches, merges);
   - **Pull requests:** read and write (the PRs);
   - **Metadata:** read (always on). It's enough to read each repo's rulesets, which the public repos show to anyone (checked 2026-12-17 without a token);
   - nothing else: no **Administration**, no **Workflows** (the App never edits `.github/`).

   Install it on only forge, forge-ios, forge-android, SlicerKit and ViewportKit. Not forge-business: it's private on GitHub Free, with no auto-merge, rulesets or protected `main`, so it's synced by hand.
2. **The `kit-release` environment in forge** (Settings › Environments › New):
   - required reviewer: Alex. Leave "Prevent self-review" off: runs start from his account, since sessions sign in as him;
   - deployment branches: `main` only;
   - environment variable `KIT_APP_CLIENT_ID` (the App's Client ID) and environment secret `KIT_APP_PRIVATE_KEY` (a private key generated on the App's page). Nothing goes in forge's repo-wide secrets or in the other repos, so no other workflow can read the key.
3. **Nothing else on GitHub:** the App pushes only `kit/…` branches, which no ruleset covers, and its PRs pass the required checks like anyone's ("Bot PRs pass" the release-note check).
4. **After the first release** (step 8): `~/Development/forge/tools/claude/install.sh --release kit-v1.0.0`. It installs the user part, `guard-bash` in `~/.claude/hooks/` included, and registers the guard in `~/.claude/settings.json`. Then the switch-over's last steps ([`guides/claude-config.md`](../guides/claude-config.md), "The switch-over").
5. **Later, optional:** D-65's managed registration, `install.sh --managed` (with sudo). It puts `guard-bash` root-owned in `/Library/Application Support/ClaudeCode/hooks/`; from then on, `--release` asks for sudo only when a release changes `guard-bash.sh`.
6. **Each release:** approve its run on the workflow run's page, after reading the drafted notes in the run's summary.

**To remove the App:**
- Settings › Applications › Installed GitHub Apps › Configure › Uninstall cuts its access to every repo at once.
- On the App's page (Developer settings › GitHub Apps), delete each private key under "Private keys" to revoke it, or delete the App under Advanced.
- Then delete the `kit-release` environment's secret. Releases fall back to D-66's option 4, hand syncs, until a new App exists.

## Steps, in order
| # | Step | Issue | State |
|---|---|---|---|
| 1 | Alex picks an option in D-66: option 1, with D-65 | forge#220 | done (2026-12-17) |
| 2 | The release's contents: `tools/claude/CHANGELOG.md`. `sync-check.sh` also copies `tools/docs/check.py` and `checks/` to `scripts/docs-check/`, writes `.claude/kit.json`, leaves out `guard-bash.sh` (D-65), and treats forge like the other repos (copies, not links). `test.sh` cases | forge#220 | not started |
| 3 | Reading the pin: `check.sh` runs `scripts/docs-check/` (forge: `tools/docs/`) and a new `kit` check. In a repo with `docs/README.md` and neither copy, the docs check **fails** with the fix ("take the latest kit release"); it never skips quietly, and there's no fallback to a sibling forge. `session-start` compares with `kit.json`, not forge's `origin/main`. `install.sh --release <tag>`, with a `--check` that compares with the recorded tag | forge#220 | not started |
| 4 | The crossing guard, as D-66 specifies it (`switch`, `checkout`, `merge`, `rebase`, `reset`; the same five in D-65), in the one `guard-bash` script D-65 builds, by whoever builds that script. A test checks that the hook's input carries `tool_input.dangerouslyDisableSandbox` | forge#217, forge#220 | not started |
| 5 | The survey ("Alex's asks"), then the Kit release workflow (below) | forge#220 | not started |
| 6 | Docs: `guides/claude-config.md` ("Copy it out" and "Drift" become "Releases"; in "The switch-over", the bullet saying forge's `.claude/` stays links into `tools/claude/` becomes copies at its pin), `guides/releases.md` (forge's row), D-64's update line, `tools/claude/README.md`, the rules' lines on syncs and protected crossings | forge#220 | not started |
| 7 | When steps 2 to 6 are merged: one message to Alex with every command he runs, in order ("What Alex creates" 1 to 4, approving `kit-v1.0.0`, the switch-over), then he runs them | forge#220 | not started |
| 8 | `kit-v1.0.0`, so the first release also lands the switch-over's hooks blocks without `guard-bash` (D-65: the repos stop registering and carrying it), replacing the switch-over's hand PRs. forge-business by hand, as each release | forge#185, forge#220 | not started |
| 9 | One hand PR per repo (the App can't edit workflows), after step 8, so the vendored check exists. Its docs-check workflow runs `scripts/check.sh --only docs,kit` on Linux instead of forge's workflow `@main`; its `pr-release-note.yml` calls `release-note.yml@kit-v1` instead of `@main` | each repo | not started |
| 10 | The freeze starts: a dated note on forge#220 and forge#185 | forge#220 | not started |

Steps 2 to 4 and 6 touch `tools/claude/` and docs only, so one engineer builds them on one branch and one PR; step 4 goes to whoever builds D-65's `guard-bash`. Step 5 can be a second engineer, since it adds only `.github/workflows/kit-release.yml`.

## The Kit release workflow
`.github/workflows/kit-release.yml` in forge, run by hand (`workflow_dispatch`) with a version, on Linux:
1. **Check** (no environment, no key): `tools/claude/test.sh`, the docs check's tests, the version is newer than the last `kit-v*` tag, and `CHANGELOG.md` has an entry for it. It writes the drafted release notes and the target list to the run's summary. Targets are each of the five repos' `main` plus every branch in its "Shared branches" ruleset, read with the run's own token, since public rulesets need none.
2. **Release** (environment `kit-release`: waits for Alex's approval):
   - tag `kit-vX.Y.Z` on `main` and move `kit-v<major>` to it;
   - publish the GitHub release with the changelog entry (`tools/release/notes.py --write-changelog` turns a hand-written `## Unreleased` section into the version's entry, [`guides/releases.md`](../guides/releases.md)), ending with "forge-business: sync by hand";
   - get a token from `actions/create-github-app-token@f418cff399f7aef4c2f0ad47e25ca7a6abbdd6fc` (v3.4.0, MIT; checked 2026-12-17) with `client-id`, `private-key`, `owner: h3ckman`, `repositories:` the five repos, `permission-contents: write` and `permission-pull-requests: write`.
3. **For each target** (a matrix job in the same environment, Linux):
   - check it out, then run `tools/claude/sync-check.sh --to <checkout>` from the tag;
   - run `scripts/check.sh --only docs,kit --all` there;
   - commit `Kit X.Y.Z` with `Refs h3ckman/forge#<the release's issue>`, push `kit/X.Y.Z/<branch>`, and open a PR into that branch with the release note `Under the hood: Kit X.Y.Z.` and the check's result;
   - if the check failed, leave the PR open and fail the job;
   - if it passed, wait for the PR's checks (`gh pr checks --watch --fail-fast`), then `gh pr merge --squash --match-head-commit <sha>`. No auto-merge: GitHub refuses it on a PR that's already mergeable ("clean status"), and shared branches have no required checks to wait for.
4. **Report:** the run's summary lists each PR and its state. A target with no change gets no PR.

## Cutting a release (the director's checklist)
1. The changelog's next entry lists every change since the last tag. Pick major, minor or patch by D-66's rule; during the freeze, a patch carries fixes only.
2. Every live umbrella and integration branch is in its repo's "Shared branches" ruleset; ask Alex to add any that's missing (`guides/claude-config.md`, "GitHub settings").
3. Minor and major releases wait for a wave boundary: no child is part-way through work on a branch older than the release.
4. Start the Kit release workflow with the version, and ask Alex to approve it. Watch the summary until every PR has merged or been handled.
5. forge-business: have its session sync it by hand (`sync-check.sh --to`, run by Alex from a terminal), one PR.
6. Pull each main checkout (plain `git pull --ff-only`, outside the sandbox), then run `tools/claude/sync-check.sh --check`: every line `same`.
7. If the release changed the user part, ask Alex to run `install.sh --release kit-vX.Y.Z`.
8. One progress note on the release's issue, linking the PRs.

## How we'll know it's done
- `kit-v1.0.0` exists, and in each of the six repos `.claude/kit.json` names it on `main` and on every live branch; `scripts/check.sh --only kit` passes in each.
- Nothing reads forge live: `rg -n 'Development/forge|forge/tools/docs|@main' scripts .githooks .github .claude` in each repo finds nothing (forge itself excepted, which runs its own source).
- A docs-only fix released as a patch reaches the five public repos' `main` and live branches in one approved run, with no hand PRs.
- Removing `scripts/docs-check/` in a repo with docs makes `scripts/check.sh --only docs` fail, not skip.
- In a worktree on a branch from before a release, a sandboxed `git merge` across it is refused with the fix, and the same command with the sandbox off goes through.
- `install.sh --check` reports the installed tag and whether a newer release changed the user part.
