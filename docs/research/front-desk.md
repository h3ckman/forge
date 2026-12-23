# A front desk for Thingforge: what exists, what has gone wrong, and the rules that apply

_Researched 2026-12-22 (tracked privately in h3ckman/forge-business#10). Prices, versions and APIs change; re-check before relying on it. Refresh in place and update this date. (unverified) marks single-source claims; (secondary) marks claims taken from a report about the source rather than the source itself._

**Method:** the effort's manager collected the first findings with four researcher subagents (prior art, incidents, defenses, rules and costs). The architect then had two researchers check every claim the design leans on against its primary source, and checked the model prices and Managed Agents facts against Anthropic's API reference. Corrections from those checks are folded in below. The options and the recommendation are in [`plans/front-desk.md`](../plans/front-desk.md); the draft decision is [D-71](../decisions/D-71-front-desk.md).

**The question:** should Thingforge have a front desk at `thingforge.ai`, a public chat that answers questions about Thingforge, takes requests and bug reports, and could lead to coding agents building the approved ones? This note holds the facts; it recommends nothing.

## TL;DR
- **Nobody lets the public start a coding agent.** Every issue-to-PR or chat-to-PR agent found (GitHub's Copilot cloud agent, the Claude Code GitHub Action, OpenAI's Codex, Devin, Cursor, OpenHands) starts only for people with write access or a paid seat, and a person approves every merge. Feedback tools stop at the request: none goes from a visitor's request to code by itself.
- **When public text reached an agent that held keys, keys leaked, or could have.** Section 2 checks four public cases (May 2025 to April 2026) in which outside text reached an agent or workflow holding tokens or private data, plus a row of others. One was a real attack: "Clinejection" (disclosed 2026-02-09) let an attacker publish a rogue release of a popular package after an issue title reached an AI triage workflow open to anyone. The other three were researchers' demonstrations that tokens or private data could be taken.
- **The accepted defense is structural, not a filter:** no single agent session may read untrusted text, hold secrets or private data, and act or send things out, all three at once (Meta's "Agents Rule of Two", Simon Willison's "lethal trifecta"). Vendors say their own agents aren't hardened against prompt injection.
- **The rules are clear and cheap to meet:** tell people at the start of every chat that it's an AI (Anthropic's Usage Policy; the EU AI Act's Article 50, applying since 2026-08-02); keep the product's own look, never Claude Code's; code that drives printers is reviewed by a person before it runs.
- **Answers are cheap; builds and reviews are not.** A docs-grounded answer costs about $0.002 on Claude Haiku 5.5 or $0.04 on Claude Sonnet 5.6 at list price (estimate). A coding agent's attempt costs dollars, and the scarce resource is the reviewer: 0.6% of PRs that maintainers flagged as AI slop were merged.

## 1. Who already does this
**Issue- or chat-to-PR agents** (as of 2026-12-22): who can start one, and what stands in the way.

| Agent | Who can start it | Gates | Where it runs | Source (date checked) |
|---|---|---|---|---|
| GitHub Copilot cloud agent (was "coding agent") | "Only users with write access to the repository can trigger" it; "Comments from users without write access are never presented to the agent" | Pushes only to a new `copilot/` branch (or a PR's branch when mentioned on that PR); workflows wait for "Approve and run workflows" by default; the requester can't approve its PR | Actions runners, Ubuntu x64 or Windows; "Runners with macOS … are not supported" | [risks and mitigations](https://docs.github.com/en/copilot/concepts/agents/coding-agent/risks-and-mitigations), [environment](https://docs.github.com/en/copilot/how-tos/use-copilot-agents/coding-agent/customize-the-agent-environment) (2026-12-22) |
| Claude Code GitHub Action (`@claude`) | "can only be triggered by users with write access"; `allowed_non_write_users` (names or `*`) opens it to anyone, labeled "(RISKY)", and works only with `github_token`, not a GitHub App | "Issues and comments from outside contributors still reach Claude"; `include_comments_by_actor` allowlists whose comments are passed on | Your own Actions runner | [security.md](https://github.com/anthropics/claude-code-action/blob/main/docs/security.md) (2026-12-22) |
| OpenAI Codex cloud | ChatGPT plan holders | Agent internet off by default; secrets removed before the agent runs (secondary) | OpenAI's Linux containers | manager's notes (2026-12-22) |
| Google Jules | Anyone who can add its label | A plan approved before code | Retiring: read-only since 2026-11-11, closing 2026-12-31 (secondary) | manager's notes (2026-12-22) |
| Devin, Cursor cloud agents, Factory, Linear's agents | Seat or workspace members | Draft PRs, human review | Vendor Linux VMs; no macOS found | manager's notes (2026-12-22) |
| OpenHands resolver | A label needing triage access, or a comment from an owner, member or collaborator | A PR | Docker on an Actions runner | manager's notes (2026-12-22) |
| Sweep | Dropped issue-to-PR around 2024; reported shut down 2026-10-16 (unverified). Its founders said agents need a well-defined spec, people write vague requests, and running each project's code was too hard (secondary) | | | manager's notes (2026-12-22) |

**Feedback tools and "community votes, agent builds":**
- Canny's Autopilot finds and merges duplicate requests (with an undo log), asks the requester for missing context, summarizes threads and emails voters when a request ships. No feedback tool found goes from a request to code by itself; boards wired to agents (AgentsRoom, UserJot) have a person start the work and treat request text as untrusted (secondary).
- Small "vote, then an agent builds" projects (Agents Overflow, VoteShip, Abund.ai) publish no figures on volume, cost or incidents (secondary).

**The flood of AI-written contributions:**
- A study of 1,786 PRs that maintainers flagged as AI slop, in 76 repositories, found 11 merged (0.6%); the figures are in the paper's body and Table II, not its abstract ([arXiv 2611.15159](https://arxiv.org/html/2611.15159), submitted 2026-11-11; checked 2026-12-22).
- tldraw auto-closes outside PRs (2026-01-15); Ghostty takes AI-assisted PRs only on pre-approved issues and added vouching; curl ended its bug bounty in January 2026 (all secondary).

**Docs-grounded support bots** use retrieval over the project's own pages, not training. Kapa answers only from indexed sources, cites every answer, says "I don't know", logs unanswered questions as gaps in the docs and runs eval sets; Mintlify charges about $0.25 per answered message and nothing when it can't answer (both secondary).

## 2. What has gone wrong
Each case below was checked against its primary write-up on 2026-12-22.

| When | Case | What the attacker controlled | What happened | Source |
|---|---|---|---|---|
| 2025-05-26 | GitHub MCP "toxic agent flow" (Invariant Labs) | An issue on a public repository | An agent in Claude Desktop with the user's GitHub token read private repositories and put their contents in a public PR. No server-side fix: least-privilege tokens and one repository per session | [Invariant Labs](https://invariantlabs.ai/blog/mcp-github-vulnerability) |
| 2025-12-04 | "PromptPwnd" (Aikido) | Issue and PR text read by AI steps in GitHub Actions | A proof of concept made an AI triage workflow write its keys into an issue; Aikido also named the Claude Code Action with `allowed_non_write_users: "*"` as exposed | [Aikido](https://www.aikido.dev/blog/promptpwnd-github-actions-ai-agents) |
| 2025-12-21 to 2026-02-09 (disclosed 2026-02-09; rogue release 2026-02-17) | **"Clinejection"** | An issue title, placed raw in the prompt of an issue-triage workflow running the Claude Code Action with `allowed_non_write_users: "*"` and Bash, Write and Edit | Code execution in the workflow; a poisoned Actions cache shared with the **nightly** publish workflows, whose tokens used the same publisher identity as production (the release workflow didn't use the cache). The VS Code Marketplace and OpenVSX tokens were rotated in time; the npm token wasn't (the wrong one was deleted), and `cline@2.3.0` was published with a postinstall that installed another package. Fix: AI triage removed, no cache in publish workflows, tokens rotated. How the attacker got the npm token isn't stated in the post-mortem. About 4,000 downloads (secondary) | [write-up](https://adnanthekhan.com/posts/clinejection/), [post-mortem](https://cline.bot/blog/post-mortem-unauthorized-cline-cli-npm) (2026-02-24), [advisory](https://github.com/cline/cline/security/advisories/GHSA-9ppg-jx86-fqw7) |
| 2026-04-15 | "Comment and Control" | A PR title (Claude Code Security Review), issue titles and comments (Gemini CLI Action), an issue body with instructions hidden in an HTML comment (Copilot's agent) | All three posted or committed their tokens. Anthropic's reply in the disclosure, as the researcher reports it: the action "is not designed to be hardened against prompt injection" | [write-up](https://oddguan.com/blog/comment-and-control-prompt-injection-credential-theft-claude-code-gemini-cli-github-copilot/) |
| 2025, 2026 | Others: the Amazon Q extension's rogue prompt (July 2025, AWS-2025-015), Nx "s1ngularity" (2025-08-26: a PR title in a shell, a stolen npm token, malware that drove victims' own AI command-line tools to hunt secrets), a `/proc/self/environ` key leak in the Claude Code Action (2026-06-05, fixed in Claude Code 2.1.128), and researchers' agent takeovers through hidden comments | Over-scoped CI tokens, PR titles, injected prompts | Not checked beyond the manager's notes (secondary) | manager's notes |

**The pattern:** every case put text that anyone could write in front of an agent or a pipeline that also held a token able to publish, push or post. Filters and secret scanning didn't stop it: in "Comment and Control" the tokens left base64-encoded (secondary).

## 3. Defenses that hold
| Pattern | What it says | Source (date checked) |
|---|---|---|
| Lethal trifecta | Private data + untrusted content + a way to send data out = theft. Avoid the combination; a filter that stops 95% is "a failing grade". On GitHub, comments, commits and PRs are themselves ways out | [Willison, 2025-06-16](https://simonwillison.net/2025/Jun/16/the-lethal-trifecta/) (2026-12-22) |
| Agents Rule of Two | Per session, at most two of [A] "process untrustworthy inputs", [B] "access to sensitive systems or private data", [C] "change state or communicate externally". An agent that needs all three needs a person supervising it | [Meta, 2025-10-31](https://ai.meta.com/blog/practical-ai-agent-security/) (2026-12-22) |
| CaMeL | Control flow comes only from the trusted request; untrusted data can fill values but never choose what happens next. Solved 77% of AgentDojo's tasks with provable security, against 84% undefended | [arXiv 2503.18813](https://arxiv.org/abs/2503.18813), v2 2025-06-24 (2026-12-22) |
| Dual (quarantined) model | A model with no tools reads untrusted text and fills a fixed schema; its free text stays tainted if a model with tools reads it later | Willison (secondary, via the manager's notes) |
| OWASP | LLM Top 10 2025: LLM01 prompt injection, LLM06 excessive agency, LLM10 unbounded consumption. Agentic Top 10 2026: ASI01 agent goal hijack, ASI09 human-agent trust exploitation (a reviewer trusting a plausible agent's work) | [LLM Top 10](https://genai.owasp.org/llm-top-10/), [Agentic Top 10](https://genai.owasp.org/top-10-for-agentic-applications-2026/) (2026-12-22); the Agentic list's release date wasn't confirmed |

## 4. Controls on GitHub's side
- **Rulesets** can require a PR, code-owner review, approval of the most recent push, dismissal of stale approvals and required checks. **Push rulesets** can refuse changes to file paths (such as `.github/workflows/**` or build files), extensions and sizes (manager's notes).
- **Runs from forks:** "Require approval for all external contributors" keeps outside code from running workflows unseen; the first-time-contributor options lapse after one accepted change (manager's notes).
- **Interaction limits** restrict who may open issues, comment and open PRs: "Limit to existing users", "Limit to prior contributors" or "Limit to repository collaborators", for 24 hours, 3 days, 1 week, 1 month or 6 months; six months is the longest, so a limit has to be renewed ([GitHub Docs](https://docs.github.com/en/communities/moderating-comments-and-conversations/limiting-interactions-in-your-repository), 2026-12-22).
- **Copilot's agent:** an "Agents" secrets type (2026-05-08) keeps Actions secrets out of the agent, and a setting can require an additional approval for its unattributed PRs (secondary).

## 5. Rules
| Rule | What it requires of a public desk | Source (date checked) |
|---|---|---|
| Anthropic Usage Policy (effective 2026-12-08) | Chatbots and agents that talk with external users "must disclose to users that they are interacting with AI rather than a human", "at a minimum at the beginning of each chat session or in the product interface"; the disclosure needn't name Claude. Physical actions: rules apply when output is "acted upon by hardware without human approval"; excluded are "plans, code, toolpaths, waypoints, or commands that a qualified person reviews before they are executed on equipment". Software development isn't a high-risk use | [Usage Policy](https://www.anthropic.com/legal/aup) (2026-12-22) |
| Anthropic Commercial Terms (2025-06-17) | May power products for end users; users must be told not to rely on factual statements; the customer owns outputs and is accountable for its agents' actions | manager's notes (secondary) |
| Branding (Agent SDK overview) | Allowed: "{YourAgentName} Powered by Claude". Not allowed: "Claude Code", or "Claude Code-branded ASCII art or visual elements that mimic Claude Code"; the product "should maintain its own branding and not appear to be Claude Code or any Anthropic product". Whether "Powered by Claude" covers a product built on the API without the Agent SDK isn't confirmed | [Agent SDK overview](https://code.claude.com/docs/en/agent-sdk/overview) (2026-12-22) |
| EU AI Act, Article 50(1) | Providers must ensure people "are informed that they are interacting with an AI system"; applies since 2026-08-02. The Digital Omnibus (Regulation (EU) 2026/1744) delayed the high-risk duties but not 50(1). The "at the latest at the first interaction" timing is in 50(5) (unverified wording). Fines up to €15M or 3% of turnover (secondary) | [Article 50](https://artificialintelligenceact.eu/article/50/); Omnibus via [Jones Walker](https://www.joneswalker.com/en/insights/blogs/ai-law-blog/yes-august-2-still-matters-the-eu-approved-a-high-risk-ai-delay-but-most-trans.html) and [Gibson Dunn](https://www.gibsondunn.com/eu-ai-act-omnibus-agreement-postponed-high-risk-deadlines-and-other-key-changes/) (secondary, 2026-12-22) |
| Apple App Review | 5.1.2(i): disclose and get permission before sharing personal data with a third-party AI; 4.7: chatbots outside the binary are the app's responsibility; 1.2: AI content creation counts as user-generated content. Matters only if the app links to or embeds the desk | manager's notes (secondary) |
| Ownership and ideas | AI output is protected only where a person determined enough of its expression (US Copyright Office, Part 2, 2025-01-29); ideas aren't copyrightable (17 U.S.C. §102(b)); a contributor licence agreement covers works (code, text), not ideas; feedback-licence clauses are the usual tool | manager's notes (secondary) |
| Privacy | A GDPR Article 13 notice: controller, purposes and basis, recipients (such as the AI provider), transfers, retention, rights. CCPA applies only above its thresholds | manager's notes (secondary) |

## 6. Anthropic's building blocks and what they cost
| What | Facts | Source (date checked) |
|---|---|---|
| Training | "The Claude API does not currently offer fine-tuning." For a docs-grounded assistant the docs point to retrieval, search-result blocks, citations, prompt caching and the hallucination guide (allow "I don't know", quote first, drop unsupported claims) | [glossary](https://platform.claude.com/docs/en/about-claude/glossary) via a search excerpt (2026-12-22) |
| Citations | "guaranteed to contain valid pointers to the provided documents"; **incompatible with structured outputs** (a 400) | [citations](https://platform.claude.com/docs/en/build-with-claude/citations) (2026-12-22) |
| List prices, per million tokens in / out | Haiku 5.5 $0.10 / $0.50 (prompts up to 100K; $0.50 / $2.50 beyond); Sonnet 5.6 $2 / $10 (cache reads $0.10); Opus 5.6 $4 / $20 (cache reads $0.20). Microsoft Foundry bills Anthropic's own rates; Bedrock and Vertex price separately | Anthropic's API reference in the `claude-api` skill, cached 2026-12-10 (checked 2026-12-22) |
| Managed Agents (beta) | Anthropic runs the agent loop and a Linux container per session. Networking `limited` (only `allowed_hosts`, plus optional package managers and MCP servers) or `unrestricted`; **a create request that omits `networking` gets `unrestricted`**. Vault credentials sit in the sandbox as a placeholder, substituted at egress (tokens fetched with them arrive unredacted). $0.08 per running session-hour plus tokens; a session budget (`max_list_cost`) counts tokens, searches and runtime at list price and pauses the session at `budget_reached`, possibly one request over. On Anthropic's API, Claude Platform on AWS and Bedrock; **not on Vertex or Foundry** | [environments](https://platform.claude.com/docs/en/managed-agents/environments), [vaults](https://platform.claude.com/docs/en/managed-agents/vaults), [budgets](https://platform.claude.com/docs/en/managed-agents/budgets), [pricing](https://platform.claude.com/docs/en/about-claude/pricing) (2026-12-22); availability from the skill's table |
| Claude Code on the web | An Ubuntu VM per session (4 vCPU, 16 GB); network none, limited or full; GitHub credentials "never enter a session's VM" (a proxy adds them, blocks branch deletion and tag pushes, but doesn't limit which branches a push updates); counts against the person's plan; no Swift or Xcode listed | manager's notes (secondary) |
| Claude Ship (Team and Enterprise) | Code Review (read-only findings), PR Steward (fixes failing checks; skips PRs opened by someone without write access; "designed not to approve or merge"), Claude Approvals (who must approve which paths). They cover review and merge, not request to PR | manager's notes (secondary) |
| Accounts | A public service can't run on a person's own Claude subscription: third parties use API keys, not claude.ai sign-in | manager's notes (secondary) |

**Cost of an answer** (an estimate from list prices, not measured): about 20,000 tokens in (instructions, retrieved pages, the conversation) and 400 out.

| Model | Per answer | 100 chats a day, 6 answers each | 1,000 chats a day, 6 answers each |
|---|---|---|---|
| Haiku 5.5 | about $0.0022 | about $1.30 a day, $40 a month | about $13 a day, $400 a month |
| Sonnet 5.6 | about $0.044 | about $26 a day, $800 a month | about $264 a day, $8,000 a month |

Caching the stable instructions lowers both; the dry run measures the real figure. **A coding agent's attempt** is roughly $2 to $10 in tokens plus sandbox time (manager's estimate, unmeasured).

## 7. What Thingforge already has
- **The domain:** `thingforge.ai` is Alex's, held with `.app`, `.net` and `.store`; the landing page and the support and privacy pages are planned on `thingforge.app`, on GitHub Pages ([brand plan](../plans/thingforge-brand-and-release.md)).
- **AI as data** ([D-51](../decisions/D-51-ai-providers-shared-instructions.md), [`ai/README.md`](../../ai/README.md)): instruction sets, MCP-shaped tools, JSON Schema output and eval sets run against every provider; "a model proposes; the app checks; the person decides".
- **Help** is Markdown inside each app ([D-49](../decisions/D-49-guidance-tips-assistants-help.md)); **problem reports** are sent only by the person and filed as issues by signature ([D-60](../decisions/D-60-problem-reports-on-the-device.md)); **work** is an issue in the repo where it lands ([D-37](../decisions/D-37-github-issues-and-project.md)); outside code in the apps comes under the Forge CLA ([D-23](../decisions/D-23-license-boundaries.md)).
- **The workshop:** Claude Code sessions on Alex's Mac (director, managers, engineers, reviewers, verifiers) with his GitHub access, the kit's guards and the Mac's builds ([D-64](../decisions/D-64-checks-live-in-the-layer-that-fits.md), [D-65](../decisions/D-65-one-command-guard-for-every-folder.md)). They run on Microsoft Foundry, billed per token.
- **Hosted AI:** none yet. The app sends requests to Claude only with the person's own key, with "No Forge relay" (forge-ios `docs/features/ai.md`); a desk would be Thingforge's first hosted AI service.

## What it means for us
- **A desk that only answers** sits inside every pattern above: it reads public pages and visitors' text, and holds nothing worth stealing.
- **Requests** can follow D-60's shape: the person sends, Thingforge stores privately, and an issue is filed by our side, not by the visitor.
- **Agents that build** must not read visitors' text while holding a token that can push, publish or post; every vendor gates them behind write access, and Clinejection shows the cost of not doing so.
- **The reviewer is the bottleneck,** not the agent: Mac CI is scarce (D-70) and Alex approves every merge (D-67).
- Feeds [`plans/front-desk.md`](../plans/front-desk.md) and [D-71](../decisions/D-71-front-desk.md).
