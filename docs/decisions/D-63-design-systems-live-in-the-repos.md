# D-63 · Design systems live in the repos; Claude Design designs with a published copy

**Status:** Decided (Alex, 2026-12-14; [h3ckman/forge#132](https://github.com/h3ckman/forge/issues/132)) · **Updated:** 2026-12-14

**Why:**
- The polish pass needs one correct iOS 27 baseline that both design and code follow.
- A first base was built inside a Claude Design chat (v0). It was useful, but it had problems:
  - estimated metrics;
  - 8 wrong SwiftUI mappings;
  - its own repo, npm and `/design-sync` plumbing.

  Review: [`reports/2026-12-14-ios-base-v0-review.md`](../reports/2026-12-14-ios-base-v0-review.md).
- Alex wants three things:
  - the repos to be the source of truth;
  - Apple's official iOS 27 UI Kit as the reference;
  - a repeatable flow in which Claude Design makes the mockups and Claude Code enforces the rules.

Plan: [`plans/polish/00-phase-0.md`](../plans/polish/00-phase-0.md).

**Decision:**
- **Two layers per platform, in forge `design/systems/<platform>/`:**
  - **Native:** our web copies of the platform's own components, measured from its official kit. Frozen once settled; a new OS kit makes a new base.
  - **Patterns:** our composites, built only from Native parts and semantic tokens. They only ever add.

  A theme changes them only through the Theme Contract:
  - brand hooks, app surfaces and product tokens may change;
  - everything else is platform-locked.
- **The repos are the source of truth** for everything that's ours:
  - components, patterns and their guides;
  - tokens (`design/tokens/`);
  - symbol lists, and our custom SF Symbols (`design/icons/`);
  - the build and check scripts (`tools/design/`);
  - every design round (forge-ios `docs/mockups/`).
- **Claude's design systems are published copies:**
  - `tools/design/` builds them from forge, and Claude Code publishes them through the artifacts connector;
  - they're owner-only and marked "edit in code", so their page is read-only;
  - Claude Design designs with them in a Thingforge project;
  - Claude Code checks every canvas against the rules, and builds passing designs natively: SwiftUI from each guide's native mapping, with values from ForgeTokens.
  - There's no `/design-sync`, no separate design repo, and no npm or Style Dictionary.
- **Apple's files and artwork are never committed.** That covers the kit (`.sketch`), its renders and exports, and SF Symbols' shapes.
  - They stay on Alex's Mac and inside the private published copy, under Apple's licences.
  - Values (colours, sizes) are facts and live in forge's tokens. The web copies are our own code.
  - Before the first commit of the Native code, we read Apple's design-resources licence. If it forbids sharing derived work, `native/` moves to a private repo and nothing else changes.
- **Motion and symbols are part of the system:**
  - each component and pattern specifies how it appears and leaves, native first, with a Reduce Motion version;
  - designs name SF Symbols, mixing full-colour icons for identity and flat symbols for actions;
  - our domain symbols are custom SF Symbols drawn from scratch, with SVG masters for other platforms.
- **The new baseline wins.** Existing designs, component specs, UI notes, mockups and screens are evidence, not rules. Conflicts are settled in the baseline's favour, and the old material is rewritten or retired.

**Alternatives:**
- **Claude Design as the source of truth** (v0's path): no git history, values typed in by hand, and the chat and the code drift apart.
- **A separate design repo with a React package and `/design-sync`** (v0's hand-off): more machinery, Apple's files in a repo, and a sync tool that wrote to standalone Claude Design, which closed on 2026-12-14.
- **Figma:** writing to the canvas needs a paid seat, and it's a third tool to keep in step.

**Consequences:**
- D-29's shared design files gain `design/systems/`.
- The mockup tools move from unpacking export files to copying canvas sources ([h3ckman/forge-ios#129](https://github.com/h3ckman/forge-ios/issues/129)).
- The polish pass runs in phases: Foundation, Design rounds, Theme, Build, Docs.
- Android, macOS and the web get their own Native layers later, from their own platforms' kits, sharing the semantic names and the pattern specs.
