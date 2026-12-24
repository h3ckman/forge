# The printed icon: drawing Thingforge's mark as if a printer were printing it

**Status:** Finished research; recommends one printed-reveal engine (a Canvas toolpath playback) for the icon and any other subject, tuned by Gallery controls and slowed by one animation-speed setting, an animated view only; no 3D viewer for now (Alex, 2026-12-15). Built in ForgeUI in Baseline: themes and patterns (`PrintedReveal`, `PrintedMark` and their Gallery entry, h3ckman/forge-ios#239), and the printed mark's export is `tools/icons/motion.py` (h3ckman/forge#166); still to do: the welcome adopting it · **Updated:** 2026-12-16

_Researched 2026-12-14 ([h3ckman/forge#144](https://github.com/h3ckman/forge/issues/144)) on Xcode 27.2 and macOS 26.6, with prototypes rendered offscreen by SwiftUI's `ImageRenderer`; not yet measured on a device. Prices, versions and APIs change; re-check before relying on it. (unverified) marks single-source claims or things not prototyped._

## TL;DR
- **The icon is raster, not vector.** `design/brand/icon/src/anvil.png` and `spark.png` are Gemini renders (1024 px PNGs with alpha), and `Thingforge.icon` stacks four PNG layers. So "the icon's own paths" don't exist yet: anything path-based starts from a traced or redrawn outline.
- **Build it from the icon's own layers.** `build.py` exports `glow`, `anvil`, `reflection` and `spark` to `export/icon-composer/`, byte for byte the layers inside `Thingforge.icon`. Each gets its own job: the anvil is printed, the glow is the hot tip's light, and the reflection and spark arrive with the strike. The last frame then matches the app icon without its background (RMSE 0.16%).
- **Recommended: a Canvas toolpath playback over the real artwork** (technique c). A build-time script slices the anvil layer's alpha into layers (35 at 12 px, 1.7 KB of JSON); `Canvas` in a `TimelineView` reveals the real anvil bead by bead behind a moving hot end, the newest layers glowing ember and cooling to steel, then the spark bursts. It keeps the icon pixel-exact, reads clearly as printing, and the same JSON drives the web and Android. About **2.5 days**.
- **One engine for any subject.** The same playback works on any view, not only the icon: we rendered the wordmark, an SF Symbol and a vector shape through it, computing their toolpaths at run time in 1.5–6 ms. Text reads best printed **by object** (letter by letter), as a slicer's sequential mode would print it.
- **Tuned in the Gallery.** Every knob is one field of a `PrintKnobs` value, which maps one to one onto the entry page's Controls inspector: technique, order, progress, duration, layer height, line width, nozzle, perspective, easing, cooling, colours and the finale.
- **One animation-speed setting** for our own motion: the Gallery's Environment sheet and a debug-only Developer menu both set it. It scales only our own animations, never turns motion back on under Reduce Motion, and is compiled out of release builds.
- **Fallback: the same JSON drawn as vector beads** (c′), in token colours with no image: if the raster's size or look on the dark welcome is a problem, and for the web and Android first.
- **Not now: a live G-code viewer in the welcome** (technique d as a real viewer). Alex chose the animated view only (2026-12-15); the findings stay for later. We sliced an extruded anvil with OrcaSlicer's CLI: 157 layers, 466 KB of G-code (81 KB gzipped). SlicerKit's `GCodePreview` already takes `layers` and `move` bindings, a tool marker and orbit, so playback is wiring. About **4–6 days**, and it loses the facets and the spark unless the model is coloured.
- **Reduce Motion:** show the finished mark, with a 0.3 s cross-fade at most. VoiceOver reads one label ("Thingforge") and nothing while it plays.

![Frame strips of the prototypes, one row each: b, c, c′, d (perspective), d (real G-code)](images/printed-icon-frames.png)

_Rows, top to bottom: b) `trim(from:to:)` on the traced outline; c) the recommendation; c′) vector beads; d) the same layers in perspective with perimeters and infill; d) real G-code from OrcaSlicer. The frames show the Thingforge icon, which isn't licensed (D-23)._

