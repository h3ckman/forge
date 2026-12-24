# D-63 · The design system is a kit in code, shown in a Gallery app

**Status:** Decided (Alex, 2026-12-14; this replaces two earlier versions from the same day; [h3ckman/forge#132](https://github.com/h3ckman/forge/issues/132), research [h3ckman/forge#136](https://github.com/h3ckman/forge/issues/136)) · **Updated:** 2026-12-14

**Why:**
- The UI overhaul needs one iOS 27 standard that design and code both follow, and that Alex can see.
- On 2026-12-14 we tried three times to rebuild iOS by hand, and each try made the start heavier:
  - a base inside a Claude Design chat (v0), with estimated metrics and 8 wrong SwiftUI mappings ([review](../reports/2026-12-14-ios-base-v0-review.md));
  - web copies of Apple's iOS 27 kit, which Apple's licence for its design resources (LYL142) rules out: it allows them only for mock-ups of Apple-platform apps (§2A), and forbids extracting, copying and derivative works (§2C, §2D);
  - Apple's kit in Sketch, driven through Sketch's MCP server ([research](../research/sketch-mcp.md)). It's fast, but it can't show real SF Symbols, the Search circle or live Dark, and it's a second copy to keep in step.
- SwiftUI already draws iOS exactly, in every size, appearance and text size. So the standard should be code, made visible.
- Plan: [`plans/ui-overhaul/00-phase-0.md`](../plans/done/ui-overhaul/00-phase-0.md); the app: [`plans/ui-overhaul/phase-0/gallery.md`](../plans/done/ui-overhaul/phase-0/gallery.md).

**Decision:**
- **iOS is the base.** SwiftUI's own controls, styles, colours, type and glass, as Apple ships them, are what everything is measured against. Nothing is copied from Apple's kit.
- **The kit:** our components and patterns, in ForgeUI (forge-ios). They take plain values, not app data. Values come from ForgeTokens, generated from forge's `design/tokens/`.
- **The Gallery:** a small app in forge-ios, built from the kit itself, that shows:
  - every native control we use;
  - every kit piece, with sample data and every state;
  - scenes that combine them;
  - the foundations.

  It has switches for appearance, theme, complexion, text size, contrast and direction. Its registry is the one list: its pages, snapshots, accessibility audits and UI tests are generated from it.
- **The rules:** one Markdown page in forge-ios, bundled into the Gallery.
- **Kit first:** a screen that needs something new adds it to the kit and the Gallery first, checked against the rules in every theme, complexion, appearance and text size. Screens are built only from kit pieces. Phase 0 builds the native entries, a starter set of patterns and the scenes; everything else is built when a screen needs it.
- **Design happens in SwiftUI,** reviewed in the Gallery, in the Simulator and on device. Sketch, with Apple's kit, kept private, and Claude Design are optional sketchpads; nothing depends on them. Claude Design keeps brand work, the website, the pitch, and Android and the web later.
- **Built to last:**
  - compose Apple's parts and copy none of its sizes;
  - one wrapper of ours around each API likely to change;
  - a yearly pass on each new iOS beta, using the Gallery's snapshots.
- **Shared across platforms** stays in forge `design/`: tokens, icons, brand, and specs for behaviour every platform shares (D-29). Android will get its own kit and Gallery.
- **The new baseline wins.** Existing designs, specs, UI notes, mockups and screens are evidence, not rules.

**Alternatives:**
- **Claude Design as the source of truth** (v0): no git history, values typed in by hand, and drift between the chat and the code.
- **Web copies of Apple's components,** or third-party ones such as seunghan91/ios27-design-system (MIT, web only, measured from Apple's Figma kit 27.0.2): a second copy of iOS outside iOS, and kit-derived values in our repos.
- **Apple's kit in Sketch as the design surface:** the trial for Baseline: Gallery built a screen in about 2½ minutes, but with placeholder symbols, no Search circle, and Dark rebuilt by hand.
- **Screen specs in git, built into Sketch and read back:** a sync to maintain.
- **A drawn, clean-room iOS kit (v1):** unneeded. The Gallery's screenshots are ours to share.
- **A Storybook-style library for SwiftUI:** a dependency for something a few hundred lines of our own code does.
- **Figma:** writing to the canvas needs a paid seat.

**Consequences:**
- forge-ios gains the Gallery app, its tests, `docs/ui/gallery.md` and `docs/conventions/ui.md`. Its `CLAUDE.md` gains the kit-first rule.
- forge doesn't get a `design/systems/` folder.
- The UI overhaul's phases become 0 · Baseline (Gallery, themes and patterns, conventions, checks), 1 · Pilot (the Printer tab), 2 · Build, area by area, and 3 · Docs, then Ship.
- forge-ios's HTML mockup tools (forge-ios#129) retire in the UI overhaul's clean-up.
- D-33's tab bar, Search in its own circle or five equal tabs, is picked by looking at both in the Gallery at the Gallery review.
