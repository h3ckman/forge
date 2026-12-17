# Claude Code's hooks, rules and the repo check

How the safeguards around Claude Code sessions work in the Forge repos, how to change and install them, and how to answer a hook's denial. The rule for what goes where is [D-64](../decisions/D-64-checks-live-in-the-layer-that-fits.md); the files are in [`tools/claude/`](../../tools/claude/README.md).

## The layers
Each check sits in the layer that fits it. CI is the authority; the local layers give feedback sooner and save CI runs.

| Layer | Where | Runs for | When | What belongs there |
|---|---|---|---|---|
| Repo settings | GitHub | every PR | at merge | Squash merges only, titled with the PR title; merged branches deleted; auto-merge ([`github.md`](github.md)) |
| CI | GitHub Actions | every author | push | Required checks nobody can skip |
| Git hooks | each repo's `.githooks/`, on through `core.hooksPath` | everyone who commits | commit | `pre-commit` runs `scripts/check.sh --staged`: seconds, not minutes |
| The repo check | each repo's `scripts/check.sh` and its layer, `scripts/check.repo.sh` | people, the git hook, the Stop hook | on demand | What a change must pass: docs, secrets, parse checks, builds, the repo's quick tests |
| Claude Code hooks | `tools/claude/hooks/`, installed in `~/.claude/hooks/`; copied into each repo's `.claude/hooks/` | Claude only | tool events | Command hygiene, workflow lint, the repo check before finishing, setup at session start |
| Settings | `tools/claude/settings-fragment.json`, merged into `~/.claude/settings.json` | Claude on this Mac | always | What can run at all: the sandbox, permissions, the hooks' registration |
| Rules | `tools/claude/rules/`, installed in `~/.claude/rules/`; copied into each repo's `.claude/rules/` | Claude | every session | Anything that needs judgment |
| Agents and skills | `tools/claude/agents/` and `skills/`, installed in `~/.claude/agents/` and `~/.claude/skills/`; copied into each repo's `.claude/` | Claude | when a session calls them | The read-only role agents, and the steps a parent repeats: starting a child, checking its hand-back |

Hooks are registered per user for now, through the settings fragment; no repo's settings has a `hooks` block.

**Copies in each repo.** Every Forge repo carries the shared rules, the role agents, the hook scripts and the kit's skills (`start-child`, `child-handback`, `track-work`) in its own `.claude/`, so a fresh clone has them. `./tools/claude/sync-check.sh` writes them from forge's `tools/claude/`, and `--check` lists each copy as same, differs or missing (a hook copied without its executable bit differs). For a repo that doesn't use the repo check yet, `--no-check-script` copies or checks only the `.claude/` files and leaves `scripts/check.sh` alone, since a `scripts/check.sh` there would start the check in its Stop hook. forge itself has links instead: its `.claude/rules/`, `agents/`, `hooks/` and kit skills point into `tools/claude/`, so there's one source. A repo's own files in those folders, such as forge-ios's `mockups` skill, are left alone.

