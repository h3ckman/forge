# Agent guide: forge

**Thingforge** ("Thingforge: Make It Real", thingforge.app, IDs `app.thingforge`; D-58) is an independent 3D-printing studio for iPhone and iPad, on device and private by default (D-24): scan or describe an object → printable model → slice on the device → print, at home or away → a versioned record of every iteration. This repo holds the plan and decisions for every Forge repo, the Pi setup (`infra/pi`), the shared contracts and design tokens, Claude Code's kit (`tools/claude/`), and later the hub. Repo, folder and module names keep "forge"; everything people read says Thingforge. This file is the start for every agent, and for people too.

## Start here
1. **The kickoff steps** in [`.claude/skills/kickoff/SKILL.md`](.claude/skills/kickoff/SKILL.md) (in Claude Code, `/kickoff`, in plan mode): read the docs, check them against this machine, and write your reading, plan and doubts before changing anything. The order of work across repos and the kickoff prompts: [`docs/guides/working-with-claude.md`](docs/guides/working-with-claude.md).
2. [`docs/README.md`](docs/README.md), the map, then [`docs/overview.md`](docs/overview.md), [`docs/decisions/`](docs/decisions/README.md), [`docs/roadmap.md`](docs/roadmap.md) and [`docs/guides/working-with-claude.md`](docs/guides/working-with-claude.md).
3. The doc rules, for every repo: [`docs/conventions/docs.md`](docs/conventions/docs.md) (`DOC-n`).
4. Your task's issue and its plan in [`docs/plans/`](docs/plans/README.md).

## Where things live
| What | Where |
|---|---|
| The pieces and how they fit | [`docs/summary.md`](docs/summary.md), [`docs/architecture.md`](docs/architecture.md) |
| The iOS app | `forge-ios` (`~/Development/forge-ios`, D-35), with its own agent instructions |
| Slicing | SlicerKit (`~/Development/SlicerKit`), one product per engine; Thingforge uses its published releases (D-21, D-27, D-31) |
| The 3D library | sampo-3d (D-52; formerly ViewportKit) |
| Android | `forge-android`, docs only until after 1.0 (D-29, [`docs/platforms.md`](docs/platforms.md)) |
| Business detail | the private `forge-business` repo (DOC-11) |
| The printer and the Pi | [`infra/pi`](infra/pi/README.md), [`docs/guides/print-server.md`](docs/guides/print-server.md) (D-03, D-34) |
| The hub, the Mac helper | `services/hub`, `apps/mac-helper`, later ([`docs/architecture.md`](docs/architecture.md), *Components*) |
| Schemas, tokens, icons, component specs | `spec/`, `design/tokens/`, `design/icons/`, `design/components/` (D-29) |
| The kit: Claude Code's hooks, settings and the repo check, and the session rules (each repo's `.agents/rules/`) | `tools/claude/` ([`docs/guides/claude-config.md`](docs/guides/claude-config.md), D-64) |
| Issue tracking | `tools/github/track.py` ([`docs/guides/github.md`](docs/guides/github.md), D-37) |

Repos sit side by side in `~/Development` (D-02). One session per repo: read a sibling by path, write only in your own; a change across repos is one linked PR per repo, every repo it touches is updated in the same session, and the issue's closing comment says so. Print projects are Alex's files in iCloud Drive, never in a repo.

