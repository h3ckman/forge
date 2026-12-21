# 01 · Design system from code

**Status:** Done, superseded (2026-12-21) · **Part of:** [the UI overhaul](../../ui-overhaul/README.md) · **Size:** L · **Updated:** 2026-12-21

**Outcome:** superseded by Phase 0 ([00](../../ui-overhaul/00-phase-0.md), "What Phase 0 changes"): no theme engine, iOS's own controls and text styles, the Gallery app in place of an in-app gallery, and ForgeUI's kit in place of the component table; the no-literals lint landed. The generated design-system site was never built and isn't planned.

**Goal:** One source of truth in code (tokens, components, specs) that every screen uses and every platform generates from. Anyone can browse it: Alex, a design model, or a Figma file.

## Today
- **Tokens:**
  - DTCG 2025.10 JSON in forge `design/tokens/`. Dark and both Increase Contrast values live in `$extensions.forge.modes`.
  - `forge-tokens` writes static `AdaptiveColor`s into `Tokens.generated.swift`.
  - There are **no themes**: the generator rejects other modes, and `AdaptiveColor` has four fixed slots (`TokenTypes.swift:36-58`, `SwiftGenerator.swift:110-111`).
- **How little the app uses them:**
  - The App target uses `Tokens.Color` 46 times but the accent 0 times.
  - `.foregroundStyle(.secondary)` appears 114 times, against 3 uses of the token.
  - 3 of 193 `.font` calls use `Font.forge`.
  - There are 29 ad-hoc `.red`, `.orange` and `.green` colours and 11 hard-coded colours.
  - The canvas token is unused; the code has `Color(white: 0.12)` instead.
- **Components:** ForgeUI has ActionButton, NumberEntry, HoldToConfirm, the tip style and PrinterStateBadge (which is never used). The app keeps its own copies of everything else:
  - 6 number fields;
  - 5 kinds of row;
  - about 15 hand-rolled card backgrounds with radii of 8, 10, 16 and 22;
  - its own empty and loading states;
  - sheet sizes set at each call site.
- **Specs:** 9 prose files in `design/components/`. Two describe things that weren't built (the walkthrough, the guides overlay), and one is used somewhere other than where it says (number entry).
- **Nowhere to browse:** there's no gallery and no design-system site. The Figma account is Starter with a View seat, so it can only read, with about 20 MCP calls a month.

## Plan
### 1. Tokens that can hold themes
Move `design/tokens/` onto the DTCG **Resolver module**, which has been stable since 2025-10:
```
design/tokens/
  primitives/   palettes (ember, bronze, steel, neutrals, status hues), type scale, spacing, radii, durations
  appearance/   light · dark · light-IC · dark-IC values for neutrals and status
  themes/       ember.tokens.json · system.tokens.json (· steel · graphite · filament later)
  resolver.json modifiers: appearance × theme; order: primitives → appearance → theme
```
- **Themes only point roles at primitives,** for example `color.accent → {ember.500}`. Adding a theme means adding one small file.
- **System** marks its roles with `$extensions.forge.platform` (for example `systemBlue`), so the generators emit the platform's own colour. The HIG says not to hard-code system colours. On Android the same marker means Material You's "Dynamic" colour.
- **Semantic roles,** which are all a view may use:
  - **Accent:** `accent`, `accentFill`, `onAccent`, `accentText`.
  - **Backgrounds and text:**
    - `background`, `backgroundElevated`, `surface`, `surfaceSecondary`, `separator`;
    - `text.primary`, `text.secondary`, `text.tertiary`.
  - **States:**
    - `status.success`, `status.warning`, `status.critical`, `status.info`;
    - `printer.idle`, `printer.heating`, `printer.printing`, `printer.paused`, `printer.done`, `printer.error`, `printer.offline`;
    - `temperature.1`–`temperature.4` (cold to hot).
  - **3D:** `canvas.top`, `canvas.bottom`, `canvas.floor`, `plate.*`, `model.default`, `model.selected`, `gcode.*`.
  - **Other:** `chart.*`, `focus`.
- **Beyond colour:**
  - type roles (see [03](03-type-icons-motion.md));
  - spacing;
  - radii: `card`, `control`, `sheet`, or concentric shapes;
  - motion: `quick`, `standard`, spring presets;
  - haptics: `select`, `success`, `warning`, `error`, `shutter`;
  - icon roles: one symbol per domain concept.
- **The generator:** `forge-tokens` reads the resolver and emits a `Tokens.Theme` value for each theme. Kotlin and CSS come later (D-29). Fix `design/tokens/README.md`, which still says the format has no modes.

