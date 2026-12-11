# D-49 · Guidance: tips, assistants and help, built once and reused

**Status:** Proposed (Alex's direction, 2026-12-11) · **Updated:** 2026-12-11

**The idea:** one guidance system for the whole app, built first, then used by whichever user paths need it. Guidance is **non-invasive**: it appears when it's useful, never blocks, can be dismissed, and can be turned off. The printer setup assistant (D-48) is one user of it, not a system of its own.

**Three layers**
| Layer | What it is | Example | iOS | Android (later) |
|---|---|---|---|---|
| **Tips** | One-line hints anchored to a control, or a small card inline in a screen; shown once, at the right moment | "Hold to stop the printer", "Pinch to zoom the plate", "Try Hybrid mode" | Apple's **TipKit** (popover and inline tips, display rules, frequency, tip groups): native, no custom overlay | A Forge tip component built to the same spec (`design/components/tips.md`) |
| **Walkthroughs** | A short step-by-step sheet for a task with choices: check, explain, do it for me / show me / skip | Printer setup (D-48), first slice, first scan, calibration prints | A shared `WalkthroughSheet` component in ForgeUI | Same spec, native sheet |
| **Help** | Searchable how-tos, one per topic, linked from tips and assistants and from the system Search tab | "Turn on zeroconf", "Why preflight asks about the bed" | In-app pages, also in Spotlight | Same content |

**Content is data, shared across platforms:** each tip, assistant step and help page is an entry in `forge/design/app-guides/` (an id, the text in the String Catalog, the trigger rule such as "after the second slice" or "printer has no zeroconf", the action, and which help page it links). Apps render it natively, as with tokens (D-29). Writing a new user path means adding entries, not code, wherever the existing components fit.

**Rules**
- Never block the task; dismissible; "Show tips" in Settings turns them all off; each tip shows once unless its rule says otherwise.
- Triggered by what the user does and what the app detects (no printer yet, first time in Create, a missing printer setting), evaluated on the device. No analytics or tracking (D-24): TipKit's rules and counts stay local.
- Accessible: VoiceOver reads tips and assistant steps; Reduce Motion respected; works at every layout class (D-25).
- Copy is short, concrete, and in the app's voice (the naming and messaging work, D-43).

**Order:** the framework first (TipKit configured with Forge's rules and style, `WalkthroughSheet`, the guidance content format, the Help pages), then the first user paths: the empty Printer and discovery states (forge-ios#27), first time in Create (the modes and AI control, D-45), the Workspace's gestures, the first slice, and the printer setup assistant (D-48).

**Update (2026-12-11, Alex): the first-launch path.** The first launch opens a short welcome built on the walkthrough sheet, skippable from the first screen ("Just start"):
1. **What Forge is, in one screen:** on device and private by default; everything works offline; going further (your own AI account, Forge Pro, a print server) is always an explicit choice (D-24).
2. **Optional quick setup**, each step skippable and changeable later in Settings: AI (Forge's on-device model with its download size, the device's own model, or no AI; Pro and your own key shown as later options, D-51); a printer (discover on the network, or "export only"); where projects live (iCloud Drive folder, D-12); tips on or off.
3. **Optional links**, never required: profile and model sites (Printables, MakerWorld, Thingiverse) and sharing accounts, only when Forge has a feature that uses them, each with what it reads and stores.
4. **A mini tour** of the four tabs, as tips on the real screens rather than slides.
Apple's onboarding guidance applies: keep it short, let people start at once, and ask for permissions (camera, local network, photos) in context at first use, not up front. The welcome can be reopened from Settings › Help.

**Update (2026-12-11, Alex): names.** "Guidance" stays the umbrella (tips, walkthroughs, help). The step-by-step flows are **walkthroughs** (`WalkthroughSheet`, `design/components/walkthrough-sheet.md`), not "assistants": *assistant* is kept for AI (D-51), so the two never get confused in code, docs or the app. D-48's printer setup assistant is the printer setup walkthrough.

**Update (2026-12-11, Alex): plain names.** The system is **app guides** (`design/app-guides/`, `AppGuides` in code), not "guidance": plain and broader than tutorials, covering tips, walkthroughs, help, and later "what's new" notes and alerts. Parts: tips (`GuideTip`, on TipKit), walkthroughs (`WalkthroughSheet`), help (`HelpView`). Not plain `guides/`, because every repo already has `docs/guides/` for developer how-tos. Users see only "tips", "help" and the walkthroughs' own titles.

**Update (2026-12-11, Alex): the overlay and the order of work.** The overlay that points at controls (scrim token `color.scrim`, spotlight, callout, progress, placement, motion, accessibility, words) is specified in `design/components/app-guides-overlay.md`; plain tips stay on TipKit. Plan: (1) the app guides layer with the overlay and the renames, (2) the first-launch welcome, (3) the first tips (empty Printer and discovery, Create, Workspace and first slice, printer doctor), (4) the printer setup walkthrough (D-48), then "what's new" and other paths. Steps 1–3 are in progress (forge-ios, session guidance-paths).
