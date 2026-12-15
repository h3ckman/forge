# Sketch's MCP server: does it fit Thingforge's design flow?

**Status:** Finished research, revised for Apple's design-resources licence; for the orchestrator to fold into the polish plan and D-63 · **Updated:** 2026-12-14

_Researched 2026-12-14 ([h3ckman/forge#136](https://github.com/h3ckman/forge/issues/136)), tested against Apple's iOS 27 UI Kit 27.1.3 open in Sketch 2026.4.2 (JavaScript API 2.0.0). Prices, versions and APIs change; re-check before relying on it. Refresh in place and update this date. (unverified) marks single-source claims._

## TL;DR
- **It works, and it's exact.** Through the MCP, Claude Code can:
  - read every symbol, override, colour variable (swatch) and style in Apple's kit;
  - place real kit symbols in a document of its own and set their overrides;
  - link them to our own colour variables;
  - build our own patterns as symbols made from kit parts;
  - render exactly one layer.

  A recognisable iOS 27 screen took six small calls. All of this was tested, not just read in the docs.
- **Apple's licence changes the answer.** The licence (LYL142) allows the resources only for mock-ups of Apple-platform apps, with no derivative works and nothing extracted or repackaged. That puts 0a's web copies of Apple's components at risk. Designing with the kit itself in Sketch is the use the licence describes.
- **Recommendation: C. iOS mock-ups move to Sketch,** built by Claude Code from Apple's real kit, with our patterns and theme as Sketch symbols and colour variables generated from forge.
  - Forge keeps everything that's ours as text: pattern specs, tokens, the screen specs of each round, the scripts.
  - The web copies of Apple's components aren't built.
  - Claude Design keeps the work that doesn't stand on Apple's parts: Android, the web, and brand and marketing pages.
- **What it costs:**
  - Claude drives Sketch more slowly than Claude Design draws a canvas;
  - a round's record in git becomes a spec plus a script, not a canvas;
  - renders stay private unless Alex accepts the licence's "depictions of mock-ups" reading;
  - one Sketch is shared by every session.
- **Public facts:** Apple's HIG publishes the system colours and the full Dynamic Type tables, so cite those. Everything else comes from the iOS SDK (names in tokens, values read in the Simulator), never from the kit.

## What it can and can't do, as tested
**Setup on this Mac:**
- Sketch 2026.4.2 is installed from sketch.com. The MCP doesn't work with the Mac App Store build.
- The server is at `http://localhost:31126/mcp`, local only.
- Two clients talk to the same server, with the same 13 tools:
  - the Claude desktop extension (`mcp__Sketch__*`);
  - the `sketch@sketch` plugin (`mcp__plugin_sketch_sketch__*`), which also brings the skills `sketch-design-to-code` and `sketch-design-from-reference`.

  Keep one. The plugin is the better pick, since it carries the skills.
- **Apple's kit is also a Sketch-hosted library.** "Apple iOS 27 UI Kit" and "Apple macOS 27 UI Kit" are listed as team libraries. Any document can import kit symbols and styles from the library without opening the kit file, which is how the proof of concept worked.

| Question | Result | How it was checked |
|---|---|---|
| Read symbols | Yes: 1,919 symbol masters in the document, 1,158 importable from the library (the rest are nested parts). Names follow `Family/Appearance/Size/Style/Content/State`, e.g. `Buttons/Light/Large/Bordered Prominent/Text/1 - Idle` | `run_code` on `document.getSymbols()` and the library's references |
| Read colour variables | Yes, 107 swatches with exact values: System Colors, Labels, Fills, Grays, Backgrounds, Grouped Backgrounds, Separators, Vibrant and Liquid Glass labels. **Light and Dark are separate swatches** (no modes), and **there is no "tint" swatch**: the accent is `System Colors/<Light or Dark>/8 Blue` | `document.swatches` |
| Read text and layer styles | Yes: 118 text styles and 42 layer styles. `get_design_assets` lists names only; values need `run_code` | `get_design_assets` (`textStyle`, "Body"), `run_code` |
| Read a symbol's structure | Yes: frames, stack layout (direction, padding, gap), fills and the swatch each fill is bound to, text content. `get_layer_tree_summary` gives a readable outline of a page | Toggles page outline; the prominent button's tree |
| Read overrides | Yes, every override with its ID, value and linked style. For example, a toggle knob exposes 7 inner-shadow colours, its glow and shadow layer styles, and its sizing | `get_symbol_overrides` |
| Render exactly one layer | Yes, any layer by ID, as PNG at any scale. `get_screenshot` returns an inline image (or a file path for large ones); `sketch.export` writes @2x files in milliseconds | Proof of concept below |
| Create in a new document | Yes: a new document, kit symbols imported from the library, instances placed, overrides set, our own swatch added and linked, layers grouped | Proof of concept |
| Theme by colour variable | Yes. An override linked to our swatch follows it when the swatch changes; the render updated at once. (The API's read-back of `override.value` stays stale; the render is right) | Re-pointed the swatch to green, screenshot, restored |
| Duplicate a document or make a library | Possible through the API (`Document.open` of a copy, `Document.save`), not tried: it would mean saving Apple's kit, which this research doesn't do | Docs and guide |
| Write files | Only through `sketch.export`. There's no `fs` in `run_code` | Guide, skills |

**Speed** (Sketch on this Mac, the kit open):
- Small reads and edits feel instant.
- Importing a symbol from the library took about 60 ms; exporting a @2x PNG took 8 ms.
- Listing all 1,919 symbols took 7.7 s.
- Walking all 13,914 layers of the kit took 18.9 s.
- Every call runs on Sketch's main thread. While one runs, Sketch and every other session's calls wait.

**Several sessions at once:**
- There is one Sketch, one server, and one **current document**: the frontmost window. Tools fall back to it when a call has no `targetDocumentID`.
- **Creating a document made it the current one** (tested). A session that leaves out the document ID would then read the wrong document.
- Re-opening the kit's path brings it back to the front; that was done straight after the test.
- **The rules:**
  - always pass explicit document IDs;
  - create documents only when no other session is reading;
  - keep calls small;
  - never change another document's selected page.
- The guide warns that only the public JavaScript API is safe. Internals can corrupt documents or crash Sketch.

**The kit file:**
- The open kit is a copy Sketch downloaded when the library was opened, saved by Sketch 2026.4.2.
- The iCloud design folder has another copy, saved by 2026.3.1. Both have 36 pages and 201 files.
- polish-0a reads the iCloud copy. They should match, but the lock should record which file it read.

**Cost and privacy:**
- The MCP is free in every Sketch plan and in the $120 Mac-only licence. Subscriptions are $12, $24 or $44 per editor per month.
- Sharing and comments need a Workspace, which the Mac-only licence doesn't include.
- The server is local. What it returns goes to whichever AI client calls it, here Claude.

## The proof of concept
- **What was made:** in a new, unsaved scratch document ("Sketch MCP research scratch (do not save)", still open in Sketch), Claude Code:
  - imported `Buttons/Light/Large/Bordered Prominent/Text/1 - Idle` from the kit library;
  - placed an untouched instance labelled "Play";
  - placed a second instance with two overrides: the label "Slice", and the fill linked to a new swatch `Thingforge/Light/Accent`, `#e0531b` from `design/tokens/color.tokens.json`;
  - resized the second one with smart layout.
- **The result:** the render shows Apple's button in system blue beside the same button in ember, with the same size, radius, padding and type.
- **Screenshot:** `/private/tmp/claude-501/s/090711733181/scratchpad/sketch-poc/Themed button proof@2x.png` (474 × 180). It's private and not committed.
- **Cost:** about six small `run_code` calls and two screenshots; one call failed. Assigning `swatch.referencingColor` inside `updateOverrides` throws; setting `override.swatchValue` works.
- **Clean-up:** close the scratch document without saving.

## The screen and pattern test
Done after the licence came up, to see whether Sketch can carry design rounds. It was built in the same scratch document.
- **A screen, "Printers":** a 402 × 874 iPhone frame with these kit symbols:
  - `Status Bars/iPhone 18 Pro/Light Background`;
  - `Toolbars/Light/iPhone/Top - Standard/Large`, its title overridden to "Printers";
  - `Lists/Light/Grouped Table View`;
  - `Tab Bars/Light/iPhone/Default`.

  It took six `run_code` calls. Sketch's own time was about 1.5 s in all; the rest is Claude's round trips. The render is Apple's iOS 27 drawing: Liquid Glass tab bar, glass bar buttons, large title, grouped list.
- **What a finished screen needs:**
  - Kit "examples" like the grouped table carry demo rows (swipe actions, coloured buttons). A real screen stacks single row symbols, sets each one's text, symbol glyph and visibility, and hides unused parts.
  - That's dozens of calls per screen, roughly 10 to 20 minutes of Claude's time. Claude Design draws a screen in a minute or two.
  - Symbol glyphs are SF Symbols characters in SF Pro, so the Mac needs Apple's fonts, which it has.
- **A pattern of ours:** `Patterns/Printer Row`, a local symbol made from a frame holding the kit's `Lists/Light/Rows/Default`.
  - Its 59 overrides pass straight through.
  - An instance filled with "Ender 3 Pro" and "Printing · 42%" rendered correctly.
  - The kit row's demo leading items (a delete control and a placeholder image) still show until hidden by overrides.
- **Renders:** in the scratchpad, `/private/tmp/claude-501/s/090711733181/scratchpad/sketch-poc/Screen test: Printers@2x.png` and `Patterns/Printer Row@2x.png`. They're private and not committed.
- The kit document stayed current throughout. Building inside an existing scratch document doesn't change focus; only creating a document does.

## Values that are public anyway
Checked in the HIG's own data (`developer.apple.com/tutorials/data/design/human-interface-guidelines/<page>.json`, 2026-12-14):

| Values | Public in the HIG? | Where to take them from |
|---|---|---|
| System colours: red to brown, 12 of them | **Yes:** RGB for Light, Dark and both Increased Contrast variants. They match the kit (Blue Light 0,136,255 = `#0088ff`; Dark 0,145,255) | Cite the HIG (Color) |
| System grays 1 to 6 | **Yes**, with the same four variants (24 values) | Cite the HIG |
| Labels, fills, backgrounds, separators | **Names and uses only**, no values | The iOS SDK: name the dynamic colour in tokens (`label`, `secondarySystemFill`…); if a value is needed, read it from `UIColor.resolvedColor(with:)` in the Simulator |
| Dynamic Type: every style's weight, size and leading at every size, xSmall to AX5 | **Yes**, full tables. The page also points to Apple Design Resources for downloadable tables; don't use those | Cite the HIG (Typography) |
| Minimum text sizes (17 pt default, 11 pt minimum on iOS) | **Yes** | Cite the HIG |
| Device sizes, safe areas, layout margins | Not found in the Layout data (its change log mentions device specifications; the table may live elsewhere) (unverified) | The Simulator: safe-area insets and size classes of the real devices |
| Component metrics: bar heights, button heights and radii, row heights | **No** | The Simulator: render the real SwiftUI component and measure it. That's the SDK's output, not the design resources. Better still, don't record them: SwiftUI draws them |

- **Rule:** a value in forge cites the HIG, or the SDK reading it came from. It's never measured from the kit.
- In practice the app needs few of Apple's values at all. SwiftUI uses system colours and text styles by name, so tokens hold the names, our own brand values, and the semantic map between them.

## Answers
### 1. What it can and can't do
See the table and the two tests.
- **It can:**
  - read everything in the kit;
  - place and override real symbols in our own document;
  - make our own symbols from kit parts;
  - theme them through our own colour variables;
  - render one layer exactly.
- **It can't, or shouldn't:**
  - work without the app running;
  - write files other than exports;
  - run safely in parallel without explicit document IDs;
  - do big jobs quickly: one small script per change is the guide's rule.

### 2. 0a, the base
**0a changes shape. The Native layer is Apple's kit itself, used in Sketch, not our web copy of it.**
- **Goes away:**
  - recreating Apple's components as web code (`design/systems/ios/native/`);
  - Apple's renders beside our copies;
  - measuring component metrics from the kit;
  - `ios-*` token values extracted from the kit.
- **Stays, with a new job:**
  - `apple_kit.py` becomes an **inventory**: the kit's symbol names and families, which symbols take the tint, which overrides carry text, glyphs and colour. It's run on the Mac, and its output stays private (`build/`).
  - What's committed is our own mapping: kit family → SwiftUI API, and which override carries which role. Committing those names is a small residual question (see "Open questions").
- **New:**
  - `tools/design/sketch/`: small scripts sent through the MCP, or as a Sketch plugin, that set up a working document. It adds our colour variables and text styles from forge's tokens, and our pattern symbols from their specs.
  - The rules: explicit document IDs, never save Apple's kit, Sketch working files only in the private iCloud design folder.
- **The checks:**
  - every SwiftUI mapping type-checks against the iOS 27.2 SDK (unchanged);
  - token values cite the HIG or the SDK;
  - no kit-derived values or renders in git.
- `sketchtool` stays useful for headless exports, but the MCP becomes the main tool. Building and checking need the live document.

### 3. Phase 2, the theme
**Yes, and it becomes simple: the theme is our colour variables and overrides in Sketch, generated from forge's tokens.**
- A script adds `Thingforge/<Light or Dark>/Accent`, on-accent, surfaces and the product colours (printer states, heat scale) as swatches.
- It links the tinted fills and texts of every kit instance and pattern to them, tested with the button.
- The output is exact: Apple's real components in Thingforge's colours, Light and Dark.
- **Never re-point a copy of the kit.**
  - That modifies the resources (§2D).
  - The kit has no tint swatch, so changing `8 Blue` turns every blue thing orange.
  - 89 text layers carry the blue as a raw colour.
- **With D-63:** forge stays the only source of values; Sketch is a private surface built from them.

### 4. Phase 1, design rounds
**Sketch with Apple's kit, driven by Claude Code, becomes where iOS mock-ups happen.** Compared with Claude Design on our web copies:

| | Sketch with Apple's kit, through the MCP | Claude Design with our web copies |
|---|---|---|
| Apple's licence | **The use it describes:** mock-ups of an Apple-platform app | The web copies look like derivative works (§2C, §2D). On hold |
| Exactness | Apple's own drawing | Only as good as our copies |
| Speed for Alex | Slower: about 10 to 20 minutes of Claude's time per finished screen. Alex can also drag things in Sketch himself | Fast and conversational; prototypes play |
| Claude Code's check | Strong. Walk the document: every layer is a kit instance or one of our patterns, every colour one of our swatches, every text a kit text style | Strong (mounted components, token values) |
| Record in git | Our screen spec (JSON: the frame, each element's kit symbol or pattern name, its text, colour roles and visibility) and the script that builds the Sketch document from it. A reader script turns Alex's hand edits back into the spec | The canvas source |
| Renders and contact sheets | Private by default. §2A allows depictions of mock-ups, but a public repo is distribution, so committing them is Alex's call | In git |
| Sharing | Alex alone needs nothing more; others need a Workspace ($12 to $24 a month) | Owner-only in Claude |
| Prototypes | Sketch's prototyping (flows, hotspots) works through the MCP (untested) | Plays in Claude Design |
| Android and the web | No. Apple's licence and the kit are iOS only | Yes |

**What's left for Claude Design:**
- Android and the web: Material's components are open source, so web copies there are fine (check D-23 then);
- brand, marketing and pitch work;
- quick platform-neutral explorations before a round (wireframes with no Apple parts).

**What's left for our web components:** nothing for iOS. Patterns become:
- platform-neutral specs in `design/components/` (ours, in git);
- SwiftUI recipes (ours, in git);
- Sketch symbols generated on the Mac (private).

### 5. What it means for the plan
- **Gets simpler or goes away:**
  - `design/systems/ios/native/` and its web copies;
  - Apple renders beside copies;
  - the publish step to a Claude design system for iOS;
  - the licence hold on 0a, since nothing kit-derived is committed;
  - the themed-check problem, because themed renders are exact.
- **Gets added:**
  - `tools/design/sketch/` (set-up, build-from-spec, read-back and check scripts);
  - the screen-spec format, with a JSON Schema in `spec/`, like our other file formats (D-29);
  - the kit-family → SwiftUI mapping;
  - Sketch rules in every design brief;
  - an hour of Alex's time to try one round in Sketch before committing to it.
- **Risks:**
  - Claude's speed in Sketch: mitigate with a pattern library, so screens are a few big symbols, not dozens of rows.
  - One Sketch shared by every session: one design session at a time, explicit document IDs.
  - A Sketch update changing the API: log `sketch.version` in every script.
  - The record splitting from git if Alex edits by hand: the read-back script and a check that the spec and the document agree.
  - Apple changing the licence or the kit: the iOS 28 kit is a new library, and specs name symbols, so a rename shows up in the check.

## Recommendation
**C: Sketch with Apple's real kit is where iOS mock-ups happen. Claude Code builds and checks them through the MCP, from specs kept in forge.**
- **0a:**
  - the inventory script;
  - the kit-family → SwiftUI mapping;
  - tokens citing the HIG or the SDK;
  - the Sketch set-up script (our swatches, text styles, rules).

  There are no web copies of Apple's components.
- **0b:**
  - patterns as specs and SwiftUI recipes in forge;
  - generated as Sketch symbols from kit parts on the Mac.
- **Phase 1:** rounds are screen specs in forge-ios, built and checked in Sketch, with renders kept private unless Alex decides otherwise.
- **Phase 2:** the theme as our swatches and overrides, generated from tokens.
- **Claude Design:** Android, the web, brand and marketing, and neutral wireframes.

**Try it first:** before the plan is rewritten, one small round in Sketch:
- the Printers tab root and one sheet, Light and Dark, with two patterns;
- timed;
- Alex reviews the result in Sketch.

If it's too slow or awkward, there's a fallback: a clean-room web kit, written from the HIG and the Simulator, never the kit, with Claude Design as before. That is still a licence judgement, but a much weaker case than copies measured from the kit.

**Edits for the orchestrator:**
- **`00-phase-0.md`:**
  - *Goal and "Where everything lives":* Native is Apple's kit in Sketch, used as it is.
    - Drop the `design/systems/ios/native/` row.
    - Add rows for `tools/design/sketch/` (in git), screen specs (in git, forge-ios `docs/mockups/`), Sketch working files (not in git; the iCloud design folder) and renders (not in git unless Alex decides).
  - *"How Claude Design and Claude Code work in tandem":* becomes "How Claude Code designs in Sketch".
    - Claude Code sets up the working document from forge, builds screens from specs, checks every layer, and copies the spec into forge-ios.
    - Claude Design keeps Android, the web, brand and neutral wireframes.
  - *0a steps 1, 3, 6 and 7:*
    - the kit pack becomes an inventory, and the values come from the HIG or the SDK;
    - Build becomes the Sketch set-up script plus the SwiftUI mapping;
    - the checks drop "beside Apple's render" and add "no kit-derived values or renders in git";
    - Publish becomes "set up the working document".
  - *0b:* each pattern is a spec, a SwiftUI recipe and a generated Sketch symbol.
  - *The phases table:* Phase 1 in Sketch; Phase 2 as swatches and overrides.
  - Add a "try one round first" step before Phase 1.
- **D-63:**
  - *Decision:* "Native is the platform's own kit, used in its own tool under its licence (Sketch for iOS), never copied into our code. Patterns, tokens, specs and screen specs are ours and live in the repos. Sketch documents are private working files built from them."
  - *Alternatives:* add "web copies of Apple's components (blocked by the licence, §2C and §2D)" and "a clean-room web kit (the fallback)".
  - *Consequences:* the mockup tools copy screen specs, not canvases. The design-system publish is for Android and the web only.

## Open questions for Alex
1. **Try one round in Sketch first?** About an hour of your review: the Printers tab and one sheet, built and timed.
2. **Contact sheets in git?** The licence allows depictions of mock-ups. A public repo is distribution, so keep them private (the default), or commit them with Apple's notice?
3. **Kit symbol names in git:** the SwiftUI mapping and the screen specs name Apple's symbols (`Lists/Light/Rows/Default`). Names aren't artwork, but if you'd rather be strict, specs can name our roles and the mapping to symbol names stays private.
4. **Keep one of the two Sketch connections?** The desktop extension and the plugin are the same server. The plugin brings the skills, so the extension can be turned off.
5. **Which kit:** the library Sketch keeps up to date, or a pinned file? The library is simplest; the lock records its version.
6. **Workspace:** do you want anyone else to see Sketch documents? Only then does Sketch's subscription matter. The MCP is free in every plan.
