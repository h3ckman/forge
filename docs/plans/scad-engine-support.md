# SCAD engine: support matrix for the early phases ([h3ckman/forge-ios#375](https://github.com/h3ckman/forge-ios/issues/375))

**Status:** Accepted with the [plan](scad-engine.md) (Alex, 2026-12-19, [D-69](../decisions/D-69-our-own-scad-engine.md)): a hand-kept matrix for the decision, replaced by AD-10's generated matrix once S1's conformance runs exist · **Updated:** 2026-12-19

What each early phase covers of the OpenSCAD language, and what `marble-run.scad` and the five first-slice models need. Phases, models and traps are the plan's ([§4](scad-engine.md#4-recommendation), [research §3 and §5](../research/scad-engine.md)).

**How to read it:**
- **Phases** are §4's: S1 engine core, S2 on the iPhone, S3 in the app, S4 libraries and breadth, or Later. "UI S3" means the engine has it earlier and the app shows it at S3.
- **Models:** GR is Gridfinity Rebuilt, YB YAPP_Box, TS threads-scad, QR scadqr, RA Round-Anything. Their uses are as research §5 found them; "all" marks basics every model uses [j].
- **Traps** are from [research](../research/scad-engine.md) §3, plus a few from OpenSCAD's 2021.01 release notes and the [dimforge review](../research/dimforge.md); "observe" means measured black-box at S0.

