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
