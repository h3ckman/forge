# CLAUDE.md — Thingforge

Instructions for Claude Code in this repo. Keep this file short; the detail lives in `docs/`.

## Start of every session
Run `/kickoff` (`.claude/skills/kickoff/SKILL.md`): read the docs, check them against this machine, and write your interpretation, plan, and doubts in plan mode before changing anything. The order of work across the repos, the gates, and the kickoff prompts are in `docs/guides/working-with-claude.md`.

## What we're building
**Thingforge** ("Thingforge: Make It Real", thingforge.app, IDs `app.thingforge`; D-58). Repo, folder, module and target names keep "forge"/"Forge" from before the rename; everything people read says Thingforge.

An independent, all-in-one 3D-printing studio for iPhone and iPad, on device and private by default (D-24), first for Alex's Creality Ender 3 Pro:
**scan or describe an object → printable model → slice on the device → print (at home or away) → versioned record of every iteration.**

Pieces:
1. **iOS app** (`forge-ios` repo, `~/Development/forge-ios`, D-35): SwiftUI, iOS 27, iPhone 18 Pro and iPad, designed together (D-25). Tabs Discover · Create · Projects · Printer + Search (D-33). Printer control (Moonraker), on-device slicing via **SlicerKit** with a choice of slicer (D-27), Object Capture, model creation on device, projects in iCloud Drive. Android and the web come later as native apps sharing engines, contracts, and design tokens (D-29, `docs/platforms.md`).
2. **SlicerKit** (separate repo, `~/Development/SlicerKit`, `github.com/h3ckman/SlicerKit`): the engine-neutral Swift package plus one product per slicer engine (`SlicerKitOrca` from `engines/orca` with OrcaSlicer 2.5.x; `SlicerKitPrusa` from `engines/prusa`, after gate G2). Thingforge depends on its **published releases** (D-31). It has its own `AGENTS.md`/`CLAUDE.md` and `docs/`.
3. **Printers**: any printer, through `PrinterKit` connectors and their capabilities (D-39): export for every printer; Moonraker (stock Klipper printers or a Pi), OctoPrint, PrusaLink, then others. Alex's Ender runs Klipper + Moonraker + Fluidd (+ Crowsnest with a camera) on a Raspberry Pi 5, set up by `infra/pi` (D-03, D-34): the upgrade path, never a prerequisite.
4. **forge-hub** (`services/hub`, optional): small Python service on the Pi, connected to Moonraker as an **agent** (notifications, macro hooks) plus opt-in heavy jobs (free-form AI design, OpenSCAD render, repair of meshes too big for the device, Orca CLI estimates). Stores no projects.
5. **Mac helper** (`apps/mac-helper`, optional): reconstructs detailed scans (`PhotogrammetrySession` `.raw`/`.full`) from the iCloud projects folder.

**Where things live:** this repo is `~/Development/forge`, the plan for every repo, the Pi setup, and later the hub, beside `forge-ios` (the iOS app), `forge-android` (the Android app, docs only until after 1.0), `SlicerKit`, and `ViewportKit` (the shared 3D viewport, D-52; all public on GitHub under `h3ckman`, D-28, D-35). Claude Code's hooks, rules and settings fragment, and the repo check every repo runs, come from this repo's `tools/claude/` (D-64, `docs/guides/claude-config.md`). Code never goes in iCloud Drive. Print projects are user data in Alex's *Documents › Interests › 3d Printing* folder (iCloud Drive), never committed.

Read first: `docs/README.md` (the doc map and the doc rules) → `docs/overview.md` → `docs/decisions/README.md` → `docs/roadmap.md` → `docs/guides/working-with-claude.md`.

## Docs
Layout and rules: `docs/README.md`. In short: kept-current docs at the top of `docs/` say what's true now (no revision histories); one decision per file in `docs/decisions/`; plans in `docs/plans/` with a status line (finished ones move to `docs/plans/done/` with an outcome line, never deleted); templates in `docs/templates/`; frozen dated reports in `docs/reports/`; how-tos in `docs/guides/`. One fact, one place: link instead of copying. App screens live in the app repos (`forge-ios/docs/`, `forge-android/docs/`). Every repo uses the same layout, checked in CI by `tools/docs/check.py` (D-46).