## What we start from
| What | Facts |
|---|---|
| `src/anvil.png`, `src/spark.png` | 1024 px, aligned. Anvil bounds 786 × 412 at (119, 431); spark 367 × 335 at (472, 192) |
| `Thingforge.icon` (forge and forge-ios `App/Resources/`) | Background gradient fill, then `glow`, `anvil`, `reflection`, `spark` PNG layers; glass off, neutral shadow. Not edited |
| forge-ios welcome | `WelcomeView` shows `Image("AppMark")` (a 52 KB PNG of the whole icon, rounded) above the title |
| `export/icon-composer/` | `glow`, `anvil` (`src/anvil.png` after `build.py`), `reflection`, `spark` (and `background`): the same bytes as `Thingforge.icon/Assets/`. Composited over `background`, they equal `AppIcon-1024.png` exactly |
| Vector sources | Only the old v1 icon's layers (`references/layered-anvil/*.svg`: four bands cooling from ember to steel and a hot line), dropped on 2026-12-11. Their shapes don't match v2, but their file structure is the model for a v2 vector master |
| Tracing (this research) | Moore-neighbour contour + Douglas–Peucker (ε 2 px) on the alpha: one contour, 56 points, 3 KB as Swift `Path` code, 0.5 KB as SVG. Straight segments; the horn wants curve fitting for large sizes |

## The techniques
| | Fidelity to the icon | Feels printed | Size in the app | Effort | Web · Android | Verdict |
|---|---|---|---|---|---|---|
| **a) SF Symbols Draw On/Off**, custom symbol | Low: one to three flat colours, no facets or glow | Some, with a trick (below) | A few KB | 1–2 d, GUI work in the SF Symbols app | No: the symbol is Apple-only; our paths could be reused | For small places (buttons, empty states), not the hero |
| **b) `Shape` + `trim(from:to:)`** | Silhouette only | Low: an outline being drawn, like handwriting | 3 KB of `Path` | 0.5 d | SVG `stroke-dashoffset`; `AnimatedVectorDrawable` `trimPathEnd` | Too plain |
| **c) `Canvas` + `TimelineView`, over the real layers** | Exact: the PNG layers, unchanged | High: beads, a hot end, cooling colour, the spark at the end | 1.7 KB JSON + the two layers (~250 KB at 512 px; HEIC smaller) | 2.5 d | Canvas 2D and Compose `Canvas` from the same JSON | **Recommended** |
| **c′) `Canvas`, vector beads only** | Silhouette and stepped layers, no facets | High | 1.7 KB | +0.5 d on c | Same JSON, same code shape | **Fallback** |
| **d) Real toolpaths** | Silhouette; facets lost (one colour per path type) | Highest: real walls and infill | 466 KB G-code (81 KB gzipped); 144 KB as our polyline JSON (26 KB gzipped) | 1 d for the pipeline; more as a viewer (below) | Yes, data is data | As a live viewer, later (not now) |
| **e) Metal `layerEffect` / `colorEffect`** | Exact (it shades the artwork) | Medium: ridges and heat, but a straight reveal line, no nozzle path | A few KB of `.metallib` | 1 d | WebGL or CSS masks; AGSL `RuntimeShader` on Android 13+ | Polish on top of c, if Canvas shading isn't enough |
| **f) Core Animation `strokeEnd`** | As b | As b | As b | 0.5 d plus a UIKit bridge | As b | Nothing over b in a SwiftUI app |
| **g) Lottie, Rive** | Whatever is authored | Whatever is authored | A runtime of a few MB (unverified) plus the file | Authoring outside the repo | Yes, their main strength | Ruled out: new dependencies (below) |

### a) SF Symbols Draw On and Draw Off
- iOS 26 added Draw On, Draw Off and Variable Draw; a custom symbol supports them once each path gets guide points in the SF Symbols app. Draw follows a path from its start point to its end, so it suits stroke-like shapes, not filled solids.
- **The trick that makes it feel printed** (unverified, not prototyped: authoring is GUI work): build the symbol from ~20 horizontal strokes, one per layer, each as wide as the anvil at that height, ordered bottom to top, and play Draw On "individually". The layers then draw left to right, one after another.
- **Limits:** colour is monochrome, hierarchical (three levels), palette or multicolour, plus the system gradient; no faceted steel, no glow, no nozzle; timing is the system's.
- **Reduce Motion:** symbol effects follow the system setting (unverified for Draw).
- **Use:** a small "printed anvil" symbol for empty states, the Print button's success, and widgets, where a symbol fits better than a picture. It's also the "simplified anvil-and-spark symbol" listed under the ideas in `design/brand/icon-direction.md`.