### 2. ForgeUI: one theme environment, one component set
- **Theme plumbing:**
  - `ThemeStore` keeps the choice in App Group defaults, so widgets, the Live Activity and the extensions can read it.
  - `@Environment(\.forgeTheme)` gives views the current theme.
  - One root modifier, `.forgeTheme()`, sets:
    - `.tint`;
    - the colour scheme, if [02](02-themes-and-appearance.md) keeps the Appearance setting;
    - the UIKit window tint (alerts, share sheets);
    - a generated **AccentColor** asset, for UI the system draws.
- **One component per job.** Each gets a spec, a gallery page and snapshot tests across the theme matrix:

| Component | Replaces |
|---|---|
| `ActionButton`: role, size, colour role, `onAccent` labels | today's version, now with colour |
| `Card`: one surface, one radius | about 15 hand-rolled backgrounds; `Card` in `PrinterView.swift:530` |
| `SectionHeader` | the mix of `.title2.bold()` and `.title3.bold()` |
| `EmptyState`: empty, loading, failed | 30 `ContentUnavailableView`s; `PrinterListPage`'s own version |
| `NumberField`: units, steppers, source badge, uncertainty | NumberEntry, NumberRow, numberField, the temperature field, TypedDimensionRow, DimensionRow |
| `InfoRow`, `TwoLineRow`, `FormField` | FormFieldRow, PrinterRow, FoundRow, PrinterFileRow, two job rows |
| `Thumbnail`: render, photo, toolpath, placeholder, badge | one version per screen |
| `StatusBadge`: printer state, print outcome | the unused PrinterStateBadge; a coloured dot plus a word |
| `TemperatureRow`: the heat scale | the hotend, bed and chamber rows |
| `ProgressLine`, `ProgressRing`: ember glow | untinted bars and rings |
| `Notice`: a toast with undo | silence, or alerts |
| `Chip`, `Tag` | prompt chips, badges |
| `SheetDetents` presets | sizes set at each call site |
| Camera pieces: `CameraButton`, `HintPill`, `ShutterButton`, the capture bar | `CameraPieces.swift` plus Object Capture's own panels |
| `ModelTile`, `PrintCard` | the Library and Discover tiles; the new print card ([08](08-sharing.md)) |

### 3. A design system you can browse
- **Gallery in the app:** Settings › Developer › Design System (debug and TestFlight builds).
  - Every token, with swatches and contrast ratios.
  - Every component in every state.
  - Switches for Theme, Appearance and Dynamic Type.
- **A generated site:**
  - A script builds a static site from the token JSON, the gallery's snapshots (each theme, light and dark), the [glossary](../../ui-overhaul/04-words.md) and the component specs.
  - This is the "design system from code" that a person or a design model can read. It's rebuilt in CI when tokens or components change.
  - It lives in forge `design/site/`, and it can be published privately as an artifact for sharing.
- **The spec template** (`docs/templates/component.md`):
  - Purpose, Anatomy, Variants, States.
  - Roles used, per theme.
  - Feedback (what you see and feel).
  - Accessibility (VoiceOver, Dynamic Type, contrast).
  - Platform notes (iOS, Android, web).
  - Gallery and snapshot names.

  Rewrite the 9 specs in this form, and delete the specs for things we won't build.

### 4. Guards
- **A CI check** (a script or SwiftLint custom rules) fails on:
  - raw colours (`Color(red:…)`, `.red`/`.orange`/`.green`/`.blue`/`.purple`/`.yellow`), except in an allow-list for the camera and the 3D views;
  - `.font(.system(size:))` on text;
  - raw corner radii;
  - `Color.accentColor`;
  - the words banned in [04](../../ui-overhaul/04-words.md).
- **A snapshot matrix:** for the key screens, each theme × light and dark × compact and expanded, plus the largest accessibility text size.

### 5. Figma, Penpot or neither
| Option | Cost | What we get |
|---|---|---|
| **A. Code only** (recommended now) | free | the gallery, the generated site, and the HTML mockups in forge-ios `docs/mockups/` for design models |
| B. Figma Professional (a Full seat) | paid: ask Alex | `figma-generate-library` builds a Figma library from our tokens (variables, with each theme and appearance as a mode) and our specs. HTML mockups go in through `html_to_figma`; Code Connect to SwiftUI comes later. Figma's "Claude Code to Figma" capture works only in a browser, so it can't capture the app |
| C. Penpot | free, open source | reads DTCG tokens directly; a canvas for iterating; less polished |

Decide again after S1, once there's a real system to mirror. The Figma plugin is already installed, with its skills (figma-use, generate-library, swiftui, code-connect).

## Done when
- [ ] The tokens use the resolver, with the Ember and System themes. The generator emits themes, and the README is fixed.
- [ ] `.forgeTheme()` sits at the root, system-drawn UI matches, and the extensions read the theme.
- [ ] Every component in the table is in ForgeUI, with a spec, a gallery page and matrix snapshots, and its old copies are deleted.
- [ ] The gallery screen and the site exist, and forge `design/README.md` links to the site.
- [ ] The guard check runs in CI and passes on the whole app.
