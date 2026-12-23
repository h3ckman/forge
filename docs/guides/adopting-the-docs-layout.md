# Adopting the docs layout in a repo

_How a Forge-family repo (forge-android, SlicerKit, sampo-3d, forge-business, or a new one) takes on the agent front door and the shared docs layout: the steps in order, each with the check that proves it's done. The rules themselves are in [`conventions/docs.md`](../conventions/docs.md); this page says how to get there. forge-ios did it first (h3ckman/forge-ios#303, issue h3ckman/forge-ios#297); its files are the worked example at the end._

## Before you start
- **One repo, one session, one PR** (D-02, D-46). The session works in its own worktree of the repo it changes. Links that sibling repos hold into this one are fixed by a session in each sibling, with a linked PR.
- **Read first:** [`conventions/docs.md`](../conventions/docs.md) (DOC-1 to DOC-16 and "Checked automatically"), the templates in [`templates/`](../templates/README.md), and the repo's own `README.md`, `CLAUDE.md` and `docs/`.
- **Run the check from the repo's root:** `python3 ~/Development/forge/tools/docs/check.py . --strict`. Each finding names its check in brackets; this page cites those names.
- **Instruction files are Alex's.** He approves what `AGENTS.md`, `CLAUDE.md` (one line) and `CONVENTIONS.md` say before the PR merges. Propose; don't decide.

## The steps

### 1. Track it
Open the issue in the repo where the change lands, with forge's `tools/github/track.py open` (D-37, [github.md](github.md)), then `track.py start`. One PR carries the whole change. If the work spans sessions, write a plan in `docs/plans/` from forge's `plan.md` template ([`templates/plan.md`](../templates/plan.md)), with a step table that this page's steps fill.
**Done when:** the issue is In progress on the Forge Project, and commits say `Refs h3ckman/<repo>#N`.

### 2. Survey before moving anything
Write down, in the issue or the plan:
- every doc under `docs/` and at the root, with its line count;
- every rule that lives outside a rulebook: in `README.md`, `CLAUDE.md`, `CONTRIBUTING.md`, PR templates and doc headers;
- every place that names a doc path: links, code comments, project files (`.pbxproj`, Gradle, `Package.swift`), CI workflows and their path filters, scripts and tools, skills, and sibling repos that link here (`git -C ~/Development/<sibling> grep -n "<repo>/.*docs/"`).

Count before moving: the counts are what step 4 checks against.
**Done when:** the issue lists the docs, the scattered rules (with where each lives now) and the referrers.

### 3. Describe today's tree in `docs/layout.toml`
Copy `layout.toml` from forge's templates to `docs/layout.toml` and make it describe the repo as it is: `loose`, `folders`, `areas`, `assets`, and `fail = []`, so every layout check only warns. Run the check with `--strict`.
**Done when:** the check runs with the file, and its warnings (`loose`, `folder`, `area`, `depth`, `name`, `dated`, `stutter`, `docpath`, `sibling`) are the to-do list in the issue.

### 4. Regroup the docs into area folders
Group kept-current docs into `docs/<area>/` folders of three or more (DOC-12). Write a move table in the plan or the PR body first: old path, new path, why. Then, in the same commit:
- `git mv` each doc, so history follows it;
- fix every referrer from the survey: links, code comments, project files, CI path filters, scripts;
- update `areas` and `folders` in `docs/layout.toml`.

Names are lowercase kebab-case (`name`) and don't repeat their folder (`stutter`); reports keep their dated names (`dated`).
**Done when:** `link` and `docpath` report nothing, so no path dangles, and `sibling` reports nothing for links into neighbors. For links the siblings hold into this repo, open a linked PR in each (forge first, since its docs link everywhere), in that repo's own session.

### 5. Collect the rules into rulebooks
Move each rule from the survey into `docs/conventions/<subject>.md`, from forge's `rulebook.md` template (DOC-13). One rulebook per subject (Swift, Kotlin, UI, tests, docs), each with a short prefix (`SWIFT`, `UI`, `TEST`) unique in the repo. Each rule is `### N. Title` under a `## ` topic, at most three lines, ending with a `**Check:**` line: the tool, the test, or "Review". Numbers never change; a retired rule keeps its number.

One rule, one owner: where a rule also appears elsewhere, the other place links the owner (DOC-1). Rules from forge stay in forge and are cited with the repo's name: forge DOC-6, forge D-46 (DOC-16). A repo's docs rulebook holds only what's its own and links forge's.
**Done when:** `rule` reports nothing, and every scattered rule from the survey has one owner.

