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
| `guard-bash` | before each shell command | Denies: scripts run from caches or temp folders, or through `bash` by an absolute or `~/` path; builds with under 20 GB free; in h3ckman repos, a worktree push without `HEAD:refs/heads/<branch>`, a branch without a Conventional Commits type, and three merge forms. `gh pr merge --rebase` is always refused. `--merge` is allowed only as the exception for `main` into an umbrella or integration branch: the PR number right after `gh pr merge`, an explicit `--repo <owner/repo>`, a hex `--match-head-commit`, no squash flag beside it, and a base other than `main`, read from GitHub. `--admin` needs the PR number first too, and only for a PR that changes nothing but `.md` files and `docs/`; and anywhere, git's environment set for a command (as a prefix, after `env`, `eval` or a shell's `-c`, or after `&&`): a `GIT_CONFIG_*` variable on any command line, any `GIT_*` variable set with `export` or `declare`, `typeset` or `local -x`, and any other `GIT_*` variable (`GIT_SSH_COMMAND`, `GIT_EXTERNAL_DIFF`, `GIT_PAGER`, `GIT_EDITOR`, `GIT_ASKPASS`…) on one that runs git; and `-c` or `--config-env` among git's options before the subcommand (`git --no-pager -c …`). The `-c`, `git config`, clone and force-push checks find `git` wherever it runs: at a command's start, and after `if`, `then`, `!`, `time`, `nice`, `nohup`, `timeout`, `xargs`, `find -exec` and the like. All of these set keys or programs git runs, past the `git config` check below. And anywhere, a `git config` write, in any scope (`--global`, `--system`, `--file`, `--worktree`, `--local` or none, the old and the `set`/`unset` forms), to any key but `user.name`, `user.email`, `pull.rebase`, `pull.ff`, `push.default`, `push.autoSetupRemote`, `init.defaultBranch`, `branch.<name>.remote`, `branch.<name>.merge`, `core.autocrlf` and `fetch.prune`: many keys make git run a program, and no list of those is complete, so Alex sets any other key. `--unset`, `--unset-all` and `config unset` are writes; `--rename-section` and `--remove-section` are always refused. Reads (`--get`, `--list`, a key alone, except after `xargs`) pass. It fails closed: `git config --edit`, an option it doesn't know (or an abbreviation) and a key it can't parse are refused. And anywhere, `git clone -c`/`--config` and `git clone` or `git init --template`, which set keys or install hooks the command runs; and pushes the asks can't see: a force push written as a short-option cluster with `f` (`-uf`, `-fu`), to be written as `--force` or `-f` so Alex can approve it, and a remote branch delete written as `:<branch>`, to be written with `--delete`, which asks. The clone check takes git's abbreviations (`--conf`, `--templ=`) and clusters (`-qc`) too. These checks read the command with every quote and backslash deleted, so nothing quoted hides, and the body of `bash -c` or `eval` is checked too. **Accepted false positive:** a quoted mention is refused as well, such as a commit message containing `; GIT_PAGER=`. Reword it, or write the message to a file and commit with `git commit -F <file>`, not a heredoc in the command. For check 7, a name that isn't at a command's start, such as a grep pattern, passes; the `-c`, `git config`, clone and push checks refuse a quoted mention wherever it stands (`grep -n "git config core.pager"` is refused) |
| `lint-workflows` | after an Edit or Write | actionlint on an edited GitHub workflow, its errors sent back to Claude |
| `check-before-stop` | before a session finishes | `scripts/check.sh`, when something other than docs changed and that tree hasn't passed; sends the session back up to three times |
| `agent-guard` | before each tool call of a role agent, from the agent's own frontmatter | Denies `git push` and `gh` to every role, and holds each role to its writes and git commands: an architect writes only plans and decisions, a reviewer writes nothing, a verifier writes only in `$TMPDIR` and changes no history. Found in `$CLAUDE_PROJECT_DIR/.claude/hooks/`, then `~/.claude/hooks/`; with neither, or without `jq`, the call is denied. It runs only in a trusted workspace: Claude Code skips an agent's frontmatter hooks until the folder is trusted ([sub-agents](https://code.claude.com/docs/en/sub-agents), "Hooks in subagent frontmatter"), so in an untrusted folder the role agents run unguarded |
| `session-start` | when a session starts | Sets `core.hooksPath`; fetches origin in the background with git hooks off; copies `.worktreeinclude`'s gitignored files into a new worktree; warns about a low disk (under 25 GB), drift between `~/.claude` and forge's `origin/main`, and a missing simulator, Metal toolchain, Rust toolchain, JDK or Android SDK. It only reads the repo, so nothing from a repo runs when a session starts |

**Answering a denial:** the reason is the rule, with the fix. Follow it. Never reword a command to get past a hook (`git -C`, `sh -c`, a variable, a split command, another tool). If a hook is wrong, stop, tell Alex the command and the reason, and propose the fix in a `tools/claude/` PR.

## The roles kit
Every session has a role (`rules/coordinating-sessions.md`, "Roles"). The kit makes the roles easy to follow:
- **Role agents,** in `agents/`: `architect`, `engineer` and `reviewer` (Opus), `researcher` and `verifier` (Sonnet), as Claude Code subagents a session hands a bounded piece to. The researcher has no `Bash` and no edit tools. The other four each run in a worktree of their own (`isolation: worktree`), and their frontmatter `hooks` call `agent-guard.sh <role>` before every tool call: no role may `git push` or run `gh`, and each is held to its own writes and git commands (the hook's header lists them). The parent pushes and opens PRs. Tool lists and the guard enforce most of a role, not all of it; the role is the rule.
- **`start-child`,** in `skills/start-child/`: the director or a manager starts a child session in a role with it. It checks the family's limits, titles the session `<Role> · <keyword>`, fills the role's template in `templates/` (an architect's is [`templates/architect.md`](../../tools/claude/skills/start-child/templates/architect.md)) from facts checked that day, saves the brief to `~/.claude/briefs/<family>/` with the Write tool, sets the role's model and effort, and starts it with `wake_when_done`, or proposes a card on a turn Alex didn't begin. `--dry-run` writes a sample brief to `$TMPDIR` and starts nothing. There's no director template: Alex directs the director.
- **`child-handback`,** in `skills/child-handback/`: the parent checks what each role hands back (an engineer's pushed diff with tests, a reviewer's verdict at a SHA, a verifier's evidence per check, a researcher's report with sources, an architect's plan or draft-decision PR, a manager's integration state), and keeps every child open until the director says it may be archived.

**Reviews on GitHub:** every PR is opened from Alex's account, and GitHub won't take an author's own approval, so the repos' branch rules ask for 0 approvals. The gate is the reviewers' entries instead: each reviewer posts one comment review at the commit it reviewed, starting `Approved at <full SHA>` or `Changes requested at <full SHA>:`, and the director merges only when both named reviewers' latest entries approve the current head (`gh pr view N --json reviews,headRefOid`). Later, with a separate review account, a protected helper (the `gh` extension planned in [h3ckman/forge#184](https://github.com/h3ckman/forge/issues/184)) would post a real `--approve`, and Alex would raise the rule to 1 approval.

**What a session can't change:** `scripts/check.sh`, `scripts/check.repo.sh` and `.githooks/` are read-only in the sandbox in every checkout and worktree (`~/Development/**/…` in `denyWrite`), and editing them asks Alex, so a session can't loosen the checks it's held to. A main checkout's `tools/github/` can't be edited (`~/Development/*/…` in `deny` and `denyWrite`); a worktree's lands only by a reviewed PR. The hooks in `~/.claude/hooks/` can't be edited at all, and neither can a main checkout's `.claude/hooks/`, `.mcp.json` or `tools/claude/hooks/` (`~/Development/*/…` in the fragment's `deny` and `denyWrite`). The last one matters in forge, whose `.claude/hooks/` links into `tools/claude/hooks/`. A worktree's can, so a session can bring its copies in step there; Claude Code still guards its own folder's `.claude/hooks/` and `.claude/skills/`. The fragment runs `git fetch`, `pull`, `push`, `ls-remote`, `worktree` and `remote` outside the sandbox (`excludedCommands`), where `guard-bash` still checks them; other git commands stay inside it. `guard-bash` refuses `git config` writes outside a short list of keys, `git -c` and `GIT_*` variables, with or without the sandbox. The fragment asks before force pushes (`-f`, `--force`, `+refspec`), remote branch deletes (`--delete`; `guard-bash` refuses the `:branch` spelling, which an ask can't match without asking on every push), `git remote remove` and `set-url`, `git clean`, a forced `git worktree remove`, `avrdude`, `xcrun altool` and `xcrun notarytool`, and edits to the check's files. Local branch deletes, `reset --hard`, amends and a plain `git worktree remove` don't ask, since a session cleans up its own branch and worktree once its PR has merged (`worktrees-branches-prs.md`, "A session cleans up after itself"). The ask on `set-url` can't stop a push to a raw URL, which needs no remote; it stays so a remote isn't quietly repointed. `install.sh` takes the retired asks out of `settings.json`. Repo changes to `tools/claude/` do nothing until Alex installs them, and the install's diff is his review.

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
