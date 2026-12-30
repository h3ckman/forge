# Handing the plan to Claude Code

_Status: proposed (D-30), 2026-12-09. How a new Claude session (Claude Code in a repo, or the Claude agent in Xcode) picks up this plan, what order it works in, and how its findings come back to planning._

## Why a handoff, and what it's for
The plan was made in Claude chat: research, decisions, docs. The building happens in Claude Code inside the repos, which sees what chat can't: the real files, the installed Xcode, compiler errors, test results, the actual behavior of the scripts. Moving between the two catches gaps, much like asking a second reviewer with different tools. So the first job of a new Code session isn't to execute the plan; it's to **check it against reality, write its own interpretation, and say where it disagrees**. Then build.

## The relay
1. **Chat** researches, decides, and writes the docs in each repo (synced to the claude.ai Project, so later chats see them).
2. **Code** runs the start ritual, writes its plan and a list of gaps, gets a go-ahead, then builds in the order below.
3. **Code** ends every session by updating roadmap boxes and decisions, closing its issues with what it learned (`track.py close`), and opening issues for open questions.
4. **Chat** reads those (from the Project or the repo) when planning what's next, and updates the docs.

## Start ritual (every session, every repo)
1. **Read** the repo's `AGENTS.md` (Claude Code loads it through the one-line `CLAUDE.md`), the read-first docs it lists, and the open issues for the work.
2. **Check reality before trusting the docs:** `xcodebuild -version`, `swift --version`, `git status`, which repos exist in `~/Development`, the lock files, the versions of tools the scripts call. A doc can be out of date; the machine isn't.
3. **Write an interpretation in plan mode** (`claude --permission-mode plan`, or Shift+Tab until the status bar shows plan mode): what the task is, the steps, the risks, everything in the docs that looks wrong, missing, or contradictory (with evidence), and questions only Alex can answer. Decide everything else yourself and say what you decided.
4. **Build** in small steps, verifying each (it compiles, the test runs, the script got past the step).
5. **Close the loop:** the issue's closing comment (what changed, what you learned, follow-ups), the PR's release note, roadmap boxes, decisions changed in the same commit as the code, and an issue for each open question. No session log (D-46).

Each repo has a `/kickoff` skill (`.claude/skills/kickoff/SKILL.md`) that runs this ritual when you type it.

## Order of work across the repos
| # | Where | What | Gate |
|---|---|---|---|
| 0 | The Mac | `SlicerKit`, `sampo-3d`, `forge`, and `forge-ios` side by side in `~/Development` (repos exist on GitHub; D-35) | — |
| 1 | SlicerKit | **Day one:** start `engines/orca/scripts/build-core.sh --slice ios-simulator`; it runs for hours | — |
| 2 | The printer | Phase 0: Klipper with `forge/infra/pi` (flash the card, boot, `deploy.sh mcu-flash`, D-34). Alex does the hands-on work; Claude helps with configs and never touches the printer without asking | — |
| 3 | SlicerKit | M0 track B: package skeleton, `SKTestEngine`, ABI schemas, Linux and simulator CI | — |
| 4 | SlicerKit (`engines/orca`) | M0 track A: first light, minimal shim, a cube sliced from Swift, the 2.5.3 port in the fork, CI | — |
| 5 | forge-ios | Phase 1: packages (portable ones included), tokens, and `spec/` in `forge-ios`; app skeleton, Moonraker client, projects, adaptive shell with Discover · Create · Projects · Printer + Search in `forge-ios` | Runs alongside 3–6 |
| 6 | SlicerKit | M1, then publish 0.1.0 with the OrcaSlicer engine (Alex approves the release) | **G1** |
| 7 | forge-ios | Phase 2b: slicing in the app, against the published packages | After G1 |
| 8 | SlicerKit (`engines/prusa`) | M2, then publish the PrusaSlicer engine (0.8.0, 2026-12-29) | **G2** |
| 9 | forge-ios | Slicer picker and cross-engine Compare | After G2 |
| 10 | SlicerKit (native) | Spike S15 (native engine N0), only if Alex says go (question 15) | After G1 |
| 11 | All | Phases 3–5; SlicerKit M3–M4; cross-platform spikes S12–S14 | — |