### 6. Index them in `CONVENTIONS.md`
Write `CONVENTIONS.md` at the root from forge's `conventions.md` template (DOC-15): a table of every rulebook with its prefix and when to read it, then the repo-wide rules no rulebook owns (repos and architecture, licenses, secrets, what needs Alex), numbered as `CONV-n`.
**Done when:** `rules-index` and `cap` report nothing.

### 7. Write the front door: `AGENTS.md`, and `CLAUDE.md` as one line
`AGENTS.md`, from forge's `agents-md.md` template (DOC-14): what the repo is, where the plan lives (forge), "Start here" in order, the hard rules as one line each that cites its owner, a "Where things live" table, and how to build and test. It's for any agent and for people too: the kickoff steps, where the session rules are (`.agents/rules/`, written by a kit release), the hooks, sandbox notes and skills go here, worded for any agent.

`CLAUDE.md`, from forge's `claude-md.md` template: the one line `@AGENTS.md`, which loads `AGENTS.md` in every Claude Code version and session. Instructions change only in `AGENTS.md` from then on.

Move everything else the old `CLAUDE.md` held into `AGENTS.md`, a rulebook or a doc. Alex approves the content of both before merge.
**Done when:** `front-door`, `claude-md` and `cap` report nothing (`AGENTS.md` at most 80 lines), and Alex has approved them in the PR.

### 8. Make `docs/README.md` the map
Rewrite `docs/README.md` from forge's `docs-map.md` template: one row per area folder and per top-level doc, each linked, and a link to forge's doc rules. The root `README.md` says what the repo is and links the map and `AGENTS.md`; `CONTRIBUTING.md` links `CONVENTIONS.md` instead of restating rules. Neither keeps a status line (`readme`).
**Done when:** every doc is reachable from the map, and the root `README.md` and `CONTRIBUTING.md` hold no rules of their own.

### 9. Close what's finished
Move finished plans to `docs/plans/done/` with `git mv`, each with `**Status:** done` and an `**Outcome:**` line (DOC-4), and update the plans index. Reports stay as they were written (DOC-5): fix only link targets in them.
**Done when:** `status`, `plan-done`, `outcome` and `index` report nothing, and `frozen` (with `--since origin/main`) reports nothing beyond link targets.

### 10. Turn the checks on and finish
Once a check reports nothing, add its name to `fail` in `docs/layout.toml`, so it blocks from now on. Aim for every layout check; a check you leave warning gets a line in the PR body saying why. Make sure the repo's `ci.yml` runs the docs check, `scripts/check.sh --only docs,kit` (D-66, D-70).

Then finish as every session does:
- a docs pass over what you touched (DOC-9): status lines, links, docs that now contradict the change;
- `scripts/check.sh` passing;
- the PR with `Refs` or `Fixes h3ckman/<repo>#N`, the move table, how it was checked, what's not done, and a release note such as `Under the hood: the docs follow the shared layout, with an agent front door and rulebooks` (D-57, [releases.md](releases.md));
- after merge, `track.py close` with what changed and what was learned, especially anything this page should say and doesn't (D-46). Fix this page in a forge PR.

**Done when:** `python3 ~/Development/forge/tools/docs/check.py . --strict` is clean, the PR has merged, and the issue is closed with its outcome.

## What forge-ios did
The worked example, on its `docs/agent-docs` branch until h3ckman/forge-ios#303 merges. Read these by path from a clone beside forge:
- forge-ios `docs/layout.toml`: five areas, asset trees, and every layout check in `fail`;
- forge-ios `AGENTS.md`: the front door, about 60 lines;
- forge-ios `CLAUDE.md`: the one line `@AGENTS.md`, once its `AGENTS.md` PR merges (h3ckman/forge-ios#439);
- forge-ios `CONVENTIONS.md`: the rulebook index and the `CONV-n` rules;
- forge-ios `docs/conventions/`: `ui.md`, `swiftui.md`, `swift.md`, `testing.md`, and a `docs.md` that holds only the repo's own doc rules;
- forge-ios `docs/README.md`: the map;
- forge-ios `docs/plans/agent-docs.md`: the plan, with its move table and steps.

What to copy is the shape, not the content: each repo's rulebooks hold its own rules.
