# Coordinating sessions

Alex runs several Claude Code sessions at once. One of them is the **coordinator**; the sessions it starts are its children. These rules apply to both.

## The coordinator
- **One per project family,** titled with the family's name and nothing else: `forge` for the Forge repos. It works from the main checkout Alex started it in, and that checkout stays on `main`.
- **Its job:** plan, start sessions, brief them, answer and unblock them, check and merge their work, keep the tracking current, and report to Alex. It doesn't build features itself, and it waits for children instead of doing their work.
- **It takes the small cross-cutting pieces a child can't:**
  - a branch or PR in another repo that the child needs;
  - plan and decision updates;
  - tracking;
  - clean-up.
- **It delegates tasks, not judgment.** Architecture, scope and the plan stay with the coordinator and Alex. A child that finds the plan wrong stops and asks; it doesn't redesign on its own.
- **It decides small things itself:** anything reversible and covered by the docs and decisions, noted where it's decided. Real decisions go to Alex in one short list, each with a recommendation: design picks, and the Ask Alex items in each repo's CLAUDE.md.
- **It doesn't poll or hover.** It starts children with `wake_when_done`, does other coordination meanwhile, and acts when a child's turn ends or it sends a message.

## Naming
- **Coordinator:** the family's name only (`forge`).
- **Child:** short, since Alex's panes are narrow: `<repo short> · <task> #<issue> · <effort letter>`, for example `ios · Follow-ups #258 · M`. No branch in the title; the brief and the PR carry it.
- **A read-only helper:** `<repo short> · read-only · <task> #<issue> · <effort letter>`.
- Set the title right after starting the session. Rename it when its task or issue changes.

## Effort, model and permissions
- **Effort is set per wave** (Alex, 2026-12-15): High by default; Medium for procedural work that has a detailed sub-plan; Max only when Alex asks. The coordinator runs at the effort Alex set.
- **Read-only or mechanical work** (surveys, audits, link and docs checks) runs on a cheaper model (Sonnet or Haiku) at lower effort, sharing the checkout.
- **Permission mode:** a child runs in the coordinator's exact mode (Alex, 2026-12-15), and the coordinator never raises it. Sessions in different modes don't get each other's messages without Alex's approval: on 2026-12-15 none of the coordinator's messages reached the 0b sessions, which ran in another mode. If Alex moves a child to another mode, the coordinator tells him its messages will then wait for his approval. Plan mode is the one exception, for a child whose approach Alex should approve before it builds.
- **Refusals carry over:** a child never does what was refused to the coordinator or Alex, and the coordinator never asks it to. Steps only Alex takes stay with Alex in every mode.
- **A child's own helpers:**
  - It may split its work across subagents, one per set of disjoint files, at its own effort, and it owns their results.
  - Its subagents follow `sandbox-and-commands.md` too: helper scripts in the worktree's `scripts/`, made executable with `chmod +x` when created, run as `./scripts/<name>.sh` (`guard-bash`), and throwaway ones deleted before committing. Say so in every subagent's brief as well.
  - It starts a session of its own only for an independent deliverable, named by these rules, and tells the coordinator.
- **Instructions are Alex's.** Children never edit CLAUDE.md, AGENTS.md or these rules. They propose a change in their report; the coordinator vets it, and Alex approves anything user-level.

## Who owns what
- **Related parallel sessions talk directly** (Alex, 2026-12-16), not through a relay session. The coordinator gives them a narrow rule in their briefs: what to tell each other and when (a shared interface changed, a file to stay out of, a finding the other must act on). Each such message copies the coordinator.
- **A UI wave has a conventions lead** (Alex, 2026-12-16): a pinned review session that reviews every UI PR before it merges.
  - The coordinator merges only on its "ok", at the SHA it checked.
  - Its must-fixes go back to the PR's session; its notes don't block.
  - The coordinator asks it the convention questions, and children may too, copying the coordinator.
