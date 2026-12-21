# Phase 1 · The printer end to end, and the app's frame

**Status:** Done (2026-12-19): merged into forge-ios `main` as h3ckman/forge-ios#378 (`6a01f49d`), behind the switch `overhaul.rebuilt`, after Alex approved it on 2026-12-18 · **Part of:** [the UI overhaul](../../ui-overhaul/README.md) · **Issue:** [h3ckman/forge#212](https://github.com/h3ckman/forge/issues/212) · **Next:** [Phase 2](phase-2.md) · **Updated:** 2026-12-21

**Outcome:** the Printer tab, setup, the preflight and doctor, the print bar, the Live Activity and Siri, Settings, first launch, help and problem reports, rebuilt from the kit, with each screen's inspirations in forge-ios `docs/ui/screens.md`. What's left for these screens (the device pass, the docs pass, the switch-on) is [Phase 3](../../ui-overhaul/phase-3.md)'s.

**Goal:** Thingforge's printer screens and its frame (Settings, first launch, help) look and behave the way the Gallery and Apple's own apps do, rebuilt in the app from the kit behind one switch, with every screen's inspirations written down and pictures for Alex at the end.

## Why
- **Phase 0 is signed off:** tag `design/baseline` at `ed466e0` (Alex, 2026-12-18). The ForgeUI kit, the Gallery (207 entries: 86 native, 111 kit, 10 scenes) and the rulebooks are the standard; the app's screens predate them.
- **A survey of `App/Sources` (2026-12-18)** counted 281 hand-rolled items in about 107 view files (~21,000 lines). Apart from `.actionButton` (50 uses), no screen used a kit pattern, and the app defined its own `ProgressRing`, `Reticle`, `CameraPlaceholder`, `CoverageRing` and `Shelf`, shadowing the kit's.
- **Where the code goes (D-67):** the baseline reached `main` in h3ckman/forge-ios#371 (`e280579`), with kit 1.2.0. Work after it lands on `main` in PRs, with no wave or umbrella branches, and unfinished screens wait behind a switch.

## Where it stands (2026-12-18, evening)
- **Built:** S0–S5, on forge-ios `feat/overhaul-frame` at `2eb7376`, with `main` merged in, so the branch is exactly Phase 1's work on top of `main`.
- **Building:** S6, in its own worktree.
- **Then:** the switch renamed `overhaul.rebuilt`, the snapshot suites and screenshots for Alex, and Phase 1's PR.
- **CI:** pull requests no longer run the Gallery's snapshot matrix; it runs nightly and on demand, and a failed nightly opens an issue (h3ckman/forge-ios#345).

