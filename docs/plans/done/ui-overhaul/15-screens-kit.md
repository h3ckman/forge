# 15 · Screens kit and design hand-off

**Status:** Done, superseded in part (2026-12-21) · **Part of:** [the UI overhaul](../../ui-overhaul/README.md) · **Size:** S · **Updated:** 2026-12-21

**Outcome:** The review pictures came from snapshot suites and a report per area (Phases 1 and 2), and the Gallery replaced design rounds. Left for after the overhaul: the one-command screens kit and the design-brief template ([h3ckman/forge-ios#393](https://github.com/h3ckman/forge-ios/issues/393)).

**Goal:** At any time, one command produces a zip of every screen, in every variant, with an index. Alex, a design model or another session can review it, and every Wave 2 session shows a before-and-after.

## Today
- **The first kit** was built by hand in this session (2026-12-14): `thingforge-screens.zip`, 18 MB. It has the 158 snapshot references from `main` as JPEGs, plus Alex's device screenshots, with `INDEX.md`.
- **Coverage gaps:**
  - Only 4 screens are in dark mode.
  - Missing entirely:
    - Settings;
    - a printer that's printing (live);
    - the model pages;
    - the 3D model view;
    - the G-code preview;
    - the profile pickers;
    - catalogue sign-in;
    - the share sheet;
    - the camera with real overlays (device only);
    - the part preview after making.
  - Thumbnails are placeholders.

## The plan
1. **`tools/screens/kit.sh`** in forge-ios:
   - runs the snapshot tests, plus a **screen-tour UI test** in demo mode ([11](11-demo.md));
   - exports JPEGs;
   - writes `INDEX.md`, grouped by area, with the size-class and variant naming explained;
   - zips the result into `build/screens/thingforge-screens-<date>-<sha>.zip` (gitignored);
   - with `--compare <old.zip>`, makes a before/after sheet for each changed screen.
2. **Coverage:**
   - the theme matrix (Ember and System × light and dark) at compact and expanded for every top-level screen and the key flows;
   - accessibility text size at compact;
   - every missing screen listed above, added to the snapshot tests or the tour.
3. **Device shots:** a `device/` folder. Alex drops screenshots in, and the kit includes them with dates.
4. **A design brief template** (`docs/templates/design-brief.md`) for asking a design model, or Figma or Penpot later, for help:
   - the product in three lines;
   - the bar (README's principles);
   - the tokens summary and the glossary (04);
   - the screen and its job;
   - constraints (native SwiftUI, Liquid Glass, the size classes in D-25);
   - what to return: HTML mockups at 393×852 and 1180×820, light and dark, in forge-ios `docs/mockups/`. These are what the existing mockups skill keeps.
5. **The design-system site** ([01](01-design-system.md)) links the latest kit.

## Done when
- [ ] `kit.sh` makes the zip and the comparison sheet in one command.
- [ ] The matrix and all the missing screens are covered.
- [ ] The design brief template exists, and every Wave 2 PR attaches a before/after sheet.
