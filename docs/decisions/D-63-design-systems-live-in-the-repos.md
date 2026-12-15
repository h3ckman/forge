# D-63 · Our design system is rules and patterns in the repos; iOS mock-ups use Apple's kit privately, in Sketch

**Status:** Decided (Alex, 2026-12-14; revised the same day for Apple's licence; [h3ckman/forge#132](https://github.com/h3ckman/forge/issues/132), research [h3ckman/forge#136](https://github.com/h3ckman/forge/issues/136)) · **Updated:** 2026-12-14

**Why:**
- The polish pass needs one correct iOS 27 baseline that both design and code follow.
- The first try was a base built inside a Claude Design chat (v0). It used estimated metrics and got 8 SwiftUI mappings wrong. Review: [`reports/2026-12-14-ios-base-v0-review.md`](../reports/2026-12-14-ios-base-v0-review.md).
- The second plan recreated Apple's iOS 27 kit as web components in forge. Apple's licence for its design resources (LYL142, shipped in Apple's iOS 27 design downloads) rules that out:
  - §2A allows the resources only for mock-ups of apps on Apple platforms;
  - §2C forbids otherwise extracting, copying, modifying, distributing or repackaging their content;
  - §2D forbids derivative works.
- Sketch's MCP server lets Claude Code build and check mock-ups with the kit itself, which is the use the licence describes. Research: [`research/sketch-mcp.md`](../research/sketch-mcp.md).
- Plan: [`plans/polish/00-phase-0.md`](../plans/polish/00-phase-0.md).

**Decision:**
- **Our design system is rules and patterns, and it lives in the repos.** In forge:
  - the conventions, and a guide for each component family, in our own words: when to use it, its SwiftUI and UIKit mapping (type-checked), motion, accessibility;
  - the pattern specs and their SwiftUI recipes;
  - tokens: semantic roles, contract classes, brand values, and Apple's public values cited from the HIG or the SDK;
  - the symbol language and our custom SF Symbols (`design/icons/`);
  - the scripts (`tools/design/`).

  In forge-ios, every design round's screen specs.
- **Apple's kit is the private v0 baseline, used in Sketch.**
  - The pinned kit (27.1.3), its inventory, the map from kit symbols to our roles and to SwiftUI, and the Sketch working documents stay on Alex's Mac and in his iCloud design folder.
  - Nothing extracted or rendered from the kit is committed or uploaded elsewhere: no names, no values, no renders.
  - The kit is never saved or modified.
- **iOS mock-ups happen in Sketch, if the trial round says so.**
  - Claude Code sets up the working document from forge's tokens, and builds our patterns as Sketch symbols from the kit's components.
  - It builds screens from screen specs through the MCP, and checks every layer against the rules.
  - Alex reviews and adjusts in Sketch, and a read-back script brings his edits back into the specs.
  - Renders stay private unless Alex decides otherwise.
  - Phase 0a's timed trial round decides whether this is fast enough. If not, v1 comes early.
- **The theme is our swatches and overrides,** generated from forge's tokens. It's never a modified copy of the kit.
- **v1 will be our own iOS kit, drawn clean-room,** when something needs to be shared: Claude Design, docs, the website. It's drawn from the HIG, the SDK, the running iOS in the Simulator and our patterns, never traced, measured or copied from Apple's kit.
- **Claude Design keeps the work with no Apple parts:** Android and the web, brand and marketing, platform-neutral wireframes, and later anything built on v1.
- **The new baseline wins.** Existing designs, component specs, UI notes, mockups and screens are evidence, not rules. Conflicts are settled in the baseline's favour, and the old material is rewritten or retired.

**Alternatives:**
- **Web copies of Apple's components, measured from the kit:** blocked by Apple's licence (§2C, §2D), even kept private.
- **Claude Design as the source of truth** (v0's path): no git history, values typed in by hand, and the chat and the code drift apart.
- **A separate design repo with a React package and `/design-sync`:** more machinery, and Apple's files in a repo.
- **A modified copy of Apple's kit for the theme:** forbidden (§2D). It also doesn't work, because the kit has no tint swatch and 89 text layers carry raw blue.
- **Figma:** writing to the canvas needs a paid seat, and it would be a third tool to keep in step.

**Consequences:**
- D-29's shared design files gain `design/systems/` (guides, rules and pattern recipes per platform).
- The mockup tools record screen specs, not canvases or exports (forge-ios#129).
- The polish pass runs in phases: Foundation, Design rounds, Theme, Build, Docs; v1 comes later.
- Android, macOS and the web get their own platform layers later, from their own platforms' resources under their own licences (check D-23 each time), sharing our semantic names and pattern specs.
