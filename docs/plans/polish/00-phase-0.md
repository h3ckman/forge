# 00 · Phase 0: the iOS 27 foundation

**Status:** In progress: 0.0 done, 0a started 2026-12-14 ([h3ckman/forge#133](https://github.com/h3ckman/forge/issues/133)); 0b next ([#134](https://github.com/h3ckman/forge/issues/134)) · **Updated:** 2026-12-14 · **Part of:** [the polish pass](README.md); it runs before Wave 0, and everything after builds on it

**Goal:**
- **0a:** one faithful copy of Apple's iOS 27 kit, frozen once it's settled.
- **0b:** a large, growing set of our own patterns, built only from 0a's parts.
- **Symbols:** a symbol language, including our own custom symbols.

Everything lives in our repos. Claude Design designs with a published copy, and Claude Code enforces the rules.

## How Phase 0 runs
| Step | Who | What | Ends with |
|---|---|---|---|
| **0.0 References** (time-boxed: an hour or so, never blocking) | The orchestrator, with helper agents | New screenshots get the same survey every time: helpers describe each one, the files are sorted into per-app folders, `INDEX.md` is rebuilt, and the catalog gets an addendum. It runs beside 0a. The first run was on 2026-12-14: 147 screenshots, catalog §9 | The addendum, for 0b |
| **0a · Native** | Session **S0a** | Apple's iOS 27 base in forge: the kit script, tokens, the Native components with guides, Apple's symbol starter set, the checks, the published base | **Checkpoint 0a:** Alex reviews the published base and the check report |
| **0b · Patterns** | Session **S0b**, which starts after checkpoint 0a on the same branch | The patterns, the Motion and Overlays groups, our custom symbols and the symbol language, the studies, the overlay complexions board | **Checkpoint 0b:** Alex reviews the patterns, the studies, the board, and the custom symbols in the SF Symbols app |

- **Pull requests:** Phase 0 is one forge PR, opened as a draft by S0a on `feat/design-foundation`.
  - S0b continues on the same branch.
  - The PR is marked ready and merged after checkpoint 0b.
  - Its release note is `Under the hood:`.
- **Later phases:** Phase 1 is one forge-ios PR (the design rounds, copied in, and the `CLAUDE.md` lines), and Phase 2 is one forge PR. Only Phase 3 (Build) has several, per the waves in the README.
- **Sessions use helpers, not more PRs.** A session may split its work across subagents, or sub-sessions at High effort, for disjoint files in its own worktree, all on its branch. Examples: component families in 0a, pattern groups in 0b.
- **Every session knows the others.**
  - Each brief lists the sessions running, their folders, and the checkpoint they're heading for.
  - A session touches only its own folders, and asks the orchestrator before changing anything shared.
  - Alex's own sessions work in the main checkouts. Phase sessions never touch the main checkouts; they use their own worktrees.
- **At a checkpoint,** the session publishes, writes a short report on its issue (links, the checks, what's not done), and messages the orchestrator. Then it stops for Alex.
- **Tracking:**
  - an umbrella issue in forge, under forge#50;
  - one issue each for 0a and 0b, with every commit referencing its issue;
  - Phase 1 and 2 issues are opened when those phases start.

## Principles
1. **The repos are the source of truth.** Anything that's ours lives in git:
   - components, patterns, guides, tokens, symbols;
   - the scripts that build and check them;
   - every design round.

   Claude's design systems and canvases are published copies and working surfaces, never the record. The only things kept out of git are Apple's own files and artwork, because Apple's licence doesn't allow sharing them.
2. **Apple's kit is the reference for Native:** `Apple iOS 27 UI Kit.sketch` (version 27.1.3) and its asset export. Claude Design's v0 is retired; its [review](../../reports/2026-12-14-ios-base-v0-review.md) stays as a list of traps.
3. **This is a new baseline.**
   - Treat existing material as evidence, not rules. That includes:
     - designs, specs and UI notes;
     - mockups;
     - ForgeUI;
     - today's screens;
     - earlier plan sections.
   - Where any of it conflicts with the baseline, the baseline wins, and the old material is rewritten or retired.
4. **Native assets never change once settled.** Patterns and symbols can be added at any time, even at the base level, but they only ever add.
5. **Native first.** Where iOS 27 has the thing, we use it and write down how. A pattern is a recipe of native parts, never a redrawing of one.
6. **Design and code in tandem.** Claude Design makes the mockups. Claude Code keeps the systems in the repos, checks every design against them, and builds the app in SwiftUI.

## Where everything lives
Apple ships no code for its kit. For Claude Design to mock up iOS screens, we write web versions of Apple's components: React and CSS, with SwiftUI names. None of it ships in the app, which uses Apple's real SwiftUI components.

| Part | In git? | Where |
|---|---|---|
| Native: our web copies of Apple's iOS 27 components, with guides and previews | Yes | forge `design/systems/ios/native/` |
| Patterns, with guides and previews | Yes | forge `design/systems/ios/patterns/`; each pattern's platform-neutral spec in `design/components/` |
| Tokens: Apple's values (facts), semantic roles, the Theme Contract, brand | Yes | forge `design/tokens/` |
| Symbol starter list (names only), the symbol language guide | Yes | forge `design/systems/ios/symbols/` |
| Our custom symbols: SF Symbols templates plus SVG masters | Yes | forge `design/icons/` |
| Kit, build, publish and check scripts; the lock (kit version, Native hashes) | Yes | forge `tools/design/`, `design/systems/README.md` |
| Every design round: canvas sources, contact sheets, the review | Yes | forge-ios `docs/mockups/<effort>/round-<n>/`, `docs/reports/` |
| Apple's kit and SF Symbols app (inputs) | No | Your Mac and iCloud design folder |
| Apple-derived artwork: kit renders, SF Symbols shapes | No | Made on your Mac at publish time, and only uploaded into the private design system |
| The published design system, "Thingforge · iOS 27 · Base" | No | Claude, owner-only. Built from forge and read-only on its page |

- **How it builds.** `tools/design/build_system.py` takes the forge folder, the kit and the SF Symbols app on this Mac, and makes the design system's files under `build/`, which git ignores. Claude Code publishes them through the artifacts connector.
- **How it's locked.** The index is marked `"editing": "code"`. Claude shows that page as read-only, with "change it in its code", so nobody edits it there by mistake.
- **No new repo and no `/design-sync`.**
- **One check before the first commit.**
  - The web copies are our own code, using Apple's published values, like the open-source iOS-style UI kits.
  - Apple's design-resources licence isn't inside the kit, and isn't on the resources page. Before committing, we read it from the kit's download or library listing.
  - If it forbids sharing derived work, `native/` moves to a new private repo, and nothing else changes.

## How Claude Design and Claude Code work in tandem
1. **Claude Code publishes the base** from forge. Later it publishes the theme the same way.
2. **Claude Design designs** in a "Thingforge" project in Claude.
   - The project's short instructions name the system and the rules.
   - The system stays off your other designs.
3. **Claude Code checks each canvas** through the connector:
   - every element is a mounted Native or Pattern component;
   - only token colours, sizes and fonts;
   - glass only on the control layer;
   - both Light and Dark;
   - text passes contrast;
   - every component has a native mapping.

   Anything new becomes a pattern proposal, added in forge and republished, or a contract proposal.
4. **At the end of each round,** Claude Code copies the canvas sources into forge-ios with contact sheets and a review.
   - The canvas source is our markup; the system's files aren't copied, since they're rebuilt from forge.
   - This replaces unpacking Claude Design's export files (forge-ios#129).
5. **Claude Code builds the passing design in SwiftUI** from the guides' native mappings and ForgeTokens.

## Symbols: Apple's, and ours
- **Apple's starter set:** about 1,000 symbols, exported by script as exact shapes from the SF Symbols app on this Mac.
  - The set:
    - the 113 the app uses today;
    - Apple's everyday set;
    - a making-and-printing set;
    - the reference apps' symbols.
  - Only the names are committed. The shapes are rebuilt at publish time, in their own private script that canvases copy with the system.
  - Not all ~9,000, which would be far over the size every canvas copies. Any symbol is a one-line add later.
- **Two icon styles, mixed the way Apple's apps mix them:**
  - **Full-colour** marks things with an identity:
    - coloured icon tiles in settings-style rows;
    - category and source icons;
    - app and brand icons;
    - multicolour symbols where colour is meaning.

    Ours: printer models and connectors, filament materials, catalogue sources, settings sections.
  - **Flat symbols in one colour,** tinted by the accent or a label colour, are for generic actions and objects: share, add, more, sort, edit, close.
  - A screen can use both. Colour goes on what something is, flat goes on what you do with it.
  - The base's `IconTile` and `Icon` cover both styles. The guide gives the rule, with examples from the survey.
- **Variants and rendering, in the guide and in mockups:**
  - **Variants:** fill, slash, and circle, square or rectangle enclosures;
  - **Rendering modes:** monochrome, hierarchical, palette, multicolour, gradient;
  - **Variable colour** (a value from 0 to 1);
  - **Symbol effects:** bounce, pulse, breathe, wiggle, rotate, replace, appear and disappear, and Draw on and off. Effects are animated in previews, and still with Reduce Motion.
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
- None of it is in the Sketch kit. It comes from the SDK (checked in iOS 27.2) and the HIG.

**What iOS 27 gives us** (0a: each component's guide gets a "How it appears and leaves" section, and its preview shows the start and end states):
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

**What we add** (0b, a Motion group). Each pattern gives its native recipe, its spring or duration token, its haptic and its Reduce Motion version.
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
- No custom motion tied to scrolling beyond the system's own.

**In mockups:**
- Previews animate menus, sheets, chips and symbol effects with CSS stand-ins.
- Claude Design prototypes (flows that play) show the key journeys.
- Every guide has a Motion section.

**Where it lands:**
- 0a: native motion, written down;
- 0b: the Motion group;
- Phase 1: prototypes of the key journeys;
- Phase 3: built natively, with a motion check (Reduce Motion on and off) in every review.

## 0a · Native: the official base
1. **The kit pack.**
   - `tools/design/apple_kit.py` reads the `.sketch` file. It writes:
     - every component's size, radius and padding, with Light and Dark colours;
     - the tokens;
     - the Dynamic Type tables;
     - an inventory;
     - @2x renders of every component and example.
   - The values (facts) go into forge's tokens. The renders stay private.
   - The iOS 28 kit runs through the same script, and the diff shows what changed.
2. **Inventory:** every family in the kit becomes a component, with variants as props. That covers:
   - **Controls:** buttons, toggles, sliders, steppers, segmented controls, page controls, progress, text fields, date and time pickers, colour pickers;
   - **Bars:** navigation bars and toolbars, tab bars, sidebars;
   - **Content:** lists, empty states;
   - **Presentations:** sheets, alerts, action sheets, menus, popovers, the share sheet;
   - **Materials and Liquid Glass**;
   - **System surfaces:** keyboards, status bars, widgets, notifications, Face ID;
   - **Frames:** product bezels and layout guides, including iPhone Duo.
3. **Build:**
   - plain scripts, with no npm or build step;
   - SwiftUI names;
   - every value from tokens, in Light and Dark;
   - each preview shows Apple's render beside ours;
   - glass is a labelled CSS approximation.
4. **iOS 27, properly:**
   - the prominent tab;
   - toolbars that minimize, and toolbar overflow;
   - capsule-bordered text fields;
   - `.pickerStyle(.tabs)`, rendered in the Simulator to see exactly what it draws;
   - sheet placement and the confirmation before dismissing;
   - the glass slider, as a review setting.
5. **Native overlays Apple ships, which we use as they are:**
   - `ObjectCaptureView` and its point-cloud view;
   - `ARCoachingOverlayView`;
   - VisionKit's live scanner;
   - the document camera;
   - the player controls;
   - Camera Control.

   They go in as Native components, so camera designs start from Apple's own pieces.
6. **Checks:**
   - kit values;
   - every SwiftUI snippet type-checks against the iOS 27.2 SDK;
   - the token file passes the Design System format;
   - each component is reviewed beside Apple's render.
7. **Publish and freeze:** record the lock in forge.

## 0b · Patterns: a big, common base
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

**How each pattern is built:**
- It's built from the screenshots it cites and the Sketch kit's sizes.
- It gets a guide, a SwiftUI recipe that type-checks, theme hooks, a Motion section, and Light and Dark previews.
- Patterns are built in batches by group, the ones needed soon first.
- Reference screenshots stay private.

**What it settles about the app's shape.** Phase 1's designs start here:
- The five tabs stay in a floating capsule, with Search split off into its own circle.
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

**Conventions every design follows** (catalog §7). They go into the base's README as rules, and Claude Code's canvas check enforces them.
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

**Theming and adaptation, as Apple does it** (catalog §4–5). These are Phase 2's starting rules, and they're written into the base now.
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

  Each guide specifies the gesture, what you see, the haptic, and how a button or VoiceOver action does the same thing. Every gesture needs one. Previews show each state; motion is optional and respects Reduce Motion. This isn't too advanced: the camera and the plate are mostly this layer, so it's worth getting right in the base.
- **Glance:**
  - ★ a Live Activity: compact, minimal, expanded;
  - ★ widgets: small and medium, and Lock Screen accessories;
  - a Control Center control;
  - notifications with actions.

**Overlay complexions, a study board.** Each treatment is shown over five backgrounds: a bright photo, a dark scene, a busy texture, a camera-like feed, and the 3D plate. It's shown in Light and Dark, and with Reduce Transparency and Increase Contrast. The treatments:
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

The board picks one treatment per context, for the camera, the plate and photos, before any camera screen is designed.

**Other studies:**
- a media home;
- a status dashboard;
- a builder's review step;
- a capture screen.


### Still to capture
None of these block 0a; they sharpen 0b. Put them in `Design/References/` as before.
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
| Phase | Who | What | Gate for Alex |
|---|---|---|---|
| **0 · Foundation** (this plan) | Claude Code, in forge | 0a Native; 0b Patterns, Motion, Overlays; symbols; the scripts and checks; the published base | The base, the catalog and the studies |
| **1 · Design rounds** | Claude Design, with Claude Code checking each canvas | Un-themed v0 screens for every area; the flows; prototypes of the key journeys; the three complexions (prompts 01b and 02 Part A) | Layouts and a complexion picked |
| **2 · Theme** | Claude Code builds "Thingforge · iOS" from forge's tokens and the picked complexion. Claude Design applies it | Tint and on-accent; secondary text; surfaces; product tokens (printer states, heat scale); custom symbols at every weight | The themed screens: Light and Dark, the accessibility board |
| **3 · Build** | The polish sessions, rebased (README, "How the work runs") | SwiftUI from the approved designs and the guides' native mappings | Before and after kits; a device pass |
| **4 · Docs** | The docs pass (16) | Every repo's docs and the in-app help, on the new baseline | A one-page summary |

**Phase 1's areas and flows:**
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
- **Key journeys as prototypes:**
  - the print accessory opening into the live printer view;
  - a tile zooming into its page;
  - slice and print.

### What Phase 0 changes in each section of the polish plan
| Section | Change |
|---|---|
| 01 Design system from code | **Mostly replaced:** the system lives in forge `design/systems/`. What's left moves to Phase 3 S1: ForgeUI's SwiftUI versions of the patterns, ForgeTokens with contract classes and themes, the in-app gallery, the CI guard. The generated site is dropped; the published design system is the one to browse |
| 02 Themes and appearance | Becomes Phase 2. The System theme is the base; Ember is "Thingforge · iOS" |
| 03 Type, icons, motion | Symbols and motion move into Phase 0. Type is the base's text styles. Haptics and feedback are built in Phase 3 with the Motion patterns |
| 04 Words | Unchanged. The glossary also goes into Phase 1's briefs |
| 05 Create | Designed in Phase 1 (capture overlays, the builder steps, Measure), built in Phase 3 |
| 06 Library | Uses the expanding browser card, filter chips, search at the bottom, select mode, and context menus with previews |
| 07 Discover | Uses the hero carousel, the chip row, shelves, and editorial cards that zoom open |
| 08 Sharing | The share preview card; ↗ rows for links out |
| 09 Printers | Uses the device-picker capsule rows, the metric chip row, the stat card, the setup-flow template, and the accessory opening into the live view |
| 10 Data | Unchanged |
| 11 Demo | Unchanged. Its data feeds Phase 1's studies |
| 12 Clean-up | Adds: retire the export-unpacking mockup tools and the stale design specs (principle 3) |
| 13 Viewport | Uses the full-screen canvas with floating glass controls (as on Weather's map), the tool strip and ruler (as in Photos), transform handles, and the overlay complexions |
| 14 Platform | Builds the Glance patterns: Live Activity, widgets, controls |
| 15 Screens kit | Design rounds live in Claude Design and are copied into forge-ios. The snapshot kit stays, for code |
| 16 Docs pass | Adds Phase 0's docs (D-63, `design/systems/`) and retires the old design specs |

## Done when
- **0a:**
  - the kit pack exists;
  - every kit family and the native overlays are components in forge, each with Apple's render beside it;
  - the checks pass;
  - it's published, with the lock in forge.
- **Symbols:**
  - the starter list and the language guide are in;
  - the custom starter set imports cleanly into the SF Symbols app.
- **0b:**
  - the catalog is written (done: [phase-0/pattern-catalog.md](phase-0/pattern-catalog.md));
  - the ★ patterns are in;
  - the overlay complexions board and the four studies render.
- **Docs:**
  - D-63 (repos are the source; design systems published from forge; Native frozen; Apple's artwork never committed; the new baseline wins);
  - `design/README.md` and `design/systems/README.md`;
  - forge-ios `CLAUDE.md` (reading the base; the tandem check; design rounds in the repo);
  - the mockups plan (canvases copied in, replacing export unpacking);
  - this plan's README (bar 7, decision 5, Wave 0).
