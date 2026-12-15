# Thingforge on iOS: the rules

The rules every Thingforge iOS screen follows, the checklist for a design, and how a design round runs (D-63; plan: [Phase 0](../../../docs/plans/polish/00-phase-0.md)). Mock-ups are built in Sketch with Apple's own iOS 27 UI kit; the app is built in SwiftUI from the same rules. This folder is ours and plain Markdown: [`guides/`](guides/) (one file per iOS component family), [`symbols.md`](symbols.md), and `patterns/` (Phase 0b). Apple's [Human Interface Guidelines](https://developer.apple.com/design/human-interface-guidelines/) are the reference; these rules only add what Thingforge decides.

## Principles
- **Native first.** Where iOS 27 has the thing, use it as it is and write down how. A pattern is a recipe of native parts, never a redrawing of one. If SwiftUI draws it, a design never redraws it and a token never measures it.
- **One accent.** The tint goes on actions, selection, links and the confirm check, never on body text. System controls keep system colours.
- **Identity from type and art, not chrome.** True black in Dark, solid cards, glass only on controls.
- **iPhone and iPad together.** Every screen has both layouts, by window size class, never by device ([`guides/layout.md`](guides/layout.md)).
- **Light and Dark, always,** and readable at every Dynamic Type size.

## Roles
Colours in designs and code are these roles ([`../../tokens/ios/roles.tokens.json`](../../tokens/ios/roles.tokens.json)) or the system colours SwiftUI names. Each role has a Theme Contract class: a theme sets **brand hooks**, may change **app surfaces**, and never touches **platform-locked** roles.

| Role | SwiftUI | Class | For |
|---|---|---|---|
| `tint` | `.tint`, `Color.accentColor` | brand hook | Actions, selection, links, the confirm check |
| `tint-text` | `.foregroundStyle(.tint)` | brand hook | The accent as small text |
| `on-tint` | (drawn by `.borderedProminent`) | brand hook | Text and symbols on a tint fill |
| `text-primary` | `.primary` | platform-locked | Main text |
| `text-secondary` | `.secondary` | platform-locked | Units, captions, metadata |
| `text-tertiary` | `.tertiary` | platform-locked | Placeholders' companions, disabled text |
| `background` | `.systemGroupedBackground` | platform-locked | Behind a grouped screen |
| `surface` | `.secondarySystemGroupedBackground` | app surface | Cards and grouped rows, always solid |
| `surface-secondary` | `.tertiarySystemGroupedBackground` | app surface | Wells inside a surface |
| `separator`, `outline` | `.separator`, `.opaqueSeparator` | platform-locked | Hairlines |
| `destructive` | `Button(role: .destructive)` | platform-locked | Destructive actions only |
| `toggle-on` | (`Toggle`'s own green) | platform-locked | Toggles, green in every theme |

Product colours (printer states, the heat scale, filament and G-code colours, the canvas) are Thingforge's own and stay separate from the accent.

## The 19 conventions
From the reference survey ([catalog §7](../../../docs/plans/polish/phase-0/pattern-catalog.md)). Every design follows them, and the checklist below checks them.
1. **Sheet top bar:** on task sheets, X leading, a centred title and the check trailing; on browse sheets, a large title with X trailing; on pushed pages, a back circle.
2. **The check stays grey** until the form is valid and changed, then fills with the tint. Next, Begin and Send work the same way.
3. **Three button weights:** filled for the one main action; tinted for an empty state's action; grey glass for equal or secondary choices. Text-only "Not Now" under a filled button.
4. **Buttons stack full width at the bottom,** primary above secondary, pinned, content fading under them. Side by side only in alerts and small cards.
5. **Back is an icon circle.** The last step of a flow drops the X and shows Done.
6. **Menus** grow from their trigger without dimming; context menus lift the item and dim the rest; destructive items go last, in red; unavailable items stay, dimmed.
7. **One accent per app.** Toggles stay system green; red is only for destructive actions; data colours stay separate from the accent.
8. **Search:** its own circle in the tab bar; at the bottom for long lists; under the title on search-first pages; above the keyboard when focused, with a close circle.
9. **Row ends:** ↗ for rows that leave the app, › for rows that go somewhere in it, nothing for read-only values.
10. **Every toggle is explained,** by a footer or an inline line.
11. **Empty states** are centred on tab roots and top-aligned in sheets, with real shapes as placeholders where a layout exists.
12. **Loading keeps the layout:** a spinner in place, then the result in the same spot.
13. **Live status goes in the subtitle** under the large title ("Printing · 42%").
14. **Glass only on the control layer;** content cards are solid.
15. **Select mode:** the title becomes the count, and bottom actions wake with a selection.
16. **Pickers:** a few options, a menu in the row; options that need explaining, a pushed list with a footer; visual options, picture cards; instant switches, segmented.
17. **A privacy note** on every first-launch and permission screen.
18. **Tips:** inline tips have only an X, or one link row under a divider; popover tips point at their control.
19. **AI output** carries its mark, a Beta capsule where it applies, and Report a Concern.

## Layout, motion, symbols, accessibility
- **Layout:** by window size class, with the system's safe areas and margins ([`guides/layout.md`](guides/layout.md)). Thingforge's shape: five tabs in a floating capsule with Search split off; the print status in the tab bar's accessory; detail pages float their controls with no bar; editors take over the bottom; setup and settings are sheets with their own navigation.
- **Glass:** bars, tab bars, toolbars, menus, sheets and floating controls are Liquid Glass; iOS gives them glass on its own. Content is solid. iOS 27's Liquid Glass slider (Settings, More Clear to More Tinted) is a **review setting, not an API**: check designs at both ends and the default ([`guides/materials-and-liquid-glass.md`](guides/materials-and-liquid-glass.md)).
- **Motion:** Apple's first: glass morphing, things growing from their source, sheet detents, bars minimizing, symbol effects, springs. Custom motion only where it explains a change. Every motion has a Reduce Motion version, a fade or nothing, and nothing essential is shown only through motion. Each guide's "How it appears and leaves" says which.
- **Symbols:** SF Symbols by name, full colour for what a thing is, flat for what you do ([`symbols.md`](symbols.md)).
- **Accessibility:** text at least 4.5:1 on its ground in both appearances (3:1 at 24 pt and up, and for symbols and control borders); colour is never the only cue; every control has a VoiceOver label and a 44-point target; layouts reflow at the accessibility text sizes; Reduce Transparency and Increase Contrast keep everything legible.

## The checklist for a design
Claude Code runs it on every screen through Sketch's MCP, and Alex reviews the result.
- [ ] Every layer is a kit component or one of our patterns: nothing hand-drawn that iOS has.
- [ ] Colours come from swatches (the kit's, or our roles), text from the kit's text styles.
- [ ] Glass sits only on the control layer.
- [ ] Light and Dark both exist.
- [ ] Text passes contrast; nothing relies on colour alone.
- [ ] Every element has a native SwiftUI equivalent, named in a guide or pattern.
- [ ] The 19 conventions hold.
- [ ] iPad (or the larger size class) is shown where the layout changes.

## A design round
1. **Brief** in forge-ios `docs/plans/`: the screens, their states, the patterns to use.
2. **Build** in Sketch's "Thingforge iOS" document, through the MCP, mostly from our pattern symbols. Every MCP call names the document by its ID.
3. **Check** with the checklist above.
4. **Review:** Alex reviews and adjusts in Sketch.
5. **Record** in forge-ios `docs/reports/`: the decisions, what changed in these rules, guides or patterns (changed here in the same session), the follow-ups.
6. **Build in SwiftUI** from the approved screens, the guides and the patterns, with ForgeTokens.

Nothing syncs between Sketch and git: the document is a private working file, and what a round decides is written here.

## Apple's kit stays private
Apple's Design Resources licence allows its UI kit only for mock-ups of apps for Apple platforms, with no derivative works. So the kit, its renders and anything taken from it (component names, colour-variable names, measured values) never go into git. Values in our tokens come only from Apple's public HIG or the SDK, and say which. `python3 tools/design/check_system.py` checks all of this.
