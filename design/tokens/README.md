# Design tokens

DTCG-format JSON (`*.tokens.json`, [format 2025.10](https://www.designtokens.org/tr/2025.10/format/)). Edit values here; apps regenerate their code from these files (forge-ios: `ForgeTokens`), and CI checks the generated code is current. Names are the contract: rename only with a migration note in the log.

| File | Group | What |
|---|---|---|
| `layout.tokens.json` | `layout` | Layout classes: where medium, expanded, and large start; compact height |
| `spacing.tokens.json` | `spacing` | The 8-point spacing scale with half steps (2 … 48) |
| `size.tokens.json` | `size` | Hit target, status dot, thumbnail, floating inspector width |
| `radius.tokens.json` | `radius` | Corner radii |
| `color.tokens.json` | `color` | Roles: accent and accent text, surfaces, text, status, printer states, canvas |
| `brand.tokens.json` | `brand` | The icon's other colours, not used on any screen yet: bronze (secondary), steel (tertiary), the ember line and glow, the temperature scale |
| `gcode.tokens.json` | `gcode` | G-code feature, travel, gradient, and tool colors (the same as SlicerKit's `GCodePreview` palette) |
| `typography.tokens.json` | `typography` | Type roles mapped to system styles |
| `motion.tokens.json` | `motion` | Durations and easing curves |

| `ios/roles.tokens.json` | `apple`, `role` | Thingforge's semantic roles for iOS (`../systems/ios/`), each with its Theme Contract class, and the few Apple values they need: the twelve system colours, from Apple's HIG |

`ios/` feeds the iOS design system, not the apps yet: forge-ios's generator reads only this folder's top-level files, so it changes no Swift. Phase 3 of the polish pass moves code onto the roles.

Groups nest, `$type` is inherited from the nearest group, and `"{color.status.success}"` refers to another token. Units are density-independent: 1 `px` here is 1 pt on Apple, 1 dp on Android, 1 CSS px. Each file's root `$description` starts with its SPDX line (CC BY 4.0); it isn't a token.

## Forge's extensions
The format has no modes or platform mappings yet, so Forge keeps them in `$extensions`. Tools that don't know them ignore them.

- **`forge.modes`** (colors): `$value` is the light appearance; `dark`, `lightIncreasedContrast`, and `darkIncreasedContrast` hold the others. If one is given, all three are required. A reference carries its target's modes. G-code colors have one value for every appearance.
- **`forge.type`** (typography): `apple` names the Dynamic Type style, `material` names the Material 3 type-scale role, and `tabularNumbers` asks for same-width digits. The `$value` sizes are the defaults, for the web.
- **`forge.platform`**: a platform's own value where it differs, such as Android's 48 dp hit target.
- **`forge.source`** (`ios/`): where an Apple value comes from, always a public source: a page of Apple's Human Interface Guidelines, or the iOS SDK's behaviour. Never Apple's UI kit (D-63). `tools/design/check_system.py` fails a value without one.
- **`forge.sdk`** (`role`): the SwiftUI or UIKit a role maps to.
- **`forge.contract`** (`role`): the Theme Contract class. **brand-hook:** a theme sets it (the tint). **app-surface:** a theme may change it (cards, wells). **platform-locked:** follows iOS and is never themed (labels, backgrounds, toggles' green, destructive red). **Product** tokens (printer states, the heat scale, G-code, the canvas, status colours) are Thingforge meanings iOS doesn't have: they stay in the top-level files and themes add them.
- **`forge.reconciles`** and **`forge.migration`** (`role`): the top-level token a role lines up with, and what changes (below).
- **`forge.swift.collection`** (groups): `array` or `dictionary` adds `all` or `byName` to the generated Swift.

## Regenerating
In forge-ios, with forge cloned beside it, run:

```bash
swift run --package-path Packages/ForgeTokens forge-tokens
```

This writes `Tokens.generated.swift` and records the forge commit that last changed this folder. forge-ios CI checks out that commit and fails if the committed file differs. Commit token changes here first, then regenerate. The generator rejects anything it doesn't understand: unknown types, broken references, a `hex` that disagrees with the components, a missing mode. Kotlin and CSS generators will read the same files.

## Migration notes: the iOS 27 baseline (Phase 0a, 2026-12-14)
The new baseline wins (D-63), but no top-level token is renamed yet, so nothing in the apps changes. Phase 2 sets the Thingforge theme's values; Phase 3 moves code from these names to the roles. Each role's `forge.migration` says the same.

| Top-level token | Role | What changes |
|---|---|---|
| `color.accent`, `color.accentText`, `color.onAccent` | `role.tint`, `role.tintText`, `role.onTint` (brand hooks) | Ember becomes the Thingforge theme's values; the iOS Base's tint is system blue |
| `color.text.primary`, `color.background`, `color.surface`, `color.outline` | `role.textPrimary`, `role.background`, `role.surface`, `role.outline` | Same values as the system colours they follow |
| `color.text.secondary` | `role.textSecondary` | **Conflict:** the system's secondary label is translucent; forge's is opaque for contrast. In SwiftUI write `.secondary`; Phase 2 decides whether a theme may keep forge's value (polish decision 3) |
| `color.surfaceSecondary` | `role.surfaceSecondary` (app-surface) | forge's Light value is its own; a theme may keep it |
| `color.status.critical` | `role.destructive` for actions | Status red stays a product token; destructive actions use the system red |
| `color.status.*`, `color.printer.*`, `color.canvas.*`, `gcode.*`, `brand.*`, `radius.*`, `spacing.*`, `size.*` | none | Unchanged; the theme carries the product colours. iOS components' own sizes aren't tokens: SwiftUI draws them |
