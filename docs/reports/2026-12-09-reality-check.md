# Reality check from Claude Code

_2026-12-09. The first Claude Code pass over the revision 7 seed, run from the session that has worked on this printer since 2026-12-04 (the Marlin fork, its Cura profiles, the ISP recovery). It checked the plan against the Mac, the printer, and upstream sources. Nothing in the plan was changed; this doc lists what should change. "Verified" means a command was run or a source was read; "Inferred" is judgement._

## Verdict
The direction holds: Klipper + Moonraker first, a control app, then on-device slicing behind gate G1. The **order** in `guides/working-with-claude.md` doesn't fit this machine: it starts a multi-hour engine build first, on an early Xcode beta, with 43 GB of disk free, and the scripts have two bugs that stop that build partway. **Do Phase 0 now; prepare the Mac; then start the engine build.**

One finding is new to the plan and comes from real prints: **heat creep on this hotend**, and OrcaSlicer has no setting that prevents it the way Cura's did (below).

## The printer as it is (use these, not older notes)
| | Value | Source |
|---|---|---|
| Board | Creality V1.1.5 Silent, ATmega1284P 16 MHz, TMC2208 standalone | Marlin fork |
| Bootloader | Optiboot, **115200** baud. Recovered over ISP 2026-12-09; high fuse now **`0xDE`** (1 KB boot section), so resets always start at Optiboot | Marlin `docs/RECOVERY-ISP.md` |
| Bed / Z | **235 × 235**, Z 250 (the docs say 220 × 220 in `CLAUDE.md` and `forge-ios/docs/ios-app.md`) | `Configuration.h` |
| Extruder | Bowden, **all-metal hotend**, 0.4 mm; E 97.40 steps/mm → Klipper `rotation_distance` **32.854** | measured |
| Material | PLA at ~200 °C (205 first layer), bed 65, flow 0.92–0.95 (the docs say PLA+) | prints |
| Tested motion | accel **500 mm/s²** X/Y, junction deviation 0.08, max feed 500/500/5/50. Nothing faster has been printed | Marlin config |
| Probe | none; manual levelling | |
| Display | stock ST7920 12864 with knob | |
| Rollback | `firmware/ender3pro-v115-marlin2.1.3.hex` in the Marlin fork (one USB flash) | |
| Slicer today | Cura 5.13 with *Alex Minis v6* and *Alex Normal v2* (Marlin fork `cura/`); `tools/cura_slice/` slices headless with Cura's engine | |

## The Mac
Verified 2026-12-09:
- **Only Xcode-beta 26.0** (build 17A5295f), iOS SDK 26.0, Swift 6.2, Apple clang 17. No iOS Simulator runtimes. Forge assumes Xcode 27 / iOS 27 (D-01); `guides/working-with-claude.md` assumes Xcode 26.3+ for the Claude agent in Xcode; SK-25 assumes Swift 6.3.
- **43 GB free** of 926 GB (96 % used).
- cmake 4.0.0, autoconf 2.72, pkg-config, python 3.12; **missing ninja, automake, libtool**, shellcheck, git-lfs. `/bin/bash` is 3.2.
- Claude Code's sandbox can't open USB devices (avrdude, serial ports) or run `brew install`; Alex runs those in his terminal. It can only write in the folders a session is given.

## Before the first engine build
1. **Install a release Xcode 27.x** and an iOS 27 simulator runtime; then remove Xcode-beta 26.0. CI uses release Xcodes, so local and CI binaries should match. (Alex)
2. **Free disk to ~100 GB.** Estimate (Inferred): Xcode 27 ~15–20 GB installed, a simulator runtime ~8 GB, the engine's sources and two slices 10–18 GB, DerivedData. (Alex)
3. `brew install ninja automake libtool shellcheck` in a terminal (step 0 does this too, but needs the network and `/opt/homebrew`). (Alex)
4. **Script fixes** (Verified bugs):
   - `engines/orca/scripts/steps/09f_qhull.sh:26` clones `v2020.2`; the tag is `2020.2`. Inherited from PalmSlice.
   - `steps/14_orca_libslic3r.sh:68`: `"${ASSIMP_ARGS[@]}"` is empty for v2.4.2 and bash 3.2 aborts under `set -u`. Use `${ASSIMP_ARGS[@]+"${ASSIMP_ARGS[@]}"}`.
   - `steps/09d_cgal.sh:42`: `curl -L` without `-f` saves a 404 page as the zip.
