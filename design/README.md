# Design: shared by every Forge app

The look and behaviour every Forge app shares, written once (D-29, `../docs/ui-design.md`). Each app's UI code is native; it reads these files instead of hard-coding values. The words an app shows (labels, tips, help, the welcome) are not here: each app writes them natively (D-29, D-49). Licensed CC BY 4.0, like the docs.

| Folder | Holds | Used by |
|---|---|---|
| `brand/` | The Thingforge brand: the app icon (source layers, `tools/icons/build.py`, exports for iOS, Android, web and GitHub), the icon direction, colour roles and NOTICE. The name and icon are all rights reserved (D-23, D-58), unlike the rest of this folder | forge-ios (the `.icon` file), the website, GitHub |
| `tokens/` | Design tokens: named design values (colours, printer-state colours, G-code feature colours, spacing, radii, type roles, motion, layout classes), in the W3C Design Tokens (DTCG) JSON format, with light, dark and increased-contrast values. `tokens/ios/` holds the semantic roles for iOS and the few Apple values they need, from Apple's HIG | forge-ios generates Swift (`ForgeTokens`); forge-android will generate Kotlin; the web app CSS |
| `systems/` | Thingforge's design rules per platform, as plain Markdown: for iOS, the rules and checklist, one guide per component family with type-checked SwiftUI, the symbol guide, and patterns (D-63, [`systems/README.md`](systems/README.md)). Mock-ups are built in Sketch with Apple's kit, which is never committed | Every design round; the apps build from the guides and patterns |
| `icons/` | Forge's own domain icons (nozzle, bed, spool, layers…) as SVG; SF Symbols cover generic chrome on Apple only | Each app exports them in its own format |
| `templates/` | Create's parametric templates (ids, parameters, ranges, rules) | The UI, the AI (`../ai/`) and each app's geometry engine |
| `components/` | One spec per shared component: name, parts, behaviour, states, accessibility. A spec, not code: each platform builds it natively | forge-ios `ForgeUI`, forge-android's UI package |

**Unity over customisation (Alex, 2026-12-11):** keep components few and plain. Use the platform's own controls wherever they fit; a shared component exists only where Forge needs the same behaviour everywhere (printer state, safety controls, slice summary, number entry). Android leans on Forge's look over stock Material, so its UI package will be somewhat bigger than iOS's; neither should grow into a custom toolkit.