## Working agreements
- **Use as much or as little as you want (D-36):** every feature, package and setup step works alone; nothing needs another piece set up first.
- **On device and private by default (D-24):** every core flow works without the hub, the Mac or a cloud model; anything leaving the device is an opt-in.
- **iPhone and iPad together (D-25):** lay out by size class, never by device ([`docs/ui-design.md`](docs/ui-design.md), *Testing all sizes*).
- **Boundaries ([`docs/architecture.md`](docs/architecture.md)):** dependencies point down; `PrinterKit` and `ProjectFormat` stay Foundation-only; only the app imports engines; no slicer setting names in Thingforge code.
- **Reuse, don't rebuild:** printers through their own APIs, slicing through SlicerKit, capture through Object Capture, models from templates on Manifold; we write glue and UX. Klipper config, updates and logs open Fluidd in an in-app browser.
- **Contracts first (D-29):** file formats have schemas in `spec/`; hub API changes start in `api/openapi.yaml`, then the client, then the code.
- **Slicer changes happen in SlicerKit:** read SlicerKit's `AGENTS.md` first, build them together in forge-ios's `Forge-dev.xcworkspace`, tag a release, then move forge-ios's pin. Thingforge-specific logic (profiles, provenance, printer upload) stays in the app repos.
- **Track the work (D-37):** an issue before the work, `Refs`/`Fixes h3ckman/<repo>#N` in commits, a closing comment with what was learned; no session log (D-46). Steps: [`docs/guides/github.md`](docs/guides/github.md).
- **Session rules are the kit's** (D-66): `.agents/rules/`, written here and in every repo from `tools/claude/rules/` by a kit release: worktrees, branches and pull requests; commands in the sandbox; plan and docs passes; coordinating sessions; CI; dependencies; and `engineering.md` when you read code ([`docs/guides/claude-config.md`](docs/guides/claude-config.md)). Read the ones that apply before you act; Claude Code loads them through `.claude/rules/` links.
- **Hooks** (Claude Code): `guard-bash` and the settings' deny rules refuse a mistake with its fix, and `check-before-stop` runs `scripts/check.sh` before a session finishes. Follow a denial's reason; never reword a command to get past it. Without them, run `./scripts/check.sh` yourself before you say you're done.
- **Skills** (`.claude/skills/<name>/SKILL.md`, step lists any agent can follow): `kickoff` (forge's own), and the kit's `track-work` (with `tools/github/track.py`), `start-child`, `child-handback`, `merge-slice`, `docs-lookup`, `kit-release` and `debugging`.
- **Branches and merges:** `feat/`, `fix/`, `docs/`, `chore/`; squash merges titled with the PR title ([`docs/guides/github.md`](docs/guides/github.md)).
- **A release note in every PR (D-57):** [`docs/guides/releases.md`](docs/guides/releases.md).
- **Decisions:** check [`docs/decisions/`](docs/decisions/README.md) first; a change updates the file and its index row together.
- **Docs:** one fact, one place; a docs pass at the end of every session; tick [`docs/roadmap.md`](docs/roadmap.md) as tasks land, and respect its gates (no slicing in Thingforge before G1).
- **Business detail stays private (DOC-11):** pricing, paid plans, partners, detailed rollout and launch timing, legal work and the pitch kit go in `forge-business`; public docs, issues, PRs and commits may name it, never quote it.
- **Comments in code say how it is and why, or nothing:** history and plans go in commits, issues and docs.
- **Ship early (D-43):** small public betas over a late 1.0; Claude drafts posts and changelogs, Alex posts.
- **Keep going; Alex is the bottleneck:** act without waiting where it's reversible; library and asset releases are routine; ask Alex first for the list in [`docs/guides/working-with-claude.md`](docs/guides/working-with-claude.md), *Ask Alex first*.

## Hard constraints
- **Millimeters and Z-up** everywhere inside; Object Capture writes Y-up meters: check `metersPerUnit`, then scale ×1000 and rotate −90° about X before writing STL (D-15).
- **Licenses (D-23):** an SPDX line first in every source file; check every dependency, snippet, asset and model against D-23 before it lands; MPL code never takes AGPL code; third-party code sits in `third_party/` with its license; no App Store builds until D-38 settles a route. Klipper, Moonraker and Fluidd (GPL-3.0) run as separate processes; Mobileraker is reference only (D-18); SF Symbols are for Apple platforms only, and cross-platform icons are our own SVGs; the in-app Licenses screen includes each engine package's `NOTICE.md`.
- **No Claude attribution** in commits, PRs or issues.
- **Nothing secret or personal in git:** keys, signing identity, network details; `.example` files with local overrides; gitleaks runs before commit and in CI, and a finding is fixed, never bypassed ([`docs/operations.md`](docs/operations.md), *Security model*).
- **Alex's project files:** never moved, renamed or deleted; Thingforge writes only `forge.json` and its own subfolders (D-12).
- **Printer safety:** remote starts go through the preflight (D-17); never start a print without a user's action; stop with `printer.emergency_stop`, never a queued `M112` (D-39).
- **Network:** never expose Moonraker or the hub to the internet; remote access is Tailscale or a VPN ([`docs/operations.md`](docs/operations.md)).
- **Alex's printer** and its limits: [`docs/guides/print-server.md`](docs/guides/print-server.md), *The printer*.

## Commands
```bash
./scripts/check.sh
./tools/claude/test.sh
python3 tools/docs/check.py . --strict
python3 -m unittest discover tools/docs/tests
```
- `scripts/check.sh` checks the branch (`--staged` before a commit, `--all` for every file); its source is `tools/claude/check.sh`, forge's layer `scripts/check.repo.sh`. Changes to `tools/claude/` reach sessions only in a kit release; test them with `./tools/claude/test.sh`. `tools/claude/install.sh --check` says whether `~/.claude` matches; Alex installs.
- The Pi: `infra/pi/flash-sd.sh` for a new card, `infra/pi/deploy.sh` to install or re-run a step ([`infra/pi/README.md`](infra/pi/README.md)); `deploy.sh mcu-flash` needs Alex.
- The hub, once it exists: `uv run pytest` and `uv run fastapi dev forge_hub/main.py` in `services/hub`.
- The iOS app, SlicerKit and the engines build and test in their own repos.

## Done means
Builds and tests pass (portable packages on Linux too), `scripts/check.sh` passes, docs and decisions are updated, no secrets are in the diff, license notices are intact, version bumps are in the release note, and printer-facing changes are checked against the Moonraker mock, then with Alex on the real printer, as noted in the issue's closing comment.
