# Colour roles: the cooling palette

_Status: proposed, 2026-12-11. These come from the icon's cooling gradient (ember → bronze → grey → steel). Add them to `design/tokens/color.tokens.json` following that file's existing light/dark structure; don't hard-code them in views. The ember roles shipped there as `color.accent`, `color.accentFill`, `color.accentText` and `color.onAccent`, with Increase Contrast variants (2026-12-17); their values in that file win over the table below._

## The idea
The icon's four layers show cooling over time: the newest layer is hottest. The app can use the same scale as a meaning, not just decoration:
- **Ember: hot, active, now.** The brand accent. Use it sparingly, so it keeps meaning "this is the live thing".
- **Bronze: warming or cooling, in between.** The warm secondary.
- **Steel: cold, at rest, done.** The cool tertiary.
- **Graphite: neutral.** Use the system label and background colours for chrome and text, so the app stays native.

## Tokens
Contrast is the WCAG ratio, measured against white (light) or iOS's `secondarySystemBackground` dark, `#1C1C1E` (dark). Text needs 4.5:1; UI shapes and large or bold text need 3:1.

| Token | Light | Dark | Use |
|---|---|---|---|
| `brand.accent` | `#E0450C` (4.2) | `#FF6B1A` (6.0) | App tint: buttons, toggles, selection, the progress line. Bold or large labels only on light. |
| `brand.accent-text` | `#C2410C` (5.2) | `#FF6B1A` (6.0) | Accent-coloured small text and links |
| `brand.accent-fill` | `#E0450C` | `#E0450C` | Filled buttons; white label on it (4.2:1, use semibold 17 pt+). Don't put white text on `#FF6B1A` (2.9:1). |
| `brand.secondary` | `#B8693C` (4.1) | `#C9784A` (5.1) | Warm accents, icons, chart series |
| `brand.secondary-text` | `#9A532C` (5.8) | `#C9784A` (5.1) | Bronze text |
| `brand.tertiary` | `#55657A` (6.0) | `#8FA2B8` (6.5) | Cool accents, "at rest" states, secondary series, text |
| `brand.tertiary-strong` | `#3E4756` (9.4) | `#6F8299` (4.3) | Larger fills and graphics in steel |
| `brand.ember-glow` | `#FFD27A` | `#FFD27A` | Highlights only (the hot line's start, glows); never text |
| `brand.ember-line` | `#FFF1C8` | `#FFF1C8` | The "layer being laid" line, as in the icon |
| `brand.temperature.*` | stops: steel `#55657A` → grey `#8A8C92` → bronze `#B8693C` → ember `#FF6B1A` | same, with dark steel `#8FA2B8` | A gradient scale for temperatures (see below) |

## Where they'd go
- **Printer states** (the printer-state colour roles already in the tokens): idle → tertiary (steel); **heating** → secondary (bronze); **printing** → accent (ember); paused → system grey; done → system green; error → system red. Keep the system colours for success, warning and error. Ember shouldn't be mistaken for a warning, so don't use it for one, and use system yellow, not orange, for warnings.
- **Temperature readouts and graphs:** colour the hotend and bed temperatures along the temperature scale, from steel at room temperature to ember at the target. Heating up then looks like the icon.
- **Progress:** the print-progress bar, Live Activity and Dynamic Island use the icon's hot line, an `ember-line` stroke ending in a glowing dot. The completed part can be ember and the remaining track steel at low opacity.
- **Compare mode:** slice A in ember and slice B in steel, which are warm and cool and easy to tell apart. Pair them with labels or patterns, never colour alone.
- **Charts:** series order ember, steel, bronze, grey.
- **Empty states and the welcome hero:** the cooling ramp as a soft background gradient behind illustrations, with the accent kept for the one thing to tap.
- **G-code feature colours** are a separate token set. Check them against these: if a feature already uses orange, either keep it (the preview is its own context) or shift it so ember stays the accent.

## Rules
- One ember thing per screen, where possible: the thing that's live or the action to take.
- Don't use bronze or steel as body text on the warm paper background (`#F7F3EC`) without checking contrast; the `-text` tokens are safe.
- Test in Increase Contrast and Smart Invert; give the tokens high-contrast variants if any fall below 3:1 there.
