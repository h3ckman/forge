# How we track work on GitHub

_D-37. Applies to every repo: forge, forge-ios, forge-android, SlicerKit, sampo-3d, and the OrcaCore fork (h3ckman/OrcaCore). Claude follows this automatically (the `track-work` skill and each repo's agent file); it's written so a person can read it and do the same by hand. Free on public repos under a personal account._

## Where things live (one fact, one place)
| Kind of thing | Home |
|---|---|
| A piece of work: task, bug, feature, research question, idea for later | **An issue**, in the repo where the change lands. Work across repos: one issue where most of it happens, linking the others |
| Status across all repos, the roadmap timeline, the charts | **The Forge Project** ([users/h3ckman/projects/1](https://github.com/users/h3ckman/projects/1)) |
| Phases, gates, the order of work | `docs/roadmap.md` (each line links its issue) |
| Why we chose something | `docs/decisions/` (links the issue that raised it) |
| What happened, what we learned | The issue's closing comment (`track.py close`), commits, and the PR's release note (D-57). No session log (D-46) |

Issues link to docs instead of repeating them.

## The lifecycle (every piece of work)
| Step | What happens | Command (`tools/github/track.py`) |
|---|---|---|
| 1. Open | Before the work starts (or as an idea for later): the right form and issue type, labels, milestone, Size; it joins the Project as **Backlog** or **Next**, under its initiative | `track.py open forge "Calibrate the Ender on Klipper" --type task --area printer --size M --milestone "Phase 0: Klipper on the Ender" --parent forge#55 --what "…" --done "PID hotend; PID bed; …"` |
| 2. Start | **In progress**, in this week's Iteration | `track.py start forge#8` |
| 3. Progress | For work over several sessions: a dated progress note | `track.py note forge#8 "PID done: hotend 22.1/1.08/113, bed 70.3/1.2/1028"` |
| 4. Commit | Every commit references it (format below) | — |
| 5. Close | Work that lands through a pull request: its body says `Fixes h3ckman/<repo>#N`, so merging closes the issue (repo setting below). Work pushed straight to `main`: the finishing commit's `Fixes` trailer closes it. Either way, then a closing comment in the standard format; **Done**, counted in this week's Iteration (`close` only comments if the issue is already closed) | `track.py close forge#8 --did "…" --commits "abc123 def456" --docs "infra/pi/README.md" --followups "forge#9"` |

Run as `~/Development/forge/tools/github/track.py …` (Claude types it that way, as one plain line: the kit's settings run it outside the sandbox by that path). Claude runs `gh` directly; where its sandbox can't reach GitHub, it runs them in Alex's Terminal panel (or hands him the line).

## Fields and labels
| Field | Values | Set by |
|---|---|---|
| **Status** | Backlog · Next · In progress · Done | `track.py`; closing moves to Done |
| **Size** (number) | S = 1 (a session or less), M = 3 (a few sessions), L = 8 (multi-week) | On open; the form's "Rough size" |
| **Iteration** | Weekly, Monday to Sunday, from 2026-12-07 | Set when work starts and when it closes |
| **Start date / Target date** | Dates: when the work started and when it closed | Automatic (D-57): `track.py start` and `close` set them, and `track.py sync` backfills items closed some other way (a merged PR) from GitHub's own dates. Nobody edits them by hand; a planned target is optional |
| **Gate** | G1 · G2 · Beta · Store · Own engine · 1.0 (`roadmap.md`) | By hand on the card (`track.py` doesn't set it): the gate the item serves, when it serves one (D-57) |
| **Product** | Forge iOS · Forge Android · SlicerKit · ViewportKit (sampo-3d's; the option keeps its old name until it's renamed in the Project) · OrcaCore · Printer/Hub | Automatic from the repo (`track.py open` and `sync`); forge's own issues get one only when they serve a product (the Pi setup is Printer/Hub), and family-wide work leaves it empty |
| **Milestone** (repo) | Versions (D-57). **Forge 0.1 beta** is one release across repos, so forge-ios, forge, SlicerKit, sampo-3d and the private forge-business each have it. Besides it, forge-ios: Forge 0.2 beta, Forge 1.0 · SlicerKit: SlicerKit 0.1.2, SlicerKit 0.2.0 (G2) · sampo-3d: ViewportKit 0.2.0 · OrcaCore: core-v2.5.3, core-v2.5.3 platforms · forge-android: Forge Android 0.1 · forge: one per kit release, "Kit X.Y" (Kit 1.5), holding that release's issues. Who gets one: [Milestones](#milestones) | On open, or when the work is planned into a release |
| **Issue type** | One of Task · Bug · Feature · Research · Docs · Idea, GitHub's own issue type (since Kit 1.5; before, `type:` labels) | On open: `track.py open --type`, or the form, which sets it. Initiatives have none. Closed issues keep their old `type:` label |
| **Labels** | Any `area:` (printer, pi, slicing, engine-build, discover, scanning, design, ui, ci, licensing, upstream, github), plus `initiative`, the `note:` labels on PRs and `weekly-maintenance` | On open. [`tools/github/labels.tsv`](../../tools/github/labels.tsv) is the one table: a label used anywhere is in it, and its optional fourth column limits a label to some repos (forge-ios's `device-tests`, `size`, `skip-snapshots`). `track.py lint` lists any other label on an issue; GitHub's default labels (`bug`, `enhancement`, …) stay unused |
| **Priority** (issue field) | Now · Next · Later | Alex, on the issue; managers read it when they order work. An issue field, not a Project field: it travels with the issue |

**Initiatives (the big picture, D-57):** a handful of issues in forge with the `initiative` label, one per outcome a stakeholder cares about: forge#49 G1: SlicerKit published (done) · forge#50 Forge public beta on TestFlight · forge#51 One 3D viewport for every screen · forge#52 SlicerKit and the Orca engine on every platform · forge#53 Our own slicing engine · forge#54 Forge 1.0: scan, create, and help when prints fail · forge#55 Alex's Ender 3 Pro on Klipper · forge#56 Forge on Android · forge#57 How we build. Every piece of work is a **sub-issue** of one initiative (`track.py open … --parent forge#N`, or the issue's "Parent issue" field), in any repo. An initiative's Status and dates come from its sub-issues (`track.py sync`), and its progress bar is GitHub's. Add an initiative only for a new outcome, such as the store launch when its work starts; an initiative closes when its outcome is true. Big work inside an initiative can have its own sub-issues.

## How things relate
Each kind of thing has one job; `track.py lint` checks that each open issue fits its row.

| Thing | What it is | Rules |
|---|---|---|
| **Initiative** | An issue in forge labeled `initiative`: one outcome a stakeholder cares about, the Roadmap's rows | The parent of the work under it. No issue type, no milestone. Its Status and dates come from its sub-issues |
| **Milestone** | A release: a version, or "Kit X.Y". Per repo, holding the issues that ship in it | A release across repos uses the same milestone name in each. Below, [Milestones](#milestones) |
| **Effort issue** | A manager's or the director's notebook for one effort: its plan, notes and rulings ([h3ckman/forge#349](https://github.com/h3ckman/forge/issues/349) for Kit 1.5) | A sub-issue of its initiative, with the release's milestone. It has no sub-issues itself: the work sits under the initiative, in the milestone |
| **Sub-issues** | The pieces of one big issue (`track.py open … --parent`, or the issue's "Parent issue") | Every issue has a parent: its initiative, or the big issue it's a piece of |
| **Blocked by** | Order across issues and repos: this can't start or land until that one is done | `track.py block <issue> --by <blocking issue>`; managers set it when they plan a chain, such as SlicerKit's pin waiting on a sampo-3d release and the app's pin waiting on SlicerKit. It works across repos. It doesn't replace the parent |
| **Project fields** | State and dates: Status, Size, Iteration, Start date, Target date, Gate, Product | Kept by `track.py`, never by hand, except Gate (above). Fields that sort and filter only; long text stays in the issue body |

### Milestones
- Every issue that ships in a product release has that release's milestone, set when it's planned into the release (Next) at the latest.
- Every issue in a kit release has its "Kit X.Y".
- Research, ideas, initiatives and the weekly-maintenance issue have none: they don't ship.
- A repo with open milestones has none on Next or In progress work only when that work ships in no release (housekeeping, docs); `track.py lint` lists those for a person to look at.

### The lint
`track.py lint` lists every open issue in the family's public repos (or `--repo <name>`, repeatable) that has no issue type, a `type:` label left over, no parent, no Project item, Next or In progress with no milestone in a repo with release milestones, a milestone it shouldn't have, or a label that isn't in `labels.tsv`. Without `--json` it exits 1 while any is left. `--apply` runs by hand only, never in the weekly run; it fixes what it can infer and lists the rest: it adds the issue to the Project, sets the parent that every other issue in its milestone shares, and moves a `type:` label (or GitHub's `bug`, `enhancement`, `documentation`) to the issue type and removes the label. It refuses, changing nothing, while the account lacks any of our six types. `--json` prints the findings for the weekly run, which reports them in each repo's weekly-maintenance issue ([`weekly-run.md`](weekly-run.md)); a run's token can't see the private Project, so that part reads "Not checked" there.

### Issue types, issue fields and artifacts
- **Issue types** work on personal accounts since 2026-11-11 ([changelog](https://blog.github.com/changelog/2026-11-11-issue-types-and-fields-are-available-for-personal-accounts/)), up to 25 per account. They replace our `type:` labels in one step, from Kit 1.5 ([h3ckman/forge#350](https://github.com/h3ckman/forge/issues/350)): GitHub gives every account Task, Bug and Feature, the owner adds Research, Docs and Idea in github.com/settings › Planning › Issue types, and one `track.py lint --apply` pass moves each open issue's label to its type. `track.py open --type` and the forms (`type:` in each form) set it from then on, and the release notes read it ([`releases.md`](releases.md)).
- **Issue fields** (the same date): Priority stays an issue field. Start date, Target date and Size (the "Effort" preset) are the Project's, which `track.py`, the Roadmap and the charts use, so the account has no issue-field copies of them. Severity, Found in and Platform aren't fields yet; the bug form asks for where it happened. Priority's options are Now, Next and Later.
- **Artifacts** (GA 2026-12-10, [docs](https://docs.github.com/en/issues/tracking-your-work-with-issues/using-issues/using-artifacts-with-issues)): named pieces attached to an issue (Markdown, a plan, a link, or a self-contained HTML page shown in a sandbox), versioned on every edit; deleting one deletes its history. On a public repo anyone who can see the issue can read them, without signing in, and GitHub states no size limit or retention. So an artifact may hold a readable copy of a public report (a device-pass summary, a benchmark) whose record stays in `docs/reports/`, and never anything private.

## Formats
**Issue title:** what changes, in plain words, no prefix (the repo and labels carry the category). "Calibrate the Ender on Klipper", not "[printer] calibration".

**Issue body:** the form's sections: *What and why* · *Done when* (a checklist) · *Links* (decisions, docs, related issues as `h3ckman/<repo>#N`). Short; link rather than copy.

**A child's `/goal`** is its issue's *Done when*, the same text; `track.py goal <ref>` prints it ([forge#277](https://github.com/h3ckman/forge/issues/277)).

**Progress note:** `**Progress (2026-12-09):** what moved, what's next, what's blocking.`

**Closing work: land, don't close by hand.** Once a PR merges into a repo's default branch, the parent runs `track.py land <repo>#<pr>`. It reads the PR's body and commits, and those of every PR merged into its branch (an umbrella's or integration branch's slices). Each issue on a `Fixes`, `Closes` or `Resolves` line is closed with a comment naming the PR and its merge commit, and set Done on the merge date; each issue on a `Refs` line gets the comment only. Initiatives are never closed, and a second run changes nothing. So the PR that lands work on `main` lists `Fixes h3ckman/<repo>#<n>` for every issue it finishes, slices included. `track.py close` stays for work with no PR. `track.py sync` lists In progress issues that no open PR references and that at least one PR merged into their repo's default branch references; `--apply` closes only those such a merged PR closes (`Fixes`, `Closes` or `Resolves`), never one reopened after that PR merged. The weekly run will call it. The family's repos, their earlier names and the Project's settings are in [`tools/github/family.json`](../../tools/github/family.json): a rename is one line there, plus renaming the Project's Product option by hand.

**Closing comment:**
```
**Done (2026-12-09):** what was achieved, in a sentence or two.
**Commits:** abc1234, def5678 (or h3ckman/<repo>@sha for another repo)
**Docs and decisions:** files changed, D-xx touched
**Not done:** anything left out, and why
**Follow-ups:** h3ckman/<repo>#N
```

**Closing keywords:** a PR that finishes an issue names it as `Fixes h3ckman/<repo>#N` (or `Closes`, `Resolves`), one line per issue, even when it merges into an integration branch: GitHub reads a PR body's keywords only for a PR into the default branch, but the line reaches `main` in the squash commit's message, and `track.py land` reads it from every slice. A PR that only moves an issue along says `Refs h3ckman/<repo>#N`. **Never put close, fix or resolve, in any form and with or without a colon, right before an issue link unless the PR finishes that issue:** GitHub closes it all the same ("The lasting fix: <link>" closed [h3ckman/sampo-3d#70](https://github.com/h3ckman/sampo-3d/issues/70) on 2026-12-23). To mention one, write "see <link>" or "the lasting fix is in <link>". Before marking a PR ready, check what it will close: `gh pr view N --repo h3ckman/<repo> --json closingIssuesReferences --jq '.closingIssuesReferences[].url'`.

**Pull request:** the template's sections, including the **Release note** block: one line per change (`New:`, `Improved:`, `Fixed:` or `Under the hood:`) for the people who use it, or `none`. The `release-note / check` is required on `main` (in forge-ios `App / required` too, the App build's gate, which passes without a macOS run when a PR doesn't touch the app); how to write the line and how releases are built from it: [`releases.md`](releases.md) (D-57).

**Commit message:** a first line under ~72 characters saying what changed (the Marlin repo keeps its gitmoji prefix); a body saying why; then the reference trailer: `Refs h3ckman/<repo>#N`, or `Fixes h3ckman/<repo>#N` on the commit that finishes it. No Claude attribution lines. In the OrcaSlicer fork: one topic per commit, in OrcaSlicer's own message style, guarded so desktop builds are untouched; those commits become a pull request to OrcaSlicer.

**Branch name:** `<type>/<short-slug>`, with the type from Conventional Commits: `feat/` (a new capability), `fix/`, `docs/`, `chore/` (housekeeping, dependencies), `refactor/`, `test/`, `ci/`, `perf/`, `build/`. For example `feat/real-slicing`, `fix/g90-extrusion`, `docs/guidance-plan`. Push under that name whatever the local branch is called (Claude's worktrees get an app-chosen name): `git push -u origin HEAD:refs/heads/feat/real-slicing`, then open the PR from it. Claude's settings deny a bare `git push` and a push to `claude/` ([`claude-config.md`](claude-config.md)). The OrcaSlicer fork keeps its own `core/<tag>` branches.

**Push when it's ready for CI:** commit as often as you like, but run the tests locally and push a branch when it's ready to be checked, not after every commit. Every push to a PR starts its CI again (cancelling the last run), and macOS runs are slow and shared by forge-ios, SlicerKit, sampo-3d and OrcaCore (five at a time on the free plan). While a PR is still changing, open it as a draft (`gh pr create --draft`): in forge-ios the App tests don't run on drafts and its `App / required` gate fails until `gh pr ready N` (h3ckman/forge-ios#213). Then add auto-merge.

**Merges are squash merges** (Alex, 2026-12-15): one commit on `main` titled "<PR title> (#N)", with the branch's commit messages as its body, so their `Fixes` lines still close issues. Every repo's settings allow squash, take the title from the PR and delete merged branches:
```bash
gh pr merge N --auto --squash --match-head-commit <the SHA you reviewed>
```
`--match-head-commit` merges only if the branch is still at the commit that was reviewed. A docs-only PR (`.md` files and anything under `docs/`) skips CI with `gh pr merge N --admin --squash`; GitHub's ruleset on `main` refuses `--rebase` and `--merge` there, and Claude's `guard-bash` hook denies `--admin` on anything but a docs-only squash merge.

**The one exception** (Alex, 2026-12-16): a PR that merges `main` into an umbrella or integration branch (such as `feat/ui-overhaul`) uses a real merge commit, so the branch records `main` as a parent and the next such merge doesn't re-conflict:
```bash
gh pr merge N --repo <owner/repo> --merge --match-head-commit <the SHA you reviewed>
```
Today only forge-ios allows merge commits, for its `feat/ui-overhaul`, and its "Main" ruleset keeps `main` itself squash only. Turning merge commits on in another repo goes together with a squash-only rule on that repo's `main`; GitHub then refuses a merge commit into `main` from anyone ([`claude-config.md`](claude-config.md), "GitHub settings").

**Auto-merge:** on in every h3ckman repo (forge, forge-ios, forge-android, SlicerKit, sampo-3d, OrcaCore; Alex, 2026-12-13). Once a PR is ready and nothing else needs Alex, add `--auto` to the merge command (as above, or the app's *Merge when ready*): GitHub merges it as soon as the required checks pass, so nobody waits on CI to click Merge. It never skips a required check: in forge-ios it waits for the App build whenever the PR touches the app. Not for drafts, and not for anything on the *Ask Alex before* list.

## Templates (the single source)
`tools/github/templates/` holds the issue forms (task, bug, feature, research, idea, and `config.yml`) and the PR template. They travel with the kit since Kit 1.5: each release writes them into `.github/` in every kit repo (forge-business and OrcaCore by their hand syncs) and pins them in `.claude/kit.json`, and each repo's `kit` check flags a copy that drifts ([`claude-config.md`](claude-config.md), "Releases"). OrcaCore keeps its own `ISSUE_TEMPLATE/config.yml`, which links to upstream OrcaSlicer, and its `core_build.yml`; neither is pinned. Its forms are ours since [h3ckman/OrcaCore@d71ff87](https://github.com/h3ckman/OrcaCore/commit/d71ff87f2a), and `core_build.yml`'s `type:bug` label becomes `type: Bug` in OrcaCore's Kit 1.5 hand-sync PR. forge-business got its `.github/` this way (Alex, 2026-12-23). So change a form here, never in a repo, and it reaches the repos in the next release. Forms set the issue type (`type:`) and add new issues to the Forge Project (`projects: ["h3ckman/1"]`); a path in them names forge ("forge docs/…"), so the same copy passes every repo's docs check.

## The Project: set up once by hand
`tools/github/setup.py --apply` made the fields, statuses and README, and keeps the Project private (since 2026-12-15); D-57 added Gate, Product and the views through the GraphQL API. The API can set a view's name, layout, filter and table columns, but not its grouping, sorting, board columns, roadmap dates, charts, or workflows, so those are clicks (about 10 minutes).

**Repo settings** (each repo › Settings), on in forge, forge-ios, forge-android, SlicerKit, sampo-3d and OrcaCore:
- *Auto-close issues with merged linked pull requests* (General): merging a PR closes the issues it links.
- *Allow GitHub Actions to create and approve pull requests* (Actions › General › Workflow permissions), in SlicerKit and forge-ios: the release-watch and Update SlicerKit workflows open PRs.

**What's one-time and what isn't:** views, charts and workflows are set once and then follow the items by themselves. Everything that changes per item (Status, Size, Iteration, dates, Product, Gate, milestones) goes through the API, done by `track.py`; only Gate is set by hand. Nothing here needs touching again unless a view or chart is added.

**Workflows** (Project › ⋯ › Workflows; a red mark means the workflow needs a value set before it can run). **Set up 2026-12-12 by Alex, as below:**
1. *Item added to project* → Status **Backlog**.
2. *Item closed* → **Done**; *Pull request merged* → **Done**; *Item reopened* → **In progress**; *Pull request linked to issue* → **In progress**.
3. *Auto-close issue* (closes an issue when its Status becomes Done): on.
4. *Auto-add to project*: on, filter `is:issue,pr is:open`, for each repo (forge, forge-ios, forge-android, SlicerKit, sampo-3d, OrcaCore). Each repo needs its own copy of the workflow (⋯ › Duplicate); a personal account may allow only a few, and the issue forms add new issues anyway (`projects: ["h3ckman/1"]`).
5. *Auto-add sub-issues to project*: on. *Auto-archive items*, *Code changes requested*, *Code review approved*: off.
6. *Sync with issue status* (under Statuses): off. It links the Status field both ways to GitHub's issue statuses (public preview since 2026-11-23, opt-in since 2026-12-10), so moving a card to Done would close the issue, and the workflows above would set the matching issue status instead of their own value. We don't use issue statuses, `track.py` already keeps Status current, and *Next* has no matching status. Revisit when issue statuses leave preview ([docs](https://docs.github.com/en/issues/tracking-your-work-with-issues/learning-about-issues/about-issue-statuses)).

**Views** (the tabs at the top; made by the API, finish each with ⋯ › the settings below, then Save; drag Overview to the front):
0. **Overview**, Table, filter `label:initiative`: one row per initiative with Sub-issues progress, Status, Gate, Product and dates. Complete as made; the page for stakeholders.
1. **Roadmap**, Roadmap, filter `label:initiative`: Dates = Start date → Target date; Group by **Gate**; Markers: milestones and iterations.
2. **Product map**, Board, filter `is:open -label:initiative`: Column by **Product**; Group by Gate; show Status and Size on cards.
3. **Releases**, Table, filter `-label:initiative`: Group by **Milestone**; Sort by Status.
4. **This week**, Board, filter `iteration:@current -label:initiative` (`track.py start` and `close` put items in the current iteration): Column by Status; Slice by Repository.
5. **Shipped**, Table, filter `is:closed -label:initiative`: Group by **Repository**; Sort by Closed, newest first.
6. **Backlog** (was "View 1"), Table, filter `is:open -label:initiative`: Group by **Parent issue** (the work under each initiative); Sort by Status.

**Insights** (the chart icon; "New chart"):
1. **Burn-up per milestone**: Line chart, X-axis **Time** (a historical chart), Y-axis Count of items, Group by Status; one chart per release milestone (filter `milestone:"Forge 0.1 beta"`). GitHub doesn't say whether historical charts are on every plan: if "Time" isn't offered, the metrics page covers the trend.
2. **Throughput**: Column chart, X-axis Iteration, Y-axis Count of items, filter `is:closed`.
3. **Effort shipped**: Column chart, X-axis Iteration, Y-axis Sum of Size, filter `is:closed`.
4. **By gate**: Stacked bar, X-axis Gate, Group by Status.
5. **By product**: Stacked bar, X-axis Product, Group by Status.

**Status updates** (Project › Status update; also `createProjectV2StatusUpdate` in the API): a short dated note, On track / At risk, at each milestone or every couple of weeks: a table of the initiatives with their progress and what's next, written for someone outside the work. The first one is from 2026-12-11.

## Repo settings (done by setup.py)
Secret scanning with push protection · Dependabot alerts and security updates · private vulnerability reporting · a ruleset on `main` (no deletion, no force-push) and a second, **Release note**, requiring `release-note / check` on pull requests (admins can bypass, so direct pushes still work; D-57) · wiki off · Issues on in the OrcaSlicer fork. Releases with generated notes, GitHub Pages for SlicerKit's DocC, and Discussions come when they're needed.

## Private repos
Most of the suite is public (D-28). The apps' source has to stay public under the AGPL, and so does everything they build from. A few things are better private: work that isn't for the public, or that holds personal data.
- **What can be private:**
  - tools that aren't part of the apps, such as `ui-kit-toolkit`;
  - a backup of the real printer configuration, with its serial ids and network details (`infra/pi` keeps the public templates);
  - business and launch material, in **forge-business** (DOC-11): pricing and paid plans, partners, detailed rollout and launch timing, legal work, the pitch kit, business metrics, support notes and unannounced posts. Tester and customer names stay in App Store Connect or mail; summaries only.
- **What has to stay public:** anything an app links or builds from, SlicerKit and the other packages, docs, specs and tokens.
- **Never in any repo:** secrets. They stay in the Keychain, a password manager, or gitignored local files.
- **On GitHub Free, private repos are free and unlimited, but:**
  - they get no rulesets or branch protection, so the Release note check can't be required and auto-merge is off;
  - they get no required reviewers, CODEOWNERS, wikis or Pages;
  - Actions there share the account's 2,000 included minutes a month, and macOS minutes cost about ten times Linux's.

  With no required checks, merge with `gh pr merge N --squash`; `--admin` isn't needed. Issues, the Project and `track.py` work as usual.

## Who does what
Alex asked (2026-12-09) for this to be followed for everything, automatically. Claude opens, starts, notes, and closes issues and keeps the Project fields current as routine bookkeeping on the h3ckman repos, using `track.py`. Alex can add comments, issues, or ideas any time; nothing else needs him. Posting outside these repos (OrcaSlicer upstream, other forks' authors) still needs Alex's OK.
