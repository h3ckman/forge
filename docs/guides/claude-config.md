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
| Claude Code hooks | `tools/claude/hooks/`, copied into each repo's `.claude/hooks/` | Claude only | tool events | Command hygiene, workflow lint, the repo check before finishing, setup at session start |
| Settings | `tools/claude/settings-fragment.json`, merged into `~/.claude/settings.json`; `settings-hooks.json`, the hooks' registration, in each repo's `.claude/settings.json` | Claude on this Mac | always | What can run at all: the sandbox, permissions, the hooks' registration |
| Rules | `tools/claude/rules/`, copied into each repo's `.claude/rules/` | Claude | every session | Anything that needs judgment |
| Agents and skills | `tools/claude/agents/` and `skills/`, copied into each repo's `.claude/` | Claude | when a session calls them | The read-only role agents, and the steps a parent repeats: starting a child, checking its hand-back |

Until the switch-over ("The switch-over" below), `install.sh` also installs the hooks, rules, agents and skills in `~/.claude`, and the settings fragment registers the hooks there.

**Copies in each repo.** Every Forge repo carries the shared rules, the role agents, the hook scripts and the kit's skills (`start-child`, `child-handback`, `track-work`) in its own `.claude/`, so a fresh clone has them. `./tools/claude/sync-check.sh` writes them from forge's `tools/claude/`, and `--check` lists each copy as same, differs or missing (a hook copied without its executable bit differs). For a repo that doesn't use the repo check yet, `--no-check-script` copies or checks only the `.claude/` files and leaves `scripts/check.sh` alone, since a `scripts/check.sh` there would start the check in its Stop hook. forge itself has links instead: its `.claude/rules/`, `agents/`, `hooks/` and kit skills point into `tools/claude/`, so there's one source. A repo's own files in those folders, such as forge-ios's `mockups` skill, are left alone.