- **One session per repo.** A session writes only in its own repo and reads the others by path. A change across repos is one session and one linked PR per repo, coordinated by the coordinator.
- **One writer per set of files.** Every brief names the folders its child owns. Sessions that touch the same files run one after another. Work in other repos or new packages runs alongside them.
- **About four children at once at most,** and only one or two of them building (Xcode, Swift, Rust). CI runners, Alex's reviews and the disk are the bottleneck, not the number of sessions.
- **The disk:** `guard-bash` refuses builds under 20 GB free, and `session-start` warns under 25 GB. Then the coordinator archives merged worktrees; archiving one also deletes its DerivedData folder and its Rust `target/` folder. Children never delete things to make room; they tell the coordinator.
- **Check usage before a wave** (`get_usage`). Start nothing new when the 5-hour or weekly limit is close; tell Alex instead.

## The brief
A child knows only its brief. Write it from facts checked now (git log, status, worktrees, CI), never from memory. **Its working folder is its own worktree** (`cwd` or its own worktree at start), so it never needs `cd` into another repo or worktree. **A brief never asks a child to work in a second worktree or repo.** That work gets its own session: Terminal-panel commands run outside the sandbox and ask Alex every time. **Every brief points at its sub-plan** in forge `docs/plans/` (Alex, 2026-12-15), where the steps, files and checks are written out, and the brief restates the wave's mantra and its don'ts. The brief says:
- the goal, the acceptance criteria, and that done means every box is ticked or named as not done;
- the interfaces and invariants it must keep, and what it must not change;
- the repo, worktree path, branch, PR and tracking issue;
- what's already written, and anything uncommitted or unpushed that the child inherits;
- what to read first: the repo's CLAUDE.md, the plan, the decisions, the issue and the PR;
- the steps in order, with the tests and how to run them in this environment:
  - builds and tests as plain commands in the background (`sandbox-and-commands.md`); the Terminal tab only when one can't run that way;
  - the snapshot pictures and the browser tools for UI; the Simulator panel tools only when the brief asks, since their first use asks Alex;
- the folders the child owns, the CI budget, and what goes through the coordinator;
- how to finish:
  - a self-review of its own diff (the `code-review` skill at medium), with what it finds fixed;
  - the repo's `./scripts/check.sh` passing (`check-before-stop` runs it too);
  - the report on its issue and the PR body;
  - a short message to the coordinator that links to the work (commits, PR, issue comment) rather than pasting it;
- whether the child has work left after its PR merges (part B of a rollout, a second PR). If it does, see "Auto-archive" below.

**Snapshot tests** (Alex, 2026-12-15):
- **A change re-records and confirms only the snapshots it touches.** The Gallery filters with `GALLERY_SNAPSHOT_ONLY`; the app's suites use `-only-testing`. The full matrix runs in CI once the PR is ready, and nightly on `main`. Never run it twice locally.
- **Skipping snapshot runs needs Alex's explicit OK.** Ask him through the coordinator, naming the PR and why. With his OK, the PR gets the `skip-snapshots` label: adding it stops for his approval (the settings fragment), and CI then runs the `Unit` plan instead of the full one. The PR body says what was skipped.

- **Keep every brief** in `~/.claude/briefs/<family>/<short name>.md`. It's local and never committed, so a full refresh or a replacement session gets the same brief.

## Refresh points: picking up new settings and rules
- **Settings reload by themselves.** Claude Code watches the settings files, so permission, sandbox and hook changes reach running sessions without a pause.
  - Model and effort are the exception. The coordinator changes those with `set_session_model` and `set_session_effort`.
- **CLAUDE.md and the rules load when a conversation starts.** A running child picks them up at a refresh point.
- **A refresh point is the end of a step:** its work committed and pushed, nothing half-done. Every brief names them. A child checks for a refresh request at each one before it starts the next step.
- **A light refresh is the usual one.**
  - The coordinator names the files that changed.
  - At its next refresh point, the child re-reads them, says in one line what changes for it, and carries on.
- **A full refresh** is for a child whose context is large, or whose work keeps drifting from the rules:
  1. The child writes a hand-off note on its issue: what's done, the next step, the decisions it made, open questions, and the commit it pushed. It tells the coordinator and ends its turn.
  2. The coordinator clears the session (`clear_session`). The child keeps its row, name, worktree and mode.
  3. The coordinator sends the brief again from `~/.claude/briefs/`, with "continue from the hand-off note on #N".

