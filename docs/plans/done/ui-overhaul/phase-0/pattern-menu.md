# Phase 0 · The pattern menu: what the survey found

**Status:** In use, a part of [the Phase 0 plan](../00-phase-0.md) · **Updated:** 2026-12-17 · **Part of:** [the UI overhaul](../README.md)

**Outcome:** closed with the UI overhaul on 2026-12-24 ([its outcome](https://github.com/h3ckman/forge/issues/212#issuecomment-8021870552)). What this section planned and the overhaul didn't build is tracked in [h3ckman/forge-ios#393](https://github.com/h3ckman/forge-ios/issues/393).

**The survey is done.** It drew on:
- 532 of your iPhone screenshots across 39 Apple apps, sorted in `Design/References/` with an `INDEX.md`;
- the Health and Fitness notes.

It became the catalog, [pattern-catalog.md](pattern-catalog.md). That holds:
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
- Kit first ([the main plan](../00-phase-0.md), "Kit first"): in ForgeUI, with a Gallery entry, from the screenshots it cites.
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

**Other studies** became the Gallery's scenes ([the spec](gallery.md)).


## Still to capture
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
