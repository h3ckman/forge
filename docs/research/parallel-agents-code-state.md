# Parallel agents and code state: where many agents and one person should hold code, and how it should move

_Researched 2026-12-17 ([h3ckman/forge#226](https://github.com/h3ckman/forge/issues/226)). Tools change monthly; re-check before relying on it. Refresh in place and update this date. (unverified) marks single-source or second-hand claims. Read without reference to our own setup; our setup is compared with it at the end, under "What it means for us"._

## TL;DR
- **One checkout per agent is universal.** Local tools give each agent a git worktree (Claude Code, the Codex app, Cursor's local agents, nearly every open-source orchestrator); cloud agents give each task a VM or container with its own clone (Codex cloud, Copilot, Jules, Devin, Cursor's cloud agents). Worktrees isolate files, not the runtime: ports, databases, dependencies and build caches are each tool's or each team's problem.
- **Work comes back as one branch and one pull request, usually into the default branch.** No agent vendor documents integration or umbrella branches between an agent's branch and `main`. Trunk-based practice now says so for agents outright: "each of those agent sessions is a short-lived feature branch", bound by the two-day rule, and every parallel branch "is a merge you have not yet done".
- **Claude Code's own model is narrow and opinionated:** a worktree per session or subagent under `.claude/worktrees/`, cut from the remote's default branch (`fresh`) or from local `HEAD`, never from a named branch; cleanup judged by git state; the desktop app's worktree optional, with a branch prefix, auto-archive on merge and about 30 days' grace for dirty worktrees.
- **The limit is review and verification, not agent count.** Multi-agent systems cost about 15× the tokens of a chat, and "most coding tasks involve fewer truly parallelizable tasks than research" (Anthropic); writes should stay single-threaded (Cognition); inter-agent misalignment is about a third of multi-agent failures (MAST); AI-heavy teams merge 98% more PRs while review time grows 91% (Faros).
- **Safety comes from testing the combined result at an exact commit:** merge queues and the "not rocket science" rule test each change on top of the latest base; GitHub voids approvals when the diff changes; stacked pull requests are native on GitHub since 2026-10-06 and land through the merge queue as one group.

## 1. Ways to hold code in parallel
| Unit | What it isolates | Cost | What goes wrong | Source (checked 2026-12-17) |
|---|---|---|---|---|
| Separate clone | Files, refs, config, hooks | Full `.git` per copy; refs drift until fetched | Copies drift silently; sync only by fetch and push | [git-clone](https://git-scm.com/docs/git-clone) |
| `clone --shared` / `--reference` | Files and refs; objects borrowed | Small | "possibly dangerous": the source deleting objects can corrupt the clone | [git-clone](https://git-scm.com/docs/git-clone) |
| Git worktree | Files, `HEAD`, index; shares objects, refs, config, hooks, logs | One working tree per agent; build output per tree | One branch per worktree; shared `.git` lock contention; runtime not isolated | [git-worktree](https://git-scm.com/docs/git-worktree), [gitrepository-layout](https://git-scm.com/docs/gitrepository-layout) |
| Container or VM per agent, local | Files plus runtime (ports, DBs) | Image, daemon, slower start | Heavier; container-use, the best-known tool, is archived | [dagger/container-use](https://github.com/dagger/container-use) |
| Cloud VM per task | Everything, off the machine | Vendor compute; no local disk | Only the pushed branch comes back; environment snapshots go stale | vendor docs in section 3 |

**Worktrees isolate code, not runtime.** "Worktrees give you code isolation, not runtime isolation": two dev servers fight over a port, migrations race on one database, and each worktree starts without dependencies ([pardel.dev, 2026-03-14](https://www.pardel.dev/2026/03/14/run-parallel-claude-code-agents-without-conflicts)). incident.io, running four to seven at once, found "juggling databases, ports, and local services … quickly becomes unwieldy" ([2025-06-27](https://incident.io/blog/shipping-faster-with-claude-code-and-git-worktrees)). Trunk-based development lists the same clashes: ports, databases, container names and caches ([short-lived feature branches](https://trunkbaseddevelopment.com/short-lived-feature-branches/)).

## 2. Claude Code's own model, in depth
Read from the `.md` form of each page and the docs' search endpoint (`code.claude.com/docs/.well-known/search`), 2026-12-17. Quotes are exact.

### Worktrees from the CLI ([worktrees](https://code.claude.com/docs/en/worktrees))
- **Start:** "Pass `--worktree` or `-w` with a name to create a worktree and start Claude in it. By default, the worktree is created under `.claude/worktrees/<name>/` at your repository root, on a new branch named `worktree-<name>`." Claude can also move itself in mid-session with the `EnterWorktree` tool, and between worktrees under `.claude/worktrees/` by path; "the previous worktree stays on disk untouched".
- **Base:** "`"fresh"` (default): branch from the repository's default branch on the remote, usually `main`" · "`"head"`: branch from your current local `HEAD`, so the worktree carries your unpushed commits … Inside a worktree, `"head"` resolves to that worktree's `HEAD`". And: "You can't set `worktree.baseRef` to a branch name. To start a worktree from a specific existing branch, create it with git directly." For `fresh` it fetches the default branch if the repo hasn't been fetched in 24 hours, capped at five seconds.
- **From a pull request:** `claude --worktree "#1234"` fetches `pull/<n>/head` into `.claude/worktrees/pr-<n>`.
- **Gitignored files:** `.worktreeinclude` (`.gitignore` syntax) copies matching gitignored files such as `.env` into every worktree Claude creates, desktop sessions included. Best practices: "it copies rather than links, so `node_modules` in there would mean a full copy per worktree. For large directories there's the `worktree.symlinkDirectories` setting" ([best practices](https://code.claude.com/docs/en/best-practices#run-sessions-in-parallel)).
- **Cleanup on exit:** Claude "checks for work: changed or untracked files, uncommitted work inside checked-out submodules, and new commits. Your gitignored files, such as `.env`, don't count, so you can lose them at exit." A clean unnamed session's worktree and branch go automatically; a named one asks; one with work asks keep or remove, and "Removing deletes the worktree directory and its branch, along with all the work in them". Another session in the worktree keeps it. `-p` runs are never cleaned up and stay locked.
- **Reusing a name:** "If you remove a worktree with `git worktree remove` and later reuse its name, Claude Code overwrites the `worktree-<name>` branch without checking for unmerged commits." A reopened worktree resets to the default branch only when clean and merged, and never under the sandbox: "If you use the sandbox with the `"fresh"` base, run `git fetch origin`, then pass a new name".
- **Isolation is enforced:** an isolated session can't edit files in the main checkout, run commands there, or point git at it through `git -C`, `--git-dir`, `GIT_DIR`, `GIT_WORK_TREE` or a `cd`. What still gets through: `cp`, shell redirects, and git paths worked out inside a script.

### Subagents ([worktrees](https://code.claude.com/docs/en/worktrees#isolate-subagents-with-worktrees), [sub-agents](https://code.claude.com/docs/en/sub-agents))
- `isolation: worktree` in a subagent's frontmatter, or on the spawn call. When it finishes: "Changed files, untracked files, or new commits: the worktree stays until it qualifies for the periodic sweep" · "A clean `git status` and no new commits: Claude Code can remove the worktree right away."
- "Subagent worktrees use the same base branch as `--worktree`, so they branch from your repository's default branch unless `worktree.baseRef` is set to `"head"`."
- The subagent takes its instructions from the main conversation, and doesn't load the worktree branch's own `CLAUDE.md` or `.claude/rules/`.
- **The sweep:** worktrees made for subagents and background sessions go once older than `cleanupPeriodDays` (default 30), unless they hold changes, untracked files or unpushed commits. Claude takes a `git worktree lock` on each while its agent runs, and "never releases a lock you set yourself".

### Background sessions and agent view ([agent view](https://code.claude.com/docs/en/agent-view))
- "Before editing files, Claude moves the session into an isolated git worktree under `.claude/worktrees/`" (setting `worktree.bgIsolation`, default `"worktree"`).
- How work is kept: "Commit and push: Claude commits without asking, and pushes the branch when the repository has a remote. Draft pull request: Claude opens one when the task calls for it … Never: pushing to `main` or `master`, force-pushing, and merging."
- "Claude ends the job with a report saying what it did and where the work is: a path, a branch, a pull request, or the answer itself."
- `/fork` copies a session into a background session that "create[s] a worktree of its own before making code changes"; when the original is on a branch, a copy whose task builds on that work is told "to base its new branch on yours".
- Deleting from agent view removes the worktree "including uncommitted changes"; unpushed commits block deletion ([errors](https://code.claude.com/docs/en/errors#worktree-has-commits-that-are-not-pushed-anywhere)).

### The desktop app ([desktop](https://code.claude.com/docs/en/desktop#run-a-session-in-its-own-worktree))
- "By default, **Worktree** is off and Claude works in the project folder itself." Worktrees live in `<project-root>/.claude/worktrees/` unless **Worktree location** says otherwise; a **Branch prefix** is prepended "to every worktree branch name".
- The `worktree.baseRef`, `sparsePaths` and `symlinkDirectories` settings are "not used for the worktree that the Code tab creates for a session". The app's base ref and default branch name are not documented (unverified).
- A desktop worktree session "reads project configuration such as settings, hooks, skills, agents, commands, and `.mcp.json` servers from the main checkout's root. Hook commands run in that root … `CLAUDE.md` files and `.claude/rules/` still load from the worktree" ([worktrees](https://code.claude.com/docs/en/worktrees#what-worktrees-share-with-the-main-checkout)).
- **Archive:** "If the only changes are untracked files: commit the ones you want to keep before a pull request that Claude opened in the session merges, because Desktop can then delete them without asking." "In any other case with uncommitted changes: the worktree stays on disk … Desktop removes both about 30 days after the session is archived". **Auto-archive sessions after PR merge or close** is a setting. Whether archive deletes the session's branch is not documented (unverified).
- **PR monitoring:** Auto-fix wakes the session on CI failures and review comments; "**Merge when ready**: turns on GitHub's auto-merge … Desktop requests a squash merge unless the base branch uses a merge queue".

### Coordination features
- **Cross-session messaging** ([page](https://code.claude.com/docs/en/cross-session-messaging)): "A message is a piece of text one Claude writes to another, never the sender's conversation history or files." Its listed use: "Coordinate parallel worktrees: … Claude can tell the other sessions what landed." A message "can't approve anything".
- **Agent teams** ([page](https://code.claude.com/docs/en/agent-teams)): "experimental and disabled by default"; "No nested teams"; "Agent teams don't isolate teammates in worktrees, so partition the work" ([agents](https://code.claude.com/docs/en/agents)).
- **The five ways to run in parallel** ([agents](https://code.claude.com/docs/en/agents)): subagents, agent view, agent teams, dynamic workflows and projects (cloud threads, public beta). `/batch` splits one change into "5 to 30 worktree-isolated subagents" where "each unit gets its own worktree and opens a PR or reports what happened".
- **Reviewing:** "A second session is also the easiest independent reviewer you can get. One session writes … another reviews … without having watched it being written" ([best practices](https://code.claude.com/docs/en/best-practices#run-sessions-in-parallel)).

### Sandbox and git ([sandbox reference](https://code.claude.com/docs/en/sandbox-reference#git-data))
- "A sandboxed command can write to parts of your repository's `.git` folder. If it plants malicious files there, git may write files or run programs outside the sandbox … If you block writes, git commands that write, such as `git commit`, fail inside the sandbox."
- Worktrees share the main `.git`; with the sandbox, `git commit` works at the worktree's root but fails with `index.lock` from a subdirectory.
- The docs describe no case of a branch switch stopping halfway inside the sandbox; git's own docs describe none either (unverified that it is documented anywhere).

### GitHub Actions ([github-actions](https://code.claude.com/docs/en/github-actions), [action usage](https://github.com/anthropics/claude-code-action/blob/main/docs/usage.md))
`claude-code-action` pushes commits and opens PRs; `branch_prefix` defaults to `claude/`, `base_branch` is configurable. "GitHub doesn't trigger workflows on commits made with the default `GITHUB_TOKEN`."

### Settings that bear on code state
| Setting | Behavior | Default |
|---|---|---|
| `worktree.baseRef` | `fresh` (remote default branch) or `head` (local `HEAD`); no branch names | `fresh` |
| `worktree.bgIsolation` | background sessions edit in a worktree, or in place | `worktree` |
| `worktree.symlinkDirectories` | symlinks large directories (such as `node_modules`) into worktrees | unset |
| `worktree.sparsePaths` | sparse checkout of listed paths | unset |
| `cleanupPeriodDays` | transcript retention, and the age for sweeping orphaned worktrees | 30 |
| `crossSessionInbound` | accept, hold or refuse other sessions' messages | by mode |

## 3. Other agents
| Agent | Where state lives | Gets the repo | Hands back | Parallel | Source |
|---|---|---|---|---|---|
| Codex app and CLI | Local checkout, or managed worktrees in `$CODEX_HOME/worktrees` | HEAD of the chosen branch; detached HEAD; uncommitted edits carry over | "Create branch here", commit, PR; "Hand off" to local | Many; keeps the newest 15, snapshots before deleting | [git worktrees](https://learn.chatgpt.com/docs/environments/git-worktrees) |
| Codex cloud | A workspace per task | "the selected branch or commit SHA" (legacy docs) | Commit or PR from the web | Separate per task | [cloud](https://learn.chatgpt.com/docs/cloud) |
| Cursor, now Grok Build (unverified rename) | Local worktrees, or cloud VMs | Cloud: clones and "work[s] on a separate branch" | `/apply-worktree` locally; cloud pushes "merge-ready PRs" | 25 worktrees per machine; cleanup "does not read git status" | [worktrees](https://docs.grok.com/build/agents-window/configuration/worktrees), [cloud agent](https://docs.grok.com/build/agents-window/cloud-agent) |
| GitHub Copilot cloud agent | Actions runner or cloud sandbox | Clones the branch given | Pushes only to one `copilot/` branch; draft PR "must be reviewed and merged by a human" | Several sessions; one branch and PR per task | [about](https://docs.github.com/en/copilot/concepts/agents/coding-agent/about-coding-agent), [risks](https://docs.github.com/en/enterprise-cloud@latest/copilot/concepts/agents/cloud-agent/risks-and-mitigations) |
| Google Jules | Short-lived VM per task | Default branch preselected | "Publish branch" or "Publish PR" | 3 / 15 / 60 tasks by plan | [docs](https://jules.google/docs/code/) |
| Devin | VM per session from a snapshot | Pre-cloned; snapshot rebuilt about daily | PRs; answers PR comments; a manager Devin can spawn children | Parallel sessions | [environment](https://docs.devin.ai/onboard-devin/environment.md) |
| Aider | Your working tree | Whatever is checked out | Commits each edit on the current branch | None built in | [git](https://aider.chat/docs/git.html) |

## 4. Open-source tools for parallel agents
Found with `gh search repos` (stars, last push and license as of 2026-12-17); read on GitHub only.
| Tool | Stars · license | What it does about state |
|---|---|---|
| [BloopAI/vibe-kanban](https://github.com/BloopAI/vibe-kanban) | 29k · Apache-2.0 | Worktree per task from a target branch, `vk/…` branches; PR or rebase; copies `node_modules` per worktree; says it is sunsetting |
| [max-sixty/worktrunk](https://github.com/max-sixty/worktrunk) | 13k · Apache-2.0 | Worktree CLI; PR or local squash-and-fast-forward `wt merge`; shares `target/` and `node_modules/` by copy-on-write; per-worktree ports |
| [smtg-ai/claude-squad](https://github.com/smtg-ai/claude-squad) | 9.0k · AGPL-3.0 | Worktree plus tmux per session; commit and push the branch |
| [automazeio/ccpm](https://github.com/automazeio/ccpm) | 8.5k · MIT | One worktree per epic shared by agents "scoped to their own files"; GitHub Issues for tracking |
| [generalaction/emdash](https://github.com/generalaction/emdash) | 6.4k · Apache-2.0 | Worktree and branch per agent, local or SSH; review diffs, open PRs, watch CI |
| [dagger/container-use](https://github.com/dagger/container-use) | 4.1k · Apache-2.0, archived | Container plus branch per agent; `merge` or `apply` back |
| [stravu/crystal](https://github.com/stravu/crystal) | 3.1k · MIT, deprecated | Worktree per session |
| [kunchenguid/treehouse](https://github.com/kunchenguid/treehouse) | 2.0k · MIT | A pool of reused worktrees, so dependencies and build caches survive; refuses to hand out one with unmerged work |
| [standardagents/dmux](https://github.com/standardagents/dmux) | 1.8k · MIT | Worktree per tmux pane; merge locally or open a PR |
| [kbwo/ccmanager](https://github.com/kbwo/ccmanager) | 1.3k · MIT | Worktree per session; shows ahead/behind the parent branch |
| [johannesjo/parallel-code](https://github.com/johannesjo/parallel-code) | 1.1k · MIT | Worktree per task, optional container; links ignored directories; second-model review |
| [vegardjorg/ravenseat](https://github.com/vegardjorg/ravenseat) | 234 · MIT | Worktree per task; merges locally one at a time, gated on checks tied to the SHA; heavy checks take turns |
| [sauravpanda/bonsai](https://github.com/sauravpanda/bonsai) | 9 · MIT | Cleans up stale Claude Code worktrees, protecting unpushed, dirty and open-PR ones |

Every tool isolates with one worktree (or container) per agent and hands back one branch; only ccpm puts several agents on one shared branch (per epic), and none layers integration branches between that and the base. Build caches are the main spread: copy (vibe-kanban), share by copy-on-write or symlink (worktrunk, parallel-code), or reuse a pool (treehouse).

## 5. Git worktree facts ([git-worktree](https://git-scm.com/docs/git-worktree))
- Worktrees share "everything except per-worktree files such as `HEAD`, `index`, etc." All `refs/` are shared except `refs/bisect`, `refs/worktree` and `refs/rewritten`; `config` and `hooks` are shared unless `extensions.worktreeConfig` is on.
- A branch can be checked out in only one worktree: `add` "will refuse to create the worktree (unless `--force` is used)".
- `remove`: "Only clean worktrees … can be removed. Unclean worktrees … can be removed with `--force`." Removing a worktree leaves its branch and commits in the shared repo.
- `lock` stops pruning, moving and deleting; `git gc` prunes missing worktrees' records after three months (`gc.worktreePruneExpire`).
- `git switch` "is aborted however if the operation leads to loss of local changes"; it is not documented as atomic when a write fails partway (unverified either way).

## 6. Local versus remote
- **Local (one `.git`):** commits are visible to every worktree at once, with no push; the cost is a shared lock and shared refs. Local-merge tools (worktrunk's `wt merge`, ravenseat, dmux, uzi) suit one person integrating their own agents' work on one machine; ravenseat pushes nothing "until you explicitly ask".
- **Remote (push, PR, fetch):** every vendor whose agent runs off the machine hands back through a pushed branch and a PR, and the PR is where review, CI and the human's approval meet. Claude Code's background sessions push by default and open draft PRs.
- **Drift:** local refs move only on fetch; Claude Code's `fresh` base fetches the default branch when it is more than 24 hours stale. Tools show ahead/behind (ccmanager, worktrunk) or sync worktrees from base on demand (bonsai `sync`). Nothing fetches feature branches for you.

## 7. Branch topology
| Topology | What the sources say |
|---|---|
| Trunk-based, short-lived branches | A branch should "only last a couple of days"; "Time spent waiting for review counts towards the branch's short life"; "the unit is one developer and their coding agents"; "each of those agent sessions is a short-lived feature branch" ([TBD](https://trunkbaseddevelopment.com/short-lived-feature-branches/)) |
| Parallel worktree branches | "every one is a merge you have not yet done … the beginning of long-lived feature branches, just spread sideways rather than lengthways" (same page) |
| Integration branch per team or wave | A team integrates there, then "carries out a separate effort to integrate with the project mainline" ([Fowler](https://martinfowler.com/articles/branching-patterns.html)); "branches diverge exponentially as they run without integrating" |
| Long-lived project or umbrella branch | "Shared branches off mainline/main/trunk are bad at any release cadence" ([TBD](https://trunkbaseddevelopment.com/)); with more than one developer on a branch it becomes "more and more like a release branch" ([TBD](https://trunkbaseddevelopment.com/youre-doing-it-wrong/)) |
| Stacked PRs | Small dependent changes reviewed one by one while work continues; native on GitHub since [2026-10-06](https://blog.github.com/changelog/2026-10-06-stacked-pull-requests-generally-available/): "A stack now enters and lands through the merge queue as a single merge group"; same-repo only; Graphite, git-spice, ghstack, spr and Meta's Sapling do the same by tool |
| Merge queue | Ensures "the pull request's changes pass all required status checks when applied to the latest version of the target branch"; batches PRs into one run; needs the `merge_group` trigger ([GitHub](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/configuring-pull-request-merges/managing-a-merge-queue)) |
| Long work on trunk without branches | Branch by abstraction and feature flags; flags need CI per meaningful permutation and "often get forgotten" ([TBD](https://trunkbaseddevelopment.com/feature-flags/)) |

**Monorepo practice.** Google develops at head with release-only branches and flags in place of development branches, reviewing and testing every change before submit (Potvin and Levenberg, [CACM 2016](https://cacm.acm.org/research/why-google-stores-billions-of-lines-of-code-in-a-single-repository/); full text unreachable, details via [reading notes](https://github.com/florian/reading-notes/blob/master/papers/003_Why_Google_Stores_Billions_of_Lines_of_Code_in_a_Single_Repository.md), unverified). Meta works in stacks of small commits, each reviewed alone, and built Sapling for them ([Meta, 2022](https://engineering.fb.com/2022/11/15/open-source/sapling-source-control-scalable/)). Neither uses integration branches for day-to-day work.

## 8. Review and verification
- **What voids a review:** GitHub dismisses an approval as stale when "commits are pushed that affect the diff", or requires approval of "the most recent reviewable push" ([protected branches](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-protected-branches/about-protected-branches)). Auto-merge turns off when someone without write access pushes ([auto-merge](https://docs.github.com/en/pull-requests/collaborating-with-pull-requests/incorporating-changes-from-a-pull-request/automatically-merging-a-pull-request)).
- **Each piece versus the whole:** "even a clean merge can hide semantic conflicts" ([Fowler](https://martinfowler.com/bliki/SemanticConflict.html)); GitHub's loose checks admit "Status checks may fail after you merge". The "not rocket science rule", "automatically maintain a repository of code that always passes all the tests", led to bors, which tests the merge commit and fast-forwards only on a pass ([Cipriani, 2022](https://tylercipriani.com/blog/2022/02/17/its-still-not-rocket-science/)). A merge queue's commit has "a different `sha` from the pull request": what lands is the reviewed change on the newest base.
- **Independent review:** Copilot's drafts need a human, and the requester's own approval doesn't count ([review](https://docs.github.com/en/copilot/how-tos/use-copilot-agents/coding-agent/review-copilot-prs)); Claude Code suggests a second session that didn't watch the writing; parallel-code and Cognition use a second model so "an agent never grades its own work".
- **Evidence tied to a commit:** ravenseat ties each check record to the commit SHA it ran on and re-checks after merge. No source covers screenshots specifically; the general rule (approval and checks belong to a SHA) covers them.

## 9. Hierarchy: coordinators and workers
- **Anthropic's research system** ([2025-06-13](https://www.anthropic.com/engineering/multi-agent-research-system)): orchestrator and workers; "multi-agent systems use about 15× more tokens than chats"; "Simple fact-finding requires just 1 agent", comparisons "2-4 subagents", complex research "more than 10"; early versions spawned "50 subagents for simple queries"; synchronous waits "creat[e] bottlenecks"; "most coding tasks involve fewer truly parallelizable tasks than research".
- **Cognition** ([2025-06-12](https://cognition.com/blog/dont-build-multi-agents), [2026-04-22](https://cognition.com/blog/multi-agents-working)): first "just use a single-threaded linear agent"; then multi-agent works when "writes stay single-threaded and the additional agents contribute intelligence rather than actions". Failures: managers "overly prescriptive"; "Agents assume they share state with their children when they don't".
- **MAST** ([arXiv 2503.13657](https://arxiv.org/abs/2503.13657)): 14 failure modes across seven frameworks; failure rates 41% to 86.7%; roughly 44% system design, 32% inter-agent misalignment, 24% verification (sums of the paper's figures).
- **Kim et al.** ([arXiv 2512.08296](https://arxiv.org/abs/2512.08296)): multi-agent setups gain up to 80.8% on decomposable tasks and lose up to 70% on sequential ones; setups without central verification amplify errors.
- **Anthropic's C compiler** ([2026-02-05](https://www.anthropic.com/engineering/building-c-compiler)): 16 agents, each in its own container and clone; "Merge conflicts are frequent"; on one shared bug every agent fixed it and they "overwrite[d] each other's changes … 16 agents running didn't help" until the work was split by file.
- No source measures how many management layers help. Every documented hierarchy has one coordinator over workers; Claude Code's agent teams allow "No nested teams".

## 10. Lifecycle, disk and caches
- **Uncommitted work is the usual loss.** Claude Code issues report auto-cleanup deleting ten days of uncommitted work ([#46444](https://github.com/anthropics/claude-code/issues/46444)), lock contention at 10+ agents leaving work for cleanup to delete ([#55724](https://github.com/anthropics/claude-code/issues/55724)), and one session's cleanup discarding another's, fixed with a lock naming the owner ([#74386](https://github.com/anthropics/claude-code/issues/74386)). Cursor's cleanup "does not read git status". Codex snapshots before deleting.
- **Build caches multiply.** Cargo puts "a full `target/` inside every worktree" ([report](https://github.com/gurkanindibay/ai-powered-engineering/issues/384)); Xcode keeps a DerivedData folder per project path, so per worktree, which outlives the worktree (unverified write-up; `xcodebuild -derivedDataPath` sets it). Fixes in use: share by copy-on-write or symlink, reuse a fixed pool of worktrees (treehouse), or fewer concurrent builds (ravenseat's "heavy check runs take turns").
- **Session state outlives the code.** Anthropic's long-running agents leave a progress file and commits so the next session can start clean ([2025-11-26](https://www.anthropic.com/engineering/effective-harnesses-for-long-running-agents)).

## 11. What fails in practice
| Failure | Seen in |
|---|---|
| Lost uncommitted or unpushed work at cleanup | Claude Code issues above; Cursor by design |
| Agents overwriting each other on shared files | C compiler; agent teams' docs; Cognition's Flappy Bird |
| Merge conflicts and semantic conflicts between parallel branches | C compiler; HN "merge hell" ([thread](https://news.ycombinator.com/item?id=45489884)); Fowler |
| Shared `.git` contention | "all containers on your laptop are contending on the same git database" (same thread); `index.lock` failures (#55724) |
| Ports, databases, missing dependencies | incident.io; pardel.dev |
| Disk from per-worktree build output | Cargo report; Xcode write-up (unverified) |
| Human review as the bottleneck | "the natural bottleneck on all of this is how fast I can review the results" ([Willison, 2025-10-05](https://simonwillison.net/2025/Oct/5/parallel-coding-agents/)); Faros: PRs merged +98%, review time +91% ([2025-07-23](https://www.faros.ai/blog/ai-software-engineering)) |
| Tokens and money | 15× tokens (Anthropic); about $20,000 for the C compiler |

## What it means for us
Our setup, read after the research above: the session rules and skills in `tools/claude/`, [`guides/github.md`](../guides/github.md), [`guides/claude-config.md`](../guides/claude-config.md), D-02, D-64, D-65, D-66, the friction log ([h3ckman/forge#202](https://github.com/h3ckman/forge/issues/202)) and the live state on 2026-12-17. The incident numbers are D-67's.

| Practice (section above) | What we do | The gap | Incidents |
|---|---|---|---|
| One checkout per agent, never moved to another branch (1, 2) | One app worktree per writing session; reviewer and verifier sessions sometimes move an existing worktree between branches | A worktree that changes branch crosses whatever differs, protected `.claude` files included | 1 |
| Cut from the default branch or local `HEAD`; "You can't set `worktree.baseRef` to a branch name" (2) | The app cuts each worktree from `origin/main`; the child then switches it to a wave branch (`git switch -c x origin/feat/<wave>`) | Every child starts by crossing from `main` to an integration branch inside the sandbox | 1, 3 |
| One session, one branch, one PR; archived at merge (2) | Children with "work after merge", unarchived by their parent | Fights auto-archive; an unarchived session comes back on its old scratch branch | 2 |
| Short-lived branches into trunk, two days at most (7) | Engineer branch → wave branch (`feat/baseline-finish`) → umbrella (`feat/ui-overhaul`) → `main`. On 2026-12-17 the umbrella was 11 squashed waves and 585 files ahead of `main`, and the wave branch 9 commits ahead of the umbrella | Two long-lived shared branches. Kit releases, fixes and `main` must each be merged into both, and local copies of them drift | 1, 3, 6, 9 |
| Test the combined result before it lands (7, 8) | PRs into wave branches skip the app build; the umbrella's PR into `main` runs it once per project (UI overhaul, UO-9) | Conflicts between waves surface once, at the end; `main`'s nightly is the first full run | 6 |
| Review and evidence tied to the head SHA (8) | "Approved at <SHA>" entries, voided by a new push | Pictures and other evidence carry no SHA | 7 |
| One coordinator over workers; writes single-threaded (9) | Up to three session levels below the director; managers relay | Each level adds a message queue and, today, a branch | 4, 9 |
| Messages carry findings; state lives in files (2) | State in issues and briefs; instructions also sent by message | Instructions cross in queues | 4 |
| Build caches: share, pool or cap them (10) | Xcode's default DerivedData per worktree; two build slots; folders deleted when a session is archived | Six forge-ios DerivedData folders of about 2.2 GB each, and 13 GB of forge-ios worktrees, on 2026-12-17 | 5 |
| The main checkout is the configuration root, not a workspace (2) | The director pulls it by hand, since desktop sessions read hooks and settings from it | A chained `cd … && git pull` ran in the sandbox | 8 |
| Merge queue (7) | None. GitHub offers it for public repos owned by an organization, not by a personal account ([changelog, 2023-07-12](https://blog.github.com/changelog/2023-07-12-pull-request-merge-queue-is-now-generally-available/)); `h3ckman` is a personal account | No batched test of the combined result | 6 |
| Native stacked PRs, "available on all github.com plans" (7) | Our own stacking rule, retargeted by hand | — | 9 |

The options and the recommendation are in [D-67](../decisions/D-67-one-layer-into-main.md).
- Licenses, if a tool were adopted: the table's MIT and Apache-2.0 tools are compatible with D-23; claude-squad is AGPL-3.0 (run as a separate tool only). We propose adopting none.
