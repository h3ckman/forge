# 16 · The docs pass

**Status:** In progress: [Phase 3](phase-3.md)'s step 5. forge-ios's part merged (h3ckman/forge-ios#417): the thirteen help pages, `docs/app/*`, `docs/features/*` (`workspace.md` became `plate.md`) and `docs/ui/screens.md`, checked against the app; forge's part: [`glossary.md`](../../../glossary.md), the words plan and Phase 3's plan (2026-12-23). What this page lists for things Phases 1 and 2 didn't build (themes, the local index, the five modes, the design-system site, new decisions for them) waits with them for after the overhaul ([Phase 3](phase-3.md), ruling 6). The search for removed things ran once the old screens were deleted: forge-ios's docs in h3ckman/forge-ios#430, and forge's on 2026-12-23, where only finished plans, dated reports and history mention them · **Part of:** [the UI overhaul](README.md) · **Size:** M · **Updated:** 2026-12-23

**Outcome:** closed with the UI overhaul on 2026-12-24 ([its outcome](https://github.com/h3ckman/forge/issues/212#issuecomment-8021870552)). What this section planned and the overhaul didn't build is tracked in [h3ckman/forge-ios#393](https://github.com/h3ckman/forge-ios/issues/393).

**Goal:** When the UI overhaul ends, every doc in every repo and every help page inside the app describe Thingforge as it actually is. Old facts are gone, the details are filled in, the new docs exist, and every link works.

Each session already does a docs pass on what it touched (D-46). This is the full pass afterwards, over everything, looking for what the per-session passes missed. It covers three things: drift between docs, facts that were true before the pass, and docs that should exist now but don't.

## In-app help (forge-ios `App/Resources/Help/`)
Rewrite all nine pages for the new words ([04](04-words.md)) and flows, checked against the app on a device:

| Page | What changes |
|---|---|
| Getting started | The five tabs as they are now; the Create home; themes; demo mode as the way to try everything |
| Your library | Tap to open, long-press for actions, projects as the record of versions and prints, Collections and Locations, plate files that open in OrcaSlicer, "How did it go?" |
| Moving around the plate | One camera and gesture set everywhere, the scene picker, the printed look |
| Slicing | Printer profile, filament and process; lists filtered to your printer; what G-code is; Preview |
| Printers | Adding printers (find, model, nozzle, connect), API keys and logins, several printers and groups, connectors |
| Turn on zeroconf | Kept, and linked from the adding flow |
| Printer health | The new security checks (trusted clients, CORS, open webcam) |
| AI in Thingforge | Describe and Notes in Create, Apple Intelligence on the device by default, the optional download, cloud AI as an opt-in |
| How Thingforge handles your data | The index (rebuildable, on the device); MyMiniFactory browsing straight from the device with Thingforge's key and no account; what sign-in adds; photos of prints |

New pages:
- **Words in Thingforge:** the glossary, with a "For desktop users" column.
- **Using your printer away from home:** Tailscale step by step, the second address, Obico, and why never port forwarding.
- **Measuring parts:** LiDAR against calipers against reading a caliper display, and the credit-card trick.
- **Templates:** how sizes, fit and notes work, and opening a saved part again.
- **Themes and appearance.**

Also:
- the TipKit tip texts;
- Shortcuts phrases;
- notification and Live Activity text;
- Info.plist usage strings;
- help search keywords.

Help pages may show pictures from the screens kit ([15](15-screens-kit.md)), in light and dark.

## forge
- **The core docs:**
  - `docs/README.md` (the doc map), `overview.md` and `platforms.md`;
  - `architecture.md`: the index instead of SwiftData; GeneratorKit; sampo-3d's camera; themes;
  - `scanning.md`: shape scans on the device, the detail spike, the Mac's role.
- **`roadmap.md`:**
  - untick Create's five modes;
  - tick what the pass delivered;
  - add the `after-polish` list.
- **Decisions:**
  - update D-08, D-11, D-19, D-29, D-33, D-45, D-52, D-56, D-59 and D-61, and their rows in the README table;
  - write new decision files where the pass made new decisions: themes; the glossary; the local index; plates as documents; MyMiniFactory without an account.
- **Design:**
  - `ui-design.md`: the bar, themes and a link to the glossary;
  - `design/README.md`, the tokens README, `brand/color-roles.md` and `brand/icon-direction.md`;
  - the component specs in the new template;
  - `design/icons/` documented;
  - the design-system site regenerated.
- **New docs:**
  - `docs/glossary.md`;
  - the design-system site;
  - `spec/db/` (index migrations);
  - a `forge.json` schema in `spec/`;
  - `docs/templates/component.md` and `design-brief.md`.
- **Guides:**
  - `working-with-claude.md`: sessions at High effort; sub-sessions; the CI budget; drafts first; `--admin` merges for changes that don't need CI;
  - `github.md`: the PR and merge rules;
  - `releases.md`.
- **`infra/pi` docs:** `tailscale serve`, Moonraker keys and logins, not trusting the Tailscale range.
- **Plans:**
  - move the UI overhaul plan to `docs/plans/done/` with its outcome;
  - check every other plan (`wgpu-viewport`, `generators`, `thingforge-brand-and-release`…). Close it, move it, or update its status line.
- **`docs/research/`:** mark each doc with its date, and link the 2026-12-14 research.
- **The pitch kit:** offer to refresh it with the `pitch` skill in the private forge-business repo once the screens are final. That's Alex's call.

## forge-ios
- `CLAUDE.md`: themes and tokens only, the glossary, string tables per area, the index, sampo-3d's camera, the CI budget.
- `docs/`:
  - `app/overview.md`, `app/navigation.md`, `ui/components.md`;
  - `features/create.md`: rewritten for the Create home;
  - `features/discover.md`, `app/files-and-ar.md`;
  - `features/workspace.md`: renamed `features/plate.md`;
  - `app/system-surfaces.md`, `ui/snapshot-tests.md` (the theme matrix), `app/problem-reports.md`, `guides/printing-on-a-real-printer.md`, `app/size.md`;
  - `store/`: the listing and the App Review notes;
  - `mockups/README.md`.
- `Packages/README.md` and each package's README.

## The other repos
- **forge-android:** the themes (Ember and Dynamic), the glossary, the token resolver, the index schema through SQLDelight, and how each platform maps to the others.
- **SlicerKit:** the printer catalogue API, `profiles.md` (D-44's progress), `CLAUDE.md` and `AGENTS.md`.
- **sampo-3d:** the API docs (camera, input, scenes, materials, renders), and step 8 of the `wgpu-viewport` plan.

## Checks
- `tools/docs/check.py` passes in every repo. There are no broken links.
- **A search for removed things finds nothing** outside the history:
  - Workspace;
  - the RealityKit plate;
  - PartMaker;
  - kept plates;
  - a SwiftData index;
  - the five modes;
  - "Open on the Plate", "Make It", "Save for Later" and "Send to printer";
  - Forge as the product name.
- Every new decision is linked from the README table and from the docs it changed.

## PRs
- **Docs only, merged at once** (`--admin`): one PR each in forge, SlicerKit, sampo-3d and forge-android.
- **One forge-ios PR:** the help pages are app resources with snapshot tests, so this one gets a single macOS run.

## Done when
- [ ] All nine help pages are rewritten, the five new pages exist, and each was checked against the app on a device.
- [ ] Every doc listed above is updated, and the new docs exist.
- [ ] The search for removed things is clean, and the docs check passes in all five repos.
- [ ] The UI overhaul plan is in `docs/plans/done/` with its outcome, and Alex has a one-page summary of what changed in the docs.
