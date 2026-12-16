---
name: start-child
description: Start a child session in one role (manager, engineer, reviewer, verifier or researcher) from that role's brief template, with the right title, model and effort, after checking the family's session limits. Use in the director or a manager whenever it hands work to a new session. Pass --dry-run to write a sample brief to $TMPDIR and start nothing.
argument-hint: "[--dry-run] <role> <keyword> [keyword]"
---

# Start a child

Starts one child session the way `~/.claude/rules/coordinating-sessions.md` says: a role-first title, a brief from the role's template, the role's model and effort, and the limits checked first. Do the steps in order, and stop where a step says so.

**Roles:** `manager`, `engineer`, `reviewer`, `verifier` and `researcher`, one template each in [`templates/`](templates/). There's no director template: the director has no brief, because Alex directs it, and its rules are "The director" in `coordinating-sessions.md`.

For a bounded piece whose result comes back in the same turn, use a subagent instead (the `reviewer`, `researcher` and `verifier` agents, or the general-purpose one for an engineer's disjoint files). This skill is for a deliverable of its own that outlives your turn.

## 1. Check the limits
Before you start or propose anything:
- List the family's live sessions: `list_sessions` with `{"linked": true}`, plus this session. Each row's `startedBy` names its parent.
- Count, with the new child added:

  | Limit (`coordinating-sessions.md`, "Limits") | Breaks when |
  |---|---|
  | 12 live sessions per family, the director included, idle ones too | the family would have 13 |
  | three levels below the director | the child would sit four levels below it (count `startedBy` links from this session up to the director, then add one) |
  | 4 child sessions working at once per session | this session already has 4 children whose `state` is `working` or `needs_input`; children kept open after their turn (`idle` or `unread`) don't count |
  | 2 sessions building at once, with 20 GB free | the child builds, and 2 others build or `df -h ~` shows under 20 GB |

- **If a start breaks a limit, stop.** Say which limit, with the count, and ask your parent (the director asks Alex). Start nothing and propose nothing.
- Check usage too (`get_usage`). When the 5-hour or weekly limit is close, start nothing and tell Alex.

## 2. Check the facts today
A brief is written from facts checked now, never from memory:
- `git fetch origin`, then the base's head: `git log -1 --oneline origin/<base>`;
- `git worktree list`, and `git -C <worktree> status -sb` for any worktree the child continues: uncommitted or unpushed work, and how far behind its base it is;
- the PR and its CI, if there is one: `gh pr view <N>` and `gh pr checks <N>`;
- the free disk, for a child that builds.

## 3. Title it
`<Role> · <keyword>`, with the role from the fixed list (Director, Manager, Engineer, Reviewer, Verifier, Researcher) and a keyword or two: `Engineer · Moves`, `Reviewer · Conventions`. No issue number, effort letter or branch. The title must not match a live session in the family.

## 4. Find or open the tracking issue
Every child has one before it starts. In Forge repos, use the `track-work` skill and `~/Development/forge/tools/github/track.py` (with the sandbox off, since it calls `gh`). A child that works under its parent's issue says so in its brief.

## 5. Write the brief
- Copy the role's template and fill in every `{{…}}` from steps 2–4 and the plan. Leave out a line that doesn't apply rather than writing "n/a".
- Check that no `{{` is left.
- Keep the template's report rules (below, "How children report"): the status word, Ruling lines and the fix-round cap, and for a verifier the evidence rule.
- The brief follows "The brief" in `coordinating-sessions.md`, opens with **Your role**, and points at its sub-plan.
- **Save it with the Write tool, never the shell,** to `~/.claude/briefs/<family>/<role>-<keyword>.md`. The sandbox refuses shell writes in `~/.claude` on purpose.

## 6. Check it as the child would
The child can't ask what a brief meant, so test that it doesn't need to. Give a subagent (the `researcher` agent) only the brief's path, and ask it to read the brief as the child, unable to ask anything, and to list:
- each step it couldn't start without asking;
- each path, branch, SHA, session id or command it can't find or run as written;
- anything that contradicts itself, the plan or the rules.

Fix the brief and save it again. Repeat until the list is empty, or put what's left in the brief as an open question.

## 7. Pick the model and effort
From the defaults in `coordinating-sessions.md`:

| Role | `model` | `effort` |
|---|---|---|
| Manager | leave it out (the parent's own) | as Alex set for the wave |
| Engineer | leave it out when you run on the default (Opus); otherwise the Opus id | `medium`; `high` for risky work: concurrency, file writes, printer control, security |
| Reviewer | as for an engineer | `medium`; `high` for a gate or a release |
| Verifier, Researcher | the Sonnet id from the app's model picker | `medium` |

Max only when Alex asks. The child runs in your permission mode; never raise it.

## 8. Start it, or propose a card
**Only on a turn Alex began** (his own message, not a side-sessions event or another session's message), start it with `start_session`:
- `initiation`: `"user_asked"`; `context`: `"fresh"`; `title`: the title; `name`: a short slug of it;
- `prompt`: "Your brief is `~/.claude/briefs/<family>/<file>`. Read it first with the Read tool, then do what it says.", plus the start SHA and anything that changed since you wrote it;
- `background`: the effort in two sentences, the parent's name and id, and the issue;
- `model` and `effort` from step 7;
- `use_worktree`: `true` for a manager, an engineer and a verifier; a reviewer gets its own too when it must check out a branch; a researcher shares the checkout (`false`);
- `wake_when_done`: `true`.

Then check the title with `get_session` and fix it with `set_session_title` if it differs.

**On any other turn the app refuses a start.** Propose it instead with `start_session` and `initiation: "own_initiative"`, with the same prompt, background, model and effort. Say plainly that a card is waiting for Alex to start it, and tell your parent.

## 9. Tell the director
- A manager tells the director with `SendMessage`: the title, the session id, the brief's path and the issue.
- Note the start on the issue (`track.py note`), and keep the effort's issue current.
- Then do other work. The app wakes you when the child's turn ends; run `child-handback` then.

## Dry run
`/start-child --dry-run <role> <keyword>` does steps 1, 3, 5, 6 and 7 and starts nothing:
- the brief goes to `$TMPDIR/start-child/<role>-<keyword>.md` (Write tool), with made-up facts marked as samples;
- it prints the title, model, effort and the `start_session` call it would make;
- it opens no issue and sends no message.

To test the limits, a dry run may take pretend counts in place of the live ones: `--sessions <n>` (live in the family), `--level <n>` (this session's levels below the director), `--children <n>` (this session's live children) and `--idle <n>` (how many of them are idle or unread). Step 1 then:
- stops with `--sessions 12`, or with `--level 3`, and names the limit;
- stops with `--children 4 --idle 0`: 4 children working;
- goes on with `--children 4 --idle 2`: only 2 are working.

## How children report
Every template asks for these, and `child-handback` checks them.
- **A status word first,** in a message under 15 lines that links the full report (on the issue, the PR or a notes file):

  | Status | Means |
  |---|---|
  | `DONE` | Every box is ticked, and the checks pass |
  | `DONE_WITH_CONCERNS` | Done, with doubts the parent should read first, listed right after the status |
  | `BLOCKED` | Can't go on: what blocks it, and what would unblock it |
  | `NEEDS_CONTEXT` | A question the brief doesn't answer, with the child's best guess |

- **Ruling lines:** when a child decides something its brief left open, it writes `Ruling: what — why — cost if wrong` on the issue, and lists every Ruling again in its final report. A parent writes its own the same way.
- **At most 3 fix rounds** from a parent to one child. After the third, the parent rules on what's left (a Ruling line), takes it to its own parent, or replaces the child (`child-handback`, step 6).
- **A verifier's evidence** counts only from a run it did itself, at the SHA it reports, in the same turn. An earlier run, another session's output or a report is no evidence.
