# SCAD engine: what ScadBox shows, what the language demands, and what we can build on

_Researched 2026-12-18 ([h3ckman/forge-ios#375](https://github.com/h3ckman/forge-ios/issues/375)). Prices, versions and APIs change; re-check before relying on it. Refresh in place and update this date. (unverified) marks single-source claims. Feeds [`plans/scad-engine.md`](../plans/scad-engine.md)._

**How to read it:**
- Claims are marked **[v]** (verified at the link) or **[j]** (judgment).
- Alex's ScadBox screenshots are private, so they're described in words.
- No OpenSCAD source or test was read; one release-notes file in its repository was read as documentation.

## TL;DR
- **ScadBox runs `.scad` with its own engine,** very likely:
  - Swift code for the language;
  - C++ Manifold 3.5.5 with Clipper2 2.0.1 for geometry, not the Rust port;
  - Apple's font APIs for text.

  It was built in months with heavy AI help. Its "152 of 162" compatibility figure is for **its own samples**, not OpenSCAD's.
- **The language's traps are well documented:** last-assignment-wins hoisting, dynamic `$` variables, `use` rerunning a library's assignments, and the fragment formula. Sphere tessellation and some edge cases aren't documented, and must be measured black-box.
- **Permissive prior art exists:**
  - OpenRSCAD, a complete Rust engine under Apache-2.0 or MIT that says it's clean-room;
  - BelfrySCAD's MIT parsers and evaluators, by BOSL2's author;
  - an MIT tree-sitter grammar.

  BOSL2 is BSD-2-Clause, and its own tests are a usable conformance target.
- **The law and the store allow it:**
  - A language isn't protected in the EU, and copying a manual's wording is the real risk (*SAS v. WPL*).
  - Apple's license agreement allows downloaded interpreted code that doesn't change the app's purpose.
  - There's no JIT on iOS.
- **AI writes OpenSCAD well:** it's the strongest format in the only same-task benchmark. For small models, fine-tuning matters more than the language. Apple's adapters are likely closed on OS 27, and training data must be permissive or synthetic.

## 1. ScadBox
### What its pages say
| Page | What it says | Source |
|---|---|---|
| App Store | The Half Bakery Pty Ltd; 29.9 MB; Graphics & Design; English only; iOS and iPadOS 18, macOS 15 (M1 and later, "Designed for iPad"), visionOS 2, tvOS 18. In-app: Pro $29.99 a year, Lifetime $99. Privacy label: diagnostics, not linked to you. 1.0 on Dec 4 (no notes); 1.1 on Dec 7 (74 new samples, presets stored in designs, AR and USDZ, text on arcs and cylinders, "lower memory use and faster rendering", BOSL2 thread fixes); 1.2 on Dec 10 (a font picker "with same-width substitutes for missing fonts", open in a slicer, multi-color export free, "closer OpenSCAD matching"); 1.3 on Dec 11 (BOSL2 installable to "render on-device", tour fixes) | [v](https://apps.apple.com/us/app/scadbox/id6836660087) |
| Home | "its own built-in engine, so you don't need OpenSCAD installed"; "not made by or affiliated with the OpenSCAD project". Free: editor, 3D view, Customizer, STL, 20 agent calls a day. The Mac App Store version is "coming soon" | [v](https://scadbox.com/) |
| compare | "152 of the 162 samples came out the same in both, to within 0.1% of their volume and 0.5% of their surface"; the samples are **ScadBox's own** ("All 162 ScadBox samples, one after another"). "All 1,025 of BOSL2's own tests (November 2026) give the same results". The 10 misses aren't explained | [v](https://scadbox.com/compare.html) |
| compare: speed | Measured on an Apple M5 Max with macOS 27.2, against OpenSCAD 2026.10.11 with Manifold, from the command line to a finished mesh with start-up included, best of three. All 162 samples 33.8 s against 15.4 s (2.2×); BOSL2 threaded rod 0.26 s against 0.11 s; two gears 0.26 s against 0.12 s; rounded box 0.20 s against 0.09 s; a 643,200-triangle surface 1.80 s against 0.70 s; 3,600 holes 1.70 s against 0.91 s. The kernel is never named | [v](https://scadbox.com/compare.html) |
| help | Import STL, 3MF, OBJ, OFF, AMF (with Pro, simple shapes become code). Export 3MF per filament, STL, OBJ, SVG, DXF, an assembly PDF. Preview works like OpenSCAD's F5, with `#` and `%`. Agent edits stay read-only until the agent is quiet for 5 minutes | [v](https://scadbox.com/help/) |
| mac | macOS 15 on Apple silicon. Can't yet import SVG, DXF or AMF, run `roof()`, or export AMF, WRL or 2D PDF (help lists AMF import, so the two disagree). Text uses installed fonts, so Liberation Sans designs "may look slightly different". Print-time estimates come from installed desktop slicers | [v](https://scadbox.com/mac.html) |
| iphone | iOS 18: "It has its own renderer built in"; Preview and Render, curve quality, Save to Code. Says MCP and Print Check are on the Mac; Alex's 1.3 shows Print Check on the iPhone, so the page is stale | [v](https://scadbox.com/iphone.html) |
| tv, vision | Apple TV is a viewer ("Nothing is saved"); designs arrive over the local network. Vision Pro shows real size in a room, with no code editing | [v](https://scadbox.com/tv.html), [v](https://scadbox.com/vision.html) |
| mcp | "63 tools… all running on your Mac"; 13 skills. The agent launches a helper in the app bundle that "reaches ScadBox through a private connection"; "Nothing listens on your network". Mac only. Older index copies said 38 tools | [v](https://scadbox.com/mcp.html) |
| privacy | "collects no personal data". It goes online only to fetch BOSL2 "from GitHub", open links and make purchases | [v](https://scadbox.com/privacy.html) |
| guides | BOSL2 is a pinned release (2.0.788) checked against a SHA-256 built into the app. Presets are trailing comments holding only changed values (formerly a sidecar `.scadbox` file usable with `openscad -p`). An `(estimate)` marker on a setting shows a badge. "Check All Values" renders every slider at its minimum and maximum. Print Check flags supports over 45°, floods the air from outside to find trapped spaces, and wants 0.8 mm walls for a 0.4 mm nozzle | [v](https://scadbox.com/guides/) |
| The maker | The Half Bakery is a new brand of an established indie studio: "agentic coding is what finally lets us ship them" (June 2026) | [v](https://crunchybagel.com/introducing-afolio/) |
| TestFlight, Reddit | TestFlight is open ("an SCAD editor and renderer and provides a powerful MCP"). The Reddit post couldn't be fetched | [v](https://testflight.apple.com/join/xgajjGqK); Reddit unverified |

### Alex's screenshots
43 shots, `IMG_0937`–`IMG_0980`, version 1.3 build 156.
- **Home:**
  - New Design, Open from Files, and My Designs, in iCloud Drive › ScadBox, on all devices.
  - Highlights, and search.
  - About 160 samples in categories, read-only until you choose Make a Copy: Mechanisms 18, How It Works 19, Science & Nature 6, Home & Desk 37, Furniture 4, Electronics 10, Toys & Games 24, Art & Math 11, Buildings 10…
  - An empty new design shows a warning thumbnail.
- **The design screen:**
  - a 3D and code switch;
  - Customize, Code and More;
  - an animation bar: play, scrub, speed, length and frame rate ("1x · 2.5s · 24fps", or "12s · 12fps" on another sample);
  - view presets (3D, Front, Right, Top) and an axis gizmo;
  - a status pill with the bounding box and the render time.
- **The Customizer:** each group is a section header, and each setting's description is its label.
  - Widgets:
    - text fields;
    - checkmark lists for labeled dropdowns, written in the file as `[10:10 (a clean repeat), 10.5:10.5 (B-DNA in solution)]`;
    - segmented controls for up to three options;
    - sliders with a number;
    - number fields;
    - switches.
  - **Hex color strings get a color well,** the hex value, and a "Named colors" menu: the closest SVG names first, then families (Reds, Oranges…).
  - The bottom bar: Reset; Presets (Save as Preset, a **Contact Sheet** rendering every preset on a page, the presets); and **Save to Code**, which writes values back into the source.
  - A "Sample" badge marks read-only samples.
- **The code editor:**
  - line numbers and soft wrap;
  - highlighting: comments italic gray, strings green, numbers orange;
  - a keyboard row of `⇥ { } [ ] ( ) ; = " #` and a dismiss key.
  - In Settings, *Format as You Type* indents and tidies each line on Return, `;` or `}`, "the same as Format Code".
- **Panels:**
  - Code, Customize, Model (a mini viewport over the code), Print Check and Console are floating, draggable, collapsible panels on the iPhone, with *Arrange Windows*.
  - In code mode, the model becomes a floating panel over the code.
- **More menu:**
  - Show Console;
  - Show Print Check;
  - Backdrop (the design's own, None, Day, Overcast, Dusk, Night, Custom…);
  - Make a Copy;
  - Save to Files;
  - View in AR (the system's AR Quick Look, AR and Object views, in color);
  - Share (Code, 3MF in Color, STL, USDZ for AR, Send to Apple TV);
  - Export Tour Video (Pro);
  - Arrange Windows;
  - Take a Tour.
- **Print Check:**
  - "Checked the print layout": a model of 248 × 225 × 34 mm "on a 256 × 256 mm bed, 256 mm tall";
  - about 0.2 cm³ of supports;
  - "No narrow necks between layers";
  - "Already the best way up";
  - "254.7 cm³, about 316 g printed solid".
- **Libraries,** with: "Each one is downloaded only when you install it, and kept on this iPhone for your designs' include and use lines":

  | Library | Version | License | Size |
  |---|---|---|---|
  | BOSL2 (recommended, used as `include <BOSL2/std.scad>`) | 2.0.788 | BSD-2-Clause | about 8 MB |
  | Gridfinity Rebuilt | 2.0.0 | MIT | about 7 MB |
  | Round-Anything | 1.0.4 | MIT | about 2 MB |
  | NopSCADlib | 21.43.1 | **GPL-3.0** | about 30 MB |
  | threads.scad | 2021.12.01 | CC0-1.0 | about 3 MB |
  | MCAD | 2026.11 | **LGPL-2.1** | under 1 MB |

- **Acknowledgements:** six components (§1.4), and a footer: "BOSL2 and the other libraries ScadBox can download, and the fonts it uses, aren't part of ScadBox: they come with their own licenses."
- **Pro:**
  - $29.99 a year with a week's trial.
  - It adds animating your own designs, tour videos, Vision Pro room view, and, on the Mac, Print Check, measuring, section, templates and unlimited agent calls.
  - One purchase covers every device.
- **iPhone Storage:** 28.9 MB of app, and 53.2 MB of documents and data.
- **Render times shown on Alex's iPhone** (model not recorded):

  | Sample | Render time |
  |---|---|
  | DNA helix with base letters | 81 ms |
  | Earth cross-section with about 30 text labels | 224 ms |
  | A 3 m LEGO-style winter village | 1,198 ms |
  | A burr puzzle | 35 ms, 16 ms after a size change, 37 ms taken apart, 31 ms keyed out |

### How it's likely built [j]
1. **Geometry is C++ Manifold.** "Manifold 3.5.5" and "Clipper2 2.0.1" are upstream's C++ releases:
   - v3.5.5 shipped 2026-11-13 and fetches Clipper2 at a commit whose version is 2.0.1 [v, [releases](https://github.com/elalish/manifold/releases), [deps](https://raw.githubusercontent.com/elalish/manifold/v3.5.5/cmake/manifoldDeps.cmake)].
   - The pure-Rust port is 0.19.9 and tracks 3.5.4; `clipper2-rust`'s own 2.0.1 tracks C++ 3.0.0 [v, [crates.io](https://crates.io/crates/manifold-rust)].
   - tomasf/manifold-swift 1.2.1 (MIT, Swift C++ interop) bundles v3.5.5, so it's a likely route; vendoring is the other [v, [repo](https://github.com/tomasf/manifold-swift)].
2. **The language engine is its own code, very likely Swift.** No parser or interpreter library is listed. The Acknowledgements look generated from SwiftPM's resolved packages: four of the six are exactly the MCP Swift SDK's library dependencies (§1.4), each at the newest version before 25 Nov 2026.
3. **Text uses Apple's font APIs.** No FreeType or HarfBuzz is listed; the app uses the Mac's installed fonts, and 1.2 added same-width substitutes.
4. **One engine is shared by the app, a command-line tool and the MCP helper,** which reaches the app over a private local connection. Print Check analyzes the mesh (flood fill, wall thickness, orientation); slicing is left to desktop slicers.
5. **It was built in months, with heavy AI help:**
   - the brand appeared in June 2026, and 1.0 shipped on Dec 4;
   - four releases came in eight days, about 160 samples and 63 MCP tools;
   - the maker's own words credit "agentic coding".

   Its conformance suite is its own samples plus BOSL2's tests.
6. **Nothing in it needs a JIT;** an interpreter runs on tvOS and visionOS just as well. The 2.2× includes OpenSCAD's start-up, so much of the gain may be start-up rather than geometry.

### Its six components
**The four Swift entries are one dependency tree** [v, [Package.swift](https://raw.githubusercontent.com/modelcontextprotocol/swift-sdk/0.12.1/Package.swift)]:
- At 0.12.1 the MCP Swift SDK's `MCP` library depends on swift-system (`from: 1.0.0`), swift-log (`from: 1.5.0`) and mattt/eventsource (`from: 1.1.0`, Apple platforms only).
- swift-nio serves only its conformance executables.
- The SDK's own `Package.resolved` pins older versions.

So the listed versions come from ScadBox's own resolve. Each next release missed it: EventSource 1.6.1 (Nov 25), swift-log 1.18.0 (Dec 9), swift-system 1.9.1 (Dec 10), the SDK's 1.0.0 (Dec 16).

The component table, with what each means for us, is in the plan, §7.

## 2. `marble-run.scad`: what it needs
ScadBox's sample, 259 lines, with no license line (it's ScadBox's file; Australian spelling). It builds stackable marble-run blocks, a base with a catch cup, an assembled or print layout, a cutaway, and a marble animated with `$t`.
- **Syntax:**
  - line and block comments;
  - assignments at the top level, in module bodies, and inside a `for` body (`newest = …`);
  - `function` and `module` with defaults that read globals (`module pegs(h = peg_h, d = peg_dia)`);
  - `if`/`else` statements, and `?:`;
  - `let(d = …)` in a function;
  - list comprehensions with `for` and `each`, and a negative-step range (`[blocks - 1 : -1 : 0]`);
  - a two-variable `for (x = [...], y = [...])`;
  - `hull()` over a `for`;
  - nested lists, mixed-type lists, and indexing (`steps[i][2]`, `run_path[0][0]`, `p[len(p) - 1]`);
  - vector `+`, `-`, vector × scalar, and unary minus on a vector (`-steps[i][2] * explode`);
  - string equality (`part == "all"`), booleans, named arguments;
  - `$fn` as a global and as a named argument (`$fn = peg_fn`, `$fn = marble_fn`);
  - `$t`.
- **Recursion:** `path_time` is not tail-recursive (`stretch(p, i) + path_time(p, i + 1)`); `walk` is tail-recursive inside `?:`. Depths are tiny.
- **Built-in functions:** `max`, `min`, `tan`, `cos`, `concat`, `len`, `norm`, `abs`, `floor`.
- **Built-in modules:**
  - `cube([x, y, z])` and `sphere(r = …)`;
  - `cylinder` with `d`/`h`, `r`/`h`, `r1`/`r2`/`h` and `d1`/`d2 = 0`/`h` (a cone to a point);
  - `translate`, `rotate(scalar)`, `color("#rrggbb")`;
  - `union`, `difference`, `hull`;
  - `echo(block = …, channel_drop = …, stack_height = …)`.
- **The Customizer:**
  - groups `/* [Marble] */`, `[Blocks]`, `[Fit]`, `[Parts]`, `[Colours]` and `[Hidden]`, with descriptions on the line above;
  - sliders `[10:1:22]`, `[0.5:0.25:3]`, `[50:5:90]`, `[0:0.025:1]`, `[0:1:5]`;
  - dropdowns `[all, base, block]` and `[print, assembled]`;
  - a checkbox (`cutaway`);
  - six hex color strings.
- **Colors:** parts are colored. The cutaway's **cutter** is colored like its block, so the cut faces show that color. That only works if a difference keeps the cutter's color on the faces it makes, as OpenSCAD's Manifold back end is understood to do [j: confirm black-box].
- **Animation:** `$t` drives only `marble_at` (a walk along a path, eased on the way back).
- **ScadBox's extensions, inside block comments** (OpenSCAD ignores them):
  - tours "Down the Run" and "Stacking Up", with `values(…)`, `look(from, at, hold | seconds)`, `caption(text, seconds)`, `wait(s)`, `play(over)` and `set(name, value, over)`;
  - presets "Cutaway" and "Four-Block Tower".
- **Not needed:** `children()`, `include`/`use`, text, 2D shapes, extrusions, `minkowski`, `polyhedron`, `import`, function literals.

## 3. The language
### What an engine is made of
1. **A lexer and parser** that recover from errors and keep source spans and comments: the Customizer and a formatter need them. The output is an AST.
2. **A resolver** that binds names and hoists assignments (the last one wins, at the first one's place).
3. **An evaluator:**
   - values: undef, booleans, numbers, strings, vectors, ranges, function literals;
   - lexical scopes, and dynamic `$` variables;
   - functions and closures;
   - modules and `children()`;
   - list comprehensions;
   - `include` and `use`;
   - recursion, with tail calls;
   - `assert` and `echo`;
   - warnings with locations.
4. **The built-ins:** about 60 functions and 40 modules. The [cheat sheet](https://openscad.org/cheatsheet/) (CC-BY, Peter Uithoven) lists them [v]:
   - modules: `circle square polygon text import projection sphere cube cylinder polyhedron linear_extrude rotate_extrude surface translate rotate scale resize mirror multmatrix color offset hull minkowski union difference intersection for intersection_for if let echo render children assert`;
   - functions: `concat lookup str chr ord search version version_num parent_module abs sign sin cos tan acos asin atan atan2 floor round ceil ln len log pow sqrt exp rands min max norm cross is_undef is_bool is_num is_string is_list is_function`;
   - special variables: `$fa $fs $fn $t $vpr $vpt $vpd $vpf $children $preview`.
5. **A geometry back end:** CSG; 2D with `offset` and `hull`; extrusions; `minkowski`; `polyhedron`; `text`; `import`; `surface`; `projection`.
6. **Around them:** a geometry cache keyed by subtree, the Customizer's comment format, errors with locations, and `$t` animation.

### Semantics that are easy to get wrong
From the [OpenSCAD User Manual](https://en.wikibooks.org/wiki/OpenSCAD_User_Manual), CC BY-SA 4.0; restated here, not copied [v unless marked].

| Semantic | The rule | Page |
|---|---|---|
| Assignment | Only the last assignment in a scope counts, applied at the first one's place, with a warning. `-D` puts its value at the end. Overriding an included variable acts at its original place and suppresses the warning | [General](https://en.wikibooks.org/wiki/OpenSCAD_User_Manual/General), [Include](https://en.wikibooks.org/wiki/OpenSCAD_User_Manual/Include_Statement) |
| Scopes | The braces of an operator's children make a scope, but an anonymous `{}` doesn't. `if` confines its assignments; each `for` pass has its own scope; nothing leaks outward. Modules may hold local functions and modules; function literals capture their lexical scope. The manual never states a general lexical-versus-caller rule | [General](https://en.wikibooks.org/wiki/OpenSCAD_User_Manual/General), [Functions](https://en.wikibooks.org/wiki/OpenSCAD_User_Manual/User-Defined_Functions_and_Modules) |
| `$` variables | Dynamic: their value passes from the calling scope to everything called, directly or not. Passing one as a named argument is shown only on built-ins (`circle(1, $fn = 12)`) [j: observe user modules] | [Other features](https://en.wikibooks.org/wiki/OpenSCAD_User_Manual/Other_Language_Features) |
| Fragments | `$fa` defaults to 12 (at least 0.01), `$fs` to 2, `$fn` to 0. With `$fn` > 0 the count is `$fn`, at least 3; otherwise `ceil(max(min(360/$fa, r·2π/$fs), 5))`. A circle is an inscribed polygon with one corner on +X; a cone uses its larger radius. **How `sphere` places its rings is not described** | same, [Primitive solids](https://en.wikibooks.org/wiki/OpenSCAD_User_Manual/Primitive_Solids) |
| `include` and `use` | `include` acts as if the text were pasted in. `use` imports functions and modules only, but **runs the used file's top-level assignments on every call into it** (the manual calls this controversial). Search: the file's folder, then the installation's library folder, then `OPENSCADPATH` | [Include](https://en.wikibooks.org/wiki/OpenSCAD_User_Manual/Include_Statement) |
| `undef` | An unassigned name warns and gives `undef`; arithmetic with `undef` gives `undef`; comparisons with it are false except `undef == undef`; `x == undef` warns. No full list of warnings versus errors exists | [General](https://en.wikibooks.org/wiki/OpenSCAD_User_Manual/General) |
| Arguments | Defaults exist; parameter names are local; `cylinder`'s `r`, `d`, `d1`, `d2` must be named. Where defaults are evaluated, and extra or missing arguments, aren't covered [observe] | [Functions](https://en.wikibooks.org/wiki/OpenSCAD_User_Manual/User-Defined_Functions_and_Modules) |
| Recursion | "A few thousand" frames; tail recursion in `?:` runs to a million; modules have none. **The pages disagree:** an error, or `undef` at the limit | [Functions](https://en.wikibooks.org/wiki/OpenSCAD_User_Manual/User-Defined_Functions_and_Modules), [Iterators](https://en.wikibooks.org/wiki/OpenSCAD_User_Manual/Conditional_and_Iterator_Functions) |
| Ranges | `[start:end]` and `[start:step:end]` are inclusive and aren't vectors; inexact float steps may gain or lose an element. Start > end without a step warns and swaps (2021.01); with step 1 it's empty | [General](https://en.wikibooks.org/wiki/OpenSCAD_User_Manual/General) |
| Comprehensions | `for`, nested and C-style `for`, `each`, `if`/`else` and `let` (2019.05). `let` is sequential; `else` binds to the nearest `if`; nested `for` flattens unless bracketed | [List comprehensions](https://en.wikibooks.org/wiki/OpenSCAD_User_Manual/List_Comprehensions) |
| `for` | Several variables nest; `for` makes an implicit union; `intersection_for` makes an intersection | [Iterators](https://en.wikibooks.org/wiki/OpenSCAD_User_Manual/Conditional_and_Iterator_Functions) |
| `children()` | Indexed by number, range or vector; a sub-scope counts as one child; `echo()`, `children()` and empty blocks (including `if`s) count toward `$children` | [Functions](https://en.wikibooks.org/wiki/OpenSCAD_User_Manual/User-Defined_Functions_and_Modules) |
| Expressions | `let` is sequential; `assert` stops generation with an error; `echo` in an expression prints before the expression is evaluated; function literals need 2021.01 | [Other features](https://en.wikibooks.org/wiki/OpenSCAD_User_Manual/Other_Language_Features) |
| Vectors | `+` and `-` on unequal lengths give the shorter length; a mismatched dot or matrix product is `undef`; `.x .y .z` name the first three. Out-of-range indexing appears only in an example (`undef`) | [Operators](https://en.wikibooks.org/wiki/OpenSCAD_User_Manual/Mathematical_Operators) |
| Truth | False: `false`, `0`, `-0`, `""`, `[]`, `undef`. True: everything else, including `[false]` and NaN | [General](https://en.wikibooks.org/wiki/OpenSCAD_User_Manual/General) |
| `rotate` | A scalar turns about Z; a vector turns about X, then Y, then Z; with a vector `a`, `v` is ignored | [Transformations](https://en.wikibooks.org/wiki/OpenSCAD_User_Manual/Transformations) |
| `color` | SVG names (case-insensitive) and "transparent"; `#rgb`, `#rgba`, `#rrggbb`, `#rrggbbaa` (2019.05); `alpha` overrides the hex alpha; vectors take components from 0 to 1 | [Transformations](https://en.wikibooks.org/wiki/OpenSCAD_User_Manual/Transformations) |
| Animation and view | `$t` runs from 0 to 1 − 1/steps. `$preview` is true in preview. `$vpr`, `$vpt`, `$vpd`, `$vpf` act only at the main file's top level. `$parent_modules` counts the instantiation stack | [Other features](https://en.wikibooks.org/wiki/OpenSCAD_User_Manual/Other_Language_Features) |
| `echo` | `ECHO: name = value`; numbers to a few significant digits (an example prints `1000002` as `1e+06`); `inf`, `nan`; `0` and `-0` print differently; ranges as `[0: 1: 10]` | [Other features](https://en.wikibooks.org/wiki/OpenSCAD_User_Manual/Other_Language_Features) |
| Extrusions | With no angle, `rotate_extrude` starts on −X (180°); with an angle, at 0°. A profile crossing the axis is ignored with a warning. `linear_extrude`'s twist is left-handed. Polyhedron faces go clockwise seen from outside | [Extrusion](https://en.wikibooks.org/wiki/OpenSCAD_User_Manual/2D_to_3D_Extrusion), [Primitive solids](https://en.wikibooks.org/wiki/OpenSCAD_User_Manual/Primitive_Solids) |
| Not in the manual | Mixing 2D and 3D; the top-level implicit union; lazy union (only a CLI flag); argument edge cases; sphere rings [v: absent] | Black-box (§6) |

Two manual pages look vandalized: the `surface` example and the `?:` section. Treat both with care.

### The Customizer's format
Source: the [manual](https://en.wikibooks.org/wiki/OpenSCAD_User_Manual/Customizer) [v].
- **Which assignments:** only the main file's simple literals (a string, number or boolean, or up to four numbers), and only before the first `{`. A module without braces doesn't stop the list. Expressions are excluded.
- **Descriptions and tabs:**
  - The comment on the line directly above, at the margin, is the description.
  - `/* [Tab] */` makes a tab; parameters outside one go in "parameters".
  - `[Global]` shows on every tab; `[Hidden]` never shows, and can appear more than once.
- **Widgets:**
  - dropdowns `[0, 1, 2]` and `[foo, bar]`, labeled `[10:S, 20:M]`;
  - sliders `[50]` (maximum only), `[10:100]` and `[0:5:100]`;
  - a checkbox for a boolean;
  - a spin box with a step comment (`// .5`);
  - a text box with a maximum length (`//8`);
  - vectors of up to four.
- **Parameter sets:** `{"parameterSets": {"Name": {"var": "value"}}, "fileFormatVersion": "1"}`. Every value is a string; a set changes only the variables it lists. On the command line, `-p file.json -P Name`.

### The current release
- 2021.01 (31 Jan 2021) is still the stable release. 2026.11 is in release candidates: RC0 on 7 Nov; RC1 is dated 15 Dec on the news page but 23 Nov on the mailing list. Makers mostly use snapshots: Gridfinity Rebuilt, Gridfinity Extended and QuackWorks ask for them [v, [news](https://openscad.org/news.html)].
- **What the new release notes add** [v]:
  - hex literals, bitwise operators and Unicode identifiers;
  - `textmetrics()`, `fontmetrics()`, `object()`, `import()` of JSON data, `fragments()`, and `fill()`;
  - new parameters on `text`, `linear_extrude`, `rotate_extrude` and `import`;
  - OBJ import and export, and color in OFF and 3MF; AMF is gone;
  - MCAD no longer bundled, and **Manifold the default back end**.

  `roof()` is still experimental.

## 4. Prior art
| Project | License | What it is | Alive? | What we'd take |
|---|---|---|---|---|
| [OpenRSCAD](https://github.com/matthova/openrscad) | Apache-2.0 OR MIT [v] | A complete Rust engine: syntax, IR, tree-walker plus bytecode VM, a Manifold back end behind a `Kernel` trait (built from C++ with cmake), CLI, WASM, LSP, a Tauri desktop app. "A clean-room reimplementation: no OpenSCAD (GPL) source is ever consulted." Targets "OpenSCAD's 2021.01 stable core". Its oracle compares volume, bounds, centroid, topology and manifoldness with OpenSCAD 2024.12 on an 81-case corpus. Gates: echo 35/35, geometry 125/125, BOSL2 511/513 pinned blocks in 15 files ("not the complete BOSL2 module suite"). Gaps: `textmetrics` off by about 0.01 mm, `roof` convex only, non-convex 3D `minkowski` falls back to a hull, `version()` reports 2021.01, `rands` differs. Claims about 3–5× OpenSCAD's Manifold back end [v, [COMPAT](https://raw.githubusercontent.com/matthova/openrscad/main/COMPAT.md)] | 25★, 242 commits, one maintainer, AI-assisted (a CLAUDE.md) | Its gap list, its oracle method, a second oracle; adopting it is the plan's option C |
| [BelfrySCAD](https://github.com/BelfrySCAD) | MIT [v] | By BOSL2's author: `openscad_parser` (PEG, 3.1.0), `openscad_lalr_parser` (Lark), `openscad_evaluator` (Python on Manifold), `openscad_cpp_evaluator` 1.70.0 alpha (C++ on Manifold 3.5.2, stb fonts, a font-provider seam, WASM), `openscad-test` (BOSL2's runner). No clean-room statement; AI-assisted | Updated Dec 2026, 1–3★ | A third oracle; the test runner; design ideas |
| [tree-sitter-openscad](https://github.com/openscad/tree-sitter-openscad) | MIT [v] | The most-maintained grammar, with Rust, Swift, Go, Python and Node bindings; parse only | 154 commits | Editor queries; its corpus only after checking its origin |
| [openscad-LSP](https://github.com/Leathong/openscad-LSP) | Apache-2.0 [v] | A Rust language server: completion, hover, rename, formatting | 178★, 2026 | Hover docs, LSP shape |
| [alufers/openscad-parser](https://github.com/alufers/openscad-parser) | MIT [v] | A TypeScript parser with good errors, a formatter (`scadfmt`) and go-to-definition | 2024 | Error-message and formatter design |
| [Cadova](https://github.com/tomasf/Cadova), [manifold-swift](https://github.com/tomasf/manifold-swift), [Apus](https://github.com/tomasf/Apus) | MIT [v] | A Swift DSL for models on Manifold through C++ interop; Apus does glyphs and shaping with FreeType (FTL) and HarfBuzz | 451★ (Cadova) | The idiomatic Swift-on-Manifold reference; a sellable text stack |
| [Manifold](https://github.com/elalish/manifold) | Apache-2.0 [v] | Constructors "inspired by the OpenSCAD API"; circular quality settings map to `$fn`, `$fa` and `$fs`. 4.0 moved them to a per-call `CircularQuality`, and made ID tracking opt-in (`AsOriginal`) | 2.5k★ | The mapping |
| [manifold-rust](https://github.com/larsbrubaker/manifold-rust) (our fork pins `8eb0202`) | Apache-2.0 [v] | Pure Rust, tracking Manifold 3.5.4 and passing its tests. Read in its source: `transform`, `minkowski_sum` and `minkowski_difference`, `project`, `slice`, `hull`, cross-sections with `offset`, `warp`, `level_set`, `split_by_plane`, `from_mesh_gl_robust` (**a robust engine for non-manifold, self-intersecting input**, swept over Thingi10K), `original_id`/`as_original` and MeshGL run IDs, cancellation and progress, and a `parallel` feature with bit-identical output | 0.19.9, Dec 2026 | Already our kernel |
| [openscad-rs](https://github.com/ierror/openscad-rs) | Apache/MIT | A parser and AST whose README cites "OpenSCAD source grammar" and vendors OpenSCAD's GPL test corpus as a submodule [v] | 2★ | **Nothing:** not clean |
| openscad-openjscad-translator | MIT in its LICENSE, GPLv3 on npm (they disagree) | A 2011-era translator | Archived 2022 | Nothing |
| sscad | Apache-2.0 | A C++ design by a Manifold maintainer: bytecode VM, include tracking; "nothing works now" | Stalled | Design notes |
| GPL, AGPL or non-commercial, by license only | NeoSCAD (GPL, built against OpenSCAD's tests), RapCAD (GPL-3.0), PythonSCAD (a fork), AngelCAD, ImplicitCAD (AGPL-3.0), openscad-wasm, openscad-format (GPL-3.0), Partwright (PolyForm Noncommercial) | — | — | Nothing |

## 5. Libraries, popular models and a corpus
**BOSL2** [v, [repo](https://github.com/BelfrySCAD/BOSL2)]:
- **License and release:** BSD-2-Clause ("Copyright (c) 2017-2019, Revar Desmera"), marked "BETA CODE". Automatic releases come about weekly (v2.0.791 on Dec 6; 2.0.794 on master).
- **What it demands:** OpenSCAD 2021.01 or later; `std.scad` asserts `version_num() >= 20210100`. It relies on function literals, closures and functions passed and returned, plus `let` and comprehensions. `path_text(textmetrics = true)` needs the `textmetrics` feature.
- **Its tests:**
  - 52 `test_*.scadtest` TOML files under `tests/`, each `[[test]]` block a script with `include <../std.scad>` and assertions.
  - A block passes when OpenSCAD exits cleanly with no ECHO or WARNING.
  - They run through `openscad-test` (MIT). ScadBox's "1,025" is likely the count of blocks [j].

**Other libraries** [v]:

| Library | License | Notes |
|---|---|---|
| Gridfinity Rebuilt | MIT | 2.3k★ |
| Round-Anything | MIT | 686★; `[x, y, r]` polygons and `minkowski` rounding |
| threads-scad | CC0 | |
| threadlib | BSD-3-Clause | Needs scad-utils and two others, whose licenses weren't checked |
| dotSCAD | LGPL-3.0 | Takes functions as arguments |
| MCAD | LGPL-2.1 | Some files more permissive |
| NopSCADlib | GPL-3.0 | Frozen; uses Python scripts and a special font |

**Popular Customizer models.** Thingiverse, Printables and MakerWorld returned 403 to automated reads, so this sample leans on GitHub-hosted favorites; popularity is by stars and collection counts [j].

| Model | License | Features |
|---|---|---|
| [Gridfinity Rebuilt](https://github.com/kennetek/gridfinity-rebuilt-openscad) | MIT | `include`/`use`; seven tabs; sliders, labeled dropdowns, step spin boxes, checkboxes; function literals stored in lists; `assert`; `each`, C-style `for`; `rotate_extrude(angle = 90)`; `multmatrix`, `mirror`, `children()`; its spiral-vase file adds `hull`, `offset`, `minkowski`, `polyhedron` |
| [YAPP_Box](https://github.com/mrWheel/YAPP_Box) | MIT | `text`, `hull`, `minkowski`, `linear_extrude` with scale, `color` with alpha, `assert`, `echo`, `$preview`; no Customizer comments; uses an undefined name |
| [threads-scad](https://github.com/rcolyer/threads-scad) | CC0 | A `polyhedron` built from comprehensions, recursion, `hull`, `children()`, `$children`, `assert`, `lookup` |
| [scadqr](https://github.com/xypwn/scadqr) | MIT | Deep recursion; comprehensions with `for`, `if` and `let`; `assert` as statement and expression; `ord`, `str`, `search`, `concat`; `version_num()` |
| [Round-Anything](https://github.com/Irev-Dev/Round-Anything) | MIT | `polyRound`, rounded extrusions, `minkowski` |
| [Gridfinity Extended](https://github.com/ostat/gridfinity_extended_openscad) | GPL-3.0 | Needs a snapshot, Manifold and `textmetrics` |
| [Gears](https://github.com/chrisspen/gears) (Janssen) | CC BY-NC-SA | `linear_extrude` with twist and scale, `polyhedron`, recursive modules |
| [Ultimate Box Maker](https://github.com/jbebel/Ultimate-Box-Maker) | CC BY-NC 3.0 | Tabs, `[Hidden]`, `0:No, 1:Yes` dropdowns, `text` in "Arial Black" |
| [QuackWorks](https://github.com/AndyLevesque/QuackWorks) | CC BY-NC-SA 4.0 | BOSL2; needs a snapshot |
| Koolm's Gear and Thread Generators (MakerWorld) | CC BY (gear, version unknown), CC BY-NC-SA (thread) | BOSL2 (from search snippets) |
| Stretchy Bracelet; filament swatches | Unconfirmed (403) | — |

None of the five permissive picks covers `surface()`, mesh or SVG `import()`, `roof` or `textmetrics`; those wait for later phases.

**A corpus we may use:**
1. our own fixtures (MPL-2.0);
2. BOSL2's tests (BSD-2-Clause);
3. the permissive models above;
4. OpenSCAD's `examples/` folder, which carries an unscoped CC0 text [v, [COPYING-CC0](https://raw.githubusercontent.com/openscad/openscad/master/examples/COPYING-CC0.txt)]; each file's header must confirm it first;
5. the manual's examples, only as separate credited CC BY-SA 4.0 files (the offline docs repository is CC BY-SA 3.0).

Never OpenSCAD's tests (GPL), NonCommercial models, or `marble-run.scad`, which carries no license.

## 6. The clean room: what the law allows
- **The EU:**
  - *SAS v. WPL*, CJEU C-406/10, 2 May 2012: "neither the functionality of a computer program nor the programming language and the format of data files" is a protected form of expression. A licensee may "observe, study or test the functioning of that program" [v, [ipcuria](https://ipcuria.eu/case?reference=C-406%2F10)].
  - Keywords, syntax, commands and defaults are not a creation on their own, but their "choice, sequence and combination" in a manual can be. Copying a manual's wording can infringe (ruling point 3).
  - Directive 2009/24/EC: languages that "comprise ideas and principles" aren't protected (recital 11), and neither are the ideas behind interfaces (Art. 1(2)). The right to observe and test (Art. 5(3)) can't be contracted away (Art. 8) [v, from extracts of the official text].
- **The UK:** the Court of Appeal (2013) upheld that building from SAS's manuals and its learning edition didn't infringe. WPL's own manual did, where it reproduced SAS's wording [v, from summaries; BAILII blocked fetching].
- **The US:**
  - §102(b) excludes any "idea, procedure, process, system, method of operation" [v, [17 U.S.C. §102](https://www.law.cornell.edu/uscode/text/17/102)].
  - *Lotus v. Borland* (1st Cir. 1995): a menu hierarchy is a "method of operation" others may build on [v, from extracts].
  - *SAS v. WPL* (Fed. Cir. 2023): no copyrightable element was shown in SAS's input formats or output designs [v, from a summary].
  - *Google v. Oracle* (2021): copying the Java API's declarations was fair use, assuming copyrightability [v, [opinion](https://www.law.cornell.edu/supremecourt/text/18-956)].
  - *Baker v. Selden*: a book's art may be used by anyone [v, [opinion](https://www.law.cornell.edu/supremecourt/text/101/99)].
  - *Sega v. Accolade* and *Sony v. Connectix*: observing and reverse-engineering a program to interoperate was fair use [v, [Sega](https://law.resource.org/pub/us/case/reporter/F2/977/977.F2d.1510.92-15655.html), [Connectix](https://law.resource.org/pub/us/case/reporter/F3/203/203.F3d.596.99-15852.html)].
- **Practice:** Phoenix's BIOS (1984) had one team write a specification from documentation, and an engineer who'd never seen IBM's code implement it, with the exchanges recorded [v, secondary].
- **So, for us** [j]:
  - We may implement the language from the manual, and observe OpenSCAD's outputs black-box (its exported meshes and echo).
  - We may not copy the manual's prose, or touch OpenSCAD's source or tests.
  - A defensible record is a spec written from the manual and from observation, a log of every source with dates, each author's attestation, and git history.
  - AI-written code needs the same rule. Models have seen OpenSCAD's code, so briefs forbid recalling it and review watches for it.

## 7. The App Store
- **DPLA §3.3.1(B):** "an Application may not download or install executable code. Interpreted code may be downloaded to an Application but only so long as such code: (a) does not change the primary purpose of the Application… (b) does not bypass signing, sandbox, or other security features of the OS; and (c) … does not create a store or storefront for other Applications" [v, [DPLA](https://developer.apple.com/support/terms/apple-developer-program-license-agreement/#b331)]. A learning-to-code exception adds its own conditions.
- **The guidelines:** 2.5.2 forbids downloading code that "introduces or changes features or functionality", with an educational exception; 4.7 covers mini apps and plug-ins, with moderation and age gating [v, [guidelines](https://developer.apple.com/app-store/review/guidelines/)].
- **JIT:** only for alternative browser engines, in the EU [v, [Apple](https://developer.apple.com/support/alternative-browser-engines)].
- **GPL and the store:**
  - The FSF (2010) calls the store's usage rules "further restrictions" the GPL forbids; VLC was pulled in 2011 [v, [FSF](https://www.fsf.org/blogs/licensing/more-about-the-app-store-gpl-enforcement)].
  - On an iOS port of OpenSCAD [v, [#4952](https://github.com/openscad/openscad/issues/4952)]:
    - t-paul: "This is impossible with current AppStore rules";
    - kintel: "Closing as infeasible. A web version is likely the best alternative for mobile usage", and "we also require desktop OpenGL which isn't available on iOS".
- **Naming:** no OpenSCAD trademark registration or naming policy was found (unverified). Describing compatibility ("opens OpenSCAD files") with "not affiliated" is ScadBox's practice [j].
- **So, for us** [j]:
  - A tree-walking interpreter fits, with no JIT and no native APIs exposed to scripts. Its scripts only make models (the advertised purpose), and there's no storefront.
  - Downloaded BOSL2 and user scripts are interpreted code under (a) to (c). ScadBox passed review that way, and the Make It proposal reached the same reading for `csg-program`.

## 8. AI and SCAD
### How well models write it
| Study | Format | Finding |
|---|---|---|
| [P3D-Bench](https://arxiv.org/html/2606.11152v1) (2026) | JSON and OpenSCAD for text; CadQuery, OpenSCAD and Three.js for images, on the same tasks | "OpenSCAD is the strongest format." Text-to-3D validity is 96–100% in both JSON and OpenSCAD, with OpenSCAD's geometry score slightly higher (GPT-5.5 .715 against .696). Image-to-3D validity, CadQuery against OpenSCAD: GPT-5.5 .937 against 1.000; Qwen3.6-Plus .493 against .995; Doubao .335 against .990. Three.js had the best geometry for the weaker two. Text failures are mostly syntax (73% and 50%), which a grammar prevents; CadQuery fails later, on parameters and geometry [v] |
| [CADCodeVerify / CADPrompt](https://arxiv.org/abs/2410.05340) (ICLR 2025) | CadQuery | Compile rates: GPT-4 96.5%, Gemini 85%, CodeLlama 73.5%. Self-checking from rendered views: −7.3% point-cloud distance, +5.5% success. The authors note earlier work mostly used OpenSCAD [v] |
| [Query2CAD](https://arxiv.org/html/2406.00144v1) (2024) | FreeCAD Python | GPT-4 Turbo 53.6% first try, +23.1 points after refinement, mostly in the first round [v] |
| [CAD-Recode](https://arxiv.org/abs/2412.14042) (ICCV 2025) | CadQuery from point clouds | Qwen2-1.5B: IoU 92.0%, under 1% invalid; trained on 1M synthetic programs [v] |
| [Text-to-CadQuery](https://arxiv.org/abs/2505.06507) (2025) | CadQuery | Qwen2.5-3B: median Chamfer distance 0.191 against Text2CAD's 0.370, 69.3% judged correct. v2: a 0.5B on a custom command format matched CadQuery, so **fine-tuning matters more than the language** [v] |
| [CAD-Coder](https://arxiv.org/abs/2505.19713), [CADmium](https://arxiv.org/abs/2507.09792) | CadQuery; custom JSON | Reinforcement learning on Chamfer distance improves 7B results; invalid output falls as models grow [v] |
| [BlenderLLM](https://arxiv.org/abs/2412.14203) | Blender Python | A fine-tuned 7B had 3–6% syntax errors; untuned 7Bs 45–99% [v] |
| [CadEval](https://willpatrick.xyz/technology/2025/04/23/teaching-llms-how-to-solid-model.html) (blog) | OpenSCAD | 15 models, 25 tasks; the top seven are reasoning models; five-operation tasks pass 3–30%; few failures are syntax [v] |

**[j]:**
- For prompted models, the familiar language wins; the low-resource-language literature agrees [v, [study](https://arxiv.org/abs/2501.19085)].
- Once a model is fine-tuned on enough examples, the format matters little.
- No published small (≤3B) OpenSCAD fine-tune has evals; the public OpenSCAD fine-tunes are 8–9B previews without them [v: absence].

### A lean model of our own
- **Feasibility** [j]: plausible for simple parts (one to ten operations) after fine-tuning; not for free-form design.
  - Fine-tuned 0.5–3B models reach under 2% invalid output on sketch-and-extrude parts (above).
  - **Memory:** our Qwen3.5 2B runs at about 440 MB of footprint (forge-ios `docs/features/ai.md`).
  - **Speed:** community benchmarks put 2–3B models at 22–46 tokens a second on A17 to A19 phones, 20–30% slower after five minutes of heat [v, partly from summaries].
  - **Length:** a 40-line part is about 500 tokens, 10–25 s.
- **Qwen3.5 2B:** Apache-2.0, 262,144 tokens of context, hybrid attention (Gated DeltaNet and full, 3:1), non-thinking by default [v, [card](https://huggingface.co/Qwen/Qwen3.5-2B)]. Whether llama.cpp's Metal back end runs its hybrid layers well wasn't checked.
- **Apple's model:**
  - 4,096 tokens per session on OS 26 [v, [TN3193](https://developer.apple.com/documentation/technotes/tn3193-managing-the-on-device-foundation-model-s-context-window)].
  - WWDC26 session 319's sample says "8192 on 27.0 (newer devices)" while its talk says 4k [v, [session](https://developer.apple.com/videos/play/wwdc2026/319/)].
  - PCC has 32,768, and reasoning tokens count against the limit.
  - Guided generation offers `@Generable`, `@Guide` (with regex `pattern`s for strings) and a `DynamicGenerationSchema` whose schemas can refer to each other, but no arbitrary grammar [v, [docs](https://developer.apple.com/documentation/foundationmodels/generationguide)]. So Apple's model would fill a typed CSG tree, not free SCAD [j].
- **Apple's adapters:**
  - On OS 26: LoRA rank 32, about 160 MB each, retrained for every system model version, delivered through Background Assets. Shipping needed the `com.apple.developer.foundation-model-adapter` entitlement; training needed a 32 GB Apple-silicon Mac or a Linux GPU [v, from a doc mirror].
  - A June 2026 post quotes Apple's request page: "We are no longer accepting entitlement requests. The Foundation Models framework adapter API is not compatible with macOS, iOS, iPadOS, or visionOS 27 and later" [unverified: the page needs a login]. Apple's current pages list no adapter API.
  - OS 27 adds a `LanguageModel` protocol, so any model, ours included, can run behind Foundation Models' API [v, [updates](https://developer.apple.com/documentation/updates/foundationmodels)].
- **Grammar-constrained decoding:**
  - llama.cpp's GBNF covers context-free grammars with recursion, repetition and Unicode classes. Its pitfalls: repeated optional items are slow (use `x{0,N}`), the JSON-schema converter silently skips keywords, and the model must also be told the grammar in its prompt [v, [GBNF](https://github.com/ggml-org/llama.cpp/blob/master/grammars/README.md)].
  - GBNF can't express "defined before use"; the engine checks that [j].
  - llguidance, built in with `-DLLAMA_LLGUIDANCE=ON`, takes Lark-style grammars at about 50 µs per token mask [v, [docs](https://github.com/ggml-org/llama.cpp/blob/master/docs/llguidance.md)].
- **Training data and its licenses:**
  - The Stack v1's `data/openscad` (about 31.6 MB) holds permissive licenses only, and v2's OpenSCAD set holds "permissive" and "no_license" files. Both require the original licenses' terms, including attribution [v, [v1](https://huggingface.co/datasets/bigcode/the-stack/tree/main/data/openscad), [v2](https://huggingface.co/datasets/bigcode/the-stack-v2/blob/main/README.md)].
  - Thingiverse: about 98% Creative Commons in a 2014–16 sample, a large share of it NonCommercial (exact share unverified) [v, [paper](https://arxiv.org/pdf/2309.00536)].
  - MakerWorld's default reportedly allows personal use only (unverified).
  - `redcathode/thingiverse-openscad` (7,378 rows) is CC BY-NC-SA [v].
  - **The providers' terms:**
    - Anthropic's AUP (effective 2026-12-08) forbids using outputs "to train an AI model… without prior authorization" [v, [AUP](https://www.anthropic.com/legal/aup)].
    - OpenAI (§3.3(e)) and Google's Gemini terms forbid models that compete with them [v, [OpenAI](https://openai.com/policies/services-agreement/), [Gemini](https://aistudio.google.com/docs/terms)].
    - Qwen's Apache-2.0 weights carry no such clause.
  - **The clean route** [j]:
    - synthetic programs from our own engine, with generators and templates at random settings, described in their manifests' words;
    - permissive SCAD, credited;
    - wording from an Apache-2.0 open model.
- **An eval harness** (from the papers' metrics) [j]:
  1. parse and evaluation rates, by error class (syntax, undefined name, runtime);
  2. a manifold, watertight mesh with the expected pieces;
  3. the prompt's numbers checked on the mesh (bounding box, holes, walls) to ±0.2 mm;
  4. IoU and Chamfer distance against a reference;
  5. pass@1 against pass after feeding errors back;
  6. tokens and latency on a pinned iPhone.

  Tasks are tiered by operation count, as CadEval does.

## 9. The field
| App | SCAD or a Customizer | Slices and prints | Finds models | Camera or measuring | AI | Source |
|---|---|---|---|---|---|---|
| ScadBox | On the device, its own engine | Print Check; estimates use desktop slicers | Its samples | Photo measuring and tracing (Pro) | A Mac agent server | Above |
| Bambu Handy | MakerLab tools, on a server; whether the Model Maker runs in it is unconfirmed | Prints to Bambu printers; limited cloud slicing | MakerWorld | No | None listed | [v](https://apps.apple.com/us/app/bambu-handy/id1625671285) |
| MakerWorld's Parametric Model Maker | OpenSCAD with BOSL2 on Bambu's servers; Fusion files since mid-2025 | STL or 3MF | MakerWorld | No | No | [v](https://forum.bambulab.com/t/create-customizable-models-on-maker-world-using-parametric-model-maker/156334) |
| Shapr3D | No: Parasolid CAD on iPad, Mac, Windows and Vision Pro; iPhone views only | Exports STL and 3MF | No | No | "AI-powered visualization" | [v via search](https://www.shapr3d.com/download/ipad) |
| Nomad Sculpt | No: sculpting | Exports | No | No | No | [v via search](https://nomadsculpt.com/manual/files) |
| SCADLoom | A native SCAD viewer and editor with a Customizer (engine unknown) | No | No | No | "Git and AI" in Pro, unspecified | [v](https://www.scadloom.com/) |
| Modeler 3D | Lua CSG, "Native CSG engine written in Swift" | No | No | No | No | [v](https://apps.apple.com/no/app/modeler-3d/id1573983008) |
| ScriptSCAD-Suite | OpenSCAD 2025.03.25 and CuraEngine 4.6.1 as WASM inside Scriptable, GPL-3.0 | Slices; sends to Moonraker, OctoPrint, PrusaLink | No | No | No | [v](https://github.com/DarthQuintus/ScriptSCAD-Suite) |
| Browser tools | OpenSCAD Playground and others run OpenSCAD as WASM | No | No | No | No | [v](https://github.com/openscad/openscad-playground) |
| Daydream | Writes OpenSCAD from a prompt, renders it on its server and builds a Customizer from the top-level settings; refines over several turns | No: exports the SCAD and an STL | No | No | An unnamed model; no price, license or API published | [v](https://daydream.cariboolabs.ca/about) |

**[j]:** ScriptSCAD shows the whole chain is wanted, but it's a hobbyist bundle on a GPL WASM build. I found no App Store app that finds a model, customizes its SCAD, slices and prints on the device for any printer. Daydream's own sample gear (read 2026-12-22) calls two helpers it never defines, repeats one block four times and never uses its thickness setting, which is why the plan checks model output with our own engine before anyone sees it.

## 10. A code editor
**What a good phone and iPad editor needs:**
- highlighting;
- errors at their line, with the call trace;
- a live preview beside the code on iPad;
- the Customizer form built from the comments;
- a symbol row;
- hardware-keyboard commands (render, comment, indent, find);
- formatting;
- a console whose lines jump to their source.

**What SwiftUI gives** [v]: `TextEditor` formats attributed text when it's created with `init(text:selection:)`, so the engine's own lexer can color code without tree-sitter ([docs](https://developer.apple.com/documentation/swiftui/texteditor)). Apple's guidance is to declare a format another organization owns as an *imported* type, reusing its identifier where one exists ([docs](https://developer.apple.com/documentation/uniformtypeidentifiers/defining-file-and-data-types-for-your-app)).

**What ScadBox's editor teaches** [j]:
- *Worth taking:*
  - Save to Code;
  - color wells for hex strings;
  - presets kept in the file;
  - a contact sheet of presets;
  - "Check All Values";
  - a symbol row;
  - format as you type.
- *To avoid:* floating, draggable panels on a phone, which fight the platform: use sheets and inspectors, and a split view on iPad.

## What it means for us
- **Build our own engine:** the [plan](../plans/scad-engine.md), accepted as [D-69](../decisions/D-69-our-own-scad-engine.md) on 2026-12-19, builds our own interpreter in Rust on our Manifold port. It starts instead from Alex's fork of OpenRSCAD if S0's review passes the fork.
- **Copy ScadBox's bar, then raise it:** 0.1% of volume and 0.5% of surface against OpenSCAD, and BOSL2's own tests.
- **Measure what the manual leaves out:** sphere rings, the top-level union, 2D and 3D mixing, and argument edge cases, black-box from OpenSCAD's outputs. Never from its source.
- **Let AI write SCAD on larger models.** A small on-device model is a research question, not a plan.
