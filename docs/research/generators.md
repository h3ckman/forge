# Generators: what makers use to make models from a few settings, and what fits a phone

_Researched 2026-12-12 ([h3ckman/forge#90](https://github.com/h3ckman/forge/issues/90)). Prices, versions and APIs change; re-check before relying on it. Refresh in place and update this date. (unverified) marks single-source claims. Feeds [`plans/generators.md`](../plans/generators.md) and D-61._

## TL;DR
- **Customizers live on the web and on servers.** MakerWorld's Parametric Model Maker (OpenSCAD, and Fusion 360 since v1.0.0) renders on Bambu's servers with timeouts of about 3–10 s; Thingiverse's Customizer has been unreliable for years; Printables has none. No phone app makes these models on the device.
- **What people customise most:** small, quick, useful prints: name keychains and signs, Gridfinity bins and baseplates, boxes (sliding and stacking lids), cable organisers, funnels. Underware 2.0 is called MakerWorld's most-customised model at 40,000+ (unverified).
- **Images:** lithophanes (3dp.rocks, ItsLitho, lithophanemaker, MakerLab's Make My Lithophane) and filament painting (HueForge, $24 personal; MakerLab Chroma Canvas, free) are big categories; on one nozzle, colour means swaps at layer heights.
- **A permissive stack exists:** Manifold (Apache-2.0, no text support), HarfBuzz (MIT, shaping *and* glyph outlines), OFL fonts, VTracer (MIT), PIXEstL and 3dp.rocks (MIT, ideas and algorithms). OpenSCAD, openscad-wasm, Potrace, NopSCADlib, boxes.py are GPL: learn from them, don't embed.
- **Gridfinity is MIT** with a public spec (42 mm grid, 7 mm units); a 5×5 baseplate (210 mm) is the largest that fits a 235 mm bed.

## Customizers and generator sites
| What | Facts | Source (2026-12-12) |
|---|---|---|
| MakerWorld Parametric Model Maker | OpenSCAD in MakerLab since May 2024; models customised from their page; "Customizable" filter. v1.0.0 adds Fusion 360 `.f3d`. Free now, "may consume MakerLab credits" later | [All3DP](https://all3dp.com/4/bambu-labs-parametric-model-maker-brings-openscad-to-makerworld/), [forum v1.0.0](https://forum.bambulab.com/t/parametric-model-maker-v1-0-0-fusion-360-support/179329) |
| PMM limits | Server-side OpenSCAD with Manifold; unpublished timeouts (~10 s, sometimes ~3 s); outages; only installed libraries (BOSL2 pinned 1.1.0, threads-scad); multi-plate via `mw_plate_N()`, 3MF only; parameter types by comments (`// font`, `// color`) | [unofficial docs](https://nelsonjchen.github.io/unofficial-makerworld-parametric-model-maker-openscad-docs/feature-reference/), [timeouts](https://forum.bambulab.com/t/parametric-model-maker-timeout-on-simple-scad/188591), [outage](https://forum.bambulab.com/t/parametric-model-maker-under-maintence/128380) |
| PMM fonts | ~1,800 families (~8,000 files), apparently Google Fonts; no uploads; people ask for more script fonts | [font overview](https://forum.bambulab.com/t/overview-of-all-the-makerworld-fonts-available-in-the-customizer/220171) |
| PMM on a phone | No confirmation that Bambu Handy customises PMM models; asked for on the forum. MakerLab's lithophane tool does run in Handy | [feedback thread](https://forum.bambulab.com/t/parametric-model-maker-review-and-feedback/75758), [lithophane beta](https://forum.bambulab.com/t/join-the-make-my-lithophane-beta-and-bring-your-photos-to-life/90673) |
| Popular customisables | Underware 2.0 "possibly the most customized model on MakerWorld at 40,000+"; Gridfinity baseplate generators, funnels, stacking boxes, name keychains; small, quick, cheap prints do best | [Deskware page](https://makerworld.com/de/models/1331760-deskware-a-modular-desk-system), [baseplate](https://makerworld.com/en/models/1703065), [funnel](https://makerworld.com/en/models/2209904-parametric-funnel) |
| MakerLab tools | Image to Keychain (layered colour, 3MF), Make My Sign (name plates, badges, light boxes), Make My Lithophane (mono or CMYK, sized to the printer), Chroma Canvas (HueForge-style), Relief Sculpture (AI), Pixel Puzzle, Lightbox, Shadowbox | [Skip the CAD](https://skipthecad.com/guides/makerworld-makerlab-tools/) |
| Traffic | MakerWorld 15.8M visits a month vs Printables 13.8M (Sept 2025) | [Fabbaloo](https://www.fabbaloo.com/?p=231831) |
| Printables | No customizer; requested Feb 2025 and Mar 2026 | [Prusa forum](https://forum.prusa3d.com/forum/english-forum-general-discussion-announcements-and-releases/openscad-customizer) |
| Thingiverse Customizer | The original; long unreliable; "brand-new Customizer experience" promised; MyMiniFactory bought Thingiverse (announced 2026-02-12) with no Customizer news since | [All3DP](https://all3dp.com/2/thingiverse-customizer-tutorial/), [Thingiverse](https://www.thingiverse.com/customizer), [3Dnatives](https://www.3dnatives.com/en/myminifactory-thingiverse-12022026/) |

## Libraries and licences (learn from, or port with attribution)
| Library | Licence | Use to us | Source |
|---|---|---|---|
| BOSL2 | BSD-2-Clause | Port ideas and algorithms (rounding, threads) with attribution | [GitHub](https://github.com/BelfrySCAD/BOSL2) |
| Round-Anything | MIT | Fillets on polygons | [GitHub](https://github.com/Irev-Dev/Round-Anything) |
| threads-scad | CC0-1.0 | ISO threads | [GitHub](https://github.com/rcolyer/threads-scad) |
| gridfinity-rebuilt-openscad | MIT | The Gridfinity reference numbers | [GitHub](https://github.com/kennetek/gridfinity-rebuilt-openscad) |
| NopSCADlib, gridfinity_extended, boxes.py | GPL-3.0 | Ideas only | [NopSCADlib](https://github.com/nophead/NopSCADlib), [extended](https://github.com/ostat/gridfinity_extended_openscad), [boxes.py](https://github.com/florianfesti/boxes) |
| MCAD | LGPL-2.1 (mostly) | Ideas only | [GitHub](https://github.com/openscad/MCAD) |
| Ultimate Box Maker | CC BY-NC (forks GPL-3.0) | Ideas only | [Thingiverse 1264391](https://3dgo.app/models/thingiverse/1264391) |
| OpenSCAD, openscad-wasm | GPL-2.0(+) | Hub only (opt-in); never in the apps | [OpenSCAD](https://github.com/openscad/openscad), [wasm](https://github.com/openscad/openscad-wasm) |
| Manifold | Apache-2.0; v4.0.0 on 2026-12-09 (breaking; own 2D engine replaces Clipper2; circle quality per call). C, JS/WASM (`manifold-3d`), Python in repo; Swift (manifold-swift, MIT), Java (3 stars), Rust bindings and a pure-Rust port (manifold-rust, Apache-2.0) outside; no Android binding; **no text** | The geometry kernel | [GitHub](https://github.com/elalish/manifold), [migrating](https://github.com/elalish/manifold/blob/master/docs/migrating.md) |
| Cadova + Apus | MIT | Swift precedent: parametric DSL on Manifold; text through FreeType + HarfBuzz | [Cadova](https://github.com/tomasf/Cadova), [Apus](https://github.com/tomasf/Apus) |
| HarfBuzz | Old MIT | Shaping (kerning, ligatures, joined scripts, right-to-left) and, since 4.0, glyph outlines (`hb_font_draw_glyph`) | [COPYING](https://github.com/harfbuzz/harfbuzz/blob/main/COPYING), [hb-font.h](https://github.com/harfbuzz/harfbuzz/blob/main/src/hb-font.h) |
| FreeType | FTL (BSD-style, credit) or GPLv2 | Not needed if HarfBuzz draws outlines | [licence](https://freetype.org/license.html) |
| stb_truetype | Public domain / MIT | No shaping (no joined cursive); "no security guarantee" on untrusted fonts | [header](https://github.com/nothings/stb/blob/master/stb_truetype.h) |
| VTracer | MIT (Rust) | Colour image to vector outlines | [GitHub](https://github.com/visioncortex/vtracer) |
| Potrace | GPL-2.0+, trademark | Ideas only | [site](https://potrace.sourceforge.net/) |
| 3dp.rocks lithophane | MIT | Lithophane shapes and settings | [GitHub](https://github.com/MarkDurbin104/3dp.rocks) |
| PIXEstL | MIT | Colour lithophanes and filament-colour matching in CIELab | [GitHub](https://github.com/gaugo87/PIXEstL) |
| liblouis | LGPL-2.1+ (tables some LGPL-3+) | Grade 2 Braille; LGPL in an iOS app is awkward | [questionnaire](https://github.com/liblouis/liblouis/wiki/SFC_Questionnaire) |
| romgere/text2stl | No licence (all rights reserved) | Reference only | [GitHub](https://github.com/romgere/text2stl) |

**How OpenSCAD makes text:** FreeType outlines, HarfBuzz shaping, a fixed number of segments per curve (`$fn`), fontconfig lookup, Liberation Sans by default ([FreetypeRenderer.cc](https://github.com/openscad/openscad/blob/master/src/core/FreetypeRenderer.cc), [manual](https://en.wikibooks.org/wiki/OpenSCAD_User_Manual/Text)). Core Text can also give glyph paths, but only on Apple platforms.

## Gridfinity
| What | Facts | Source |
|---|---|---|
| Origin | Zack Freedman, 2022-04-12, MIT; inspired partly by Alexandre Chappel's Assortment System (CC BY-NC-SA); derived-model licences are a mess | [gridfinity.xyz](https://gridfinity.xyz), [Hackaday](https://hackaday.com/2022/04/18/gridfinity-3d-printed-super-quick-tool-storage-and-retrieval), [forum](https://forum.bambulab.com/t/gridfinity-designs-using-exclusive-standard-digital-file-license/143574) |
| Numbers | 42 mm grid; 7 mm height unit; bin 41.5 mm (0.5 mm gap); base profile 0.8 (45°) + 1.8 vertical + 2.15 (45°) = 4.75 mm; corner radius 3.75 mm (baseplate 4 mm); stacking lip 0.7/1.8/1.9; walls ≥0.95 mm; magnets 6×2 in 6.5×2.4 holes; M3 screw holes; holes 8 mm from the side; weighted baseplate 6.4 mm bottom | [standard.scad](https://github.com/kennetek/gridfinity-rebuilt-openscad/blob/main/src/core/standard.scad), [spec](https://gridfinity.xyz/specification/) |
| Generators | gridfinity-rebuilt (MIT), gridfinitygenerator.com (closed, freemium), Perplexing Labs (web, OpenSCAD), GridFlock, many on MakerWorld | [generator](https://gridfinitygenerator.com/), [Perplexing Labs](https://printer.tools/tools/perplexing-labs-gridfinity), [GridFlock](https://github.com/yawkat/gridflock) |
| Most made | Bins with dividers and label tabs, then baseplates (plain, magnet, weighted, skeletal) | [Gridfinity Refined](https://www.printables.com/model/413761-gridfinity-refined) |
| On a 235 mm bed | 5×5 baseplate = 210 mm; 6×6 = 252 mm doesn't fit, so bigger drawers mean split plates with connectors | arithmetic |

## Boxes
- Common: sliding lid, lift-off, snap, stacking; hinged boxes have no settled numbers. Lid clearance in the wild runs 0.12 (snug) to 0.30 mm (snap default), some 0.5; tuned in 0.05 mm steps; walls about 2 mm ([sliding top](https://makerworld.com/en/models/2164143-parametric-sliding-top-box), [stacking](https://makerworld.com/de/models/2943716-customizable-stacking-box-generator), [sliding lid](https://www.printables.com/model/425966-parametric-sliding-lid-box)).

## Lithophanes
| Tool | Facts | Source |
|---|---|---|
| 3dp.rocks | Max size, thickness, border, thinnest layer, vectors per pixel, stand depth, curve, positive/negative, mirror, tiling; flat, curves, cylinder, pillow, dome, heart; runs in the browser; MIT | [tool](https://3dp.rocks/lithophane/) |
| ItsLitho | Free; 17 shapes (plane, arc, vase, cylinder, sphere, lamps, night lights, frames, candle holder…); contrast editor, backlit preview, colour lithophanes | [itslitho.com](https://itslitho.com/) |
| ItsLitho print guide | 0.12 mm layers (0.2 coarsest acceptable); 99% infill or enough walls; 30 mm/s; upright along Y with a brim; white or grey filament; calibrate min/max per filament | [guide](https://itslitho.com/?p=3848) |
| lithophanemaker.com | One maker per product (lamp, night light, globe, light box, curved, flat, Christmas tree…) | [site](https://lithophanemaker.com) |
| Consensus | 3 mm max; ~0.6 mm min for 0.4 mm nozzles; print upright so layer height sets resolution; 0.1–0.12 mm layers; plain white PLA | [U-M](https://blogs.lib.umich.edu/lab-notes/3d-printed-lithophane-art), [3DAI](https://www.3daistudio.com/blog/how-to-make-a-lithophane), [QIDI](https://qidi3d.com/blogs/print-lab/3d-printed-lithophanes-technical-guide) |
| Colour | CMY(K) layers over a white texture layer, 0.1 mm layers, needs a multi-material printer in practice | [Bambu wiki](https://wiki.bambulab.com/en/knowledge-sharing/CMYK-color-lithophane-printing-instructions), [PIXEstL](https://github.com/gaugo87/PIXEstL) |

## Filament painting and image prints
| What | Facts | Source |
|---|---|---|
| HueForge | Each filament's Transmission Distance (TD) says how much light passes; colours stack by thickness; swaps at chosen layers; typically 0.08 mm layers on a 0.16 mm base, 100% infill, ~4 colours; one nozzle = pause at height | [Polymaker wiki](https://wiki.polymaker.com/the-basics/applications/hueforge-painting), [Snapmaker](https://www.snapmaker.com/blog/hueforge-3d-printing/) |
| HueForge licence | Closed; $24 personal lifetime, $60/yr or $120/yr commercial, $350 pro lifetime | [terms](https://shop.thehueforge.com/pages/license-terms) |
| TD data | Prusa publishes TD per filament; calibration prints exist | [Prusa](https://help.prusa3d.com/article/hueforge-filament-transparency-values-and-hexcodes_762314), [Printables](https://www.printables.com/model/516863) |
| Popularity | Large enough that Bambu's forum complains of "HueForge print spam" | [forum](https://forum.bambulab.com/t/hueforge-print-spam-is-becoming-a-big-problem/51328?page=3) |
| Flat colour prints | Bambu Studio ignores SVG colours and doesn't reduce palettes; people split colours in Inkscape. The pipeline: quantise to 2–4 colours → trace → bodies side by side (multi-material) or bands by height (one nozzle) | [SVG](https://forum.bambulab.com/t/svg-no-color/261990), [palette](https://forum.bambulab.com/t/bambu-studio-requesst-for-automatic-palette-reduction-for-hundreds-of-colors/253904) |

## Text, signs, stencils, Braille
| What | Facts | Source |
|---|---|---|
| Sign generators | Width, height, thickness, corner radius; per-line font and size; borders; hanging holes or hooks; raised or debossed; base, text and border as separate colour bodies | [example 1](https://makerworld.com/models/2868432), [2](https://makerworld.com/models/2918852), [3](https://makerworld.com/models/1655821) |
| Split wall signs | Pieces joined by snap or glued pins, ±0.2 mm tolerance; keyhole hangers | [split sign](https://makerworld.com/models/1969808), [keyholes](https://makerworld.com/en/models/2845165) |
| Filament pins | 1.95 mm hole = friction fit; 2.0–2.1 mm = stays but turns; a hinge needed 2.1 mm | [gauge](https://www.printables.com/model/240168-175mm-filament-hole-guage), [hinge](https://www.printables.com/model/1206419-am4-case-filament-hinge) |
| Text minimums | Stroke ≥2× nozzle (0.8 mm), ≥1.5 mm safer for small text; scripts unreadable when small | [All3DP](https://all3dp.com/2/3d-print-text-tutorial/) |
| Stencils | Counters (A B D O P Q R a b d e g o p q) fall out without bridges; Atomm's generator bridges automatically (skips bridges wider than ¼ text height); MakerWorld generator ships 11 stencil fonts | [Art in Context](https://artincontext.org/stencil-maker/), [Atomm](https://www.atomm.com/es/creativetools/community/stencil-font-generator), [MakerWorld](https://makerworld.com/en/models/3012386) |
| Braille (ADA 703.3.1) | Domed dots 1.5–1.6 mm base, 0.6–0.9 mm high; 2.3–2.5 mm within a cell; 6.1–7.6 mm cell to cell; 10–10.2 mm line to line; signs need contracted (Grade 2) Braille below the text | [Access Board](https://www.access-board.gov/ada/chapter/ch07) |
| Braille printing | 75° and vertical prints read faster than flat (CHI '24); 0.2 mm layers preferred by newer readers; stepped dots snag; FDM dots came out ~0.38 mm high, still readable | [CHI '24](https://vis.khoury.northeastern.edu/pubs/Puerta2024EffectOrientationReadability), [tactiles.eu](https://tactiles.eu/?p=6840), [guide](https://github.com/tactile-graphics/guides/wiki/Braille) |

## Mini bases
- D&D plays on a 1-inch (25 mm) grid, one square per 5 feet: Small and Medium take one square, Large 2×2 (50 mm), Huge 3×3 (75 mm), Gargantuan 4×4 (100 mm); wargames add 28.5, 32, 40 and 60 mm rounds. No official chart turned up; these are the usual community and retailer sizes ([SelfCAD](https://www.selfcad.com/blog/what-size-are-dnd-miniatures), [Magnet Baron chart](https://themagnetbaron.com/blogs/magnet-guide/warhammer-40k-base-size-chart)).
- Magnets: 5×2 mm is the usual parametric default ([base set](https://makerworld.com/en/models/247965)); 6×2 (or 6×2.6) common from 32 mm up; 3×2 or 4×2 for 25 mm; 8×2 or 8×1.5 for big bases ([first4magnets](https://www.first4magnets.com/warhammer-magnet-size-guide), [6×2 bases](https://www.myminifactory.com/object/3d-print-round-bases-6x2mm-magnet-ready-623082)). Advice varies by seller (unverified).

## Phone apps
- **Bambu Handy:** printer control, MakerWorld, MakerLab's lithophane tool; Bambu printers only ([App Store](https://apps.apple.com/app/id1625671285)).
- **CreateLitho, Lit Pic:** photo-to-lithophane apps on iOS ([review](https://all3dp.com/1/createlitho-review/), [Lit Pic](https://apps.apple.com/us/app/id1489604752)).
- **Shapr3D, uMake, Nomad Sculpt, Sculpt:** CAD, sketching, sculpting and scanning, not generators ([Creative Bloq](https://www.creativebloq.com/3d/3d-software/the-best-3d-modelling-apps-for-ipad)).
- **Gap:** no iOS app found that combines text, keychains, boxes, Gridfinity, lithophanes and image prints with slicing and printing on non-Bambu printers. Ratings weren't retrievable (check by hand).

## Fonts (licences checked by folder in google/fonts)
OFL 1.1 allows embedding and redistribution in commercial apps if the font isn't sold alone and Reserved Font Names are respected ([Google](https://fonts.google.com/knowledge/glossary/open_font_license)); Apache-2.0 and the Ubuntu Font Licence also allow it.
| Role | Fonts | Licence |
|---|---|---|
| Bold sans | Inter, Roboto, Montserrat, Archivo Black | OFL |
| Legible | Atkinson Hyperlegible | OFL |
| Rounded | Nunito, Varela Round, Fredoka, Sniglet, Titan One | OFL |
| Slab | Roboto Slab (Apache-2.0); Zilla Slab, Arvo (OFL) | |
| Joined script | Pacifico, Lobster, Leckerli One, Kaushan Script, Cookie, Grand Hotel, Dancing Script (OFL); Yellowtail, Satisfy (Apache-2.0); Great Vibes (OFL, hairlines) | |
| Stencil | Allerta Stencil, Stardos Stencil, Big Shoulders Stencil, Saira Stencil One | OFL |
| Display, blackletter, mono | Black Ops One, Bungee, UnifrakturMaguntia, JetBrains Mono, Noto Sans Mono | OFL |

How well each script joins at small sizes is our assessment, not a sourced test: to be measured with the generator's stroke check.

## What it means for us
- An on-device customiser with no timeout, no account and no network fills a real gap (D-24); MakerLab is the benchmark, but web-first and Bambu-only.
- One permissive core (Manifold + HarfBuzz + OFL fonts) can make the same mesh on iOS, Android and the web: D-61.
- One nozzle shapes the features: colour is bands by height with a swap list the app writes for the person; side-by-side colour and CMYK lithophanes are marked for multi-material printers.
- Fit numbers (lid clearance, peg holes) vary by printer: a fit-test generator feeds every generator's clearance (calibration in `_printer/<printer>/calibration.json`, `data-layout.md`).
