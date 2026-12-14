# D-62 · The repos stay side by side: no monorepo, no submodules

**Status:** Proposed (Alex, 2026-12-14). It withdraws D-35's 2026-12-11 parent-repo update, which was never carried out. D-02 and D-21 stand. · **Updated:** 2026-12-14

**Why:** The goal was one checkout for every session. Both ways of getting one cost more than they save.
- **`forge` as the parent of submodules** (D-35, 2026-12-11):
  - Every session works in its own git working tree, and git calls several checkouts of a superproject experimental and "NOT recommended".
  - A 2026-12-14 spike confirmed it: in a new working tree the submodules are empty, and once filled they sit on detached commits.
  - Pointers need bumping, and a change across repos is still one PR per repo.
- **Moving the apps into `forge`:** the apps lose their own history, issues, CI and licence line (apps AGPL-3.0 and libraries MPL-2.0, D-23; a paid app later, D-38; SlicerKit perhaps upstream, D-22). forge-ios's 421 MB history would come with them.

**Decision:**
- **The repos stay side by side** under `~/Development` (D-02): forge, forge-ios, forge-android, SlicerKit and ViewportKit. A new platform is a new repo beside them, named `forge-<platform>` (`forge-web`, `forge-mac`, …). No monorepo, no submodules.
- **Work across repos is one session per repo,** coordinated by the orchestrating session. A change across repos is one PR per repo, linked, and the shared parts (tokens, catalogue, specs) keep their sync checks.
- **Sessions read sibling repos by path** when they need the context, and write only in their own repo. Every repo commits the same `.claude/settings.json` and hooks ([forge#128](https://github.com/h3ckman/forge/issues/128)), so every session behaves the same. No `--add-dir`.
- **Revisit if work across repos becomes the common case.** The fallback is a workspace script that creates working trees of each repo inside a session, with no submodules.

**Alternatives:** the two above, and `--add-dir` for each session (Alex doesn't want that).

**Consequences:** nothing moves. D-35's 2026-12-11 update and [forge#35](https://github.com/h3ckman/forge/issues/35) close as withdrawn, `docs/plans/forge-parent-repo.md` won't be written, and the polish plan keeps the separate repos.

Raised in [h3ckman/forge#35](https://github.com/h3ckman/forge/issues/35).