## Working agreements
- **Use as much or as little as you want (D-36):** every feature, package, and setup step works alone and in any combination. No feature may require another to be set up first (no printer needed for Discover, slicing, or scanning); the apps work with any Klipper + Moonraker, not only `infra/pi`'s; packages stay usable outside Thingforge. Ask of every change: does it make one piece depend on another the user may not use?
- **Track the work in GitHub (D-37, `forge` `docs/guides/github.md`):** every chunk of work has an issue in the repo where it lands (template, labels, milestone, the "Forge" Project), opened or found before the work starts. Commit messages reference it (`Refs h3ckman/<repo>#N`; `Fixes …` when it's done), any decision links it, and it closes with a short outcome comment (what changed, what we learned, follow-ups). Commits, issues, PRs and docs tell the same story; there is no session log (D-46). Do it with `~/Development/forge/tools/github/track.py` (open, start, note, close); Claude's `track-work` skill has the steps and the formats. Push branches as `feat/…`, `fix/…`, `docs/…`, `chore/…` (Conventional Commits types; from a worktree, `git push origin HEAD:refs/heads/<branch>`), enforced by guard-bash. Merges are squash merges titled with the PR title, never the branch name: `gh pr merge N --auto --squash --match-head-commit <the SHA you reviewed>`, and `--admin` only for docs-only PRs (enforced by guard-bash).
- **Release note in every PR (D-57, `docs/guides/releases.md`):** fill the PR template's `release-note` block with one line per change for the people who use it (`New:`, `Improved:`, `Fixed:` or `Under the hood:`), or `none`. A required check enforces it; release bodies, `CHANGELOG.md` and App Store text are built from these lines with `tools/release/notes.py`.
- **Comments in code say how it is and why, or nothing.** No history, status, plans or "changed from X" notes in functional code: those belong in commits, issues, `docs/plans/` and decisions. A comment may link the issue or decision that explains a non-obvious *why*.
- **Keep the repos in sync:** when a change here affects another repo (forge, forge-ios, forge-android, SlicerKit, ViewportKit: docs, decisions, paths, shared settings), update that repo in the same session and say so in the issue's closing comment.
- **Business detail stays private (docs rule 11):** pricing, paid plans, partners, detailed rollout and launch timing, legal work and the pitch kit go in the private `forge-business` repo (`~/Development/forge-business`); public docs, issues, PRs and commits may name it but never quote it.
- **Decisions:** check `docs/decisions/` before architectural choices. When you make or change one, update its file (status, date, rationale) and its row in `docs/decisions/README.md` in the same change; a replaced decision becomes Superseded and links its successor.
- **No session log (D-46, Alex 2026-12-13):** what a session learned and its cross-repo notes go in the issue's closing comment (`track.py close`), version bumps in the PR's release note, open questions in issues.
- **Docs pass:** End every session with a docs pass on what you touched (D-46): status lines, links, finished plans to `docs/plans/done/`, and re-read the status lines and README headers of anything you changed so no other doc contradicts it. The docs check runs before every commit (`.githooks/pre-commit`; turn it on once per repo with `git config core.hooksPath .githooks`): broken links and merge markers block the commit; read its warnings (related docs, status, drift) and fix what applies.
- **Roadmap:** tick checkboxes in `docs/roadmap.md` as tasks land; add tasks you discover. Respect the gates: no slicing work in Thingforge before G1.
- **Reuse, don't rebuild:** printer = its own API through a connector (Moonraker first); slicing = SlicerKit engines on device, Orca CLI on the hub; model creation = templates on Manifold on device, Apple's on-device model to fill them in, OpenSCAD on the hub (opt-in); capture = Apple Object Capture. We write glue and UX.
- **On device and private by default (D-24):** every core flow works without the hub, the Mac, or a cloud model. Anything that leaves the device is an explicit opt-in.
- **iPhone and iPad together (D-25):** no screen ships with only one layout; lay out by window size class (compact / medium / expanded / large, plus compact height), never by device idiom; preview at every class, and snapshot-test the classes a screen branches at (`docs/ui-design.md`, "Testing all sizes").
- **Boundaries (`docs/architecture.md`):** dependencies point down only. `ForgeCore`, `PrinterKit`, and `ProjectFormat` stay portable (Foundation only; CI builds them on Linux). Only the app target imports engine packages; everything else sees `any SlicingEngine`. No slicer setting names in Thingforge code: they come from the engine's schema or SlicerKit's common settings.
- **Shared contracts (D-29):** file formats have JSON Schemas and examples in `spec/`; design values come from tokens in forge `design/tokens/`; domain icons from `design/icons/`; shared component specs in `design/components/` (D-35).
- **Slicer changes happen in the SlicerKit repo.** Use `Forge-dev.xcworkspace` in `forge-ios` (the app + `../forge` + `../SlicerKit`) to build them together, and read SlicerKit's `CLAUDE.md` first. Finish and tag the package (engine binaries through their CI; library releases are routine, see Releases), then move forge-ios's pinned version and commit there. Thingforge-specific logic (profiles, provenance, printer upload) stays in the app repos.
- **Several repos:** one session per repo (D-02). A session reads a sibling repo by path (`../SlicerKit`, `../forge-ios`) when it needs the context and writes only in its own; a change across repos is one linked PR per repo, coordinated by the orchestrating session.
- **Native for the frequent path, link out for the long tail:** Klipper config, updates, and logs open Fluidd in an in-app browser.
- **Contract first:** hub API changes start in `api/openapi.yaml`; regenerate the Swift client; then implement.
- **Ship early (D-43):** small public betas over a late 1.0; developers at G1, makers on TestFlight, then a free App Store release under a new name. Claude drafts posts and changelogs; Alex posts.
- **Keep going; Alex is the bottleneck (Alex, 2026-12-11):** act without waiting where it's reversible: merge PRs once checks pass (auto-merge is on in every public repo: `gh pr merge N --auto --squash`, `docs/guides/github.md`), fix and re-run CI, start parallel sessions for the obvious next features, decide small things and note them. Fail fast and fix. Only the items below need Alex first.
- **Releases (Alex, 2026-12-11):** library and asset releases are routine: SlicerKit, ViewportKit, OrcaCore cores, engine and Rust binaries, the AI model and other GitHub release assets. Publish them without asking once their tests pass. Ask Alex before anything that ships an app to the public: App Store, TestFlight or Google Play builds and submissions, store listings, public app downloads, and announcements.
- **Ask Alex before:** posting anything public (Reddit, forums, TestFlight or App Store submissions), flashing firmware, editing `printer.cfg`/`moonraker.conf` on the real printer, spending on paid APIs, anything that moves the printer or starts a print, creating GitHub repos, shipping an app to the public (see Releases), or contacting the OrcaSlicer/PrusaSlicer maintainers.

## Hard constraints
- **Units/axes:** millimeters and Z-up everywhere internally. Object Capture/USD output is Y-up in meters (verify `metersPerUnit`). Convert (×1000, rotate −90° about X) before writing STL.
- **Printer:** Ender 3 Pro, 235×235×250 mm. Creality V1.1.5 "silent" board (8-bit ATmega1284P, TMC2208 standalone) running **Klipper MCU firmware** (Marlin `.hex` kept for rollback). Bowden with metal extruder drive and Capricorn tubing, all-metal hotend, upgraded part-cooling fan, 0.4 mm nozzle (may change), glass bed, manual leveling. Default material PLA+. Prints D&D minis at 0.12 mm; accuracy and reliability over speed. Keep 16× microstepping (8-bit step budget).
- **Licensing (D-23):** apps and engine packages AGPL-3.0; SlicerKit's core, GCodeKit, the packages that may leave the app (PrinterKit…), and this repo's code MPL-2.0; docs, specs, tokens CC BY 4.0; our 3D models CC BY-NC-SA 4.0; the name and logo not licensed. Every source file starts with an SPDX line. MPL code never contains AGPL-derived code. Check the license of every new dependency, snippet, asset, or model against D-23 before it lands. Keep third-party code under `third_party/` with its license; the in-app Licenses screen includes each engine package's `NOTICE.md`. No App Store builds until D-38 settles a route (the app links AGPL code). Klipper/Moonraker/Fluidd are GPL-3.0 (run as separate processes). Mobileraker is source-available/non-commercial: reference only, don't copy code. SF Symbols are for Apple-platform UI only; cross-platform icons are our own SVGs.
- **Commits carry no Claude attribution:** no `Co-Authored-By: Claude` trailer or similar lines in commit messages or PR descriptions (Alex, 2026-12-09).
- **Public-repo hygiene:** never commit secrets (API keys, APNs `.p8`, Moonraker keys, Tailscale keys), signing identity (Team ID → gitignored local config), or personal network details (tailnet names, LAN ranges, IPs, serial-device IDs). Use `.example`/template files with local overrides. gitleaks runs pre-commit and in CI; if it flags something, fix the commit. Don't just bypass the hook.
- **User files:** Thingforge never moves, renames, or deletes files in Alex's projects folder. It only writes `forge.json` and its own subfolders in projects it saves into (D-12).
- **Secrets:** Hub: `.env` (gitignored) or Docker secrets. iOS: Keychain only. LLM and APNs keys stay on the hub, never in the app binary.
- **Network:** never expose Moonraker or the hub to the public internet. Remote access = Tailscale (or Alex's home VPN).
- **Printer safety:** remote starts go through the preflight checklist (D-17). Never auto-start a print without an explicit user action. Use `printer.emergency_stop`, not a queued `M112`.
- **Pi resources:** Klipper's host is timing-sensitive. The hub runs CPU-capped, and heavy jobs defer while printing.

## Tech conventions
### iOS app (`forge-ios` repo, D-35)
- The app's conventions (Xcode, SwiftUI, projects, Apple-only packages, slicing, networking, tests) live in `forge-ios/CLAUDE.md`. Work on the app runs in a session started there.

### Hub (`services/hub`)
- Python 3.12+, `uv`, FastAPI, Pydantic v2, SQLite job table. Ruff, mypy, pytest.
- Moonraker agent: `server.connection.identify` (type `agent`), `connection.register_remote_method` (`forge_notify`), `printer.objects.subscribe`; reconnect with backoff.
- Engines (Orca CLI, OpenSCAD, mesh tools) run as subprocesses: per-job temp dir, timeout, memory cap, no network, non-root.
- Package layout: `forge_hub/agent`, `forge_hub/api`, `forge_hub/jobs`, `forge_hub/engines/{orca,openscad,mesh}`, `forge_hub/llm`, `forge_hub/push`.
- Later, the hub may also serve the web app (same origin as Moonraker, `docs/platforms.md`).

### Mac helper (`apps/mac-helper`)
- Swift CLI/menu-bar app watching the projects folder on the Mac (`~/Documents/Interests/3d Printing`; macOS asks once for Documents access). It finds captures whose `request.json` asks for detail; download evicted files; `PhotogrammetrySession` at `.raw`/`.full`; write `model_raw.usdz` + `status.json` next to the capture; optional push via the hub's `/v1/notify`.

### Infra (`infra/pi`)
- Raspberry Pi OS Lite 64-bit (Trixie) on a Pi 5. `flash-sd.sh` (Mac) writes the card with cloud-init; the first boot runs `install.sh` (Klipper, Moonraker, Fluidd, config, firmware build); `deploy.sh` re-runs steps over SSH; flashing the board is `deploy.sh mcu-flash` and needs Alex. No KIAUH, but the same layout (D-34). forge-hub via Docker Compose later (`network_mode: host`, CPU caps). `printer.cfg`/`moonraker.conf` versioned as templates in `infra/pi/klipper` (secrets and network details in gitignored `local.env`).

## Commands
_Fill these in as they become real._
- The repo check (every repo): `scripts/check.sh` for the whole branch, `--staged` for what the pre-commit hook checks, `--all` for every file. The Stop hook runs it before a session finishes. Its source is `tools/claude/check.sh`; forge's own layer is `scripts/check.local.sh` ([`docs/guides/claude-config.md`](docs/guides/claude-config.md))
- Claude Code's hooks: `./tools/claude/test.sh` tests them; `./tools/claude/install.sh --check` says whether `~/.claude` matches; Alex installs with `./tools/claude/install.sh`
- iOS: see `forge-ios/CLAUDE.md`
- SlicerKit and the engines: built, tested, and released from their own repos. Here, just resolve the packages: `xcodebuild -resolvePackageDependencies`.
- Hub: `cd services/hub && uv run pytest` · `uv run fastapi dev forge_hub/main.py`
- Pi: `cd infra/pi && ./flash-sd.sh` (new card) · `./deploy.sh` (install or re-run) · `./deploy.sh config` · `./deploy.sh status` · `./deploy.sh mcu-flash` (asks first)

## Definition of done
Builds and tests pass (portable packages on Linux too) · docs updated (decisions, roadmap) · no secrets in the diff · license notices intact · SlicerKit and engine version bumps in the PR's release note · printer-facing changes verified against the Moonraker mock first, then (with Alex) on the real printer, noted in the issue's closing comment.