5. **Disable `orca-release-watch.yml`** until `patches/v2.5.3` exists: upstream (v2.5.3) is already newer than the lock (v2.4.2), so it would start a release build that fails at the patch step.
6. Expect the first build to have **no `sk_orca_engine`**: `shim/` holds headers only, so step 17 skips. That's first light for libslic3r, not an engine yet.
7. Smaller: zlib is pinned to `v1.3.2` where PalmSlice built master (untested combination); `scripts/README.md` and `patches/README.md` are referenced but were lost in the merge; `docs/ci.md` names `engine-build.yml` (the file is `orca-engine-build.yml`); SK-03 points to `docs/build-notes.md` (now `orca-build-notes.md`); `AGENTS.md` lists `benchmarks.md`, which doesn't exist yet.

Verified fine: `bash -n` passes on all 25 scripts; `--slice ios-simulator` is handled; every pinned tag except Qhull's exists (OrcaSlicer v2.4.2 = `8500fcd`, v2.5.3 = `40c0512`, both match the lock); the 2.4.2 patch is byte-identical to PalmSlice's; `CMAKE_POLICY_VERSION_MINIMUM=3.5` is passed where PalmSlice passed it; `abi/sk_engine.h` compiles as C99 and C++17.

## Phase 0 corrections (`guides/print-server.md`)
- **A6, flashing:** this board's Optiboot is **115200**. `make flash FLASH_DEVICE=/dev/serial/by-id/…` already runs `avrdude -c arduino` with avrdude's default 115200 (Verified in Klipper's `src/avr/Makefile` and `Kconfig`). The 57600 line in Klipper's config header is for other Melzi bootloaders. The ISP programmer exists and the bootloader is known good.
- **"Before touching firmware":** done. The values are in the Marlin fork's `Configuration.h`; the rollback `.hex` is in its `firmware/`.
- **A7, `printer.cfg`** from `printer-creality-ender3-2018.cfg` (Verified: same pins and directions as the Marlin build; not `…ender3pro-2020.cfg`, which is the 32-bit 4.2.2 board):
  - `[printer] max_accel: 500` to start (the stock 3000 is 6× anything printed); raise only after a ringing test. `max_velocity: 200` is plenty at that acceleration.
  - `[extruder] rotation_distance: 32.854`; `PID_CALIBRATE` both heaters; keep `verify_heater` defaults.
  - Run `STEPPER_BUZZ` on each motor before the first home.
  - Input shaping needs an ADXL345 and Klipper's host MCU (`[mcu rpi]`), which the doc leaves out. Later.
- **A8, `moonraker.conf`:** `trusted_clients` of all of 192.168.0.0/16 and 100.64.0.0/10 lets every LAN and tailnet device in without a key, and Forge's API-key path would never be exercised. Trust only the Pi itself and specific hosts; give the app a key. CORS doesn't matter to a native app.
- **Slicer during Phase 0: keep Cura 5.13** with Minis v6 / Normal v2, uploading through `[octoprint_compat]`. Its heat-creep protections have no OrcaSlicer equivalent yet (next section).

## Heat creep: a requirement the plan doesn't have yet
**What happened:** the Crusader mini chewed through its filament twice (2026-12-05). Cause: an all-metal hotend on a Bowden tube, with retractions piling up on the same stretch of filament (up to 65 passes through the feeder on the base top and feet). Cura's `retraction_count_max` (10, later 15, per 5 mm of filament) fixed it; Normal v2 also uses combing "not on outer surface", which cut the W letter's retractions from 679 to 19.

**OrcaSlicer 2.5.3 has no retraction count cap** (Verified: no such key in `src/libslic3r/PrintConfig.cpp` at v2.5.3). Its closest settings are `reduce_infill_retraction` (no retraction for travels inside infill), `reduce_crossing_wall`, and `retraction_minimum_travel`. They reduce retractions but don't bound pile-ups. Klipper's firmware retraction has no cap either (Inferred).

**Proposal:**
- An **engine-neutral retraction cap** as a G-code post-process step in SlicerKit (GCodeKit): at most N retractions per filament window, the rest skipped, exactly as Cura does. It works for every engine, it's small, testable, and MIT-clean (written from the rule, not from Cura's code). It may also be a good first upstream contribution to OrcaSlicer later.
- A **pile-up metric** in the golden tests and in Forge's slice results: the most retractions on any 5 mm of filament. The Marlin fork's analysis scripts already compute it.
- The Ender's Orca process profiles (Phase 2b) start with `reduce_infill_retraction` and `reduce_crossing_wall` on, `retraction_minimum_travel` 1.5, retraction 5 mm until the retraction test picks a shorter one.

