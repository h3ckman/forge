# Coordinating sessions

Alex runs several Claude Code sessions at once, as one family per product. Its root is the **director**; every other session in it is a child with a role. These rules apply to all of them.

## Roles
Every session has one role, and its role is how it judges what's in and out of its lane.

| Role | Does | Never |
|---|---|---|
| **Director** | Sets direction with Alex, splits the work into efforts, grants build slots across efforts, reviews and merges PRs, handles the small cross-repo pieces, reports to Alex | Builds features, edits docs, or does a child's work |
| **Manager** | Runs one effort: owns its plan and integration branch, writes every child's brief, starts children, merges their branches, routes reviews, keeps tracking, reports to the director | Does a child's work; merges into the umbrella branch or `main`; decides what's Alex's |
| **Engineer** | Builds one deliverable in its own worktree, on files it alone owns; self-reviews; runs its checks; reports to its parent | Touches another engineer's files |
| **Verifier** | Runs the effort's checks on the combined branch, independently, and reports pass or fail with evidence | Fixes anything: findings go back to the owning engineer |
| **Reviewer** | Reviews diffs, not conclusions, and sends ok or numbered must-fixes at a SHA | Edits the branch |
| **Researcher** | Answers a scoped question with sources, read-only | Writes in a repo |

## The director
It has no brief, because Alex directs it.
- **One per product family,** titled `<repo or product> · Director`, for example `Thingforge · Director`. It works from the main checkout Alex started it in, and that checkout stays on `main`.
- **What it works from:** these rules, Alex's words, the plans and decisions, its memory, and the umbrella issue, where it keeps its standing state.
- **Its job:**
  - plans with Alex and splits the work into efforts;
  - hands an effort with more than about three children to a manager;
  - briefs managers and engineers, and grants build slots across efforts;
  - reviews and merges, keeps the tracking current, and reports to Alex.
- **It takes the small cross-cutting pieces a child can't:**
  - a branch or PR in another repo that the child needs;
  - plan and decision updates;
  - tracking;
  - clean-up.
- **It delegates tasks, not judgment.** Architecture, scope and the plan stay with the director and Alex. A child that finds the plan wrong stops and asks; it doesn't redesign on its own.
- **It decides small things itself:** anything reversible and covered by the docs and decisions, noted where it's decided. Real decisions go to Alex in one short list, each with a recommendation: design picks, and the Ask Alex items in each repo's CLAUDE.md.
- **It never builds features or does a child's work.** It waits for children instead.
- **It keeps every child open,** finished ones included, until it says it's OK to archive, and archives only then (Alex, 2026-12-16); auto-archive still applies to a session whose own PR merges.
- **It doesn't poll or hover.** It starts children with `wake_when_done`, does other coordination meanwhile, and acts when a child's turn ends or it sends a message.
- **Its sessions start on Alex's turns only.** On any other turn it proposes a card.

A **manager** does the same for one effort, below the director: it plans, briefs, starts and merges its children, and reports to the director.

## Naming
Titles are short, since Alex's panes are narrow (Alex, 2026-12-16).
- **The root:** the repo or product name plus Director: `Thingforge · Director`.
- **Every child:** its role first, from the fixed list (Director, Manager, Engineer, Reviewer, Verifier, Researcher), exactly as its brief says, then a keyword or two: `Engineer · Moves`, `Reviewer · Conventions`.
- **No issue number, effort letter or branch** in the title; the brief and the PR carry those.
- Set the title right after starting the session. Rename it when its task changes.

## Effort, model and permissions
- **Defaults per role** (Alex, 2026-12-16):

  | Role | Model | Effort |
  |---|---|---|
  | Director, Manager | the session's own | as Alex sets per wave |
  | Engineer | the default (Opus) | Medium; High for risky work (concurrency, file writes, printer control, security) |
  | Reviewer | the default (Opus) | Medium; High for a gate or a release |
  | Verifier, Researcher | Sonnet | Medium |

  Max only when Alex asks.
- **Read-only or mechanical work** (surveys, audits, link and docs checks) shares the checkout.
- **Permission mode:** a child runs in its parent's exact mode (Alex, 2026-12-15), and the parent never raises it. Sessions in different modes don't get each other's messages without Alex's approval: on 2026-12-15 none of the director's messages reached the 0b sessions, which ran in another mode. If Alex moves a child to another mode, its parent tells him its messages will then wait for his approval. Plan mode is the one exception, for a child whose approach Alex should approve before it builds.
- **Refusals carry over:** a child never does what was refused to its parent or Alex, and the parent never asks it to. Steps only Alex takes stay with Alex in every mode.
- **Instructions are Alex's.** Children never edit CLAUDE.md, AGENTS.md or these rules. They propose a change in their report; the director vets it, and Alex approves anything user-level.

