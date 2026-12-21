# 03 · Type, icons, motion and feel

**Status:** Done, superseded in part (2026-12-21) · **Part of:** [the UI overhaul](../../ui-overhaul/README.md) · **Size:** M · **Updated:** 2026-12-21

**Outcome:** Phase 0 did the work: type is iOS's text styles, and the domain symbols, motion and haptics are in ForgeUI. Left for after the overhaul: the lock symbol on the welcome ([h3ckman/forge-ios#393](https://github.com/h3ckman/forge-ios/issues/393)).

**Goal:** Text has a clear hierarchy, numbers read like instruments, icons explain at a glance, and every action feels answered.

## Today
- **Type:**
  - There are 6 type roles: title, headline, body, callout, caption and numeric.
  - There's no display, subheadline, footnote or monospaced role, though the app uses footnote 40 times and subheadline 35 times.
  - `Font.forge` ignores the weight, and only 3 of the app's 193 `.font` calls use it.
  - There are 24 one-off `.monospacedDigit()` calls and 5 `.monospaced()` calls.
  - Item titles are `.title`, `.title2` or `.title3` bold, depending on the page, and section headers differ between Discover and Search.
- **Icons:**
  - There are 293 SF Symbol references (113 different symbols) and no custom symbols. `design/icons/` is empty, though D-29 promises our own.
  - In #228 the welcome's privacy line changed from `lock.shield` to `hand.raised.fill`. `hand.raised` also means "confirm" (preflight) and "hold steady" (camera).
  - No icons on:
    - the heater rows;
    - the printer status header (a dot and a word);
    - the slice summary figures;
    - the job card's lines;
    - Settings rows.
  - The iPad sidebar and Search use different symbols for the same kinds.
- **Feedback:** since #228, a photo flashes with a haptic. Most other actions (Use, Add, Save…) give no feedback at all.

## Type
- **Roles,** all Dynamic Type:
  - `display`: SF Pro Compressed or Expanded, bold. For the one hero line on a screen: Discover's story titles, Printer's time left.
  - `largeTitle`, `title1`–`title3`, `headline`, `body`, `callout`, `subheadline`, `footnote`, `caption1`, `caption2`.
  - `numeric`: tabular digits.
  - `numericDisplay`: tabular digits at display width. For temperatures and time left.
  - `code`: SF Mono. For G-code, logs, macros and the console.
- **Rules,** written in the type spec as a table of page types and roles:
  - one title role for each kind of page: item pages use `title1`, section headers use `title3` semibold, and so on;
  - every live value uses `numeric`;
  - units are smaller and secondary next to their number: in "212 °C", the "°C" is `footnote` and secondary.
- **Adopt the roles in all 193 calls.** A guard bans `.font(.system(size:))` on text.
- **Our signature: instrument numbers.** Printer's time left and temperatures, and the slice summary, use `numericDisplay` with a thin unit. It reads like a readout (Flighty and Apple's Photos do the same) while staying SF. Custom typefaces stay out; the HIG allows them for headlines only, and SF's widths give us enough character.

## Icons
- **The lock comes back:** `lock.shield` on the welcome's privacy line (Alex's preference). `hand.raised` keeps only its "hold" and "confirm" meanings.
- **Our domain icon set:**
  - custom SF Symbols, made from SVG templates in forge `design/icons/`;
  - VectorDrawables for Android, from the same SVGs;
  - weights and scales that match SF, with hierarchical and palette rendering in theme roles.

  The set: printer (FDM), hotend and nozzle, heated bed, chamber, filament spool, G-code file, plate, layers, supports, scan, measure, template, project, draft, print record, temperature, part fan, Klipper/Moonraker, OctoPrint, export.
- **One symbol per concept,** listed in a table in the icon spec. They're used in:
  - Library's kinds, Search and the iPad sidebar;
  - Create home;
  - Settings rows, as coloured icon tiles in the style of Apple's Settings app, from theme roles;
  - empty states;
  - printer rows;
  - the slice summary (time, filament, layers, cost).
- **Symbol effects:** a bounce when something is added, a pulse while heating, variable values for progress, and replace for state changes. All of them respect Reduce Motion.

## Motion and feedback: every action answers
- **Named haptics** (tokens): select, success, warning, error, shutter.
- **`Notice`** confirms an action and offers undo, for example "Added 3 sizes: width 117 mm, depth 80 mm (rough)".
- **Transitions:**
  - a zoom (`navigationTransition(.zoom)`) from a Library or Discover tile into its model page;
  - in Create, chips that fly into the draft tray.
- **Progress that moves:** slicing, downloading and building a scan each show the name of the current step, and are determinate wherever we know how far along they are.
- **The rule for every sub-plan:** each lists its actions and what each one shows and feels.

## Done when
- [ ] The type roles are used everywhere, the type spec has its table of page types, and every live value has tabular digits.
- [ ] The domain icons are drawn, exported and in use, the symbol table exists, and the lock is back.
- [ ] Every action in the Create, Library, Discover and Printer checklists gives visible and haptic feedback.
