---
name: child-handback
description: Check a child session's work when it comes back to the coordinator, before telling Alex anything or merging. Use in the coordinator session every time a child's turn ends (a side-sessions event or note) or a child sends a message saying it's done, at a checkpoint, blocked or failing.
---

# Child hand-back

A child's report is a claim. This checks it. Do the steps in order, and stop where a step says so. Read the child's repo by path (`git -C <worktree> …`); never `cd` into it and never write there.

## 1. Read what came back
- Read the note or message, then the child's last turns: `list_events` with its session id, about 20 messages.
- Sort it into one of:
  - **done**
  - **checkpoint**
  - **question**
  - **blocked**
  - **failed or drifting**
- **Question or blocked:** answer it from the docs and decisions with `SendMessage` to its `local_…` id, or add it to Alex's list. Stop here.
- **Failed or drifting:** go to step 6.

## 2. Check the facts
- **Pushed and clean:**
  - `git -C <worktree> status -sb` shows nothing uncommitted;
  - `git -C <worktree> log --oneline origin/<branch>..HEAD` is empty.
- **Commits:** `git log --oneline <base>..origin/<branch>`. Each message references the issue, and none carries Claude attribution.
- **Scope:** `git diff --stat <base>...origin/<branch>`.
  - Only the folders the brief gave it, and nothing unrelated.
  - No secrets, signing identity or personal network details.
  - No hand-edited generated files.
  - An SPDX line on every new source file, and licenses checked for anything new.
- **PR:** `gh pr view <N>` and `gh pr checks <N>`. Check:
  - the body is current: what's in it, how it was checked, what's not done;
  - the release note is there;
  - draft or ready, as the brief said;
  - the checks.
- **Tests:** the report names each run and its result, and the repo's `scripts/check.sh` passes. If you're in doubt, re-run the cheap ones.
- **UI:** look at the screenshots or snapshots yourself, in the PR's images or with the Simulator tools. Check light and dark, compact and expanded, and large text where the screen changes.
- **Docs:** the repo's docs check passes on the branch, and the plan, roadmap and status lines are updated.
- **Tracking:** the issue has the report or a progress note.

## 3. Review the code
- Run the `code-review` skill on the PR at medium. Use high for risky areas: concurrency, file writes, printer control, anything security-related.
- Or give a review subagent the diff and the brief, not the child's conclusions.
- Check the brief's acceptance criteria one by one. Every step is done or named as not done.
- Distrust tests the child wrote for its own code. Check that they cover the cases that matter.

## 4. Decide
- **Fixes needed:** send them back to the same child with `SendMessage`, numbered and specific. Wait for its next hand-back and run this skill again.
- **A checkpoint, or a change people will see:** tell Alex in a few lines:
  - what changed;
  - what to run or look at;
  - the decisions, each with a recommendation.
- **Anything else:** merge it as the PR rules say: ready once, then `gh pr merge <N> --auto --squash --match-head-commit <the SHA you reviewed>`.
- **Follow-ups:**
  - Each becomes an issue (labeled), or goes into the next wave's plan.
  - Anything another repo needs goes to that repo's session, or into the coordinator's own PR there, in the same session.

## 5. After the merge
- Close the issue with its outcome (Forge: `track.py close`).
- Tick the plan and the roadmap, and add a note to the umbrella issue.
- Retarget or update branches stacked on it.
- Archive the child, with Alex's OK or by auto-archive.
- Delete its merged local branch with `git branch -d`.
- Put its worktree on the wave's clean-up list. `git worktree remove` asks Alex, so it's done once per wave. Never remove one that holds uncommitted or unpushed work.
- Check the next nightly or full run on `main`.

## 6. Stuck, failing or drifting
- Read its transcript and what it left behind: commits, worktree state, the PR.
- **One clear cause:** steer it with one specific message.
- **Otherwise:** stop it (`stop_session`) and start a fresh session. Its brief says what was tried, what failed and what's left in the worktree.
- Never run the same work in two sessions.