**Repo-only skills** (such as forge-ios's `mockups`) live in that repo's `.claude/skills/`. Edit them with the Edit and Write tools in a worktree and land them by PR: shell commands can't write there, and `sync-check` leaves them alone.

Until Alex switches over, the installed copies in `~/.claude/` still run too, so a session loads the shared rules twice: once from `~/.claude/rules/` and once from the repo. Where a skill exists in both places, the installed one wins ([skills](https://code.claude.com/docs/en/skills), "Resolve skills that share a name"). Desktop worktree sessions read skills, agents, hooks and settings from the main checkout, and `CLAUDE.md` and `.claude/rules/` from the worktree ([worktrees](https://code.claude.com/docs/en/worktrees)).

## The repo check
Every repo has `scripts/check.sh`, a copy of forge's `tools/claude/check.sh`. It works out what applies from the files present, so a repo with no `gradlew` never runs a Gradle step.

```bash
scripts/check.sh                  # the whole branch against origin's default branch: what the Stop hook runs
scripts/check.sh --staged         # what's staged, fast checks only: what the pre-commit hook runs
scripts/check.sh --all            # every file, for instance after changing the check
scripts/check.sh --only docs,json # some checks, by name
scripts/check.sh --skip xcode     # leave some out
```

**The checks:** `docs` (forge's docs check, in repos with `docs/README.md`), `secrets` (gitleaks), `json`, `shell` (`bash -n` and shellcheck's errors), `workflows` (actionlint), `python` (parse only), `swift` (`swift build` per changed package), `xcode` (each shared scheme named after the app it builds, in a project at the root), `rust` (`cargo check` per changed workspace) and `gradle`. A check whose tool isn't installed says so and is skipped. `--staged` runs only docs, secrets and the parse checks, on the staged copies of the files.

**Builds reuse the session's build.** The `xcode` check builds where Xcode last built this checkout's project: of the DerivedData folders whose `info.plist` names it (even one a session chose with `-derivedDataPath`), the one whose build log changed last. It falls back to Xcode's default folder. It builds only when files outside the repo's tooling folders changed, and it skips with a note while an `xcodebuild` for the same checkout is running, such as a session's test run, rather than wait on its locked build database.

**The layer,** `scripts/check.repo.sh`, is optional. The base sources it, so it sets variables and defines `repo_checks()`, which runs last except with `--staged`. [`check.repo.example.sh`](../../tools/claude/check.repo.example.sh) shows each variable and helper.

| Repo | Its layer |
|---|---|
| forge | `tools/claude/test.sh` when `tools/claude/` changed; the release-notes tests; the spec check when `jsonschema` is installed |
| forge-ios | the test simulator and `ARCHS=arm64`, so the check reuses the session's builds |
| SlicerKit | `swift test` for the core; `cargo clippy` and `cargo test` for its own engine |
| ViewportKit | `cargo clippy` and `cargo test` |
| forge-android, OrcaCore, forge-business | none |

**How long it takes** (measured when each repo got its check; cold means no build to reuse):

| Repo | Cold | Warm |
|---|---|---|
| forge | n/a (no builds) | about 10 s with `tools/claude/` changed |

## The hooks
| Hook | Event | What it does |
|---|---|---|
| `guard-bash` | before each shell command | Denies seven mistakes that need logic a permission rule can't express: a build (`xcodebuild`, `swift build`/`test`, `cargo build`…, `scripts/check.sh`) with under 20 GB free; `gh pr merge --admin` in an h3ckman repo unless it's a squash merge of a PR that changes only `.md` files and `docs/` (it looks the PR up; after a `cd` the command must name `--repo`); a `GIT_*` variable set for a command or exported; `git --config-env`, or `git -c` with a key outside the `git config` list; a `git config` write, in any scope, to any key but `user.name`, `user.email`, `pull.rebase`, `pull.ff`, `push.default`, `push.autoSetupRemote`, `init.defaultBranch`, `branch.<name>.remote`, `branch.<name>.merge`, `core.autocrlf` and `fetch.prune` (reads pass; `--edit` and options it doesn't know are refused); and a forced `git worktree remove` (`--force`/`-f`, plain or `git -C <repo>`) when the worktree has commits on no remote that aren't a merged PR's head or under one (`gh pr list --state merged --search <sha>`), or when the worktree can't be found or GitHub can't answer in time (one `gh pr list` of the last 200 merged PRs, inside the hook's 20 s); and a push the asks can't see: a force push in a cluster (`-uf`) or a remote branch delete written `:<branch>` or `-d`. It reads each command by its first words: the line is split at `;`, `&&`, `\|\|`, `\|`, `&`, parentheses, backticks and newlines outside quotes, wrappers (`env`, `command`, `time`, `nice`, `timeout`, `xargs`…) and assignments are skipped, and heredoc bodies are dropped, so a quoted mention in a grep pattern, a commit message, a `gh --body` or a heredoc fed to `cat` never trips it. The body of `bash -c`, `sh -c` and the like, and `eval`'s words, are checked as commands. Where each of the old checks went is in "Where each guard lives" below |

| `lint-workflows` | after an Edit or Write | actionlint on an edited GitHub workflow, its errors sent back to Claude |
| `check-before-stop` | before a session finishes | `scripts/check.sh`, when something other than docs changed and that tree hasn't passed; sends the session back up to three times |
| `agent-guard` | before each tool call of a role agent, from the agent's own frontmatter | Denies `git push` and `gh` to every role, and holds each role to its writes and git commands: an architect writes only plans and decisions, a reviewer writes nothing, a verifier writes only in `$TMPDIR` and changes no history. Found in `$CLAUDE_PROJECT_DIR/.claude/hooks/`, then `~/.claude/hooks/`; with neither, or without `jq`, the call is denied. It runs only in a trusted workspace: Claude Code skips an agent's frontmatter hooks until the folder is trusted ([sub-agents](https://code.claude.com/docs/en/sub-agents), "Hooks in subagent frontmatter"), so in an untrusted folder the role agents run unguarded |
| `session-start` | when a session starts | Sets `core.hooksPath`; fetches origin in the background with git hooks off; copies `.worktreeinclude`'s gitignored files into a new worktree; warns about a low disk (under 25 GB), drift between `~/.claude` and forge's `origin/main`, and a missing simulator, Metal toolchain, Rust toolchain, JDK or Android SDK. It only reads the repo, so nothing from a repo runs when a session starts |

**Answering a denial:** the reason is the rule, with the fix. Follow it. Never reword a command to get past a hook (`git -C`, `sh -c`, a variable, a split command, another tool). If a hook is wrong, stop, tell Alex the command and the reason, and propose the fix in a `tools/claude/` PR.

## Where each guard lives
Alex chose (2026-12-17, h3ckman/forge#199) to keep `guard-bash` to the checks that need logic, and to give every other guard the layer built for it: GitHub's rulesets enforce on the server, for everyone; the settings' deny rules refuse a command by its first words ([permissions](https://code.claude.com/docs/en/permissions)). Claude Code applies deny and ask rules to every subcommand: across `&&`, `;` and `|`, inside subshells, `$(…)` and loops, and after stripping `timeout`, `time`, `nice`, `nohup`, `stdbuf`, `command` and `builtin`. Quoted text isn't matched, so a mention in a grep pattern or a commit message never trips one. That's why rules replace the old tokenizer.

**What the rules don't cover** ("What a Bash rule doesn't match"): a rule matches the command as written, not the program. So every git deny rule has a `git -C *` form beside it, and `git -c` is the hook's (check 4), but `/usr/bin/git push`, `sh -c 'git push'` and the like pass the rules. Those spellings are left to:
- GitHub, which refuses force pushes, deletion and non-squash merges on `main` from any client;
- the sandbox, which holds every command that isn't on the excluded list;
- auto mode's classifier, which reviews each command.

The rules say which form to write; the hook and GitHub hold what matters.

**How the layers combine** ("Precedence among rules, hooks, and mods"): a hook's refusal stops a command even when an allow rule matches, and deny and ask rules still apply when a hook lets a command through. So `guard-bash` only ever blocks; it never allows. Alex's sessions sign in with an API key and have no managed settings, so an installed mod answering `tool.check` could approve what a hook or rule refused. None is installed (checked 2026-12-17); installing one is Alex's call.

| Guard (old `guard-bash` check) | Now | How |
|---|---|---|
| 1. Scripts run from caches or temp folders | Deny rules | Each of `/tmp/`, `/private/tmp/`, `$TMPDIR/`, `${TMPDIR}/`, `"$TMPDIR"/`, `"$TMPDIR/`, `/var/folders/`, `/private/var/folders/` and `~/Library/Caches/`, run directly or after `source`, `.`, `exec`, `python` or `python3`; after `bash`, `sh` or `zsh`, guard 5's rules cover the absolute and `~/` ones |
| 2. Builds with under 20 GB free | Hook | Reads the free space, which no rule can |
| 3. A worktree push without a refspec; branch names | Deny rules | `Bash(git push)`, `Bash(git push origin HEAD)`… and `Bash(git push * claude/*)`, each with its `git -C *` form; other names are checked in review |
| 4. Merge methods (squash only; merge commits only into umbrella branches) | GitHub | `main`'s ruleset allows squash only; merge commits stay on where umbrella branches need them (below) |
| 5. A shell plus an absolute or `~/` path | Deny rules | `Bash(bash /*)`, `Bash(bash ~/*)`, the same for `sh` and `zsh` |
| 6. `--admin` only for docs-only PRs | Hook | Reads the PR's files from GitHub; a bypass can't be scoped to paths |
| 7. `GIT_*` variables | Hook | A deny rule matches past a leading assignment, so it can't see one |
| 8. `git -c` and `--config-env` | Hook | Allows the keys of check 9, which a deny rule can't carve out |
| 9. `git config` writes | Hook | A key allowlist |
| 10. `git clone -c`/`--config`, `--template` | Deny rules | `Bash(git clone *-c *)`, `Bash(git clone *--con*)`, `Bash(git clone *--te*)`, `Bash(git init *--te*)`, each with its `git -C *` form |
| 11. Force-push clusters and `:branch` deletes | Hook (check 7) and GitHub | The hook refuses a cluster with `f` (`-uf`), a `:<branch>` refspec and `-d`, which the asks can't see; `-f`, `--force`, `+<ref>` and `--delete` ask, with their `git -C *` forms. GitHub refuses force pushes and deletion on `main` and the shared `feat/` branches |
| Pushes to `main` | Deny rules, until GitHub's settings are on | `Bash(git push *:refs/heads/main)`, `Bash(git push *:main)`, `Bash(git push origin main)`, each also with flags after the refspec (`… *`), and their `git -C *` forms |
| A mirror push | Deny rules | `Bash(git push *--mirror*)` and its `git -C *` form: it would overwrite or delete every branch on the remote |
| 12. A forced worktree remove that would lose commits | Hook | Compares the worktree's commits with the remotes and merged PRs |
| The tokenizer for quoted text | Dropped | The hook reads commands by their first words instead |

## GitHub settings (Alex applies)
What the repos have on 2026-12-17: squash merges on and rebase off everywhere, merge commits on only in forge-ios; a "Protect main" ruleset (deletion, non-fast-forward) on `main` in forge, forge-android, SlicerKit and ViewportKit, and "Main" in forge-ios, which also has a pull-request rule allowing squash only; a "Release note" ruleset requiring the `release-note / check` (and `App / required` in forge-ios), with repository admins allowed to bypass it always; OrcaCore has only its release-tag ruleset. Nobody can bypass the `main` rulesets.

What each repo should have, so GitHub holds what `guard-bash` checks 4 and 11 held:
- **`main` takes pull requests only, squash only, no force pushes or deletion,** with nobody allowed to bypass. Add a `pull_request` rule with `allowed_merge_methods: ["squash"]` and 0 approvals (see "Reviews on GitHub" above) to each "Protect main" ruleset. forge-ios's "Main" already has it.
- **The required checks' bypass is for pull requests only,** so `gh pr merge --admin` still merges a docs-only PR, but nobody pushes past CI to `main`: set the "Release note" bypass from `always` to `pull_request`. `guard-bash` keeps `--admin` to docs-only squash merges.
- **Merge commits** stay on in forge-ios for `main` into `feat/ui-overhaul`: the repo allows them, and only `main`'s ruleset forbids them. Another repo turns them on the same way when it gets an umbrella branch.
- **Shared `feat/` branches** (umbrella and integration branches, today `feat/ui-overhaul` in forge and forge-ios) refuse force pushes and deletion, with no bypass. The ruleset names each one: a pattern over all of `feat/*` would also stop merged branches from being deleted. `guard-bash` check 7 refuses the force-push clusters and `:<branch>` deletes the asks can't see; `-f`, `--force`, `+<ref>` and `--delete` ask Alex.
- **OrcaCore** takes direct pushes to its `core/<tag>` branches, one topic per commit (SK-21), and its default branch is `core/v2.5.3`. It gets no pull-request or squash rule: its `core/*` branches refuse force pushes and deletion only.

**These go on first.** Until they're applied, `main` in forge, forge-android, SlicerKit and ViewportKit takes direct pushes and any merge method the repo allows. The fragment's deny rules on pushes to `main` (`Bash(git push *:refs/heads/main)`, `Bash(git push origin main)` and their `git -C *` forms) hold the gap for sessions; they stay until Alex has applied these settings and checked them.

Alex applies (each is one call; the ruleset IDs are the ones listed by `gh api repos/h3ckman/<repo>/rulesets`):
```bash
for r in forge:29161871 forge-android:29161878 SlicerKit:29161882 ViewportKit:29259040; do gh api -X PUT "repos/h3ckman/${r%%:*}/rulesets/${r##*:}" --input - <<'EOF'
{"name": "Protect main", "target": "branch", "enforcement": "active", "bypass_actors": [],
 "conditions": {"ref_name": {"include": ["~DEFAULT_BRANCH"], "exclude": []}},
 "rules": [{"type": "deletion"}, {"type": "non_fast_forward"},
   {"type": "pull_request", "parameters": {"allowed_merge_methods": ["squash"], "required_approving_review_count": 0,
     "dismiss_stale_reviews_on_push": false, "require_code_owner_review": false, "require_last_push_approval": false,
     "required_review_thread_resolution": false}}]}
EOF
done
```
```bash
for r in forge:29333054 forge-ios:29333055 forge-android:29333056 SlicerKit:29333057 ViewportKit:29333058; do gh api "repos/h3ckman/${r%%:*}/rulesets/${r##*:}" --jq '.bypass_actors = [{"actor_id": 5, "actor_type": "RepositoryRole", "bypass_mode": "pull_request"}] | {name, target, enforcement, bypass_actors, conditions, rules}' | gh api -X PUT "repos/h3ckman/${r%%:*}/rulesets/${r##*:}" --input -; done
```
```bash
for r in forge forge-ios; do gh api -X POST "repos/h3ckman/$r/rulesets" --input - <<'EOF'
{"name": "Shared branches", "target": "branch", "enforcement": "active", "bypass_actors": [],
 "conditions": {"ref_name": {"include": ["refs/heads/feat/ui-overhaul"], "exclude": []}},
 "rules": [{"type": "deletion"}, {"type": "non_fast_forward"}]}
EOF
done
```
```bash
gh api -X POST repos/h3ckman/OrcaCore/rulesets --input - <<'EOF'
{"name": "Protect core branches", "target": "branch", "enforcement": "active", "bypass_actors": [],
 "conditions": {"ref_name": {"include": ["refs/heads/core/*"], "exclude": []}},
 "rules": [{"type": "deletion"}, {"type": "non_fast_forward"}]}
EOF
```
When a new umbrella or integration branch is cut, add it to "Shared branches": `gh api repos/h3ckman/<repo>/rulesets/<id>`, add `refs/heads/<branch>` to `include`, and PUT it back.

Check afterwards with `gh api repos/h3ckman/<repo>/rules/branches/main --jq '[.[].type]'`: forge, forge-ios, forge-android, SlicerKit and ViewportKit list `deletion`, `non_fast_forward` and `pull_request`; the same call on `feat/ui-overhaul` lists `deletion` and `non_fast_forward`, and on OrcaCore's `core/v2.5.3` too. A workflow that pushes to `main` itself would then need a bypass entry of its own; none does today, as far as this guide knows, so check a release workflow's first run after the change.

## The roles kit
Every session has a role (`rules/coordinating-sessions.md`, "Roles"). The kit makes the roles easy to follow:
- **Role agents,** in `agents/`: `architect`, `engineer` and `reviewer` (Opus), `researcher` and `verifier` (Sonnet), as Claude Code subagents a session hands a bounded piece to. The researcher has no `Bash` and no edit tools. The other four each run in a worktree of their own (`isolation: worktree`), and their frontmatter `hooks` call `agent-guard.sh <role>` before every tool call: no role may `git push` or run `gh`, and each is held to its own writes and git commands (the hook's header lists them). The parent pushes and opens PRs. Tool lists and the guard enforce most of a role, not all of it; the role is the rule.
- **`start-child`,** in `skills/start-child/`: the director or a manager starts a child session in a role with it. It checks the family's limits, titles the session `<Role> · <keyword>`, fills the role's template in `templates/` (an architect's is [`templates/architect.md`](../../tools/claude/skills/start-child/templates/architect.md)) from facts checked that day, saves the brief to `~/.claude/briefs/<family>/` with the Write tool, sets the role's model and effort, and starts it with `wake_when_done`, or proposes a card on a turn Alex didn't begin. `--dry-run` writes a sample brief to `$TMPDIR` and starts nothing. There's no director template: Alex directs the director.
- **`child-handback`,** in `skills/child-handback/`: the parent checks what each role hands back (an engineer's pushed diff with tests, a reviewer's verdict at a SHA, a verifier's evidence per check, a researcher's report with sources, an architect's plan or draft-decision PR, a manager's integration state), and keeps every child open until the director says it may be archived.

**Reviews on GitHub:** every PR is opened from Alex's account, and GitHub won't take an author's own approval, so the repos' branch rules ask for 0 approvals. The gate is the reviewers' entries instead: each reviewer posts one comment review at the commit it reviewed, starting `Approved at <full SHA>` or `Changes requested at <full SHA>:`, and the director merges only when both named reviewers' latest entries approve the current head (`gh pr view N --json reviews,headRefOid`). Later, with a separate review account, a protected helper (the `gh` extension planned in [h3ckman/forge#184](https://github.com/h3ckman/forge/issues/184)) would post a real `--approve`, and Alex would raise the rule to 1 approval.

**What a session can't change:** `scripts/check.sh`, `scripts/check.repo.sh` and `.githooks/` are read-only in the sandbox in every checkout and worktree (`~/Development/**/…` in `denyWrite`), and editing them asks Alex, so a session can't loosen the checks it's held to. A main checkout's `tools/github/` can't be edited (`~/Development/*/…` in `deny` and `denyWrite`); a worktree's lands only by a reviewed PR. The hooks in `~/.claude/hooks/` can't be edited at all, and neither can a main checkout's `.claude/hooks/`, `.mcp.json` or `tools/claude/hooks/` (`~/Development/*/…` in the fragment's `deny` and `denyWrite`). The last one matters in forge, whose `.claude/hooks/` links into `tools/claude/hooks/`. A worktree's can, so a session can bring its copies in step there; Claude Code still guards its own folder's `.claude/hooks/` and `.claude/skills/`. The fragment runs `git fetch`, `pull`, `push`, `ls-remote`, `worktree` and `remote`, and `git -C <path> fetch`, `ls-remote` and `worktree`, outside the sandbox (`excludedCommands`), where `guard-bash` still checks them; other git commands stay inside it. `guard-bash` refuses `git config` writes and `git -c` outside a short list of keys, and `GIT_*` variables, with or without the sandbox. The fragment's deny rules refuse scripts run from temp folders, a shell plus a path, a bare `git push`, pushes to `claude/` and, until GitHub's settings are on, to `main`, a mirror push, and `git clone -c`/`--template` ("Where each guard lives"). The fragment asks before force pushes (`-f`, `--force`, `+refspec`), remote branch deletes (`--delete`; GitHub's ruleset keeps `main` from being deleted however it's spelled), `git remote remove` and `set-url`, `git clean`, `avrdude`, `xcrun altool` and `xcrun notarytool`, and edits to the check's files. A forced `git worktree remove` doesn't ask either: `guard-bash` refuses one that would lose commits no remote has, unless each is in a merged PR. Local branch deletes, `reset --hard`, amends and a plain `git worktree remove` don't ask, since a session cleans up its own branch and worktree once its PR has merged (`worktrees-branches-prs.md`, "A session cleans up after itself"). The ask on `set-url` can't stop a push to a raw URL, which needs no remote; it stays so a remote isn't quietly repointed. `install.sh` takes the retired asks out of `settings.json`. Repo changes to `tools/claude/` do nothing until Alex installs them, and the install's diff is his review.

**What only Alex approves:** the `skip-snapshots` label. On a forge-ios pull request it makes CI run the `Unit` plan instead of the full snapshot matrix (from Baseline: checks, forge-ios#235). A session adds it only with his OK, asked through the director; no setting stops it.

## Changing them
1. **Edit the source** in `tools/claude/`: never `~/.claude` or a repo's `scripts/check.sh`.
2. **Test:** `./tools/claude/test.sh` runs every hook, the install and the check's modes against throwaway repos. Add a case for what you changed. For the check, also run `scripts/check.sh --all` in the repos it affects.
3. **Open a PR** in forge, like any other.
4. **After it merges, Alex installs:**
   ```bash
   cd ~/Development/forge && git pull && ./tools/claude/install.sh
   ```
   It shows a diff of every file that changes and asks; backs up what it replaces to `~/.claude/backups/<time>/`; copies the hooks, rules, agents and skills; merges the settings fragment, keeping every entry of his own (arrays become a union, and the fragment owns only the hook events it defines); restores the backup if the result doesn't parse; and turns on `core.hooksPath` in every Forge repo beside forge. Then `/hooks` in Claude Code lists the four hooks.
5. **Copy it out** when `check.sh`, a rule, an agent, a hook or a kit skill changed: `./tools/claude/sync-check.sh` writes every repo's `scripts/check.sh` and `.claude/` copies (`--to <folder>` for one checkout or worktree; `--no-check-script` for a repo without the repo check), from a terminal, since the sandbox can't write them. Commit each repo's copies in that repo.

**Drift:** `./tools/claude/install.sh --check` changes nothing. It names any installed file that differs, any fragment entry missing from the settings, any retired entry still in them (`retired`, one per line), any repo without `core.hooksPath`, and any repo whose `scripts/check.sh` differs from the source, and exits 1. The director runs it at kickoff, and `session-start` warns about the same drift in every session. `./tools/claude/sync-check.sh --check` does the same for the repos' `.claude/` copies.

## Personal and machine-specific parts
forge is public, so the settings fragment holds only the hook-related entries; Alex's full `settings.json` (certificates, cloud config, temp folders) stays on his Mac. Some of what's here is specific to his setup:
- **The rules** speak of Alex, the director, managers and their children, and the Claude desktop app's tools (Terminal tabs, side sessions, the Simulator). Session briefs stay in `~/.claude/briefs/`, never in a repo.
- **The paths** assume the repos sit side by side in `~/Development`, with forge among them.
- **The thresholds:** 20 GB free for builds and 25 GB for the warning fit his disk.
