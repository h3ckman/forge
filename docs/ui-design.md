# UI design: iPhone and iPad from day one, other platforms in mind

_Status: proposed (D-25, D-27, D-29), 2026-12-09. Alex wants a real iPad experience planned before any screen gets iPhone-shaped, with shared sizing, screens, and components; and the same product, native on each platform, on Android and the web later (`platforms.md`)._

The words on every screen: [`glossary.md`](glossary.md).

## Rules
1. **Design every screen for both devices at once.** No screen ships with only an iPhone layout.
2. **Lay out by the window, never by device.** Since iPadOS 26 every iPad app window is freely resizable and gets a menu bar, so an iPad window can be phone-narrow and a large iPhone in landscape is fairly wide. Don't branch on `UIDevice.userInterfaceIdiom`. On Apple platforms, Apple's size class (compact or regular, [HIG: Layout](https://developer.apple.com/design/human-interface-guidelines/layout#Size-classes)) decides the structure: tab bar or sidebar, split-view columns, sheet or inspector. Our layout classes (below) decide density inside a column.
3. **Changes of layout never lose state.** Resizing a window moves panels around; it doesn't reset the selection, the camera, or an unsaved edit (Apple's own guidance for resizable iPad windows).
4. **Same components everywhere.** A feature is built once as a layout-agnostic view; containers decide where it goes.
5. **System components first.** `TabView`, `NavigationSplitView`, `.inspector`, sheets, and toolbars pick up Liquid Glass, Dynamic Type, keyboard focus, and pointer support for free. Custom chrome only on the 3D canvas.
6. **Unique per platform, unified as a product.** Layout classes, tokens, domain icons, words, and flows are shared across platforms; components and materials are each platform's own (`platforms.md`).
7. **Settings come from the engine.** The full settings list is rendered from the slicer engine's schema; Forge never hard-codes an engine's setting names.
8. **Engine-neutral screens.** Every screen works with any linked slicer; features the current engine doesn't have are hidden, not broken; every result says which slicer made it.
9. **Look around before designing.** Before a screen or control, review how other apps on the web and mobile handle the same job (Fluidd, Mainsail, Mobileraker, OctoApp, Bambu Handy, OrcaSlicer, and more: `research/ux-landscape.md`), note what's best and what's unique, and record what Forge takes from it.

## Layout classes
Our own breakpoints, one table for every platform, in density-independent units (points on Apple ≈ dp on Android ≈ CSS px). They follow the window size classes Android and Material Design define, so the Android and web apps inherit the same breakpoints, but they're our own layout classes, never called size classes ([HIG: Layout, Size classes](https://developer.apple.com/design/human-interface-guidelines/layout#Size-classes)): Apple's size class is compact or regular, set by iOS from the device, window and multitasking, and its containers (`NavigationSplitView`, `.inspector`) switch on it. Layout classes only decide density inside a column; the two can disagree (an iPhone in landscape is wide but compact).

| Class | Window width | Typical windows | Workspace arrangement |
|---|---|---|---|
| **Compact** | < 600 | iPhone portrait; a narrow iPad window | Canvas full screen; inspector in a resizable bottom sheet; navigator is the screen before |
| **Medium** | 600–839 | iPad mini and 11-inch iPads in portrait; a half-screen iPad window | Canvas + inspector side by side; navigator in a collapsible sidebar |
| **Expanded** | 840–1199 | 11-inch iPad Air in landscape (1180); a two-thirds window | Navigator (collapsible), canvas, inspector |
| **Large** | ≥ 1200 | 11-inch iPad Pro in landscape (1210); 13-inch iPads in landscape; an external display | All three pinned, with room for Compare beside the inspector |

**Compact height** (< 480, e.g. a phone in landscape): canvas first, the inspector as a narrow side panel over the canvas; never a bottom sheet that would cover half of a short screen.

One helper (`WorkspaceLayout` in `ForgeUI`, from the container's size via `onGeometryChange`) computes the class so every container agrees. The class names and numbers live in the design tokens, so Compose and CSS later use the same table. Tune the numbers on real devices; change them in the tokens, not in views.

## App structure
- **Top level:** a `TabView` with the sidebar-adaptable style: Discover · Create · Library · Printer, with Search as the system search tab in its own circle at the bar's trailing end: the HIG's button appearance for a search tab, which focuses the field at once ([HIG: Search fields](https://developer.apple.com/design/human-interface-guidelines/search-fields)). While the field is active and nothing is typed, it shows Browse (D-33 update, 2026-12-15). Settings opens from a toolbar button, and from the bottom of the sidebar. A tab bar when compact; a sidebar otherwise, which also lists Library's sections, its folders and the printers directly. The tab bar shrinks as a page scrolls; the current-print bar sits above it while something prints, and moves inline beside it once it shrinks, except on Create's camera page. (On Android: Material's navigation suite with the same five destinations, switching between a bottom bar, a rail, and a drawer by the same layout classes.) Screen-level detail: `forge-ios/docs/app/navigation.md`.
- **The Workspace** (called **the plate** in the apps' words since the navigation rework, D-33 update 2026-12-12) is where a project's plate is prepared, sliced, previewed, compared, designed, and printed. It has three regions and five modes:
  - **Navigator:** iterations, plates, and objects (with per-object settings badges).
  - **Canvas:** the 3D view for the current mode.
  - **Inspector:** slicer, printer, process, and filament; object and modifier settings; slice summary; parameters in Design mode.
  - **Modes:** Prepare (arrange and edit the plate) · Preview (sliced layers) · Compare (two slices side by side) · Design (model creation) · Print (send, then monitor).

### Expanded and large (iPad landscape)
```
┌──────────────┬───────────────────────────────────────────┬───────────────────┐
│ Navigator    │ ◀ Prepare | Preview | Compare | Design ▶  │ Inspector         │
│              │               [ Slice ⌘R ]  [ Print ⌘P ]  │ Slicer   Orca 2.5 │
│ v003 arches  │                                           │ Printer  Ender 3  │
│  ▸ Plate 1   │            3D canvas                      │ Process  0.12 Fine│
│    tower.stl │      (Pencil: precise gizmo drags)        │ Filament PLA+     │
│    lid.stl   │                                           │ ───────────────── │
│ v002         │                                     ▲     │ Layer height 0.12 │
│ v001         │                                     █ L84 │ Walls 3 Infill 15%│
│              │                                     ▼     │ Supports  tree    │
│ + Add model  │ [layer scrubber appears in Preview]       │ 1 h 52 m · 18 g   │
└──────────────┴───────────────────────────────────────────┴───────────────────┘
```

### Compact (iPhone)
```
┌─────────────────────────┐
│ ‹ v003   Prepare ▾   ⋯  │
│                         │
│       3D canvas         │
│                       ▲ │
│                       █ │  ← vertical layer scrubber in Preview
│                       ▼ │
│ ┌─────────────────────┐ │
│ │ ▬  Ender 3 · 0.12 · │ │  ← sheet: small / medium / large
│ │    PLA+   [ Slice ] │ │     canvas stays usable at small and medium
│ └─────────────────────┘ │
└─────────────────────────┘
```
The sheet uses detents with background interaction enabled up to the medium detent, like Maps: the canvas stays interactive while settings are open.

## Choosing a slicer
Forge links every engine it ships (OrcaSlicer first, PrusaSlicer after SlicerKit's gate G2) and lets people choose, per plate (D-27).
- **Where:** a default in Settings › Slicing; the **Slicer** row at the top of the inspector for the current plate. The picker lists each linked slicer with its version and license, and a one-line note on what it's known for.
- **Switching:** the plate, the printer model, and the common settings (layer height, walls, infill, supports, brim, temperatures) carry over; Forge picks the matching printer and the nearest process in the other slicer's profiles, then shows a short sheet: what carried over, what didn't, and what was picked. Nothing changes silently.
- **Results always say which slicer made them** ("1 h 52 m · 18 g · OrcaSlicer 2.5.3"), and so do slice records (`slice.json`).
- **Features follow capabilities:** if the current slicer lacks one (say, organic supports), its controls are hidden and a note explains why.
- **Words:** the UI says *slicer*, never *driver*: on a 3D printer, drivers are the stepper drivers on the mainboard.
- **Experimental slicers:** if SlicerKit's native engine gets far enough (D-32), Settings › Experimental adds *Native (Beta)* to the picker, with a Beta badge wherever it's chosen. Its draft previews could also drive the live split below on devices too slow to re-slice with Orca.

## Settings from the engine's schema
- **Common settings** first: the same controls for every slicer, mapped to each engine's own keys by SlicerKit.
- **All settings** below: rendered from the engine's schema with its own groups, labels, units, limits, and tooltips; searchable; filtered by the engine's modes (simple, advanced, expert). Changed values show an override badge and a reset.
- The same schema renders the same settings on Android and the web later, so nothing is re-typed per platform. (`SlicerKitUI` may provide this form later; until then it lives in `ForgeUI`.)

## iPad-first features
These come cheap once the regions exist, and they're why the iPad version is worth having.
- **Compare:** two slices side by side (0.12 vs 0.16 mm, supports on vs off, two orientations), with linked cameras, linked layer scrubbers, and a difference table: time, filament, support volume, layer count, warnings. Desktop slicers make you flip back and forth for this.
- **Compare across slicers:** the same plate sliced by OrcaSlicer and by PrusaSlicer, side by side, with the same table. Sliced one after the other, never at once (memory). After G2.
- **Live split, model | sliced:** Prepare on the left, Preview on the right; changing a setting re-slices after a short pause and the right side updates. Only where the device's budget allows (SlicerKit's `estimate()`); otherwise a Slice button.
- **Design beside the canvas:** parameters and constraints in the inspector, the model updating live in the canvas (`design-pipeline.md`). Pencil for sketching once the parametric kernel exists.
- **G-code and 3D, linked:** select a move to highlight its line, or scrub lines to move the toolhead marker. For power users.
- **More than one window:** open two projects side by side, or a Printer window (webcam, status, tunes) next to a Workspace. Each window has its own Workspace state (`WindowGroup` keyed by project).
- **External display:** the canvas full screen on the monitor, controls on the iPad (later).
- **Keyboard and pointer:** ⌘O import, ⌘R slice, ⌘P print, ⌘E export, ⌘1–5 modes, space toggles Prepare/Preview, arrows nudge the selection, ⌘Z undo. Commands appear in the iPad menu bar. Hover highlights, context menus, drag and drop from Files and between windows.
- **Apple Pencil:** precise gizmo drags while fingers orbit the camera; double-tap or squeeze cycles move, rotate, and scale; hover preview on supported iPads; later, painting supports and seams, and sketching.

## Words people read
One word for each thing, on every screen, in help and in Shortcuts (forge-ios#227). Code and folder names may differ (`Workspace`, `ProjectsStore`); what people read doesn't.

| Word | Means | Not |
|---|---|---|
| **Library** | The tab, and everything it holds: folders, projects and files | "Projects" as a place |
| **Project** | A folder holding a model and what was made from it: prints, captures | |
| **Model** | A 3D file you can print: STL, 3MF, OBJ | "part" (except Create's *Part* goal), "object" (except one item on the plate) |
| **Print** | A sliced file ready for the printer (G-code), and printing it | "slice" as a noun |
| **Capture** | What Create's camera kept: photos, sizes, a walk-around | "scan" for the files |
| **The plate** | Where models are arranged, sliced, previewed and sent: *Open on the Plate*, *New Plate* | "Workspace" |

Each kind keeps one symbol: a project `folder`, a model `cube`, a print and slicing `square.stack.3d.up`, a capture `camera`, a new plate `square.dashed`.

## Components
The first three are built as specs every platform implements: forge `design/components/` (printer-state badge, slice summary, number entry).
**Buttons, empty states and tips** follow one rule each, with the platform's own controls: a button's style comes from its role (primary, secondary, text) and its size from whether it fills its column (large) or sits at its own width (one small size; `design/components/buttons.md`), an empty state has one primary button and text buttons (`empty-state.md`), and every tip has one style (`tips.md`).
Feature views know nothing about where they sit. Containers arrange them per class and mode.
| Component | Used in | Notes | Android / web later |
|---|---|---|---|
| `PlateCanvas` | Prepare, Design | RealityKit; gizmos; overhang tint; drop target | Filament or Vulkan / WebGPU |
| `GCodeCanvas` | Preview, Compare | GCodeKitUI's `GCodePreview` plus Forge chrome | Same preview data and feature colors |
| `LayerScrubber` | Preview, Compare | Vertical when compact, along the canvas edge otherwise; can be linked to another | Slider |
| `ObjectList` | Navigator | Selection drives the canvas and the inspector | List |
| `SlicerPicker` | Inspector, Settings | Linked slicers with version and license; triggers the carry-over sheet | Same |
| `CarryOverSheet` | Switching slicers | What carried over, what didn't, what was picked | Bottom sheet / dialog |
| `SettingsInspector` | Inspector | Common settings, then all settings from the schema; object settings | Side sheet / panel |
| `ProfilePicker` | Inspector, first run | Printer, process, filament for the current slicer | Same |
| `SliceSummary` | Inspector, Compare | Time, filament, warnings, slicer and version | Same |
| `ParameterPanel` | Design | Generated from the parameter schema | Same |
| `PrinterStatusCard`, `WebcamView` | Printer, Print mode, mini-player | Same views at different sizes | Same |

- **State:** one `@Observable` `WorkspaceModel` per window (selection, mode, slicer, slice results, camera). Navigation follows selection, so the same model drives the three-column and the stacked layouts.
- **Packages:** `ForgeUI` (layout helper, tokens, shared controls), `ModelViewer` (canvases), feature packages on top.

## Design system: unique but unified
In plain terms: **the look and behaviour are shared, the code that draws them is native.** Each design value (a colour, a spacing step, a corner radius) is a named **token** written once in a file; a generator turns that file into Swift for iOS and later Kotlin and CSS, so changing a value changes it everywhere. A **shared component** is a shared *spec* (name, parts, behaviour, states), built natively on each platform (a SwiftUI view, a Compose function), not shared UI code. What is shared as code: the engines, file formats, portable logic, and custom-drawn surfaces such as the 3D canvas.

**Android leans Forge, not stock Material (Alex, 2026-12-11):** Forge's own look (layouts, components, colours, the canvas, the iOS-first feel) leads on Android too, built on Compose with Material 3 heavily themed. Android's must-haves stay native: the back gesture and system navigation, system sheets and permissions, notifications, TalkBack and font scaling.

- **Tokens** (forge `design/tokens/*.tokens.json`, DTCG 2025.10 format, light, dark and increased-contrast values in `$extensions.forge.modes`; Swift values generated into forge-ios `ForgeTokens` (`forge-tokens`), mapped to SwiftUI in `ForgeUI`; Compose and CSS later): layout classes; an 8-point spacing scale; radii; color roles (brand accent, surfaces, printer states: idle, heating, printing, paused, error, done); brand colours from the icon (bronze, steel, the ember line, a cold-to-hot temperature scale), kept for later features and unused until a screen earns them; **G-code feature colors** (outer wall, inner wall, infill, solid infill, top surface, bridge, support, travel, …), so a preview looks the same whatever slicer or platform made it; motion durations and curves.
- **Type:** roles (title, headline, body, caption, numeric) mapped to each platform's system styles (Dynamic Type on Apple, the Material type scale on Android); no custom body fonts.
- **Icons:** domain icons drawn once as SVG and exported per platform; SF Symbols for generic chrome on Apple, Material Symbols elsewhere (SF Symbols are licensed for Apple-platform apps only).
- **The accent:** on Apple platforms it's the app's `AccentColor`, read as the tint (`.tint`, or ForgeUI's `tintColor` where an API needs a `Color`), never named in views ([TintShapeStyle](https://developer.apple.com/documentation/swiftui/tintshapestyle)); tokens give product colors only (printer states, the heat scale, G-code features), never copies of iOS's system colors.
- **Materials:** on Apple platforms, Liquid Glass on the control layer only, and standard materials for the content layer: content over a picture uses a standard material with hierarchical text styles, and clear glass only over rich media, dimmed when it's bright (forge-ios rule 33, [HIG: Materials](https://developer.apple.com/design/human-interface-guidelines/materials), [Applying Liquid Glass to custom views](https://developer.apple.com/documentation/swiftui/applying-liquid-glass-to-custom-views)). Material's tonal surfaces on Android. Canvas controls float over the 3D view on both.
- **Targets and accessibility:** 44 pt minimum hit targets (48 dp on Android); VoiceOver and TalkBack labels; Reduce Motion respected; text scales to the largest accessibility sizes.

## The 3D canvas, the same everywhere
| Action | Touch | Pointer | Keyboard |
|---|---|---|---|
| Orbit | One-finger drag on empty space | Drag on empty space | Arrow keys with ⌥/Alt |
| Pan | Two-finger drag | Right- or middle-drag; two-finger trackpad scroll | Shift + arrows |
| Zoom | Pinch | Scroll wheel; trackpad pinch | ⌘/Ctrl + plus or minus |
| Select | Tap | Click | Esc deselects |
| Move / rotate / scale | Drag the selected object across the bed, or drag a handle; long-press picks up any object; the Pencil grabs directly with finer snapping | Drag | Arrows nudge the selection; M, R, S pick the tool; F lays on a face |
| Undo / redo | Two-finger tap / three-finger tap | Menu bar | ⌘/Ctrl + Z / ⇧⌘Z |
| Tool cycle | Pencil double-tap or squeeze | — | M, R, S |
| Reset view | Double-tap empty space | Double-click the background | ⌘/Ctrl + 0 |

_Updated 2026-12-10 after the 3D-controls review (`research/ux-landscape.md`, "Plate canvas"): reset moved from a two-finger double tap to a double tap on empty space, because a two-finger tap now undoes (Nomad, Procreate); drags on the selected object move it (PrusaSlicer, Quick Look). The numbers (orbit rate, snapping steps, home view) are in forge-ios `docs/features/workspace.md`, shared with SlicerKit's G-code preview._

## Testing all sizes
- Every screen has Xcode previews at the compact, medium, expanded and large layout classes, plus compact height, and at a large accessibility text size.
- Snapshot tests keep a reference picture only where it can catch something no other one can. Every screen snapshots compact, expanded and compact at an accessibility text size, in light mode. Medium, large, compact height and dark mode are added where the screen's layout or colours branch there, and each extra state is snapshotted once at compact, plus expanded where its layout changes. Shared components get every class once, in their own suite. A screen that gains a branch on a class gains that snapshot in the same change. Every class is still designed and previewed. The app repos say how their snapshots are drawn (forge-ios `docs/ui/snapshot-tests.md`).
- UI tests run on an iPhone and an iPad simulator.
- Accessibility: VoiceOver labels on canvas controls, a spoken summary of the current layer and of the slice, Reduce Motion respected.

## Build order
1. **Phase 1:** the sidebar-adaptable tab shell; Printer and Projects screens at every class; `ForgeUI` with the layout helper; the first tokens (layout classes, spacing, color roles) and the token-to-Swift generator.
2. **Phase 2b:** the Workspace in Prepare and Preview; inspector as a sheet when compact; schema-driven settings; G-code feature-color tokens; keyboard shortcuts and menu-bar commands.
3. **Then:** Compare, multiple windows, Pencil gizmo handling.
4. **After G2:** the slicer picker, the carry-over sheet, Compare across slicers.
5. **Phase 5:** Design mode.
6. **Later:** external display, linked G-code view; domain icon set exported for other platforms when Android starts.

## Mac and Vision Pro
An iPad app runs on Apple silicon Macs as is ("Designed for iPad"), which gives a Mac presence for free once the iPad layout is good; Mac Catalyst only if that falls short. On Vision Pro the iPad app runs in compatibility mode first; a native volumetric G-code preview is a later idea.

## Sources
- [WWDC25: Elevate the design of your iPad app](https://developer.apple.com/videos/play/wwdc2025/208/)
- [What's new in iPadOS 27](https://developer.apple.com/ipados/whats-new/) (windowing and the menu bar arrived in iPadOS 26)
- [WWDC25: Build a SwiftUI app with the new design](https://developer.apple.com/videos/play/wwdc2025/323/)
- [Android window size classes](https://developer.android.com/develop/adaptive-apps/guides/use-window-size-classes)
- [Design Tokens specification 2025.10](https://w3.org/community/design-tokens/2025/10/28/design-tokens-specification-reaches-first-stable-version/)
