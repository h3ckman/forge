# Plan: forge as the source of Claude Code's hooks, rules and checks ([h3ckman/forge#128](https://github.com/h3ckman/forge/issues/128))

**Status:** done (2026-12-17) · started 2026-12-15 · **Updated:** 2026-12-17

**Outcome:** forge's `tools/claude/` is the one source of the hooks, rules, settings fragment and repo check ([h3ckman/forge#161](https://github.com/h3ckman/forge/pull/161) to [#206](https://github.com/h3ckman/forge/pull/206)); Alex installs it with `install.sh`, and `sync-check.sh` copies it into the other repos. The rule is [D-64](../../decisions/D-64-checks-live-in-the-layer-that-fits.md) and the how-to [`guides/claude-config.md`](../../guides/claude-config.md), which also holds the GitHub settings Alex applies. Left: SlicerKit's and ViewportKit's check in [h3ckman/forge#187](https://github.com/h3ckman/forge/issues/187), the kit's copy into the other repos in [h3ckman/forge#207](https://github.com/h3ckman/forge/issues/207), and steps 4 and 5 in [h3ckman/forge#209](https://github.com/h3ckman/forge/issues/209).

**Goal:** every safeguard has one versioned, tested source in forge, installed on Alex's Mac by one command and kept in step across every Forge repo:
- the Claude Code hooks and rules, and the hook parts of the settings;
- each repo's check;
- the git hooks.

Each check sits in the layer that fits it, so sessions correct themselves instead of stopping to ask Alex, and CI goes red less often.

## Where it stands
- **Before:** three hooks (`guard-bash`, `lint-workflows`, `check-before-stop`), Alex's settings and four rules files lived only in `~/.claude`, with no history or tests.
- **Now, on branch `chore/claude-config`:** everything in step 1. `tools/claude/test.sh` covers the four hooks, the install and the check's modes. The rule is [D-64](../../decisions/D-64-checks-live-in-the-layer-that-fits.md), and the how-to is [`guides/claude-config.md`](../../guides/claude-config.md).
- **Tried with `--all` on 2026-12-15** (as `claude-check.sh`): forge-android, forge-business, SlicerKit and ViewportKit pass. OrcaCore and forge-ios only flagged problems that were already there. forge-ios's builds weren't finished: the disk filled.
- **A hand-off brief from another session** (`~/Development/claude-hooks-handoff/BRIEF.md`) is part of this plan, except its per-repo check scripts: a forge base with a layer per repo replaces them.

## The layers
| Layer | Where | Runs for | When | What belongs there |
|---|---|---|---|---|
| Repo settings and rulesets | GitHub | every PR | at merge | Merge method, required checks, push protection, deleting merged branches: configure, don't police |
| CI | GitHub Actions | every author, every PR | push | The authority: required checks nobody can skip |
| Git hooks | each repo's `.githooks/`, turned on by `core.hooksPath` | everyone who turns them on | commit | A thin shim that runs `scripts/check.sh --staged`: seconds, not minutes |
| The repo check | each repo's `scripts/check.sh` (the forge base) and `scripts/check.repo.sh` (that repo's layer) | people, git hooks, the Stop hook, later CI | on demand | What a change must pass: parse checks, secrets, docs, builds, the repo's quick tests |
| Claude Code hooks | forge `tools/claude/hooks`, installed into `~/.claude/hooks` | Claude only | tool events | Command hygiene before a command runs (`guard-bash`), lint after an edit (`lint-workflows`), the repo check before finishing (`check-before-stop`), setup at session start (`session-start`) |
| Settings | forge `tools/claude/settings-fragment.json`, merged into `~/.claude/settings.json` | Claude on this Mac | always | What can run at all: sandbox, permissions, the hooks' registration |
| Rules files | forge `tools/claude/rules`, installed into `~/.claude/rules` | Claude | every session | Anything that needs judgment |

**The rule (D-64):** a check moves into a mechanical layer only after it has gone wrong once and a script can decide it without judgment. Then its rules entry shrinks to one line naming where it's enforced. CI stays the authority. The local layers exist to give feedback sooner and to save CI runs.

