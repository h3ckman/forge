# D-63 · Our design system is rules and patterns in the repos; iOS mock-ups use Apple's kit privately, in Sketch

**Status:** Decided (Alex, 2026-12-14; revised the same day for Apple's licence, then simplified; [h3ckman/forge#132](https://github.com/h3ckman/forge/issues/132), research [h3ckman/forge#136](https://github.com/h3ckman/forge/issues/136)) · **Updated:** 2026-12-14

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
  - one rules file per platform (`design/systems/ios/README.md`): the conventions, the checklist for a design, how a design round runs;
  - a short guide for each component family, in our own words: when we use it, its SwiftUI (type-checked), motion, accessibility;
  - one file per pattern, with its SwiftUI recipe;
  - tokens: semantic roles, contract classes, brand values, and Apple's public values cited from the HIG or the SDK;
  - the symbol language and our custom SF Symbols (`design/icons/`);
  - one check script (`tools/design/`).

  In forge-ios, every design round's brief and review.
- **Apple's kit is the private v0 baseline, used in Sketch.**
  - The pinned kit (27.1.3) and the Sketch document stay on Alex's Mac and in his iCloud design folder.
  - Nothing extracted or rendered from the kit is committed or uploaded elsewhere: no names, no values, no renders.
  - The kit is never saved or modified.
- **iOS mock-ups happen in one Sketch document, if the trial round says so.**
  - Through Sketch's MCP, Claude Code builds our patterns as symbols from the kit's components, builds screens from a short brief, and checks every screen against the rules.
  - Alex reviews and adjusts in Sketch.
  - Nothing syncs between Sketch and git. What a round decides is written into the rules, guides or patterns, and the build reads the approved design through the MCP.
  - Renders stay private unless Alex decides otherwise.
  - Phase 0a's timed trial round decides whether this is fast enough. If not, v1 comes early.
- **Kept simple (Alex, 2026-12-14):** plain Markdown, one thing per file, one home for each; one Sketch document; one check script. No kit inventories or maps, screen-spec formats, generated Sketch files or read-back scripts.
- **The theme is our swatches and overrides** in the Sketch document, set from forge's tokens (by one small one-way script at most). It's never a modified copy of the kit.
- **v1 will be our own iOS kit, drawn clean-room,** when something needs to be shared: Claude Design, docs, the website. It's drawn from the HIG, the SDK, the running iOS in the Simulator and our patterns, never traced, measured or copied from Apple's kit.
- **Claude Design keeps the work with no Apple parts:** Android and the web, brand and marketing, platform-neutral wireframes, and later anything built on v1.
- **The new baseline wins.** Existing designs, component specs, UI notes, mockups and screens are evidence, not rules. Conflicts are settled in the baseline's favour, and the old material is rewritten or retired.

**Alternatives:**
- **Web copies of Apple's components, measured from the kit:** blocked by Apple's licence (§2C, §2D), even kept private.
- **Claude Design as the source of truth** (v0's path): no git history, values typed in by hand, and the chat and the code drift apart.
- **A separate design repo with a React package and `/design-sync`:** more machinery, and Apple's files in a repo.
- **A modified copy of Apple's kit for the theme:** forbidden (§2D). It also doesn't work, because the kit has no tint swatch and 89 text layers carry raw blue.
- **Figma:** writing to the canvas needs a paid seat, and it would be a third tool to keep in step.
- **Screen specs in git, built into Sketch by script and read back from it** (the research's first route): exact and reviewable, but a sync to maintain. Dropped to keep it simple (Alex, 2026-12-14).

**Consequences:**
- D-29's shared design files gain `design/systems/` (rules, guides and patterns per platform).
- iOS design rounds keep a brief and a review in forge-ios; the designs stay in Sketch. forge-ios's HTML mockup tools (forge-ios#129) retire in the polish pass's clean-up.
- The polish pass runs in phases: Foundation, Design rounds, Theme, Build, Docs; v1 comes later.
- Android, macOS and the web get their own platform layers later, from their own platforms' resources under their own licences (check D-23 each time), sharing our semantic names and pattern specs.
