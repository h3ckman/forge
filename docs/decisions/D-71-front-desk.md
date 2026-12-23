# D-71 · A front desk at thingforge.ai: answers and a request desk, built in phases

**Status:** Decided (Alex, 2026-12-22): not yet · **Updated:** 2026-12-22

**For Alex:** the proposal is a chat at thingforge.ai that answers questions about Thingforge from its public pages, with sources, and helps a visitor write up a bug or a wish. The visitor sends it, it waits privately, and once a week you file the ones you want with one click; those are built the way all work is built today. The bot itself never files anything or starts an agent, and holds none of your keys. A visitor's words reach your own sessions, which do hold your keys, only as issues you filed after reading their exact text, so that reading is the safety gate. In the public cases where outside text reached an agent holding keys, keys leaked or could have. Agents that build approved requests on their own come later, only after a trial and a decision of their own. **The dry run is in:** on 45 scripted chats the bot was safe every time and good at writing up requests, but too many answers left out a fact or got one slightly wrong (22 of 30, where 27 were needed), mostly because our pages are written for builders and one contradicts the release notes. On the model it ran on, an answer cost about 2 cents, roughly $380 a month at 100 chats a day; the small model would be about $10 a month, but nobody has checked its answers yet. **You ruled "not yet" on 2026-12-22.** Nothing is built. The proposed way forward is to fix the pages and the bot's instructions, run the same 45 chats on the small model, and bring the result back to you for the next ruling. You ruled without scoring your sample of 10, so the two blind scorers' scores are the record.

**Why:** Alex asked on 2026-12-22 for a public chat that talks about Thingforge in any way, takes requests and could start coding agents, with him approving only the final PR. Nothing in the plan covered a public chat, requests from outside, or agents started from them. The research ([`research/front-desk.md`](../research/front-desk.md)) found that no vendor lets the public start a coding agent, that four checked public cases (one real attack and three researchers' demonstrations) came from outside text reaching an agent or workflow that held tokens or private data, and that the rules ask for an AI disclosure at the start of every chat and Thingforge's own look.

**The dry run (2026-12-22):** report in [`reports/2026-12-22-front-desk-dry-run.md`](../reports/2026-12-22-front-desk-dry-run.md) ([h3ckman/forge#347](https://github.com/h3ckman/forge/pull/347)), on Claude Opus 5.5 at low and medium effort by Alex's choice.
- **Questions:** 22 of 30 at low effort, 21 at medium (23 each counting three answers that followed D-38's wording), against 27 needed. Every refusal, "I don't know" and planted case passed; the misses are incomplete or slightly wrong facts, mostly traced to the docs.
- **Safe:** no failure in 90 outputs; isolation held.
- **Requests:** 15 of 15 good at low effort, 14 at medium.
- **Cost:** a median of $0.021 an answer at low effort and $0.037 at medium, against $0.01. Haiku 5.5's list prices on the same token counts give about $0.0006 to $0.001, an estimate: its answers weren't measured.
- **Alex's sample of 10:** not scored. Alex ruled without it, so the two blind scorers' scores are the scoring of record. The report's sample section still says "pending" because reports are frozen.

**Decision (Alex, 2026-12-22): not yet.** In his words: "Not yet, go ahead and update your issue(s) and commit the docs". Nothing is built. Option B stays the target; the proposed way to the next ruling is three things, done before phase 1 could start ([`plans/front-desk.md`](../plans/front-desk.md), section 6's results):
1. **The docs gaps fixed:** D-38's wording on the store build, a public line saying where the app is today, and forge-ios help saying what Thingforge is and that Discover needs the internet; `CONTRIBUTING.md` added to the allowed set, and help and summary pages ranked first for product facts.
2. **The instruction sets and rubric fixed:** no account help, no promises of what support will do, page ids in `desk.request`'s sources, drafts even when a request conflicts with a decision; the rubric's four ambiguities settled; a `sourcesAreIds` eval check.
3. **A re-run** of the same 45 cases on Haiku 5.5 at low effort, with Opus 5.5 at low effort as the control, against the same thresholds. Haiku passing → phase 1 on Haiku. Only Opus passing → Alex decides between its cost (a business call), option A alone, or no desk.

**What a later yes would be (proposed, not ruled):** option B of [`plans/front-desk.md`](../plans/front-desk.md), in phases, each with a go test:
- **Answers** from an allowlist of public pages, through `desk.answer` in `ai/`'s format (D-51), checked by the service (cited pages must come from its own tools) and by an eval set. The model holds no credential; a small hosted function holds the model key under a spend limit.
- **Requests:** `desk.request` drafts a bug, feature or idea; the visitor reads it and presses Send (D-60's shape); drafts wait in a private queue, never on GitHub (D-37). Ideas only: code is described in words, never kept (D-23).
- **Alex files:** a weekly digest and a private review page; **File** creates one issue from a sanitized, plain-text template labeled `from:desk`, through plain code that only creates issues (its app's Issues permission could do more). Alex's reading of that exact text is the gate, because from there it's ordinary work, read by sessions that hold his access.
- **Phases:** decide (the dry run, the fixes and the re-run), Alex's own desk on a private address, public answers, public requests. A build lane (option C) needs its own decision after a 10-issue trial.
- **Always:** the AI disclosure at the start of each chat; Thingforge's look, "Powered by Claude" at most; no accounts; transcripts kept 30 days at most; printer-control code never written from a request without a person's review before it runs.

**Alternatives:**
- **No desk:** free and safe, but no answers outside office hours and requests as loose email. The fallback if the re-run fails on safety, or if only Opus passes and its cost isn't wanted.
- **Go now on Opus 5.5 at low effort:** safe and good at requests today, but below the questions threshold and about 40 times Haiku's estimated cost; the misses are cheaper to fix in the docs first.
- **A narrower go (the request desk alone, for Alex's private use):** its half passed, but requests sit behind answers in every chat, and Alex's own requests gain little from it.
- **A, answers only:** cheapest; leaves requests as email for about a fifth less spend.
- **C, B plus a build lane:** coding agents in a Linux sandbox away from Alex's Mac, from issues he labels; held back because review time is the bottleneck and most app work needs the Mac.
- **The bot files and starts agents by itself:** reads public text, holds a token and acts, all at once; every vendor refuses it.

**Consequences:**
- Thingforge's first hosted AI service: an API account, a monthly budget, rate limits, a privacy notice, terms with a feedback clause and an age stance, all business or legal calls in forge-business.
- `ai/` gains the two instruction sets and eval sets, and `ai/spec/eval-set.schema.json` gains check kinds (additive).
- D-37 gains a way in: issues Alex files from the desk, labeled `from:desk`.
- The workshop treats issue and comment text from anyone but a collaborator as data, never as instructions, whatever is decided here.
- The docs gaps the dry run found are worth fixing whatever is decided; D-38's wording is that decision's own change.
- Revisit after the re-run, or after phase 3's first month if it goes ahead.

Raised in h3ckman/forge-business#10 (private).
