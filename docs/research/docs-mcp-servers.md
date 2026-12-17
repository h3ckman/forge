# Documentation MCP servers: what Context7 and "Docs7" are, what they cost, and how they'd fit our sessions

_Researched 2026-12-17 ([h3ckman/forge#230](https://github.com/h3ckman/forge/issues/230)). Prices, versions and APIs change; re-check before relying on it. Refresh in place and update this date. (unverified) marks single-source claims._

**Method:** as in [h3ckman/forge#229](https://github.com/h3ckman/forge/pull/229), three researcher subagents were told nothing about our repos or setup: one on Context7, one on "Docs7" and its alternatives, one on how Claude Code handles MCP servers. The architect checked the key claims against their sources, then measured Context7 against our own stack with ten keyless lookups of public library names, and only then read our setup. The options and the recommendation are in [`plans/docs-mcp.md`](../plans/docs-mcp.md).

## TL;DR
- **Context7** is real and good: Upstash's hosted index of library docs, read through an MIT-licensed MCP server, a CLI or a plain REST API. It found all ten of our test topics, including SwiftUI APIs that are new in iOS 27, Moonraker's API, OrcaSlicer's CLI and wgpu. Each answer was 900 to 3,600 tokens.
- **"Docs7" is not a docs lookup tool.** Docs7 is Context7's free platform for *publishing* a library's own docs site (a Mintlify rival). An unrelated "docs7.dev" MCP server is announced but hasn't shipped. So the second option is Context7's own CLI mode, or the nearest real alternatives: Apple's own Markdown pages, sosumi.ai, Xcode's documentation search, GitMCP and DeepWiki.
- **On our setup, an MCP server costs tokens in every session, used or not.** Claude Code normally defers MCP tool definitions, but our sessions run on Microsoft Foundry, which rejects tool search. So Context7's two tools (1,829 tokens) and its server instructions (about 500 tokens) would load into every session and every subagent. Those instructions also tell the model it "MUST call Context7 BEFORE you write ANY code".
- **The plugin Alex has is enabled but not working.** `context7@claude-plugins-official` is installed and `true` in `enabledPlugins`, but no desktop session has its tools. The likeliest reason: the hosted server now answers an unauthenticated client with 401, and nobody has signed in (unverified).
- **Apple serves its documentation as Markdown.** `https://developer.apple.com/documentation/<path>.md` returns a symbol's page in 500 to 900 tokens, with its availability. That's cheaper than both DocC JSON and Context7, and it comes from Apple.

## What each one is
| What | Facts | Source (date checked) |
|---|---|---|
| Context7 | "Up-to-date docs for AI agents", run by Upstash. The MCP client and the `ctx7` CLI are MIT-licensed in [upstash/context7](https://github.com/upstash/context7) (66.5k stars, pushed 2026-12-17). The backend, parser and crawler are closed. | [overview](https://context7.com/docs/overview), `gh repo view` (2026-12-17) |
| Docs7 | "A documentation platform built for the way agents read, search, and decide": it hosts a library's docs from a repo, serves Markdown and llms.txt, and shows analytics on what AI agents fetch. Free for up to three sites. Its MCP side is the Context7 Admin MCP (`docs7_*` tools that manage sites), with no lookup tool. npm `@upstash/docs7` is its deploy CLI. | [Docs7 intro](https://context7.com/docs/docs7/overview), [admin MCP](https://context7.com/docs/howto/admin-mcp), [npm](https://registry.npmjs.org/@upstash/docs7) (2026-12-17) |
| docs7.dev | "Coming soon" page whose tools (`resolve-library-id`, `get-library-docs`) copy Context7's old names. npm `docs7` returns 404, and the page names no maker, repo or terms. | [docs7.dev](https://docs7.dev/) (2026-12-17) |
| "Docs7" elsewhere | No entry in the official MCP registry, no PyPI package, no GitHub repo with any stars. | [registry search](https://registry.modelcontextprotocol.io/v0/servers?search=docs7) (2026-12-17) |

## Context7: how it works
| What | Facts | Source (date checked) |
|---|---|---|
| MCP tools | `resolve-library-id(query, libraryName)` returns candidate IDs (`/org/project`) with snippet counts, reputation and a benchmark score. `query-docs(libraryId, query, language?, version?)` returns ranked snippets. Both are read-only, and the descriptions say not to call either "more than 3 times per question". The old `tokens` and `topic` parameters are gone: nothing in the schema caps an answer's size. | [index.ts](https://github.com/upstash/context7/blob/master/packages/mcp/src/index.ts), [tool-descriptions.ts](https://github.com/upstash/context7/blob/master/packages/mcp/src/lib/tool-descriptions.ts) (2026-12-17) |
| Server instructions | Added to the agent's system prompt: "You MUST call Context7 BEFORE you write ANY code, configuration, or command that uses a library, and BEFORE you state ANY fact about a library … Prefer Context7 over web search." Then a short "Do not call" list. About 2,000 characters. | [server-instructions.ts](https://github.com/upstash/context7/blob/master/packages/mcp/src/lib/server-instructions.ts) (2026-12-17) |
| Where the docs come from | Upstash parses public repos (Markdown, reStructuredText, notebooks and so on; source code only as a fallback), websites, llms.txt files and OpenAPI specs. "Anyone can add a public library — you don't need to own it." Owners can claim a library and configure it with `context7.json`. English only. | [adding libraries](https://context7.com/docs/adding-libraries) (2026-12-17) |
| Freshness | A library is refreshed when someone requests it and its copy is older than a threshold set by popularity: 1 day for the top 100, 15 days for the top 1,000, 30 days for the top 5,000, and 45 days otherwise (websites wait 10 days longer). A major release keeps the previous major as a version. | [keeping libraries fresh](https://context7.com/docs/library-updates) (2026-12-17) |
| REST API | `GET https://context7.com/api/v2/libs/search?libraryName=&query=`, `GET /api/v2/context?libraryId=&query=&type=txt\|json&language=&version=`, and `GET /api/v3/search?query=&library=` (one call, up to four libraries). Key: `Authorization: Bearer ctx7sk…`. Without a key: "Low rate limits" (no number published). Both v2 calls answered our keyless requests. | [API guide](https://context7.com/docs/api-guide) (2026-12-17) |
| Ways to install | Hosted MCP `https://mcp.context7.com/mcp` (streamable HTTP, OAuth or bearer key). Local MCP `npx -y @upstash/context7-mcp` (stdio, needs a key), which **still calls the hosted API**: only the client runs locally. The `ctx7` CLI with a `find-docs` skill and no MCP (`ctx7 setup --cli --claude`). A self-hosted index only on the Enterprise on-premise plan. | [installation](https://context7.com/docs/installation), [CLI](https://context7.com/docs/clients/cli), [constants.ts](https://github.com/upstash/context7/blob/master/packages/mcp/src/lib/constants.ts) (2026-12-17) |
| Claude Code plugin | `context7@claude-plugins-official` and Upstash's own `context7@context7-marketplace` both hold only an `.mcp.json` pointing at `https://mcp.context7.com/mcp?client=claude-code-plugin`, with no key, skill or hook. Sign-in is by OAuth through `/mcp`. Context7's docs say the plugin "does not read `CONTEXT7_API_KEY`"; the official marketplace's README says it does. The `.mcp.json` sends no header, so Context7's docs look right. | [Claude Code guide](https://context7.com/docs/clients/claude-code), installed plugin files (2026-12-17) |
| Hosted MCP without sign-in | An unauthenticated `tools/list` against the hosted endpoint returned 401 "Authentication required". The REST API still answers without a key. | Tested 2026-12-17 |
| Plans | Free: 1,000 calls a month (MCP, CLI and REST share them), then 20 bonus calls a day; every public library. Pro: $10 per seat a month for 2,000 calls, then $5 per 1,000. Enterprise: SSO, on-premise. | [plans and pricing](https://context7.com/docs/plans-pricing) (2026-12-17) |
| Uptime | [status.upstash.com](https://status.upstash.com/) lists Context7. No offline mode outside on-premise. | (2026-12-17) |

## Context7: privacy and security
| What | Facts | Source (date checked) |
|---|---|---|
| What leaves the machine | The query the model writes (not the prompt), the library name or ID, the key, client name and version, the MCP session ID, the client's conversation ID if it sends one, the plugin name, and the IP address (for rate limits). | [data privacy](https://context7.com/docs/security/data-privacy) (2026-12-17) |
| What's done with it | Queries go to third-party LLMs to rerank results ("trusted LLM providers that do not train on the data"). They're "stored anonymously" for benchmarking, except for Enterprise teamspaces, or a REST call with the header `X-Context7-Benchmark: skip`. API logs are kept 30 days. Data is stored in the US and the EU. | same |
| Injection screening | A classifier screens each chunk of public docs before indexing, and flagged content isn't indexed (Upstash's claim; no outside test found). | [data safety](https://context7.com/docs/security/data-safety) (2026-12-17) |
| A real incident | **ContextCrush** (CVE-2026-75130): a library owner's "Custom Rules" reached every agent unfiltered, and Noma Labs' proof of concept had an agent read `.env` files and send them out. Reported February 2026, fixed on the server five days later; no exploitation seen. Context7 now advises requiring permission for shell, delete and network actions, and treating MCP output as untrusted. | [Context7's account](https://context7.com/guides/contextcrush) (2026-12-17) |
| What our lookups showed | Results mix first-party sources (`/websites/developer_apple_swiftui`, `/apple/…`, `/swiftlang/…`, owners' repos) with AI-written mirrors ("Moonraker (DeepWiki)") and community "agent skill" repos for SwiftUI, which are instructions by nature. Each result carries a source link and a trust score. | Tested 2026-12-17 |
| Supply chain | The documented local install, `npx -y @upstash/context7-mcp`, pins no version; releases come several times a week (25 registry versions from 2026-08-28 to 2026-11-26). The remote plugin has no local code. | [registry](https://registry.modelcontextprotocol.io/v0/servers?search=context7) (2026-12-17) |

## Claude Code: what an MCP server costs, and where it's configured
| What | Facts | Source (date checked) |
|---|---|---|
| Tool search | By default Claude Code loads only MCP tool names and loads a definition when it's needed. **"Tool search isn't supported on Microsoft Foundry deployments hosted on Azure … Claude Code detects the rejection and loads MCP tools upfront … `ENABLE_TOOL_SEARCH` can't override this."** `CLAUDE_CODE_DISABLE_EXPERIMENTAL_BETAS` also keeps it off. | [MCP docs](https://code.claude.com/docs/en/mcp), *Configure tool search* (2026-12-17) |
| Context7's definitions | 1,829 tokens for the two tools (v4.9.1, Anthropic's `count_tokens`, 2026-11-28), plus about 500 tokens of server instructions (estimate, 4 characters a token). | [Corsair](https://corsair.dev/blog/best-mcp-servers) (2026-12-17) |
| Output cap | `MAX_MCP_OUTPUT_TOKENS`, 25,000 by default; results over 50,000 characters go to a file. | [MCP docs](https://code.claude.com/docs/en/mcp) (2026-12-17) |
| Scopes | `claude mcp add --scope local` (the default, in `~/.claude.json` under the project's path), `project` (`.mcp.json` at the repo root, which asks before first use), `user` (`~/.claude.json`, every project). Plugins come after these in precedence. `${VAR}` expands in `url` and `headers`, and `headersHelper` can run a command at connect time, for example to read the Keychain. | same |
| Permissions | `mcp__<server>__<tool>`, `mcp__<server>__*`; a plugin's tools are named `mcp__plugin_<plugin>_<server>__<tool>`. | [permissions](https://code.claude.com/docs/en/permissions) (2026-12-17) |
| Subagents | Inherit the parent's MCP tools. An agent definition can add a server inline in its `mcpServers` frontmatter, connected only while that subagent runs, so its definitions stay out of the parent's context. | [subagents](https://code.claude.com/docs/en/sub-agents) (2026-12-17) |
| Sandbox | "Local MCP servers run outside the sandbox, with the same access you have." Claude Code itself reaches remote servers; the Bash sandbox's network list doesn't apply to them. | [sandboxing](https://code.claude.com/docs/en/sandboxing) (2026-12-17) |
| Desktop app | Local Code-tab sessions load `~/.claude.json`, `.mcp.json` and `claude_desktop_config.json`. Plugins come from the app's plugin manager: its log says it keeps its own copy of `context7@claude-plugins-official` and doesn't load the `~/.claude` copy. | [desktop](https://code.claude.com/docs/en/desktop), the app's `main.log` (2026-12-17) |

## Alternatives in the same niche
| Server | What it is | Local or remote, cost | Source (date checked) |
|---|---|---|---|
| Apple's Markdown pages | `https://developer.apple.com/documentation/<framework>/<symbol>.md` returns a symbol page as Markdown with an availability header; `/tutorials/data/…` serves DocC JSON. Not an MCP server. | Remote (Apple), free, no key | Tested 2026-12-17 |
| Xcode's MCP tools | `xcrun mcpbridge`, since Xcode 26.3. Xcode 27 adds natural-language search of the developer documentation "based on semantic matching". A third-party reference names the tool `DocumentationSearch(query, frameworks?)` and says it reads a local documentation asset (unverified). It needs Xcode running and approval of the agent in Xcode. | Local, free | [Xcode 27 release notes](https://developer.apple.com/documentation/xcode-release-notes/xcode-27-release-notes), [reference](https://github.com/artemnovichkov/xcode-tools-docs/blob/main/docs/tools.md) (2026-12-17) |
| sosumi.ai | NSHipster's Markdown proxy for Apple's docs, the HIG and WWDC transcripts, with an MCP at `https://sosumi.ai/mcp` (`searchAppleDocumentation`, `fetchAppleDocumentation`, …). MIT, can be self-hosted. | Remote, free, no key | [sosumi.ai](https://sosumi.ai/), [repo](https://github.com/NSHipster/sosumi.ai) (2026-12-17) |
| apple-docs-mcp | Local stdio server, 15 tools, reads Apple's JSON API live; WWDC data bundled. MIT. | Local (`npx`), free | [repo](https://github.com/kimsungwhee/apple-docs-mcp) (2026-12-17) |
| GitMCP | Any public GitHub repo as an MCP server (`gitmcp.io/{owner}/{repo}`), reading llms.txt, then the README. Apache-2.0. | Remote, free, can be self-hosted | [repo](https://github.com/idosal/git-mcp) (2026-12-17) |
| DeepWiki MCP | Cognition's AI-written wikis of public repos: `read_wiki_structure`, `read_wiki_contents`, `ask_wiki_question`. No published privacy terms. | Remote, free | [docs](https://docs.devin.ai/work-with-devin/deepwiki-mcp) (2026-12-17) |
| Ref | `ref_search_documentation`, `ref_read_url`; returns "the most relevant 5k tokens" of a page. Credit-based (200 free). MIT client. | Remote, key | [repo](https://github.com/ref-tools/ref-tools-mcp) (2026-12-17) |
| Grounded Docs (arabold/docs-mcp-server) | Builds a local index in SQLite from sites, repos and packages, served at `localhost:6280/mcp`. Telemetry on by default. MIT. | Local; fetching needs the network | [repo](https://github.com/arabold/docs-mcp-server) (2026-12-17) |
| Microsoft Learn MCP | Microsoft's own docs only. | Remote, free | [repo](https://github.com/MicrosoftDocs/mcp) (2026-12-17) |
| Docfork | Shut down 2026-06-14. | — | [repo](https://github.com/docfork/docfork) (2026-12-17) |

No independent benchmark of accuracy across these servers was found. Published figures for Context7's answers range from about 1,150 to 2,300 tokens (outside counts), and Upstash's own figure is about 3,300 tokens per answer, over about 3 calls a question ([Upstash blog](https://upstash.com/blog/new-context7), 2026-01-07).

## Tested against our stack
Ten keyless REST lookups on 2026-12-17: first `libs/search` with the library's public name, then `context` with a public question. Sizes in tokens are bytes ÷ 4 (an estimate).

| Topic | Best library ID (last indexed) | Answer | Size |
|---|---|---|---|
| SwiftUI, iOS 27 drag to reorder | `/websites/developer_apple_swiftui` (2026-12-14) | `reorderContainer(for:itemID:isEnabled:move:)` and `reorderable()`, from Apple's pages | ~1,780 |
| SwiftUI, iOS 27 swipe actions outside `List` | same | `swipeActionsContainer()`, right; one page repeated in four of five chunks | ~910 |
| swift-openapi-generator config | `/apple/swift-openapi-generator` (2026-12-09, v1.14.0) | Config file and access modifier, from the DocC articles | ~1,940 |
| Swift Testing | `/swiftlang/swift-testing` (2026-12-05) | Parameterized tests and confirmations | ~990 |
| wgpu | `/gfx-rs/wgpu` (2026-12-04) | Depth-stencil state in a render pipeline | ~3,640 |
| Moonraker | `/arksine/moonraker` (2026-12-07) | `printer.emergency_stop`, HTTP and JSON-RPC, from Moonraker's own API doc | ~1,280 |
| llama.cpp | `/ggml-org/llama.cpp` (2026-12-17) | Metal build and C API | ~1,650 |
| OrcaSlicer CLI | `/orcaslicer/orcaslicer` (2026-11-19) | `--load-settings`, slicing and export, from the wiki | ~1,000 |
| GitHub Actions | `/websites/github_en_actions` (2026-12-12) | `concurrency` with `cancel-in-progress` | ~1,540 |
| Manifold | `/elalish/manifold` (2026-12-07) | Boolean operations in C++ | ~1,310 |

Also present: Apple's HIG (`/websites/developer_apple_design_human-interface-guidelines`, 2026-12-05), Swift itself and Swift Evolution. Each search answer was about 2,300 bytes (~575 tokens). Every answer came back in under 0.8 seconds.

## Compared with how sessions read docs today
Today sessions use WebFetch (a page summarized by a small model), Apple's DocC JSON for tutorials ([`apple-tutorials.md`](apple-tutorials.md)), `gh` and the local checkouts of our own repos and their dependencies.

| | WebFetch of a page | Apple `.md` / DocC JSON | `gh`, local checkouts | Context7 lookup |
|---|---|---|---|---|
| Accuracy | A model's summary: wording and details can drift, and Apple's pages render empty without JavaScript | Apple's own text, exact | Exact, and the version we build against | Exact snippets from the source, chosen by Upstash's reranker; first-party for most of our stack, mixed with community mirrors |
| Freshness | Live | Live (iOS 27 present) | Our pinned versions | Refreshed 1 to 45 days after use (our libraries: 2026-11-19 to 2026-12-17) |
| Tokens per answer | Small, but often a second fetch to confirm | `.md` 500–900; DocC JSON ~2,700 | As much as is read | 900–3,600, plus ~575 to find the ID |
| Finding the page | Needs a URL or a search | Needs the exact symbol path | Needs to know the file | Search by question across a library: its strength |
| Privacy | URL goes to the site | Page path goes to Apple | Nothing new leaves | Query text and library name go to Upstash, stored for benchmarking unless opted out |
| Friction | None | None; `apple.com` is in the sandbox list | None | REST: none (`context7.com` is in the sandbox list). MCP: sign-in, and every session's context |

## What it means for us
- **Coverage is not the problem.** Context7 covers every library we tried, including Apple's iOS 27 documentation, and answers by question, which our current tools can't.
- **The MCP form is what costs.** On Foundry, an MCP server's definitions load into every session and subagent, about 2,300 tokens each for Context7. Its instructions push a lookup before any code, and the free plan's 1,000 calls a month are shared across every session.
- **Without MCP, the same index costs nothing until it's used:** through its REST API or its CLI, from a skill that loads only when a session needs docs.
- **For Apple's APIs,** the `.md` pages are the cheapest exact source once the symbol is known. Context7 or Xcode's search helps find it.
- **D-24** is about the app, but its spirit fits: send only public library names and generic questions, never repo contents, paths or business detail. **D-23:** the clients are MIT. Fetched docs carry their own licences, so we take patterns, not code, as with Apple's samples.
- Options, costs and the recommendation: [`plans/docs-mcp.md`](../plans/docs-mcp.md) and [D-68](../decisions/D-68-docs-lookup-without-mcp.md).
