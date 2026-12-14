# D-62 · One repo for Thingforge's apps; the libraries keep their own

**Status:** Proposed (Alex's direction, 2026-12-14). Whether the libraries are also checked out inside forge as submodules is open: the recommendation is no (below). · **Updated:** 2026-12-14

Replaces D-35's repo layout and its 2026-12-11 update (forge as the parent of submodules), and updates D-02 and `platforms.md` #9. D-21, D-28 and D-31 stand.

**Why:**
- **Work that changes together is split across repos.** A screen lives in forge-ios, while its tokens, specs, catalogue, AI instructions, decisions and docs live in forge. That makes every such change:
  - two PRs;
  - a sync check ("Tokens match forge", "Catalogue matches forge");
  - a docs pass over two repos.

  On 2026-12-14 the audits found docs contradicting each other across the repos.
- **CI time is the bottleneck.** Paired PRs double the runs, and the macOS queue is where the time goes.
- **Sessions need one checkout that holds everything.** Cross-repo set-ups keep getting in the way: `--add-dir`, settings per repo, reading `../forge`.
- **Android and web are coming.** `platforms.md` #9 already moves `spec/`, `design/` and the portable packages into forge when Android starts. Doing it now means doing it once.
- **The 2026-12-11 answer** (forge as the parent of submodules) keeps every repo separate. git also advises against working trees of a superproject with submodules, which is how every parallel session works.

**Decision:**
- **forge becomes the one repo for Thingforge.**
  - The apps move in: `apps/ios` (today's forge-ios, with its Swift packages) and `apps/android` (today's forge-android), with `apps/web` later.
  - They sit beside what forge already holds: `apps/mac-helper`, `services/hub`, `infra/pi`, `docs/`, `design/`, `spec/` (merged with forge-ios's), `catalog/`, `ai/` and `tools/`.
  - Both apps move with their history, rewritten under `apps/`. Their old repos are archived read-only with a pointer, and keep the original commit IDs. Open issues are transferred.
- **The libraries stay their own repos,** released and pinned as today (D-21, D-31): SlicerKit, ViewportKit, OrcaCore and the OrcaSlicer fork. Three reasons:
  - SwiftPM needs `Package.swift` at a repo root.
  - SlicerKit is built to be adopted or moved upstream (D-22), and is never sold (D-38).
  - Packages stay usable outside Thingforge (D-36).

  Library work happens in the library's own repo and ships as a release. The app's version bump rides in the PR that uses it.
- **No submodules** (recommended; Alex to confirm). The app builds against released versions, so a submodule would be a second copy that can disagree with `Package.resolved`. git advises against working trees with submodules. Sessions can already read the sibling repos. Local development across a library and the app keeps using Xcode's local package override.
- **A package inside forge gets its own repo** under D-35's rule: someone outside wants it, it changes on its own schedule, or it's heavy or differently licensed. PrinterKit is the likely first.
- **CI:**
  - Each area's workflows live in forge's `.github/workflows` and run only for their own folders, plus the shared folders they read. For iOS: `apps/ios/**`, `design/tokens/**`, `spec/**`, `catalog/**` and `ai/**`.
  - Each sits behind an always-run gate, so a required check never waits for a workflow that was skipped. This is the pattern App already uses.
  - The sync checks between repos are deleted.
- **Releases:** one release-note check on every PR, with notes and tags per app (`ios/v…`, `android/v…`).
- **Claude Code:**
  - one `.claude/settings.json` and one set of skills at the root;
  - `CLAUDE.md` at the root, plus `apps/ios/CLAUDE.md` and `apps/android/CLAUDE.md`, which load when a session works in those folders.
- **Licences stay per folder** (D-23): the apps AGPL-3.0; forge's code MPL-2.0; docs, specs and tokens CC BY 4.0.

**Alternatives:**
- **Keep five repos and smooth them with tooling:** the paired PRs, pins and drift remain.
- **forge as the parent of submodules** (D-35, 2026-12-11): one checkout, but every change still crosses repos, and submodules fight working trees.
- **Everything in one repo, the libraries too, with mirror repos published at each release for SwiftPM:** one place, but the mirrors need upkeep, outside contributions have to be ported back, and moving SlicerKit upstream gets harder.

**Consequences:**
- **Fewer, bigger PRs.** One PR carries a screen with its tokens, spec, docs and decision.
- **The repo grows.** forge-ios's history is 421 MB, mostly snapshot images. Prune old snapshot versions while importing: the commit IDs change anyway, and the archived repo keeps the originals.
- **Every working tree checks out both apps.** The snapshot references alone are about 141 MB.
- **Paths change:** `../forge` reads, `Forge-dev.xcworkspace`, scripts, doc links, CI, rulesets and labels.
- **The move needs a plan** (`docs/plans/one-repo.md`). It runs before the polish pass starts, when no app PRs are open.

Raised in [h3ckman/forge#35](https://github.com/h3ckman/forge/issues/35).
