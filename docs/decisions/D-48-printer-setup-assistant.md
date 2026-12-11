# D-48 · A printer setup assistant: recommended settings, applied with consent

**Status:** Proposed (Alex's direction, 2026-12-11) · **Updated:** 2026-12-11

**The idea:** adding a printer in Forge is a short guided setup, not a manual. It asks what you have, checks the printer for the settings that make Forge (and any slicer) work best, explains each one in a sentence, and offers to apply it for you, or to show you how. Forge's own Pi setup (`infra/pi`) already applies them by default; the assistant brings the same result to printers set up any other way (KIAUH, ready-made images, by hand), which is most of them (D-36).

**The flow**
1. **What do you have?** Klipper, OctoPrint, PrusaLink, Bambu, or "just a file" (export), found by discovery where possible (D-39).
2. **Check:** for Klipper, read Moonraker's configuration and Klipper's objects (both through the API) and list what's missing, each with why it matters.
3. **Fix:** per item, *Apply for me*, *Show me how* (the exact lines and where they go), or *Skip*. Auto-apply is the default where it's safe.

**What it checks first (Klipper)**
| Setting | Where | Why |
|---|---|---|
| `[zeroconf]` | `moonraker.conf` | The app finds the printer without an address |
| `[octoprint_compat]` | `moonraker.conf` | Desktop slicers can upload as if it were OctoPrint |
| `[history]` | `moonraker.conf` | Print history for Forge's records |
| `[file_manager] enable_object_processing` | `moonraker.conf` | Exclude-object labels for files from any slicer |
| `[exclude_object]` | `printer.cfg` | Skip a failed part mid-print |
| `[gcode_arcs]` | `printer.cfg` | Arc moves from slicers that emit them |
| Webcam, Spoolman | `moonraker.conf` | Optional; offered, never pushed |

**Safety rules for "Apply for me"**
- Never while printing; only with Klipper ready and idle.
- Show the exact change (a diff) before applying; keep a backup copy (`<file>.forge-backup-<date>`) and offer *Undo*.
- Edit through Moonraker's file API (the `config` root), touching only the lines it adds; never rewrite a user's file wholesale.
- `moonraker.conf` changes restart Moonraker; `printer.cfg` changes restart Klipper firmware-side, so they say so and need an extra confirmation.
- Every step can be skipped; nothing in Forge requires them.

The empty-discovery tip (forge-ios#27) is the first piece. Builds on D-39 (connectors), D-36, D-17, `guides/print-server.md`.

**Update (2026-12-11, Alex):** not first. The setup assistant is one user path of the app-wide guidance system (D-49), built after that framework.

**Update (2026-12-11):** called the *printer setup walkthrough* in code and the app; "assistant" is reserved for AI (D-49 names).