## Kickoff prompts (paste into Claude Code)
**SlicerKit, first session** (the engine build takes hours, so it goes before everything else):
> Run /kickoff. Then start `engines/orca/scripts/build-core.sh --slice ios-simulator` in the background before anything else, unless a build is already running. While it runs: compare `engines/orca/engine.lock.json` and the scripts with this Mac's Xcode and tools, and write your plan for M0 track A (first light, the minimal shim, the 2.5.3 port in a fork) in plan mode. List anything in the docs you think is wrong. Ask me before creating GitHub repos or publishing anything.

**SlicerKit, second session:**
> Run /kickoff. Plan M0 track B in plan mode: the package skeleton, `SKTestEngine`, JSON Schemas for the ABI documents, Linux and simulator CI. Say what you'd change in `abi/sk_engine.h` and why. Keep the core independent of `engines/`.

**Forge, Phase 1** (start in `forge-ios`; read `../forge` by path):
> Run /kickoff. Plan Phase 1 in plan mode: the app skeleton and its packages in `forge-ios` (portable ones built on Linux, D-35), the Moonraker client (spike S4), the ProjectFormat / ProjectStore split, the adaptive shell (Discover · Create · Projects · Printer + Search, D-33) with the four layout classes, design tokens and `spec/`. Flag anything that conflicts with SlicerKit's docs.

**Any later session:**
> Run /kickoff, then continue with the next unchecked roadmap item.

## What a Code session should push back on
- A doc says something the machine contradicts (versions, flags, paths, tool behavior).
- A step that assumes something was verified when it wasn't (a build never run, a test that doesn't exist yet).
- A portable package picking up an Apple-only framework, or engine-specific code landing in SlicerKit.
- Anything that would put secrets or personal details in a public repo.
- A plan that skips a gate (Forge slicing before G1, the Prusa engine before G1).

## Tools worth using
- **Plan mode** for the interpretation; **subagents** for research that would flood the context (reading an upstream slicer's source tree).
- **Several repos at once:** one session per repo (D-02). A session reads the other repo by path (`../SlicerKit`, `../forge`) and writes only in its own; a change across repos is one linked PR per repo.
- **The Claude agent in Xcode** (Xcode 26.3 and later) for SwiftUI work: it can capture Xcode Previews to check what it built. Claude Code in the terminal for scripts, builds, CI, and docs.
- **The repo check:** every repo's `scripts/check.sh` checks what a branch changed (docs, secrets, files that must parse, builds, and the repo's own layer). The pre-commit hook runs its fast mode and a Stop hook the whole of it before a session finishes; Claude Code's other hooks deny mistakes that have already happened, with the fix ([`claude-config.md`](claude-config.md)).
- **The claude.ai Project** holds the same docs for chat sessions. After a large doc change in a repo, sync the Project (or ask a chat session to).

## Keep going; Alex is the bottleneck
Act without waiting where it's reversible (Alex, 2026-12-11): merge PRs once their checks pass (auto-merge is on in every public repo, [`github.md`](github.md)), fix and re-run CI, start parallel sessions for the obvious next features, decide small things and note them. Fail fast and fix. Only the list below waits for Alex.

**Releases (Alex, 2026-12-11):** library and asset releases are routine: SlicerKit, sampo-3d, OrcaCore cores, engine and Rust binaries, the AI model and other GitHub release assets. Publish them without asking once their tests pass.

## Ask Alex first (every repo)
Posting anything public (Reddit, forums); shipping an app to the public: App Store, TestFlight or Google Play builds and submissions, store listings, public app downloads and announcements; flashing firmware; editing `printer.cfg` or `moonraker.conf` on the real printer; anything that moves the printer or starts a print; spending on paid APIs; creating GitHub repos; contacting the OrcaSlicer or PrusaSlicer maintainers or opening upstream PRs; changing licenses or public API names after 0.1.0.
