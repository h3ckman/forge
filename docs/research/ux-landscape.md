# UX landscape: how other apps do it

_Started 2026-12-09. Research, refreshed as we go; each review carries its date._

**The practice (every app, every platform):** before designing a screen or control, look at how the apps below handle the same job, on the web and on mobile. Note what's best in class, what's annoying, and anything unique worth considering. Then design ours, and record the reasoning in a line here. Learn from them; never copy their code, artwork, or text (licenses vary: Mobileraker is source-available for non-commercial use, others are proprietary).

## Who to look at, by area

| Area | Look at |
|---|---|
| Printer control and monitoring | Fluidd (web), Mainsail (web), Mobileraker (iOS/Android, Klipper), OctoApp (iOS/Android), KlipperScreen (touchscreen), OctoPrint (web), Bambu Handy, Prusa app (Prusa Connect), SimplyPrint, Obico |
| Plate, model controls, slicing settings | OrcaSlicer, PrusaSlicer, Bambu Studio, Cura, Kiri:Moto (web), PalmSlice (iOS, archived), CubbySlicer (web) |
| 3D navigation and touch/Pencil | Shapr3D (iPad CAD), Nomad Sculpt, Apple's Reality Composer and Quick Look |
| Scanning | Apple's Object Capture sample, Polycam, Scaniverse, KIRI Engine |
| Design from parameters or text | Tinkercad, OpenSCAD customizers (Thingiverse Customizer, MakerWorld's parametric models), Orca's Design tab |
| Catalogue and discovery | Printables, MakerWorld (and inside Bambu Handy), Thingiverse, Thangs, MyMiniFactory, Cults3D |
| Notifications and Lock Screen | Mobileraker (Live Activities), Bambu Handy, Prusa app |

## What to note for each
Navigation and where things live · how much is on one screen · gestures and shortcuts · how errors and long jobs are shown · what works one-handed on a phone and what uses an iPad's space · accessibility (text size, VoiceOver) · one thing they do better than anyone · one thing that annoys.

## Reviews
_Add one short entry per review: date, app and version, area, three to five bullets, and what Forge takes from it (or avoids). Example shape:_

- **YYYY-MM-DD · Fluidd 1.38 · printer control:** … → Forge: …

- **2026-12-09 · Fluidd 1.38.1 (web) · printer control:**
  - One dashboard of cards (status, webcam, thermals with a live chart, toolhead, macros, console, G-code preview). An "Adjust layout" mode lets you drag cards between up to four columns and hide them. It shows four columns on a wide screen, two on a tablet and one on a phone; the rest (files, history, config, settings) sits in a side nav.
  - Temperatures: one row per heater (actual and target) with a shared chart. Presets are one tap from the thermals card. The toolhead card can be a cross, bars or circle, with fixed step sizes.
  - Safety: E-stop is a red button in the top bar on every page and **does not ask for confirmation by default** (opt-in setting, checked in source). Elegoo's support wiki blames many "shutdown due to webhooks request" halts on accidental Fluidd E-stop presses. Cancel always confirms, and so does excluding an object.
  - Files: list with thumbnails, upload by drag and drop, job queue, and reprint from history. The webcam card supports MJPEG, HLS and WebRTC. The G-code preview can follow the live print and now colours by feature, speed or fan.
  - Best: everything for one printer on one screen on desktop, plus "pause at layer". Annoying: on a phone it becomes one long column of desktop cards. Accidental E-stop presses on phones are a common complaint about web UIs in general (seen on Duet forums; not checked for Fluidd).
  → Forge: take the heaters-plus-chart pairing and reprint from history. Avoid an unguarded E-stop in the toolbar and a user-built card wall as the only layout.

- **2026-12-09 · Mainsail 2.19.0 (web) · printer control:**
  - Like Fluidd, but the **status panel is pinned first** at every size. Separate panel layouts per class: mobile (one column), tablet (two), desktop (two) and widescreen (three), each reorderable and collapsible. **On mobile the webcam is hidden by default** (checked in source).
  - The best set of guards of any web UI: confirm on E-stop, cooldown, power devices and cancel (all off by default); **lock sliders on touch devices** (on by default, they relock after 1.5 s); hide axis controls during a print; hide the upload-and-print button.
  - ETA is the average of chosen sources (file progress, filament, slicer). Presets include custom G-code. Macros can go in groups that show by printer state. Shows progress in the browser-tab icon.
  - Best: per-class layouts and touch guards. Annoying (inferred from the guards it needed): sliders changed while scrolling, and jog buttons tapped by accident mid-print.
  → Forge: the status panel always first; no free sliders for temperatures or speeds; motion hidden while printing; macro groups that follow printer state.

- **2026-12-09 · Mobileraker 2.9.16 (iOS/Android, Flutter) · printer control:**
  - A printer overview, then a dashboard of cards per printer. Phone: swipeable tabs, up to five for Supporters. From 720 dp wide: a navigation rail, a free card layout and list-detail for files. Supports the new iPhone Duo hinge (2.9.15). The app bar reads e.g. "Dashboard · Printing 45%".
  - Temperatures: cards with presets (PLA/PETG/ABS defaults; presets can run G-code). A reviewer disliked the temperature slider; a "number entry mode" exists. Speed/flow/limit cards have an input lock. Macros are a grid of tiles with groups and a "Recent" chip.
  - Safety: **E-stop confirmation is on unless you turn it off**. Printer actions confirm, and **a long press skips the confirmation**.
  - Live Activity and Dynamic Island with the file thumbnail and the system glass style, plus a watchOS Live Activity. Remote push needs the Companion on the Pi; forum users report iOS alerts arriving minutes late. "Print again" offers recent files while idle. Spoolman throughout.
  - Best: the most complete native Klipper app, with good tablet work. Annoying: features split between free and paid, and notifications that depend on the Companion.
  → Forge: take the state in the title, number entry over sliders, "print again", the thumbnail in the Live Activity, and list-detail files on iPad. Avoid paying for layout. Licence: source-available, non-commercial; ideas only, no code (D-23).

- **2026-12-09 · OctoApp 3.2.32 (iOS/Android/Wear OS/watchOS) · printer control:**
  - Organised as three workspaces: Connect, Prepare (heat, filament change, levelling) and Print (monitor and tune). Starting a print switches to the Print workspace. Controls are reorderable widgets (reorderable per a beta changelog; current details unverified). Supports Moonraker, OctoPrint, Bambu and Elegoo.
  - Webcam: multiple cameras, pinch zoom, and a **data-saver mode** (snapshots instead of a stream, for cellular). Snapshots go into notifications. Webcam and progress widgets on the Home Screen (Supporter perk), and a watchOS app with the webcam.
  - The Live Activity starts automatically through its server plugin; past releases fixed activities stuck at 0%. New in 3.2.31: a **"bed has cooled down" notification**. Klipper exclude-object and live stats.
  - Confirmation behaviour and the phone vs tablet layout: not verified (no public docs found). Rated 4.9 on the App Store; reviews praise the developer's responsiveness and the system integration.
  → Forge: take the idea of a workspace that changes with the job (prepare vs print), a data-saver webcam over Tailscale, snapshots in notifications, and "safe to remove the part" when the bed has cooled.

- **2026-12-09 · Bambu Handy (iOS/Android, June 2026 redesign; version not checked) · printer control:**
  - The Device page puts the camera at the top, then progress, nozzle and bed temperatures, and filament (AMS). Since June 2026, speed and the light are on the main screen. The light turns on when you watch the camera; full-screen video works in landscape.
  - Starting a print from MakerWorld: a "prepare to print" sheet with the plate, automatic AMS slot mapping (editable), toggles for bed levelling, flow calibration and timelapse, and "Print Parts" to print only some objects. This is the closest thing to a preflight in any app reviewed.
  - Has AI failure-detection alerts and skip parts during a print, but only for jobs sent from the slicer. Has a Live Activity, but users call it thin (just "Printing" and a bar), and one report describes it stuck on an old print.
  - Annoying: camera regressions after updates, the layer count removed in the redesign, slow cloud notifications (one user cites ~20 min) and an iPad device-picker bug. Everything depends on the cloud unless the printer is in LAN mode.
  → Forge: take camera-first while printing, the toggles in the start sheet, and printing only some objects. Avoid a thin Live Activity and dropping the layer count.

- **2026-12-09 · Prusa app 1.16.10 (Prusa Connect, iOS/Android) · printer control:**
  - A list of all printers (status, temperatures, loaded filament, job), then a printer detail screen (status, current job, history, last camera snapshot). A Queue tab (1.16.7). The new version adds **quick-access control tiles** and better use of tablet space.
  - Controls: start, pause and stop; set temperature, speed, flow and position. Starting a print: pick a file in team folders or Printables, pick a printer, start. EasyPrint slices on the phone. Setup by QR code on the printer screen, with Wi-Fi sent over NFC.
  - Confirmation dialogs: not verified. No Live Activity yet (the developer says it is planned).
  - Annoying (3.8 stars): needs the cloud (Connect Local support only just arrived), tap targets too small in the queue, duplicate notifications with no quiet hours, and reported "printer offline" flakiness.
  → Forge: take the multi-printer list showing loaded filament, and setup by QR code (already planned for the API key). Avoid small tap targets (44 pt minimum) and notifications with no per-printer quiet hours.

- **2026-12-09 · KlipperScreen 0.4.7 (Pi touchscreen) · printer control, briefly:**
  - A grid of big icon buttons on the main menu, plus a separate menu while printing. Temperatures in the top bar. An action bar down the side (back, home, E-stop, plus one shortcut you choose: lock, macros, camera, LEDs).
  - Move distances are configurable (0.1–50 mm); preheat presets live in the config file; **E-stop confirmation is off by default**; shutdown and reboot always ask while printing; a **screen lock** prevents stray touches.
  - Best: large targets and the lock. Annoying: you set it up in files, not on the screen.
  → Forge: take the touch lock idea for a phone left propped on the bench (the webcam full screen with controls locked).

- **2026-12-10 · OrcaSlicer 2.5.3 (desktop) · plate and 3D controls** (forge-ios#12; behaviour from the wiki and its public source, no code read for reuse):
  - Left-drag orbits, middle or right drag pans, the wheel zooms, all remappable; Ctrl+0…7 jump to fixed views. Tools by key: M move, R rotate, S scale, F lay on face, C cut; A arrange, Q auto-orient, D drop to bed. Arrows nudge 10 mm (Shift 1 mm); Page Up/Down rotate 45°.
  - Snapping only with Shift while dragging (1 mm, 5 %); the rotate ring snaps to 5° near its outer ticks and 45° near its inner ones. Move arrows start outside the object's bounding box.
  - Lay on face shows the candidate faces as see-through white planes; the one under the cursor brightens; click to lay it down. Objects always rest on the bed.
  - Outside the volume, only the part outside is darkened (per pixel) and slicing is blocked with a warning.
  - Annoying: objects dragged far off the plate are hard to find again.
  → Forge: take the M/R/S/F keys, arrows that start outside the object, faces shown as candidates, objects that always rest on the bed, and blocking Slice with a reason. Darkening only the outside part needs a custom shader: a follow-up (v1 tints the object and reddens the volume edges).

- **2026-12-10 · Bambu Studio 02.09 and PrusaSlicer 2.9.8 (desktop) · plate and 3D controls:**
  - Bambu: Orca's lineage and controls, the same darkening outside the volume; no explicit "Drop to bed" (users ask for it), and many users don't realise lay on face needs a click on a face after choosing the tool.
  - Prusa: dragging an object moves it even with no tool chosen; Ctrl-click adds to the selection; Shift snaps (1 mm, 5 %); rotation snaps by where the cursor sits on the ring (outer ticks 5°, inner 45°), no modifier needed. A sidebar panel takes exact position, rotation, scale and size, with world/object coordinates in expert mode and reset arrows per field. Objects may sink below the bed on purpose.
  → Forge: drag the selected object straight across the bed; a numeric inspector (position, rotation, size, scale, keep proportions) with exact values that never snap. Lay flat says what to do next on screen. Sinking stays out of v1.

- **2026-12-10 · Shapr3D and Nomad Sculpt (iPad) · touch and Pencil:**
  - Shapr3D: one finger orbits, two pan, pinch zooms; a view cube resets. Move/rotate handles with tappable values to type exact numbers; snapping (5°, whole units) that users find hard to read and want a way to override. Undo is a three-finger swipe (two-finger tap is promised). Pencil and fingers at once: Pencil picks and sketches, fingers move the view.
  - Nomad: one finger on empty space orbits, on the mesh it sculpts; two fingers pan and zoom around the point between them; double-tap empty space frames the scene. **Two-finger tap undoes, three-finger tap redoes.** A per-input matrix (finger, Pencil, mouse) decides what moves the camera and what drives tools.
  → Forge: two-finger tap undo and three-finger tap redo; double-tap empty space resets the view; the Pencil always grabs (objects and handles, finer snapping) while fingers keep the camera; Pencil double-tap or squeeze cycles move, rotate, scale. Avoid snapping you can't see: the readout shows the snapped value while dragging, and the snapping toggle sits in the canvas toolbar.

- **2026-12-10 · AR Quick Look, RealityKit (iOS 27 SDK) · object gestures:**
  - Quick Look: a swipe turns the model, pinch scales; in AR one finger drags across the surface, two-finger twist rotates, double-tap resets.
  - RealityKit's `ManipulationComponent` is visionOS-only; `realityViewCameraControls` orbits the whole view and can't tell a drag on a handle from a drag on empty space, so a plate editor writes its own gestures.
  → Forge: our own camera and gestures over a `RealityView` (forge-ios `docs/features/workspace.md`).

- **2026-12-10 · iPad Orca ports and Pikaslice · touch slicing:**
  - OrcaPad (early TestFlight) and Orca Slicer Mobile 0.4.0 (TestFlight review) aren't on the App Store; Orca Slicer Mobile uses hold-and-drag to move objects and move/rotate/scale handles. People in OrcaSlicer's mobile thread say desktop-sized move handles are hard to grab on a phone.
  - Pikaslice 5.2 (shipping, 3.9★): rotation snaps to 15°; reviews call moving meshes "kinda wonky" and finger/Pencil navigation unpolished.
  → Forge: 44-point handle targets, but a touch on the object itself wins over a handle behind it; a long press picks up an unselected object; 15° rotation steps by default.

- **2026-12-10 · Cura 5 (desktop), briefly:** snap rotation on by default in 15° steps; "Lay flat" picks the flattest face automatically, "Select face to align" is manual; models outside the volume get grey/yellow stripes over the whole model.
  → Forge: both lay-flat paths, Automatic and pick a face.

## Printer tab: what Forge takes (2026-12-09)
_For forge-ios#1. Based on the reviews above; the web UIs and KlipperScreen leave E-stop unconfirmed by default, Mobileraker asks by default._

**At a glance, compact (iPhone)**, top to bottom, and changing with the printer's state rather than a card wall you arrange yourself:
1. A state strip: printer name, state (word and colour), connection (LAN or Tailscale).
2. Printing: thumbnail, progress, time left, **finish time on the clock**, layer n/total, and which estimate this is. Idle: "Print again" (recent files) and "Connect a printer" or files.
3. The webcam (16:9, collapsible, which stops the stream; tap for full screen in landscape).
4. Temperatures: hotend and bed, actual/target with sparklines; tap one for a number sheet with preset chips.
5. Job controls; then Tune (collapsed); favourite macros; Motion (hidden while printing); then rows for Files, History, Console, Hardware, Calibration.

**Expanded/large (iPad):** two columns: webcam large on the left with progress below it; status, temperatures with a chart, tune and macros on the right. Files and history as list-detail. Large adds a third column (console or files). The sidebar lists printers. A Printer window can sit beside a Workspace.

**Controls and safety:** Pause and Resume take one tap (reversible). Cancel confirms in a sheet naming the file, progress and time spent. E-stop sits in the toolbar but needs **press and hold (~1 s, with a progress ring and haptics)**: fast, never a stray tap, and never in the accessory, Live Activity or widgets. Motion and extrude are hidden or locked while printing, and extrude only when hot. Numbers are entered with a keypad and steppers, never free sliders. Macros can be marked "confirm".

**Start a print (D-17):** from Files, History or the Workspace, every remote start opens the preflight sheet: thumbnail; the slicer's time and filament estimate; checks (**bed clear, with a live webcam snapshot in the sheet**; the slice's filament and nozzle against the hardware snapshot; printer ready and homed if needed); the object list for excluding parts; options (Bambu-style toggles from macro parameters). One primary "Start print".

**Webcam:** a card on compact, a large pane on iPad; pinch zoom; swipe between cameras; full screen with progress and Pause overlaid; snapshot to the print record; data saver (snapshots) over cellular or Tailscale; picture in picture.

**Live Activity:** file and thumbnail, state, progress bar, time left and finish time, layer n/total, hotend and bed. Dynamic Island compact: progress ring and time left. Expanded: adds a Pause button (App Intent), never Cancel or E-stop. Show "updated hh:mm" when stale. End with the outcome, plus "bed cooled, safe to remove" when known.

**Ideas no app does well, which Forge could own:**
- **Closing the loop:** the Printer tab knows the project, iteration and slice (`slice.json`). At the end it asks for an outcome, photo and rating and files them in the print record. No other app connects the print to the design.
- **Layout follows state:** idle, heating, printing, paused, error and done each put the right thing first. Customising stays optional.
- **A preflight that uses the printer:** the camera shows the bed and the hardware snapshot checks the nozzle and filament before a remote start. Others either trust you or (Bambu) only show toggles.
- **An honest ETA:** say which estimate is shown, and learn this printer's usual drift from Forge's own history (e.g. "usually 8% over OrcaSlicer's estimate").

## Plate canvas: what Forge takes (2026-12-10)
_For forge-ios#12 (the Workspace's Prepare mode and `PlateCanvas`). Based on the reviews above._

**Gestures (touch first, then pointer and keyboard):** one finger on empty space orbits; on the selected object it drags it across the bed; on a handle it drives the handle. A first tap only selects; a long press picks up any object and drags it. Two fingers pan and pinch zooms, always, so the view is never stuck. Two-finger tap undoes, three-finger tap redoes; double-tap on empty space resets the view. Pointer: drag orbits (or drags), right or middle drag pans, the wheel zooms, a trackpad scroll pans. Keys: M/R/S tools, F lay on face, arrows nudge 1 mm, ⌥ arrows orbit, ⇧ arrows pan, ⌘0 reset, ⌘Z/⇧⌘Z, ⌫ delete.

**Handles:** X and Y arrows only (objects rest on the bed, so there's no Z arrow); three rotation rings; three scale arrows along the object's own axes and a uniform-scale knob off a corner. Arrows start outside the object. 44-point targets, but a touch on the object's surface wins over a handle that's behind it.

**Snapping:** on by default for fingers (1 mm, 15°, 5 %), counted from where the drag started; finer with the Pencil (0.1 mm, 1°, 1 %); off with ⇧ or the toolbar toggle; typed numbers never snap. The value shows beside the canvas while dragging.

**Lay flat:** Automatic (the largest face the object can rest on) or pick a face: the faces it can rest on show as white planes, a tap highlights one, a second tap or "Lay Flat" applies it. The bar says what to do next.

**Fit:** objects outside the volume turn red, the volume's edges turn red, a badge and the object list say so, and Slice explains why it's unavailable. The footprint shows on the bed while dragging (green inside, red outside).

**Ideas no app does well, which Forge could own:** a footprint shadow on the bed that reads at a glance on a phone; Pencil hover to preview faces and handles (needs a device with hover); snapping objects to each other and to the bed's center lines; checking a model's size against the real printer in AR before slicing.

## G-code preview: what SlicerKit's `GCodePreview` takes (2026-12-10)
_For h3ckman/SlicerKit#13. Sources: OrcaSlicer's wiki (keyboard shortcuts, 2.4 and 2.5 release notes), Bambu Lab's forum, PrusaSlicer's 2.8 release notes and help pages, and the READMEs and plans of OrcaPad, PalmSlice, OrcaSlicer for Android, OrcaMicro and SliceBeam. Behaviour only, no code (the ports are AGPL). Items marked "unverified" came from a single post or memory._

- **2026-12-10 · OrcaSlicer 2.5.3 (desktop) · G-code preview:**
  - A vertical layer slider on the right with two thumbs (a range); Up/Down moves the active thumb, Shift or Ctrl moves five times faster, and L toggles a one-layer mode. Since 2.4 the labels can be dragged.
  - A horizontal move slider at the bottom scrubs the moves of the top layer. Left/Right steps and Home/End jumps. A box shows the tool position, line type and speed, and C opens the G-code line window. 2.5 adds "Dim lower layers".
  - Color schemes: line type, layer height, line width, speed, fan speed, temperature, flow, layer time, tool/filament and color print (the full list is unverified); 2.4 added acceleration and jerk. The line-type legend gives time, percentage and filament per type, and clicking a row hides that type.
  - Camera: Ctrl+0 iso and Ctrl+1 to 6 top, bottom, front, rear, left and right. Turntable rotation, perspective by default, the plate fitted on open.
- **2026-12-10 · Bambu Studio 2.x · G-code preview:** the same sliders, which Orca took from Bambu. Layer labels show number, height and time, and there is a one-layer toggle. The move slider shows nozzle coordinates and the G-code line. A "Color Scheme" dropdown sits at the top of the legend. Travel, retract, wipe and seam toggles live in the legend. Users complain that grey filament is hard to read and that the background can't be changed.
- **2026-12-10 · PrusaSlicer 2.8–2.9 (libvgcode) · G-code preview:** the viewer was rebuilt to do more of its work on the GPU, with Bambu-style sliders inside the 3D scene. The move slider affects the top layer only by default and greys the lower layers. A cog menu holds the slider settings. The legend window (top left) holds the view-type dropdown, with time and percentage per feature; clicking a row hides it. Users say it covers a third of the canvas. Keys 0–6 choose views, Z zooms to fit, K switches perspective and orthographic.
- **2026-12-10 · iPad and Android ports · G-code preview:**
  - OrcaPad (SwiftUI and Metal, TestFlight) plans the same two sliders, the main color schemes, a legend with toggles and a travel toggle, controls in a left dock, and 60 fps scrubbing as a target.
  - PalmSlice (SceneKit) adds typing a layer number, and fits the field of view to the bed's width in phone portrait.
  - Android ports: one-finger orbit, two-finger pan, pinch zoom. One also has twist to rotate and long-press for right-click. A DeX user missed wheel zoom and right-click.
  - Almost no complaints about the preview were found in their issue trackers.

**What SlicerKit's preview does (conventions kept, touch where needed):**
- **Layers:** a vertical two-thumb range slider on the trailing edge. Thumb labels show the layer number and Z, and hit targets are 44 pt. Up/Down moves the top layer, and Shift moves it five layers at a time, as in Orca.
- **Moves:** a horizontal slider along the bottom for the top layer only, with Left/Right and Home/End. A tool marker sits at the current move, and a label shows the line type, speed, width and G-code line number. Scrubbing never rebuilds GPU buffers; it only changes the draw range.
- **Legend:** top leading, collapsible; on iPhone it starts collapsed as one button. The color scheme menu is at the top: line type, speed, fan, layer height, line width, volumetric flow and tool. Tapping a row hides that line type, and the travel toggle sits apart from the feature list. Time per feature waits until GCodeKit estimates time per move.
- **Camera:** the plate canvas's conventions (forge-ios#12): Z up, turntable with no roll, a 40° perspective, 0.4°/pt orbit, two-finger and secondary-button pan that keeps the point under the finger, and zoom that dollies toward the target. The model follows the finger, so dragging down raises the camera. Reset is ⌘0, a double tap or a double click; Forge keeps two-finger taps for undo. The preview's home view fits the print rather than the build volume. The standard views (top, bottom, front, rear, left, right) are in the view menu without keys, because ⌘1–⌘5 are Forge's Workspace modes.
- **Colors:** each line type keeps the color family every slicer uses (outer wall orange, inner wall yellow, overhang blue, sparse infill dark red, solid infill purple, top surface red, bridge steel blue, gap fill white, skirt and brim teal, support green, travel blue), with SlicerKit's own values. Apps override the palette, so Forge's feature-color tokens apply.
- **Not yet:** a one-layer mode, dimmed lower layers, seam and retraction markers, the G-code text window, time per layer.

<!-- From the create-camera session (forge-ios#17). Append to forge docs/research/ux-landscape.md; the session's sandbox can't write to ~/Development/forge. -->

## Create: camera first, what Forge takes (2026-12-10)
_For forge-ios#17 (forge D-45). Sources: Polycam's help centre (capture modes, Guided Mode, small objects, mechanical parts), KIRI Engine's FAQ and blog (Featureless Object Mode), Scaniverse's Detail Mode announcement, Apple's Object Capture sample and WWDC23 "Meet Object Capture for iOS", Apple's Measure app, and Pikaslice's App Store listing. Behaviour only. Items marked "unverified" are from memory or a single source._

- **2026-12-10 · Polycam (iOS) · capture:** opens to a live camera with a mode picker along the bottom: Object (photogrammetry, formerly Photo Mode), LiDAR, Space (rooms), and others. Object Mode's shutter has Auto and Manual; Guided Mode (Auto only) shows the capture building up as you circle the object. Its help says to turn the object, not the phone, for small parts and to use a background in a contrasting colour; LiDAR is fast but loses fine detail. Measuring happens after processing, on the model (unverified).
- **2026-12-10 · KIRI Engine (iOS, Android) · capture:** modes for photo scan, Featureless Object (neural surface reconstruction from a slow video), LiDAR and splats. Featureless mode asks for three passes (top, middle, bottom) at a steady pace, with the object perfectly still and always fully in frame. Photos or video can also be uploaded instead of captured. Processing is in the cloud.
- **2026-12-10 · Apple Object Capture sample (`ObjectCaptureView`) · capture:** the system view does almost everything: a bounding box is detected around the object, adjusted, then confirmed with "Continue"/"Start capture"; a ring around the object fills as angles are covered; feedback lines such as "move closer", "slow down", "more light" (wording unverified); automatic shots; then a prompt to flip the object for a second pass. LiDAR helps on plain surfaces and gives real scale. On-device reconstruction is `.reduced` only (forge `scanning.md`).
- **2026-12-10 · Apple Measure (iOS) · measuring:** a centred reticle instead of tapping where the finger hides the target; a "+" button drops a point at the reticle; points snap to edges and corners; a live dashed line and its length follow the reticle; on LiDAR devices a ruler with tick marks appears up close; a history list keeps the measurements. Without LiDAR it still works on detected planes, less accurately.
- **2026-12-10 · Scaniverse (iOS) · capture:** chooses the method by subject: Detail Mode (photogrammetry) for objects with texture, LiDAR Area/Speed modes for rooms and for shiny or plain surfaces. Processing on device.
- **2026-12-10 · Pikaslice (iOS) · create:** a slicer only; no capture. Models come in through import, so the import path must stay one tap from the camera for people who already have a file.

**What Forge takes for Create (camera first):**
- **The camera is the screen**, as in Polycam and Measure, not a menu of methods. Methods are actions on the same view (take photos, walk around it with Object Capture, import a file), not separate modes to pick first.
- **Measuring like Measure:** a centred reticle and a button rather than tapping under a finger (a tap also works); the second point shows the length; each result lands in a list with where it came from. LiDAR only for now: without LiDAR, Forge asks for typed numbers instead of offering a guess it can't stand behind.
- **Guidance as short, specific lines** (light, distance, angles covered), like Object Capture's feedback, shown only when something needs fixing.
- **Object Capture stays Apple's view** (`ObjectCaptureView`): it is better at guidance than anything we'd build; Forge wraps it with its own start and finish.
- **Words and numbers first:** a describe field with suggestion chips and prompts for the dimensions that matter, so a part can be made from a description and two caliper readings with no scan at all.
- **Where Forge goes further (D-45):** no app reviewed shows where a dimension came from. Forge lists every dimension with its source and confidence ("measured 42.0 mm", "LiDAR ±2 mm", later "AI-inferred"), and a typed caliper reading outranks a LiDAR one.

## Files and AR (2026-12-11, forge-ios#47)
- Desktop slicers (OrcaSlicer, PrusaSlicer, Bambu Studio) embed PNG/QOI thumbnails in G-code and 3MF; Forge's Quick Look shows those first, so files look the same as on the printer's screen.
- macOS has had third-party STL Quick Look plugins for years; on iOS, Files shows STL/3MF as generic icons without one, which is the gap this fills.
- Printables and MakerWorld have no public download API for third-party apps; Forge keeps D-33's "open in the browser, share to Forge": a shared page is saved as a link, files come by sharing them.
- AR "view life size" is common in shopping apps (AR Quick Look); 3D-printing apps rarely do it. Forge adds the size readout and plans *check fit* against the real object.
(Not researched hands-on in this session; check before relying on it.)