### b) `trim(from:to:)` and f) `strokeEnd`
- Both worked first time from the traced `Path` (row 1).
- An outline tracing itself reads as drawing, not printing, and the facets appear only when the fill fades in at the end.
- `CAShapeLayer.strokeEnd` is the same idea with a UIKit bridge, so b wins between the two.

### c) Canvas toolpath playback (recommended)
**Built from the icon's layers.** The playback stacks the four Icon Composer layers in the icon's order, and each has a job:

| Layer | While printing (0–2.5 s) | At the strike (2.5–2.8 s) | At rest |
|---|---|---|---|
| `glow` | The hot tip's light: drawn at 35% scale and 55% opacity, centred on the nozzle | Grows and slides back to its place behind the strike point | As in the icon |
| `anvil` | Revealed bead by bead, with bead crests, seams and ember heat on the newest layers | Seams close, and the layer lines fade into the clean artwork | As in the icon |
| `reflection` | Hidden | Fades in: the spark's warm light falls on the steel | As in the icon |
| `spark` | Hidden | Bursts from the strike point, scaling 0.2 → 1.15 → 1 | As in the icon |

![The layered playback: printing, the strike, at rest](images/printed-icon-layered.png)

- **Exactness check:** the last frame over the icon's background differs from `AppIcon-1024.png` by RMSE 0.16%, which is gradient rounding. CI can assert this with a threshold of 0.5%, so the animation always lands on the real icon.
- **Icon Composer's own export** (Alex, 2026-12-15) gives flattened renders per appearance: iOS Default, Dark, Clear and Tinted (each light and dark), and watchOS, 16–1024 px, about 10 MB.

  ![Icon Composer's renders: Default, Dark, Clear Light, Clear Dark, Tinted Light, Tinted Dark](images/printed-icon-composer-export.png)

  - **Not a base for the animation:** each image is flattened, with the rounded mask, the glass rim and the group's shadow baked in. The layers stay the base.
  - **The system's picture of the icon:** Default matches `build.py`'s flattened icon within RMSE 4% in the centre; the difference is the system's shadow and light. It's the reference for the Gallery's Compare (the printed mark beside the icon as iOS draws it), and for a finale that settles into the app-icon tile, picking the Default or Dark render to match the appearance.
  - **Dark wasn't the same as light:** with no Dark fill in `icon.json`, iOS 27 rendered Dark on a neutral near-black fill (`#201F20` → `#100F10`), not the blue graphite (`#2A3342` → `#171E27`). Fixed 2026-12-15 with an explicit Dark fill (question 6).
  - **Clear and Tinted** keep the spark brightest, as the README asks. They're not needed for the welcome.
- **Shaders, per layer:** each layer is its own view, so effects stay local:
  - `layerEffect` bead ridges on `anvil`;
  - a `distortionEffect` heat shimmer over `glow` while printing;
  - a `colorEffect` flicker on `spark`'s rays for a moment after the burst.

  They're optional polish; the Canvas version needs none. The Icon Composer group's neutral shadow could come back as a soft shadow under the anvil.

The rest of this section is the first prototype, which used `src/anvil.png` and `spark.png` only:
- **Data:** `toolpath.json` holds the canvas size, the layer height, and per layer its top, bottom and segments `[x0, x1]`. Each layer is sampled at its middle row, as a slicer samples at mid-height, and the direction alternates (serpentine).
- **Drawing each frame:**
  - the nozzle's position comes from the distance travelled, so its speed is constant, as a printer's is;
  - laid beads become a clip path (rounded rects), and the real `anvil` layer is drawn through it;
  - each bead gets a 2.5 px highlight on top and a shadow below;
  - the newest six layers are tinted ember, fading as they "cool";
  - a plain hot end of our own (a rod, a heater block and a brass cone with a glowing tip) rides the current point;
  - after the last layer, the spark layer scales in from 40% with its glow.
- **Cost:** up to ~80 rects and one image draw a frame, so it's cheap at 120 Hz on ProMotion (not measured on a device). The view stops its `TimelineView` when done, then shows a plain `Image`.
- **Prototype:** 180 frames at 60 fps (3 s) became a 38 KB MP4 and a 206 KB GIF.
- **Tuning:**
  - **Layer height:** 12 px gives 35 layers. At a 120 pt hero that's ~4 pt a layer, so the lines read. Thinner looks finer but blurs into a wipe.
  - **Duration:** 2–2.5 s, then the spark over 0.3 s.
  - **The end:** the finished icon should cross-fade from the layered look to the clean artwork in 0.2 s, so the icon at rest is exactly the brand. The prototype keeps the lines.
  - **Glow and reflection:** add them with the spark, from `export/icon-composer/`. The prototype skips them.
  - **The hot end:** keep it small and in neutral steel, so it never reads as part of the mark. The brand's rule "no nozzle in the icon" covers the artwork, not the animation around it.

### d) Real toolpaths, sliced
- **Model:** we extruded the traced outline 10 mm deep, 60 mm wide, standing upright (`mkstl.py`, ear-clipping caps).
- **Slicing:** OrcaSlicer's CLI (the installed app, `--slice 0`) needed a minimal machine and process JSON. Orca refuses relative E without `G92 E0` in `layer_change_gcode`. Result: 157 layers at 0.2 mm, 10,599 extrusion moves, 42 min estimated.
- **Playback:** a 60-line parser reduces the G-code to per-layer polylines tagged outer, inner and infill (`gcode2json.py`), and a `Canvas` plays them in an oblique view (row 5). It's the most convincing "printing", but the facets, the colours and the spark are gone.
- **Licence:** OrcaSlicer is AGPL. Using it as a build tool doesn't make its output AGPL, and our own OrcaCore or SlicerKit engine could do the same slice. Neither needs to ship for c.

### e) Metal shaders
- `layers.metal` is a `[[stitchable]]` `layerEffect` with a bottom-up reveal, round-bead ridges (`0.82 + 0.28·sin`) and heat near the print line.
- **Not compiled here:** Xcode 27.2 installs without the Metal Toolchain (`xcodebuild -downloadComponent MetalToolchain`); forge-ios's CI has it for its other Metal code.
- **Verdict:** a shader can't follow segments or draw the nozzle on its own, so it adds polish to c rather than replacing it.

### g) Lottie and Rive, for comparison
| | Licence | Notes |
|---|---|---|
| Lottie (`lottie-ios`, `lottie-android`, `lottie-web`) | Apache-2.0 for iOS and Android, MIT for the web (unverified) | Licences fit D-23. But it's a new dependency, authored in After Effects or a SaaS editor, and the toolpath can't come from our own source data |
| Rive | Runtimes MIT; the editor is proprietary SaaS with a free tier (unverified) | Same objections, plus a hosted editor in the asset pipeline |

Both are ruled out by "no new dependencies" and by D-63's "design happens in SwiftUI".

## Alex's questions

### Can the app icon have vector layers instead of PNGs?
- **Yes.** Icon Composer takes SVG and PNG layers, and the welcome animation, the web and Android all want vectors.
- **Auto-tracing isn't enough.** A 10-colour quantisation shows ~15–20 distinct facets, and the painterly gradients inside them don't survive tracing.
- **The faceted design suits a redraw:** each facet becomes a polygon with a linear gradient, the horn gets two curves, the spark becomes a star polygon with a radial core, and the glow and reflection become radial gradients.

| Option | What | Effort | Gives |
|---|---|---|---|
| 1. Keep the PNG layers; add a traced outline | `build.py` traces `anvil.png` (as here) | 0.5 d | Enough for c, c′, d and the SF Symbols layers. The icon is unchanged |
| 2. **A vector master** of the same design: `src/anvil.svg` (facets) and `src/spark.svg` | Redrawn by hand over the master (Sketch, Figma or Affinity), or by Claude placing the facet polygons and gradients, then checked against `preview.png` at 29 pt | 1–2 d of drawing, 0.5 d of pipeline | SVG layers for `Thingforge.icon`, exact Swift `Path`s (horn curves included), web SVG and Android `VectorDrawable`, a crisp mark at any size. Risk: a little less painterly than Gemini's render; Alex judges side by side |
| 3. Both | The PNGs stay the shipped icon until the vector master wins a side-by-side | as 2 | No risk to the shipped icon |

**Recommended:** option 3. The animation doesn't need to wait for it, because c draws the PNG layers and takes its toolpath from their alpha. When an SVG master lands, `build.py` traces the SVG instead, and nothing downstream changes.

### A live 3D model or G-code viewer in the welcome sheet, with touch?
**Decided (Alex, 2026-12-15): not for now; the welcome gets the animated view.** Kept for when a 3D viewer comes back.

- **What already exists:**
  - SlicerKit's `GCodePreview` (GCodeKitUI, already linked by forge-ios's Preview mode) takes `layers: Binding<ClosedRange<Int>>` and `move: Binding<Int?>`, and draws a tool marker at the move;
  - orbit and zoom come from sampo-3d;
  - `.gcodePreviewControls(.hidden)`, an environment value, hides its sliders.
