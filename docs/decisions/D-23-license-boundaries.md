# D-23 · License boundaries

**Status:** Proposed (2026-12-09) · **Updated:** 2026-12-09

- **AGPL-3.0:** the engine packages (SlicerKitOrca, SlicerKitPrusa) and everything that links them, including the Forge app.
- **MIT, written from scratch with no AGPL-derived code:** standalone packages that don't need an engine: GCodeKit (in the SlicerKit repo), CaptureKit, PrinterKit, and ProjectFormat (in Forge, each with its own `LICENSE`, extractable to their own repos when someone else wants them); and, proposed, **SlicerKit's core** (the API and the engine ABI), which contains no engine code (Open: question 13). These are what Apple-platform developers or companies could adopt without AGPL obligations, and the realistic interface for any Apple interest, since Apple won't ship AGPL code.
- **Contributions:** DCO sign-off, no CLA; a contribution comes in under the license of the package it touches.
- Not legal advice: talk to a lawyer before any commercial arrangement.
