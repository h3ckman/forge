# D-29 · Native everywhere, ready for Android and the web

**Status:** Proposed (Alex's direction, 2026-12-09) · **Updated:** 2026-12-11

iOS and iPadOS are the only targets now. Android and the web come later with native UIs (Jetpack Compose; a web UI served by forge-hub), sharing what's hard: the engines (same C interface, built per platform), the file formats and API contracts (`spec/`), design tokens, domain icons, layout classes, and test vectors. From today: portable packages stay free of Apple-only frameworks (CI builds them on Linux), `ProjectFormat` splits from `ProjectStore`, design decisions live in DTCG tokens, domain icons are our own SVGs (SF Symbols are licensed for Apple-platform apps only). Options weighed (Swift SDK for Android, Skip, Kotlin/Compose Multiplatform, Flutter, React Native) and spikes S12–S14: `platforms.md`.

**Update (2026-12-10, D-40):** the Android and web **engines** come forward to right after G1 (OrcaCore archives, SlicerKit's AAR and npm packages, SlicerKit's core on the Swift SDK for Android). The Android and web **apps** still follow iOS 1.0, so when they start only the UI is new. Android has one stale on-device slicer (SliceBeam) and USB serial for older printers (D-39 tier 2), so re-check the app order at G1.

**Update (2026-12-11, Alex): unity over customisation.** Shared components stay few and plain; platform controls wherever they fit; Android leans on Forge's look (closer to iOS) over stock Material, keeping Android's must-haves native. Design files live in `forge/design/` (D-35).
