# The prompt audit: what Forge sessions load, and Haiku for the simple roles

_2026-12-23 ([h3ckman/forge#354](https://github.com/h3ckman/forge/issues/354)). Frozen report: not updated after today. Its corrections are folded into the kept-current docs and decisions once; this file stays as the record of why._

## Verdict
The kit's rules agree with each other and are identical in all three repos (each pins kit 1.5.0; every rule's blob matches forge's `tools/claude/rules/`). The waste is elsewhere: forge-ios loads about 97 KB of rulebooks (about 24,000 tokens) the moment a session reads a screen's Swift file, forge loads its whole docs map in every session, and the skills that parents run restate much of the rules. Each repo's `CLAUDE.md` carries facts from before the kit releases (links, `install.sh`, `sync-check.sh`) that are no longer true. Haiku isn't served to this account: a `model: haiku` dispatch ran on Opus without an error, so every role agent stays on Opus.

Scope: each repo's `CLAUDE.md`, `AGENTS.md` and `.claude/rules/` at `origin/main` (forge at `origin/feat/kit-1.6`, `0dc1f58`), forge-ios's linked `docs/conventions/*.md`, and the kit's `tools/claude/rules/`, `skills/` and `agents/`. Alex's user-level files and the Claude app's own system prompt are left out. Tokens are bytes ÷ 4, an estimate.

## What a session loads
| What | Bytes | ≈ tokens | When |
|---|---|---|---|
| The kit's seven unscoped rules | 28,289 (27,594 after this branch) | 7,100 (6,900) | every session, every repo |
| — of which `sandbox-and-commands.md` | 11,677 (10,923) | 2,900 (2,700) | every session; its Xcode lane alone is 3,089 bytes |
| Skill and agent descriptions (kit) | 3,763 | 940 | every session |
| `engineering.md` | 2,841 | 710 | on reading source or manifests |
| forge `CLAUDE.md` + `AGENTS.md` + `docs/README.md` | 17,335 | 4,300 | every forge session; one table row of `docs/README.md` (research) is 2,576 bytes |
| forge-ios `CLAUDE.md` + `AGENTS.md` | 5,134 | 1,300 | every forge-ios session |
| forge-ios rulebooks matched by a file in `App/Sources/` | 97,599 | 24,400 | on reading one such file (ten of eleven rulebooks match) |
| sampo-3d `CLAUDE.md` + `AGENTS.md` | 4,521 | 1,100 | every sampo-3d session |
| A `general-purpose` subagent's one-line answer | 143,801 tokens used | | per dispatch (the role agents' narrow tool lists: 31,465 for the same kind of answer) |

So a forge session starts at about 12,000 tokens of Forge instructions, a forge-ios session at about 9,000 and then about 34,000 once it touches a screen, a sampo-3d session at about 9,000.

## Findings
**Overlaps** (one fact in two places):
1. `sandbox-and-commands.md`, "Who refuses what", listed `guard-bash`'s checks a second time; the guide's hook table is their home, and each refusal names its fix (verified: `tools/claude/hooks/guard-bash.sh`'s messages). Fixed.
2. `sandbox-and-commands.md`, "Library docs", restated the `docs-lookup` skill's limits and sources. Fixed: the rule keeps the trigger and the privacy line.
3. `track-work` step 9 restated the docs pass of `plan-and-docs-passes.md`, with a different command. Fixed: a pointer.
4. `start-child` and `child-handback` restate many rules (about 19 passages, ~5 KB): the limits table, the status words, the naming, refresh points, the worktree checks, the merge command, the PR list, `finish-worktree.sh`, builds in the background (verified by a researcher subagent at `file:line`). Not this branch's files: listed for the next wave below.
5. `engineering.md` and the "How I want code built" part of Alex's user-level rules say the same twelve things nearly word for word; both load when a session reads source (inferred from what this session loaded, not by reading Alex's files). Proposal 6.
6. forge-ios's and sampo-3d's `CLAUDE.md` restate the plain-command rule for `xcodebuild`, `swift` and `cargo` that `sandbox-and-commands.md` holds. Proposals 3 and 4.
7. The three `AGENTS.md` files repeat the hard constraints (no attribution, nothing secret) that Alex's user-level rules also hold. Kept: `AGENTS.md` is read by agents that load nothing else.

**Contradictions:**
1. `plan-and-docs-passes.md` and `track-work` ran forge's live docs check (`~/Development/forge/tools/docs/check.py`) in every repo, while the kit releases decision (D-66) says nothing a repo runs reads forge live and each repo carries its pinned copy in `scripts/docs-check/` (verified: `tools/claude/check.sh`, the `docs` step). Fixed: the pinned copy, or forge's source in forge.
2. `coordinating-sessions.md` said a child stays open "until the director's word"; `child-handback` and `start-child` have the child's own parent archive it, after the director's word. Fixed: "until your parent's word".
3. `coordinating-sessions.md` says a reviewer "posts" its entry, while the `reviewer` agent can't run `gh` and returns it; and `reviewer.md` and `child-handback` post with `--body "…"`, while `files-and-output.md` puts every body in a file. Not fixed: the rule is at its 3,596-byte cap, and the other two files are the next wave's.
4. `coordinating-sessions.md` says an engineer self-reviews; `engineer.md` (the agent) has no self-review step, only the session template does. Next wave (`engineer.md`'s body).
5. `engineer.md` lists `Grep, Glob` and says an agent with Bash gets neither. This audit's `researcher` (no Bash) did use Grep and Glob, so the researcher's list is right; whether an agent with Bash gets them is unconfirmed. Next wave.

**Stale facts** (each checked against today's files):
1. The guide said forge's `.claude/` holds links until `kit-v1.0.0`; forge pins kit 1.5.0 and its `.claude/rules/` are files (`git ls-tree`, mode 100644). Fixed.
2. The guide's role-agents line said only that no Sonnet model was enabled (2026-12-19). Fixed with the Haiku result.
3. `track-work` named `h3ckman/OrcaSlicer`; the repo is `h3ckman/OrcaCore` (`gh repo view`), and `tools/github/family.json` knows forge-business too. Fixed.
4. forge `CLAUDE.md` lines 8, 10 and 11: rules "linked from `.claude/rules/` and installed in `~/.claude/rules/`" (they're copies at the pin), changes "do nothing until Alex installs them" (they reach the repos by a kit release), and four of the seven skills. Proposal 1.
5. forge-ios `CLAUDE.md` lines 8 and 13, sampo-3d `CLAUDE.md` lines 7 and 9: rules "synced … by `sync-check.sh`" (a kit release writes them), `~/.claude/rules/` copies that "load too", and incomplete skill lists. Proposals 3 and 4.
6. The guide's "Until the switch-over" paragraphs (in "The layers") still say a session loads the rules twice. This session loaded them once, from its worktree's `.claude/rules/`, and none from `~/.claude/rules/`; whether the switch-over ran isn't recorded anywhere in forge. Proposal 7.
7. Checked and still true: the rules' size caps in `test.sh` (59 lines, 30 lines, 3,596 bytes), the seven always-loaded rules, `guard-bash`'s fifteen generic checks, every path and decision the start-child and child-handback skills name, the `code-review` skill (built into Claude Code), forge#277's comment L1.

## Haiku
Two dispatches, both with the Agent tool's `model: haiku`: the `researcher` agent answered a question about `researcher.md` correctly and reported running as `claude-opus-5-5`; a `general-purpose` agent quoted its system prompt: "You are powered by the model claude-opus-5-5." The override reached neither, and nothing said so. This session runs in the desktop app with a third-party provider, whose deployments decide the models; Haiku isn't among them today. Every role agent stays on `model: opus`, and the guide says why and when to re-test ([the note](https://github.com/h3ckman/forge/issues/354#issuecomment-8008532720)).

## What to change
**Fixed in this branch** (kit files): overlaps 1–3, contradictions 1–2, stale facts 1–3. **Left for the next wave** (files another engineer owns): overlap 4 and contradictions 3–5, in `start-child`, `child-handback`, `engineer.md`, `reviewer.md` and `coordinating-sessions.md`.

**Proposals for Alex** (files a session doesn't edit: `CLAUDE.md`, `AGENTS.md`, each repo's own files). Each gives the file, the lines and the text:

1. **forge `CLAUDE.md`, lines 8, 10 and 11:** stale since the kit releases. Replace them with:
   - `- **Session rules are the kit's:** \`tools/claude/rules/\`, written into \`.claude/rules/\` here and in every repo by a kit release (D-66): worktrees, branches and pull requests; commands in the sandbox; plan and docs passes; coordinating sessions; CI; dependencies; and \`engineering.md\` when a session reads code ([\`docs/guides/claude-config.md\`](docs/guides/claude-config.md)).`
   - `- **Changes to \`tools/claude/\`** reach sessions only in a kit release; test them with \`./tools/claude/test.sh\`.`
   - `- **Skills:** \`kickoff\` (forge's own), and the kit's \`track-work\` (with \`tools/github/track.py\`), \`start-child\`, \`child-handback\`, \`merge-slice\`, \`docs-lookup\` and \`kit-release\`.`

   Recommendation: yes. If not answered, sessions keep reading that rules are links and that `install.sh` ships them.
2. **forge `CLAUDE.md`, line 4 (`@docs/README.md`):** loads the 7.8 KB docs map (about 1,900 tokens) into every forge session; `AGENTS.md` "Start here" and the `kickoff` skill (its step 1) already read it. Options: (a) drop the line, saving 1,900 tokens a session; (b) keep it, and move the research table's one 2,576-byte row into `docs/research/README.md`, saving about 600. Recommendation: (a). If not answered, nothing breaks; the cost stays.
3. **forge-ios `CLAUDE.md`:** line 8, replace with `- **Session rules are forge's kit:** this repo's \`.claude/rules/\`, written by a kit release (forge D-66). Track work with the \`track-work\` skill and forge's \`tools/github/track.py\`.`; line 10, replace with `- **Builds:** \`xcodebuild\` and \`swift\` as plain commands, pointed at paths and run from your own worktree (\`sandbox-and-commands.md\`), with \`-quiet\` or \`-resultBundlePath\`.`; line 13, replace with `- **Skills:** the kit's (\`track-work\`, \`start-child\`, \`child-handback\`, \`merge-slice\`, \`docs-lookup\`, \`kit-release\`) and this repo's \`mockups\`.` Recommendation: yes, in forge-ios's own session and PR.
4. **sampo-3d `CLAUDE.md`:** line 7, replace with `- **Session rules are forge's kit:** this repo's \`.claude/rules/\`, written by a kit release (forge D-66). Track work with the \`track-work\` skill and forge's \`tools/github/track.py\`.`; line 8, replace with `- **Builds:** \`swift\`, \`xcodebuild\` and \`cargo\` as plain commands, pointed at paths and run from your own worktree (\`sandbox-and-commands.md\`), such as \`cargo test --manifest-path <path>/rust/Cargo.toml\`.`; line 9, replace with `- **Skills:** the kit's (\`track-work\`, \`start-child\`, \`child-handback\`, \`merge-slice\`, \`docs-lookup\`, \`kit-release\`).` Also: sampo-3d's `docs/conventions/rust.md` (the Rust bar, `RUST-n`) never loads by itself; give it a `paths: ["rust/**"]` frontmatter and a `.claude/rules/rust.md` link, as forge-ios does for its rulebooks. Recommendation: yes, in sampo-3d's own session and PR.
5. **forge-ios's rulebooks** (`docs/conventions/*.md`, loaded through `.claude/rules/` links): reading one file under `App/Sources/` loads ten of the eleven, 97,599 bytes, about 24,400 tokens, mostly examples. Options: (a) each rulebook splits into a short path rule (its numbered rules, one line each, perhaps 15–20 KB in all) and the reference doc it links, read when needed; (b) narrow each rulebook's `paths:` so a view file loads the UI books and not all ten; (c) leave it. Recommendation: (a), as one forge-ios issue and PR, measured before and after. If not answered, a forge-ios session that touches a screen keeps spending about a fifth of a usual context window on rulebooks.
6. **`engineering.md` and Alex's user-level "How I want code built":** the same twelve rules, both loaded when a session reads code (about 700 tokens twice). Options: (a) keep both, since the kit must stand alone for anyone who clones forge, and Alex's rules cover his other projects; (b) Alex's user-level section shrinks to "In a repo with an engineering rule, that rule is this section", which still loads but is short. Recommendation: (a); this audit doesn't read Alex's files, so it can't size (b).
7. **The switch-over:** forge records no date for `install.sh --switch-over`, and the guide's "The layers" still says a session loads the rules twice until it runs. This session loaded them once, from the worktree. Alex runs `~/Development/forge/tools/claude/install.sh --check` and says whether `~/.claude/rules/` still holds kit rules; if not, the next holder of `docs/guides/claude-config.md` drops the "Until the switch-over" sentences and records the date. Recommendation: yes; if not answered, the guide keeps describing a double load that this session didn't see.

**Issues to open** (kit, next wave or later):
- `start-child` and `child-handback` restate about 5 KB of rules (overlap 4): pointers instead, keeping each skill's own steps (Engineer · Rules and skills).
- Review bodies through `--body-file` in `reviewer.md` and `child-handback`; "returns or posts" in the Roles table once `coordinating-sessions.md` has room; `engineer.md`'s self-review and its Grep and Glob sentence (contradictions 3–5).
- The Xcode lane: 3,089 bytes of `sandbox-and-commands.md`, loaded in every repo but used only in interactive Apple-repo sessions. Moving it to a path rule or a skill would stop it loading for a session that opens Xcode before reading a file, so it needs a design that keeps the protection.
- `test.sh` caps every rule at 59 lines, but lines are long: `sandbox-and-commands.md` is 56 lines and 10.9 KB. A byte cap per rule would hold the size this audit measures.
