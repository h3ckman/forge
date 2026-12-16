# Conventions: review against Apple's guidelines

**Status:** Done: its findings, work packages and Alex's calls (UO-11 to UO-18 in [the main plan](../../ui-overhaul/00-phase-0.md#decisions)) are on h3ckman/forge-ios#260; its fixes are Conventions: review fixes (#267, #270 merged; #268 open) and the docs fixes (#266, h3ckman/forge#173) · **Updated:** 2026-12-16 · **Part of:** [the conventions plan](../../ui-overhaul/phase-0/conventions.md) (Baseline: conventions); from [conventions-sessions.md](../../ui-overhaul/phase-0/conventions-sessions.md) only "Read first" and the don'ts apply, since it builds nothing

**Outcome:** 92 findings and three code packages on h3ckman/forge-ios#260; Alex's calls are UO-11 to UO-18 in [the main plan](../../ui-overhaul/00-phase-0.md#decisions). The docs fixes merged (h3ckman/forge-ios#266, h3ckman/forge#173), and so did rule 52 (#269) and Conventions: review fixes P1 and P2 (#267, #270); P3 is open (#268).

- **Session:** `forge-ios · read-only · Conventions: review, #260 · High`. High effort, as Alex asked.
- **Worktree:** its own, from forge-ios `feat/phase-0c`. It changes nothing in the repo, and has no branch to push and no PR.
- **Issue:** h3ckman/forge-ios#260.
- **Subagents:** yes, read-only, one per group of areas (the end).

**Why this exists** (Alex, 2026-12-16): "That's the whole point." The Gallery is the baseline every Thingforge screen will be built from. Alex loves its UI: how it looks and works. This review checks it's **coded right**, the way Apple designs SwiftUI and iOS 27 apps to be built and extended.

**What "right" means here** (Alex, 2026-12-16, important): extending and customizing views, stacks, navigation, lists and buttons is fine, all of it, as long as it follows the right patterns.
- A custom look isn't a finding.
- A custom look built the wrong way is.
- Never recommend making the Gallery plainer. Recommend the pattern that keeps the look and builds it the way Apple intends: a style protocol, a modifier, an environment value, a container API, a layout.

