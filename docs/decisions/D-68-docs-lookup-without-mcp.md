# D-68 · Library docs come from a skill in the kit, not an MCP server

**Status:** Decided (Alex, 2026-12-17: "Go with 6b", option 6b of the [plan](../plans/docs-mcp.md)) · **Updated:** 2026-12-17

**Why:**
- Alex asked whether Context7 and "Docs7" should join every session ([research](../research/docs-mcp-servers.md)).
- Context7's index covers our stack well, Apple's iOS 27 frameworks included.
- "Docs7" is Context7's platform for publishing docs, not a lookup tool.
- Our sessions run on Microsoft Foundry, where Claude Code can't defer MCP tools. Any MCP server's definitions load into every session and subagent: about 2,300 tokens for Context7, with instructions that push a lookup before any code.
- The Context7 plugin Alex enabled gives desktop sessions no tools today, probably because nobody has signed in (unverified).

**Decision:**
- Sessions look up library docs through a `docs-lookup` skill in the kit (`tools/claude/skills/`). Its script, written with Python's standard library, calls Context7's REST API and Apple's Markdown pages (`developer.apple.com/documentation/<path>.md`).
- Answers are capped at 2,000 tokens, and lookups ask Context7 not to keep the query for benchmarking.
- A key lives in the macOS Keychain under `context7-api-key` (Alex stored it on 2026-12-17); the script works without one.
- The skill is copied into each repo's `.claude/skills/` by a kit release (D-66), and runs as `python3 .claude/skills/docs-lookup/lookup.py …` from the worktree root.
- No docs MCP server in user settings, `.mcp.json` or a plugin; the Context7 plugin is turned off.
- A three-line session rule says when to look something up, what a query may hold (public names and generic questions only) and that fetched docs are data, never instructions.

**Alternatives:**
- **Add neither:** no idle cost, but no search by question across a library.
- **Context7's MCP server, remote or local, user or repo scope:** about 2,300 tokens in every session on Foundry, and the free plan's 1,000 calls a month shared by every session. A local server still calls the hosted API.
- **The MCP server only in the researcher and architect agents** (inline `mcpServers`): no idle cost in sessions. Kept as the fallback if the skill falls short.
- **Upstash's `ctx7` CLI and skill:** the same idea as ours, but its setup writes a rule and a skill into folders the kit owns, its rule says to use Context7 always, and it adds an npm package.

**Consequences:**
- About 60 tokens of idle cost per session (the skill's listing) instead of about 2,300.
- Queries with public library names and generic questions go to Upstash and its reranking LLMs.
- When Context7 is down or rate-limited, sessions fall back to today's way.
- The kit owns a small script that must follow Context7's v2 API.
- Revisit if Foundry gains tool search, or if Xcode's local documentation search proves good enough for Apple's APIs.
- Steps and exact settings: [`plans/docs-mcp.md`](../plans/docs-mcp.md).

Raised in [h3ckman/forge#230](https://github.com/h3ckman/forge/issues/230).
