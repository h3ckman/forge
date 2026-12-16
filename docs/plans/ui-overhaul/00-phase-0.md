# 00 · Phase 0 · Baseline

**Status:** In progress. References are done; Phase 0 was re-planned 2026-12-14 around the Gallery (D-63). Baseline: Gallery and Baseline: themes and patterns are on forge-ios `main`. Baseline: conventions is nearly done on `feat/phase-0c`: every session has merged (h3ckman/forge-ios#248, #249, #254, #256), the checks (#259), the follow-ups (#261), and the review against Apple's guidelines (#260) with its docs fixes (#266), rule 52 (#269) and its three fix packages (#267, #270, #268). Still to do: the Picker-shaped pieces (UO-16), and the conventions review · **Updated:** 2026-12-16 · **Part of:** [the UI overhaul](README.md); it runs before Wave 0, and everything after builds on it

**This is the main plan for Phase 0** (Alex, 2026-12-16). The files under "Plan files and references" below fill in its parts; when they disagree, this page and the newest decision win.

## Names
One name for the project, **the UI overhaul** (Alex, 2026-12-16), with these parts:
- **Phase 0 · Baseline,** in four steps: **Baseline: Gallery**, **Baseline: themes and patterns**, **Baseline: conventions** and **Baseline: checks**. A step ends with its review: **the Gallery review**, **the themes and patterns review**, and so on.
- **Sessions** are named for their step and task: **Conventions: docs**, **Conventions: cards**, **Conventions: controls**, **Conventions: app shell**, **Conventions: audit**, **Conventions: follow-ups**, **Conventions: review** (the review against Apple's guidelines) and **Conventions: review fixes** (P1 navigation and lists, P2 cards and controls, P3 glass and motion). Their sub-plans are named the same way.
- **Later phases:** **Phase 1 · Pilot**, **Phase 2 · Build** and **Phase 3 · Docs**, then **Ship**: `feat/ui-overhaul` → `main`.
- **Decisions** are **UO-1** and on, in the table below, so they don't clash with forge's D-xx.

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

## Decisions
Each says who decided it and where it's written down. The detail behind UO-1 to UO-10 is in [the conventions plan](phase-0/conventions.md).

| | Decision | Decided, and where |
|---|---|---|
| UO-1 | **Cards on Apple's two containers.** A card that opens something is a `NavigationLink` or `Button` with a card button style; a card that only shows something is a `GroupBox` with the kit's card group-box style. Both read one edge and one size from the environment. Replaces the `Card` + `CardStyle` plan | Alex, 2026-12-15; built in h3ckman/forge-ios#254, rule 50 |
| UO-2 | Conventions are a step of their own (Baseline: conventions); verification moves to Baseline: checks | Alex, 2026-12-15 |
| UO-3 | #239 merges at the themes and patterns review without waiting for CI. Sessions can't merge a code PR past its checks (`guard-bash` allows `--admin` only for docs-only PRs), so Alex merges it with GitHub's bypass | Alex, 2026-12-15 |
| UO-4 | The app's stores move into the SwiftUI environment, in Conventions: app shell | Alex, 2026-12-15; h3ckman/forge-ios#248 |
| UO-5 | **The app's tab bar becomes the Gallery's:** Search in its own circle at the trailing end, the bar shrinking as a page scrolls, and the print status moving inline beside it. Alex's tab-bar pick at the Gallery review | Alex, 2026-12-15; D-33, `docs/ui-design.md`, h3ckman/forge-ios#248 |
| UO-6 | A small lint for the old spellings, in the no-literals lint | Alex, 2026-12-15; h3ckman/forge-ios#259 |
| UO-7 | **One integration branch in forge-ios, `feat/phase-0c`.** Each session's PR merges into it; when Baseline: conventions is done, the coordinator merges it into **`feat/ui-overhaul`** through one PR, and `feat/ui-overhaul` goes to `main` at Ship. forge's plan docs merge into forge `main` as docs-only PRs | Alex, 2026-12-15 and 2026-12-16 |
| UO-8 | **Baseline first:** Phase 0 finishes the kit and the Gallery before any Thingforge screen is rebuilt. Phase 1 starts when Alex calls the baseline done | Alex, 2026-12-16 |
| UO-9 | **Speed until Ship:** sessions do no snapshot or screenshot work; each builds, runs `Unit` and pushes once; nothing waits on CI. The one gate is Ship: a snapshot pass (h3ckman/forge-ios#251), full CI and Alex's review | Alex, 2026-12-16 |
| UO-10 | **What the code calls a card:** the styles are named `.card` (`.groupBoxStyle(.card)`, `.buttonStyle(.card)`), with no typealias | As recommended; Alex accepted the plan, 2026-12-15 |
| UO-11 | **The close X follows the title style,** as Apple's current apps do: X trailing beside a large title; X leading with an inline title and on task sheets; on a page pushed inside a sheet, the back circle leading and X trailing. The placement is written out, and the X is a way out, not a requirement: a sheet resting at a detent with a grabber may leave it out. This superseded, the same day, the review's first call (no placement, so X leading), once Apple's own apps showed otherwise | Alex, 2026-12-16; forge-ios rule 16 (h3ckman/forge-ios#269) |
| UO-12 | **`GlassCard` takes Apple's `Glass` value:** the group-box style is `.groupBoxStyle(.glass(.regular.tint(c)))`, with no enum of our own | Alex, 2026-12-16; h3ckman/forge-ios#268, `docs/ui/components.md` (#266) |
| UO-13 | **Glass chips show "on" with the glass's own tint** (`.regular.tint(…).interactive()`), not a wash painted inside | Alex, 2026-12-16; h3ckman/forge-ios#268 |
| UO-14 | **Editors open as full-screen covers** that zoom from their source and close with an X; the tab bar hides only under a modal | Alex, 2026-12-16; forge-ios rule 7 (#266), built in #267 |
| UO-15 | **With Reduce Motion, a move lands at once or fades,** and decorative loops stop; information keeps updating | Alex, 2026-12-16; forge-ios rule 39 (#266), built in #268 |
| UO-16 | **The Picker-shaped kit pieces take content** (`HorizontalMenu`, `ChoiceList`, the mode switch, the tool palette), read with Apple's container API. Still to do, in a package of its own | Alex, 2026-12-16; h3ckman/forge-ios#260 |
| UO-17 | **"Layout classes"** for our four breakpoints, which decide density inside a column; Apple's size class decides structure | Alex, 2026-12-16; forge-ios rule 3 (#266), `docs/ui-design.md` |
| UO-18 | **Follow Apple in spirit:** exact where Apple is exact (how a thing is built, documented behavior, accessibility, nothing lost); within Apple's range where it's loose, naming the example followed | Alex, 2026-12-16; forge-ios rule 52 (h3ckman/forge-ios#269) |

**Goal:** one standard for every Thingforge screen, one you can see, touch and test.
- **iOS is the base.** SwiftUI's own controls, as Apple ships them, are what everything is measured against.
- **The kit** is our components and patterns, in ForgeUI.
- **The Gallery** is a small app that shows both, with:
  - switches for appearance, theme, complexion and text size;
  - scenes that combine the pieces.

  It's built from the kit, so it's also the first example of using it. Its spec: [phase-0/gallery.md](phase-0/gallery.md).
- **The rules** are one Markdown page, shown in the Gallery too.
- **Kit first:** after Phase 0, a screen that needs something new adds it to the kit and the Gallery first. Nothing is built up front "in case".
- **The baseline comes first** (Alex, 2026-12-16, decision UO-8). Phase 0 builds the baseline that guides Thingforge: the kit and the Gallery, in line with Apple's conventions. No Thingforge screen is rebuilt in Phase 0. Phase 1 starts when Alex calls the baseline done.
- **Speed until Ship** (UO-9). Sessions do no snapshot or screenshot work, build, test and push once, and nothing waits on CI. The one gate is `feat/ui-overhaul` → `main`: a snapshot pass (h3ckman/forge-ios#251), full CI and Alex's review.

**Why this way:**
- On 2026-12-14 we tried three times to rebuild iOS by hand:
  - a base inside Claude Design;
  - web copies of Apple's kit;
  - Apple's kit in Sketch.

  Each one made the start heavier.
- Apple's licence rules out copying its kit (D-63).
- SwiftUI already draws iOS exactly. So the standard is code, and the Gallery makes it visible.

## How Phase 0 runs
| Step | Where and who | What | Ends with |
|---|---|---|---|
| **References** (done; repeat when new screenshots arrive, time-boxed to an hour or so) | forge, the orchestrator with helpers | The survey, the per-app folders, `INDEX.md`, and an addendum to the catalog | The catalog, for Baseline: themes and patterns |
| **Baseline: Gallery** | forge-ios, one session | The Gallery app: the shell, Browse, Search, the entry page, Foundations, Rules and the Environment sheet; the registry; every native entry; the rules page; the first snapshots; the kit-first rule | **The Gallery review:** Alex runs it on iPhone and iPad, and picks the tab bar |
| **Baseline: themes and patterns:** themes, complexions, patterns and scenes | forge-ios, plus forge for tokens; one session | The System and Thingforge themes and two or three complexions; the twenty-two starter pattern families; the ten scenes; the symbol language and custom symbols; the overlay study | **The themes and patterns review:** Alex picks a complexion and approves the patterns and scenes |
| **Baseline: conventions:** Apple's conventions | forge-ios, four sessions at Medium effort, each with a sub-plan ([phase-0/conventions.md](phase-0/conventions.md)) | The conventions docs; cards and collections; controls and sheets; the app's shell and stores (done) | **The conventions review:** Alex looks at the card page, Browse, and the controls and sheets in the Gallery |
| **Baseline: checks** | forge-ios, beside Conventions: controls and merging after it, before Phase 1 (UO-8); [phase-0/checks.md](../done/ui-overhaul/checks.md) | The checks that run in seconds: the old-spellings and no-literals lints and the registry checks. The snapshot-based checks, contact sheets and the CI change move to Ship (UO-9) | **The checks review:** green checks; Alex calls the baseline done |

- **Pull requests:**
  - **forge:** this plan, then the token changes for Baseline: themes and patterns.
  - **forge-ios:**
    - Baseline: Gallery merges at its review, so later work can use the Gallery at once.
    - Baseline: themes and patterns merges at its review, without waiting for CI (Alex, 2026-12-15).
    - Baseline: conventions works on one integration branch in forge-ios, `feat/phase-0c`: each session's PR merges into it, and the coordinator merges it into `feat/ui-overhaul` once Baseline: conventions is done. The UI overhaul reaches `main` from `feat/ui-overhaul` when Alex calls it done (Alex, 2026-12-15). Baseline: checks merged into it too.
    - forge's plan docs merge into forge `main` as docs-only pull requests, so the plan is tracked in one place (Alex, 2026-12-16).
  - **h3ckman/forge#139** (the first try at Baseline: Gallery) closes unmerged. Its rules page moves to forge-ios, and its guides are source material for the native entries.
- **Sessions use helpers, not more PRs.** A session may split its work across subagents for disjoint files, such as one per native group, at High effort, on its own branch.
- **Every session knows the others:**
  - Each brief lists the sessions running, their folders and their review.
  - A session touches only its own folders, and asks the orchestrator before changing anything shared.
  - Phase sessions use their own worktrees, never the main checkouts.
- **A step's review isn't "done"** (Alex, 2026-12-14). After each one, a build-out pass fills the gaps until Alex calls the first pass done.
- **At a review,** the session reports on its issue: what to run and look at, the checks, and what's not done. It messages the orchestrator and stops for Alex.
- **Tracking:**
  - the umbrella is h3ckman/forge#132;
  - Baseline: Gallery, Baseline: themes and patterns, each Baseline: conventions session and Baseline: checks get forge-ios issues;
  - forge#133 and #134 close, pointing to them.

## Plan files and references
**The plan's parts,** in [phase-0/](phase-0/):
- [gallery.md](phase-0/gallery.md): the Gallery's spec (its screens, the registry, the snapshot matrix, the checks, and "Built to last").
- [pattern-catalog.md](phase-0/pattern-catalog.md): the pattern menu, from the survey of other apps.
- [conventions.md](phase-0/conventions.md): the conventions plan, with the detail behind UO-1 to UO-10, its sessions and its order.
- [conventions-sessions.md](phase-0/conventions-sessions.md): how every Conventions session works (the mantra, builds and tests, finishing, the don'ts).
- The session sub-plans, all finished and moved to [`plans/done/ui-overhaul/`](../done/ui-overhaul/):
  - [themes-and-patterns-finish.md](../done/ui-overhaul/themes-and-patterns-finish.md) and [conventions-docs.md](../done/ui-overhaul/conventions-docs.md), done;
  - [conventions-cards.md](../done/ui-overhaul/conventions-cards.md), [conventions-controls.md](../done/ui-overhaul/conventions-controls.md) and [conventions-app-shell.md](../done/ui-overhaul/conventions-app-shell.md), done;
  - [conventions-audit.md](../done/ui-overhaul/conventions-audit.md), the read-only audit, done: its findings are on h3ckman/forge-ios#255;
  - [checks.md](../done/ui-overhaul/checks.md), Baseline: checks, done;
  - [conventions-follow-ups.md](../done/ui-overhaul/conventions-follow-ups.md), the audit's quick fixes, done (h3ckman/forge-ios#261);
  - [conventions-review.md](../done/ui-overhaul/conventions-review.md), Conventions: review, the baseline and our docs against Apple's own guidelines, done: its findings and work packages are on h3ckman/forge-ios#260. Conventions: review fixes, its three code packages, had no sub-plan of their own: P1, P2 and P3 merged (#267, #270, #268). The docs fixes merged in forge-ios (#266) and here (h3ckman/forge#173).

**Apple's design, as we've written it down:**
- forge [docs/research/apple-tutorials.md](../../research/apple-tutorials.md): what Apple's tutorials and samples teach (Develop in Swift, App Dev Training, the sample apps), topic by topic, with links and a verdict on our code. It's the basis of Baseline: conventions.
- forge [docs/research/apple-frameworks.md](../../research/apple-frameworks.md): the Apple frameworks worth building on, and in what order.
- forge [docs/ui-design.md](../../ui-design.md): Thingforge's design principles, layout by Apple's size class and our layout classes (UO-17), and the tab bar.
- forge-ios `docs/conventions/swiftui.md`: how we write SwiftUI, each convention a short rule with its Apple link, the spellings to avoid, and "Apple's references". Written in Conventions: docs.
- forge-ios `docs/conventions/ui.md`: the rules page (52 rules, each with its check, read in spirit as rule 52 says), linking the Human Interface Guidelines page behind it.
- forge-ios `docs/ui/gallery.md` (running the Gallery, adding an entry, the snapshot matrix), `docs/ui/components.md` (the kit's components), `docs/app/system-surfaces.md` (Live Activity, widgets and the other system surfaces) and `docs/ui/snapshot-tests.md`.
- Apple's own pages: the Human Interface Guidelines, Develop in Swift, App Dev Training and the SwiftUI documentation, linked from `apple-tutorials.md` and forge-ios `docs/conventions/swiftui.md` rather than copied.

**Other research:** [ux-landscape.md](../../research/ux-landscape.md) (how other apps handle each screen) and [printed-icon.md](../../research/printed-icon.md) (the printed reveal). Alex keeps the reference screenshots, Apple's iOS 27 kit and the Sketch file in his private Design folder; nothing depends on them.

## Principles
1. **iOS is the base.** Use SwiftUI's controls, styles, colours, type and glass as they come. Never redraw them, and never copy Apple's values. Read Apple in spirit: exact where Apple is exact, within Apple's range where it's loose (forge-ios rule 52, UO-18).
2. **One source of truth: the kit's code.** The Gallery shows exactly what ships.
3. **Kit first, as we go.** Phase 0 sets the standard and a starter set; everything else is added when a screen needs it.
4. **Native first.** A pattern is a recipe of native parts, never a redrawing of one.
5. **Built to last.** The kit should mostly keep working on iOS 28 and 29 (below).
6. **Simple to maintain:**
   - the rules are one page;
   - the registry is the one list, and the checks are generated from it;
   - there are no second copies to keep in step. Sketch, with Apple's kit, and Claude Design are optional sketchpads.
7. **This is a new baseline.**
   - Existing material is evidence, not rules. That covers designs, specs, UI notes, mockups, ForgeUI and today's screens.
   - Where any of it conflicts with the baseline, the baseline wins, and the old material is rewritten or retired.

## Where everything lives
| Part | Where |
|---|---|
| The kit: our components and patterns | forge-ios `Packages/ForgeUI` |
| The Gallery: the app, its registry, scenes, sample data and tests | forge-ios, a `Gallery` app target |
| The rules page | forge-ios `docs/conventions/ui.md`, bundled into the Gallery |
| How to run the Gallery and add an entry | forge-ios `docs/ui/gallery.md` |
| Tokens: brand, roles, themes, complexions | forge `design/tokens/`, generated into ForgeTokens |
| Specs for behaviour every platform shares | forge `design/components/` |
| Our custom symbols | forge `design/icons/`, shown in the Gallery |
| The pattern catalog (the menu), and the reference screenshots | [phase-0/pattern-catalog.md](phase-0/pattern-catalog.md); Alex's private `Design/References/` |
| Sketch and Apple's kit | Optional and private, on Alex's Mac; nothing depends on them |

## Kit first: how every screen gets built
1. **Look.** Find each piece the screen needs in the Gallery.
2. **Add what's missing, to the kit first:**
   - it goes in ForgeUI, and takes plain values rather than app data;
   - it gets a Gallery entry with sample data, its variants, every state, the rules it follows, and its ids;
   - check it in every theme, complexion, appearance and text size, and record its snapshots.
3. **Build** the screen only from kit pieces, with no one-off styling.
4. **Review.** The PR shows the Gallery's snapshot differences and the screen's images. Alex looks at those, or runs the Gallery or the app.
5. **Change once.** Changing a piece changes every screen that uses it, and the snapshot differences show where.

## Built to last: iOS 28 and 29
The kit should mostly keep working on new iOS releases, and only new things should need work. How (details at the end of [the Gallery spec](phase-0/gallery.md)):
- **Compose Apple's parts:** controls, styles, colours, type and glass, so the kit picks up Apple's restyles.
- **Copy none of Apple's sizes** into tokens, and use concentric shapes.
- **One accent, everything else iOS's own:** the app sets its AccentColor and nothing more, so iOS's colors keep up with Apple's restyles.
- **One wrapper of ours** around each API likely to change.
- **Nothing fragile.** Hard deprecations fail the build. Most of the old spellings are Apple's soft deprecations, which the compiler doesn't flag, so the spelling lint (`SourceLintTests`) catches those.
- **Patterns describe intent,** so a native replacement can slot in behind the same API.
- **A yearly pass in June:** run the Gallery on the new iOS beta's simulator, then accept, fix or adopt each snapshot difference.

## Baseline: Gallery
1. **The Gallery app:**
   - its own target in forge-ios;
   - builds only ForgeUI and ForgeTokens;
   - runs on iPhone and iPad, in the Simulator and on device.
2. **Its screens,** as [the spec](phase-0/gallery.md) describes:
   - the shell and the environment bar;
   - Browse, Search and the entry page;
   - Scenes (empty for now), Foundations with the Type lab, and Rules;
   - Settings: Appearance, App Icon, Developer and About;
   - the Environment sheet, What's New, and the first tip.
3. **The registry,** with the pages, the snapshot matrix and the accessibility ids generated from it. Entries get size controls where size matters.
4. **Every native entry** in the spec's table, untouched, with its variants and states. #139's guides are source material: their SwiftUI already compiles against iOS 27.2.
5. **The rules page,** moved from #139 to forge-ios `docs/conventions/ui.md`, numbered, and bundled into the Gallery.
6. **Both tab bars side by side:** Search in its own circle, and D-33's five equal tabs. Alex picks one at the Gallery review, and D-33 and `docs/ui-design.md` are updated to match.
7. **The first snapshots:** the lean matrix for the native entries.
8. **The kit-first rule** in forge-ios `CLAUDE.md`, and `docs/ui/gallery.md`, saying how to run the Gallery and add an entry.

**The Gallery review:**
- Alex runs the Gallery on his iPhone and iPad, or in the Simulator, and tries the switches.
- He picks the tab bar.
- The PR merges.

## Baseline: themes and patterns
1. **Theming the native way** (Alex, 2026-12-15: "go native"). There's no theme engine in the app:
   - Thingforge's ember is the app's AccentColor, in the asset catalog;
   - iOS's own colors handle text, backgrounds and separators;
   - product colors (printer and job states, the heat scale, chart colors) come straight from ForgeTokens as named colors.

   The Gallery keeps System beside Thingforge as a preview, a tint on its stage.
2. **Complexions:** two or three candidates, as previews in the Gallery only. Once Alex picks one, its values become plain tokens and the others are deleted. Each sets colour, type (the Type lab's choices) and density (compact, regular or roomy spacing). Each is a switch in the Gallery, with a contact sheet per complexion showing every pattern.
3. **The twenty-two starter pattern families** in the spec, about 100 variants. The ones on the [catalog](phase-0/pattern-catalog.md)'s "needed soon" list come first.
4. **The ten scenes,** with live sample data.
5. **Symbols:**
   - the symbol language on the Foundations page;
   - our first custom symbols, which import cleanly into the SF Symbols app;
   - a flat, one-color Thingforge glyph as a custom symbol, for places inside the app (the Settings header, About, What's New, empty states), so it can use symbol effects and the printed reveal.
6. **The overlay study:** each overlay treatment over five backdrops. One treatment is chosen each for the camera, the plate and photos (see the pattern menu below).

7. **The printed reveal** ([research](../../research/printed-icon.md)), about four days:
   - `.printedReveal(_:progress:)` in ForgeUI draws any view (the icon, a wordmark, a symbol, a shape, text) bead by bead behind a moving hot end;
   - `PrintedMark` plays the icon from its own Icon Composer layers (`design/brand/icon/export/icon-composer/`, the same bytes as in `Thingforge.icon`):
     - the anvil is printed;
     - the glow follows the nozzle as the hot tip's light;
     - the reflection and spark arrive with the strike.

     A build step in forge's `tools/icons/build.py` exports the four layers and the toolpath file. A check confirms the last frame matches the real icon;
   - its Gallery entry has variants for each subject, and every setting as a control;
   - one `MotionPolicy` (speed, and reduced) in ForgeUI's environment sets how fast our animations play. The Gallery's Environment sheet changes it; in the app it's under Settings › Developer › Animation Speed, in debug builds only. Reduce Motion always wins.

   The welcome adopts the reveal when it's rebuilt: the animated view only, with no 3D or G-code viewer for now (Alex, 2026-12-15).

8. **Icon variants:** a variants table in forge's `tools/icons/build.py`, giving the Gallery's icon, the Light, Dark and Mono alternates for Settings › App Icon, and later the Camera app's icon.

9. **Capture components:** the camera, LiDAR and AR, and their overlays. How the Gallery shows them, and whether it may depend on CaptureKit, is being worked out in `forge-ios/docs/plans/gallery-capture.md`.

10. **A leaner snapshot matrix** (Alex, 2026-12-15; moved up from verification, so the rest of Phase 0's runs are shorter; before it, 1,719 pictures and 390 MB; Baseline: Gallery's side done in #236):
    - commit each entry's default look on iPhone in Light and in Dark, each other variant and state once, and the iPad picture only where the layout branches;
    - `accessibility3` and Increased Contrast aren't committed: they're drawn on demand at Ship (UO-9) and in the nightly run;
    - a check fails on a reference that no case draws;
    - local runs re-record and confirm only the entries a change touches (`GALLERY_SNAPSHOT_ONLY`); CI's ready run and the nightly run on `main` do the full committed matrix.

**The themes and patterns review:**
- In the Gallery, Alex picks a complexion and approves the patterns and scenes.
- The PR merges, without waiting for CI: Alex merges it (decision UO-3).

## Baseline: conventions
Alex, 2026-12-15: bring the kit and the Gallery in line with the conventions Apple teaches, without losing any of the Gallery's functionality. The plan, decisions and sessions are in [phase-0/conventions.md](phase-0/conventions.md); the research behind it is [`docs/research/apple-tutorials.md`](../../research/apple-tutorials.md). In short:
1. **The conventions docs** (session Conventions: docs, merged): forge-ios `docs/conventions/swiftui.md` with Apple's links, rules 50 (cards) and 51 (lists), and the tab bar in `docs/app/navigation.md`.
2. **Cards and collections** (Conventions: cards, merged, h3ckman/forge-ios#254):
   - one card look on Apple's two containers: a card button style for links and the card group-box style for panels;
   - lists that are `List`s;
   - Browse with every feature it has;
   - `PreviewCard` removed.
3. **Controls and sheets** (Conventions: controls, merged, h3ckman/forge-ios#256):
   - `NumberEntry` on `Stepper`, and the kit takes the tint;
   - the Gallery's sheets close as rule 16 says;
   - only the Ember complexion is left;
   - iOS's glass toggle replaces the HUD toggle.
4. **The app's shell and stores** (Conventions: app shell, merged, h3ckman/forge-ios#248): the stores in the SwiftUI environment, and the Gallery's tab bar in the app. This was Phase 0's one app change (UO-4, UO-5). The app's remaining checks wait for Phase 1 (UO-8).
5. **The audit and its follow-ups** (Conventions: audit, h3ckman/forge-ios#255; Conventions: follow-ups, merged, #261).
6. **The review against Apple's guidelines** (Conventions: review, h3ckman/forge-ios#260), and Alex's calls on it (UO-11 to UO-18):
   - the docs fixes, merged (#266, and h3ckman/forge#173 here);
   - rule 52, Follow Apple in spirit, merged (#269);
   - Conventions: review fixes: P1 navigation and lists (#267), P2 cards and controls (#270) and P3 glass and motion (#268), all merged;
   - the Picker-shaped pieces taking content (UO-16), still to do.

**The conventions review:**
- Alex runs the Gallery and looks at `kit.card`, Browse, and the controls and sheets, in Light and Dark, compact and expanded, and at the largest text size.
- He reads `docs/conventions/swiftui.md`.
- The coordinator merges `feat/phase-0c` into `feat/ui-overhaul` without waiting on CI (UO-9). Baseline: checks merged into `feat/phase-0c` first (h3ckman/forge-ios#259).

## Baseline: checks
**Cut to what runs in seconds** (UO-9), beside Conventions: controls (Alex, 2026-12-16: more in parallel), merged after it (h3ckman/forge-ios#259), before Phase 1 (UO-8):
- the registry checks;
- the no-literals lint, with the old spellings (item 7);
- the yearly iOS pass, written down (item 6).

Its sub-plan is [phase-0/checks.md](../done/ui-overhaul/checks.md), and its PR targets `feat/phase-0c`. Everything else below needs a simulator or snapshots, so it moves to Ship, before `feat/ui-overhaul` goes to `main`: the audits, contrast and stress, the interaction tests, the contact sheets, the CI change, the sweeps and the label.

1. **The generated checks** from the spec. UI tests launch with `-ForgeMotionSpeed 0`, so our animations finish at once:
   - accessibility audits;
   - contrast and stress;
   - interaction tests for every entry, and each scene's flow;
   - registry checks;
   - the no-literals lint.
2. **Contact sheets** on demand, for the visual pass.
3. **CI:**
   - A fast Gallery job, which builds only ForgeUI and the Gallery, runs on pull requests that touch ForgeUI, ForgeTokens or the Gallery.
   - The kit is verified once there. So the app's own UI tests shrink to a few end-to-end flows, and screen snapshots stay only where a screen's layout branches.
   - Measure CI time before and after.
4. **Sweeps on demand** (Alex, 2026-12-15): draw the full text-size, complexion and Increased Contrast sweeps on demand or in the nightly run, without committing them. The committed matrix was trimmed in Baseline: themes and patterns (its item 10).
5. **A `skip-snapshots` label** (Alex, 2026-12-15): on a pull request, the App workflow runs the `Unit` plan instead of the full one, and the nightly run still covers everything. Only Alex approves it: adding the label stops for his approval through forge's settings (`tools/claude/settings-fragment.json`, forge#128).
6. **The yearly iOS pass,** written into `docs/ui/gallery.md`, with an issue for June 2027.

7. **A lint for old spellings** (Alex, 2026-12-15): `foregroundColor`, `cornerRadius`, `Section(header:)` and the `navigationBar…` placements fail the no-literals lint.

**The checks review:**
- The quick checks are green, and the PR merges.
- Alex calls the baseline done, and Phase 1 starts.

## Symbols: Apple's, and ours
- **Apple's symbols** are used by name in SwiftUI, so the Gallery shows the real ones, and there's no list to keep.
  - The symbol language (below) is a page in the Gallery's Foundations.
  - Our custom symbols live in forge `design/icons/`.
- **Two icon styles, mixed the way Apple's apps mix them:**
  - **Full-colour** marks things with an identity:
    - coloured icon tiles in settings-style rows;
    - category and source icons;
    - app and brand icons;
    - multicolour symbols where colour is meaning.

    Ours: printer models and connectors, filament materials, catalogue sources, settings sections.
  - **Flat symbols in one colour,** tinted by the accent or a label colour, are for generic actions and objects: share, add, more, sort, edit, close.
  - A screen can use both. Colour goes on what something is, flat goes on what you do with it.
  - Both styles are part of the kit. The rules page gives the rule, with examples from the survey.
- **Variants and rendering, shown in the Gallery:**
  - **Variants:** fill, slash, and circle, square or rectangle enclosures;
  - **Rendering modes:** monochrome, hierarchical, palette, multicolour, gradient;
  - **Variable colour** (a value from 0 to 1);
  - **Symbol effects:** bounce, pulse, breathe, wiggle, rotate, replace, appear and disappear, and Draw on and off. The Gallery plays each one, and its Reduce Motion version.
  - **Combinations:** a symbol with a badge, stacked symbols, and symbols inside an `IconTile`.
- **Our symbol language:** each meaning gets one symbol and one behaviour, used everywhere. Starting ideas:
  - **Printer states:**
    - idle: still;
    - heating: `flame` with variable colour rising;
    - printing: `printer` breathing;
    - paused: replace to `pause`;
    - done: `checkmark` drawn on;
    - error: `exclamationmark.triangle` wiggling once.
  - **Temperatures:** `thermometer.variable`, its value set to current ÷ target, coloured along the heat scale.
  - **Fan:** `fan`, rotating with speed.
  - **Filament:** our spool symbol in palette mode, filled with the filament's real colour.
  - **Progress:** our `layers` symbol as a variable-colour symbol, where layers light up as the print grows.
  - **Create:** `sparkles` for AI, `ruler` and `level` for Measure, `camera.viewfinder` for Scan, `wand.and.stars` for Generate.
- **Our custom symbols, in forge `design/icons/`:**
  - Starter set (about 20): nozzle, hotend, print head, bed, build plate, spool, filament, layers, extruder, caliper, bed mesh, z-offset, support, infill, brim, first layer, G-code file, model file, scan, enclosure.
  - Each is Apple's custom-symbol template format (an SVG with weight and scale masters, and layer notes so hierarchical, palette and variable colour work), plus a plain SVG master for Android and the web.
  - **You import them into the SF Symbols app** (File › Import, or drag the templates in). The app validates them, and you can refine them there. Xcode takes the same files as `.symbolset`s.
  - They're drawn from scratch, never modified from Apple's symbols, so they're ours and usable on every platform.
  - Claude Code drafts them at Regular weight with simple geometry. The full weight range follows once the shapes are approved.

## Motion: mostly Apple's, written down
**Yes, it belongs in Phase 0.**
- How a thing appears, moves and leaves is part of each component and pattern, so it's specified with them.
- Mostly we use Apple's built-in motion and write down when to use it; we invent little.
- It comes from the SDK (checked in iOS 27.2) and the HIG.

**What iOS 27 gives us** (Baseline: Gallery: each native entry shows how it appears and leaves, with Replay):
- **Liquid Glass morphing:**
  - menus and menu pickers grow out of the button that opens them and shrink back into it;
  - glass shapes next to each other merge and split (`GlassEffectContainer`, `glassEffectID`, `glassEffectTransition`).
- **Things growing from their source:**
  - a sheet or popover grows out of its bar button (`matchedTransitionSource` on the toolbar item, then `.navigationTransition(.zoom(sourceID:in:))`);
  - a tile zooms into its page the same way;
  - iOS 27 adds a cross-fade navigation transition (`CrossFadeNavigationTransition`).
- **Presentation and bars:**
  - sheet detents and stacked sheets;
  - a compact date picker expanding in place;
  - confirmation dialogs anchored to their source;
  - tab bars and toolbars that minimize on scroll;
  - the scroll-edge effect.
- **Symbol effects:** bounce, pulse, breathe, wiggle, rotate, replace, appear and disappear, and Draw on and off. Variable colour too.
- **Values and timing:**
  - numbers that roll in place (`contentTransition(.numericText())`);
  - springs (`.smooth`, `.snappy`, `.bouncy`);
  - phase and keyframe animators;
  - scroll-linked transitions (`scrollTransition`);
  - haptics (`sensoryFeedback`).

**What we add** (Baseline: themes and patterns, a Motion group). Each pattern gives its native recipe, its spring or duration token, its haptic and its Reduce Motion version.
- ★ **Accessory to full screen:** the print-status accessory in the tab bar opens into the live printer view. It's Music's mini player opening into Now Playing, and it closes back into the bar.
- ★ **Tile to page:** a model or printer card zooms into its page, and Back shrinks it home.
- ★ **Button to sheet:** Slice, Print and Add open by growing out of their button.
- ★ **Chip selection:** the highlight slides between chips, and the page below cross-fades.
- ★ **Live values:** temperatures, times and progress roll in place, and rings fill smoothly.
- ★ **State changes:** the symbol language's effects, with matching haptics. Heating breathes, done draws on, and an error wiggles once.
- **Plate tools:** the tool palette morphs into its inspector, and transform handles snap with a haptic tick.
- **Capture:** the shutter flash and the count; the object-capture ring filling.
- **Moments:**
  - print done: a check draws on, with a success haptic;
  - the first part made in Create;
  - What's New and onboarding showing their content in sequence, once.

**Rules:**
- Native transitions first. Custom motion only where it explains a change.
- Every motion has a Reduce Motion version: a fade or nothing. Nothing essential is shown only through motion.
- Timing comes from tokens. Forge's `motion.tokens.json` (quick 150 ms, standard 250 ms, slow 400 ms, three curves) maps to SwiftUI springs on iOS, and the curves stay for the web.
- Scroll-linked motion stays subtle: only `scrollTransition` and `visualEffect`, only where it explains where something is, and off with Reduce Motion. The HIG asks that motion be purposeful and optional.

**In the Gallery:**
- Replay plays an entry's motion again, and Slow plays it five times slower.
- The scenes show the key journeys' transitions.
- Each entry's About says how it moves.

**Where it lands:**
- Baseline: Gallery: native motion, written down;
- Baseline: themes and patterns: the Motion group;
- Baseline: themes and patterns: the key journeys' transitions, in the scenes;
- Phases 1 and 2: built into the screens, with a motion check (Reduce Motion on and off) in every review.

## The pattern menu: what the survey found
**The survey is done.** It drew on:
- 532 of your iPhone screenshots across 39 Apple apps, sorted in `Design/References/` with an `INDEX.md`;
- the Health and Fitness notes.

It became the catalog, [phase-0/pattern-catalog.md](phase-0/pattern-catalog.md). That holds:
- 13 navigation paradigms;
- 138 patterns in 13 groups, each with where it's seen, a native recipe, its Thingforge use and a priority: 115 needed soon, 23 later;
- an addendum from the third batch: 25 more patterns, the tips decision (TipKit's popover tip teaches a control), and the rule for mixing full-colour and flat icons;
- ten flow templates;
- the theming rules and adaptations Apple's apps follow;
- motion caught mid-animation;
- 19 conventions to adopt;
- what's still missing.

| Group | Patterns | Needed soon |
|---|---|---|
| Navigation and filtering | 14 | 14 |
| Heroes and feeds | 12 | 9 |
| Status, stats and charts | 13 | 10 |
| Cards and rows | 13 | 12 |
| Lists, selection and editing | 6 | 3 |
| Forms and input | 12 | 10 |
| Pickers and menus | 12 | 11 |
| Sheets and presentations | 9 | 8 |
| Flows | 11 | 8 |
| Overlays and media controls | 11 | 8 |
| Editors and tool strips | 8 | 7 |
| Feedback | 8 | 7 |
| Empty, loading and error states | 9 | 8 |
| Glance | none captured; built from our own list below | — |

**How a pattern gets built:**
- Kit first (above): in ForgeUI, with a Gallery entry, from the screenshots it cites.
- Baseline: themes and patterns builds the starter set; the rest come as screens need them.
- The reference screenshots stay private.

**What it settles about the app's shape:**
- The tabs stay in a floating capsule. Whether Search gets its own circle is picked at the Gallery review; D-33 chose five equal tabs.
- The print status sits in the tab bar's accessory slot and shrinks with the bar. It opens into the live printer view.
- Detail pages, like a model or the live printer, float their controls with no bar.
- Editors (the plate, Measure, the generators) take over the bottom from the tab bar.
- Printer setup and settings are sheets with their own navigation.
- A title menu switches printers, and the subtitle under the large title carries live status ("Printing · 42%").

**Flow templates** (catalog §3):
- What's New;
- first launch;
- in-tab intro;
- setup wizard;
- picker steps;
- permission primer;
- paywall and plan picker, only if D-38 needs one;
- builder;
- multi-step sheet;
- discovery and scan.

Thingforge's flows map onto them:
- printer setup is a setup wizard;
- connecting a printer is discovery and scan;
- slicing and Create's steps are picker steps and builders;
- the camera, local-network and notification prompts each get a permission primer first.

**Conventions every design follows** (catalog §7). They go into the rules page, and the Gallery's checks cover the ones a test can see.
1. **Sheet top bar:**
   - on task sheets, X leading, a centred title and the check trailing;
   - on browse sheets, a large title with X trailing;
   - on pushed pages, a back circle.
2. **The check stays grey** until the form is valid and changed. Next, Begin and Send work the same way.
3. **Three button weights:** filled for the one main action, tinted for an empty state's action, grey glass for equal choices.
4. **Buttons stack full width at the bottom,** primary above secondary. Side by side only in alerts and small cards.
5. **Back is an icon circle.** The last step drops the X and shows Done.
6. **Menus:**
   - they grow from their trigger;
   - context menus lift the item;
   - destructive items go last, in red;
   - unavailable items stay, dimmed.
7. **One accent.** Toggles stay system green, red is only for destructive actions, and data colours stay separate.
8. **Search:**
   - its own circle in the tab bar;
   - at the bottom for long lists;
   - under the title on search-first pages;
   - above the keyboard when focused.
9. **Row ends:** ↗ for rows that leave the app, › for in-app, nothing for read-only values.
10. **Every toggle is explained,** by a footer or an inline line.
11. **Empty states** are centred on tab roots and top-aligned in sheets.
12. **Loading keeps the layout:** a spinner in place, then the result in the same spot.
13. **Live status goes in the subtitle** under the large title.
14. **Glass only on the control layer.** Content cards are solid.
15. **Select mode:** the title becomes the count, and bottom actions wake with a selection.
16. **Pickers:**
    - a few options: a menu in the row;
    - options that need explaining: a pushed list with a footer;
    - visual options: picture cards;
    - instant switches: segmented.
17. **A privacy note** on every first-launch and permission screen.
18. **Tips:** inline tips have only an X, or one link row; popover tips point at their control.
19. **AI output** carries its mark, a Beta capsule where it applies, and Report a Concern.

**Theming and adaptation, as Apple does it** (catalog §4–5). These are the starting rules for the themes in Baseline: themes and patterns.
- **One accent per app,** on actions, selection, links and confirm, never on body text. System controls keep system colours: toggles stay green even in lime Fitness.
- **Data and category colours are separate from the accent,** and an item's own colour carries through its flow (Focus, State of Mind). Ours are printer states, the heat scale and filament colours.
- **Identity comes from type and art, not from the chrome:** Books' serif, News' publisher type, Health's category art. The ground is true black, cards are solid grey, and glass sits only on controls.
- **Things adapt:**
  - glass tints to what's behind it;
  - sheets recolour by category or mood;
  - a map layer tints its controls;
  - edit mode compacts cards;
  - documents keep a light page inside dark chrome;
  - the check changes with state.
- **Our versions:**
  - the plate and the webcam tint the glass over them;
  - a printer's state colours its live view;
  - a filament's colour carries through to its spool symbol.

**New semantic tokens.** Each aliases a system colour by default and has a contract class:
- `accent-text`;
- data-series colours;
- job states: in progress, paused, done, failed.

**Our additions on top of the catalog:**
- **Native components used in interesting ways:**
  - ★ a glass button group as a floating tool palette (plate tools);
  - ★ a segmented control as a floating mode switch over a canvas;
  - ★ a slider with ticks as a layer scrubber, with a value bubble;
  - ★ a stepper and text field as a compact number entry;
  - ★ a keyboard accessory bar with a unit switch (mm or in);
  - a menu as a toolbar picker with checkmarks;
  - menus with sections and submenus for printer actions;
  - a context menu with a live preview on model tiles;
  - Gauge inside chips;
  - the colour picker as a filament swatch;
  - a date picker for scheduling a print;
  - an iPad popover for quick settings;
  - the edit menu for object actions on the plate;
  - Page Control in heroes;
  - `ContentUnavailableView` with actions.
- **Overlays.** The camera now, the 3D plate and photos later:
  - ★ CaptureOverlay: modes, shutter, last capture;
  - ★ a capture HUD of glass controls;
  - ★ a coaching banner;
  - ★ a guide frame or reticle;
  - measurement callouts: lines and capsule labels, as in Measure;
  - AR pins with leader lines;
  - a bounding box;
  - a progress ring around the subject, as in Object Capture;
  - a countdown;
  - a level;
  - focus and exposure marks;
  - a zoom dial;
  - a coverage map;
  - a heat-map legend;
  - an edge glow for "AI working".
- **Overlay controls:** the hands-on layer over the camera, media and the 3D plate.
  - ★ swipe to switch modes, as in Camera's mode strip;
  - ★ toggles in the HUD (flash, grid, units), filled when on;
  - ★ drag to adjust over media: exposure, and a zoom dial of 0.5×, 1× and 2× that becomes a wheel when you drag;
  - ★ transform handles on the plate (move, rotate, scale), with snapping;
  - ★ a scrubber over media: a timeline with thumbnails, and our layer scrubber over the G-code preview;
  - press and hold to capture, with progress;
  - drag handles: crop corners, measurement end points;
  - tap to place or select, with a selection highlight;
  - double-tap to reset the view;
  - a long press on an object opens its context menu;
  - pinch, rotate and pan, with first-run gesture hints.

  Each entry specifies the gesture, what you see, the haptic, and how a button or VoiceOver action does the same thing. Every gesture needs one. The Gallery shows each state and plays the motion, which respects Reduce Motion. This isn't too advanced: the camera and the plate are mostly this layer, so it's worth getting right in the base.
- **Glance:**
  - ★ a Live Activity: compact, minimal, expanded;
  - ★ widgets: small, medium, large and extra large (iPad and HomeView), and Lock Screen accessories;
  - a Control Center control;
  - notifications with actions.

**The overlay study,** built in the Gallery in Baseline: themes and patterns. Each treatment is shown over five backdrops: a bright photo, a dark scene, a busy texture, a camera-like feed, and the 3D plate. It's shown in Light and Dark, and with Reduce Transparency and Increase Contrast. The treatments:
- glass controls;
- material panels;
- top and bottom scrims;
- vibrant labels;
- solid capsules;
- outlined reticles.

Apple uses several of these:
- Camera: dark translucent bars with a yellow accent;
- Measure: white reticle with dark capsule labels;
- Object Capture: a white dial of dots with an instruction capsule;
- Apple Intelligence: an edge glow.

The study picks one treatment per context, for the camera, the plate and photos, before any camera screen is built.

**Other studies** became the Gallery's scenes ([the spec](phase-0/gallery.md)).


### Still to capture
None of these block Baseline: Gallery; they sharpen Baseline: themes and patterns. Put them in `Design/References/` as before.
- **Light Mode** of Settings, Health, Maps, Photos' editor and Home: every rule above is Dark-only so far.
- **Large text** (the accessibility sizes) on tab bars, chips, menus and sheets.
- **iPad and landscape:** sidebar tabs, inspectors, popovers.
- **Glance:** Live Activities, widgets, the Lock Screen, Control Center, and notifications with actions.
- **Feedback:** confirmation dialogs, swipe actions, undo toasts, errors, and pull to refresh.
- **Health on 27.3 and Fitness+.** The Health screenshots show the older tabs. For Fitness+, its capsule row and hero.
- **Capture:** Measure, Object Capture, the live scanner, and Camera's video and timer modes.
- **Motion,** as short screen recordings: sheets, menus, the tab bar minimizing, zoom transitions.
- **Accessibility settings:** Reduce Transparency, Increase Contrast, Bold Text.
- **Third-party:** Bambu Handy, Polycam, (Not Boring) Camera, Shapr3D, Nomad Sculpt.

## The phases
| Phase | What | Gate for Alex |
|---|---|---|
| **0 · Baseline** (this plan): the baseline that guides Thingforge | Four steps: Gallery (the Gallery and native), themes and patterns (themes, complexions, patterns and scenes), conventions (Apple's) and checks. Phase 1 starts when Alex calls the baseline done (UO-8) | Each step's review |
| **1 · Pilot:** the Printer tab | Rebuilt only from the kit. What it teaches goes back into the rules and the kit | Its images, and a device pass |
| **2 · Build,** area by area | The waves in the README, kit first | Each wave's before-and-after images |
| **3 · Docs** | The docs pass and the in-app help (16) | A one-page summary |
| **Ship** | `feat/ui-overhaul` → `main`: the snapshot pass (h3ckman/forge-ios#251), full CI, and everything below that needs a simulator or snapshots (UO-9) | Alex's review |

**How design works now:**
- Design happens in SwiftUI, reviewed in the Gallery, in the Simulator and on device.
- There are no separate design-round or theme phases: the theme is a switch from Baseline: themes and patterns.
- Claude Design keeps brand work, the website, the pitch, and Android and the web later. Gallery screenshots are ours to share with it.

**The areas and flows the build covers:**
- **Areas:**
  - Discover, Create, Library, the plate, Printer, Search, Settings.
- **Flows:**
  - first launch;
  - What's New;
  - printer setup and connecting a printer;
  - camera and local-network permission primers;
  - Create's steps;
  - slice and print;
  - scan to model.
- **Key journeys,** first as transitions in the scenes:
  - the print accessory opening into the live printer view;
  - a tile zooming into its page;
  - slice and print.
- **To revisit in the build:**
  - the Slice button's height in the plate inspector. The prominent button style from Baseline: themes and patterns made it taller on iPad, and Alex accepted that for now at the themes and patterns review (h3ckman/forge-ios#250).

### What Phase 0 changes in each section of the UI overhaul plan
| Section | Change |
|---|---|
| 01 Design system from code | **Replaced** by the kit and the Gallery (D-63). What's left goes to Baseline: themes and patterns: ForgeTokens' themes and theme classes |
| 02 Themes and appearance | **Moves into Baseline: themes and patterns:** the app's AccentColor and product colors from tokens, the native way, and the complexion picked in the Gallery, which becomes tokens |
| 03 Type, icons, motion | Symbols, motion and haptics are in Phase 0, on the Gallery's Foundations page. Type is iOS's text styles |
| 04 Words | Unchanged. The glossary also goes into the Gallery's sample text |
| 05 Create | Its patterns (floating glass controls, overlays, the builder steps) start in Baseline: themes and patterns; its screens are built in Phase 2 |
| 06 Library | Uses the collection browser, the horizontal menu, rich rows and nested menus |
| 07 Discover | Uses shelves, rich rows (ranked, top result), and editorial cards that zoom open |
| 08 Sharing | The share preview card; ↗ rows for links out |
| 09 Printers | **The pilot (Phase 1):** the status hero, metric chips, the title menu, the bottom accessory and the task sheet |
| 10 Data | Unchanged |
| 11 Demo | Unchanged. The Gallery's sample data is separate and simpler |
| 12 Clean-up | Adds: retire the HTML mockup tools, the mockups skill, and the stale design specs (principle 7) |
| 13 Viewport | Uses floating glass controls and the overlay study |
| 14 Platform | Builds the Glance entries: Live Activity, widgets, controls |
| 15 Screens kit | The Gallery replaces design rounds; screen snapshots stay, for layout |
| 16 Docs pass | Adds the Gallery's docs and the rules page, and retires the old design specs |

## Done when
- **Baseline: Gallery:**
  - the Gallery runs on iPhone and iPad, in the Simulator and on device, with every screen in the spec;
  - every native entry is in, with its variants and states;
  - the rules page is in forge-ios and shown in the Gallery;
  - the first snapshots are recorded;
  - the kit-first rule is in forge-ios `CLAUDE.md`;
  - the tab bar is decided.
- **Baseline: themes and patterns:**
  - a complexion is chosen and the themes are wired;
  - the twenty-two pattern families and the ten scenes are in;
  - the symbol language and the first custom symbols are in;
  - the overlay study has picked its treatments;
  - the printed reveal plays in the Gallery, for every subject.
- **Baseline: conventions:**
  - forge-ios `docs/conventions/swiftui.md` and the rules for cards and lists are in;
  - every card uses the two card styles, and `PreviewCard` and `cardSurface()` are gone;
  - Browse keeps every feature, and its list mode is a `List`;
  - `NumberEntry` is built on `Stepper`, and the kit takes the tint;
  - only Ember is left, and the HUD toggles are iOS's glass toggle;
  - the app's stores come from the environment, and its tab bar is the Gallery's (done in Conventions: app shell);
  - the review's fixes are in: P1, P2 and P3 merged (h3ckman/forge-ios#267, #270, #268), and UO-16 still to do.
- **Baseline: checks:**
  - the registry checks and the no-literals lint, old spellings included, are green;
  - the yearly pass is written down;
  - Alex calls the baseline done.
- **At Ship** (before `feat/ui-overhaul` → `main`, UO-9):
  - the snapshot pass (h3ckman/forge-ios#251);
  - the audits and interaction tests;
  - contact sheets on demand;
  - the CI change, measured.
- **Docs:**
  - D-63;
  - forge-ios `CLAUDE.md`, `docs/ui/gallery.md` and `docs/conventions/ui.md`;
  - this plan's README.
