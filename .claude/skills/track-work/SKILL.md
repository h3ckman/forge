---
name: track-work
description: Track Forge-family work in GitHub issues and the Forge Project (D-37). Use at the start of any piece of work in forge, forge-ios, forge-android, SlicerKit, ViewportKit, or h3ckman/OrcaSlicer, when it moves forward across sessions, and when it's finished; also when writing commit messages or log entries there.
---
Follow `docs/guides/github.md` in the forge repo (`~/Development/forge`). In short:

1. **Before the work:** find its issue (`gh issue list -R h3ckman/<repo> --search "<words>"`), or open one with
   `python3 ~/Development/forge/tools/github/track.py open <repo> "<title>" --type <task|bug|feature|research|docs|idea> --area <area> --size <S|M|L> [--milestone "<milestone>"] --what "<what and why>" --done "<item; item>" --links "<links>"`.
   Title: what changes, plain words, no prefix. One `type:`, any `area:` from `tools/github/labels.tsv`. Milestones per repo are listed in the guide.
2. **Starting:** `track.py start <repo>#<n>` (In progress, this week's iteration).
3. **Across sessions:** `track.py note <repo>#<n> "<what moved, what's next, what blocks>"`.
4. **Every commit:** a first line under ~72 characters; a body saying why; the trailer `Refs h3ckman/<repo>#<n>` (`Fixes …` on the finishing commit). No Claude attribution. In h3ckman/OrcaSlicer: one topic per commit, OrcaSlicer's message style.
5. **Finished:** `track.py close <repo>#<n> --did "<outcome>" --commits "<shas>" --docs "<files, D-xx>" [--not-done "<…>"] [--followups "<repo>#<n>"]`.
6. **Log:** the session's entry in `docs/log/<yyyy-mm>.md` links the issues; roadmap lines link their issues; decisions link the issue that raised them.
7. **Docs pass (D-46):** end every session with a docs pass on what you touched: status lines, links, the log entry, finished plans to `docs/plans/done/`. Check with `python3 ~/Development/forge/tools/docs/check.py <repo>`.

**Running the commands:** the sandbox can't reach GitHub with `gh`. Run them in Alex's Terminal panel (the terminal tools, cwd `~/Development/forge`), batched at natural points (start and end of a chunk of work), and check the output. If no terminal tool is available, list the exact lines for Alex to paste at the end of the turn.

**Allowed without asking:** opening, labelling, noting, and closing issues and setting Project fields on h3ckman repos (Alex's standing request). **Ask first:** posting anywhere else (OrcaSlicer upstream, other people's forks), creating repos, deleting issues.

Keep it light: one issue per meaningful chunk (not per commit), small fixes can ride on an existing issue, and nothing here should need Alex's attention unless he wants it.