| Feature | Phase | marble-run | Models | Trap |
|---|---|---|---|---|
| **Syntax and evaluation** | | | | |
| Literals and operators: arithmetic, `^`, comparisons, logic, `?:` | S1 | yes | all | `^` is 2021.01 |
| Assignment and hoisting | S1 | yes | all | The last one wins, at the first one's place, with a warning |
| Scopes: braces, `if`, each `for` pass, local functions and modules | S1 | yes | all | A bare `{}` isn't a scope; nothing leaks out |
| Functions and modules: defaults, named arguments | S1 | yes | all | Defaults may read globals; extra or missing arguments: observe |
| `if`/`else` | S1 | yes | all [j] | — |
| `let`, in expressions and as a statement | S1 | yes | QR | Sequential |
| List comprehensions: `for`, `each`, `if`/`else`, `let`, C-style `for` | S1 | yes (`for`, `each`) | GR, QR, TS | `else` binds to the nearest `if`; nested `for` flattens |
| Ranges, negative steps included | S1 | yes | GR, QR, TS [j] | Inclusive; not vectors; start > end swaps, with a warning; inexact steps: observe (2021.01 fixed range precision) |
| `for` with several variables; `intersection_for` | S1 | yes (two variables) | — | They nest; an implicit union, or an intersection |
| Recursion and tail calls | S1 | yes (both kinds) | TS, QR (deep) | Tail calls only in `?:`; none for modules; the limit's behavior is disputed |
| `children()`, `$children` | S1 | — | GR, TS | A sub-scope is one child; `echo()` counts |
| `include` and `use` | S1 (sandbox paths S3) | — | GR | `use` reruns the library's assignments on every call |
| Function literals and closures | S1 | — | GR | Capture lexically; BOSL2 leans on them |
| `assert` and `echo`, as statements and expressions | S1 (Console S3) | yes (`echo`) | GR, YB, TS, QR | An expression `echo` prints before evaluating; number format: the manual says five significant digits, its examples print six (observe) |
| `undef`, truth, vectors, indexing, `.x .y .z` | S1 | yes | all | NaN and `[false]` are true; unequal vectors keep the shorter |
| Hex literals, bitwise operators, Unicode names, `object()` (2026.11) | Later | — | — | — |
| **Built-in functions** | | | | |
| Math: `abs sign sin cos tan acos asin atan atan2 floor round ceil ln log pow sqrt exp min max norm cross` | S1 | yes (seven of them) | all [j] | Degrees; one portable math library on every platform (the plan's AD-5); exact at multiples of 90°; other exact angles and the signs of zeros: observe; BOSL2 expects exact values at special angles |
| `rands` | S1 | — | — | A seed carries over to later calls (2021.01's notes); the sequence matches OpenSCAD's only if S0 identifies its generator black-box (the manual's example is a test vector); until then it's outside `ECHO` identity |
| Lists: `len`, `concat`, `lookup`, `search` | S1 | yes (`len`, `concat`) | TS (`lookup`), QR (`search`, `concat`) | `search` has several match modes; `lookup` interpolates and clamps [j] |
| Strings: `str`, `chr`, `ord` | S1 | — | QR | `str` formats numbers as `echo` does [j] |
| Type tests: `is_undef is_bool is_num is_string is_list is_function` | S1 | — | — | — |
| `version`, `version_num` | S1 | — | QR | Report 2021.01; BOSL2 asserts at least 20210100 |
| `parent_module`, `$parent_modules` | S4 | — | — | Counts the instantiation stack |
| `textmetrics`, `fontmetrics`, `fragments` (2026.11) | Later | — | — | Metrics match to about 0.01 mm |
| **2D** | | | | |
| `circle`, `square` | S1 | — | QR (`square`), all [j] | A circle is inscribed, its first vertex on +X |
| `polygon` with points and paths | S1 | — | GR, RA | Path order and holes: observe |
| `offset` with `r`, `delta`, `chamfer` | S1 | — | GR | Round joins' fragments: observe |
| `text` in Liberation Sans: size, alignment, spacing | S1 | — | YB | Size is the ascent, not the cap height: observe |
| `text` in any font, with `direction`, `language`, `script` | S4 | — | — | Font fallback differs by platform |
| `import` of SVG and DXF | S4 | — | — | Units and layers |
| `fill()`, `roof()` | Later | — | — | `roof` is experimental |
| **3D** | | | | |
| `cube`, `sphere`, `cylinder` (`r`, `d`, `r1`/`r2`, `d1`/`d2`, `center`) | S1 | yes (four cylinder forms) | all | Sphere rings are undocumented: observe; `r` and `d` need names |
| `polyhedron` | S1 | — | GR, TS | Faces clockwise from outside; often not manifold (the robust engine) |
| `linear_extrude`: `height`, `center`, `twist`, `slices`, `scale` | S1 | — | YB (`scale`), QR | The twist is left-handed |
| `rotate_extrude` with `angle` | S1 | — | GR (`angle = 90`) | Starts at 180° without `angle`; a profile crossing the axis is ignored |
| `hull`, 2D and 3D | S1 | yes (over a `for`) | GR, YB, TS | One hull of all the children |
| `minkowski`, 2D and 3D | S1 | — | GR, YB, RA | Slow for shapes that aren't convex |
| `surface` | S4 | — | — | The height map's orientation; `invert` |
| `import` of STL, OFF, 3MF, OBJ, AMF | S4 | — | — | Paths relative to the file; one object from a multi-object 3MF |
| **Transforms and CSG** | | | | |
| `translate`, `scale`, `mirror` | S1 | yes (`translate`) | all; GR (`mirror`) | `mirror` reflects through a plane at the origin |
| `rotate` | S1 | yes (a scalar) | all [j] | A scalar turns about Z; a vector turns X, then Y, then Z |
| `multmatrix` | S1 | — | GR | 3×4 or 4×4 rows |
| `resize` | S1 | — | — | `auto` axes |
| `union`, `difference`, `intersection` | S1 | yes (`union`, `difference`) | all | An implicit union at the top level |
| `color`: names, hex, alpha | S1 | yes (hex) | YB (alpha) | Colors through a difference: observe |
| `render` | S1 | — | — | A hint; `convexity` does nothing here |
| `projection` with `cut` | S4 | — | — | `cut = true` slices at z = 0 |
| Modifiers `#`, `%`, `!`, `*` | S1 (preview UI S3) | — | — | `#` and `%` show only in preview |
| Mixing 2D and 3D | S1 | — | — | Undocumented: observe |
| **Special variables** | | | | |
| `$fn`, `$fa`, `$fs` | S1 | yes (`$fn` global and per call) | TS | The fragment formula; `$fn` wins; at least 5 without it |
| `$t` | S1 (playback S3) | yes | — | Runs from 0 to 1 − 1/steps |
| `$preview` | S1 (toggle S3) | — | YB | True only in preview |
| `$vpr`, `$vpt`, `$vpd`, `$vpf` | S3 | — | — | The main file's top level only |
| **The Customizer and our annotations** | | | | |
| Literal assignments before the first `{`, with descriptions | S2 (form S3) | yes | GR | Expressions aren't settings |
| Tabs, `[Hidden]`, `[Global]` | S2 | yes | GR | `[Global]` shows on every tab |
| Sliders `[max]`, `[min:max]`, `[min:step:max]`; spin steps | S2 | yes | GR | `[50]` is only a maximum |
| Dropdowns, plain and labeled (`[10:S, 20:M]`) | S2 | yes (plain) | GR (labeled) | Values may be numbers or strings |
| Checkboxes | S2 | yes | GR | — |
| Strings with a maximum length (`//8`) | S2 | yes (colors) | — | — |
| Vectors of up to four numbers | S2 | — | — | One range for every element |
| Hex color strings as color wells (ours) | S2 (wells S3) | yes | — | An extension; OpenSCAD shows a text box |
| Parameter sets (OpenSCAD's JSON) and ScadBox's preset comments | S2 (presets S3) | yes (ScadBox's) | — | Every value is a string |
| `@fit` with press, snug, slide or loose (ours) | S2 (picker S3) | — | — | On its own line above the description; OpenSCAD ignores it |
| `@measure` with hole, shaft, gap, inside or outside (ours) | S2 (binding S3) | — | — | Make It binds it; the model never writes it |
