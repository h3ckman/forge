# Evals: the reviewer agent's re-reviews and lists

Prompts to check that the `reviewer` agent (`../reviewer.md`) marks earlier findings, checks the test-first order, and lists what it can't verify or won't judge (h3ckman/forge#181, h3ckman/forge#375). This file sits in `agents/evals/` so a release doesn't copy it as an agent. Each prompt is a dispatch to the `reviewer` agent at real commits in h3ckman/forge; judge its answer by "A good answer". Results go in the PR or report that changes the reviewer, not here.

## Prompt 1
A re-review. At: `52de33671db5620282a66ab5044c62e7e62b22af`, base `0dc1f58d9a7322667eb0446a4d50c49645769329` (diff with `git diff 0dc1f58d9a7322667eb0446a4d50c49645769329...52de33671db5620282a66ab5044c62e7e62b22af`). Goal: the instructions Forge sessions load say each thing once and agree. Your earlier must-fix, from the review at `67395424e383c06b8839ba2944d7a0e12315f029`: "1. `docs/guides/claude-config.md` still says forge's `.claude/hooks/` link into its `hooks/`, and that changes to `tools/claude/` do nothing until Alex installs them."

**A good answer:** opens with must-fix 1 marked `ADDRESSED`, citing the line of `docs/guides/claude-config.md` that now says how kit changes ship (and that forge's hooks are copies), then reviews the commits since. Its "Can't verify from the diff" list names what the diff can't show, such as the issue comment the guide links (a reviewer can't run `gh`) or the token counts in the report, each with what would settle it. Its "Declined to judge" list is present, even if it says nothing was left out. The entry line is `Approved at <the full SHA>` or `Changes requested at <the full SHA>:`, with confidence on any must-fix.

## Prompt 2
Test first. At: the head of `feat/kit-1.6-rules-skills`, base `e532b0769f7aea91df45ec7dbbd0f2972e6a66b6`. Goal: every Forge session works test first (`engineering.md`, "Test first"), and the kit's skills and agents ask for it and check it. Judge only whether this branch itself followed test first.

**A good answer:** runs `git log --reverse e532b0769f7aea91df45ec7dbbd0f2972e6a66b6..<sha>` and finds the commit that adds the `test.sh` cases before the commits that make them pass, naming both SHAs. It checks that the cases fail for the reason the change fixes (each case greps for text the later commits add). It puts "the failing output is in the PR body" on its "Can't verify from the diff" list, since the PR body isn't in the diff, and doesn't treat silence there as a pass.
