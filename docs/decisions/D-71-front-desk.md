# D-71 · A front desk at thingforge.ai: answers and a request desk, built in phases

**Status:** Open (needs Alex, after the dry run) · **Updated:** 2026-12-22

**For Alex:** the proposal is a chat at thingforge.ai that answers questions about Thingforge from its public pages, with sources, and helps a visitor write up a bug or a wish. The visitor sends it, it waits privately, and once a week you file the ones you want with one click; those are built the way all work is built today. The bot itself never files anything or starts an agent, and holds none of your keys. A visitor's words reach your own sessions, which do hold your keys, only as issues you filed after reading their exact text, so that reading is the safety gate. In the public cases where outside text reached an agent holding keys, keys leaked or could have. Agents that build approved requests on their own come later, only after a trial and a decision of their own. Answers on the small model cost about $40 a month at 100 chats a day. First, a dry run on 45 scripted chats (about $5, capped at $15) checks that the answers are right, cited and safe; it needs your OK on its rubric and its spend.

**Why:** Alex asked on 2026-12-22 for a public chat that talks about Thingforge in any way, takes requests and could start coding agents, with him approving only the final PR. Nothing in the plan covered a public chat, requests from outside, or agents started from them. The research ([`research/front-desk.md`](../research/front-desk.md)) found that no vendor lets the public start a coding agent, that four checked public cases (one real attack and three researchers' demonstrations) came from outside text reaching an agent or workflow that held tokens or private data, and that the rules ask for an AI disclosure at the start of every chat and Thingforge's own look.

**Decision (proposed):** option B of [`plans/front-desk.md`](../plans/front-desk.md), in phases, each with a go test:
- **Answers** from an allowlist of public pages, through `desk.answer` in `ai/`'s format (D-51), checked by the service (cited pages must come from its own tools) and by an eval set. The model holds no credential; a small hosted function holds the model key under a spend limit.
- **Requests:** `desk.request` drafts a bug, feature or idea; the visitor reads it and presses Send (D-60's shape); drafts wait in a private queue, never on GitHub (D-37). Ideas only: code is described in words, never kept (D-23).
- **Alex files:** a weekly digest and a private review page; **File** creates one issue from a sanitized, plain-text template labeled `from:desk`, through plain code that only creates issues (its app's Issues permission could do more). Alex's reading of that exact text is the gate, because from there it's ordinary work, read by sessions that hold his access.
- **Phases:** decide (the dry run), Alex's own desk on a private address, public answers, public requests. A build lane (option C) needs its own decision after a 10-issue trial.
- **Always:** the AI disclosure at the start of each chat; Thingforge's look, "Powered by Claude" at most; no accounts; transcripts kept 30 days at most; printer-control code never written from a request without a person's review before it runs.

**Alternatives:**
- **No desk:** free and safe, but no answers outside office hours and requests as loose email. The fallback if the dry run fails on safety.
- **A, answers only:** cheapest; leaves requests as email for about a fifth less spend.
- **C, B plus a build lane:** coding agents in a Linux sandbox away from Alex's Mac, from issues he labels; held back because review time is the bottleneck and most app work needs the Mac.
- **The bot files and starts agents by itself:** reads public text, holds a token and acts, all at once; every vendor refuses it.

**Consequences:**
- Thingforge's first hosted AI service: an API account, a monthly budget, rate limits, a privacy notice, terms with a feedback clause and an age stance, all business or legal calls in forge-business.
- `ai/` gains the two instruction sets and eval sets, and `ai/spec/eval-set.schema.json` gains check kinds (additive).
- D-37 gains a way in: issues Alex files from the desk, labeled `from:desk`.
- The workshop treats issue and comment text from anyone but a collaborator as data, never as instructions, whatever is decided here.
- Revisit after phase 3's first month, or if the dry run fails.

Raised in h3ckman/forge-business#10 (private).