## Doc contradictions (for the next chat revision)
- **One repo or several:** D-21 (`decisions/README.md:168`) says the core and engines are separate repos; D-28 and SK-30 say one repo. Still "separate" in SK-01's reasoning, `CLAUDE.md:95`, `research/landscape.md:52`.
- **Version numbers:** `SlicerKit/docs/engines.md:130` says one SemVer covers every product, but the SlicerKit roadmap tags "SlicerKitOrca 0.1.0" (`:44`) and makes G2 "SlicerKitPrusa 0.1.0" (`:57`); elsewhere G2 is "SlicerKit 0.2.0".
- **Build time:** "about an hour" (D-21) vs "several hours" (`orca-scripts.md`); PalmSlice's step times add to ~55–75 minutes per slice.
- **"Official aarch64 builds start at 2.5"** (D-06 area, SK-02) is wrong: OrcaSlicer 2.4.x already ships aarch64 AppImage and flatpak builds (Verified). Running them headless on Pi OS Lite is unproven.
- **D-30** (this handoff protocol) is still "Proposed" though everything runs on it.
- `roadmap.md:20` cites `UNPACK.md`, which only exists in the download.
- Claims that were run in a chat sandbox, not here: "37 of 79 hunks fail on v2.5.3", "shellcheck and actionlint clean". Re-check when shellcheck is installed.

## Licensing
- Forge: AGPL-3.0, public, personal installs, no App Store (D-14). Consistent.
- **TestFlight is Apple distribution** too; installs for anyone but Alex raise the same terms question as the App Store.
- SlicerKit: **no `LICENSE` or `NOTICE` files exist yet**; the core is "MIT (proposed)" (SK-20, question 13) while `AGENTS.md` says to treat it as AGPL until decided. `abi/sk_engine.h` has no SPDX line. The shim says AGPL-3.0-only while PalmSlice is "or later"; fine if intended.
- The MIT packages (GCodeKit and others) must not port code from Orca's G-code processor or Cura's.

## Recommended order
| # | What | Who | Blocks on |
|---|---|---|---|
| 1 | **Phase 0: Klipper on the Ender** with `infra/pi` (the corrections above are built in, D-34); Cura uploads; Mobileraker | Alex hands-on, Claude for configs | nothing |
| 2 | **Mac prep:** Xcode 27 + simulator runtime, disk to ~100 GB free, brew tools | Alex | — |
| 3 | SlicerKit track B (package skeleton, `SKTestEngine`, schemas, CI): no engine needed | Claude Code | 2 for simulator tests; can start on Linux CI |
| 4 | SlicerKit track A: script fixes, then the engine build (simulator slice first) | Claude Code + a long build | 2 |
| 5 | Forge Phase 1 (control app in `forge-ios`, shared packages in `forge`, D-35) | Claude Code | 1 and 2 |

Optional calibration for step 4: build PalmSlice once on the new Xcode. It's the pipeline SlicerKit adapted, so it separates "this Mac's toolchain" problems from "our adaptation" problems.

## Questions for Alex (only the ones that block the first steps)
1. ~~Pi 4 or Pi 5?~~ Answered 2026-12-09: Pi 5, 8 GB, 128 GB microSD.
2. Tailscale now, or LAN only for the first week? (question 8)
3. OK to install Xcode 27 and free disk space first? What can go (Xcode-beta 26.0, old simulators, DerivedData)?
4. SlicerKit core license, MIT or AGPL (question 13): needed before the first `LICENSE` file.
5. Apple Developer Program (question 2): without it, personal installs expire every 7 days and there's no push or iCloud container.
6. Which iPhone and iPad, on which iOS? The plan measures on an "iPhone 18 Pro".
