# Plan: Phase 1 · Pilot, the Printer tab rebuilt from the kit ([h3ckman/forge#212](https://github.com/h3ckman/forge/issues/212))

**Status:** proposed, for Alex to approve (2026-12-17) · **Updated:** 2026-12-17 · **Part of:** [the UI overhaul](README.md), after [Phase 0 · Baseline](../done/ui-overhaul/00-phase-0.md)

**Goal:** the Printer tab is built only from native controls and ForgeUI's kit, the way the Gallery's printer scenes are, with the tab doing exactly what it does today. It's the first Thingforge screen on the baseline, so what it teaches goes back into the rules and the kit before Phase 2 rebuilds the other areas.

**In scope:** the Printer tab's screens and sheets, the print bar above the tab bar, and the kit pieces they need. **Out of scope:** new features (scope freeze), such as a camera on the dashboard ([cameras from anywhere](../camera-monitoring.md)), the rest of [09 · Printers](09-printers.md) (picking the printer model, profiles, away from home, connectors: Phase 2's S5), Search's printer lists, the String Catalogs ([04](04-words.md)), and the demo printer's behavior.

## What the tab is today
forge-ios `feat/ui-overhaul` at `e0d18d5`; files under `App/Sources/`. The tab uses almost none of the kit: only `HoldToConfirmButton`, `.actionButton(_:)` and tokens. Everything else is one-off.

| Screen | Files | How it opens | Today |
|---|---|---|---|
| **The dashboard** | `Printer/PrinterView.swift` (558 lines) | The Printer tab's root; on iPad also each printer in the sidebar | One scroll view of hand-drawn cards (a private `Card`): status with a colored dot, the job with progress and time left, a summary of the last job, health, temperatures, Pause and Cancel, Send G-code, a tip. One column on iPhone, two on wider windows, laid out by hand. The title menu switches printers. The E-stop is a hold button in the toolbar |
| **Temperature sheet** | `PrinterView.swift`, `TemperatureSheet` | Sheet from a heater row | A `Form` with a hand-drawn number field, presets and limits as literals |
| **Send G-code** | `PrinterView.swift`, `SendGCodeCard` | A card on the dashboard | Picks a file or folder, uploads, shares, or opens the preflight |
| **Preflight** | `Printer/PreflightSheet.swift` (233) | Sheet, also from Print Again and the plate's hand-off | A `Form` of checks with hand-colored icons and a hand-drawn webcam still; Start print only with a clearance |
| **Printers and Add Printer** | `Printer/PrinterSettings.swift` (435) | Pushed from the no-printer state and from Settings; Add is a sheet | A `List` of saved printers; Bonjour discovery, the Local Network blocked state, manual entry; a pushed record form with Forget and the OctoPrint key request |
| **Health and logs** | `Printer/Doctor/HealthCards.swift`, `PrinterHealthView.swift`, `LogViewer.swift` (461) | Cards on the dashboard; pages pushed from them | Findings, recent jobs and logs in a `List`; a searchable log with its own bottom bar; severity colors and symbols mapped by hand |
| **The print bar** | `System/PrintAccessory.swift` (152) | The tab bar's bottom accessory on every other tab | Its own progress ring and fixed spacings, beside the kit's `AccessoryStatus` and `ProgressRing`, which it doesn't use |

Covered by 33 snapshot references (setup, preflight, health, log, tab bar) and unit tests for printing, health, logs, settings, demo mode and the print bar. There's no snapshot of a connected or printing dashboard, the temperature sheet, the health page or an existing printer's form.

## What "only from the kit" means, screen by screen
The target is the Gallery's two printer scenes, which Alex saw at the themes and patterns review: **Printer Dashboard** (`scene.printer-dashboard`) and **Add a Printer** (`scene.add-printer`). Rules are forge-ios `docs/conventions/ui.md` (UI-n); kit pieces are in `docs/ui/components.md` and the Gallery.