## Alex's rulings (2026-12-18)
1. **The Gallery and ForgeUI are frozen references.** Nothing changes in `Gallery/` or `Packages/ForgeUI/`.
   - New combinations are built in the app from kit pieces and native controls; app-only pieces stay private to their area.
   - Kit defects found on the way get an issue, plus an app-side arrangement that avoids them (for example the h3ckman/forge-ios#298 breaks at the largest text sizes).
   - This departs from forge-ios UI-2's "into ForgeUI and the Gallery first" for the overhaul. It's written in the PRs, and the rule text changes only on Alex's word at the end of the phase.
2. **Cross-check and document every screen** against the Gallery scene and entries it's modeled on, Alex's reference shots of Apple's apps (described in words), Apple's HIG and SwiftUI docs, and our rulebooks. Where they disagree, forge-ios UI-52 decides, and the choice is written down.
3. **Build straight through:** no stops for reviews. Snapshots and screenshots of the new screens come after the views are built.
4. **The full printer scene:** the camera; the printer's look, generated from its name or picked (color, symbol, hero, photo); the temperature chart; fan and speed; **the Live Activity and Dynamic Island.**
5. **Settings gets all four of the scene's additions:**
   - Appearance (System, Light, Dark);
   - units for temperature and length, with Automatic following the region;
   - notification choices (adding "heated up", built as **Ready to Print**, and a Live Activity switch);
   - a default material.
6. **First launch follows the scene:**
   - the welcome, with the icon printing itself in and what stays on the device, plus any other useful information;
   - a notification primer when notifications are first needed;
   - What's New after an update;
   - tips one at a time.
7. **The order after this phase, frame first:** Library and the model page; Discover and Search; Create and the plate; widgets and controls (parked). Each area's feature questions go to Alex when it starts ([Phase 2](phase-2.md)).

## Scope
- **In: the printer end to end.**
  - The Printer tab: dashboard, temperatures, the camera with its live view, export only and Send G-code.
  - Setup: the printers list, Add a Printer, a printer's settings with its look.
  - The preflight, and the printer doctor: health, jobs, logs.
  - The print bar, the iPad sidebar's printer rows, and Search's printer lists.
  - **The Live Activity and Dynamic Island,** and **Siri's cards for the printer intents.**
- **In: the frame.**
  - Settings and every page under it: notifications, units, appearance, printing defaults, AI, Discover sources, Help, Developer, About, licenses.
  - `.appAppearance` at the app's root (forge-ios UI-53).
  - The welcome, the notification primer, What's New and ordered tips; Help; problem reports.
- **Out:**
  - Library, Discover, Search's other pages, Create and the plate ([Phase 2](phase-2.md)).
  - Widgets and Control Center (parked, `after-polish`).
  - Anything needing a new backend: Spoolman's filament, Moonraker's queue, cameras from anywhere (forge#141), MJPEG or WebRTC streams, away from home, the printer-model catalog ([09](09-printers.md)'s S5).

## Sources each screen is checked against
- **forge-ios rules:** `AGENTS.md`, `CONVENTIONS.md`; the UI rules (`ui-structure.md`, `ui-presentation.md`, `ui-style.md`, cited as UI-n); the SwiftUI, Swift and testing rulebooks; the kit's docs (`docs/ui/components.md`, `gallery.md`, `snapshot-tests.md`, `help-and-tips.md`); the app docs (`docs/app/navigation.md`, `system-surfaces.md`, `overview.md`, `problem-reports.md`).
- **The Gallery (read only):** the scenes in `Gallery/Sources/Scenes/` (the printer dashboard, Add Printer, the shell with its print accessory, Live Print, Settings, First Launch, Ask Siri), the entries in `Gallery/Sources/Entries/`, and the kit's code in `Packages/ForgeUI/`.
- **forge:** this folder's [README](../../ui-overhaul/README.md), [00](../../ui-overhaul/00-phase-0.md), [02](02-themes-and-appearance.md), [03](03-type-icons-motion.md), [04](../../ui-overhaul/04-words.md), [09](09-printers.md), [14](14-platform.md); [`ui-design.md`](../../../ui-design.md); the research in [`apple-frameworks.md`](../../../research/apple-frameworks.md) and [`ux-landscape.md`](../../../research/ux-landscape.md) ("Printer tab: what Forge takes"); decisions D-15, D-17, D-24, D-25, D-36, D-39, D-49, D-50, D-51, D-60, D-63, D-67; `design/components/`.
- **Apple's apps (private):** Alex's reference screenshots in `~/Documents/Thingforge/Design/References/`, indexed by its `INDEX.md`. Read only, described in words, never copied into git. Most used here: Home (camera grid and viewer, accessory settings, Add Accessory), Health (checklist, highlights), Fitness, Weather, Find My, Music and Settings.

## How a screen gets built
1. **Brief:** a researcher reports the facts, with paths: what the Gallery scene and entries do, what Apple's apps do (in words), what the rules require, what the HIG says.
2. **Spec:** the session turns them into a short composition spec: kit pieces in order; states and layout per size class; words; the accessibility arrangements; each choice within Apple's range, naming its example.
3. **Build:** an engineer builds it in `App/Sources` in its own worktree: stores from the environment, value-based navigation, words as localized literals, previews at every layout class and AX5, the old view untouched behind the switch.
4. **Record:** the spec and the engineer's notes become the screen's section in forge-ios [`docs/ui/screens.md`](https://github.com/h3ckman/forge-ios/blob/main/docs/ui/screens.md), the record of every rebuilt screen (on `feat/overhaul-frame` until Phase 1's PR merges). Forge's [`ux-landscape.md`](../../../research/ux-landscape.md) gets a dated section pointing to it.

## The switch
- **`overhaul.phase1`,** in `App/Sources/System/OverhaulSwitch.swift`: a `UserDefaults` key, so a launch argument (`-overhaul.phase1 YES`) sets it for the simulator and tests. **It's renamed `overhaul.rebuilt` once S6 is in, and kept for the whole overhaul** (Alex: one switch, [Phase 2](phase-2.md)'s decision 9).
- In Settings › Developer: "Rebuilt Printer and Settings", with a footer (UI-25).
- A test checks that every switch names its issue and phase, so none outlives its ship.
- **With the switch off, the app is today's app.** It's read at: the Printer tab's root; the print bar and the sidebar rows; the Settings sheet; the welcome, What's New and the primer; the preflight's three entry points; the Live Activity's attributes; the intents' snippets.
- D-67's step 4 had the Gallery read the switch too; the Gallery is frozen, so only the app does.

## Slices
Each slice owns its files; a later slice may take a file over, as noted.

### S0 Foundation
- **The switch:** as above, wired in `RootView.swift` and `ForgeApp.swift`.
- **The printer's look:** `PrinterRecord.look`, an optional color id, symbol and hero kind (PrinterKit). PrinterKit's tests check old records still decode, on Linux too (`swift:6.4.3-noble`).
  - `App/Sources/Printer/PrinterLook.swift` maps a record to `PersonalTouch`, falling back to `suggested(for:)`.
  - The hero photo is stored in Application Support by printer id, and deleted on Forget (`PrinterLibrary`).
- **Readings:** 60 samples per heater in `PrinterStore`, cleared on reconnect, with tests.
- **Preferences** (`App/Sources/System/Preferences.swift`), with `.appAppearance` at the root: appearance; display units, with formatters in the environment (temperature: Automatic, °C or °F; length: Automatic, mm or in); default material.
- **Launch routes (debug):** `-ForgeOpen <route>` opens a tab or sheet (the printer, the temperature sheet, Settings, the welcome, What's New), for screenshots and later UI tests.

### S1 The Printer tab
New `App/Sources/Printer/Tab/`, modeled on `scene.printer-dashboard`. Apple's examples: Home's tab (status under the title, cameras with their age); Weather's conditions page (a hero over tiles and gauges); Fitness's summary cards; Home's camera viewer; Music's mini player opening into Now Playing (Phase 0's "accessory to full screen" pattern).

| Screen | Built from | Rules (forge-ios UI-n) |
|---|---|---|
| **`PrinterTab`** | The large title with the printer's state in the subtitle once it scrolls under the bar (UI-9). The title menu lists the printers with their badges and states. The E-stop at the leading end with its dialog, only with `EmergencyStopping`; Settings stays trailing, as Apple's apps place it, though the scene's shell puts it leading. Two columns by size class (a private layout after the scene's `DashboardColumns`) | 3, 4, 9, 21, 52 |
| **The hero** | `IdentityHeroHeader` with the printer's look. `StatusHero` with its state, job, layer, progress, time left (and which estimate it is) and message. `MetricChip`s with `Gauge`s for every heater (`HeatScale`), fan and speed. Actions by weight: Pause or Resume filled; Stop Print bordered destructive, with a dialog naming the file and progress; Print Again; Try Again; Restart Firmware or Host | 21, 23, 32, 35, 39, 42 |
| **States** | Connecting, can't connect, firmware halted, ready, heating, printing, paused, done, canceled, error, offline, no printer, export only: each through `StatusHero`'s state and message, or `ContentUnavailableView` with its one action | 22, 47 |
| **Temperatures** | A `TemperatureChart` card (`.groupBoxStyle(.card())`) from the store's readings, with targets. A chip or row opens the temperature sheet, only with `TemperatureControlling` | 50 |
| **Temperature sheet** | `TaskSheet`: `NumberEntry` with its unit, presets as chips (`.toggleStyle(.chip)`; the default material's first), and Off. The check stays gray until the value is valid and changed; the X sits leading | 15, 16, 17, 20 |
| **Camera** | `CameraTile` with stills from the host's snapshot URL, refreshed about once a second while on screen, with their age. Tapping zooms into a full-screen live view (`kit.live-camera` and `kit.media-hud`, the print's status over it, a camera picker in the title when there are several, X to close) | 7, 33, 38, 39 |
| **Export only, Send G-code** | No printer: `ContentUnavailableView` with Choose G-code… (filled), Set Up a Printer and Learn More. A staged file: a rows card with Share, Save to Files, Send and Upload and Print, one of them filled. The logic moves, unchanged, into a small `GCodeSending` model | 22, 23, 24 |
| **Cards** | Health and last job (`StatusRow`s; `StatTile` with a `Sparkline`) as `.buttonStyle(.card)` links, their destinations in `PrinterDestinations.swift` | 50, 51 |
| **Print bar** | `PrintStatusAccessory.swift`: `AccessoryStatus` (the printer's symbol, progress, `Attention`) with Pause or Resume beside it, kept from today as Music keeps its play button (UI-52). A tap zooms into the live camera when there's one, otherwise it opens the Printer tab | 4, 6, 43 |
| **Sidebar rows** | `SidebarPrinterRow.swift`: `IdentityBadge` with the name and progress | 3 |

At accessibility sizes, where a frozen kit piece breaks (forge-ios#298: `StatusHero`'s ring and tiles, the Live Values heater, `CameraTile`'s timestamp, the accessory's name), the tab uses another arrangement: chips become `LabeledContent` rows, and the age moves into a caption. Each is noted on #298.

### S2 Printer setup and the printer's look
New `App/Sources/Printer/Setup/`, modeled on `scene.add-printer`. Apple's examples: Home's Add Accessory (searching, a help step, entering a code); Home's accessory settings sheets; Find My's device list.
- **`PrintersPage`:** printers with their badge and state, an empty state with Add Printer, and + in the toolbar. It opens from Settings › Printers, the no-printer state and the title menu.
- **`AddPrinterSheet`:** a `TaskSheet` that searches at once (`BonjourPrinterDiscovery`): printers found as `IconTileRow`s, those already added marked; Searching…; Local Network blocked, with Open Settings; nothing found, with the zeroconf help; Other Ways: Enter an Address, Export Only.
- **`ConnectionStep`:** name with its badge, and the color ("From the Name" or a choice); connector, address and API key; Test Connection, which fills in the model and bed; the OctoPrint key request. The check stays gray until the step is valid, and closing with changes asks first (UI-15–18, 20, 21, 25, 26).
- **`PrinterSettingsSheet`:** a header with the badge, name and state; `IdentityEditor` (color, symbol, hero, photo); connection; profile and hardware; Forget Printer last, behind a dialog. An editor's check stays gray until changed and valid.
- Saving and keys go through `PrinterLibrary` as today; `PrinterSettingsTests` pass unchanged.

### S3 The preflight and the printer doctor (takes over `PrinterDestinations.swift`)
Apple's example: Health's checklist and highlights.
- **`Printer/Preflight/PreflightTaskSheet.swift`** (D-17): file and printer rows; checks as `StatusRow`s (passed, warning, blocked, or to confirm with a toggle); the bed's `CameraTile` still; Start Print as the task's filled action once there's a `Clearance` (UI-17); starting, and failed with Retry. It opens from export only, `PrintAgainView.swift` and `SliceHandOff.swift`, one switch point each. `Preflight`, `Clearance` and `PrintStart.uploadAndPrint` don't change.
- **`Printer/Doctor/`:** `HealthPage` (findings as `StatusRow`s, severity by symbol and color, UI-42); `JobsPage` (jobs from `JobHistory`, with end causes); `LogsPage` and `LogTextPage` (searchable, filter chips, `.stickyBar` in place of today's hand-made bar). The logic stays (`PrinterDoctorStore`, `LogBrowser`).
- **`Search/PrinterLists.swift`:** rebuilt behind the switch.
- `PrinterDoctorTests`, `LogBrowserTests` and `PrintingFlowTests` pass unchanged.

### S4 The print outside the app
Modeled on `native.live-activity`, `scene.ask-siri` and the `kit.siri-*` entries.
- **The Live Activity** (`Packages/LiveActivityShared/`): `PrintActivityAttributes` gains the printer's look and `usesNewLook`, set from the switch by `PrintActivityController.swift`; the widget draws the kit version when it's set.
  - **Lock Screen:** `PrinterStateBadge` or `PrinterStateSymbol`, `CardRows` (file, progress, time left and end time, layer, nozzle and bed), the kit's `ProgressRing`, and the printer's color (UI-32, never the accent).
  - **Dynamic Island:** compact, minimal and expanded; stale and "Not connected"; final states.
  - `spec/print-activity-state.schema.json` and its example follow if the attributes are part of push-to-start.
- **Siri cards** in `App/Sources/Intents/PrinterIntents.swift`: status, time left, pause and resume confirmations, and why it failed (the doctor's story), on the kit's snippet cards, only with the switch on.
- No intent starts a print (D-17).

### S5 Settings (takes over `DeveloperSettings.swift`)
New `App/Sources/Settings/`, modeled on `scene.settings` and `kit.settings-form`. Apple's examples: Settings and Home's settings sheets.
- **The sheet:** a large title with the X trailing (UI-16), and `IconTileRow` sections. Every toggle is explained (UI-25); pickers are chosen by kind (UI-20). The sections: Printers (with the printing line); Notifications; Units; Appearance; Printing Defaults (slicer and material); AI, with its marks (UI-28); Discover sources and hidden models; Help (pages, Show Tips, the welcome again, Problem Reports); Demo Mode; Developer; About (version, licenses, privacy).
- **Logic:**
  - Ready to Print (the printer has heated up) as a new notification kind in `PrintMonitor.swift` and `PrintNotifications.swift`, sent only with the switch on.
  - The Live Activity switch in `PrintActivityController.swift`.
  - The default material, read once where `WorkspaceModel` picks a plate's first filament (no other Workspace change).
- **Pages rebuilt:** `NotificationSettingsView`, `AISettingsView` (view only), `LicensesView`, `DiscoverSettingsView`, `DeveloperSettings`.

### S6 First launch, What's New, tips, help, problem reports (takes over the preflight's start for the primer)
Modeled on `scene.first-launch`, `kit.welcome-screen` and `kit.whats-new-sheet`. Apple's examples: Apple Support's and Clips' first-launch and permission screens; Games' What's New sheet.
- **The welcome** (one screen, D-49): `WelcomeScreen` with `PrintedMark` printing itself in (a still with Reduce Motion); what Thingforge is for; what stays on the device (UI-26, D-24); that it works without a printer (D-36); a way into the demo printer; one Continue. It reopens from Settings › Help.
- **The notification primer** comes before the system prompt, when the first print starts (`PreflightTaskSheet`'s start, `PrinterStore.uploadAndPrint`).
- **What's New** appears once per version, only for what's switched on.
- **Tips** go in a `TipGroup(.ordered)`; each is checked against UI-27.
- **`HelpView`, `HelpLibraryView`:** rebuilt with text styles.
- **Problem reports:** list, detail and offer sheet (UI-51, UI-23).
- `TipsAndHelpTests` and `ProblemReportsTests` pass.

## How the work runs
- **One session leads the phase** in forge-ios: it writes each slice's spec, reviews each engineer's diff against its file list, merges it into the deliverable branch, resolves the shared files (`RootView.swift`, `ForgeApp.swift`), rebuilds and runs `Unit`. Judgment calls come back to it, never to another helper; a failed or partial engineer gets one focused re-dispatch.
- **Engineers work in their own worktrees,** at most two building at once with 20 GB free, each with its own simulator (`xcrun simctl create`), deleted when done. Researchers and reviewers read alongside them.
- **An engineer's brief** names its base branch and issue; the files it owns; what not to touch (`Gallery/`, `Packages/ForgeUI/`, `TestSupport/`, other slices' files, the old views); the spec and the research; the rules by number; the behavior that must not change and its tests; the switch point; the checks. It reports its branch and SHAs, each check's result, `Ruling:` lines, AX5 arrangements, its `screens.md` section, and lessons where the rules or the kit gave no answer.
- **Order:** S0, then S1 and S2, then S3 and S4, then S5 and S6, then the snapshot suites and the pictures.

## Pictures for Alex, once the views are built
1. **Snapshot suites,** committed references (forge-ios TEST-5), recorded on the iPhone 18 Pro Max simulator, iOS 27.2, as CI is:
   - `PrinterTabSnapshotTests`, `PrinterSetupSnapshotTests` (extended), `PreflightSnapshotTests`, `PrinterDoctorSnapshotTests`, `LiveActivitySnapshotTests`, `SettingsSnapshotTests`, `WelcomeSnapshotTests`;
   - every screen at compact, expanded and compact at `accessibility3`; every state once; the sheets presented; dark where a screen draws its own colors (the hero, the camera, the Live Activity);
   - each new suite in `Unit.xctestplan`'s skipped tests.
2. **Live screenshots** in demo mode (`-demo.enabled YES`, the simulated "Workshop" printer), with `-ForgeOpen` routes:
   - on iPhone 18 Pro Max, iPad Pro 11 and iPad Pro 13; Light and Dark, AX5, right to left; the switch off, then on;
   - the live-only views: the tab bar and its glass, the print bar and its zoom, the live camera, the welcome's reveal, the Lock Screen's Live Activity and the Dynamic Island; clips of the motion Alex wants to see.
3. **Sheets and the report:** contact sheets of the references and the live shots; the full set in a local captures folder, never in git; forge-ios `docs/reports/<date>-overhaul-phase-1.md` with the hero sheets (JPEG, the folder under about 15 MB), before and after, each screen's inspiration line, the AX5 arrangements, the lessons, and what wasn't captured. Alex gets the folder and the report; the work doesn't wait for him.
4. **His device pass,** when he wants it: the demo printer, the switch on; his own printer read-only, never starting a print.

## Branches, PRs and tracking
- **Branches** (forge-ios): `feat/overhaul-foundation` (S0); `feat/overhaul-printer` (S1–S4), stacked on it; `feat/overhaul-frame` (S5, S6), stacked on printer. Helper branches merge into these, never into `main`. With `main` merged into `feat/overhaul-frame` (`2eb7376`), that branch holds the whole phase.
- **The PR:** first planned as three (foundation, printer, frame); as of 2026-12-18 evening, Phase 1 goes to `main` as one PR from `feat/overhaul-frame` after S6, the rename and the pictures. It's a draft into `main`, reviewed and checked at its head SHA, then marked ready once with auto-merge at that SHA (D-67's "Ready means ready"). Behind the switch, the merge changes nothing people see.
- **The switch-on PR, after Alex's OK:** the switch on, the old views, the private `Card` and the switch deleted, and the lessons into the rules (UI-2's note among them), `docs/ui/` and the next plans. With one switch for the overhaul, this waits for Phase 2 ([decision 9](phase-2.md#alexs-decisions-2026-12-18)).
- **Issues:** forge-ios issues for the phase's PR and the switch-on PR, under forge#212 and forge#132; commits say `Refs h3ckman/forge-ios#N`; each closes with `track.py close`. Every PR carries a release note and no Claude attribution.

## Verification (each PR, at its head SHA, before ready; a verifier repeats it)
- **Builds,** plain, in the background: the `Forge` scheme for `generic/platform=iOS Simulator`, and the Gallery scheme, which still builds unchanged.
- **The `Unit` plan** on the session's own iPhone 18 Pro Max simulator.
- **The PR's snapshot suites** (`-only-testing:ForgeTests/<Suite>`), every reference looked at.
- **PrinterKit:** `swift test --package-path Packages/PrinterKit`, and the same in Docker `swift:6.4.3-noble`, as `portable.yml` runs it.
- **Repo and docs checks:** `./scripts/check.sh`; `python3 ~/Development/forge/tools/docs/check.py .` in forge-ios and forge.
- **Untouched paths:** `git diff --stat origin/main -- Gallery Packages/ForgeUI TestSupport` is empty.
- **Behavior:** `PrintingFlowTests`, `PrinterDoctorTests`, `LogBrowserTests`, `PrinterSettingsTests`, `DemoModeTests`, `PrintBarTests` (in `TabBarTests.swift`), `TipsAndHelpTests` and `ProblemReportsTests` pass unchanged; a grep finds every capability check, `Clearance` and `PrintStart.uploadAndPrint` where they were; with the switch off, the old references are unchanged.

## Docs updated as the work lands
- **forge-ios:** `docs/ui/screens.md` (new); `docs/app/navigation.md` (print bar, sidebar, Settings); `docs/app/system-surfaces.md` (the Live Activity's look, Siri cards, "heated up", the Live Activity switch); `docs/app/overview.md`, `docs/ui/help-and-tips.md`, `docs/app/problem-reports.md`; `docs/roadmap.md`; `spec/` if the attributes change; the report.
- **forge:** this plan's status line; [09](09-printers.md)'s "The Printer tab"; [14](14-platform.md) (the Live Activity and Siri now); [`ux-landscape.md`](../../../research/ux-landscape.md); D-49 (the primer and What's New); [`code-state-switch-over.md`](../../code-state-switch-over.md) step 4 (the switch is app-only). The Phase 0 files that the end-of-wave docs pass edits stay untouched.

## Risks
- **The frozen kit** leaves its #298 defects in place. The app works around them, and some arrangements at AX5 differ from the Gallery's.
- **Volume:** about 150 new references, and one ready macOS run for the phase. Old and new views coexist until the switch-on PR.
- **Collisions:** ownership by slice, slices in order, and the shared files only the leading session's. Each helper uses its own simulator.
- **Live screenshots need `xcrun simctl` outside the sandbox:** a plain command, or one approved script run.