## Tracking
- Every child has a tracking issue, opened or found before it starts (Forge: `track.py` and the track-work skill).
- The coordinator keeps the umbrella issue current.

## When a child comes back
Run the `child-handback` skill every time a child's turn ends or it messages. In short:
- **A report is a claim.** Check the facts before believing it:
  - the commits are pushed and nothing is left uncommitted;
  - the diff stays inside its folders and its brief;
  - the PR body, release note and checks;
  - the tests it says it ran;
  - the screenshots or snapshots for UI.
- **Review the code yourself, or with a review subagent** given the diff, not the child's conclusions.
- **Fixes go back to the same child,** specific and numbered, since it has the context. Don't fix them in the coordinator or start a new session for them.
- **Then:**
  - a checkpoint or anything people see goes to Alex, in a few lines: what changed, what to run or look at, and the decisions, each with a recommendation;
  - everything else follows the PR rules to merge;
  - follow-ups become issues or the next wave's plan.
- **After the merge:**
  - close the issue with its outcome;
  - tick the plan and roadmap;
  - archive the child, with Alex's OK or by auto-archive;
  - delete its merged branch, and put its worktree on the wave's clean-up list;
  - retarget anything stacked on it.

## Auto-archive
Alex keeps "auto-archive after PR merge" on: the app archives a session as soon as its PR merges, and messages to an archived session aren't delivered.
- **A child with work after its merge** is told so in its brief. Before it merges, it sends the coordinator its report and what comes next, so nothing it knows is lost when it's archived.
- **The coordinator unarchives it** (`unarchive_session`) when it has more to do, then sends the next step. A message that comes back "archived" means exactly this: unarchive, then send it again.
- **A child that starts sessions of its own** tells them the same, since each one is archived when its own PR merges.

## Stuck, failing or drifting
- **What counts:** a child ends on an error, repeats the same failure three times, or wanders outside its folders or scope.
- **First, read it:** its transcript (`list_events`) and what it left behind (commits, worktree state).
- **Then either:**
  - steer it with one specific message; or
  - stop it and start a fresh session whose brief says what was tried and what it left.
- **Never run the same work in two sessions.**

## Hooks
Hooks enforce the mechanical rules, those that went wrong once and that a script can decide ([forge `docs/guides/claude-config.md`](https://github.com/h3ckman/forge/blob/main/docs/guides/claude-config.md), D-64):
- **`guard-bash`** (before each shell command): scripts run from caches or temp folders, or by an absolute or `~/` path; builds with under 20 GB free; worktree pushes without `HEAD:refs/heads/<branch>`, and branches without a Conventional Commits prefix; merges other than squash; `--admin` merges of PRs that aren't docs-only.
- **`lint-workflows`** (after an edit): actionlint on GitHub workflows. A workflow changed through the shell isn't seen; `scripts/check.sh` lints it.
- **`check-before-stop`** (before a session finishes): the repo's `scripts/check.sh`, up to three times.
- **`session-start`:** sets `core.hooksPath`, copies `.worktreeinclude`'s files into new worktrees, and warns about drift, a low disk and missing toolchains.

How to work with them:
- **A denial is the rule speaking.** Follow its reason. Never reword a command to get past a hook (`git -C`, `sh -c`, variables, split commands, another tool). If a hook is wrong, stop, tell Alex the command and the reason, and propose the fix in a forge `tools/claude/` PR.
- **Changing them:** rules, hooks and skills change in a forge `tools/claude/` PR and are then installed. Never edit them in `~/.claude`, which is an installed copy.
- **Drift:** at kickoff the coordinator runs `./tools/claude/install.sh --check` in forge. If anything differs, it tells Alex to run the install.
- **Edits that ask Alex:** `scripts/check.sh`, `scripts/check.repo.sh` and `.githooks/` are read-only in the sandbox and ask before an edit, so a session can't loosen the checks it's held to. Batch those edits.

## The coordinator's own context
- **Keep it lean.** Delegate reading big diffs and logs to subagents or the child, and keep the plan and state in files and issues, not in the conversation.
- **When the context gets large** (`get_usage`):
  - write the state into the umbrella issue: each child, its branch and PR, and the decisions pending;
  - ask Alex to start a fresh `forge` coordinator from it.
