# Plan: The UI overhaul, one Thingforge before anything new

**Status:** In progress: Phase 0 signed off (tag `design/baseline`, Alex, 2026-12-18; [h3ckman/forge#132](https://github.com/h3ckman/forge/issues/132)); [Phase 1](../done/ui-overhaul/phase-1.md) and [Phase 2](../done/ui-overhaul/phase-2.md) merged into forge-ios `main` behind one switch (h3ckman/forge-ios#378, #379, #382); [Phase 3](phase-3.md), Sampo3D everywhere, the device pass, the docs and the switch-on, in progress: the app's 3D on Sampo3D done (step 2, 2026-12-22), Alex's device pass accepted (2026-12-22), the docs pass merged, and the rebuilt screens on for everyone ([h3ckman/forge-ios#430](https://github.com/h3ckman/forge-ios/pull/430), 2026-12-23). Next are Ship's checks, built first and then run ([h3ckman/forge-ios#432](https://github.com/h3ckman/forge-ios/issues/432); [h3ckman/forge#212](https://github.com/h3ckman/forge/issues/212)). The phase plans and D-67's trunk with one switch replace the waves and branches in "How the work runs". Sections 01–16 were never rewritten: each one's status line says what landed and where the rest went · **Updated:** 2026-12-23

**Goal:** Every screen looks, reads and behaves like one app: Apple's structure with Thingforge's character, in light and dark, on iPhone and iPad.
- Create, Library and Discover are rebuilt around what people actually do.
- The design system lives in code, so the Android and web apps inherit it.
- No new features land until this is done.

## Why: what Alex saw, confirmed in the code
Eight audits and research passes on 2026-12-14 found the following. Each sub-plan cites file and line numbers.

1. **Ember was never turned on.**
   - No root `.tint` and no AccentColor, so every control falls back to iOS blue.
   - The App target has 0 uses of the accent token.
   - Only 3 of the app's 193 `.font` calls use the type tokens.
   - `design/icons/` is empty.
   - The printing state token is itself blue.
2. **The words don't line up.**
   - "Prints" in Library means G-code files, but elsewhere it means print jobs.
   - One item on the plate is called an *object*, a *model* or a *part*.
   - **Labels that don't do what they say:**
     - *Slice* on a project page only opens the plate.
     - *Send to printer* only uploads.
     - *Keep* saves outside Library, yet the plate still says "Unsaved".
     - *Add to Library* makes a new project on every tap.
     - *Open on the Plate* is the only way to see a Discover model in 3D.
   - What desktop slicers call a project (a .3mf) is what we hide as a "kept plate".
3. **Create is one 1,186-line view.**
   - The same input lives in four places.
   - Part photos, AI values and the Mac request lead nowhere.
   - Nothing is previewed before saving.
   - *Make It* builds four hand-written shapes.
   - The geometry core it waits for (D-61) hasn't started.
4. **Library:**
   - It can't share, rename, move or delete.
   - Get Info lacks size, source and licence.
   - Inch models open 25.4× too small.
   - There's no model viewer outside the plate.
5. **Discover** shows the same nine NASA models every launch, and the sites appear only after you sign in. The sign-in rule is our policy (D-59), not a limit of the sites' APIs. Every picture is a render.
6. **Printers:**
   - The profile list is 120 Creality entries, with no printer-model-first choice.
   - There's no field for a Moonraker API key, though an error message points at one.
   - Nothing helps with access away from home.
   - Each printer has one address.
7. **Data:** there's no database, so there's no print history across printers. Library re-reads every folder each time it appears, and the caches are never pruned.
8. **Leftovers and duplicates:**
   - the RealityKit plate fallback;
   - 3 orbit cameras;
   - 6 number-entry controls;
   - 3 Keychain wrappers;
   - 4 `JSONValue` types;
   - 15 hand-rolled card backgrounds.
9. **Screenshots:** there are 158, but only 4 are in dark mode (Alex uses dark), and there are none of Settings, a printer that's printing, or the model pages.

## The bar (applies to every sub-plan)
1. **Apple's grammar, Thingforge's voice.** System navigation, lists, forms, sheets, Liquid Glass, text styles and SF Symbols carry the structure. Our character lives in six places only:
   - Ember at decision points (the selected tab, the one primary action, toggles, live printer state);
   - the content layer (hero glows, the 3D canvas);
   - the heat language of printing (steel to ember as things warm up);
   - instrument-style numbers;
   - our domain icons;
   - our 3D scenes.
2. **One word, one thing,** and the word a desktop slicer would use for it.
3. **Every action answers within a second:** something visible changes, plus a haptic, and an undo where it can.
4. **Nothing half-built on screen.** If it doesn't work yet, it isn't shown (a feature flag). It isn't a disabled button with an excuse.
5. **Show the thing:** real thumbnails, real photos of prints, and a 3D preview before anything is saved.
6. **A matrix, not a happy path.** Every screen is checked in both themes, light and dark, compact and expanded, and with the largest accessibility text.
7. **The design system is a kit in code, shown in the Gallery app** (D-63, [Phase 0](00-phase-0.md)). iOS's own controls are the base; our components and patterns live in ForgeUI; one rules page; every new piece goes into the kit and the Gallery first. Apple's kit stays private, and iOS mock-ups use it in Sketch, built and checked by Claude Code. Figma or Penpot can mirror the system, but never own it.

## Ideas worth noticing (building on Alex's)
- **Filament theme:** the accent follows the colour of the filament loaded in your printer ([02](../done/ui-overhaul/02-themes-and-appearance.md)).
- **Heat language:** temperatures, progress and printer state move from steel to bronze to ember as things warm up ([02](../done/ui-overhaul/02-themes-and-appearance.md)).
- **Instrument numbers:** time left, temperatures and the slice summary read like a readout ([03](../done/ui-overhaul/03-type-icons-motion.md)).
- **Measure exactly what's needed:**
  - Each size on a template has its own *measure* button, which brings back the old guided "Next: X".
  - The camera can **read a digital caliper's display**, so small parts get exact sizes ([05](../done/ui-overhaul/05-create.md)).
- **Check fit in AR:** see the part you're making at 1:1 next to the real thing before printing ([05](../done/ui-overhaul/05-create.md)).
- **"How did it go?"** after every print, with a photo and a note. The photos become your thumbnails, Discover's "Your prints" and shareable **print cards**. Projects become the record of every iteration that the overview promises ([06](../done/ui-overhaul/06-library.md), [08](../done/ui-overhaul/08-sharing.md)).
- **Plates save themselves as 3MF plate files** that open in OrcaSlicer and Bambu Studio ([06](../done/ui-overhaul/06-library.md)).
- **"About 2 h 10 m · 24 g on your Ender 3"** on every Discover model page, from a quick slice on the device ([07](07-discover.md)).
- **The printed look in 3D:** layer lines and filament materials before you slice. Studio renders make every thumbnail in the app match ([13](13-viewport.md)).
- **Printers:**
  - "Add 3 printers", ticked;
  - an away-from-home address that switches by itself;
  - group actions for print farms, free where others charge ([09](../done/ui-overhaul/09-printers.md)).
- **Demo mode as a guided tour,** which also makes the screenshots ([11](../done/ui-overhaul/11-demo.md)).

## Scope freeze
- No new screens or features until the UI overhaul's milestone closes, except the screens these sub-plans name.
- Bugs are fine.
- New ideas become issues labelled `after-polish` and wait.
- Each session works from its sub-plan's checklist and lists anything it didn't finish. "Done" means every box is ticked or named as not done.

## Sub-plans
| # | Sub-plan | In short | Size |
|---|---|---|---|
| 00 | [Phase 0 · Baseline](00-phase-0.md) | Runs first. The Gallery app ([its spec](phase-0/gallery.md)): every native control, the themes and complexions, twenty-two starter patterns, ten scenes, symbols and motion, and checks generated from one registry. It also sets the phases the rest follow. Finishing now: [the Gallery seen live](phase-0/finish.md) | XL |
| P1 | [Phase 1 · The printer end to end, and the frame](../done/ui-overhaul/phase-1.md) | The Printer tab, setup, the preflight and doctor, the print bar, the Live Activity and Siri, Settings, first launch, help and problem reports, rebuilt from the kit behind one switch | XL |
| P2 | [Phase 2 · The rest of the app](../done/ui-overhaul/phase-2.md) | Library, the model page, Discover and Search, Create with Generators, the plate, and the app-wide words, catalogs and clean-up, with Alex's decisions and the designer pass | XL |
| P3 | [Phase 3 · Sampo3D everywhere, the device pass, the docs and the switch-on](phase-3.md) | The app's 3D on Sampo3D's camera, readers, renderer and geometry core (PartMaker, `ShapeMesh`, MeshKit and RealityKit's plate gone), Alex's device pass and its fixes, the docs pass, the switch-on PR and Ship's checks | XL |
| 01 | [Design system from code](../done/ui-overhaul/01-design-system.md) | Tokens with themes (the DTCG resolver), one ForgeUI component set, a live gallery and a generated design-system site; Figma optional | L |
| 02 | [Themes, colour and appearance](../done/ui-overhaul/02-themes-and-appearance.md) | Ember wired in, the System theme, the appearance setting, contrast, status colours, app icons | M |
| 03 | [Type, icons, motion and feel](../done/ui-overhaul/03-type-icons-motion.md) | Type roles everywhere, instrument numbers, our domain icons, the lock icon back, haptics and transitions | M |
| 04 | [Words](04-words.md) | One glossary matched to desktop slicers; every label reviewed; checked in CI | M |
| 05 | [Create, rebuilt](../done/ui-overhaul/05-create.md) | Create home, then Measure · Scan · Generators · Describe; one draft; live preview; geometry made on the device | XL |
| 06 | [Library and the model page](../done/ui-overhaul/06-library.md) | Tap opens the 3D view, long-press for actions, Info inside the viewer, projects as a history of versions and prints | L |
| 07 | [Discover and Search](07-discover.md) | Fresh every day, categories on the page, photos of real prints, browsing without signing in, a better model page | L |
| 08 | [Sharing and links](../done/ui-overhaul/08-sharing.md) | Share models, projects and print cards; links from Safari and catalogues in; thingforge.app links; Handoff | M |
| 09 | [Printers](../done/ui-overhaul/09-printers.md) | Pick the printer model first, then filtered profiles; add every printer found; away-from-home help; API keys; the next connectors | L |
| 10 | [Data](10-data.md) | A small SQLite index (GRDB) for history, search and caches; the files stay the truth | M |
| 11 | [Demo mode](../done/ui-overhaul/11-demo.md) | A full tour: printer, webcam, history, captures; its own library; used for screenshots | S–M |
| 12 | [Clean-up](12-cleanup.md) | Remove RealityKit from the plate and Quick Look; merge duplicates; fix docs that have drifted | M |
| 13 | [sampo-3d and scenes](13-viewport.md) | One camera everywhere; light and backdrop presets; filament materials; a printed look; studio renders for thumbnails | L |
| 14 | [Platform features](../done/ui-overhaul/14-platform.md) | What we adopt now, next and later (widgets, controls, Visual Intelligence, NFC spools…) | — |
| 15 | [Screens kit and design hand-off](../done/ui-overhaul/15-screens-kit.md) | A repeatable zip of every screen in every variant; a brief template for design models | S |
| 16 | [The docs pass](16-docs-pass.md) | A final pass over every repo's docs and the in-app help: old facts out, new docs in, details filled | M |

## Names
One name for the project, **the UI overhaul** (Alex, 2026-12-16), with these parts:
- **Phase 0 · Baseline,** in four steps: **Baseline: Gallery**, **Baseline: themes and patterns**, **Baseline: conventions** and **Baseline: checks**. A step ends with its review: **the Gallery review**, **the themes and patterns review**, and so on.
- **Sessions** are named for their step and task: **Conventions: docs**, **Conventions: cards**, **Conventions: controls**, **Conventions: app shell**, **Conventions: audit**, **Conventions: follow-ups**, **Conventions: review** (the review against Apple's guidelines) and **Conventions: review fixes** (three packages: navigation and lists; cards and controls; glass and motion). Their sub-plans are named the same way.
- **Later phases:** **Phase 1 · Pilot**, **Phase 2 · Build** and **Phase 3 · Docs**, then **Ship**: `feat/ui-overhaul` → `main`.
- **Phase 2 · Build** runs in **waves**: **Wave 0** (this plan into forge), **Wave 1** (the foundation), **Wave 2** (Files and 3D, Discover, Printers), **Wave 3** (finish) and **Wave 4** (the docs pass). Their sessions are **S1** to **S7**, plus **P1** (SlicerKit) and **P3** (sampo-3d), as in "Waves" below.
- **Decisions** are **UO-1** and on, in [Phase 0's table](00-phase-0.md#decisions), so they don't clash with forge's D-xx.
- **Branches** keep the codes they were cut with: `feat/gallery-0a` was Baseline: Gallery's, `feat/gallery-0b` Baseline: themes and patterns', and `feat/phase-0c` is Baseline: conventions' integration branch. Each later phase or wave gets an integration branch named for it.

The old codes, for reading issues, PRs and commits from before 2026-12-16:

| Old | New |
|---|---|
| The polish pass, `docs/plans/polish/` | The UI overhaul, `docs/plans/ui-overhaul/` |
| Phase 0 · Foundation; 0.0 | Phase 0 · Baseline; References |
| 0a, 0b, 0c, 0d | Baseline: Gallery, themes and patterns, conventions, checks |
| Checkpoint 0a, 0b, 0c, 0d | The Gallery, themes and patterns, conventions and checks reviews |
| 0b finish (`0b-finish.md`) | Themes and patterns: finish (`themes-and-patterns-finish.md`) |
| 0c-1, 0c-2, 0c-3, 0c-4 (`0c-1-docs.md` …) | Conventions: docs, cards, controls, app shell (`conventions-docs.md`, `conventions-cards.md`, `conventions-controls.md`, `conventions-app-shell.md`) |
| The 0c audit (`0c-audit.md`), the 0c sessions page (`0c-sessions.md`) | Conventions: audit (`conventions-audit.md`), `conventions-sessions.md` |
| 0d's quick checks (`0d-checks.md`) | Baseline: checks (`checks.md`) |
| The conventions review's P1, P2, P3 | Conventions: review fixes |
| C1–C9, D1 | UO-1–UO-9, UO-10 |
| R1–R7, rule 52 | UO-11–UO-17, UO-18 |
| The final gate | Ship |

## How the work runs
### Branches (Alex, 2026-12-15)
- **One umbrella branch, `feat/ui-overhaul`,** in each repo the pass touches. The pass reaches `main` from it when Alex calls the pass done.
- **Each phase or wave has its own integration branch** (`feat/phase-0c`, then Phase 1's and so on), cut from `feat/ui-overhaul`. Its sessions' pull requests merge into it, and it merges into `feat/ui-overhaul` through one pull request, which runs CI once.
- Baseline: Gallery and Baseline: themes and patterns came before this and went to `main` directly (h3ckman/forge-ios#236, #239).

### Sessions
- **This session orchestrates.** It starts the sessions, answers and unblocks them, merges, and archives them when they're done.
- **Every session starts at High effort, not Max.** A session may start its own sub-sessions (also High) for independent pieces, under the same rules. It owns their results and reports them as its own.
- **Every brief carries the same rules:**
  - each repo's `CLAUDE.md`;
  - one tracking issue per session (`track.py`);
  - no Claude attribution;
  - a release note in every PR;
  - licences checked against D-23;
  - **"done" means every box is ticked or named as not done**;
  - the folders it owns (below);
  - the CI budget (below);
  - a before/after screens kit ([15](../done/ui-overhaul/15-screens-kit.md)).
- **Who owns what.** One session per folder at a time:
  - **S1:** ForgeUI, ForgeTokens, Settings, `RootView` and the string catalogues. Once S1 has split the catalogues into one table per area, each session owns its area's table.
  - **Wave 2 sessions:** the folders of their area, named in each sub-plan.

### Phases come first
The waves below are Phase 2 (Build, area by area) of [00 · Phase 0](00-phase-0.md), "The phases". Before them:
- **Phase 0 · Baseline, the baseline that guides Thingforge,** in forge-ios, in four steps: **Gallery**; **themes and patterns** (themes, complexions, patterns and scenes); **conventions** (Apple's); and **checks**. Phase 1 starts when Alex calls the baseline done.
- **Phase 1 · Pilot:** the Printer tab, rebuilt only from the kit.
- **After the waves:** **Phase 3 · Docs**, then **Ship**, where `feat/ui-overhaul` goes to `main` after a snapshot pass, full CI and Alex's review (UO-9).

Every wave works kit first: a piece a screen needs that isn't in the Gallery goes into the kit and the Gallery before the screen uses it.

S1's part of section 01 shrinks to ForgeUI's SwiftUI versions of the patterns, ForgeTokens with contract classes and themes, the gallery and the CI guard. Each Wave 2 session builds its area's approved designs.

### Waves: fewer sessions, batched PRs
Like work is batched into one session and as few PRs as possible. Sessions that touch the same app files run one after another; work in other repos and new packages runs beside them.
```
Wave 0  here (orchestrator)  this plan + decision updates into forge: 1 docs PR, merged at once · the milestone and issues
Wave 1  S1 Foundation        01 02 03 04 15 + 12's UI duplicates   forge: 1 PR, merged at once · forge-ios: 1 PR
        S2 Create+generators 05: the geometry core in sampo-3d first (D-61 option A, D-55; no clash with S1); the Create UI once S1 merges
                                                                   forge-ios: 1 PR (2 if the core is ready long before)
        P1 SlicerKit         the printer catalogue for 09          SlicerKit: 1 PR + release
        P3 sampo-3d       13: one camera, scenes, materials, studio renders   sampo-3d: 1 PR + release
Wave 2  after S1 merges, in parallel:
        S3 Files and 3D      06 08 10 + 12's RealityKit removal + 13 in the app   forge-ios: 1–2 PRs
        S4 Discover          07 (the model page last, once S3's model page lands)   forge-ios: 1 PR
        S5 Printers          09 (after P1; the printers table in S3's index)   forge-ios: 1 PR · forge: 1 PR (infra/pi), merged at once
Wave 3  S6 Finish            11, 14's "now" list, the final screens kit, the device pass with Alex   forge-ios: 1 PR
Wave 4  S7 Docs pass         16: every repo's docs and the in-app help   docs PRs merged at once · forge-ios: 1 PR
```
In total that's **about 8–10 forge-ios PRs, so 8–10 macOS runs.** One PR per sub-plan step would have been 25 or more.

### CI budget
- **Draft first.** Iterate in a draft PR. Drafts get no macOS run: the gate stays red on purpose until the PR is marked ready.
- **Local before ready:**
  - the full test plan on the simulator;
  - `swift test` for every changed package;
  - the Linux package tests in Docker (the Docker socket is reachable);
  - snapshot references recorded locally and looked at.
- **Mark ready once:** one macOS run, then auto-merge (`gh pr merge --auto --squash`). When CI fails for infrastructure reasons, re-run it rather than pushing again. Never push just to see whether it passes.
- **Merge at once what doesn't need CI:**
  - docs, plans and decision updates;
  - tracking-only changes;
  - forge PRs (forge's only required check is the release note).

  Use `gh pr merge <n> --admin --squash` after the local docs check (`tools/docs/check.py`). Do it during the session, not left for the end.
- **Batch across repos:**
  - one forge PR per session;
  - SlicerKit and sampo-3d release once per wave;
  - the app's pin bump rides in the PR that uses it;
  - one string table per area, so parallel PRs don't collide.
- **A shorter queue:** today's p90 wait for a macOS runner is 31 minutes. The self-hosted Mac runner (the `MACOS_RUNNER` fallback) would cut that. Decision 11.

### Instant merges and shared settings ([h3ckman/forge#128](https://github.com/h3ckman/forge/issues/128))
Before Wave 0, Alex runs `build/claude-settings/apply.sh` once. It does two things:
- **Repo merge settings** in all five repos: squash only, the PR title as the subject, merged branches deleted.
- **A committed `.claude/settings.json` and two hooks in each repo,** so worktree and cloud sessions get them too:
  - no attribution;
  - the sibling repos' `CLAUDE.md` loaded;
  - a prompt before the steps only Alex takes;
  - a start-up hook that switches on git hooks, copies forge-ios's local xcconfigs into new worktrees, and fetches origin;
  - **a guard that lets `gh pr merge --admin` through only for pull requests that change docs alone.**

GitHub already allows admin merges: the "Release note" ruleset lets admins bypass its checks in every repo. Alex's user settings already allow `gh pr merge`, and in auto mode an allow rule is settled before the classifier runs. So the guard is what keeps instant merges to docs-only PRs; everything else waits for CI with `--auto`.

### Gates for Alex
- **After S1:** the theme matrix screens kit.
- **After each Wave 2 session:** a before/after kit and a short device checklist.
- **The final device pass.**
- **After the docs pass:** a one-page summary of what changed in the docs.

## How we'll know it's done
**Superseded (2026-12-21):** [Phase 3](phase-3.md)'s checks decide when the overhaul is done. The list below is the 2026-12-14 target, kept as written; what Phases 1 and 2 didn't build waits for after the switch-on (Phase 3, "Left for after the overhaul").

- No colour, font or spacing literal outside ForgeUI, the camera and the 3D views. A CI check enforces this.
- Both themes work everywhere, including system-presented UI, widgets, the Live Activity, Quick Look and the share extension.
- The glossary check passes. No banned words appear ("Workspace", "Save for Later" as a button…).
- Every Create path ends in a 3D preview within one screen of starting it, and four parts (spacer, box with a lid, hook, holder) are made and printed from the phone.
- In Library, a tap opens the 3D view. Share, Rename, Move and Delete work, and an inch model opens at the right size.
- Discover's front page differs on three days in a row. It shows sites without an account (if decision 4 says yes). Every card has a real picture.
- A printer is added in 4 steps or fewer from the model picker. The profile list for it holds only its own presets. A Moonraker key can be entered.
- The screens kit covers every screen in Ember and System, light and dark, at compact and expanded, and Alex has signed off the final kit and the device pass.
- The docs pass is finished:
  - Every repo's docs and every in-app help page describe the app as it is.
  - No doc mentions anything removed.
  - The UI overhaul plan has moved to `docs/plans/done/` with its outcome.
- The pass used about 10 forge-ios PRs or fewer, and nothing that didn't need CI waited for it.

## Decisions for Alex
Each has my recommendation first.

1. **Themes in the pass:**
   - **Ember (default) and System (iOS blue)**, with one more after the pass.
   - Candidates for that one: Steel, Graphite (monochrome), or **Filament**, where the accent follows the colour of the filament loaded in your printer. Filament is our most unusual idea.
2. **Light and Dark:**
   - **follow the system by default, plus an Appearance setting (System · Light · Dark)** for the workshop;
   - or follow the system only, as Apple's HIG prefers.
   The camera, the 3D views and the G-code viewer stay dark either way.
3. **Create opens on:**
   - **a Create home with four ways in, plus a setting to open on the camera instead**, and the camera one press away (Camera Control, the Action button, a Lock Screen control);
   - or camera first, as today.
4. **Catalogues without signing in:**
   - **MyMiniFactory: yes.** Read-only browse and search with Thingforge's app key, straight from the device, no proxy. MyMiniFactory's API guidelines allow browsing without login, and a revoked key falls back to sign-in.
   - **Thingiverse:** keep sign-in for now. One shared app token would be a single rate limit for everyone, Cloudflare blocks scripts, and its terms put a paid build at risk.
   - **Printables, MakerWorld, Cults and Thangs** have no public API. They get link-out cards plus importing through the share sheet.
   - This amends D-59. Emailing MyMiniFactory to confirm is yours to send.
5. **Figma:** **settled by Phase 0 (Alex, 2026-12-14).**
   - Design happens in SwiftUI, reviewed in the Gallery app (D-63).
   - Sketch, with Apple's kit, and Claude Design are optional sketchpads; Claude Design keeps brand work, the website and the pitch.
   - Figma and Penpot aren't needed.
6. **A local database:** **yes: SQLite through GRDB**, as a rebuildable index (the files stay the truth). This replaces the SwiftData index the docs planned.
7. **The geometry core (D-61):** **start it now beside S1,** because Create's promise depends on it. D-61 had it waiting until after TestFlight.
8. **Scan detail:**
   - Ship Apple's on-device `.reduced` with Manifold repair now, called "shape scan".
   - Spike our own detail step (2DGS splats to a mesh, all permissively licensed).
   - **Keep "full detail on a Mac" hidden until the Mac helper exists.**
9. **ViewportKit's name:** **keep it, and make the app actually use its camera and input,** which was D-52's intent. Renaming only makes sense if we drop that. (Alex renamed it sampo-3d on 2026-12-19.)
10. **The words** ([04](04-words.md)):
    - **Print…** is the action on any model (it opens Prepare).
    - **G-code** is what slicing makes, and a **print** is a job and its record.
    - **Scan**, not capture. **Draft** for unfinished Create work.
    - **Generator** for the designs you set sizes for (decided, Alex, 2026-12-18, D-61; this replaced the recommendation of *Template*). *Make It* stays a button label.
    - **Bookmark**, not save, in Discover.
    - **Plates save themselves:** a saved plate is a 3MF plate file that OrcaSlicer opens.

11. **The self-hosted Mac runner:** **turn on the `MACOS_RUNNER` fallback for the pass**, so CI uses your Mac when GitHub's queue is long. Your Mac does the builds while it's on.
12. **Shared settings:** run `apply.sh` (above) before Wave 0. Optionally, also run `apply-user-settings.sh` for your own settings.
13. **Settled: the repos stay side by side** (D-02, confirmed by Alex 2026-12-14). No monorepo, no submodules.
    - Work across repos runs as one session per repo, coordinated here, with one linked PR per repo.
    - Sessions read sibling repos by path and write only in their own.
    - `apply.sh` gives all five repos the same settings.

## After the UI overhaul (parked, labelled `after-polish`)
Fleet view and print queue for print farms · Home Screen widgets and Control Center controls · Visual Intelligence ("models like this part") · NFC spools (OpenPrintTag) · uploading to catalogues and a profile on thingforge.app · the PrusaLink, Elegoo and Bambu connectors · splat-based detail scans · visionOS · Showroom mode.
Each has a line in its sub-plan.
