# D-65 · One command guard for every folder, installed once above the repos

**Status:** Decided (Alex, 2026-12-17) · **Updated:** 2026-12-19

**Why:**
- The switch-over ([h3ckman/forge#185](https://github.com/h3ckman/forge/issues/185), PR [h3ckman/forge#214](https://github.com/h3ckman/forge/pull/214)) moves Claude Code's hooks into the six Forge repos. Every other folder on this Mac would lose `guard-bash`: OrcaCore, ui-kit-toolkit, the research repos, anything new.
- Most of `guard-bash` is generic. Of the seven checks it has today, six guard against losing work or letting git run a program, in any repo; only the `--admin` check is Forge's own.
- The research ([`research/command-guards.md`](../research/command-guards.md)) found three facts that shape the design:
  - Claude Code hooks fail open by default when the script is missing, crashes or times out. Since v2.1.295, `"onFailure": "block"` makes them fail closed; this Mac runs 2.1.351.
  - A project's settings can turn off user-level hooks (`disableAllHooks`). Only a hook registered in managed settings survives that. With no managed settings, a mod can also approve what a hook refused.
  - No open-source guard fits as it stands. dcg's license rider grants no rights to Anthropic and its affiliates, and secguard carries the Commons Clause. The best permissive candidate, cc-safety-net (MIT), fails open by default, needs Node, and refuses commands Forge sessions run on purpose.

**Decision:**
- **One guard, one copy.** `guard-bash` stays a single script, `tools/claude/hooks/guard-bash.sh`. It has two sections:
  - **generic checks**, in every folder:
    - builds with under 20 GB free;
    - `GIT_*` variables, `git -c` and `--config-env`, and `git config` writes outside the key list;
    - a forced `git worktree remove` that would lose commits;
    - force-push clusters, and `:<branch>` or `-d` deletes;
    - **uncommitted work** (Alex, 2026-12-17). These are refused when they would discard changes that no commit holds; on a clean tree they pass:
      - `git reset --hard` with changes in the tree;
      - `git checkout -- <path>` or `git restore <path>` with changes in those paths (`restore --staged` alone passes);
      - `git stash drop` or `clear` of an entry whose changes aren't already in the working tree;
    - the crossing check (D-66, [h3ckman/forge#221](https://github.com/h3ckman/forge/pull/221)): a `git switch`, `checkout`, `merge`, `rebase` or `reset`, run without `dangerouslyDisableSandbox`, is refused when its target changes `.claude/agents`, `hooks` or `skills`, or `.claude/settings*.json`, with the fix "re-run it with the sandbox off". Claude Code protects those paths in every repo;
    - **a sandboxed worktree remove** (Alex, 2026-12-19, [h3ckman/forge#269](https://github.com/h3ckman/forge/issues/269)): `git worktree remove`, run without `dangerouslyDisableSandbox`, is refused with the fix "re-run it with the sandbox off". Inside the sandbox it deletes most of the worktree, then stops on the protected files; sessions finish their worktrees with `tools/claude/finish-worktree.sh`, sandbox off;
  - **Forge checks**:
    - `gh pr merge --admin` only for a docs-only squash merge, keyed on the repo the PR belongs to (`--repo`/`-R`, `GH_REPO` or a PR URL, else the folder's `origin`), so a merge run from another folder is still checked;
    - the crossing check's Forge paths, `scripts/check.sh` and `scripts/docs-check/`, keyed on the folder's `origin` being an `h3ckman` repo.
- **Registered once, in user settings by default.** Plain `install.sh` puts the script in `~/.claude/hooks/` and its entry in `~/.claude/settings.json`: `PreToolUse` on `Bash`, with `"onFailure": "block"`. A project could turn it off, and a command run outside the sandbox could replace the script, so `install.sh --check` and `session-start` compare the script's hash with the installed release.
- **Managed registration is a flag, `install.sh --managed`.** Alex decides later whether to run it, and where to install it. Run as built, it writes `/Library/Application Support/ClaudeCode/managed-settings.json` (0644) and a copy of the script in `/Library/Application Support/ClaudeCode/hooks/` (0755), both root:wheel, with `sudo`. Alex's user can read and run them, but nothing he runs can change them, so no project, session or command can turn the guard off or replace it. A machine with managed settings also stops a mod from approving what a hook refused (the build checks that a file holding only this entry counts). `--managed` removes the user-level entry, so the guard runs once.
- **The repos don't register it.** The switch-over's repo block keeps `session-start`, `lint-workflows` and `check-before-stop`. It drops `guard-bash`, and the repos drop their copies of it.
- **It fails closed:** a missing script, a crash, a timeout, bad input or a missing `jq` all block the command.
- **It's fast:** under 50 ms on the common path, measured by `test.sh`. Today it averages about 21 ms on this Mac. Only the `--admin` and forced-worktree checks call GitHub, and only the git checks above read `git status`.
- **It reads commands as [h3ckman/forge#206](https://github.com/h3ckman/forge/pull/206) left it,** by each simple command's leading words, so text in quotes or heredocs never trips it.
- **Each check stays in its D-64 layer:** GitHub rulesets hold `main` and the shared branches; the settings' deny and ask rules, already per user, hold what a prefix can match; the hook holds what needs logic or state.
- **Who builds it:** Manager · Kit build, together with D-66's kit releases ([`plans/command-guards.md`](../plans/command-guards.md)).

**Alternatives:**
- **Adopt an open-source guard** (cc-safety-net): Forge's checks would still need a second guard. It also brings a Node runtime from npm, fails open by default, and refuses `git branch -D` and `reset --hard`, which sessions use to clean up.
- **A user-level `guard-bash` that steps aside where a repo registers its own:** two registrations and copies that can drift, for the same checks.
- **Managed registration as the default:** the strongest protection, but `sudo` for every release that changes the guard. It's the `--managed` flag instead.
- **A plugin from a forge marketplace:** it adds a marketplace, a cache and an update step, and a project can disable it. It gains nothing for one user.
- **Accept the loss:** other folders keep the deny and ask rules, the sandbox and auto mode's classifier. They lose the hook's generic checks.

**Consequences:**
- Fresh clones elsewhere and cloud sessions run without the guard. There, GitHub's rulesets and the cloud's push proxy hold what matters. Revisit this when D-64's trigger fires (other people or cloud sessions working in the repos).
- If the installed script goes missing, every Bash command is refused, in every folder, until `install.sh` puts it back. `install.sh --check` and `session-start` report it.
- With `--managed`, a kit release that changes the guard needs `sudo` to install it (D-66); a release that doesn't change it needs none.
- A managed file makes Claude Code ignore the settings an embedding host such as Claude Desktop passes, unless it sets `parentSettingsBehavior: "merge"`. The build checks what the app passes, and `--managed` sets it if needed ([`plans/command-guards.md`](../plans/command-guards.md), step 2).
- **To undo `--managed`:** `install.sh --managed --undo` restores the backup it made, or, with no earlier file, removes the file and the root-owned script with `sudo`. Plain `install.sh` then registers the guard at user level again.
- The build plan, with the gap table and the options compared: [`plans/command-guards.md`](../plans/command-guards.md).

Raised in [h3ckman/forge#217](https://github.com/h3ckman/forge/issues/217).
