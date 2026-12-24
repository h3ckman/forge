# The UI overhaul's docs: what changed, on one page

_2026-12-23 ([h3ckman/forge#212](https://github.com/h3ckman/forge/issues/212)). Frozen report: not updated after today. It's the one-page summary the overhaul plan's "Gates for Alex" asks for after the docs pass ([`plans/ui-overhaul/README.md`](../plans/done/ui-overhaul/README.md), [16 · The docs pass](../plans/done/ui-overhaul/16-docs-pass.md))._

## In short
The help inside the app and forge-ios's docs now describe Thingforge as it is with the rebuilt screens, in one set of words, and forge has a glossary every app follows. What the early plans promised but nobody built is listed, not described. Two things wait for the switch-on, which deletes the old screens: the search for removed words, and the words check over every screen.

## Inside the app (h3ckman/forge-ios#417, merged 2026-12-22)
- **Help:** ten pages rewritten for the rebuilt screens, and three new ones: Measuring Parts, Generators, and Appearance and Units. "Moving Around the Plate" replaced the Workspace page.
- **Words on screen:** a few tips and permission prompts corrected ("an object", "your Library").
- **Licenses:** Settings › Licenses credits OrcaSlicer and SlicerKit, and lists the Generators' fonts on their own page (h3ckman/forge-ios#419).

## forge-ios's docs (the same PR)
- The app as a whole (`docs/app/`): overview, navigation, files and AR, system surfaces, problem reports, size.
- Each feature (`docs/features/`): Create rewritten for its home screen; the Workspace doc became `plate.md`; Discover and AI updated.
- The screens' record, components, snapshot tests, help and tips (`docs/ui/`); the printing guide; the App Store listing and App Review notes.
- Since then: Quick Look's memory and large files (h3ckman/forge-ios#423, #427).

## forge
- **New:** [`glossary.md`](../glossary.md), the words people see in every app, with the desktop slicers' words beside them and the words never used. The app's "Words in Thingforge" help page and its words test follow it.
- **Changed:** "Saved" stays for Discover's kept models (Alex, 2026-12-23), replacing the plan's "Bookmark" ([04 · Words](../plans/done/ui-overhaul/04-words.md)).
- **Plans:** Phase 3's steps match `main` (the device pass accepted, no fix pass needed, the switch-on next as h3ckman/forge-ios#428); the docs-pass plan says what's done and what waits.

## Not described, because it isn't built
Themes beyond Appearance, a Library index, plates that save themselves, printer groups and other connectors, scenes and the printed look, reopening a generator run, and the rest of h3ckman/forge-ios#393. They come after the overhaul, each with its docs.

## Still to come
1. The switch-on (h3ckman/forge-ios#428): the old screens go, and with them the last "Workspace" code names and the switch's mentions in the docs.
2. Ship's checks on `main`, then the overhaul plan moves to `plans/done/` with its outcome.
