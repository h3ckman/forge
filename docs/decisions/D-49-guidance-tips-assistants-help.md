# D-49 · Guidance: tips, assistants and help, built once and reused

**Status:** Proposed (Alex's direction, 2026-12-11) · **Updated:** 2026-12-11

**The idea:** one guidance system for the whole app, built first, then used by whichever user paths need it. Guidance is **non-invasive**: it appears when it's useful, never blocks, can be dismissed, and can be turned off. The printer setup assistant (D-48) is one user of it, not a system of its own.

**Three layers**
| Layer | What it is | Example | iOS | Android (later) |
|---|---|---|---|---|
| **Tips** | One-line hints anchored to a control, or a small card inline in a screen; shown once, at the right moment | "Hold to stop the printer", "Pinch to zoom the plate", "Try Hybrid mode" | Apple's **TipKit** (popover and inline tips, display rules, frequency, tip groups): native, no custom overlay | A Forge tip component built to the same spec (`design/components/tips.md`) |
| **Assistants** | A short step-by-step sheet for a task with choices: check, explain, do it for me / show me / skip | Printer setup (D-48), first slice, first scan, calibration prints | A shared `AssistantSheet` component in ForgeUI | Same spec, native sheet |
| **Help** | Searchable how-tos, one per topic, linked from tips and assistants and from the system Search tab | "Turn on zeroconf", "Why preflight asks about the bed" | In-app pages, also in Spotlight | Same content |

**Content is data, shared across platforms:** each tip, assistant step and help page is an entry in `forge/design/guidance/` (an id, the text in the String Catalog, the trigger rule such as "after the second slice" or "printer has no zeroconf", the action, and which help page it links). Apps render it natively, as with tokens (D-29). Writing a new user path means adding entries, not code, wherever the existing components fit.

**Rules**
- Never block the task; dismissible; "Show tips" in Settings turns them all off; each tip shows once unless its rule says otherwise.
- Triggered by what the user does and what the app detects (no printer yet, first time in Create, a missing printer setting), evaluated on the device. No analytics or tracking (D-24): TipKit's rules and counts stay local.
- Accessible: VoiceOver reads tips and assistant steps; Reduce Motion respected; works at every layout class (D-25).
- Copy is short, concrete, and in the app's voice (the naming and messaging work, D-43).

**Order:** the framework first (TipKit configured with Forge's rules and style, `AssistantSheet`, the guidance content format, the Help pages), then the first user paths: the empty Printer and discovery states (forge-ios#27), first time in Create (the modes and AI control, D-45), the Workspace's gestures, the first slice, and the printer setup assistant (D-48).