- **Playback:** a `TimelineView` advances `move` and `layers` with no new API. The person can drag to turn the anvil while it prints.
- **What it needs:**
  - **A 3D anvil:** the 10 mm extrusion above (0.5 d), or a real faceted 3D anvil (1–2 d of modelling). The real one is also a printable model;
  - **G-code:** sliced at build time with a pinned profile, 0.2–0.3 mm layers, and bundled. That's ~300–470 KB, or ~80 KB compressed, and costs 0.5 d of pipeline;
  - **The welcome:** a playback driver, a framed viewport with a fixed home camera, Reduce Motion (the finished model, still), VoiceOver (one label, the orbit as an adjustable action or hidden) and a Gallery entry: 1.5–2 d;
  - **SlicerKit, likely:** a transparent background, a camera preset API, and maybe a "play" helper, in a SlicerKit release: 0.5–1 d.
- **Risks:**
  - Metal setup and G-code parsing on the very first screen, before anything else is warm;
  - memory;
  - a drag gesture inside a sheet (the welcome is full screen at compact width, so no swipe-to-dismiss conflict there; at regular width it's a form sheet);
  - it doesn't look like the icon: one filament colour, no facets, no spark, unless we add per-feature colours and the spark as an overlay.
- **Effort: 4–6 days in all,** against 2.5 for c.
- **Where it shines instead:** as a real, printable "Thingforge anvil" in the first-slice tour or a Thingforge Original. There, touch and real G-code teach the app.

### Effort, side by side
| | Printed mark (c) | Live G-code viewer |
|---|---|---|
| Build-time pipeline | 0.5 d (trace, toolpath JSON, coverage check) | 0.5 d (model, Orca or OrcaCore slice, pinned profile) |
| View and motion | 1.5 d (`PrintedMark` in ForgeUI, Reduce Motion, accessibility, snapshots) | 1.5–2 d (driver, framing, camera, accessibility) |
| Other repos | none | 0.5–1 d in SlicerKit, and a release |
| 3D model | none | 0.5 d extruded, 1–2 d real |
| Welcome and Gallery | 0.5 d | 0.5 d |
| **Total** | **~2.5 d** | **~4–6 d** |
| Plus the vector master (either path) | +1.5–2.5 d | +1.5–2.5 d (sharper horn; no change to the G-code) |

## Any subject, not only the icon
Alex asked to compare the techniques on vectors, text and other shapes. The engine takes any view: it renders the view once to an image, slices the image's alpha into layers, and plays the toolpath back over the image itself.

![Subjects by technique, each at 60% printed, then done: the icon, the wordmark, an SF Symbol and a vector shape; columns trim, reveal, beads, perspective, done](images/printed-icon-subjects.png)

_Rows: the icon, a wordmark set in SF Pro Rounded Heavy as a stand-in (Thingforge has no wordmark yet), the SF Symbol `cube.fill`, and a 12-point star of our own. Columns: b) trim, c) reveal, c′) beads, d) perspective, and the finished frame._