## Decisions (Alex, 2026-12-15)
1. **One check per repo, named `scripts/check.sh`, with forge as the base.**
   - **The base** is the same in every repo, copied from forge's `tools/claude/check.sh` by `tools/claude/sync-check.sh`. It works out what applies from the files present: a repo with no `gradlew` never runs a Gradle step, so iOS never carries Android's.
   - **Each repo's own layer, `scripts/check.repo.sh`,** is optional. It sets variables (the Xcode destination, checks to skip) and can define `repo_checks()`, which the base runs last with its own helpers.
   - **First layers:**
     - forge: the Python tools' tests;
     - forge-ios: the Xcode destination;
     - SlicerKit: `swift test` for the core, and `cargo clippy` plus `cargo test` for its own engine;
     - ViewportKit: `cargo clippy` plus `cargo test`;
     - forge-android: none until it has code;
     - OrcaCore and forge-business: none.
   - **Modes:** `--staged` (what the git hook runs), the default (the whole branch, what the Stop hook runs), and `--all`.
   - **Protection:** the settings fragment moves the ask and denyWrite patterns from `scripts/claude-check.sh` to `scripts/check.sh` and `scripts/check.repo.sh` (a pattern would also catch OrcaCore's upstream `scripts/check_*.sh`), and the Stop hook runs `scripts/check.sh`.
2. **`xcodebuild` stays in the base check.** Sessions use it constantly, and a broken build is the most common thing to catch. To keep it cheap:
   - **Build where the session built.** The check finds the newest DerivedData whose `WorkspacePath` is this worktree's project, even one a session named itself with `-derivedDataPath`, and builds there.
   - **Use the same destination as the session.** forge-ios's layer sets its test simulator and `ARCHS=arm64`.
   - **Build only when app files changed.**
   
   Measure a cold and a warm build of Forge and Gallery. If a warm build takes more than about 5 minutes, Gallery moves into the forge-ios layer and builds only when `Gallery/` changed.
3. **Git hooks and Claude hooks share one check.**
   - `.githooks/pre-commit` becomes a shim that runs `scripts/check.sh --staged`: fast checks on staged files only (docs, secrets, parse checks). It runs for anyone who commits.
   - The Stop hook runs `scripts/check.sh` over the whole branch, with builds and the layer's tests.
   - One definition, so they can't drift apart.
   - `.githooks/` stays the convention in every repo, forge included.
4. **`core.hooksPath` in every repo.**
   - `install.sh` sets it in every Forge repo beside forge that has `.githooks/`, and `install.sh --check` names any repo without it. Today forge and forge-business lack it.
   - The SessionStart hook also sets it in any h3ckman repo a session starts in.
5. **Merges: one convention, set in the repo settings.**
   - **Every repo:** squash only, the PR title as the subject, the commits' messages as the body (their `Fixes` lines still close issues), merged branches deleted, auto-merge allowed. Alex sets these with the loop in step 0.
   - **The command:** `gh pr merge <N> --auto --squash --match-head-commit <reviewed sha>`. `--match-head-commit` means a push after the review can't slip into the merge.
   - **`--admin`** skips CI, so it's only for PRs that change nothing CI checks: docs, meaning `.md` files and anything under `docs/` (decision 7).

   | Option | What it does | Use |
   |---|---|---|
   | `--squash` | One commit on `main`, titled "<PR title> (#N)" | The method |
   | `--merge` | A merge commit plus every commit from the branch; its default subject is the branch name | Turned off in the repo settings |
   | `--rebase` | Replays the commits, with no PR number in them | Turned off in the repo settings |
   | `--auto` | Merges once the required checks pass | Every merge except docs-only ones |
   | `--match-head-commit <sha>` | Merges only if the branch is still at the reviewed commit | Every merge after a review |
   | `--admin` | Skips the required checks | Docs-only PRs (`.md` files and anything under `docs/`) |
   | `--delete-branch` | Deletes the branch | Replaced by the repo setting |
   | `--subject` | Sets the merge commit's subject | Not needed: the squash title comes from the settings |

   **What changes elsewhere:**
   - guard-bash's case 4 denies `--merge` and `--rebase` in h3ckman repos, with the command as the fix;
   - `github.md`, every repo's CLAUDE.md and the rules give the same command.
6. **The SessionStart hook** (`tools/claude/hooks/session-start.sh`) is new. It must stay fast, because it delays the session's start. Its output reaches Claude as context, so warnings are short and say what to do.
   - **Every repo:**
     - set `core.hooksPath` to `.githooks` where it's missing;
     - fetch origin in the background;
     - when `~/.claude` differs from forge's `tools/claude` on `origin/main`, say "tell Alex to run the install". The hook compares the files and settings itself, the way `install.sh --check` does; it never runs forge's code;
     - warn when the disk has under 25 GB free, ahead of guard-bash's 20 GB limit for builds.
   - **New worktrees:** copy the gitignored files listed in the repo's `.worktreeinclude` from the main checkout when they're missing. Claude Code reads the same file for the worktrees it creates. For forge-ios, those are `Config/Signing.local.xcconfig` and `Config/Catalog.local.xcconfig`.
   - **iOS** (a repo with a `.xcodeproj` at its root):
     - warn when the simulator the repo's layer names isn't installed;
     - warn when the Metal toolchain is missing, which the Gallery's shaders need.
   - **Rust** (a repo with Cargo workspaces): warn when the toolchain in `rust-toolchain.toml` isn't installed.
   - **Android:** a JDK and the Android SDK, once forge-android has code.
   - **Nothing from a repo runs at session start.** The hook only reads the repo's files, so a session can't change what runs when the next one starts.
7. **The admin-merge guard is guard-bash's case 6.** When a command runs `gh pr merge --admin`, the guard reads the PR's changed files (`gh pr view <N> --json files`). It denies the merge unless every file is docs: `.md` files or anything under `docs/`. Docs-only PRs skip CI this way, and everything else waits for it with `--auto`.
8. **CI keeps its checks.**
   - **Why:** it's the only layer that runs for every author, for edits on the web, and for bots, and nobody can skip it.
   - **Later:** CI's cheap checks call `scripts/check.sh --only docs,secrets,json,shell,workflows,python` on Linux, so CI, the git hook and the Stop hook share one definition.
   - **Required checks:** the docs check becomes required in every repo, as the release note already is.
9. **The rest of the hand-off brief as written:**
   - the D-64 decision;
   - `install.sh`: shows a diff, backs up, merges the settings fragment, validates the result, and has `--check`;
   - `test.sh` for every hook;
   - the guide;
   - the rules changes: a Hooks section, and each hook-enforced rule cut to one line naming its hook.
10. **Hooks are installed per user for now.** Project-level `.claude/settings.json` waits until other people, or cloud sessions, work in the repos.

## Steps, in order
| # | Step | Who | State |
|---|---|---|---|
| 0 | Repo settings: squash only, PR title, merged branches deleted, in all seven repos (the loop below) | Alex | done in all seven (checked 2026-12-15) |
| 1 | forge PR `chore/claude-config`. It contains:<br>• `tools/claude/`:<br>&nbsp;&nbsp;– the hooks: `guard-bash` with cases 4 and 6 changed or new, `lint-workflows`, `check-before-stop` pointed at `scripts/check.sh`, and the new `session-start`;<br>&nbsp;&nbsp;– `test.sh`, covering every hook;<br>&nbsp;&nbsp;– the rules, `settings-fragment.json` and `install.sh`;<br>&nbsp;&nbsp;– the base `check.sh` with its modes and layer support, `sync-check.sh`, and a layer example;<br>• forge's own `scripts/check.sh`, its layer and a `.githooks/pre-commit` shim;<br>• the guide, D-64, the CLAUDE.md lines, and `github.md`'s merge section | child session | done ([#161](https://github.com/h3ckman/forge/pull/161)) |
| 2 | `cd ~/Development/forge && git pull && ./tools/claude/install.sh`. Then `install.sh --check` exits 0 and `/hooks` lists all four hooks | Alex | done (2026-12-17) |
| 3 | One PR per repo, made with the sync tool: forge-ios, SlicerKit, ViewportKit and forge-android. Each has `scripts/check.sh`, the repo's layer, the `.githooks/pre-commit` shim and the CLAUDE.md lines. forge-business commits straight to `main`. OrcaCore gets the base only. Each lands with the merge command above | child session | forge-ios, forge-android and forge-business done; SlicerKit and ViewportKit in [#187](https://github.com/h3ckman/forge/issues/187) |
| 4 | Measure each repo's check, cold and warm, and record it in the guide | child session | forge only; the rest in [#209](https://github.com/h3ckman/forge/issues/209) |
| 5 | Later: CI's cheap checks call `scripts/check.sh`, and the docs check becomes required everywhere | later | [#209](https://github.com/h3ckman/forge/issues/209) |
| 6 | Close-out of the config wave ([h3ckman/forge#199](https://github.com/h3ckman/forge/issues/199), [#202](https://github.com/h3ckman/forge/issues/202)): `guard-bash` thinned to six checks that need logic (disk, `--admin`, `GIT_*`, `git -c`, `git config`, a forced worktree remove that would lose commits), read by each command's first words; the others move to the fragment's deny rules or GitHub's rulesets, with the settings Alex applies in the guide; the rules gain the wave's lessons (`gh --jq`, tools by path, `git fetch` before `switch`, no `cd`, `rg`, self-clean-up); the fragment mirrors Alex's `git -C` settings and drops the worktree-remove asks | child session | done ([#206](https://github.com/h3ckman/forge/pull/206)) |

**Step 0, the repo settings.** Alex runs this from a terminal; it prints each repo's settings afterwards:
```bash
for r in forge forge-ios forge-android SlicerKit ViewportKit OrcaCore forge-business; do gh api -X PATCH "repos/h3ckman/$r" -F allow_squash_merge=true -F allow_merge_commit=false -F allow_rebase_merge=false -F allow_auto_merge=true -F delete_branch_on_merge=true -f squash_merge_commit_title=PR_TITLE -f squash_merge_commit_message=COMMIT_MESSAGES --jq '"\(.name): squash=\(.allow_squash_merge) merge=\(.allow_merge_commit) rebase=\(.allow_rebase_merge) title=\(.squash_merge_commit_title) delete=\(.delete_branch_on_merge)"'; done
```

## How we'll know it's done
- `./tools/claude/test.sh` passes for all four hooks.
- On Alex's Mac, `./tools/claude/install.sh --check` exits 0, and `./tools/claude/sync-check.sh --check` shows every repo the same.
- `git config core.hooksPath` is `.githooks` in every repo that has one.
- Every repo's settings allow squash merges only, with the PR title as the subject.
- In forge-ios, a session that leaves the build broken gets sent back by the Stop hook. One that runs `bash /abs/x.sh` gets the teaching reason instead of an approval prompt.
- Every merge on `main` is one commit titled "<PR title> (#N)".

