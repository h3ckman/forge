# Plan: Sessions work through Xcode's MCP server ([h3ckman/forge#248](https://github.com/h3ckman/forge/issues/248))

**Status:** draft, waiting on the trial (started 2026-12-17) · **Updated:** 2026-12-17

**Goal:** Claude Code sessions build, test, preview, drive the Simulator and change Xcode projects through Xcode 27's headless MCP server. The kit and the session procedures drop the workarounds that exist only because sessions couldn't. What keeps us safe stays.

This plan covers how sessions work, across the repos. How forge-ios tests is its own plan: [forge-ios `docs/plans/ios-testing.md`](https://github.com/h3ckman/forge-ios/blob/main/docs/plans/ios-testing.md) (h3ckman/forge-ios#353; its revision leading with the server is draft PR h3ckman/forge-ios#355). That plan holds the landscape, the options and the trial's checklist. This one doesn't repeat them.

## Where it stands (2026-12-17)
- **Headless mode is on** (`sudo xcrun mcp-server enable`, without `--unsafe-always-allow-all-agents`), with `~/Development/forge-ios` granted (`allow-folder --always`).
- **Its state can be read in the sandbox.** `xcrun mcp-server status` is in Alex's `sandbox.excludedCommands`, so any session can read it as a plain command. Before that, a sandboxed run couldn't reach the server's helper (Cocoa error 4099) and falsely reported "Permission: disabled".
- **The trial session** (Engineer · Xcode MCP trial) is running forge-ios's checklist in a throwaway worktree of `main`, with the `xcode` server registered for that folder only (`claude mcp add --scope local xcode -- xcrun mcpbridge`).
- **Seen in Xcode's agent log so far:**
  - **The folder grant didn't remove the prompt.** The trial's first call was refused ("agent not approved by user"), and Alex approved it in a dialog seven seconds later. Headless mode says "agents are asked about individually".
  - **The Xcode app started** (a GUI process alongside Xcode Service), with an agent connection from the trial.
  - **Every session already connects.** The Xcode plugin, on in every session, has connected each one all day, with no tool calls and approval pending.

## Open questions the trial answers
| # | Question | Why it matters | Answer |
|---|---|---|---|
| Q1 | Is approval per session or per binary? | If per session, every new child needs Alex's click once | pending |
| Q2 | Does the trial run headless, or through the Xcode app? | The plan assumes headless: no window, many worktrees | pending |
| Q3 | Do the plugin's tools reach the server and a worktree by themselves? | If so, the local registration and a committed `.mcp.json` aren't needed | pending |
| Q4 | What do its tools cost in context? | 40-odd definitions in every session | pending |
| Q5 | Does it stay inside the grant? | Its file tools run outside Claude's sandbox and hooks | pending |
| Q6 | Builds, tests, previews, Simulator and project changes: do they work, and what comes back? | The basis for every simplification below | pending |
| Q7 | Two sessions at once | One Xcode, shared run destinations | not run in the first trial (build slots); later |

## What it lets us simplify (if the trial passes)
| # | Today | With the server | Where | When |
|---|---|---|---|---|
| S1 | A session can drive the Simulator only if the director starts it, since the Simulator tool is fixed when a session starts. So managers can't start their own UI verifiers | Every session drives the Simulator through Xcode's tools; managers start their own verifiers | `start-child` (step 8 and the director's list), the director's notes | 1.2.0 |
| S2 | Builds and tests run as plain `xcodebuild`/`swift` commands: no `cd`, no redirect, cut with `-quiet`, results read from `.xcresult` bundles | Sessions ask Xcode for errors, warnings and failing tests; plain commands stay as the fallback and on CI | `sandbox-and-commands.md`, repos' CLAUDE.md "Commands" | 1.2.0 |
| S3 | Targets, packages, build settings and entitlements are hand edits to `project.pbxproj` | Through Xcode's project tools, with the diff reviewed | forge-ios CLAUDE.md, `sandbox-and-commands.md` | 1.2.0 |
| S4 | Looking at work in progress means snapshot pictures or `looks.py` captures | Xcode previews while working; before a PR, only the snapshot suites the change touches | forge-ios's testing docs (its plan, steps 6 and later) | with forge-ios's plan |
| S5 | No "No Simulator panel tools unless the brief asks" line in the rules | Replaced by forge-ios's proposed rule: build, test, preview and look through the server, on your own worktree and simulator | `sandbox-and-commands.md` | 1.2.0 |
| S6 | Two registrations (the plugin's, and a local `xcode` one) | One registration, whichever Q3 shows reaches the server | Alex's settings, or a committed `.mcp.json` | after the trial |

## What stays, whatever the trial shows
- **Build slots and the 20 GB rule.** The server's builds run in Xcode's process, so `guard-bash` can't count or refuse them. The rule binds sessions by text: they check `df -h ~` and hold a slot.
- **The snapshot gate on CI, and plain `xcodebuild` there:** CI has no MCP server.
- **Source edits through Claude's own Edit and Write tools,** which the sandbox and hooks check. The server's file tools are for project changes only.
- **Nothing approves Xcode's prompts for Alex.** No script, hook or tool clicks its dialogs, and never `--unsafe-always-allow-all-agents`. An unexpected prompt gets Deny.
- **The folder grant stays forge-ios's.** Other repos are added one at a time, each with its own reason.

## Steps, in order
| # | Step | Issue | State |
|---|---|---|---|
| 1 | The trial in forge-ios (checklist in its plan, plus Q1–Q4 here) | h3ckman/forge-ios#353 | in progress |
| 2 | This plan updated with the verdict; S1–S6 sorted into adopt now, 1.2.0, or drop | h3ckman/forge#248 | not started |
| 3 | Alex decides: adopt, and which registration (S6) | h3ckman/forge#248 | not started |
| 4 | Kit 1.2.0 carries S1, S2, S3 and S5 (Manager · Kit) | h3ckman/forge#220 | not started |
| 5 | Q7: two sessions at once, when build slots allow | h3ckman/forge-ios#353 | not started |

## How we'll know it's done
- A session started by a manager builds, tests and looks at the app in the Simulator through Xcode's tools, with no help from the director and no prompt beyond what Q1 found.
- `sandbox-and-commands.md` and `start-child` say so, in a kit release; no rule refers to the Simulator tool being fixed at start.
- Xcode's agent log shows no approved agent other than the ones Alex meant to approve.