| Subject | Run-time toolpath | Trim | Best technique | Notes |
|---|---|---|---|---|
| The icon | 35 layers, 5.6 ms | From the traced outline | Reveal, then the spark | Use the build-time JSON, so the web and Android match exactly |
| Text (a wordmark, a title) | 14 layers at 12 px, 1.5 ms | Core Text glyph paths: reads as handwriting | Reveal or beads, **by object**, at a 6–8 px layer height | By layer, every letter grows from its feet at once and reads as a wipe; by object, the word is printed letter by letter |
| An SF Symbol | 46 layers, 1.3 ms | None: SF Symbols don't expose their paths | Reveal | The engine needs only the rendered image, so any symbol or view works |
| A vector shape of ours | 55 layers, 1.5 ms | Exact | Beads or perspective | Spiky shapes show the layer steps well |

- **Order: by layer or by object.** "By object" splits the subject at empty columns into parts (letters, separate shapes) and prints each part bottom to top before the next. It's the same idea as a slicer's sequential printing. Only the part being printed is hot.
- **Run-time cost:** the timings above are on this Mac, from a 1024 px render. A phone at 512 px should be faster, but that's unmeasured. The engine caches the toolpath per subject and size.
- **Limits:**
  - the subject must hold still while it prints, because it's a snapshot;
  - the very thin strokes of light text weights vanish between layers below a 6 px layer height;
  - very wide subjects make many short layers, so text wants a lower layer height than the icon.