| Screen | Built from | Rules |
|---|---|---|
| **Dashboard** | A large title with the printer's state in `navigationSubtitle` ("Printing · 42%") and the title menu for printers. `StatusHero` with `PrinterStateSymbol`, progress and time left, its actions by weight (`.actionButton`). `MetricChip`s in a `MetricStrip` for nozzle, bed and the other heaters, colored by `HeatScale`. `TemperatureChart`. Health and the last job as cards (`.groupBoxStyle(.card)`, `RowsCard`, `.buttonStyle(.card)`). Empty, connecting and error through `ContentUnavailableView` and `ContentStateView`. One column in a compact width, two in a regular one, by size class | 3, 6, 9, 21, 22, 23, 32, 35, 39, 42, 44, 50 |
| **Temperature sheet** | `TaskSheet` with `NumberEntry` and the presets as chips (`.toggleStyle(.chip)`); the check fills as rule 17 says | 15, 16, 17, 20 |
| **Send G-code** | A card with `.actionButton`s; the importer, share and preflight as today | 23, 24, 50 |
| **Preflight** | A `Form` of `StatusRow`s, the webcam still as a `CameraTile`, Start print the one filled action | 16, 17, 21, 23, 24, 42 |
| **Printers and Add Printer** | The Add a Printer scene: `TaskSheet`, `IconTileRow`s for what's found, pushed steps, menus for pickers, `SecureField`, the check gray until valid | 8, 10, 15–18, 20, 21, 25, 26, 51 |
| **Health and logs** | `List`s of `StatusRow`s for findings and jobs; the log's bar as a `safeAreaBar`; severity through the kit's status colors and symbols | 10, 22, 42, 47, 51 |
| **The print bar** | `AccessoryStatus` with the kit's `ProgressRing` | 4, 6, 43, 44 |

