# 02 · Themes, colour and appearance

**Status:** Done, superseded in part (2026-12-21) · **Part of:** [the UI overhaul](../../ui-overhaul/README.md) · **Size:** M · **Updated:** 2026-12-21

**Outcome:** Phase 0 and Phase 1 did the work: the AccentColor, the Appearance setting, light and dark; System is a Gallery preview, not an app theme (Phase 0's "go native"). Left for after the overhaul: alternate app icons ([h3ckman/forge-ios#393](https://github.com/h3ckman/forge-ios/issues/393)).

**Goal:** In Ember, Thingforge looks like itself. In System, it looks exactly like iOS. Light and dark both look designed, and people choose.

## Today
- **Everything is iOS blue:** there's no root tint and no AccentColor. That covers:
  - ActionButton's untinted `.borderedProminent` (20 call sites);
  - 7 `.glassProminent` buttons;
  - the selected tab and links;
  - Printer's progress bar (`PrinterView.swift:137`) and the print bar's ring (`PrintAccessory.swift:74`).
- **Where Ember is left:** the tip symbols, Discover's ± size steppers and the app icon. #228 made the welcome blue on purpose.
- **A contrast trap:** a white label on dark-mode Ember `#FF6A2E` is 2.86:1, which fails. On light-mode `#E0531B` it's 3.87:1.
- **Warnings are orange** (12 uses of `.orange`, plus the warning token), so Ember would read as a warning.
- **The printing state token is blue** (the Printer dot and the Live Activity), against `color-roles.md`.
- **Light and dark:** Create, Scan review and the G-code viewer are forced dark; everything else follows the system. There's no appearance setting.
- **`color-roles.md` is stale:** its values are the old proposals, and it names a token that doesn't exist.

## The Ember look
Ember is the colour of hot metal. It marks **what's live, what's next and what's yours**.
- **Decision points:**
  - the selected tab;
  - the one primary action on a screen (`accentFill` with an `onAccent` label);
  - toggles, links, selection and badges.
- **Live printer state:** heating and printing in ember, cooling in bronze, done in steel. There's always a symbol as well, never colour alone.
- **Heat language:** the hotend, bed and chamber rows and the Live Activity show temperature on a steel → bronze → ember scale (`temperature.1–4`). The progress line glows while a print runs.
- **Brand colour goes in the content layer, not the chrome**, as the HIG and the WWDC26 branding session advise:
  - a soft ember glow behind Discover's hero pictures;
  - a warm floor light under the plate on the 3D canvas;
  - the welcome's anvil;
  - `backgroundExtensionEffect()` under the iPad sidebar for hero pictures.

  Bars, tab bars and glass stay untinted, because toolbar glass ignores tint anyway.
- **Neutrals stay system** in every theme: background, grouped and elevated. They adapt to Liquid Glass, to Increase Contrast and to iOS 27's clear-to-tinted glass slider.
  - A gallery experiment: a faintly warm set of dark neutrals. Adopt it only if it still reads native.
- **Status colours:** success green, warning **yellow** (not orange), critical red, info steel. Always through tokens.

## Themes (Settings › Appearance › Theme)
| Theme | Accent | Neutrals | When |
|---|---|---|---|
| **Ember** (default) | ember | system | this pass |
| **System** | iOS blue (the platform colour) | system | this pass. Name it "System", not "Apple" (trademark) |
| Steel | cool steel blue | system | after the pass |
| Graphite | the label colour (monochrome) | system | after |
| **Filament** | the colour of the filament loaded in your active printer (from the printer or its profile). Contrast-guarded; falls back to Ember | system | after. Only Thingforge could do this |

- **The picker:** preview tiles in light and dark (a mini Discover card, a primary button, the tab bar), the way Discord and Telegram show themes. A choice applies at once.
- **Every theme defines four variants:** light, dark and both Increase Contrast versions. Each is tested at both ends of iOS 27's glass slider.
- **Everything follows the theme:** widgets, the Live Activity, Quick Look and the share extension, through the App Group.
- **Android later:** Ember, plus **Dynamic** (Material You) in place of System, with the same roles. Printer-state and G-code colours never follow the wallpaper.

## Light and dark
- **Follow iOS by default.** I recommend also offering **Appearance: System · Light · Dark** in Settings › Appearance, for workshops with odd lighting. Things and Overcast do this. Apple's HIG prefers no app-level switch, so it's decision 2.
- **Always dark, because it's content:**
  - the camera;
  - scan review;
  - the 3D canvas;
  - the G-code viewer.

  They share one backdrop, the `canvas.*` tokens, instead of `Color(white: 0.12)`.
- **No separate "black" option on iOS:** the system's dark base is already black, and raised surfaces stay grey, as the HIG asks.

## App icon
- **Its own row**, Settings › Appearance › App Icon. It never switches with the theme, because iOS shows an alert on every icon change.
- **The choices:** the default anvil plus 2 or 3 alternates (for example Steel, Blueprint, Night Forge).
  - Each is built in Icon Composer with dark, clear and tinted variants.
  - Wired up through `CFBundleAlternateIcons` and `setAlternateIconName`.
  - This needs design work.

## Steps
1. **Theme tokens and `.forgeTheme()`** ([01](01-design-system.md)), the AccentColor asset and the root tint.
   - Prominent buttons get `onAccent` labels.
   - Choose the dark-mode fill in the gallery: `#FF6A2E` with a dark label, or a deeper ember with a white label. Whichever wins must reach at least 4.5:1.
2. **Point the stragglers at the tint:** the 4 static accent uses and the 3 `Color.accentColor` uses move to `.tint`. Tint the progress bar and the ring.
3. **Status tokens:**
   - warnings move to yellow, and printing to ember;
   - the heat scale goes on the heater rows;
   - the 29 ad-hoc colours go.
4. **Surfaces:** one approach everywhere (system grouped backgrounds plus `Card`). The canvas tokens go in the plate, the G-code viewer and Quick Look.
5. **Settings › Appearance:** Theme, Appearance and App Icon, with previews.
6. **The welcome goes back to Ember accents,** as the walkthrough spec intended. The lock comes back too ([03](03-type-icons-motion.md)).
7. **Docs:** refresh `color-roles.md` and D-29's notes on colour. Record the matrix snapshots.

## Done when
- [ ] Ember and System switch live across the app, alerts, widgets, the Live Activity, Quick Look and the share extension.
- [ ] Every text and fill pair reaches at least 4.5:1 (3:1 for large or bold text) in all four variants. A test over the tokens checks this.
- [ ] No warning is orange, printing is ember, and Printer shows the heat scale.
- [ ] The Appearance setting (if Alex keeps it) and the app icons work, and the matrix snapshots are recorded.
