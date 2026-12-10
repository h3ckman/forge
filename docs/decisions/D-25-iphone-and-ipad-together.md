# D-25 · iPhone and iPad together

**Status:** Decided (Alex, 2026-12-09); layout specifics Proposed · **Updated:** 2026-12-09

Every screen is designed for both from the start, laid out by window size class (iPad windows resize freely since iPadOS 26) using Android's breakpoints (compact < 600, medium 600–839, expanded 840–1199, large ≥ 1200; changed in rev 7 so later platforms share them), built from layout-agnostic components. The iPad gets a three-region Workspace (navigator, canvas, inspector) and features that need the room: side-by-side slice comparison, a live model | sliced split, design beside the canvas, multiple windows, keyboard shortcuts, the menu bar, and Pencil. The iPhone gets the same components as a canvas with a bottom sheet. Details: `ui-design.md`.
