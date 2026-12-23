# Plan: kit releases, pinned in every repo ([h3ckman/forge#220](https://github.com/h3ckman/forge/issues/220))

**Status:** done 2026-12-22 · **Updated:** 2026-12-22

**Outcome:** kit releases are built and in use: the Kit release workflow (`.github/workflows/kit-release.yml`), the `.claude/kit.json` pin and the `kit` check in every repo, the `kit-release` skill, and releases `kit-v1.0.0` to `kit-v1.4.1`. Step 9 is done in forge-ios, SlicerKit, sampo-3d and forge-android: each `ci.yml` runs `scripts/check.sh --only docs,kit`. forge-business and OrcaCore stay hand-synced ([h3ckman/forge#282](https://github.com/h3ckman/forge/issues/282)). Step 10 is superseded by D-66's freeze rule.

**Goal:** no Forge repo runs forge *live*. Each repo carries a released, pinned copy of the kit and the docs check. Once Alex approves a release, it reaches `main` of the five public kit repos in one run, with forge-business synced by hand; live branches take it when they next merge `main` (`main` only since 2026-12-19, h3ckman/forge#273). After `kit-v1.0.0`, the kit changes only by release. This plan builds option 1 of D-66.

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
   - **Checks, Commit statuses** and **Actions:** read only. `gh pr checks` reads each PR's check runs, statuses and workflow runs, and an App token without them gets "Resource not accessible by integration" (checked 2026-12-17, the release PR's survey);
   - **Metadata:** read (always on). It was enough to read each repo's rulesets (the targets read only branches since 2026-12-19), which the public repos show to anyone (checked 2026-12-17 without a token);
   - nothing else: no **Administration**, no **Workflows** (the App never edits `.github/`).

   Then, on the App's page, generate a private key (a `.pem` file) and note the **Client ID**.

   Install it on only forge, forge-ios, forge-android, SlicerKit and sampo-3d. Not forge-business: it's private on GitHub Free, with no auto-merge, rulesets or protected `main`, so it's synced by hand.
2. **The `kit-release` environment in forge** (Settings › Environments › New):
   - required reviewer: Alex. Leave "Prevent self-review" off: runs start from his account, since sessions sign in as him;
   - deployment branches: `main` only;
   - environment variable `KIT_APP_CLIENT_ID` (the App's Client ID) and environment secret `KIT_APP_PRIVATE_KEY` (a private key generated on the App's page). Nothing goes in forge's repo-wide secrets or in the other repos, so no other workflow can read the key.
3. **Nothing else on GitHub:** the App pushes only `kit/…` branches, which no ruleset covers, and its PRs pass the required checks like anyone's ("Bot PRs pass" the release-note check).
4. **After the first release** (step 8): `git -C ~/Development/forge fetch --tags origin`, then `~/Development/forge/tools/claude/install.sh --release kit-v1.0.0`. It installs the user part, `guard-bash` in `~/.claude/hooks/` included, and registers the guard in `~/.claude/settings.json`. Then the switch-over's last steps ([`guides/claude-config.md`](../../guides/claude-config.md), "The switch-over").
5. **Later, optional:** D-65's managed registration, `install.sh --managed` (with sudo). It puts `guard-bash` root-owned in `/Library/Application Support/ClaudeCode/hooks/`; from then on, `--release` asks for sudo only when a release changes `guard-bash.sh`.
6. **Each release:** approve its run on the workflow run's page ("Review deployments"), after reading the drafted notes and the targets in the run's summary. A release run waits for one approval.

**To remove the App:**
- Settings › Applications › Installed GitHub Apps › Configure › Uninstall cuts its access to every repo at once.
- On the App's page (Developer settings › GitHub Apps), delete each private key under "Private keys" to revoke it, or delete the App under Advanced.
- Then delete the `kit-release` environment's secret. Releases fall back to D-66's option 4, hand syncs, until a new App exists.

## Steps, in order
| # | Step | Issue | State |
|---|---|---|---|
| 1 | Alex picks an option in D-66: option 1, with D-65 | forge#220 | done (2026-12-17) |
| 2 | The release's contents: `tools/claude/CHANGELOG.md`. `sync-check.sh` also copies `tools/docs/check.py` and `checks/` to `scripts/docs-check/`, writes `.claude/kit.json`, leaves out `guard-bash.sh` (D-65), and treats forge like the other repos (copies, not links). `test.sh` cases | forge#220 | done |
| 3 | Reading the pin: `check.sh` runs `scripts/docs-check/` (forge: `tools/docs/`) and a new `kit` check. In a repo with `docs/README.md` and neither copy, the docs check **fails** with the fix ("take the latest kit release"); it never skips quietly, and there's no fallback to a sibling forge. `session-start` compares with `kit.json`, not forge's `origin/main`. `install.sh --release <tag>`, with a `--check` that compares with the recorded tag | forge#220 | done |
| 4 | The crossing guard, as D-66 specifies it (`switch`, `checkout`, `merge`, `rebase`, `reset`; the same five in D-65), in the one `guard-bash` script D-65 builds, by whoever builds that script. That the hook's input carries `tool_input.dangerouslyDisableSandbox` is shown by Engineer · Guard's evidence, not a test (a test can't make Claude Code send it) | forge#217, forge#220 | done (h3ckman/forge#224) |
| 5 | The survey ("Alex's asks"), then the Kit release workflow (below) | forge#220 | done; the survey is in the PR's description |
| 6 | Docs: `guides/claude-config.md` ("Copy it out" and "Drift" become "Releases"; in "The switch-over", the bullet saying forge's `.claude/` stays links into `tools/claude/` becomes copies at its pin), `guides/releases.md` (forge's row), D-64's update line, `tools/claude/README.md`, the rules' lines on syncs and protected crossings | forge#220 | done |
| 7 | When steps 2 to 6 are merged: one message to Alex with every command he runs, in order ("What Alex creates" 1 to 4, approving `kit-v1.0.0`, the switch-over), then he runs them | forge#220 | done |
| 8 | `kit-v1.0.0`, so the first release also lands the switch-over's hooks blocks without `guard-bash` (D-65: the repos stop registering and carrying it), replacing the switch-over's hand PRs. forge-business by hand, as each release | forge#185, forge#220 | released 2026-12-17 (run 50138606692): all 8 release PRs merged, Alex installed the user part; the switch-over waits on forge-business's hand sync |
| 9 | One hand PR per repo (the App can't edit workflows), after step 8, so the vendored check exists. Its docs-check workflow runs `scripts/check.sh --only docs,kit` on Linux instead of forge's workflow `@main`; its `pr-release-note.yml` calls `release-note.yml@kit-v1` instead of `@main` | each repo | done in forge-ios, SlicerKit, sampo-3d and forge-android (each `ci.yml` runs `scripts/check.sh --only docs,kit`); forge-business and OrcaCore stay hand-synced ([h3ckman/forge#282](https://github.com/h3ckman/forge/issues/282)) |
| 10 | The freeze starts: a dated note on forge#220 and forge#185 | forge#220 | superseded by D-66's freeze rule, which starts it from `kit-v1.0.0` |

Steps 2 to 4 and 6 touch `tools/claude/` and docs only, so one engineer builds them on one branch and one PR; step 4 goes to whoever builds D-65's `guard-bash`. Step 5 can be a second engineer, since it adds only `.github/workflows/kit-release.yml`.

## The Kit release workflow
`.github/workflows/kit-release.yml` in forge, run by hand (`workflow_dispatch`) from `main` with a `version`, the release's `issue` and `dry_run` (on by default), on Linux. Its own token has no permissions but reading forge; `concurrency` keeps two runs from overlapping.
1. **Check** (no environment, no key): `tools/claude/test.sh` and the docs check's tests; the version is X.Y.Z, newer than the last `kit-v*` tag, and `CHANGELOG.md` has a `## X.Y.Z` entry (a dry run may draft from `## Unreleased`, with a warning). It drafts the release notes (that entry, then "forge-business: sync by hand.") and lists the targets with `sync-check.sh --targets`: each of the five repos' `main` plus every existing branch its "Shared branches" ruleset names, read with the run's own token, since public rulesets need none. Then it clones each target, notes its head commit, writes the release into it (`sync-check.sh --hooks --version X.Y.Z --to <clone>`) and runs `scripts/check.sh --only docs,kit --all` there. **Target code runs only in this job, which holds no secrets,** and the step proves it: it fails if a token is in its environment or in any git config it can read (global, forge's checkout, each clone). It passes each target's repo, branch, checked commit, change and result to the release job. The run's summary shows the notes and, per target, the commit checked, whether a release would open a PR, and whether its checks pass. A **dry run** ends here: it never names the `kit-release` environment (GitHub creates a missing environment, unprotected, when a run names it), gets no key, and tags, pushes and opens nothing.
2. **Release** (environment `kit-release`: waits for Alex's approval; one job, so one approval):
   - a token from `actions/create-github-app-token@f418cff399f7aef4c2f0ad47e25ca7a6abbdd6fc` (v3.4.0, MIT; checked 2026-12-17) with `client-id`, `private-key`, `owner: h3ckman`, `repositories:` the five repos, `permission-contents: write`, `permission-pull-requests: write`, and `permission-checks`, `permission-statuses` and `permission-actions: read`. A masked token can't pass between jobs, which is one more reason for one job;
   - tag `kit-vX.Y.Z` on the run's commit and move `kit-v<major>` to it;
   - publish the GitHub release with the drafted notes;
   - target code never runs where the App token is: this job runs only forge's own files at the run's commit, its checkouts keep no credentials, and git gets them per push from `gh` and that step's token;
   - for each target with a change: clone it and confirm its head is still the commit the check job checked (if the branch moved while the run waited for approval, the target is left out, marked "moved since the check; re-run", and the run fails), write the release with forge's `sync-check.sh`, commit `Kit X.Y.Z` as the App (its body links the release and says `Refs h3ckman/forge#<the release's issue>`), push `kit/X.Y.Z/<branch>`, and open a PR into that branch with the release note `Under the hood: Kit X.Y.Z.` and the check job's result, or update the PR already open from that branch. A target with no change gets no PR;
   - then for each PR: if its docs or kit check failed, leave it open; otherwise wait for its checks to start and finish (`gh pr checks --watch --fail-fast`), then `gh pr merge --squash --match-head-commit <sha> --delete-branch`. No auto-merge: GitHub refuses it on a PR that's already mergeable ("clean status"), and shared branches have no required checks to wait for. A PR with no checks isn't merged. Any PR left open fails the run;
   - a re-run after a failure keeps the tag and release it made, and updates the same PRs.
3. **Report:** the run's summary lists each PR and its state.

## Cutting a release (the director's checklist)
1. The changelog's `## Unreleased` section lists every change since the last tag. Pick major, minor or patch by D-66's rule (during the freeze, a patch carries fixes only), and land a PR that renames it to `## X.Y.Z`: `main` takes PRs only, and the workflow refuses a version with no entry.
2. **Dropped (2026-12-19, h3ckman/forge#273):** no branch needs to be in a "Shared branches" ruleset. Releases target `main` only, a live branch takes one when it next merges `main`, and the ruleset stays for its protection only.
3. Minor and major releases wait for a wave boundary: no child is part-way through work on a branch older than the release.
4. Start the Kit release workflow with the version as a dry run (`gh workflow run kit-release.yml --repo h3ckman/forge -f version=X.Y.Z -f issue=<N>`), and read its summary. Then start it with `-f dry_run=false` and ask Alex to approve it. Watch the summary until every PR has merged or been handled.
5. forge-business and OrcaCore: have each one's session sync it by hand (`~/Development/forge/tools/claude/sync-check.sh --release kit-vX.Y.Z --hooks --to <worktree>`, no `--hooks` for OrcaCore, run by Alex from a terminal), one PR each.
6. Pull each main checkout the same day (plain `git pull --ff-only`, outside the sandbox), then run `tools/claude/sync-check.sh --check`: every line `same`. Running sessions take a release's hooks and skills from the main checkout, so until it's pulled they run the old ones (`guides/claude-config.md`, "Releases").
7. If the release changed the user part, ask Alex to run `install.sh --release kit-vX.Y.Z`.
8. One progress note on the release's issue, linking the PRs.

## How we'll know it's done
- `kit-v1.0.0` exists, and in each of the six repos `.claude/kit.json` names it on `main` and on every live branch; `scripts/check.sh --only kit` passes in each.
- Nothing reads forge live: `rg -n 'Development/forge|forge/tools/docs|@main' scripts .githooks .github` in each repo finds nothing (forge itself excepted, which runs its own source). `.claude` is left out: its rules name forge's tools by path on purpose.
- A docs-only fix released as a patch reaches the five public repos' `main` and live branches in one approved run, with no hand PRs.
- Removing `scripts/docs-check/` in a repo with docs makes `scripts/check.sh --only docs` fail, not skip.
- In a worktree on a branch from before a release, a sandboxed `git merge` across it is refused with the fix, and the same command with the sandbox off goes through.
- `install.sh --check` reports the installed tag and whether a newer release changed the user part.
