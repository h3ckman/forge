# Market gaps: where the Forge family fits

_Researched 2026-12-10 (h3ckman/forge#16); Orca's stance and the feature chart added the same day (h3ckman/forge#18); iOS memory figures refreshed 2026-12-22 from [`ai-models.md`](ai-models.md). Builds on [`landscape.md`](landscape.md) (projects, engines, licences) and [`ux-landscape.md`](ux-landscape.md) (how apps design the same screens). Products already covered there are only named here. **(unverified)** marks claims from a single vendor page, a store listing, or a forum post that we haven't checked ourselves. Prices, versions and policies change, so re-check before quoting this doc._

**The question:** for each step of "find, scan or describe → model → slice → print → record", who serves it today, and where nobody does. Then: which of those gaps the Forge apps, SlicerKit and OrcaCore fill, alone and together.

## 1. Who serves each step today

### Mobile slicing (on the device)
| Product | Platform · engine | State (date) | Notes |
|---|---|---|---|
| **OrcaPad** (iSteeb) | iPadOS · untouched OrcaSlicer engine, SwiftUI + Metal | release 0.19.0, 2026-10-27; TestFlight | **New.** AGPL-3.0. Native UI and a `COMPLIANCE.md` arguing the App Store case. The author asked OrcaSlicer in Oct 2026 what it would take to upstream it. The closest thing to Forge's slicer screen |
| **Orca Slicer Mobile** (SvenCarstensen) | iPadOS · OrcaSlicer 2.5.3, Flutter UI | TestFlight; last push 2026-12-05 | In `landscape.md` §K. Bambu LAN focus; Android planned |
| **SliceBeam** (utkabobr) | Android · PrusaSlicer core | 0.3.0, 2025-04-14; quiet since | **The only on-device Android slicer we found built on libslic3r.** AGPL-3.0, on Google Play. A web version is reported (unverified) |
| **Pikaslice** | iOS/iPadOS/visionOS · engine not stated | 5.2.0, Dec 2026 | Resin and FFF, closed, in-app purchases; 5.1 added multi-colour and tree supports; prints to Bambu, Elegoo, Creality, Anycubic, OctoPrint and **Klipper**. On-device slicing implied, not stated |
| **EFUGY 3D Slicer** | iPhone · own engine, closed | 4.0, Nov 2026 (1.0 June 2026, ~weekly releases) | **"Slicing runs on your device; no account or cloud"**, FFF, Moonraker upload, free. The closest closed rival to Forge's slicing (store listing) |
| **AI Photo to 3D: CAD & Slicer** | Android · own engine | listing updated 2026-12-07 | Claims offline CAD plus FDM and resin slicing on the device (unverified, store copy) |
| **PalmSlice** | iOS · Orca 2.4.2 | archived (for us) 2026-12-09 | Prior art; `landscape.md` §J |

**What this shows:** on-device slicing on iOS stopped being unique in 2026. There are at least three independent Orca ports besides ours. All are early (TestFlight or beta), and **each carries its own private build of the engine and its own bridge**. On Android there is one stale libslic3r app and some closed apps.

### OrcaSlicer's own stance on mobile (checked on GitHub, 2026-12-10)
**OrcaSlicer has never stated a position on mobile.** No owner, member or collaborator has replied to a mobile request, and nothing in its tree targets iOS, Android or WebAssembly: no commits, and no mention in the top-level, `libslic3r` or `deps` CMake files. Requests close themselves:
| Date | Item | What happened |
|---|---|---|
| 2024-03-18 | [#4558](https://github.com/OrcaSlicer/OrcaSlicer/issues/4558) "Port … to iPad OS" | No reply; stale bot closed it as *not planned* (2024-06-26). An iOS/Android dev offered to help afterwards |
| 2024-07-19 | [#6186](https://github.com/OrcaSlicer/OrcaSlicer/issues/6186) "Proposal for Developing a Mobile Version" | Users +1'd it; stale bot closed it as *not planned* (2024-11-01) |
| 2025-02-14 | [#8406](https://github.com/OrcaSlicer/OrcaSlicer/issues/8406) "Mobile support." | **Open**, 28 comments, none from a maintainer. A contributor: a port "would require complete UI rewrite" and isn't a priority (2026-04-10). SliceBeam came up in 2025-02; OrcaPad's author asked upstream "what would you need to see" (2026-10-09) and published the repo (2026-10-13). Still no answer |
| 2026-03-19 | PR [#12847](https://github.com/OrcaSlicer/OrcaSlicer/pull/12847) "Claude/debug ios UI rendering" | Empty PR, closed by its author two minutes later |
| 2026-04-09 | [#13156](https://github.com/OrcaSlicer/OrcaSlicer/issues/13156) "iPad version" | A collaborator closed it as a duplicate of #8406; a contributor pointed to SliceBeam's web version, "limited by available RAM" |
| 2026-10-18 | PR [#16621](https://github.com/OrcaSlicer/OrcaSlicer/pull/16621) "feat(mobile): … Metal viewport" | Opened against the wrong repo by yet another mobile port, and closed (angelo-hub) |

**Reading:** upstream hasn't refused mobile, but it isn't building it either. Mobile ports are left to the community, and no port has yet offered upstream a mergeable piece. That is the opening for OrcaCore's small, platform-scoped commits (D-28). The only "no plans" claim we found comes from SimplyPrint's marketing pages, without links. PrusaSlicer says the same informally: a forum regular wrote that no one will invest in maintaining iOS and Android versions (unverified as an official position).

### Cloud slicing (the model leaves the device)
| Service | Who it's for | Notes |
|---|---|---|
| **Prusa EasyPrint** | Printables / Prusa app, any browser | Slices PrusaSlicer on Prusa's servers. Since Sept 2025 it sends to **22 brands** over LAN or Connect, but not to local Bambu printers. STL and 3MF (help page, 2026). Prusa calls the server the only practical route on cheap phones |
| **Creality Cloud** | Creality printers bound to your account | Cloud Creality Print in the app; Android 7.3.34 (2026-10-30); Premium plans exist |
| **Bambu Handy / MakerWorld** | Bambu printers on your account | Handy prints pre-sliced files and doesn't slice (forum request open). MakerWorld's "cloud print" slices server-side (unverified) |
| **SimplyPrint, Printago, SliceFleet** | any brand, paid tiers | Real engines run on their servers (SliceFleet: Bambu Studio, Orca and Prusa behind a quoting API). See `landscape.md` §A |
| **Kiri:Moto, CubbySlicer, web-slicer…** | the browser | In the browser. Kiri:Moto is its own JS engine (MIT); CubbySlicer is Orca in WebAssembly (`landscape.md` §K) |
| **Orca Cloud** (cloud.orcaslicer.com) | OrcaSlicer ≥ 2.4 | **New, May 2026:** OrcaSlicer's own cloud for profile sync and sharing preset bundles. It doesn't slice. Hosted in the USA; optional |

### Printer control on the phone
Mobileraker (2.9.x through 2026; source-available, non-commercial), OctoApp, Obico, OctoEverywhere, the Prusa app, Bambu Handy, Creality Cloud, and Fluidd or Mainsail in a mobile browser. Reviewed in `ux-landscape.md`. **None of them slices**, and only the vendor apps connect a print to the model it came from. Vendors are closing up: Bambu's 2025 authorization firmware routes third-party software through Bambu Connect or LAN developer mode, and a fork that re-enabled direct access was pulled after legal threats (Tom's Hardware, All3DP). **Klipper + Moonraker is the one large open printer API** that a vendor-neutral app can count on.

### Scanning to a print
Object Capture apps on the iPhone now advertise STL out with repair: KIRI Engine, Polycam, **Sculpt** (an iPad app that checks the mesh is watertight; $29.99/yr), **STL Buddy**, ScanToPrint, and dozens of small "scan to 3D print" apps (store listings, unverified quality; 3dmag notes that none shows a measured print). Creality pairs its CR-Scan hardware with Creality Cloud. **Every one stops at a file.** None scales for fit, slices, or prints, and none records which scan produced which print.

### Making a model on the device
| Route | Who | Where it runs |
|---|---|---|
| Image or text to 3D | MakerWorld MakerLab (Meshy 6, Hunyuan 3.1, Tripo 3.0; the "Aimia" hub announced 2026-10-29), Meshy, Tripo, Creality's generator | Cloud, paid in credits; Bambu-centred |
| Parametric CAD | Shapr3D (iPad, commercial), Tinkercad (web), OrcaSlicer 2.5's Design tab (desktop) | Device or desktop; not connected to printing on mobile |
| Customizers | MakerWorld parametric models, Thingiverse Customizer | Cloud |

**Gap:** nobody offers **templates plus an on-device model filling in the parameters**, rendered locally and handed straight to slicing (Forge's `design-pipeline.md`).

### Slicing libraries developers can embed
| Library | Form | Licence | Platforms |
|---|---|---|---|
| CuraEngine in WebAssembly (`cura-wasm`, Symple Slicer) | JS/WASM package | AGPL-3.0 | Browser |
| Kiri:Moto engine APIs | JS, worker API, CLI | MIT | Browser, Node |
| `three-slicer` | WASM headless SDK derived from OrcaSlicer (the npm page calls it a reverse-engineered reimplementation) | AGPL-3.0 | Browser, Node. New, one maintainer (unverified) |
| `orcaslicer-wasm` (CubbySlicer), FarmSlicer | Orca compiled to WASM; Rust server | AGPL-3.0 | Browser, server |
| `orcaslicer-addon` | Node native addon wrapping libslic3r | AGPL-3.0 | Desktop Node |
| Orca or Prusa CLI; Printago, SliceFleet, SimplyPrint APIs | Process or hosted HTTP | AGPL / commercial | Server |

**Nothing ships for Swift or Kotlin.** No project publishes **prebuilt libslic3r binaries per platform** (iOS, Android, macOS, WASM) from one recipe. Every mobile port builds its own copy (PalmSlice's 18-step script, Orca Slicer Mobile's build-time source rewrites, OrcaPad's `Prebuilt/`). PrusaSlicer documents that its core can be built on its own, but ships no such artefacts. OrcaSlicer's "Mobile support" issue ([#8406](https://github.com/OrcaSlicer/OrcaSlicer/issues/8406), opened 2025-02) is still open, with no maintainer reply as of 2026-12-10.

### Feature chart: the closest competitors (2026-12-10)
● has it · ◐ partly or limited · ○ no · ? not found · **p** planned for Forge (not built yet). Forge's column gives the state today and the 1.0 target. Competitor cells come from each project's README, store listing or help pages cited above, not from hands-on testing.

| | **Forge** | OrcaPad | Orca Slicer Mobile | SliceBeam | Prusa app + EasyPrint | Bambu Handy + MakerWorld | Creality Cloud | SimplyPrint | Mobileraker / OctoApp |
|---|---|---|---|---|---|---|---|---|---|
| iPhone | ● | ◐ (iPad first; STL tested on iPhone) | ○ (iPad only) | ○ | ● | ● | ● | ● (app; slicer on web) | ● |
| iPad layout | ● (D-25) | ● | ● | ○ | ◐ (tablet tiles) | ◐ | ? | ◐ | ● |
| Android | p (after 1.0) | ○ | p | ● | ● | ● | ● | ● | ● |
| Slices on the device | ● Orca (Simulator); Prusa p | ● Orca | ● Orca 2.5.3 | ● Prusa | ○ (cloud) | ○ | ○ (cloud) | ○ (cloud) | ○ |
| Choice of engine | ● Orca; Prusa p; native p | ○ | ○ | ○ | ○ | ○ | ○ | ● (7, in the cloud) | — |
| Works offline, no account | ● | ● | ◐ (Bambu cloud sign-in optional) | ● | ○ | ○ | ○ | ○ | ● |
| Printer brands | Moonraker any brand; more p (strategy review) | OctoPrint, Moonraker | Bambu LAN; others export only | export, profiles | 22 brands | Bambu only | Creality only | most brands | Klipper; OctoApp adds OctoPrint, Bambu, Elegoo |
| Live control and camera | ● (Moonraker) | ○ (planned) | ● (Bambu LAN) | ○ | ● | ● | ● | ● | ● |
| Scan to model | p (Object Capture + Mac) | ○ | ○ | ○ | ○ | ○ | ◐ (CR-Scan hardware) | ○ | ○ |
| Create a model | p (templates + on-device model; cloud opt-in) | ○ | ◐ (cut and connectors) | ○ | ○ | ◐ (MakerLab AI, cloud credits) | ◐ (AI generator, cloud) | ○ | ○ |
| Model catalogue | p (Discover) | ○ | ○ | ○ | ● Printables | ● MakerWorld | ● | ◐ | ○ |
| Iteration history / provenance | ◐ (projects now; slice and print records p) | ○ | ◐ (3MF projects) | ○ | ◐ (print history) | ◐ (print history) | ◐ | ◐ (print history) | ◐ (history) |
| Embeddable library for other apps | ● SlicerKit (MPL), OrcaCore | ○ (app only) | ○ | ○ | ○ | ○ | ○ | ◐ (cloud API, paid tiers) | ○ |
| Licence | App AGPL; libraries MPL | AGPL | AGPL | AGPL | Closed (PrusaSlicer AGPL) | Closed | Closed | Closed | Source-available / closed |
| Price | Free | Free | Free | Free | Free | Free; AI credits | Free + Premium | Freemium | Free + supporter |

**What the chart shows:** nobody else has more than four of these rows at once. The slicing ports have no printer control or records; the vendor apps have control and catalogues but slice in the cloud for one brand; the control apps don't slice. Forge's claim is the whole column, and most of it is still **p**, so the chart is a to-do list as much as a comparison.

## 2. The gaps

### For users
| Gap | Today | Who comes closest |
|---|---|---|
| **Slicing on the device** with a desktop-grade engine, iPhone *and* iPad | Early TestFlight apps on iPad; nothing stable on iPhone | OrcaPad, Orca Slicer Mobile |
| **Private and offline:** the model never leaves the device | Every vendor flow and multi-brand slicer uploads the model | SliceBeam (Android, stale) |
| **Native** UI per platform | Most are Flutter, web, or desktop ports | OrcaPad (iPad only) |
| **Vendor-neutral** and local printing | Bambu, Creality and Prusa tie the best flows to their cloud or brand; EasyPrint is multi-brand but cloud | Mobileraker (control only) |
| **One app from idea to print**, with provenance (model, parameters, profile, hardware, outcome) | Pieces in 3–5 apps; no record joining them | MakerWorld + Handy (Bambu-only, cloud) |
| **Android** on-device slicing | One stale AGPL app | SliceBeam |

### For developers
| Gap | Today |
|---|---|
| An **embeddable, engine-neutral slicing API** for Apple platforms (later Android) | None. Each app writes its own C bridge against one engine's internals |
| **Prebuilt libslic3r core per platform**, versioned, with licences bundled | None. Every port rebuilds Boost, TBB, CGAL and the rest itself |
| **Swappable engines** behind one ABI (Orca, Prusa, a permissive one) | None. PalmSlice had to replace one engine with the other because both wouldn't link (`landscape.md` §J) |
| A **permissively licensed** layer above the engine, so a closed app can still use the API | None. Every wrapper found is AGPL end to end |

## 3. What each piece fills

| Gap | Forge apps | SlicerKit | OrcaCore | Together |
|---|---|---|---|---|
| On-device slicing, iPhone + iPad | the product | the Swift API | the engine binary | Only all three deliver it, and each layer can be released on its own |
| Private, offline, account-free (D-24, D-38) | ✔ | runs fully on the device | — | No server anywhere in the chain |
| Native per platform (D-29) | SwiftUI now, Compose later | same C ABI on every platform | per-platform archives | The hard parts are shared; the UIs aren't |
| Vendor-neutral printing | any Moonraker (D-36) | — | — | PrinterKit (MPL) can be its own library later |
| Idea → print with provenance | ✔ (projects, `forge.json`) | slice metadata | — | The record nobody else keeps |
| Embeddable engine-neutral API | — | ✔ MPL core | — | Other apps get slicing without forking Forge |
| Prebuilt core per platform | — | consumes it | ✔ | Upstreamed, it ends the duplicate ports |
| Engine choice, including a permissive engine later | slicer picker | ✔ ABI (D-27, D-32) | Orca now | The seam that keeps D-38 route 1 open |
| Commercial route (D-38) | sell services or a brand, never the engine | stays MPL, never sold | AGPL, upstream | AGPL lives in the engine packages; the app's own code (under a CLA) and services stay sellable |

**In short:** the apps fill the user gaps, SlicerKit and OrcaCore fill the developer gaps, and the developer pieces are what make the user pieces cheap to repeat on Android and the web.

## 4. Risks

| Risk | Evidence (date) | Effect | Mitigation |
|---|---|---|---|
| **Other iOS Orca ports ship first** | OrcaPad and Orca Slicer Mobile on TestFlight (Oct–Dec 2026) | "Slices on the iPhone" stops being a headline | Compete on the whole loop, iPhone + iPad together, and provenance. Offer SlicerKit/OrcaCore to those authors: their success adopts the libraries |
| **OrcaSlicer upstreams a core-only build** (ours or another's) | OrcaPad's author asked upstream (Oct 2026); OrcaCore is written as an upstream offer | Everyone gets the binary; OrcaCore's own reason to exist shrinks | This is OrcaCore's goal (D-28). SlicerKit and the apps don't depend on being the only source |
| **OrcaSlicer ships its own mobile app** | #8406 open with no maintainer reply; a commenter says it would need a UI rewrite; Orca Cloud (2026) adds accounts and sync | A free, official, well-known rival | Low near-term likelihood (unverified, no roadmap signal). Forge isn't only a slicer: printer, scan, design, records |
| **Bambu adds slicing to Handy**, or MakerWorld goes fully mobile | Forum request open; MakerLab AI in the cloud; firmware lock-in | Bambu owners stay in Bambu's loop | Forge's audience is the open-printer (Klipper) world, which Bambu doesn't serve |
| **Prusa EasyPrint gets better** | Multi-brand since Sept 2025; a Prusa subscription is planned | Good-enough cloud slicing on any phone, for free | Privacy, offline, and no upload or size limits ("can't slice huge models") are what Forge offers that a server can't |
| **Creality Cloud** | Account-bound slicing, Premium plans | Owns Creality buyers who stay stock | Same as Bambu: neutral and local |
| **AGPL limits charging** | D-23, D-38; SliceBeam's author threatens DMCA against closed re-skins | Anyone may rebuild and give away a store app | Charge only for services, support, or the brand (D-38 route 2); keep the permissive-engine route (D-32) open |
| **App Store rules versus GPL-family licences** | VLC 2011 (D-38). Apple may delist "with or without cause" (Musi ruling, 2026-03). OrcaPad tests the AGPL-on-TestFlight path (outcome unverified) | Store release blocked or pulled | No store build before D-38 settles. Watch OrcaPad's and others' outcomes; ask a lawyer |
| **Memory and heat on phones** | Apple publishes no per-device limit; `os_proc_available_memory` reports the limit minus the app's footprint. Community measurements, late 2026, without / with `increased-memory-limit`: 8 GB iPhones ~3.3 / ~6 GiB; 16 GB M4 iPad Pro ~5 / ~16 GiB; 4 GB iPhone 12 ~2.0 GiB at launch (unverified); 12 GB iPhones unmeasured. Detail: [`ai-models.md`](ai-models.md#u4-round-4-2026-12-21-on-the-device-without-a-mac); current per-platform limits: [`3d-memory-and-reuse.md`](3d-memory-and-reuse.md#a1-the-limits-each-platform-sets) ([h3ckman/forge#329](https://github.com/h3ckman/forge/issues/329)). Ours: 20 mm cube in 0.04 s, +26 MB, on the Simulator only | Large or support-heavy models fail or get killed | Real-iPhone test is next on the roadmap. Request the entitlement; cap inputs with clear messages; optionally slice on the hub (D-05) |
| **The name** | "Forge" is common, and an "ObjectForge" scan app is on the App Store (2026) | Confusion and trademark trouble | Pick a distinctive name before 1.0 (D-23, D-38) |

## 5. Verdict
On-device slicing alone is no longer the gap. Three hobby iOS ports appeared in 2026, each rebuilding the same engine its own way. The gaps are the **shared, reusable engine layer nobody publishes** (OrcaCore's prebuilt core per platform, SlicerKit's engine-neutral MPL API) and a **private, vendor-neutral app that carries one object from idea to print with its full history** (Forge). The strongest positioning: open infrastructure every mobile slicer could stand on, plus the one native studio for open printers that keeps everything on the device.

What this means for the structure (printer reach beyond a Pi, engine distribution, the native engine's licence, revenue): [`reports/2026-12-10-strategy-review.md`](../reports/2026-12-10-strategy-review.md).

## Sources (accessed 2026-12-10)
- OrcaPad: https://github.com/iSteeb/OrcaPad · OrcaSlicer "Mobile support" issue: https://github.com/OrcaSlicer/OrcaSlicer/issues/8406
- Orca Slicer Mobile: https://github.com/SvenCarstensen/Orca-Slicer-Mobile · SliceBeam: https://github.com/utkabobr/SliceBeam
- Pikaslice: https://apps.apple.com/app/id1626109223 · AI Photo to 3D: CAD & Slicer: https://play.google.com/store/apps/details?id=dev.soyka.cad
- Prusa EasyPrint: https://help.prusa3d.com/article/easyprint_898029 · https://blog.prusa3d.com/prusa_easy_print_on_phone_tablet_110894/ · multi-brand: https://www.tomshardware.com/3d-printing/prusas-mobile-slicer-now-works-with-competitors-3d-printers-new-easyprint-tool-works-with-bambu-creality-and-more · https://all3dp.com/4/prusas-easyprint-app-can-now-send-jobs-to-non-prusa-printers-except-for-bambu-lab/
- Creality Cloud: https://wiki.creality.com/en/creality-cloud · https://apps.apple.com/app/id1577663728 · https://www.apkmirror.com/?p=13504120
- Bambu Handy: https://apps.apple.com/ca/app/bambu-handy/id1625671285 · slicing request: https://forum.bambulab.com/t/slice-and-send-to-printer-directly-from-bambu-handy/101524 · MakerWorld cloud print: https://forum.bambulab.com/t/makerworld-cloud-print-online/159988
- Bambu authorization firmware: https://www.tomshardware.com/3d-printing/bambu-lab-removes-third-party-app-support-for-p-and-a-series-3d-printers · https://blog.bambulab.com/p/a1a5ea3f-ee11-4788-90b0-35f3420713cc/ · fork takedown: https://www.tomshardware.com/3d-printing/developer-re-enables-3d-printer-features-that-bambu-lab-disabled-firm-promptly-threatens-legal-action-orcaslicer-bambulab-project-now-shuttered
- Orca Cloud: https://cloud.orcaslicer.com/wiki/ · https://all3dp.com/4/massive-orcaslicer-update-lands-with-z-anti-aliasing-stronger-gyroid-infill-and-a-cloud-of-its-own/
- SimplyPrint on Orca and mobile (vendor pages): https://simplyprint.io/articles/orcaslicer-android-mobile · SliceFleet: https://wordpress.org/plugins/slicefleet-for-woocommerce/
- MakerLab AI: https://3dprintingindustry.com/news/meshy-and-makerworld-team-up-to-put-ai-3d-model-generation-in-bambu-lab-users-hands-250281/ · https://www.fabbaloo.com/?p=236060 · Aimia: https://all3dp.com/4/bambu-lab-unites-top-ai-3d-generators-in-makerworld-with-the-new-aimia-hub/
- Scanning apps: https://www.kiriengine.app/faq/what-kind-of-file-formats-can-kiri-engine-export · https://learn.poly.cam/hc/en-us/articles/29647691255316 · https://apps.apple.com/app/id6774839860 (Sculpt) · https://apps.apple.com/us/app/stl-buddy-fast-3d-scanner-app/id6755984183 · https://apps.apple.com/us/app/objectforge/id6781685602
- Embeddable engines: https://npmjs.com/package/cura-wasm · https://github.com/SynDaverCO/symple-slicer · https://docs.grid.space/kiri-moto/engine-apis · https://socket.dev/npm/package/three-slicer · https://discourse.threejs.org/t/three-slicer-an-open-source-web-browser-slicer-project-based-on-orcaslicer/93513 · https://libraries.io/npm/orcaslicer-addon
- Mobileraker releases: https://www.apkmirror.com/apk/p-schmidt/mobileraker/
- iOS memory: https://developer.apple.com/documentation/bundleresources/entitlements/com.apple.developer.kernel.increased-memory-limit · https://github.com/seedds/nxnative/issues/3506 · https://github.com/SideStore/SideStore/issues/1616 · https://github.com/dotnet/runtime/issues/136569 · [`ai-models.md`](ai-models.md#u4-round-4-2026-12-21-on-the-device-without-a-mac)
- App Store removals: https://www.macrumors.com/2026/03/18/apple-wins-victory-musi-app-store-lawsuit/ · https://techcrunch.com/2024/04/15/apple-pulls-a-game-boy-emulator-for-app-store-violations-but-says-game-emulators-are-allowed