**Repo-only skills** (such as forge-ios's `mockups`) live in that repo's `.claude/skills/`. Edit them with the Edit and Write tools in a worktree and land them by PR: shell commands can't write there, and `sync-check` leaves them alone.

Until the switch-over, the installed copies in `~/.claude/` still run too, so a session loads the shared rules twice: once from `~/.claude/rules/` and once from the repo. Where a skill exists in both places, the installed one wins ([skills](https://code.claude.com/docs/en/skills), "Resolve skills that share a name"). Desktop worktree sessions read skills, agents, hooks and settings from the main checkout, and `CLAUDE.md` and `.claude/rules/` from the worktree ([worktrees](https://code.claude.com/docs/en/worktrees)).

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
| `agent-guard` | before each tool call of a role agent, from the agent's own frontmatter | Denies `git push` and `gh` to every role, and holds each role to its writes and git commands: an architect writes only plans and decisions, a reviewer writes nothing, a verifier writes only in `$TMPDIR` and changes no history. Found in `$CLAUDE_PROJECT_DIR/.claude/hooks/`, then `~/.claude/hooks/` until the switch-over removes it; with neither, or without `jq`, the call is denied. It runs only in a trusted workspace: Claude Code skips an agent's frontmatter hooks until the folder is trusted ([sub-agents](https://code.claude.com/docs/en/sub-agents), "Hooks in subagent frontmatter"), so in an untrusted folder the role agents run unguarded |
| `session-start` | when a session starts | Sets `core.hooksPath`; fetches origin in the background with git hooks off; warns about a low disk (under 25 GB), a main checkout whose `.claude/` copies differ from forge's `tools/claude/` on `origin/main` (the files `sync-check.sh` copies, and the hooks block once `settings.json` has one), and a missing simulator, Metal toolchain, Rust toolchain, JDK or Android SDK. It only reads the repo, so nothing from a repo runs when a session starts. Claude Code copies `.worktreeinclude`'s gitignored files into each worktree it creates ([worktrees](https://code.claude.com/docs/en/worktrees), "Copy gitignored files into worktrees"); a worktree made with `git worktree add` gets none |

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
| Pushes to `main` | GitHub | `main`'s ruleset takes pull requests only; the stopgap deny rules are on `install.sh`'s `retired` list |
| A mirror push | Deny rules | `Bash(git push *--mirror*)` and its `git -C *` form: it would overwrite or delete every branch on the remote |
| 12. A forced worktree remove that would lose commits | Hook | Compares the worktree's commits with the remotes and merged PRs |
| The tokenizer for quoted text | Dropped | The hook reads commands by their first words instead |

## GitHub settings
What the repos have (applied by Alex, checked by the director, 2026-12-17, [h3ckman/forge#185](https://github.com/h3ckman/forge/issues/185)):
- **`main` takes pull requests only, squash only, no force pushes or deletion,** in forge, forge-ios, forge-android, SlicerKit and ViewportKit, with nobody allowed to bypass: the "Protect main" ruleset ("Main" in forge-ios) has the `deletion`, `non_fast_forward` and `pull_request` rules (squash only, 0 approvals: see "Reviews on GitHub" below). GitHub holds what `guard-bash` checks 4 and 11 held.
- **The required checks** ("Release note", and `App / required` in forge-ios) can be bypassed for pull requests only, so `gh pr merge --admin` still merges a docs-only PR, but nobody pushes past CI to `main`. `guard-bash` keeps `--admin` to docs-only squash merges.
- **Merge commits** stay on in forge-ios for `main` into `feat/ui-overhaul`: the repo allows them, and only `main`'s ruleset forbids them. Another repo turns them on the same way when it gets an umbrella branch.
- **Shared `feat/` branches** (today `feat/ui-overhaul` in forge and forge-ios) refuse force pushes and deletion, with no bypass, through the "Shared branches" ruleset. It names each branch: a pattern over all of `feat/*` would also stop merged branches from being deleted. `guard-bash` check 7 refuses the force-push clusters and `:<branch>` deletes the asks can't see; `-f`, `--force`, `+<ref>` and `--delete` ask Alex.
- **OrcaCore** takes direct pushes to its `core/<tag>` branches, one topic per commit (SK-21), and its default branch is `core/v2.5.3`. Its "Protect core branches" ruleset refuses force pushes and deletion on `core/*`, and nothing more.

**A new repo** gets the same `main` ruleset (Alex runs it):
```bash
gh api -X POST repos/h3ckman/<repo>/rulesets --input - <<'JSON'
{"name": "Protect main", "target": "branch", "enforcement": "active", "bypass_actors": [],
 "conditions": {"ref_name": {"include": ["~DEFAULT_BRANCH"], "exclude": []}},
 "rules": [{"type": "deletion"}, {"type": "non_fast_forward"},
   {"type": "pull_request", "parameters": {"allowed_merge_methods": ["squash"], "required_approving_review_count": 0,
     "dismiss_stale_reviews_on_push": false, "require_code_owner_review": false, "require_last_push_approval": false,
     "required_review_thread_resolution": false}}]}
JSON
```
Its required-checks ruleset gets a bypass for pull requests only (`<id>` from `gh api repos/h3ckman/<repo>/rulesets`):
```bash
gh api repos/h3ckman/<repo>/rulesets/<id> --jq '.bypass_actors = [{"actor_id": 5, "actor_type": "RepositoryRole", "bypass_mode": "pull_request"}] | {name, target, enforcement, bypass_actors, conditions, rules}' | gh api -X PUT repos/h3ckman/<repo>/rulesets/<id> --input -
```
**A new umbrella or integration branch** goes into "Shared branches": `gh api repos/h3ckman/<repo>/rulesets/<id>`, add `refs/heads/<branch>` to `include`, and PUT it back. A repo without that ruleset yet creates it:
```bash
gh api -X POST repos/h3ckman/<repo>/rulesets --input - <<'JSON'
{"name": "Shared branches", "target": "branch", "enforcement": "active", "bypass_actors": [],
 "conditions": {"ref_name": {"include": ["refs/heads/<branch>"], "exclude": []}},
 "rules": [{"type": "deletion"}, {"type": "non_fast_forward"}]}
JSON
```
**Check** with `gh api repos/h3ckman/<repo>/rules/branches/main --jq '[.[].type]'`: `main` lists `deletion`, `non_fast_forward`, `pull_request` and `required_status_checks`; a shared branch, and OrcaCore's `core/v2.5.3`, list `deletion` and `non_fast_forward`. A workflow that pushes to `main` itself would need a bypass entry of its own; none does today.

## The roles kit
Every session has a role (`rules/coordinating-sessions.md`, "Roles"). The kit makes the roles easy to follow:
- **Role agents,** in `agents/`: `architect`, `engineer` and `reviewer` (Opus), `researcher` and `verifier` (Sonnet), as Claude Code subagents a session hands a bounded piece to. The researcher has no `Bash` and no edit tools. The other four each run in a worktree of their own (`isolation: worktree`), and their frontmatter `hooks` call `agent-guard.sh <role>` before every tool call: no role may `git push` or run `gh`, and each is held to its own writes and git commands (the hook's header lists them). The parent pushes and opens PRs. Tool lists and the guard enforce most of a role, not all of it; the role is the rule.
- **`start-child`,** in `skills/start-child/`: the director or a manager starts a child session in a role with it. It checks the family's limits, titles the session `<Role> · <keyword>`, fills the role's template in `templates/` (an architect's is [`templates/architect.md`](../../tools/claude/skills/start-child/templates/architect.md)) from facts checked that day, saves the brief to `~/.claude/briefs/<family>/` with the Write tool, sets the role's model and effort, and starts it with `wake_when_done`, or proposes a card on a turn Alex didn't begin. `--dry-run` writes a sample brief to `$TMPDIR` and starts nothing. There's no director template: Alex directs the director.
- **`child-handback`,** in `skills/child-handback/`: the parent checks what each role hands back (an engineer's pushed diff with tests, a reviewer's verdict at a SHA, a verifier's evidence per check, a researcher's report with sources, an architect's plan or draft-decision PR, a manager's integration state), and keeps every child open until the director says it may be archived.

**Reviews on GitHub:** every PR is opened from Alex's account, and GitHub won't take an author's own approval, so the repos' branch rules ask for 0 approvals. The gate is the reviewers' entries instead: each reviewer posts one comment review at the commit it reviewed, starting `Approved at <full SHA>` or `Changes requested at <full SHA>:`, and the director merges only when both named reviewers' latest entries approve the current head (`gh pr view N --json reviews,headRefOid`). Later, with a separate review account, a protected helper (the `gh` extension planned in [h3ckman/forge#184](https://github.com/h3ckman/forge/issues/184)) would post a real `--approve`, and Alex would raise the rule to 1 approval.

**What a session can't change:** `scripts/check.sh`, `scripts/check.repo.sh` and `.githooks/` are read-only in the sandbox in every checkout and worktree (`~/Development/**/…` in `denyWrite`), and editing them asks Alex, so a session can't loosen the checks it's held to. A main checkout's `tools/github/` can't be edited (`~/Development/*/…` in `deny` and `denyWrite`); a worktree's lands only by a reviewed PR. The hooks in `~/.claude/hooks/` can't be edited at all, and neither can a main checkout's `.claude/hooks/`, `.claude/settings.json`, `.claude/settings.local.json` (which can add hooks or set `disableAllHooks`), `.mcp.json` or `tools/claude/hooks/` (`~/Development/*/…` in the fragment's `deny` and `denyWrite`). `tools/claude/hooks/` matters in forge, whose `.claude/hooks/` links into it, and `settings.json` once it registers the hooks. A worktree's can, so a session can bring its copies in step there; Claude Code still guards its own folder's `.claude/hooks/` and `.claude/skills/`. The fragment runs `git fetch`, `pull`, `push`, `ls-remote`, `worktree` and `remote`, and `git -C <path> fetch`, `ls-remote` and `worktree`, outside the sandbox (`excludedCommands`), where `guard-bash` still checks them; other git commands stay inside it. `guard-bash` refuses `git config` writes and `git -c` outside a short list of keys, and `GIT_*` variables, with or without the sandbox. The fragment's deny rules refuse scripts run from temp folders, a shell plus a path, a bare `git push`, pushes to `claude/`, a mirror push, and `git clone -c`/`--template` ("Where each guard lives"). The fragment asks before force pushes (`-f`, `--force`, `+refspec`), remote branch deletes (`--delete`; GitHub's ruleset keeps `main` from being deleted however it's spelled), `git remote remove` and `set-url`, `git clean`, `avrdude`, `xcrun altool` and `xcrun notarytool`, and edits to the check's files. A forced `git worktree remove` doesn't ask either: `guard-bash` refuses one that would lose commits no remote has, unless each is in a merged PR. Local branch deletes, `reset --hard`, amends and a plain `git worktree remove` don't ask, since a session cleans up its own branch and worktree once its PR has merged (`worktrees-branches-prs.md`, "A session cleans up after itself"). The ask on `set-url` can't stop a push to a raw URL, which needs no remote; it stays so a remote isn't quietly repointed. `install.sh` takes the retired asks out of `settings.json`. Repo changes to `tools/claude/` do nothing until Alex installs them, and the install's diff is his review.

**What only Alex approves:** the `skip-snapshots` label. On a forge-ios pull request it makes CI run the `Unit` plan instead of the full snapshot matrix (from Baseline: checks, forge-ios#235). A session adds it only with his OK, asked through the director; no setting stops it.

## Changing them
1. **Edit the source** in `tools/claude/`: never `~/.claude` or a repo's `scripts/check.sh`.
2. **Test:** `./tools/claude/test.sh` runs every hook, the install and the check's modes against throwaway repos. Add a case for what you changed. For the check, also run `scripts/check.sh --all` in the repos it affects.
3. **Open a PR** in forge, like any other.
4. **After it merges, Alex installs:**
   ```bash
   cd ~/Development/forge && git pull && ./tools/claude/install.sh
   ```
   It shows a diff of every file that changes and asks; backs up what it replaces to `~/.claude/backups/<time>/`; until the switch-over, copies the hooks, rules, agents and skills; merges the settings fragment, keeping every entry of his own (arrays become a union, and the fragment owns only the hook events it defines); restores the backup if the result doesn't parse; and turns on `core.hooksPath` in every Forge repo beside forge. Then `/hooks` in Claude Code lists the four hooks.
5. **Copy it out** when `check.sh`, a rule, an agent, a hook, a kit skill or `settings-hooks.json` changed: `./tools/claude/sync-check.sh` writes every repo's `scripts/check.sh` and `.claude/` copies, and the hooks block of each `.claude/settings.json` that has one (`--to <folder>` for one checkout or worktree; `--no-check-script` for a repo without the repo check; `--hooks` to add a missing block), from a terminal, since the sandbox can't write them. Commit each repo's copies in that repo.

**Drift:** `./tools/claude/install.sh --check` changes nothing. It names any installed file that differs, any fragment entry missing from the settings, any retired entry still in them (`retired`, one per line), any repo without `core.hooksPath`, and any repo whose `scripts/check.sh` differs from the source, and exits 1. The director runs it at kickoff. `./tools/claude/sync-check.sh --check` does the same for the repos' `.claude/` copies, and `session-start` warns in every session whose main checkout's copies differ from forge's `origin/main`.

## The switch-over
Step 6 of the repo-first config ([h3ckman/forge-ios#297](https://github.com/h3ckman/forge-ios/issues/297)): each session loads the kit once, from the repo, instead of from both the repo and `~/.claude`. Alex runs it once, from a terminal, after [h3ckman/forge#185](https://github.com/h3ckman/forge/issues/185) merges.

**What it changes:**
- **Six repos register the hooks:** forge, forge-ios, forge-android, SlicerKit, ViewportKit and forge-business each get the `hooks` block of [`settings-hooks.json`](../../tools/claude/settings-hooks.json) in their `.claude/settings.json`. The block owns the hook events it defines; the repo's other events and the rest of the file stay. It is the fragment's four hooks, each run from `"$CLAUDE_PROJECT_DIR/.claude/hooks/…"`, and `guard-bash`'s entry denies the command when the copy is missing or not executable, where a bare path would let it through; `test.sh` fails if the block and the fragment differ otherwise. Desktop worktree sessions read hooks from the main checkout, where `$CLAUDE_PROJECT_DIR` points ([worktrees](https://code.claude.com/docs/en/worktrees), "What worktrees share with the main checkout"), so the hooks run from the main checkout's copies, which no session can edit.
- **forge** gets a `.claude/settings.json` of its own, holding only the block. Its `.claude/hooks/`, `rules/`, `agents/` and kit skills stay links into `tools/claude/`: the hooks run the source, and the rules load as project rules because the links point inside the repo ([memory](https://code.claude.com/docs/en/memory), "Share rules across projects with symlinks").
- **Every other folder** (OrcaCore, which has no copies, and every repo outside the Forge family on this Mac, such as ui-kit-toolkit, research-skills and 3d-printing-modeling-research) loses the kit's hooks and rules, `guard-bash` included, unless Alex chooses otherwise ("Alex's decision" below). The fragment's permissions and sandbox still hold there.
- **`~/.claude` loses the kit:** `install.sh --switch-over` removes the five hooks in `~/.claude/hooks/`, the four shared rules in `~/.claude/rules/`, the five role agents, the three kit skills, and the fragment's four hooks from `settings.json`. It backs them up first, to `~/.claude/backups/<time>-switch-over/`, and leaves every personal rule, skill, hook and setting. It refuses while a repo beside forge lacks the block; `--dry-run` shows what it would do.
- **Afterwards:** forge's `.claude/settings.json` runs hooks from its `.claude/hooks/`, so `install.sh` merges only the fragment's permissions and sandbox. `install.sh --check` names any kit file or hook left in `~/.claude`, and any repo whose settings lack the block. `sync-check.sh` keeps each block in step with the other copies, and `session-start` warns when a main checkout's block differs.

**Steps, in order:**
1. Install this version, so `~/.claude/settings.json` has the current fragment (the stopgap rules on `main` retired, main checkouts' `.claude/settings.json` protected):
   ```bash
   cd ~/Development/forge && git pull --ff-only && ./tools/claude/install.sh
   ```
2. Land the block, with the kit's other copies, by one PR in each of the six repos. The director starts a session per repo, and Alex runs this in each one's worktree, from a terminal (the sandbox can't write `.claude/hooks/` or `skills/`):
   ```bash
   ~/Development/forge/tools/claude/sync-check.sh --hooks --to <the session's worktree>
   ```
   For reference only, since `sync-check --hooks` already writes them: for the settings, it runs this merge, which keeps the rest of the file (forge-ios, forge-android, SlicerKit, ViewportKit and forge-business each have one already):
   ```bash
   jq --slurpfile b ~/Development/forge/tools/claude/settings-hooks.json '.hooks = ((.hooks // {}) + $b[0].hooks)' <worktree>/.claude/settings.json > <worktree>/.claude/settings.json.new && mv <worktree>/.claude/settings.json.new <worktree>/.claude/settings.json
   ```
   forge has none, so it gets a new file, the block itself:
   ```bash
   cp ~/Development/forge/tools/claude/settings-hooks.json <forge worktree>/.claude/settings.json
   ```
   The session reviews `git diff`, commits `.claude/` (and `scripts/check.sh` if it changed) with `Refs h3ckman/forge#185`, and opens its PR with a release note. From the first merge, sessions in that repo run each hook twice (once from `~/.claude`, once from the repo), so steps 2 to 4 run close together: merge the six PRs in one sitting, then pull and switch over at once.
3. Pull each main checkout, then check that every `.claude/settings.json hooks` line says `same`:
   ```bash
   for r in forge forge-ios forge-android SlicerKit ViewportKit forge-business; do git -C ~/Development/$r pull --ff-only; done
   ```
   ```bash
   ~/Development/forge/tools/claude/sync-check.sh --check
   ```
4. Once Alex has made the decision below, see what the switch-over removes, then run it:
   ```bash
   ~/Development/forge/tools/claude/install.sh --switch-over --dry-run
   ```
   ```bash
   ~/Development/forge/tools/claude/install.sh --switch-over
   ```
5. Check: in a new session, `/hooks` lists each of the four hooks once, from project settings; `get_usage`'s "Memory files" falls by the four rules; `~/Development/forge/tools/claude/install.sh --check` says everything matches.
6. Update what still speaks of the `~/.claude` copies: forge's `CLAUDE.md` and `AGENTS.md`, D-64, and the instruction files listed on h3ckman/forge#185.

**Alex's decision, before step 4:** today `guard-bash` and the rules run in every folder on this Mac, because they're installed in `~/.claude`. After the switch-over they run only in the six repos. Two ways:
- **Keep a user-level `guard-bash`** that steps aside where the repo's own `.claude/settings.json` registers it, so it runs once everywhere. This needs a small follow-up PR: the step-aside check in `guard-bash`, a user-level entry in the fragment, and `--switch-over` leaving that one hook in place. *Recommended:* its checks (builds on a full disk, `GIT_*` variables, `git config` writes, forced worktree removes that lose commits) protect any repo, and the rules, agents and skills, which speak of Forge, still leave `~/.claude`.
- **Accept the loss:** outside the six repos, sessions keep only the fragment's permissions and sandbox, and this PR's `--switch-over` runs as written.

`--switch-over` doesn't run until Alex picks, so both stay possible.

**To undo it,** copy the backup back, with the command the switch-over prints. It restores the whole `settings.json` as it was before the switch-over, so any change made to it since is lost; compare the two first if there might be one:
```bash
cp -Rp ~/.claude/backups/<time>-switch-over/. ~/.claude/
```
Each hook then runs twice until the repos' blocks are reverted by PR; once forge's is, `install.sh` installs the copies again.

## Personal and machine-specific parts
forge is public, so the settings fragment holds only the hook-related entries; Alex's full `settings.json` (certificates, cloud config, temp folders) stays on his Mac. Some of what's here is specific to his setup:
- **The rules** speak of Alex, the director, managers and their children, and the Claude desktop app's tools (Terminal tabs, side sessions, the Simulator). Session briefs stay in `~/.claude/briefs/`, never in a repo.
- **The paths** assume the repos sit side by side in `~/Development`, with forge among them.
- **The thresholds:** 20 GB free for builds and 25 GB for the warning fit his disk.
