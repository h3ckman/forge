# Design tokens

DTCG-format JSON (`*.tokens.json`, [format 2025.10](https://www.designtokens.org/tr/2025.10/format/)). Edit values here; apps regenerate their code from these files (forge-ios: `ForgeTokens`), and CI checks the generated code is current. Names are the contract: rename only with a migration note in the log.

| File | Group | What |
|---|---|---|
| `layout.tokens.json` | `layout` | Layout classes: where medium, expanded, and large start; compact height |
| `spacing.tokens.json` | `spacing` | The 8-point spacing scale with half steps (2 … 48) |
| `size.tokens.json` | `size` | Hit target, status dot, thumbnail, floating inspector width |
| `radius.tokens.json` | `radius` | Corner radii |
| `color.tokens.json` | `color` | Roles: accent and accent text, surfaces, text, status, printer states, job states, data series, canvas |
| `complexion.tokens.json` | `density`, `complexion` | The complexion candidates (Gallery, polish Phase 0b): each one's tint and tint text, density, and type choices per text role (`fontFamily` as a CSS generic family, `fontWeight`, width as a percentage) |
| `brand.tokens.json` | `brand` | The icon's other colours, not used on any screen yet: bronze (secondary), steel (tertiary), the ember line and glow, the temperature scale |
| `gcode.tokens.json` | `gcode` | G-code feature, travel, gradient, and tool colors (the same as SlicerKit's `GCodePreview` palette) |
| `typography.tokens.json` | `typography` | Type roles mapped to system styles |
| `motion.tokens.json` | `motion` | Durations and easing curves |

Groups nest, `$type` is inherited from the nearest group, and `"{color.status.success}"` refers to another token. Units are density-independent: 1 `px` here is 1 pt on Apple, 1 dp on Android, 1 CSS px. Each file's root `$description` starts with its SPDX line (CC BY 4.0); it isn't a token.

## Forge's extensions
The format has no modes or platform mappings yet, so Forge keeps them in `$extensions`. Tools that don't know them ignore them.

- **`forge.modes`** (colors): `$value` is the light appearance; `dark`, `lightIncreasedContrast`, and `darkIncreasedContrast` hold the others. If one is given, all three are required. A reference carries its target's modes. G-code colors have one value for every appearance.
- **`forge.type`** (typography): `apple` names the Dynamic Type style, `material` names the Material 3 type-scale role, and `tabularNumbers` asks for same-width digits. The `$value` sizes are the defaults, for the web.
- **`forge.platform`**: a platform's own value where it differs, such as Android's 48 dp hit target.
- **`forge.swift.collection`** (groups): `array` or `dictionary` adds `all` or `byName` to the generated Swift.

## Regenerating
In forge-ios, with forge cloned beside it, run:

```bash
swift run --package-path Packages/ForgeTokens forge-tokens
```

This writes `Tokens.generated.swift` and records the forge commit that last changed this folder. forge-ios CI checks out that commit and fails if the committed file differs. Commit token changes here first, then regenerate. The generator rejects anything it doesn't understand: unknown types, broken references, a `hex` that disagrees with the components, a missing mode. Kotlin and CSS generators will read the same files.