## Controls: the Gallery entry
The entry is a Pattern, **Printed reveal**. Its parts map onto the entry page in `plans/done/ui-overhaul/phase-0/gallery.md`:
- **Variants** (the horizontal menu): Icon · Wordmark · Symbol · Shape · Your Text. Your Text adds a text field to the controls.
- **States** (tabs): Playing · Done · Reduced.
- **Toolbar:** Replay plays it again; Compare puts two techniques side by side.
- **Controls:** the Controls inspector on iPad, the Controls sheet on iPhone. Each control is one field of `PrintKnobs`, so the inspector, the snapshot matrix and the call site share one value.

![The wordmark at 55% printed under different knobs: default, layer height 6 and 24, line width 55%, no nozzle, perspective 0.6, other colours, by object at 12 and 6 px](images/printed-icon-knobs.png)

| Control | SwiftUI control | Range | Default | What it does |
|---|---|---|---|---|
| Technique | Segmented `Picker` | Reveal · Beads · Perspective · Outline | Reveal | Reveal draws the subject through the beads; Beads draws filament only; Perspective adds the prism's top faces; Outline is `trim` |
| Order | Segmented `Picker` | By Layer · By Object | By Layer (By Object for text) | As above |
| Progress | `Slider`, which pauses playback while dragged | 0–100% | — | Scrubs to any frame; Share takes an image of it |
| Duration | `Slider` with ticks | 1–5 s | 2.5 s | Time at 1× speed; a new token, `motion.duration.printedReveal` (2500 ms) |
| Layer height | `Slider` with ticks | 4–32 (of 1024) | 12; 6 for text | Fewer, thicker layers read as printing at small sizes |
| Line width | `Slider` | 50–100% | 85% | Bead height against the seam between beads |
| Nozzle | `Toggle` | — | On | The hot end; off for small places such as rows and buttons |
| Perspective | `Slider` | 0–1 | 0 | 0 is the front view; 1 is the oblique prism view |
| Easing | `Picker` | Linear · Standard · Decelerate | Linear | Applies to the whole timeline. A printer moves at constant speed, so Linear looks most real; the motion tokens' curves are there to compare |
| Cooling | `Slider` | 0–12 layers | 6 | How many layers stay hot behind the nozzle |
| Hot colour, filament colour | `ColorPicker`, with Reset | — | Ember, steel (`design/brand/color-roles.md` tokens) | Colours for beads and heat; Reveal keeps the subject's own colours |
| Finale | `Toggle` | — | On for the icon | The spark burst at the end |
| Ends as | Segmented `Picker` | Mark · Tile | Mark | Mark ends on the bare layers, as Alex asked for the welcome; Tile cross-fades into the app icon as iOS renders it (Icon Composer's Default or Dark), for the App Store video and the Gallery |

## Animation speed: one setting for our own motion
The Gallery plan already gives the Environment sheet's Motion row a speed slider (¼× to 2×), a Slow preset (5× slower) and Reduced. This makes that one setting that works the same in the Gallery and in debug builds of the app.

- **One value, in ForgeUI:** `MotionPolicy { speed: Double; reduced: Bool }` in the environment (`\.forgeMotion`), set once at the root.
  - Our animations ask it for their timing: token durations divided by `speed`, and our `Animation` helpers wrapped in `.speed(speed)`, SwiftUI's own modifier.
  - `PrintedReveal`'s timeline uses `duration / speed`.
  - Native motion (sheets, navigation, symbol effects) follows the device and isn't touched.
- **Reduce Motion always wins.** `reduced` is true when the device's Reduce Motion is on, or when the Gallery or Developer setting says Reduced. Speed can't make motion play under Reduce Motion; it only slows or speeds motion that's allowed. Patterns read `forgeMotion`, never `accessibilityReduceMotion` directly, so the override works everywhere. A lint rule in the kit's checks can enforce that.
- **In the Gallery:** the Environment sheet's Motion row, as planned (Normal 1×, a ¼–2× slider, Slow 0.2×, Reduced). Replay respects it, and the environment bar shows a small "0.2×" badge while it's not 1×.
- **In the app, debug builds only:** Settings › Developer › Animation Speed, with the same options and Simulate Reduce Motion.
  - It's stored in `@AppStorage` and wrapped in `#if DEBUG`, so release and TestFlight builds always run at 1×.
  - The Developer section itself shows in every build today (`DeveloperSettings.swift`), so this row needs its own `#if DEBUG`.
- **For tests:** a launch argument, `-ForgeMotionSpeed 0`, finishes our animations at once for UI tests. Snapshot tests render a fixed progress and don't depend on it.
- **Next to the Simulator's Slow Animations:** that menu slows everything in the Simulator, Core Animation included. Ours works on a device, slows only our patterns, and keeps native motion real, so the two complement each other.
- **Effort:** about 0.5 d (the environment value, the token helpers, the Gallery row, the Developer row).

## Recommendation and pipeline
**Use c, the printed reveal,** as a ForgeUI modifier, `.printedReveal(_ knobs: PrintKnobs, progress:)`, on any view. `PrintedMark` uses it with the icon's build-time toolpath and the spark finale, and c′ (beads) is a technique of the same engine. All of it is AGPL app code. Effort: ~2.5 d for the icon, plus ~1 d for any subject, by-object order and the Gallery controls, plus ~0.5 d for the speed setting: **about 4 days in all.**

| Step | Where | What |
|---|---|---|
| Source | forge `design/brand/icon/export/icon-composer/` (from `src/` through `build.py`) | `glow`, `anvil`, `reflection`, `spark`: the same layers as `Thingforge.icon`. SVG layers instead once a v2 vector master exists |
| Generate | forge `tools/icons/build.py`, a new `motion` step (MPL-2.0 code) | `export/motion/toolpath.json`: canvas, layer height, layers with segments, spark origin; `export/motion/{glow,anvil,reflection,spark}-512.png` (or HEIC), the four layers without the background; optionally `anvil-outline.svg` and a generated `AnvilOutline.swift` for b and the SF Symbols work |
| Check (forge) | the same step, in CI with the docs check | JSON decodes against a small schema in `spec/`; 20–60 layers; the beads cover ≥ 99% of the alpha above 50% and nothing outside it; the build is deterministic, so CI rebuilds and diffs; the last frame, composited over `background`, matches `AppIcon-1024.png` within RMSE 0.5% |
| Sync | forge-ios, like ForgeTokens | Copy into the app's asset catalog and `ForgeUI` resources with the forge commit; a CI check fails when the copies drift |
| Check (forge-ios) | ForgeUI snapshot tests and the Gallery | Snapshots at t = 0, 0.5, 1 (layered), done (clean icon) and Reduce Motion, at the welcome's sizes in light and dark; a unit test that the toolpath decodes and the nozzle's speed is constant |
| Licence | `design/brand/NOTICE.md` | The generated motion assets are brand, not licensed (D-23); the tools are MPL-2.0; no third-party code or assets |

**Reduce Motion and accessibility:**
- With Reduce Motion on, `PrintedMark` shows the finished icon, with an opacity fade of 0.3 s at most. It doesn't play when the Gallery's Motion switch says Reduced.
- `accessibilityHidden` stays as today; the title next to it carries the meaning.
- No haptics. The playback never loops on the welcome.

## Where it fits
| Place | How |
|---|---|
| **The welcome** (Gallery scene 9; D-49's one screen) | Replaces `Image("AppMark")` in `WelcomeView`: plays once when the welcome appears (~2.5 s, then the spark), without the background. The rows and Continue are usable at once; nothing waits on it |
| **The Gallery** | The Pattern entry "Printed reveal" (see Controls above), with Replay, Compare and the Environment's speed and Reduced settings |
| A print finishing | The spark alone bursting over the model's thumbnail, or a short replay of the mark in the "Print done" screen. Live Activities and widgets can't run a `TimelineView` playback: they use the still icon |
| Titles and the wordmark | A screen title or the wordmark printed by object on first appearance, in a few marketing moments only, never on everyday screens |
| An empty Library | A still frame, part-printed (t ≈ 0.6) with the hot end, as `ContentUnavailableView` art; it plays once when the action is taken. Not a loop |
| The App Store preview video | Rendered offscreen from the same view, as the prototype did: `ImageRenderer` frames, then `ffmpeg` (H.264, 30 or 60 fps). Store submissions need Alex (`guides/working-with-claude.md`, *Ask Alex first*) |
| The website's hero | Canvas 2D or SVG with CSS masks from the same `toolpath.json` and the two layer images (~60 lines of JS), with `prefers-reduced-motion` showing the still. Or the MP4 or WebM for a first version |
| Android, later | Compose `Canvas` from the same JSON (D-29) |

## Prototypes
- **Kept out of git:** in this session's `build/printed-icon/`, and copied to the session group's shared notes folder (`printed-icon/`): `trace.swift`, `proto.swift`, `layers.metal`, `mkstl.py`, `gcode2json.py`, `gcodeproto.swift`, `proto2.swift` (any subject, the knobs, by-object order, easing), `proto3.swift` (the four Icon Composer layers, with the exactness check), the Orca JSON, `toolpath.json`, the strips and grids, the MP4 and the GIF.
- **Recording:** `printed-icon-layered.mp4` (3.2 s, 51 KB) is the layered version.
- **Rebuilding the strips:** `swiftc -O trace.swift -o trace && ./trace <forge>/design/brand/icon/src/anvil.png . 12`, then `swiftc -O -parse-as-library proto.swift AnvilOutline.swift -o proto && ./proto <forge> frames seq`.

## Open questions for Alex
1. ~~The printed mark or the live G-code viewer?~~ Decided (Alex, 2026-12-15): the animated view; no 3D viewer for now.
2. Start a vector master of the icon (option 3, ~2 d), to judge side by side with the Gemini PNGs?
3. A printable Thingforge anvil model: the brand isn't licensed (D-23), so should it ship as a Thingforge Original under CC BY-NC-SA, or stay app-only?
4. Should the finished mark keep faint layer lines, or end exactly on the clean icon? We recommend the clean icon.
5. A Thingforge wordmark: none exists yet (the brand foundation is still to come). The prototypes set it in SF Pro Rounded, which only Apple platforms may use; the web and Android will need a wordmark of our own.
6. ~~The icon's Dark appearance?~~ Decided (Alex, 2026-12-15): match light. `Thingforge.icon` now has an explicit Dark fill, the same graphite, and `ictool` renders Dark pixel-identical to Default. Clear and Tinted are unchanged.

## What it means for us
- Feeds the UI overhaul's Gallery plan (scene 9, the starter pattern "What's New and welcome sheets", the entry page's Controls and the Environment sheet's Motion row, `plans/done/ui-overhaul/phase-0/gallery.md`) and D-49's welcome.
- A new motion token, `motion.duration.printedReveal`, goes into `design/tokens/motion.tokens.json` when the pattern is built.
- `design/brand/icon-direction.md`'s ideas for later (the spark as a motif, a simplified symbol) get a concrete pipeline here.
