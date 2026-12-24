# Glossary: the words people see in Thingforge

**Status:** Current · **Updated:** 2026-12-23 · **Part of:** [the UI overhaul](plans/done/ui-overhaul/README.md), [04 · Words](plans/done/ui-overhaul/04-words.md), [h3ckman/forge#212](https://github.com/h3ckman/forge/issues/212)

One word for each thing, and where it can, the word desktop slicers (OrcaSlicer, PrusaSlicer, Bambu Studio) use, so someone who learns Thingforge already knows them on a computer. Every app (iOS now, Android and the web later, D-29) uses these words. This page is for people-facing text; the builders' terms (Klipper, libslic3r, gates, tokens) are in [`overview.md`](overview.md#glossary). Why each word was chosen, and the old words it replaced: [04 · Words](plans/done/ui-overhaul/04-words.md).

In the iOS app, the help page "Words in Thingforge" (forge-ios `App/Resources/Help/words.md`) says the same for people, and a test fails on the words never used (forge-ios `App/Tests/GlossaryLintTests.swift`). A change to a word changes all three in the same change, in each repo's own PR.

## Things you make and keep
| Word | Means | On a computer |
|---|---|---|
| **Model** | A 3D file you can look at or print: STL, 3MF or OBJ | model, object |
| **Project** | A folder for one thing you're making, holding its models, G-code and scans | project |
| **Library** | Every project and file Thingforge reads, on this device and in folders you add | — |
| **Location** | A folder you added to Library, as the Files app calls it | — |
| **Saved** | A Discover model kept for later, on the Saved shelf (a bookmark icon). No files are written until you **Download** it | — |

## Getting it ready to print
| Word | Means | On a computer |
|---|---|---|
| **Plate** | The build plate, with objects arranged on it, ready to slice: **Prepare** before slicing, **Preview** after | plate, Prepare, Preview |
| **Plate in progress** | A plate saved when it was closed, waiting under Continue | — |
| **Object** | One item on a plate | object |
| **Slice** | Turning a plate into G-code; only ever an action | slice |
| **G-code** | The file a printer runs, made by slicing | G-code |
| **Print settings** | The printer profile, the filament and the process | presets |

## Printing
| Word | Means | On a computer |
|---|---|---|
| **Print** | A job on a printer, and the action that starts one | print |
| **Print…** | Always leads to printing: the plate for a model, the checks before printing for G-code | — |
| **Upload Only** | Puts G-code on the printer without starting it | upload |
| **Printer health** | The checks Thingforge runs over a printer's logs and recent jobs | — |

## Making things
| Word | Means | On a computer |
|---|---|---|
| **Scan** | A model made from photos of a real object; **Build Model** makes it | — |
| **Draft** | Unfinished work in Create (a description, measurements, photos) to come back to | — |
| **Measurement** | A size measured or typed, with where it came from: LiDAR, a scan, typing or AI | — |
| **Generator** | A design you set the sizes of, built on the device (D-61) | customizable model |
| **Make It** | Builds a model from what you've described or measured | — |
| **View in 3D** | Only looks: it opens the 3D viewer and changes nothing | — |
| **Import a Model** | Copies a model in from the Files app | import |

## Never used
These are checked in the iOS app's text; each has its word above.

| Never | Use |
|---|---|
| Workspace | Plate |
| Save for Later | Draft (or Save Draft) |
| Keep, for a plate | Plates save themselves (Plate in progress) |
| Send to printer | Print, or Upload Only |
| Prints, for G-code files | G-code |
| Machine | Printer, or Build Volume for its size |
| Capture, as a label (Apple's Object Capture is fine) | Scan |
| Forge, for the product | Thingforge |
| Open on the Plate | Print… |
| Add to Library | Download |
| Make a Model | Make It, or Build Model for a scan |
