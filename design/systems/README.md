# Design systems

**Status:** iOS: the rules and guides are in (Phase 0a, [h3ckman/forge#133](https://github.com/h3ckman/forge/issues/133)); patterns next (0b) · **Updated:** 2026-12-14 · **Decision:** [D-63](../../docs/decisions/D-63-design-systems-live-in-the-repos.md) · **Plan:** [Phase 0](../../docs/plans/polish/00-phase-0.md)

Thingforge's design rules, per platform, as plain Markdown: one thing per file, each in one home. Mock-ups follow them; the apps are built from them.

| Folder | What |
|---|---|
| [`ios/`](ios/) | [`README.md`](ios/README.md): the rules, the design checklist and how a round runs. [`guides/`](ios/guides/): one short file per iOS component family, with type-checked SwiftUI. [`symbols.md`](ios/symbols.md): how we use SF Symbols. `patterns/`: our recipes of native parts (Phase 0b) |

iOS mock-ups are built in Sketch, in one private document ("Thingforge iOS", in Alex's iCloud design folder) whose library is Apple's iOS 27 UI kit. Nothing syncs between it and git, and nothing from Apple's kit is committed; `python3 tools/design/check_system.py` checks that, the SwiftUI and the tokens' sources.

**The lock:** Apple iOS 27 UI Kit 27.1.3 (the pinned file in the iCloud design folder) · Sketch 2026.4.2 · set 2026-12-14.
