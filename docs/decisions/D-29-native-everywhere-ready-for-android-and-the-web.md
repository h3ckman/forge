# D-29 · Native everywhere, ready for Android and the web

**Status:** Proposed (Alex's direction, 2026-12-09) · **Updated:** 2026-12-09

iOS and iPadOS are the only targets now. Android and the web come later with native UIs (Jetpack Compose; a web UI served by forge-hub), sharing what's hard: the engines (same C interface, built per platform), the file formats and API contracts (`spec/`), design tokens, domain icons, layout classes, and test vectors. From today: portable packages stay free of Apple-only frameworks (CI builds them on Linux), `ProjectFormat` splits from `ProjectStore`, design decisions live in DTCG tokens, domain icons are our own SVGs (SF Symbols are licensed for Apple-platform apps only). Options weighed (Swift SDK for Android, Skip, Kotlin/Compose Multiplatform, Flutter, React Native) and spikes S12–S14: `platforms.md`.