**How it differs from the audit** (h3ckman/forge-ios#255):
- The audit measured our code against **our** docs.
- This review measures our docs **and** our code against **Apple's own sources**, and checks every Apple link we cite.
- Skip the audit's findings, which Conventions: follow-ups (h3ckman/forge-ios#258) is fixing now, unless Apple's sources say its planned fix is wrong. That's a finding.

## Apple's sources (the yardstick)
Use the most current source, and say which one each finding rests on.
- **The Human Interface Guidelines:** `https://developer.apple.com/design/human-interface-guidelines/<page>`. Read them through their DocC JSON, `https://developer.apple.com/tutorials/data/design/human-interface-guidelines/<page>.json`. Check the URL pattern works before relying on it.
- **The SwiftUI documentation:** `https://developer.apple.com/documentation/swiftui/<symbol>`, with its JSON at `https://developer.apple.com/tutorials/data/documentation/swiftui/<symbol>.json`. Check availability and deprecation for iOS 27 there.
- **Develop in Swift**, Apple's current tutorials, Liquid Glass included: `https://developer.apple.com/tutorials/develop-in-swift`, with each chapter's JSON at `https://developer.apple.com/tutorials/data/tutorials/develop-in-swift/<chapter>.json`.
- **App Dev Training** (Xcode 16, iOS 18), for patterns, not spellings: `https://developer.apple.com/tutorials/app-dev-training`, with each chapter at `https://developer.apple.com/tutorials/data/tutorials/app-dev-training/<chapter>.json`.
- **Apple's current sample code** for SwiftUI on iOS 26 and 27, such as the Liquid Glass sample apps; find which are current. Apple marks the old SwiftUI tutorials (Landmarks) as not current practice.
- **WWDC sessions** on SwiftUI and Liquid Glass, where a doc page is thin; link the session.

Paraphrase Apple and link it; quote at most a short phrase. Don't copy Apple's text or images into the report.

## Our side
- **Our docs:**
  - forge `docs/research/apple-tutorials.md` and `docs/research/apple-frameworks.md`, `docs/ui-design.md`, and `docs/plans/ui-overhaul/00-phase-0.md` ("Principles", "Built to last");
  - forge-ios `docs/swiftui-conventions.md`, `docs/ui-rules.md` (51 rules), `docs/gallery.md` and `docs/components.md`.
- **Our code:**
  - forge-ios `Packages/ForgeUI/Sources` (the kit);
  - `Gallery/Sources`, meaning its shell, Browse, entry pages, Foundations and scenes. The scenes show the kit assembled into real screens.

## The areas
For each area:
1. **What Apple says,** with links.
2. **What our docs say.** Is it right, current and complete?
3. **What the kit and the Gallery do:** read the main pieces and two or three entries or scenes that use them.
4. **The findings.**

The areas:
1. **App structure and navigation:**
   - `TabView` (sidebar-adaptable, `Tab(role: .search)`, minimize on scroll, the bottom accessory);
   - `NavigationSplitView` and `NavigationStack`;
   - value-based navigation;
   - toolbars and their placements;
   - search.
2. **Lists, forms and collections:**
   - `List` and `Form` styles, sections, row content, swipe actions, context menus, selection and edit mode;
   - lazy grids and `ScrollView` patterns;
   - our `RowsCard` exception.
3. **Cards, containers and Liquid Glass:**
   - `GroupBox` and button styles for cards;
   - `backgroundStyle` and `containerShape`;
   - concentric shapes;
   - `glassEffect` and `GlassEffectContainer`, and where glass belongs (our rule 33).
4. **Controls:**
   - `Button`, `Toggle`, `Picker`, `Stepper`, `Slider`, `Gauge` and `ProgressView`, with their styles;
   - roles (`.destructive`, `.cancel`, `.close`), `controlSize`, `buttonBorderShape`;
   - haptics (`sensoryFeedback`).
5. **Presentation:**
   - sheets (detents, the close button), popovers and their adaptation, alerts and confirmation dialogs, inspectors, full-screen covers;
   - What's New and onboarding;
   - TipKit.
6. **Color, materials, type and symbols:**
   - the accent and tint, and semantic colors;
   - Dynamic Type and text styles;
   - SF Symbols (variants, rendering modes, effects) and our custom symbols;
   - materials.
7. **Layout:** size classes and our `WorkspaceLayout`, `ViewThatFits`, the `Layout` protocol, safe areas, spacing, layouts at the largest text sizes.
8. **Motion:** transitions, the zoom transition (`matchedTransitionSource`), symbol effects, Reduce Motion and our `MotionPolicy`.
9. **Accessibility:** labels and traits, element grouping, VoiceOver order, Dynamic Type, contrast, Reduce Transparency.
10. **Data flow and architecture:** `@Observable`, `@Environment` and `@Bindable`, environment values (`@Entry`), previews, sample data.
11. **Extending SwiftUI the right way** (Alex's point, so give it the most care). For each custom piece in the kit, is it the mechanism Apple provides?
    - a style protocol and its short form;
    - a `ViewModifier` or `View` extension;
    - an environment value;
    - a custom container on Apple's container API (`ForEach(subviews:)`, `Group(subviews:)`, sections), not a hand-built one;
    - a `Layout`;
    - a wrapper around a changing API (`Kit/Adaptations.swift`).

    Name each wrong mechanism and the right one, keeping the look.
12. **Our docs and links:**
    - **Every Apple link** in the docs above: it resolves, it's current, and it says what we claim. Record each as fine, moved, broken, outdated or misread.
    - **Each claim in `swiftui-conventions.md` and `ui-rules.md`** checked against its source. The audit already found two misread ones (the Charts `.cornerRadius`, and `NavigationLink(destination:)` not being deprecated); look for more.
    - **Gaps:** topics Apple's guidance covers, and the Gallery uses, that our conventions don't mention.

## Findings
Report real departures and real doc errors, not taste. Alex expects findings; depth matters more than count.

For each finding:
- **Area and kind:** a doc error, a doc gap, a code departure or a wrong mechanism.
- **Apple's source:** link, and a short paraphrase.
- **Our place:** a doc section, or `path:line`.
- **The gap,** in one or two lines.
- **The right pattern,** keeping the look, with a short snippet when it helps.
- **Size:** S, M or L.
- **Bucket:**
  - **(A)** fix our docs;
  - **(B)** fix the code in Phase 0, before the conventions review;
  - **(C)** a decision for Alex, with your recommendation;
  - **(D)** Ship, because it needs a simulator or snapshots;
  - **(E)** Phase 1 or later, because it's Thingforge's `App/`;
  - **(F)** leave it, with why.

## Output
- **One report on h3ckman/forge-ios#260:** write it to `$TMPDIR/review.md` and post it with `gh issue comment 260 -R h3ckman/forge-ios --body-file $TMPDIR/review.md`, on one line. If it's over about 60,000 characters, split it into two comments.
  - **At the top:**
    - a table with the count per bucket and per area;
    - the ten findings that matter most;
    - two or three sentences on how close the baseline is to Apple's way overall.
  - **Then** the findings, by area.
  - **Then** the link table: each Apple link in our docs, where it is, and its state.
- **A short `SendMessage` to `parent`** with the comment's link. Then stop.

## Subagents (read-only)
Up to four, each with a group of areas, the sources and this page:
- **Structure:** 1, 2 and 5;
- **Look:** 3, 4 and 6;
- **Layout and behavior:** 7, 8, 9 and 10;
- **Links and mechanisms:** 11 and 12.

They read and report findings in the format above; they don't edit, build or post. You merge them, remove duplicates, check each one yourself against its source, and write the report.

## Don'ts
- No edits, commits, pushes or PRs; no builds; no Terminal or Simulator panel.
- Don't recommend a plainer look; recommend the right way to build the same look.
- Don't re-report the audit's findings that #258 is fixing, unless Apple says the fix is wrong.
- `gh` only as one plain line.
