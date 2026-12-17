# D-65 · One command guard for every folder, registered once above the repos

**Status:** Proposed · **Updated:** 2026-12-17

**Why:**
- The switch-over ([h3ckman/forge#185](https://github.com/h3ckman/forge/issues/185), PR [h3ckman/forge#214](https://github.com/h3ckman/forge/pull/214)) moves Claude Code's hooks into the six Forge repos. Every other folder on this Mac would lose `guard-bash`: OrcaCore, ui-kit-toolkit, the research repos, anything new.
- Almost all of `guard-bash` is generic: six of its seven checks guard against losing work or letting git run a program, in any repo. Only the `--admin` check is Forge's own.
- The research ([`research/command-guards.md`](../research/command-guards.md)) found three facts that shape the design:
  - Claude Code hooks fail open by default when the script is missing, crashes or times out. Since v2.1.295, `"onFailure": "block"` makes them fail closed; this Mac runs 2.1.351.
  - A project's settings can turn off user-level hooks (`disableAllHooks`). Only a hook registered in managed settings survives that. With no managed settings, a mod can also approve what a hook refused.
  - No open-source guard fits as it stands. dcg's license rider grants no rights to Anthropic and its affiliates, and secguard carries the Commons Clause. The best permissive candidate, cc-safety-net (MIT), fails open by default, needs Node, and refuses commands Forge sessions run on purpose.

**Decision (proposed):**
- **One guard, one copy.** `guard-bash` stays a single script, `tools/claude/hooks/guard-bash.sh`, installed in `~/.claude/hooks/` by `install.sh`. It has two sections:
  - **generic checks**, in every folder: builds with under 20 GB free; `GIT_*` variables, `git -c` and `--config-env`, and `git config` writes outside the key list; a forced `git worktree remove` that would lose commits; force-push clusters and `:<branch>` or `-d` deletes;
  - **Forge checks**, only where `origin` is an `h3ckman` repo: `gh pr merge --admin` only for a docs-only squash merge.
- **Registered once, in managed settings.** `/Library/Application Support/ClaudeCode/managed-settings.json` holds one entry: the guard on `PreToolUse` for `Bash`, with `"onFailure": "block"`. No project or session can turn it off, and a machine with managed settings no longer lets a mod approve what a hook refused (whether a file that holds only this entry counts is checked in the build). Alex writes the file once with `sudo`, through `install.sh`. If he'd rather not use `sudo`, the same entry goes in `~/.claude/settings.json`: it still fails closed, but a project could turn it off.
- **The repos don't register it.** The switch-over's repo block keeps `session-start`, `lint-workflows` and `check-before-stop`. It drops `guard-bash`, and the repos drop their copies of it.
- **It fails closed:** a missing script, a crash, a timeout, bad input or a missing `jq` all block the command.
- **It's fast:** under 50 ms on the common path, measured by `test.sh`. Today it averages about 21 ms on this Mac. Only the `--admin` and forced-worktree checks call GitHub.
- **It reads commands as [h3ckman/forge#206](https://github.com/h3ckman/forge/pull/206) left it,** by each simple command's leading words, so text in quotes or heredocs never trips it.
- **Each check stays in its D-64 layer:** GitHub rulesets hold `main` and the shared branches; the settings' deny and ask rules, already per user, hold what a prefix can match; the hook holds what needs logic or state.

**Alternatives:**
- **Adopt an open-source guard** (cc-safety-net): Forge's checks would still need a second guard. It also brings a Node runtime from npm, fails open by default, and refuses `git branch -D` and `reset --hard`, which sessions use to clean up.
- **A user-level `guard-bash` that steps aside where a repo registers its own** (option A): two registrations and copies that can drift, for the same checks.
- **User settings only:** this works, but a project's `disableAllHooks` or a mod can switch it off. It's the fallback above.
- **A plugin from a forge marketplace:** it adds a marketplace, a cache and an update step, and a project can disable it. It gains nothing for one user.
- **Accept the loss** (option B): other folders keep the deny and ask rules, the sandbox and auto mode's classifier. They lose the hook's six generic checks.

**Consequences:**
- Fresh clones elsewhere and cloud sessions run without the guard. There, GitHub's rulesets and the cloud's push proxy hold what matters. Revisit this when D-64's trigger fires (other people or cloud sessions working in the repos).
- If the installed script goes missing, every Bash command is refused, in every folder, until `install.sh` puts it back. `install.sh --check` and `session-start` report it.
- Changing the registration needs `sudo` once; changing the script doesn't.
- Two choices are Alex's, in the PR: managed or user registration, and whether to add a generic check that refuses `reset --hard`, `checkout --`, `restore` or `stash drop`/`clear` when they would discard uncommitted changes. That check is the most common incident in the research, but it hasn't gone wrong here yet (D-64's rule).
- The build plan, with the gap table and the options compared: [`plans/command-guards.md`](../plans/command-guards.md).

Raised in [h3ckman/forge#217](https://github.com/h3ckman/forge/issues/217).
