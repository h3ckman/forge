# D-64 · Each check lives in the layer that fits it, with forge as the source

**Status:** Decided (Alex, 2026-12-15; [h3ckman/forge#128](https://github.com/h3ckman/forge/issues/128), plan [`plans/done/claude-config.md`](../plans/done/claude-config.md)) · **Updated:** 2026-12-17: "forge is the source" now means forge releases it, as `kit-vX.Y.Z` pinned in every repo ([D-66](D-66-kit-releases-pinned-in-every-repo.md)), and `guard-bash` is registered once, for the user, not by the repos ([D-65](D-65-one-command-guard-for-every-folder.md))

**Why:**
- On 2026-12-15 Alex installed three Claude Code hooks and new settings straight into `~/.claude`, with no history, review or tests. The rules files still described as advice what the hooks now enforced.
- The same mistakes kept costing time: worktree pushes that pushed nothing, scripts run from temp folders that stopped for approval, builds that filled the disk, merge commits titled with the branch name. Each time a session stopped to ask Alex, or CI went red.
- Sessions read the rules in every conversation, so a rule a hook already enforces is context spent for nothing.

**Decision:**
- **Layers,** from the authority down ([`guides/claude-config.md`](../guides/claude-config.md)):
  - **repo settings** configure what GitHub can enforce: squash merges only, the PR title as the subject, merged branches deleted;
  - **CI** is the authority: the only layer that runs for every author, edits on the web and bots, and that nobody can skip;
  - **git hooks** run the repo check's fast mode on every commit;
  - **the repo check,** `scripts/check.sh`, is one base copied from forge into every repo, plus an optional layer per repo; the git hook, the Stop hook and people run it, and later CI's cheap checks;
  - **Claude Code hooks** deny mechanical mistakes before they happen, with a reason that teaches the fix, so a session corrects itself instead of asking Alex;
  - **settings** decide what can run at all: the sandbox, permissions and the hooks' registration;
  - **rules files** hold whatever needs judgment.
- **The rule:** a check moves into a mechanical layer only after it has gone wrong once and a script can decide it without judgment. Then its rules entry shrinks to one line naming the hook or check that enforces it.
- **forge is the source.** The hooks, the rules, the `child-handback` skill, the settings fragment and the base check live in `tools/claude/`, with tests. `~/.claude` is an installed copy: Alex installs with `tools/claude/install.sh`, which shows the diff, backs up, merges the fragment without removing his own entries, and validates. `install.sh --check` and the SessionStart hook report drift.
- **What can loosen a check stays with Alex:** `scripts/check.sh`, `scripts/check.repo.sh` and `.githooks/` are read-only in the sandbox and ask before an edit; the installed hooks can't be edited.
- **Hooks are per user for now.** A project-level `.claude/settings.json` waits until other people or cloud sessions work in the repos.

**Consequences:**
- A denial is the rule speaking: sessions follow its reason and never reword a command to get past it. A wrong hook is fixed by a `tools/claude/` PR.
- Changing a hook or rule is a forge PR, then an install. Changing the check is a forge PR, then one PR per repo with the copy (`tools/claude/sync-check.sh`).
- CI keeps every check it has. Its cheap checks are to call `scripts/check.sh --only …` later, so CI, the git hook and the Stop hook share one definition.

**Update (2026-12-16, [h3ckman/forge#179](https://github.com/h3ckman/forge/issues/179)):** the session roles get their own layer in `tools/claude/`, installed like the rest: role agents in `agents/` (architect, engineer, reviewer, researcher, verifier), the `start-child` skill with a brief template per role, and per-role checks in `child-handback`. Tool lists and `hooks/agent-guard.sh` hold each agent to its role, with no push or `gh` for any of them; they're a guard, not a wall, so the role is the rule ([`guides/claude-config.md`](../guides/claude-config.md), "The roles kit").