Every screen: Light and Dark, compact and regular widths, the largest text sizes (UI-44), Reduce Motion (UI-39), and colors from roles, never literals (UI-31, the no-literals lint). Views take their stores from the environment, not `.shared` (forge-ios SWIFT-7, [#307](https://github.com/h3ckman/forge-ios/issues/307)); the header becomes a `PrinterStateBadge` and the temperature fields `NumberEntry`s ([#306](https://github.com/h3ckman/forge-ios/issues/306)).

**What doesn't change (D-36, D-39, D-17):** what each screen does and when; the capability checks (`PrinterStore`'s `capability<P>()`, the E-stop only with `EmergencyStopping`, controls only with `JobControlling`, uploads only with `FileUploading`); every remote start through the preflight and `PrintStart.uploadAndPrint` with its `Clearance`; the E-stop as `printer.emergency_stop` behind a hold; Cancel behind a confirmation (UI-21); where files are written (`ExportStaging`, the folder export) and `PrinterLibrary`'s records and Keychain keys. The unit tests that cover them (`PrintingFlowTests`, `PrinterDoctorTests`, `LogBrowserTests`, `PrinterSettingsTests`, `DemoModeTests`, `PrintBarTests`) pass unchanged. Nobody touches the real printer.

## What the kit lacks, going in first (D-63)
The Gallery-only parts of the printer scenes (the full-screen live camera, the scene's sample session) aren't needed, since the tab has no camera today. Each piece below goes into ForgeUI with a Gallery entry, sample data, its states and its snapshots before a screen uses it (forge-ios `docs/ui/gallery.md`, *Adding an entry*).
1. **Dashboard columns:** the scene's private two-column layout (one column in a compact width or at accessibility sizes, two in a regular one) becomes a kit layout, since Library and Discover will want it too.
2. **The tab's pieces at the largest text size:** [#298](https://github.com/h3ckman/forge-ios/issues/298) found `StatusHero`, Live Values' heater, `CameraTile` (the preflight's still) and State Changes breaking at AX5. The tab needs them, so they're fixed here; #298's other entries stay open.
3. **Severity in status rows,** if `StatusRow` can't already show the health findings' levels (info, warning, problem) with a symbol and a color (UI-42).
4. **Row insets in cards** ([#287](https://github.com/h3ckman/forge-ios/issues/287), first item), if the health cards' custom rows need it.

Anything else an engineer finds missing goes the same way: kit first, and named in its PR. A piece that only one screen would ever use stays private to it (UI-49).

## Sessions, branches and order
Integration branch: forge-ios `feat/phase-1`, cut from `feat/ui-overhaul` once Alex approves this plan. Each engineer branches from it; each PR targets it and merges on the conventions lead's ok at its SHA. The director, not the manager, merges `feat/phase-1` into `feat/ui-overhaul`.

| # | Session | Effort | Owns | Branch | Starts |
|---|---|---|---|---|---|
| 1 | **Reviewer · Conventions**, pinned for the phase | High | Nothing: reviews every UI PR at its SHA against the rules and the Gallery, and answers convention questions | none | First |
| 2 | **Engineer · Printer kit** | Medium | `Packages/ForgeUI/`, `Gallery/`, forge-ios `docs/ui/` | `feat/phase-1-kit` | After 1 |
| 3 | **Engineer · Printer dashboard** | High (printer control, file writes) | `Printer/PrinterView.swift`, `Printer/PrinterPreviews.swift`, `System/PrintAccessory.swift`, the Printer lines of `RootView.swift`; tests: a new dashboard snapshot suite, `TabBarTests.swift` | `feat/phase-1-dashboard` | When 2 merges |
| 4 | **Engineer · Printer setup** | High (the preflight, Keychain and record writes) | `Printer/PrinterSettings.swift`, `PrinterSettingsPreviews.swift`, `PreflightSheet.swift`, `Printer/Doctor/` (UI files and `DoctorPreviews.swift`); tests: `PrinterSetupSnapshotTests`, `PrintingFlowSnapshotTests`, `PrinterDoctorTests` | `feat/phase-1-setup` | When 2 merges, beside 3 |

- **Nobody owns** `PrinterStore`, `PrinterLibrary`, `PrinterConnectors`, `BonjourPrinterDiscovery`, the doctor's logic or `DemoPrinter`. A change there is a behavior change: stop and ask the manager.
- **The shared seams:** setup stops using the dashboard's private `Card` (`HealthCards`) and merges first; the dashboard then deletes `Card`. Preview helpers shared across files (`PreviewFullPrinter`, `PreviewDiscovery`) stay where they are and change only in their owner's PR. The two talk directly about either, copying the manager.
- **Build slots:** two. The kit engineer builds alone; then the dashboard and setup engineers build at once.
- **Refresh points:** each step committed and pushed; each checks for a message from the manager before the next.

### Steps
| # | Step | Who | Issue | State |
|---|---|---|---|---|
| 1 | Alex approves this plan; cut `feat/phase-1` | Alex, manager | forge#212 | not started |
| 2 | Start the conventions lead | Manager | forge#212 | not started |
| 3 | The kit pieces above, with Gallery entries and snapshots; the scenes use them; the links to Phase 0's moved plan ([forge-ios#325](https://github.com/h3ckman/forge-ios/issues/325)) | Engineer · Printer kit | forge-ios, opened at start | not started |
| 4 | The dashboard, the temperature sheet, Send G-code and the print bar | Engineer · Printer dashboard | forge-ios, opened at start | not started |
| 5 | Printers and Add Printer, the preflight, health and logs | Engineer · Printer setup | forge-ios, opened at start | not started |
| 6 | The combined result: the manager's review of the combined diff, the full test plan, then a verifier's checks and a reviewer's verdict at one SHA | Manager, a verifier and a reviewer | forge#212 | not started |
| 7 | The tab's images, Alex's gate and his device pass | Engineer · Printer dashboard, Alex | forge#212 | not started |
| 8 | What Phase 1 taught: into the rules, the kit's docs and the Phase 2 sub-plans | Kit engineer, manager | forge#212 | not started |

## Checks
- **Each engineer, before marking ready:** build the app and the Gallery; the `Unit` plan; `swift test --package-path Packages/ForgeUI`; the Gallery's `RegistryTests` and `SourceLintTests`; and the snapshot suites for what it touched, re-recorded and looked at (forge-ios `docs/ui/snapshot-tests.md`; the Gallery's entries with `GALLERY_SNAPSHOT_ONLY`). New references only where `snapshot-tests.md` asks: every screen at compact, expanded and compact at `accessibility3`, each state once, dark where a screen draws its own colors, medium where a layout branches. The dashboard gains the snapshots it lacks (connected, printing, paused, error, the temperature sheet); setup gains the health page and an existing printer's form.
- **UO-9's exception:** Phase 0 did no snapshot work until Ship. This pilot re-records what it touches, because its pictures are Alex's gate; the full matrix still runs once, at Ship.
- **The combined result:** the full `Forge` plan in the background on `feat/phase-1`, then the verifier (builds, plans, lints, the behavior list above checked by grep and test) and a reviewer at the same SHA. PRs into an integration branch run no app CI (forge-ios CONV-24).
- **The conventions lead** checks every PR against the rules and the scenes, and names the Apple example for each choice where Apple is loose (UI-52).

## Alex's gate
1. **The tab's images:** a report in forge-ios `docs/reports/`, from the contact-sheet tool (h3ckman/forge-ios#294): the dashboard in each state (no printer, connecting, idle, printing, paused, error, offline), the temperature sheet, the preflight, Add Printer, health and logs; on iPhone and iPad, Light and Dark, and at the largest text size; before and after.
2. **A device pass** on his iPhone and iPad with the demo printer: switching printers, pausing, the temperature sheet, the preflight up to Start print, the E-stop's hold, the print bar on the other tabs, VoiceOver on the dashboard. Connecting his own printer, read-only, is his call.

## What Phase 1 teaches back
Every place where the rules, the kit or a scene didn't say how to build something is a lesson. Engineers name each in their PR under "Lessons"; the conventions lead adds its own; the manager collects them in the images report, one line each: what happened, and the change it proposes (a rule's wording, a kit piece or parameter, a scene fixed, a Gallery entry). Nothing becomes a rule without Alex: he accepts or declines each at the gate. Then:
- accepted changes to forge-ios's rules, `docs/ui/` and the Gallery land in one PR into `feat/phase-1` by the kit engineer, before the director merges the phase;
- the manager writes what applies to Phase 2 into [09](09-printers.md) and the sub-plans it touches, in forge, and the lessons into forge#212's closing comment.

One is known already: the Printer Dashboard scene stops a print with a hold, where UI-21 asks for a confirmation dialog, and the app keeps both (Cancel confirms; the E-stop holds). Phase 1 keeps the app's behavior, and the scene is fixed to match.

## Decisions for Alex
Each with the recommendation first.
1. **Approve this plan:** three engineers in the order above, with the conventions lead first.
2. **Stopping a print:** **keep today's two controls**, Cancel with a confirmation dialog (UI-21) and the E-stop as a hold in the toolbar (D-39; forge `docs/research/ux-landscape.md`, *Printer tab*), and fix the scene; or follow the scene's single hold in the hero.
3. **A camera on the dashboard:** the scene has one; the tab today shows the webcam only in the preflight. **Not in Phase 1:** it's a new feature, and it belongs to [cameras from anywhere](../camera-monitoring.md) (forge#141), which plans cameras from any source.
4. **The printer's own look** (the scene's `IdentityHeroHeader`, a printer in its own colors): **not in Phase 1.** Printers have no color or art saved today, so it's a new feature (scope freeze); it goes to [09](09-printers.md) for Phase 2.
5. **The device pass:** **with the demo printer;** your own printer only if you want, read-only, and never starting a print.

## How we'll know it's done
- `rg` in the Printer tab's files finds no hand-drawn card, literal color, font size or spacing, and the no-literals lint passes on them.
- Every kit piece the tab uses has a Gallery entry; `RegistryTests` passes.
- The behavior list above holds: its unit tests pass unchanged, and the verifier's greps find the capability checks and the preflight path where they were.
- The conventions lead's ok and the reviewer's ok are at the same SHA as the verifier's pass on `feat/phase-1`.
- Alex has passed the images and the device pass, and decided each lesson.
- The director has merged `feat/phase-1` into `feat/ui-overhaul`.
