# Sketch's MCP server: does it fit Thingforge's design flow?

**Status:** Finished research, for the orchestrator to fold into the polish plan and D-63 · **Updated:** 2026-12-14

_Researched 2026-12-14 ([h3ckman/forge#136](https://github.com/h3ckman/forge/issues/136)), tested against Apple's iOS 27 UI Kit 27.1.3 open in Sketch 2026.4.2 (JavaScript API 2.0.0). Prices, versions and APIs change; re-check before relying on it. Refresh in place and update this date. (unverified) marks single-source claims._

## TL;DR
- **It works, and it's exact.** Through the MCP, Claude Code reads every symbol, override, colour variable (swatch) and text and layer style in the kit, places real kit symbols in its own document, sets their overrides, links them to our own colour variables, and renders exactly one layer at any scale. All of it was tested here, not just read in the docs.
- **For 0a it's neutral.** The kit's JSON plus `sketchtool` already give exact values and renders, headless and repeatable. The MCP needs the app open, runs on Sketch's main thread, and shares one "current document" between sessions. Keep 0a as it is.
- **For Phase 2 it simplifies the hardest check.** It can render real iOS components in Thingforge's colours, so the web copies' themed look can be checked against Apple's own drawing. Make those renders by **overrides in our own scratch document**, never by editing a copy of Apple's kit.
- **For Phase 1 it would complicate things.** As a design surface beside or instead of Claude Design, it's exact but slow to drive. Its files can't go in git, it can't be used for Android or the web, and it would undo the D-63 flow Alex chose today.
- **Recommendation: A, plus one narrow piece of B.** Use it for measurements and renders now. In Phase 2, add a themed reference board made by overrides. Not C. The one thing that could change this is the Apple licence question (see "Open questions").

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

## Answers
### 1. What it can and can't do
See the table.
- **It can:**
  - read everything in the kit;
  - place and override real symbols in our own document;
  - theme them through our own colour variables;
  - render one layer exactly.
- **It can't, or shouldn't:**
  - work without the app running;
  - write files other than exports;
  - run safely in parallel without explicit document IDs;
  - do big jobs quickly, since one small script per change is the guide's rule.

### 2. 0a, the base
**Neutral. Keep 0a on the kit's JSON and `sketchtool`.**
- The JSON already holds every value the MCP returns: frames, stacks, swatch bindings, styles. `sketchtool` renders frames headless in seconds. Both are repeatable from a script, need no app state, and can't disturb another session.
- **Where the MCP adds something:**
  - an instance's resolved look after overrides and smart layout, which the JSON leaves to the reader;
  - a quick readable outline (`get_layer_tree_summary`) when a session needs to understand a component before writing its script.

  Both are conveniences for spot checks, not a reason to rebuild `apple_kit.py`.
- **Small changes for 0a** (recommend only; not sent to polish-0a):
  - record in the lock which kit file and which Sketch version produced the pack;
  - note in the kit script's README that the accent is the Blue swatch, with no tint swatch, and that Light and Dark are separate swatches;
  - if 0a uses the MCP at all, pass explicit document IDs.

### 3. Phase 2, the theme
**Yes, exact themed renders of real iOS components are possible, and repeatable by script. Make them by overrides in our own document, not by re-pointing a copy of the kit.**
- **Why overrides:**
  - **The licence.** Apple's licence allows the resources only for mock-ups of Apple-platform apps, and says they may not be modified or used to make derivative works. A private copy of the kit with its swatches re-pointed is a modified copy of the resources. A document of ours that places kit symbols and overrides their colours is what the kit is for: a mock-up.
  - **It's cleaner anyway.** The kit has no tint swatch, so re-pointing `8 Blue` would turn every blue thing orange, including the colour pickers and the System Colors page. 89 text layers carry the blue as a raw colour that wouldn't follow the swatch. Overrides target exactly the controls that take the accent.
- **How it would work:**
  - A small script of ours (`tools/design/sketch_theme.js`, or a Python wrapper that sends it) reads forge's tokens.
  - It creates a scratch document and adds our swatches (`Thingforge/<Light or Dark>/Accent`, on-accent, surfaces).
  - It places one instance of each kit control that takes the tint, Light and Dark, and links its tinted fills and texts to our swatches.
  - It exports @2x renders into `build/` (git-ignored).
  - The list of which kit symbols take the tint and which override carries it is our code, kept in forge with the other kit scripts. It's held back with `native/` if the licence decision says so.
- **What it's for:**
  - the Phase 2 check "each component beside Apple's render", in Thingforge's colours;
  - the accessibility board's contrast checks on real components.

  The renders are private and go only into the published, owner-only system, like 0a's.
- **With D-63:** this fits.
  - Forge stays the only source of values.
  - Sketch is a private, generated, throw-away surface, rebuilt from forge every time and never saved as a record.
  - Nothing Apple-derived is committed.

### 4. Phase 1, design rounds
**Not as a design surface, beside or instead of Claude Design.** Sketch is better on one point and worse on most:

| | Sketch, driven through the MCP | Claude Design with our published system |
|---|---|---|
| Exactness | Apple's own symbols: exact | Our web copies: as exact as 0a makes them, and checked against Apple's renders |
| Speed for Alex | Slow when Claude drives it: one small script per change, with a screenshot loop. A screen takes dozens of calls. Fast only if Alex designs by hand | Conversational: Alex asks for a screen and gets one; prototypes play |
| Claude Code's check | Strong: every layer is a kit instance or ours, every colour a swatch | Strong: every element is a mounted Native or Pattern component, every value a token (D-63) |
| Storage | The document holds Apple's artwork, so it can't go in git. Only a generator script could, and a round becomes "rerun the script" | The canvas source is our markup and goes in git as the round's record |
| Sharing | Needs a Workspace subscription | Owner-only in Claude; screenshots in the repo |
| Cost | Alex has the app. Sharing would add $12 to $24 a month | Already in use |
| Apple's licence | Exactly the allowed use: mock-ups for an Apple-platform app | Uses our own code; the public `native/` copies are the risk (polish-0a's note) |
| Android and the web | No: Apple's licence forbids it, and the kit is iOS only | Patterns and specs carry over (D-29) |

- **The one real advantage is the licence.** Designing with Apple's real symbols is the use Apple's licence allows. The web copies of Apple's components, if they must be public, are where the licence risk sits.
- If Alex decides `native/` can't be public and doesn't want a private repo, Sketch becomes the stronger candidate for iOS mock-ups. That is a decision for Alex, not a reason to change the plan today.

### 5. What it means for the plan
- **What gets simpler:**
  - Phase 2's themed check gets Apple's real components in our colours, instead of judging the themed web copies by eye.
  - Spot checks in 0a and 0b get a faster readout of a component's structure.
- **What goes away:** nothing. The web copies are still needed while Claude Design is the design surface.
- **What gets added:**
  - one theme-render script in Phase 2;
  - the Sketch MCP rules for every brief that might use it: explicit document IDs, never save Apple's kit, scratch documents only, renders private.
- **Risks:**
  - sessions colliding on Sketch's current document;
  - main-thread stalls on big reads;
  - a Sketch update changing the API (log `sketch.version` in every script);
  - drifting into "designing in Sketch", which would split the record away from git.

## Recommendation
**A, plus one narrow piece of B:**
- **Now:** a tool for measurements, spot checks and renders, used beside `sketchtool` and the kit's JSON, not instead of them.
- **Phase 2:** a themed reference board, generated from forge's tokens by overriding kit symbols in a throw-away document, for checking the themed system against Apple's drawing.
- **Not C:** Claude Design stays the design surface. Revisit only if the licence decision closes the public web copies.

**Edits for the orchestrator to make:**
- **`00-phase-0.md`:**
  - *0a, step 1 (the kit pack):* add "The lock records the kit file and the Sketch version it was read with. The kit's accent is the `8 Blue` swatch (no tint swatch); Light and Dark are separate swatches."
  - *0a, step 6 (checks):* add "Spot checks may use Sketch's MCP (read-only on the kit, explicit document IDs)."
  - *The phases table, Phase 2:* add "Themed reference renders: `tools/design/` places kit symbols in a throw-away Sketch document, overrides their tint and surfaces with forge's tokens, and exports private renders for the check (research `sketch-mcp.md`)."
  - *"Where everything lives":* add a row: "Sketch scratch documents (theme renders) | No | Generated on the Mac at check time, never saved."
- **D-63:**
  - *Alternatives:* add "Sketch as the design surface (its MCP drives Apple's real symbols): exact and within Apple's licence, but slow to drive, not storable in git, iOS only and a paid Workspace to share. Used instead as a private render tool (research `sketch-mcp.md`)."
  - *Apple's files and artwork:* add "Sketch documents built from the kit are mock-ups: never saved as a record, never committed. Themed renders come from overrides in our own document, never from a modified copy of the kit."

## Open questions for Alex
1. **Keep one of the two Sketch connections?** The desktop extension and the plugin are the same server. The plugin brings the skills, so the extension can be turned off.
2. **Which kit file is canonical:** the iCloud copy or the library download? They seem to match. Should 0a read the library copy, which Sketch keeps up to date, or keep a pinned file?
3. **If the licence closes the public `native/` copies:** a private repo for them, or move iOS mock-ups to Sketch (option C)? Option C keeps everything within Apple's licence, but costs speed, the git record and the Android path.
4. **Workspace:** is your Sketch a subscription or the Mac-only licence? This matters only if you'd want to share Sketch documents or use comments.
