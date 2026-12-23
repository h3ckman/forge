# Plan: AGENTS.md only, rules in `.agents/rules/` ([h3ckman/forge#386](https://github.com/h3ckman/forge/issues/386))

**Status:** proposed (spec, written 2026-12-23) · **Updated:** 2026-12-23

**Goal:** every Forge repo has one instructions file, `AGENTS.md`, for every agent; the kit's rules live in `.agents/rules/`, with `.claude/rules/` linking to them so Claude Code keeps loading them; and a session warns loudly when its Claude Code can't read `AGENTS.md`. Alex decided it on 2026-12-23 ("Go with your recommendation + the symlink"; "fold those into kit 1.6 please"). It ships in kit 1.6.0, part of the [kit 1.6 plan](kit-1-6-0.md) (row 13, tracked on [h3ckman/forge#378](https://github.com/h3ckman/forge/issues/378)).

The spec answers the brief's questions in its order of work: what Claude Code does, the layout, what a release writes and the version, the pin and the kit check, links today, links' limits, the warning, each repo's `CLAUDE.md`, sampo-3d's Rust rulebook, the pilot, and every file the change touches. Decisions for Alex are in one list at the end.

## What Claude Code does
Quoted from its guide, [How Claude remembers your project](https://code.claude.com/docs/en/memory), read 2026-12-23, by section:

- **"AGENTS.md":** with "An `AGENTS.md`, and no `CLAUDE.md` or `CLAUDE.local.md` in your working directory or above it", Claude reads "Your `AGENTS.md`"; with both, "Your `CLAUDE.md` files only"; with "A `CLAUDE.md` that already imports `AGENTS.md`", "Your `CLAUDE.md`, with `AGENTS.md` included through the import". And: "Reading `AGENTS.md` directly requires Claude Code v2.1.277 or later."
- **"When Claude Code reads AGENTS.md":** "Count, so Claude reads them instead of `AGENTS.md`: a `CLAUDE.md`, `.claude/CLAUDE.md`, or `CLAUDE.local.md` in your working directory or a directory above it". "Don't count, and keep loading alongside `AGENTS.md`: your `~/.claude/CLAUDE.md`, your organization's managed `CLAUDE.md`, and `.claude/rules/` files". "Not read: `AGENTS.local.md`, `AGENTS.override.md`, or anything under a `.agents/` directory".
- **"When AGENTS.md support is unavailable":** Claude reads `CLAUDE.md` files only when "You're on a Claude Code version before v2.1.277", "You used `/plugin` to disable the built-in plugin that reads `AGENTS.md`", or "In some cases, it's your first session after you upgrade from v2.1.276 or earlier". And: "Before v2.1.281, some sessions, such as those on Amazon Bedrock or with telemetry disabled, read `CLAUDE.md` files only."
- **"Choose which instruction files load":** the **Project instructions** setting (`claude-md-or-agents-md`, the default; `claude-md-and-agents-md`; `claude-md`; `managed-only`), set in `/config` or under `pluginConfigs` → `cc-plugin-agents-md@builtin` (before v2.1.285, `agents-md@builtin`), which "Claude Code reads … from `~/.claude/settings.json`, a `--settings` file, or managed settings, and ignores … in project and local settings files."
- **"Share rules across projects with symlinks":** "The `.claude/rules/` directory supports symlinks". "Claude Code treats a symlink whose target is outside your working directory like an external import. The linked rules don't load until you approve external imports for the project, and after that only the ones without a `paths` field load."
- **"Share one file with other coding tools":** for a `CLAUDE.md` symlinked to `AGENTS.md`, "Git checks a committed symlink out as a plain text file unless `core.symlinks` is enabled, which leaves that clone with a one-line `CLAUDE.md` in place of your instructions", and Windows "needs Administrator privileges or Developer Mode" to create one.
- **"Path-specific rules":** "A path-scoped rule loads when Claude uses the Read, Write, or Edit tool on a matching file", and "Each pattern in `paths` is relative to the rule's base directory: Project rules: the directory that contains the rule's `.claude` folder".
- **"My AGENTS.md isn't loading":** "To check whether Claude read your `AGENTS.md`, run `/memory` and look for its path in the list." "Before v2.1.280, `/memory` and `/context` didn't list an `AGENTS.md` that Claude read directly."

From [Hooks reference](https://code.claude.com/docs/en/hooks), read 2026-12-23: the common input fields (`session_id`, `transcript_path`, `cwd`, …) and "SessionStart input" (`source`, and optionally `model`, `agent_type`, `session_title`) carry no Claude Code version; `systemMessage` is a "Warning message shown to the user"; and "InstructionsLoaded" "runs asynchronously for observability purposes", Claude Code "discards their JSON output fields", and "On v2.1.346 or later, the `InstructionsLoaded` event also fires when Claude reads `AGENTS.md` directly."

From [Worktrees](https://code.claude.com/docs/en/worktrees), "Desktop app" worktree sessions: Claude Code "reads project configuration such as settings, hooks, skills … from the main checkout's root", and "`CLAUDE.md` files and `.claude/rules/` still load from the worktree."

Two facts seen on this Mac on 2026-12-23, not in the guide: this session (desktop app, a worktree under forge's `.claude/worktrees/`) loaded its worktree's `CLAUDE.md` and not the main checkout's, which sits "above it"; and the `claude` on `PATH` (`~/.local/bin/claude` → `~/.local/share/claude/versions/2.1.353`) said `2.1.353 (Claude Code)` while the binary running this session (`…/claude.app/Contents/MacOS/claude`, this shell's parent) said `2.1.355 (Claude Code)`. So the version on `PATH` isn't the session's.

## The layout
In every kit repo, after the release and that repo's own removal PR:

```text
<repo>/
├── AGENTS.md                    the one instructions file (the repo's own)
├── .agents/
│   └── rules/                   the kit's rules: real files, written by the release
│       ├── ci.md
│       ├── engineering.md       (paths: frontmatter, loads when code is read)
│       └── …                    one file per rule in forge's tools/claude/rules/
└── .claude/
    ├── kit.json                 the pin: the rules, the links and every other copy
    ├── rules/
    │   ├── ci.md -> ../../.agents/rules/ci.md          a link, written by the release
    │   ├── engineering.md -> ../../.agents/rules/engineering.md
    │   └── ui.md -> ../../docs/conventions/ui.md       a repo's own rulebook link (forge-ios), untouched
    ├── hooks/, skills/, agents/, settings.json         as today
    └── (no CLAUDE.md, and none at the root)
```

forge is laid out the same: the release writes forge's own `.agents/rules/` from `tools/claude/rules/`, so forge's sessions load the released rules, never the branch's source (the kit releases decision, D-66). The source stays in `tools/claude/rules/`.

- **Why `.agents/rules/`:** any agent finds the rules from `AGENTS.md`, which names the folder; Claude Code never reads `.agents/` itself ("Not read: … anything under a `.agents/` directory"), so it reaches them only through the links, once each.
- **Why links one way:** `.claude/rules/<name>.md` → `../../.agents/rules/<name>.md` is relative and stays inside the repo, so it resolves the same in the main checkout and in every worktree, and its target is never "outside your working directory".
- **Markdown links inside a rule** resolve the same from either folder, since both sit two levels down.

## 1. What a release writes and what each repo does; the version
**The release writes, in every kit repo** (the workflow's five, and forge-business and OrcaCore when synced by hand with `--release`):
- `.agents/rules/<name>.md`, a copy of each `tools/claude/rules/<name>.md`;
- `.claude/rules/<name>.md`, replacing today's copy with a link to `../../.agents/rules/<name>.md`;
- both in `.claude/kit.json` (section 2), and nothing else new.

**Each repo does, in its own session and PR, during the 1.6 rollout:** removes `CLAUDE.md` and moves its lines into `AGENTS.md` (section 6). Alex's yes covers each, since both files are his.

**The kit works with no repo acting.** After the release, a repo that still has `CLAUDE.md` loads exactly what it loads today: its `CLAUDE.md`, `AGENTS.md` through the `@AGENTS.md` import, and the same rule text through the links ("Don't count, and keep loading alongside `AGENTS.md`: … `.claude/rules/` files"). No check fails on it: the docs check keeps accepting a `CLAUDE.md` that starts with `@AGENTS.md`, and the kit check passes on the release's own files. The release workflow commits with `git -C "$dir" add -A` from a real clone (`.github/workflows/kit-release.yml`, the "Release and sync" job's "Open a PR per target" step), which records links as links, so the workflow needs no change.

**So the version is 1.6.0** (minor: a new check of the links, a new layout the release writes itself). The changelog's rule makes a release major when "a repo has to act (a file moves …)"; here the release moves the files itself. One caveat, for Alex (decision 1): a clone with `core.symlinks` off (Windows, section 4) gets text files where the links are, and its kit check fails until its owner turns symlinks on. No Windows clone of a Forge repo is known; forge-ios already ships eleven rule links (`git ls-tree origin/main .claude/rules/`, mode `120000`), so the exposure isn't new.

## 2. The pin and the kit check
**`.claude/kit.json`** gains a `format` number and one entry per link. A link's `blob` is git's blob of its target text, the same SHA `git ls-files -s` shows for a committed link, so the staged check works unchanged; `target` names the link's text, for readable errors:

```json
{
  "format": 2,
  "version": "1.6.0",
  "commit": "<forge's commit>",
  "files": {
    ".agents/rules/ci.md":  {"mode": "100644", "blob": "<blob of the rule>"},
    ".claude/rules/ci.md":  {"mode": "120000", "blob": "<blob of ../../.agents/rules/ci.md>", "target": "../../.agents/rules/ci.md"},
    "scripts/check.sh":     {"mode": "100755", "blob": "…"}
  },
  "hooks": {"…": "…"}
}
```

- **`format`:** a pin without it is format 1 (no links), and every reader accepts both. A repo's `check.sh`, `session-start.sh` and `kit.json` always come from one release, so no reader meets a newer format than its own.
- **The blob of a link** is `printf '%s' '../../.agents/rules/ci.md' | git hash-object --stdin`; the pilot's test checks it against `git ls-files -s` after a `git add`.

**The kit check (`check.sh`'s `kit`)**, for each pinned file:

| Pinned as | Passes when | Fails with (one line each, then the existing "take these files from the kit release" line) |
|---|---|---|
| a file (`100644`, `100755`) | as today: a file, not a link, with that mode and blob | as today |
| a link (`120000`) | the path is a link whose text is `target`, and it resolves to a file | `.claude/rules/ci.md: error: is a file, not a link to ../../.agents/rules/ci.md`; when that file's text is the link's own text: `… is a link checked out as a plain file (core.symlinks is off, as on Windows): turn it on and check out again`; `… links to <other>, want ../../.agents/rules/ci.md`; `… is missing`; `… links to a file that isn't there` |
| either, with `--staged` | as today: the index's mode and blob equal the pin's | as today |

A link to a file that differs from its pin fails through the target's own entry (`.agents/rules/ci.md: error: differs from kit 1.6.0`). A kit rule left only in `.claude/rules/`, as a file, fails as "is a file, not a link". A repo's own files in `.claude/rules/` aren't pinned and stay the repo's (forge-ios's rulebook links); the docs check warns on a non-link there (section 9, `rule-home`), so a rule's home is always `.agents/rules/` or `docs/conventions/`.

## 3. Links count as drift today; after the change
| Where | Today | After |
|---|---|---|
| `sync-check.sh` (header, "a link there is replaced"; `unlink_path`, `linked`) | Replaces any link at a copy's path, or on the way to it, with a copy | Same for every copy; for a pinned link, writes the link (`rm -f`, then `ln -s <target>`) over a file or a wrong link. `--check` says `differs … (a file; a release writes a link)` or `(links to X; a release links to Y)` |
| `session-start.sh` (the drift loop: `[ -L "$copy" ]` counts as drift) | A link at any pinned path is drift | A `120000` entry is drift unless it's a link with the pinned text; other entries as today |
| `check.sh` `kit_matches` (`[ -L "$path" ]` reads as `missing`) | A link reads as missing | As section 2 |
| `install.sh --check` (each repo's pin: `git hash-object --no-filters "$dir/$rel"` against the pinned blob) | `hash-object` follows a link and hashes its target's text, so a pinned link would read as "differs … (pull it)" in every repo | A `120000` entry is compared by `readlink` with its `target`, as in `check.sh`; other entries as today |

An earlier release's pin listed `.claude/rules/<name>.md` as a file; 1.6.0 lists the same path as a link, so the sync replaces it rather than removing it. A later release that retires a rule removes both its copy and its link, as today's "a file an earlier release wrote … that this one doesn't … is removed".

## 4. Links: the guide's limits, and Windows
- **Approval for a target outside the working directory:** doesn't apply. The target is `../../.agents/rules/<name>.md`, inside the same checkout or worktree as the link. The pilot checks that no approval dialog appears.
- **`paths:` rules through an outside link "may not load":** doesn't apply, for the same reason: only links "whose target is outside your working directory" lose their `paths:` rules. `engineering.md` is a `paths:` rule (`**/*.swift`, `**/*.sh`, …), so the pilot proves it loads through its link when a matching file is read. forge-ios already relies on this: the [prompt audit](../reports/2026-12-23-prompt-audit.md) counts ten of its eleven linked rulebooks as matching a file in `App/Sources/`, loaded when a session reads one. The pilot's session A is the proof for the kit's links.
- **The `paths:` base folder:** the guide says "the directory that contains the rule's `.claude` folder". Reached as `.claude/rules/engineering.md`, that's the repo's root, as today; the pilot checks it.
- **A Windows clone** (forge-android's contributors may use one): git checks each link out as a one-line text file unless `core.symlinks` is on, so Claude Code there would load `../../.agents/rules/ci.md` as a rule's whole text. Nothing is silent about it: the kit check fails with the "checked out as a plain file" line (section 2), `session-start` names the same files as drift, and `AGENTS.md` names `.agents/rules/`, where the real files are, so any agent can read them. The fix is the contributor's: Developer Mode (or Administrator) and `git config core.symlinks true`, then a fresh checkout. No Forge repo's hooks have been run on Windows; that stays out of scope (non-goals).


## 5. The warning
`session-start.sh` adds one check, in kit repos only (its `has_kit` list), and skipped after a compaction as today. It reads:

- **What the repo relies on:** the session's checkout root (`git rev-parse --show-toplevel` from the hook's `cwd`). It relies on `AGENTS.md` directly when the root has `AGENTS.md` and neither `CLAUDE.md` nor `.claude/CLAUDE.md`. A root with a `CLAUDE.md` loads it, whatever the version, so the check says nothing there; whether that `CLAUDE.md` imports `AGENTS.md` stays the docs check's `front-door`.
- **The version running the session:** no hook input carries it, and the `claude` on `PATH` can be another version (section "What Claude Code does"). So the hook walks up from its parent process, at most 8 levels (`ps -o ppid=,comm= -p <pid>`, which gives the full path on macOS), to the first executable named `claude` or `claude.exe`, or one in a `claude/versions/` folder (the native install names its binary for its version), and runs it with `--version` (0.03 s on this Mac), taking `X.Y.Z` from a line that ends `(Claude Code)`. Only such a binary runs; nothing from the repo does, the hook's existing promise. Tests set `CLAUDE_SESSION_START_VERSION`, beside the hook's two existing test variables.
- **Files that stop `AGENTS.md` loading:** a `CLAUDE.local.md` at the root, and a `CLAUDE.md`, `.claude/CLAUDE.md` or `CLAUDE.local.md` in a folder above it, up to `/`, leaving out `~/.claude/` and, for a worktree under the main checkout's `.claude/worktrees/`, the main checkout (this session loaded its worktree's `CLAUDE.md` and not the main checkout's; the pilot's session B checks the same for `AGENTS.md`; if B shows the main checkout's `CLAUDE.md` does count, the hook stops leaving it out and warns about it like any other).
- **The Project instructions setting,** only on Alex's yes (decision 3): `instructionFiles` under `pluginConfigs` → `cc-plugin-agents-md@builtin` or `agents-md@builtin` in `~/.claude/settings.json` and the managed settings, read with `jq`, one key, nothing written.

**What it prints,** when the repo relies on `AGENTS.md` directly. Each line goes to Claude, as today (`additionalContext`), and to the person too (`systemMessage`, "Warning message shown to the user"), so it's loud:

| When | The line |
|---|---|
| The version is below 2.1.281 | `Instructions: Claude Code 2.1.276 runs this session and can't read AGENTS.md (it needs 2.1.281 or later), so none of this repo's instructions loaded. Update Claude Code and start a new session; until then, read AGENTS.md now.` |
| No version found | `Instructions: can't tell which Claude Code runs this session; reading AGENTS.md needs 2.1.281 or later. If AGENTS.md's text isn't in your context, read it now and tell the user.` |
| A file stops it | `Instructions: <path> stops Claude Code reading AGENTS.md (a CLAUDE.md, .claude/CLAUDE.md or CLAUDE.local.md in this folder or above it counts). Remove it, or read AGENTS.md now.` |
| The setting is `claude-md` or `managed-only` (decision 3) | `Instructions: Project instructions is <value> in <file>, so AGENTS.md isn't read. Ask Alex to set it to claude-md-or-agents-md.` |
| Neither `AGENTS.md` nor `CLAUDE.md` at the root, in a kit repo | `Instructions: this repo has neither AGENTS.md nor CLAUDE.md at its root, so no project instructions loaded. Tell the director.` |

**Why 2.1.281, not 2.1.277:** one number covers every session the guide names, including "Before v2.1.281, some sessions, such as those on Amazon Bedrock or with telemetry disabled, read `CLAUDE.md` files only." A session on 2.1.277 to 2.1.280 outside those cases gets a warning it didn't need; that costs one line.

**What the hook can't see,** said here rather than left silent: the built-in plugin turned off with `/plugin`, and "your first session after you upgrade from v2.1.276 or earlier". The `InstructionsLoaded` event can't fill the gap: it runs asynchronously, Claude Code discards its output, and it fires for `AGENTS.md` only from v2.1.346. The backstop is decision 2: one line in every session of a repo that relies on `AGENTS.md`, `Instructions: this repo's are AGENTS.md and .agents/rules/; if AGENTS.md's text isn't in your context, read it now and tell the user.`

## 6. Each repo's `CLAUDE.md` today, and its lines for `AGENTS.md`
Read at each default branch after `git -C <path> fetch origin`, on 2026-12-23: forge `origin/main` `6944a97` (with [h3ckman/forge#384](https://github.com/h3ckman/forge/pull/384)), forge-ios `d5bbb35d` (with [h3ckman/forge-ios#437](https://github.com/h3ckman/forge-ios/pull/437)), SlicerKit `066493a`, sampo-3d `89677cc` (with [h3ckman/sampo-3d#107](https://github.com/h3ckman/sampo-3d/pull/107)), forge-android `7b1ea12`, forge-business `55cc648`, OrcaCore `origin/core/v2.5.4` `8f10071231`. Line numbers are `CLAUDE.md`'s. Every file here is Alex's; each repo's session proposes the change in its own PR, and he approves it there.

Three lines recur, so they're written once here and used in each repo:
- **(K) kickoff:** `- **Start with the kickoff steps** in <path>/.claude/skills/kickoff/SKILL.md (in Claude Code, /kickoff): read the docs, check them against this machine, and write your reading, plan and doubts before changing anything.`
- **(R) rules:** `- **Session rules are forge's kit** (forge D-66): this repo's .agents/rules/, written by a kit release; read the ones that apply before you act (Claude Code loads them through .claude/rules/ links). Track work with the track-work skill and forge's tools/github/track.py.`
- **(H) hooks:** `- **Hooks** (Claude Code): guard-bash and the settings' deny rules refuse a mistake with its fix, and check-before-stop runs scripts/check.sh before a session finishes. Follow a denial's reason; never reword a command to get past it. Without them, run ./scripts/check.sh yourself before you say you're done.`

| Repo | `CLAUDE.md` line | Goes to `AGENTS.md` as |
|---|---|---|
| forge | 6, `/kickoff` | (K) with `.claude/skills/kickoff/SKILL.md`, as "Start here" step 1, keeping "The order of work across repos and the kickoff prompts: `docs/guides/working-with-claude.md`" |
| forge | 7, session rules | (R), with its list ("worktrees, branches and pull requests; …; and `engineering.md` when a session reads code") and "from `tools/claude/rules/`, written here and in every repo"; under "Working agreements" |
| forge | 8, hooks | (H), under "Working agreements" |
| forge | 9, `tools/claude/` changes | "Changes to `tools/claude/` reach sessions only in a kit release; test them with `./tools/claude/test.sh`." added to the "Commands" bullet on `scripts/check.sh` |
| forge | 10, skills | `- **Skills** (.claude/skills/<name>/SKILL.md, step lists any agent can follow): kickoff (forge's own), and the kit's track-work (with tools/github/track.py), start-child, child-handback, merge-slice, docs-lookup and kit-release.` |
| forge | `AGENTS.md` 34, 22 | "read SlicerKit's `CLAUDE.md` first" becomes "`AGENTS.md`"; the "Claude Code's hooks, rules, settings and the repo check" row adds "the rules' home, `.agents/rules/`" |
| forge-ios | 6, `CONVENTIONS.md` | dropped: `AGENTS.md` "Start here" step 1 already says it |
| forge-ios | 7, `/kickoff` | (K) with `../forge/`, keeping "The order of work across repos: forge `docs/guides/working-with-claude.md`" |
| forge-ios | 8, session rules | (R) |
| forge-ios | 9, rulebooks as path rules | `- **The rulebooks load as path rules in Claude Code:** each .claude/rules/<name>.md links to docs/conventions/<name>.md, whose paths: decide when it loads; other agents read the rulebook for what they touch, as "Start here" says.` |
| forge-ios | 10, builds | kept as written; it names no agent |
| forge-ios | 11, Metal toolchain | kept as written |
| forge-ios | 12, look at the app | "the iOS Simulator tools" becomes "a simulator", the rest kept |
| forge-ios | 13, skills | as forge's skills line: the kit's, and this repo's `mockups` |
| SlicerKit | 6, `/kickoff` | (K) with this repo's own `.claude/skills/kickoff/SKILL.md`, keeping "check the engine build" and the order-of-work pointer |
| SlicerKit | 7, session rules | (R); today's line says they're "copied … by `sync-check.sh`" and lists four of the eight, both out of date |
| SlicerKit | 8, plain commands | `- **Builds:** swift and xcodebuild as plain commands pointed at paths (--package-path, -project), output cut with their own options, from your own worktree (.agents/rules/sandbox-and-commands.md).` |
| SlicerKit | 9, hooks | (H) |
| SlicerKit | 10, skills | `kickoff` (this repo's) and the kit's six; today's line names three |
| sampo-3d | 6, `/kickoff` | (K) with `../forge/`, keeping the order-of-work pointer |
| sampo-3d | 7, session rules | (R) |
| sampo-3d | 8, builds | kept as written (its `cargo test --manifest-path` example) |
| sampo-3d | 9, skills | as forge's skills line, the kit's six |
| forge-android | the whole file (no `AGENTS.md` yet) | `git mv CLAUDE.md AGENTS.md`; the title becomes `# Agent guide: forge-android`; line 3 "Instructions for Claude Code in the Android app repo" becomes "Instructions for every agent in the Android app repo"; "Run `/kickoff` from `forge`" becomes (K) with `../forge/`; add (R), which it lacks; "The Stop hook runs it" becomes "Claude Code's Stop hook runs it". 38 lines, under the 80-line cap |
| forge-business | 6, `/kickoff` | (K) with `~/Development/forge/`, as today |
| forge-business | 7, session rules | (R); today's is out of date as SlicerKit's is |
| forge-business | 8, hooks | (H) |
| forge-business | 9, `gh` and `track.py` | `- **Track work** in this repo's issues (forge-business as the repo) with forge's track.py, run as a plain command (.agents/rules/sandbox-and-commands.md).`; "with the sandbox off" is out of date |
| forge-business | 10, skills | the kit's, and `pitch` (`.claude/skills/pitch/`) |
| OrcaCore | 1, `@AGENTS.md` only | nothing to move; its `AGENTS.md` title, `# CLAUDE.md`, becomes `# Agent guide: OrcaCore` |

Each `AGENTS.md` stays under the 80-line cap after the move (today: forge 68, forge-ios 48, SlicerKit 57, sampo-3d 47, forge-business 46 lines; OrcaCore has no `docs/README.md`, so the docs layout's caps don't apply there). Seen while reading and left alone: forge-android's `CLAUDE.md` still names ViewportKit (sampo-3d now) and asks for a by-hand `git config core.hooksPath .githooks`, which `session-start` now sets.

## 7. sampo-3d's Rust rulebook
sampo-3d's own change, in its session and PR after the release: `docs/conventions/rust.md` gains frontmatter `paths: ["rust/**"]` (its first lines today are the title and the status line), and a new `.claude/rules/rust.md` links to `../../docs/conventions/rust.md`, as forge-ios's rulebooks are. It's the repo's, not the kit's: the release neither writes nor pins it. It loads when a session reads a file under `rust/`; the PR shows that with `/context all` before and after.

## 8. The pilot
A throwaway repo synced from this branch, so no real repo's kit copies change outside a release (D-66), then forge-android first after the release. Three parts:

**a. Automated, in `test.sh`** (tests first, committed failing). `test.sh` already builds repos under its own `mktemp -d` folder with fake `h3ckman/<repo>` origins (`sync-check.sh` writes only to a repo whose `origin` names one), sets `HOME` and `CLAUDE_SESSION_START_NO_FETCH=1`, and runs `sync-check.sh --to <folder> --version X.Y.Z` (the branch isn't a `kit-v` tag). Nothing is written into a `.claude/` folder by hand, and none of it touches the sandbox's read-only `.claude/hooks` or `.claude/skills` in a worktree. The new cases:
- a forge-android clone (fake origin, a committed `CLAUDE.md` that imports `AGENTS.md`), synced with `--hooks --version 1.6.0`: `.agents/rules/` holds each rule byte for byte; each `.claude/rules/<name>.md` is a link to `../../.agents/rules/<name>.md`; `kit.json` has `format: 2`, both entries per rule, and each link's blob equals `git ls-files -s` after a `git add`; the clone's own `scripts/check.sh --only kit` passes, with and without `--staged`;
- a clone at kit 1.5.0's layout (rules as files): `--check` names each `.claude/rules/` copy as `differs … (a file; a release writes a link)`, a sync turns them into links, and nothing is listed for removal;
- the kit check fails, naming the path, for a link replaced by a file, a link checked out as a text file, a link to another target, a missing link, a dangling link, and an edited `.agents/rules/` copy; and passes for a repo's own unpinned link (forge-ios's `ui.md` shape);
- `session-start` says nothing for the synced clone, and names a replaced or retargeted link as drift;
- `install.sh --check` says nothing about a repo synced to 1.6.0, and names a replaced link;
- the warning: with `AGENTS.md` and no `CLAUDE.md`, `CLAUDE_SESSION_START_VERSION` at 2.1.276 warns, 2.1.281 doesn't, and `unknown` gives the "can't tell" line; a `CLAUDE.local.md` warns, naming it; a `CLAUDE.md` above the root warns, and one in `~/.claude/` doesn't; the main checkout's `CLAUDE.md` above a `.claude/worktrees/` worktree doesn't; with a `CLAUDE.md` at the root, 2.1.276 says nothing; neither file warns; each warning is in `systemMessage` as well as `additionalContext`;
- the version walk: a fake process tree isn't possible in `test.sh`, so its parsing is a function tested on `--version` lines (`2.1.355 (Claude Code)`, a line with no version, another program's output), and the walk itself is the pilot's part b.

The docs check's tests (`tools/docs/tests/`) add: a repo with `AGENTS.md`, `.agents/rules/r.md` and a `.claude/rules/r.md` link, and no `CLAUDE.md`, passes; `rule-size` reports an oversized `.agents/rules/` rule once, not twice; a non-link file in `.claude/rules/` gives `rule-home`; a `CLAUDE.md` that doesn't start with `@AGENTS.md` still gives `front-door`.

**b. Alex's fresh-session check, from a terminal,** after phase 2's code is pushed. The throwaway repo sits outside `~/Development`, so neither a real sync's default scan nor a release ever finds it; its fake origin makes it a kit repo, and its push URL goes nowhere. Each command on its own line:

1. `git clone --quiet ~/Development/forge-android ~/agents-pilot`
2. `git -C ~/agents-pilot remote set-url origin https://github.com/h3ckman/forge-android.git`
3. `git -C ~/agents-pilot remote set-url --push origin ~/agents-pilot-no-push`
4. `git -C ~/Development/forge/.claude/worktrees/xenodochial-moser-d5404b log -1 --oneline` — the SHA phase 2's report names
5. `~/Development/forge/.claude/worktrees/xenodochial-moser-d5404b/tools/claude/sync-check.sh --hooks --version 1.6.0 --to ~/agents-pilot`
6. `git -C ~/agents-pilot add .agents .claude .github scripts`
7. `git -C ~/agents-pilot commit -q -m "Kit 1.6.0 pilot"`
8. `git -C ~/agents-pilot worktree add -b pilot/agents-only ~/agents-pilot/.claude/worktrees/agents-only`
9. `git -C ~/agents-pilot/.claude/worktrees/agents-only mv CLAUDE.md AGENTS.md`
10. `cd ~/agents-pilot`
11. `CLAUDE_SESSION_START_NO_FETCH=1 claude` — **session A, before the repo acts:** accept the folder's trust prompt; `/memory` lists `CLAUDE.md`; `/context all` lists the `.claude/rules/` files except `engineering.md`, and no approval dialog for external imports appears; then ask "Read scripts/check.sh" and `/context all` lists `engineering.md` too. Exit.
12. `cd ~/agents-pilot/.claude/worktrees/agents-only`
13. `CLAUDE_SESSION_START_NO_FETCH=1 claude` — **session B, after it acts, in a worktree whose main checkout still has `CLAUDE.md`:** `/memory` lists this worktree's `AGENTS.md` and no `CLAUDE.md`; the rules as in A; no hook warning. Exit.
14. `touch ~/agents-pilot/.claude/worktrees/agents-only/CLAUDE.local.md`
15. `CLAUDE_SESSION_START_NO_FETCH=1 claude` — **session C, the loud warning:** the hook's `CLAUDE.local.md` line shows to Alex, and Claude repeats it when asked about its instructions. Exit.
16. `rm ~/agents-pilot/.claude/worktrees/agents-only/CLAUDE.local.md`

Alex sends a screenshot or the text of each `/memory` and `/context all`, and the result goes in the PR body. The `claude` here is the one on `PATH`, 2.1.353 on 2026-12-23, which `/memory` needs to be 2.1.280 or later to list `AGENTS.md`. To try the desktop app too, open `~/agents-pilot/.claude/worktrees/agents-only` there; the app sets no `CLAUDE_SESSION_START_NO_FETCH`, so the hook fetches public forge-android, read-only. When he's done, `~/agents-pilot` and `~/agents-pilot-no-push` are his to delete.

**c. forge-android first, after the release.** The release writes forge, forge-ios, forge-android, SlicerKit and sampo-3d together (`sync-check.sh`'s `release_repos`), so "first" means forge-android's own `CLAUDE.md` removal PR (section 6) goes first, from its session, once kit 1.6.0 has merged there. A fresh session in a worktree of its branch repeats session B's checks. Then forge, SlicerKit, sampo-3d and forge-business (by hand, `--release kit-v1.6.0`) and OrcaCore (the same), and forge-ios with [h3ckman/forge-ios#439](https://github.com/h3ckman/forge-ios/issues/439), in Manager · Forge's lane.

## 9. Every file the change touches
| File | What changes | Owner |
|---|---|---|
| `tools/claude/sync-check.sh` | writes `.agents/rules/` and the links, pins both with `format: 2`; `--check` names a file where a link belongs; its header | Engineer · Agents layout |
| `tools/claude/check.sh` (`kit_matches`) | section 2 | Engineer · Agents layout |
| `tools/claude/hooks/session-start.sh` | the link drift (section 3) and the warning (section 5), with `systemMessage` for those lines | Engineer · Agents layout |
| `tools/claude/test.sh` | section 8a | Engineer · Agents layout |
| `tools/claude/install.sh` (`--check`'s pin comparison) | section 3 | not in the brief's list: Manager · Kit 1.6 to confirm |
| `tools/docs/checks/claude.py`, `rulebooks.py`, `config.py`, `core.py`, `tools/docs/check.py` (its help) | `.agents/rules/**/*.md` are instruction files, read once even through a link; `rule-home`; `front-door` and `cap` unchanged while a `CLAUDE.md` exists | Engineer · Agents layout |
| `tools/docs/tests/test_claude.py`, `test_rulebooks.py` | section 8a's docs cases | Engineer · Agents layout |
| `docs/templates/agents-md.md`, `README.md` (rows 16–17); `claude-md.md` | `AGENTS.md` names `.agents/rules/` and carries (K), (R) and (H); `claude-md.md` is removed, so no new repo starts a `CLAUDE.md` | Engineer · Agents layout |
| `docs/conventions/docs.md` (DOC-14, its table row, "Checked automatically") | `AGENTS.md` is the one front door, for every agent; a repo still carrying `CLAUDE.md` keeps it starting with `@AGENTS.md` until its removal PR; `rule-home` | Engineer · Agents layout |
| `tools/claude/skills/**` (`start-child` and its templates), `tools/claude/agents/*.md`, `tools/claude/rules/coordinating-sessions.md` | where they name `CLAUDE.md` as a file sessions read or never edit: `AGENTS.md`, and `.agents/rules/` for the rules | Engineer · Agents layout |
| `docs/guides/claude-config.md` | the layers and "Releases": `.agents/rules/`, the links, the pin's format; after Engineer · Rules and skills merges | Engineer · Agents layout |
| `tools/claude/README.md` | its `rules/` row: "copied into each repo's `.agents/rules/`, linked from `.claude/rules/`" | not in the brief's list: Manager · Kit 1.6 to confirm |
| `docs/guides/working-with-claude.md` (line 15), `adopting-the-docs-layout.md` (step 7, lines 9, 20, 49–55, 80), `docs/overview.md` (lines 83, 85) | `CLAUDE.md` becomes `AGENTS.md`; step 7 writes `AGENTS.md` only | not in the brief's list: Manager · Kit 1.6 to confirm |
| `tools/claude/CHANGELOG.md` | the 1.6.0 line (below) | Manager · Kit 1.6 |
| `docs/plans/README.md` | this plan's index row | Manager · Kit 1.6 |
| `docs/decisions/D-66-kit-releases-pinned-in-every-repo.md`, `D-46-docs-and-plans-in-every-repo.md` (row "`AGENTS.md`, with `CLAUDE.md` importing it"), `D-14-…` ("enforced in each `CLAUDE.md`") | an update line each; D-63's line is history and stays | Manager · Kit 1.6 |
| forge `CLAUDE.md` (removed), `AGENTS.md` (section 6) | proposed in phase 2's report; changed only on Alex's yes, quoted | Alex |
| each repo's `CLAUDE.md`, `AGENTS.md`; sampo-3d's `rust.md` and its link | section 6 and 7, in that repo's session | Alex's files, each repo's session; forge-ios's with [h3ckman/forge-ios#439](https://github.com/h3ckman/forge-ios/issues/439) (Manager · Forge) |
| each repo's `.claude/` and `.agents/` kit copies, `.claude/kit.json` | written by the release only | the Kit release workflow |
| `~/.claude/CLAUDE.md`, `~/.agents/AGENTS.md` | nothing: the guide counts `~/.claude/CLAUDE.md` as loading "alongside `AGENTS.md`", and nothing under `.agents/` is read, so his file keeps importing his rules | Alex |

Left alone: plans in `docs/plans/` other than this one, `docs/research/` and `docs/reports/`, which record what was true when written; `tools/claude/hooks/guard-bash.sh` and `agent-guard.sh`; `.github/`.

**The changelog line** (minor), for Manager · Kit 1.6: `- **AGENTS.md is the one instructions file** (minor; [forge#386](https://github.com/h3ckman/forge/issues/386)): a release writes the kit's rules to .agents/rules/ and makes each .claude/rules/ copy a link to it, and the kit check fails on a missing or wrong link; session-start warns, to the session and to you, when Claude Code is older than 2.1.281 or something stops AGENTS.md loading in a repo without CLAUDE.md. Nothing to do for the kit to work; each repo removes its CLAUDE.md in its own PR during the 1.6 rollout. On Windows, turn on core.symlinks.`

## Steps, in order
| # | Step | Issue | State |
|---|---|---|---|
| 1 | This spec, agreed by Manager · Kit 1.6 and Alex's answers below | forge#386 | in progress |
| 2 | Failing tests: `test.sh` (section 8a) and `tools/docs/tests/`, committed, after Engineer · Rules and skills and Engineer · Licenses merge | forge#386 | not started |
| 3 | `sync-check.sh`, `check.sh`, `session-start.sh`, the docs check, until the tests pass | forge#386 | not started |
| 4 | Templates, DOC-14, skills, agents, `coordinating-sessions.md`, the guide | forge#386 | not started |
| 5 | The pilot: 8a in CI, 8b with Alex; evidence in the PR | forge#386 | not started |
| 6 | Kit 1.6.0 released (Manager · Kit 1.6) | forge#378 | not started |
| 7 | forge-android's `CLAUDE.md` removal, then the other repos (8c) | forge#386, forge-ios#439 | not started |
| 8 | sampo-3d's Rust path rule | forge#386 | not started |

## How we'll know it's done
- `./tools/claude/test.sh`, `python3 -m unittest discover tools/docs/tests`, `./scripts/check.sh` and `python3 tools/docs/check.py . --strict` pass, with section 8a's cases among them.
- Alex's sessions A, B and C show what section 8b says.
- In every kit repo: `git ls-tree origin/main .claude/rules/` shows each kit rule as `120000`, `.agents/rules/` holds them, and there's no `CLAUDE.md` once its removal PR merges.

## Non-goals
- **Moving the kit's source** out of `tools/claude/rules/`, or its skills, agents and hooks out of `.claude/`: other agents read skills as plain step lists already, and a move would make every path in the kit change.
- **Other agents' own folders** (`.cursor/rules/`, `.github/copilot-instructions.md` and the like): `AGENTS.md` names `.agents/rules/`, which is enough to find them.
- **Running the hooks on Windows,** or a Windows CI: section 4 makes a Windows clone fail loudly; making the kit work there is its own issue if a contributor needs it.
- **A docs check that fails on any `CLAUDE.md`:** that would fail docs that pass today, which makes a release major. Once the last repo's removal PR merges, a follow-up issue (opened in phase 2) turns `front-door` into a warning on any `CLAUDE.md`.
- **Alex's user-level files:** unchanged (section 9).

## Decisions for Alex
1. **The version.** (a) 1.6.0: the release moves the files itself and no repo has to act; a Windows clone, if one exists, turns on `core.symlinks` (section 1). (b) 2.0.0, treating the Windows case as "a repo has to act". Recommendation: (a). If you don't answer: (a), as Manager · Forge ruled on [h3ckman/forge#378](https://github.com/h3ckman/forge/issues/378).
2. **The backstop line** for what the hook can't see (`/plugin` turning the reader off, the first session after an upgrade): (a) one line in every session of a repo that relies on `AGENTS.md`, about 40 tokens, asking Claude to read `AGENTS.md` if its text isn't in context; (b) no line, the gap named in the guide. Recommendation: (a), since "a loud warning, never a silent gap" is the issue's ask. If you don't answer: (a).
3. **The hook reads one key of `~/.claude/settings.json`** (and the managed settings): the Project instructions value, read-only with `jq`, to warn when it's `claude-md` or `managed-only`. It already reads `~/.claude/kit-install.json`. (a) yes; (b) no, and the guide names the setting as a gap. Recommendation: (a). If you don't answer: (b), since it's your file.
4. **Your fresh-session check** (section 8b): sixteen commands and three short sessions once phase 2 is pushed, about 15 minutes. Recommendation: yes; without it, `paths:` rules through the links and `AGENTS.md` in a worktree stay proven only by forge-ios's rulebooks and the guide.
