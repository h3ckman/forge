# Plan: Sessions work through Xcode's MCP server ([h3ckman/forge#248](https://github.com/h3ckman/forge/issues/248))

**Status:** proposed: the trial passed with conditions; Alex decides (started 2026-12-17) · **Updated:** 2026-12-17

**Goal:** Claude Code sessions build, test, preview, drive the Simulator and change Xcode projects through Xcode 27's headless MCP server. The kit and the session procedures drop the workarounds that exist only because sessions couldn't. What keeps us safe stays.

This plan covers how sessions work, across the repos. How forge-ios tests is its own plan: [forge-ios `docs/plans/ios-testing.md`](https://github.com/h3ckman/forge-ios/blob/main/docs/plans/ios-testing.md) (h3ckman/forge-ios#353; its revision leading with the server is draft PR h3ckman/forge-ios#355). That plan holds the landscape, the options and the trial's checklist. This one doesn't repeat them. The trial's full results, with evidence: [h3ckman/forge-ios#353, the trial comment](https://github.com/h3ckman/forge-ios/issues/353#issuecomment-7828068144).

## In short
**Adopt it for building, testing and the Simulator, with seven session rules. Keep `xcodebuild` as the fallback and on CI. Scope the server to forge-ios instead of every session.**
- **The trial passed, with conditions:** builds, tests, snapshots, previews and the Simulator all work, and the server stays within the grant. forge-ios's bar also asks for two sessions at once (Q7), which wasn't run. Until it is, one session at a time uses the server.
- **A compile error comes back about 75× smaller** than `xcodebuild -quiet`'s output.
- **Two costs shape the rules:** every new session asks Alex once, in an Xcode dialog, and the tools cost tens of thousands of tokens in every session that loads them.

## Where it stands (2026-12-17)
- **Headless mode is on** (`sudo xcrun mcp-server enable`, without `--unsafe-always-allow-all-agents`), with `~/Development/forge-ios` granted (`allow-folder --always`).
- **Its state can be read in the sandbox.** `xcrun mcp-server status` is in Alex's `sandbox.excludedCommands`, so any session can read it as a plain command. Before that, a sandboxed run couldn't reach the server's helper (Cocoa error 4099) and falsely reported "Permission: disabled".
- **The trial ran** in a throwaway worktree of forge-ios `main` (`2264973`) and left it clean.
- **Two registrations exist for one server:**
  - the Xcode-managed plugin `xcode-integration` (user scope, so every session in every repo);
  - Alex's local `xcode` entry, keyed to the forge-ios main checkout.

## The trial's answers
| # | Question | Answer |
|---|---|---|
| Q1 | Is approval per session or per binary? | **Per connection.** A fresh `mcpbridge` under an already-approved Claude process was refused until it opened a workspace, which asks Alex. Every new session, and every reconnect, asks once on its first `XcodeOpenWorkspace`. |
| Q2 | Headless, or through the Xcode app? | **Headless:** the session's bridge talks to Xcode Service, and its workspace is `workspace-…`, not a window tab. The server also sees the Xcode app's open workspaces (Alex's `alex-try` window showed up), and a call without a workspace id acts on whichever is current. |
| Q3 | Do the plugin's tools reach the server by themselves? | **Yes.** Sessions in other folders each had their own bridge. The local registration adds nothing, and Claude Code loads the server once. |
| Q4 | What do its tools cost in context? | **54 tools; the raw tool list is 146.6 KB, tens of thousands of tokens,** in every session that loads it. Per call: a build 0.1–0.4 KB, a suite or test 1–3 KB, a preview about 5 KB, a green full `Unit` run about 25 KB. |
| Q5 | Does it stay inside the grant? | **Yes, for files:** its file tools resolve paths only inside the open workspace's navigator, and reads outside it come back "not found". Remote package checkouts in the navigator are readable. It does write the git index (finding 3), and builds write a source String Catalog (finding 1). |
| Q6 | Builds, tests, previews, Simulator, project changes | **Builds:** pass. **Tests:** pass, with per-test results and the `.xcresult` path. **Snapshots:** pass, needing the `Forge` plan. **Previews:** pass, but not deterministic and on a default device. **Simulator:** pass, with no wait for animations. **Project changes:** work, but templates ignore our conventions. |
| Q7 | Two sessions at once | Not run (build slots). Owed before more than one session at a time uses the server. |

## Session rules the trial adds
For `sandbox-and-commands.md` (the kit), as one rule block with S2 and S5:
1. **Open your workspace first, while Alex is there.** The first `XcodeOpenWorkspace` in a session asks Alex in an Xcode dialog. If he's away, the session uses plain `xcodebuild` instead of waiting.
2. **Name your workspace on every call** (`workspaceIdentifier`), and close it with `XcodeCloseWorkspace` when you're done. Otherwise calls act on whichever workspace is current, which can be Alex's open window.
3. **After a build through the server, check `git status`.** Xcode rewrites source String Catalogs. Review or discard the change; never commit it by accident.
4. **After a project change, review what's staged.** Xcode's source control runs `git add` itself, outside our hooks. Fix template output by hand to our conventions: Swift 6, `$(FORGE_BUNDLE_PREFIX)`, `Base.xcconfig`, an SPDX line, no header comment.
5. **Pin the device:** pass `preferredRenderDestination` to previews. Snapshot suites run under the `Forge` plan. Switching a plan or scheme is a lasting workspace change, so switch it back.
6. **Previews are for looking, not evidence.** They aren't deterministic: sample state changes between renders, and they draw at another scale. Evidence is a snapshot test or a capture.
7. **Keep test output small:** run the touched suites with `RunSomeTests`, and for a whole plan read its summary rather than the full result.

These replace forge-ios's proposed rule text in its plan (draft h3ckman/forge-ios#355), which links here.

## The simplifications, sorted
| # | Today | With the server | Verdict | Where |
|---|---|---|---|---|
| S1 | A session can drive the Simulator only if the director starts it, since the Simulator tool is fixed when a session starts | Every session drives the Simulator through Xcode's tools, so managers start their own UI verifiers | **1.2.0, with a caveat:** each new session still needs Alex's click once (rule 1) | `start-child` (step 8, the director's list) |
| S2 | Builds and tests as plain `xcodebuild`/`swift` commands: no `cd`, no redirect, `-quiet`, results from `.xcresult` | Ask Xcode for errors and failing tests; plain commands stay as the fallback and on CI | **1.2.0** | `sandbox-and-commands.md`, repos' CLAUDE.md "Commands" |
| S3 | Targets, packages, build settings and entitlements by hand in `project.pbxproj` | Through Xcode's project tools | **Allowed, not required:** template output needs a reviewed fix (rule 4), and our source folders are synchronized already | `sandbox-and-commands.md` (rule 4) |
| S4 | Looking at work in progress means snapshot pictures or `looks.py` captures | Previews while working; before a PR, only the touched snapshot suites | **With forge-ios's plan,** under rule 6 | forge-ios's testing docs |
| S5 | "No Simulator panel tools unless the brief asks" | One rule: build, test, preview and look through the server, on your own worktree and simulator | **1.2.0** | `sandbox-and-commands.md` |
| S6 | Two registrations; the plugin loads the tools in every session in every repo | One registration, for forge-ios only | **Alex's settings call** (below) | the plugin's setting, forge-ios's `.mcp.json` |

## What stays
- **Build slots and the 20 GB rule.** The server's builds run in Xcode's process, so `guard-bash` can't count or refuse them. The rule binds sessions by text: they check `df -h ~` and hold a slot.
- **The snapshot gate on CI, and plain `xcodebuild` there:** CI has no MCP server.
- **Source edits through Claude's own Edit and Write tools,** which the sandbox and hooks check.
- **Nothing approves Xcode's prompts for Alex.** No script, hook or tool clicks its dialogs, and never `--unsafe-always-allow-all-agents`. An unexpected prompt gets Deny.
- **The folder grant stays forge-ios's.** Other repos are added one at a time, each with its own reason.

## For Alex to decide
1. **Adopt, with the rules above?** The director's pick: yes.
2. **Scope (S6):** the plugin loads tens of thousands of tokens of tool definitions into every session, in every repo, even where no Xcode project exists. The director's pick: turn the plugin's server off at user scope and register `xcode` in a committed `.mcp.json` in forge-ios. Then only forge-ios sessions load it, and the local entry can go. Both are settings changes, Alex's.

## Steps, in order
| # | Step | Issue | State |
|---|---|---|---|
| 1 | The trial in forge-ios | h3ckman/forge-ios#353 | done: passed with conditions; two sessions at once (step 6) still owed |
| 2 | This plan updated with the verdict, and the simplifications sorted | h3ckman/forge#248 | done |
| 3 | Alex decides: adopt, and the scope | h3ckman/forge#248 | waiting |
| 4 | forge-ios: `.mcp.json` (if scoped there) and its plan pointing here for session rules | h3ckman/forge-ios#353 | not started |
| 5 | Kit 1.2.0 carries S1, S2, S5 and rules 1–7 (Manager · Kit) | h3ckman/forge#220 | not started |
| 6 | Q7: two sessions at once, when build slots allow | h3ckman/forge-ios#353 | not started |
| 7 | ForgeUI's String Catalog is out of sync with its source (found by the trial) | h3ckman/forge-ios#356 | not started |

## How we'll know it's done
- A session started by a manager builds, tests and looks at the app in the Simulator through Xcode's tools, with one approval from Alex and no help from the director.
- `sandbox-and-commands.md` and `start-child` say so, in a kit release; no rule refers to the Simulator tool being fixed at start.
- Xcode's agent log shows no approved agent other than the ones Alex meant to approve.
- Sessions outside forge-ios don't load the `xcode` tools (if Alex scopes it).