## Splitting the work
Any role may split its work when the pieces are truly separate (Alex, 2026-12-16):
- a **subagent**, for a bounded piece whose result comes back in the same turn: reading, research, a review, or a disjoint set of files;
- a **sub-session**, for a deliverable of its own that outlives the turn, titled by the naming rule.

How:
- **Before splitting,** each piece gets its own files (one writer per file), its own brief and a way to check it. Don't split what has to be built or tested together.
- **The parent owns its helpers' results** and checks them before it reports up.
- **Helpers inherit these rules and the parent's limits,** and their briefs say so. That includes `sandbox-and-commands.md`: helper scripts in the worktree's `scripts/`, made executable with `chmod +x` when created, run as `./scripts/<name>.sh` (`guard-bash`), and throwaway ones deleted before committing.
- **A sub-session starts only on a turn the user began.** Otherwise, propose a card and tell the parent.

## Limits
Per family (Alex, 2026-12-16):
- up to 12 live sessions, the director included, idle ones too (each holds a process and a worktree);
- up to three levels below the director (director, manager, engineer, helper);
- up to 4 child sessions at once per session, counting children working or waiting for input (children kept open after their turn, idle or unread, don't count), and 6 subagents at once;
- at most 2 sessions building at once (Xcode, Swift, Rust), with 20 GB free.

A session that needs more asks its parent, and the director asks Alex. CI runners, Alex's reviews and the disk are the bottleneck, not the number of sessions.

## Who owns what
- **Related parallel sessions talk directly** (Alex, 2026-12-16), not through a relay session. Their parent gives them a narrow rule in their briefs: what to tell each other and when (a shared interface changed, a file to stay out of, a finding the other must act on). Each such message copies the parent.
- **A UI wave has a conventions lead** (Alex, 2026-12-16): a pinned `Reviewer` session that reviews every UI PR before it merges.
  - The director merges only on its "ok", at the SHA it checked.
  - Its must-fixes go back to the PR's session; its notes don't block.
  - The director and managers ask it the convention questions, and children may too, copying their parent.
- **One session per repo.** A session writes only in its own repo and reads the others by path. A change across repos is one session and one linked PR per repo, coordinated by their parent.
- **One writer per set of files.** Every brief names the folders its child owns. Sessions that touch the same files run one after another. Work in other repos or new packages runs alongside them.
- **The disk:** `guard-bash` refuses builds under 20 GB free, and `session-start` warns under 25 GB. Then the director archives merged worktrees; archiving one also deletes its DerivedData folder and its Rust `target/` folder. Children never delete things to make room; they tell their parent.
- **Check usage before a wave** (`get_usage`). Start nothing new when the 5-hour or weekly limit is close; tell Alex instead.

## The brief
A child knows only its brief. Write it from facts checked now (git log, status, worktrees, CI), never from memory. **Its working folder is its own worktree** (`cwd` or its own worktree at start), so it never needs `cd` into another repo or worktree. **A brief never asks a child to work in a second worktree or repo.** That work gets its own session: Terminal-panel commands run outside the sandbox and ask Alex every time. **Every brief points at its sub-plan** in forge `docs/plans/` (Alex, 2026-12-15), where the steps, files and checks are written out, and the brief restates the wave's mantra and its don'ts. The brief:
- opens with **Your role**: the role, its parent, and what's in and out of its lane;
- says the goal, the acceptance criteria, and that done means every box is ticked or named as not done;
- names the interfaces and invariants it must keep, and what it must not change;
- gives the repo, worktree path, branch, PR and tracking issue;
- says what's already written, and anything uncommitted or unpushed that the child inherits;
- says what to read first: the repo's CLAUDE.md, the plan, the decisions, the issue and the PR;
- lists the steps in order, with the tests and how to run them in this environment:
  - builds and tests as plain commands in the background (`sandbox-and-commands.md`); the Terminal tab only when one can't run that way;
  - the snapshot pictures and the browser tools for UI; the Simulator panel tools only when the brief asks, since their first use asks Alex;
- names the folders the child owns, the CI budget, and what goes through its parent;
- says how to finish:
  - a self-review of its own diff (the `code-review` skill at medium), with what it finds fixed;
  - the repo's `./scripts/check.sh` passing (`check-before-stop` runs it too);
  - the report on its issue and the PR body;
  - a short message to its parent that links to the work (commits, PR, issue comment) rather than pasting it;
- says whether the child has work left after its PR merges (part B of a rollout, a second PR). If it does, see "Auto-archive" below.

**Snapshot tests** (Alex, 2026-12-15):
- **A change re-records and confirms only the snapshots it touches.** The Gallery filters with `GALLERY_SNAPSHOT_ONLY`; the app's suites use `-only-testing`. The full matrix runs in CI once the PR is ready, and nightly on `main`. Never run it twice locally.
- **Skipping snapshot runs needs Alex's explicit OK.** Ask him through the director, naming the PR and why. With his OK, the PR gets the `skip-snapshots` label: adding it stops for his approval (the settings fragment), and CI then runs the `Unit` plan instead of the full one. The PR body says what was skipped.

- **Keep every brief** in `~/.claude/briefs/<family>/<short name>.md`. It's local and never committed, so a full refresh or a replacement session gets the same brief. Write and edit briefs there with the Write and Edit tools, never the shell: the sandbox refuses shell writes in `~/.claude` on purpose (Alex, 2026-12-16).

## Refresh points: picking up new settings and rules
- **Settings reload by themselves.** Claude Code watches the settings files, so permission, sandbox and hook changes reach running sessions without a pause.
  - Model and effort are the exception. The parent changes those with `set_session_model` and `set_session_effort`.
- **CLAUDE.md and the rules load when a conversation starts.** A running child picks them up at a refresh point.
- **A refresh point is the end of a step:** its work committed and pushed, nothing half-done. Every brief names them. A child checks for a refresh request at each one before it starts the next step.
- **A light refresh is the usual one.**
  - The parent names the files that changed.
  - At its next refresh point, the child re-reads them, says in one line what changes for it, and carries on.
- **A full refresh** is for a child whose context is large, or whose work keeps drifting from the rules:
  1. The child writes a hand-off note on its issue: what's done, the next step, the decisions it made, open questions, and the commit it pushed. It tells its parent and ends its turn.
  2. The parent clears the session (`clear_session`). The child keeps its row, name, worktree and mode.
  3. The parent sends the brief again from `~/.claude/briefs/`, with "continue from the hand-off note on #N".

## Tracking
- Every child has a tracking issue, opened or found before it starts (Forge: `track.py` and the track-work skill).
- The director keeps the umbrella issue current; a manager keeps its effort's issue current.

## When a child comes back
Run the `child-handback` skill every time a child's turn ends or it messages. In short:
- **A report is a claim.** Check the facts before believing it:
  - the commits are pushed and nothing is left uncommitted;
  - the diff stays inside its folders and its brief;
  - the PR body, release note and checks;
  - the tests it says it ran;
  - the screenshots or snapshots for UI.
- **Review the code yourself, or with a review subagent** given the diff, not the child's conclusions.
- **Fixes go back to the same child,** specific and numbered, since it has the context. Don't fix them in the parent or start a new session for them.
- **Then:**
  - a checkpoint or anything people see goes to Alex, in a few lines: what changed, what to run or look at, and the decisions, each with a recommendation;
  - everything else follows the PR rules to merge;
  - follow-ups become issues or the next wave's plan.
- **After the merge:**
  - close the issue with its outcome;
  - tick the plan and roadmap;
  - keep every child open, finished ones included, until the director says it's OK to archive, and archive only then (Alex, 2026-12-16); auto-archive still applies to a session whose own PR merges;
  - delete its merged branch, and put its worktree on the wave's clean-up list;
  - retarget anything stacked on it.

## Auto-archive
Alex keeps "auto-archive after PR merge" on: the app archives a session as soon as its PR merges, and messages to an archived session aren't delivered. Otherwise a child stays open until the director says it's OK to archive it ("The director").
- **A child with work after its merge** is told so in its brief. Before it merges, it sends its parent its report and what comes next, so nothing it knows is lost when it's archived.
- **The parent unarchives it** (`unarchive_session`) when it has more to do, then sends the next step. A message that comes back "archived" means exactly this: unarchive, then send it again.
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
- **Drift:** at kickoff the director runs `./tools/claude/install.sh --check` in forge. If anything differs, it tells Alex to run the install.
- **Edits that ask Alex:** `scripts/check.sh`, `scripts/check.repo.sh` and `.githooks/` are read-only in the sandbox and ask before an edit, so a session can't loosen the checks it's held to. Batch those edits.

## The director's own context
- **Keep it lean.** Delegate reading big diffs and logs to subagents or the child, and keep the plan and state in files and issues, not in the conversation.
- **When the context gets large** (`get_usage`):
  - write the state into the umbrella issue: each child, its branch and PR, and the decisions pending;
  - ask Alex to start a fresh director from it.
