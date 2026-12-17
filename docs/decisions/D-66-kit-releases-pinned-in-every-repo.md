# D-66 · Forge's kit ships in numbered releases, pinned in every repo

**Status:** Proposed · **Updated:** 2026-12-17

**Why:** every Forge repo runs forge *live*: copies of the kit (`tools/claude/`: rules, agents, hooks, skills, the hooks block, `check.sh`) synced by hand into each repo and branch, a docs check read from the `~/Development/forge` checkout and, in CI, from forge `@main`, and `~/.claude` following forge `main`. On 2026-12-17 that stacked up:
- forge-ios `main` took a kit sync (h3ckman/forge-ios#324) and `feat/ui-overhaul` didn't. A protected skill file then differed between them, and every checkout between the two stopped halfway in the sandbox. Two more PRs fixed it (#328, #329), with steps Alex ran from a terminal.
- A forge-ios commit waited for a forge PR (h3ckman/forge#218) *and* a pull of forge's checkout, because the pre-commit hook runs the live docs check.
- A forge pull stopped halfway on `tools/claude/hooks` (h3ckman/forge#202).
- Each kit change costs a hand-run sync and one PR per repo, then the umbrella branches (h3ckman/forge#207).

**Decision (recommended, option 1 below):**
- **One version for the kit and the docs check:** a tag `kit-vX.Y.Z` on forge covering `tools/claude/` and `tools/docs/`, with a GitHub release whose notes come from `tools/claude/CHANGELOG.md`. Major: a repo has to act (a file moves, an agent or skill is renamed, a check fails docs that passed). Minor: a new rule, guard, check, agent or skill. Patch: fixes only.
- **Each repo pins it:** the copies it carries today, plus the docs check in `scripts/docs-check/`, plus `.claude/kit.json` naming the version, forge's commit and every copied file with its git blob SHA. Nothing reads forge live: `scripts/check.sh` runs the repo's own docs check and a new `kit` check (the copies match `kit.json`, offline); CI runs `scripts/check.sh --only docs,kit` on Linux instead of forge's workflow `@main`; `session-start` compares with `kit.json`.
- **forge pins itself too:** its `.claude/` holds copies at its pin instead of links into `tools/claude/`, so a merged kit change reaches no session until it's released. `tools/claude/` stays the source, tested by `test.sh`; forge's own docs check keeps running `tools/docs/`, so a change to it is tested on forge's docs in its own PR.
- **A release reaches every live branch in one run:** forge's Kit release workflow (Linux) tags the version, then, as a GitHub App, writes the copies into `main` and every branch in each repo's "Shared branches" ruleset, runs the repo's docs and kit checks on the result, and opens one PR per branch with the note `Under the hood: Kit X.Y.Z.` App tokens start CI as usual. A PR whose checks passed in the run gets auto-merge; one that failed stays open and fails the run.
- **`~/.claude` installs from a tag:** `install.sh --release kit-vX.Y.Z` installs the user part (the settings fragment, and the user-level guard if D-65 adds one) and records the version; `--check` compares with that. A user-level guard ships in the same tag as the repos' hooks.
- **The freeze:** from the day `kit-v1.0.0` reaches every repo, repos change only by releases. forge `main` may take kit changes at any time, since nothing runs them. Patch releases go out whenever a fix is needed: a guard that blocks valid work, a wrong check result, a broken path, a security hole, and nothing new. Minor and major releases go out at wave boundaries, cut by the director on the checklist in [`plans/kit-releases.md`](../plans/kit-releases.md).
- **Protected files** (`.claude/agents`, `hooks`, `skills`, `settings.json`, `scripts/check.sh`, the docs check) are written by the workflow on GitHub and by the director's plain main-checkout pulls, never inside the sandbox. A worktree crosses a release once, when it takes its base afterwards; `guard-bash` refuses that crossing inside the sandbox, with the fix, so it never stops halfway.
- **Links into sibling repos** stay as they are: the docs check reads a sibling clone when one is beside the repo and skips otherwise. They're the links' targets, not tooling, so there's nothing to pin.

**Alternatives:**

| Option | Offline, fresh clone, worktree | CI | Protected writes per release | Why not |
|---|---|---|---|---|
| 1. Pinned copies, a version file, a release workflow (recommended) | Everything is in the repo | Linux only, the repo's own copy | None by hand: GitHub writes them; one guarded crossing per open worktree | Needs a GitHub App that Alex creates; about 12 bot PRs per release |
| 2. A versioned Claude Code plugin for the kit, plus a pinned docs check | Plugin cached per user; a fresh clone needs it installed | Not covered: hooks are Claude-only, the docs check still needs pinning | `settings.json` only | A plugin can't carry rules ("A `CLAUDE.md` at the plugin root isn't loaded"); it ignores an agent's `hooks` frontmatter, so `agent-guard` breaks; names get a prefix (`forge-kit:architect`); marketplaces are one per user, so one version per Mac, not per repo; it undoes the switch-over (h3ckman/forge#214). Still a fit for a user-level-only guard (D-65) |
| 3. Kit as pinned copies, docs check fetched by tag at run time | Needs forge cloned beside it with the tag, or the network, or a cache | A cross-repo checkout at the tag | As option 1 | Fails offline in a fresh clone without forge; a cache in `~/.cache` to manage. Saves about 1,500 lines per repo, which the workflow keeps in step anyway |
| 4. Today's hand syncs, plus "merge into the umbrella the same day" (the baseline) | As today | Docs check from forge `@main` | Alex from a terminal, about 6 to 12 PRs per change | Every forge change can still block every repo; the same-day step depends on someone remembering it |
| Subtree or submodule | Submodule: an extra clone step | Extra checkout | As option 1 | D-02 rules out submodules; Claude Code needs the files in fixed `.claude/` folders, not under one prefix, so a subtree doesn't fit |

**Consequences:**
- **For Alex,** once: create the GitHub App, add its ID and key to forge, and install `~/.claude` from the first tag ([`plans/kit-releases.md`](../plans/kit-releases.md), "What Alex creates"). After that, he installs only when a release's notes say the user part changed.
- **For each repo:** `.claude/kit.json` and `scripts/docs-check/` arrive with the first release; its docs-check workflow calls `scripts/check.sh --only docs,kit` instead of forge `@main`; bot PRs arrive on `main` and its live branches and merge themselves when green.
- **Cost:** about 12 PRs per release, Linux only, a few minutes each; no repo's macOS jobs run for changes under `.claude/`, `scripts/check.sh` or `scripts/docs-check/` (checked 2026-12-17). Upkeep: the workflow, the `kit` check and `CHANGELOG.md`.
- **D-64 changes with it:** "forge is the source" now means "forge releases it"; changing the check is a forge PR, then a release, not a PR per repo.
- **Revisit** if other people or cloud sessions work in the repos (a plugin for the user part), or when GitHub offers shared files across a personal account's repos.

Raised in [h3ckman/forge#220](https://github.com/h3ckman/forge/issues/220), under [h3ckman/forge#185](https://github.com/h3ckman/forge/issues/185).
