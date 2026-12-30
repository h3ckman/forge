# Plan: PrusaSlicer's core, built the way OrcaCore is ([h3ckman/SlicerKit#132](https://github.com/h3ckman/SlicerKit/issues/132))

**Status:** in progress. The fork and SlicerKit's engine are released (SlicerKit 0.8.0, 2026-12-29), and the app is in review ([h3ckman/forge-ios#499](https://github.com/h3ckman/forge-ios/pull/499)). Left: the app's merge, a real iPhone and two test prints. Section 11 has each step · **Updated:** 2026-12-29

**Goal:** Thingforge can slice with PrusaSlicer's core on the iPhone and iPad, beside OrcaSlicer's. The core comes from Alex's fork, [h3ckman/PrusaCore](https://github.com/h3ckman/PrusaCore), built and published the way [h3ckman/OrcaCore](https://github.com/h3ckman/OrcaCore) builds and publishes Orca's.

**Decided already:**
- PrusaSlicer is the second engine ([D-27](../decisions/D-27-more-than-one-slicer.md), SlicerKit's SK-24).
- A fork builds the slicing engine on its own, without the desktop app, and SlicerKit holds the engine package (SK-21).
- **The base is PrusaSlicer's own `master`,** which is 3.0.0-beta1 today (Alex, 2026-12-26), not the older 2.9 line.

This plan is how.

**Three parts, in order.** A is the fork, B is SlicerKit's engine, C is the app. A and B are one engineer session each, because they are two repos. C is small.

## 1. What's there today
This is where the work started. Read on 2026-12-26, and checked again by the engineer the same day (step A0). File names are PrusaCore's, at `e45e1e9d08`, unless another repo is named.

| Thing | State |
|---|---|
| PrusaCore | A plain fork made on 2026-12-26. Its only branch, `master`, is at `e45e1e9d08781ef3aac1bfaed6af4be1e14b23fb`, the commit PrusaSlicer tagged `version_3.0.0-beta1` on 2026-12-16. No tags, and GitHub lists no workflows for it yet. Its settings match OrcaCore's since 2026-12-26 (section 2) |
| Alex's clone | `~/Development/PrusaCore`, clean, with `origin` (the fork) and `upstream` (prusa3d/PrusaSlicer). It holds the source already, so starting needs no download |
| Desktop app to compare with | [3.0.0-beta1](https://github.com/prusa3d/PrusaSlicer/releases/tag/version_3.0.0-beta1), for Mac and Windows. Linux gets it through Flathub only |
| SlicerKit `engines/prusa` | A `LICENSE`, and an `engine.lock.json` that names 2.9.7. No code |
| SlicerKit's notes | `docs/engines/prusa-build-notes.md` describes an older iOS recipe for 2.9.6. Its dependency problems are worth reading; its patches and stubs don't apply |

### What 3.0 makes easier
- **Prusa's own printers come with it,** Alex's new CORE One included (Alex, 2026-12-26). The only profile we add is the Ender-3 Pro's (step A5b).
- **A small slicing interface:** `init_print`, then `update`, then `slice` (`src/libslic3r/include/libslic3r/InitPrint.hpp` and `IPrint.hpp`). Errors and warnings are codes that name the setting. Progress and cancel are built in. The G-code comes back in memory.
- **No shared plate map.** The process-wide state that 2.9's command line had to fill is gone.
- **The slicing library stands alone.** It needs nothing from the interface's code, and plastic slicing reads no data file except profiles.
- **Less to build than the list suggests:** STEP import (OCCT) and the profiler (Tracy) can stay out.

### What 3.0 makes harder
- **It won't build without the interface:** `src/CMakeLists.txt` stops with an error when `SLIC3R_GUI` is off.
- **The code that reads profiles sits in the interface's library,** `slic3r-shared`, which has 626 source files. We need 31 of them (step A5).
- **More libraries:** 54 recipes, where 2.9 had 28. The core needs 30, plus zlib from the system (step A2).
- **Printers are put together from parts:** a printer, its nozzle, a feeder and a sheet. Each print setting and filament carries a condition that says which of those it fits (step B5).
- **It's C++20,** and a beta that can still change.
- **Three things are missing** that Orca's engine does for us. They're in section 3, to read before writing code.

### How it differs from Orca
| Topic | OrcaCore | PrusaCore |
|---|---|---|
| Choosing dependencies | We added `DEPS_CORE_ONLY` | We add the same option on top of upstream's `PrusaSlicer_deps_SELECT_<name>` ones |
| Dependency recipes | `deps/<Name>/<Name>.cmake` | `deps/+<Name>/<Name>.cmake`, through `add_cmake_project` |
| Libraries only one has | OCCT, OpenCV, assimp, Draco, libnoise | LibBGCode, heatshrink, prusa_fdm_mixer, libassert, cpptrace, libdwarf, fmt, spdlog, ryml |
| Main build | We added `ORCA_CORE_ONLY` | We add `PRUSA_CORE_ONLY` |
| Language | C++17 | C++20 |
| Bundled libraries | `deps_src/` | `bundled_deps/` |
| Slicing calls | `apply`, `validate`, `process`, `export_gcode` | `init_print`, `update`, `slice` |
| Profiles | JSON, from many makers | YAML, from Prusa only. We add the Ender-3 Pro |
| Version | `SoftFever_VERSION` in `version.inc` | `SLIC3R_VERSION` in `version.inc` |
| Desktop app to compare with | A Linux AppImage | A Mac download |
| Prints made one object at a time | Checked before slicing; a clash stops the slice | Not checked, so we warn (section 3) |

## 2. Alex's part
### Decisions (Alex, 2026-12-26)
1. **It starts now.** PrusaCore also takes OrcaCore's terms for outside contributors: a sign-off line on each commit (the DCO, [D-23](../decisions/D-23-license-boundaries.md)).
2. **Which printers: Prusa's own, and the Ender-3 Pro** ("Now"). Prusa's come with 3.0. The Ender's settings come from the repo Alex picked, [PrusaSlicer-settings](https://github.com/prusa3d/PrusaSlicer-settings). They're in PrusaSlicer's old format, so they get converted (step A5b), and a print on Alex's Ender checks them (step B8). PrusaCore's first release waited for the conversion. SlicerKit's didn't wait for the print (Alex, 2026-12-28: "Release doesn't wait on a test print.").
3. **Prints made one object at a time: we warn, and slice anyway** ("the user should just visually check"). 3.0 doesn't check that the print head clears a finished object (section 3). Orca's engine does, and stops only when it finds a clash. That stays as it is.
4. **Downloads: yes,** the 30 source packages in section 12. Prusa's Mac app is on Alex's Mac already. It's 3.0.0-beta1, the version we compare with.
5. **GitHub's Macs: yes.** One run saves the built libraries for later, then one run per release. A full run is three builds; Orca's took about two hours on 2026-12-20 ([run](https://github.com/h3ckman/OrcaCore/actions/runs/50647321943)). GitHub [deletes saved libraries](https://docs.github.com/en/actions/reference/workflows-and-actions/dependency-caching) that no run has used for a week, so a release that comes later than that builds them all again.

**Which commit of `master`.** Each of our releases is built from one fixed commit. The first is the newest one on 2026-12-26, `e45e1e9d08`, which is 3.0.0-beta1. We move when Prusa tags a newer version and there's a reason to. It has to be a tagged version, because the comparison tests need a desktop app of exactly the same one. Each move is a new `core/…` branch, as in OrcaCore.

### Settings only Alex can change
**Done on 2026-12-26:** the fork's general settings and both protections (`core/*` branches, `core-v*` tags). They read the same as OrcaCore's.

**Done since:** workflows (GitHub's automatic jobs) are on, and `core/version_3.0.0-beta1` is the default branch (2026-12-27).

**PrusaSlicer's own 12 workflows are off** ([h3ckman/PrusaCore#10](https://github.com/h3ckman/PrusaCore/issues/10)). They came with the fork, and they can't do anything here: each one calls workflows in two Prusa repos that aren't public. Only our own `core.yml` is on.

## 3. Four things to know before writing code
Three are missing from 3.0, and one is a gap of ours. Each has a test that's written before the code (step B3).

### Prints made one object at a time (safety)
When a plate prints one object at a time, the print head can hit an object that's already finished.

- **Orca checks for that before it slices.** When an object stands too close to another, or is too tall for the head to pass over, the slice stops with a message that names it. Our Orca engine does the same as OrcaSlicer's own app (`print.validate` in `engines/orca/shim/job.cpp:557`). With enough room, it slices without a word.
- **PrusaSlicer 3.0.0-beta1 doesn't.** The call to its check is commented out (`src/libslic3r/src/libslic3r/Print.cpp:1597`), and the code behind it isn't built.
- **What we do: slice, and warn** (Alex, 2026-12-26). When a job has `complete_objects` on and more than one object on the plate, the shim (our thin layer between SlicerKit and the engine) adds a warning to the result, with a code of its own: check that the print head clears each finished object. The objects' names go into the sentence itself, because the sentence is all the app shows of a warning (`App/Sources/Slicing/EngineSlicer.swift:142`). Copies count as objects. The interface doesn't change: a result can carry warnings already (`abi/schemas/job-result.schema.json`), and the app shows them with the sliced plate.
- **Nobody meets it yet.** The app has no switch for printing one object at a time, and no profile we ship turns it on. The change that adds the switch also adds a line to the check before a print, which the person has to tick.
- **Don't trust `sequential_collision_detected`** in the result: in this version it's always empty. 3.0 does warn when toolpaths cross (`GCodeConflict`), but that's a different check and no replacement.
- **Later, as its own piece of work:** a check of our own, so that the warning only comes when objects really are too close. PrusaSlicer 2.x had a simple one to start from. It grows each object's outline by the space the head needs and looks for overlaps, then compares the height of all but the last object with the room under the gantry (`git show 'e43ff45dac^:src/libslic3r/Print.cpp'` in Alex's clone, lines 435–517). If Prusa turns its own check back on first, we use that.

### Other makers' printers
3.0 comes with Prusa's own printers. [Prusa's profile server](https://preset-repo-api.prusa3d.com/v2/repos) offers no others today, and [Prusa says](https://github.com/prusa3d/PrusaSlicer/releases/tag/version_3.0.0-alpha11) the other makers' profiles are put off. Profiles are a new YAML format, so the older vendor files don't load as they are. 3.0 can convert the settings inside them, though.

- **What we do:** offer Prusa's printers and the Ender-3 Pro, which we convert ourselves (step A5b). Someone with another printer uses Orca's engine, and the app has to say so. Today it would pick the first printer in the list without a word; [h3ckman/forge-ios#481](https://github.com/h3ckman/forge-ios/issues/481) fixes that, and it comes before Part C.
- **Other makers after that** can take the Ender's route. These settings are untested with 3.0, so each printer needs a check of its own, and Alex's word first.

### A failed internal check ends the app
3.0's code is full of internal checks (`ASSERT` and its relatives). In the libraries we build, more than 250 of them stay on in release builds, and a failed one stops the whole program. On an iPhone, Thingforge would close in the middle of a slice.

- **What we do:** the checks come from the library libassert, which lets a program [set its own failure handler](https://github.com/jeremy-rifkin/libassert/blob/v2.2.1/README.md#custom-failure-handlers). Ours throws an error, so the job fails with a message and the app stays open. `Slic3r::ScopedAssertHandler` (`src/slic3r-base/include/Slic3r/Assert.hpp`) already sets one and puts the old one back.
- **Test it** with a check made to fail on purpose, in each of the four places where a slice runs code: the calling thread, `tbb::parallel_for`, a `tbb::task_group` (the supports) and `tbb::parallel_pipeline` (writing the G-code).
- **A few places still end the app,** whatever we set. A check inside a `noexcept` function does, such as the two in `Image`'s constructor (`src/slic3r-domain/include/Slic3r/Domain/Image.hpp`, lines 28 and 33). And two places in libslic3r stop the program without a check: `PrintObject.cpp:2748`, when it's handed no regions, and `GCode.cpp:925`, for a bad value in an environment variable that an app never sets. List any others you find, and what sets them off.
- **It works, on the Mac and in the iOS Simulator** (step A1). One of PrusaSlicer's own checks, in a release build, failed in the calling thread and inside `tbb::parallel_for`. Each time it was caught, and the program went on. PrusaSlicer does the same while it works out profiles: `preset_eval_assert_handler` (`PresetCollectionEvaluator.cpp`) throws. Left to prove: the same in the middle of a slice.
- **Set ours when the engine loads, and again around each job.** There's one handler per process. Every `PresetEvaluator` swaps in its own for as long as it lives (`PresetEvaluator.cpp:546`), then puts back the one it found (`Assert.hpp:35`). Say a look at a printer's settings starts before a job and ends during it: unless ours was there from the start, it puts back PrusaSlicer's, which ends the app. Keep no evaluator alive while a job runs.
- **libassert builds for the simulator as it is,** so nothing of ours has to replace it. Don't switch to the browser fallback in `Assert.hpp`: it always ends the program.

### Our own G-code check refuses Prusa's files
Thingforge checks every sliced file with SlicerKit's `GCodeGuard`, and a file that fails can't be printed or exported. In SlicerKit 0.6.0, which the app uses, that check refuses CORE One files because of two things in the printer's own start code. With a 0.4 mm nozzle or a smaller one, the purge line is thicker than the check allows. And for plastics that need a warm chamber, the head waits 9 mm off the bed, whatever the nozzle. That came from running the check on two files written by hand from the profile.

- **Fixed in SlicerKit 0.7.0** ([h3ckman/SlicerKit#135](https://github.com/h3ckman/SlicerKit/pull/135)): start code has limits of its own, and the print itself is checked as strictly as before.
- **Two stay refused for now:** the CORE One INDX, and an XL with several tools. They purge far more in one spot, and the INDX does it in the middle of a print too. That's [h3ckman/SlicerKit#137](https://github.com/h3ckman/SlicerKit/issues/137). Until it's done, step B5 leaves them out.
- **Real slices for the CORE One pass,** in PLA and in ASA ([h3ckman/SlicerKit#133](https://github.com/h3ckman/SlicerKit/issues/133)).

## 4. One layer for every app
Every app has to make the same calls, whichever slicer is behind them, so that no app fills up with code for one slicer (Alex, 2026-12-26). That layer is SlicerKit, and a second slicer is its first real test. Slicing works that way already. What's still missing is listed below, with the step that adds it.

**The rule:** an app asks SlicerKit, and SlicerKit asks the slicer. An app never calls a slicer, uses a slicer's own setting names, reads meaning into its profile names, or has code for one slicer only.

| Layer | What it holds | Who shares it |
|---|---|---|
| One shim per slicer (`engines/<id>/shim`, C++) | Everything special about that slicer | Every platform: the same code |
| The C interface (`abi/sk_engine.h`) | One set of functions for every slicer | Every platform |
| SlicerKit and GCodeKit (Swift) | The order settings apply in, limits, matching, carrying settings over, progress, errors, reading and checking G-code | The Apple apps today |
| The app | Screens, and what the person chose | Nobody: each platform has its own |

**The calls every app makes:**

| When the person | The app calls |
|---|---|
| picks a slicer | `descriptor` and `availability`: its name, version and abilities. What it can't do stays hidden |
| picks a printer, a print setting or a filament | `bundledProfiles`, then `processes(for:)` and `filaments(for:)`. **New:** the printer that matches a saved one, what each printer starts with, and how big its bed is |
| looks at the settings | `settingsSchema`. **New:** the values that the chosen profiles come with |
| changes a setting | `Configuration`: 13 shared settings under SlicerKit's names, any other under its key in the schema |
| slices, watches or stops | `estimate()` (will it fit in memory?), `process(requests:)`, `outputs`, `progress`, `cancel()` |
| switches to the other slicer | `carried(to:)`, which reports what changed on the way |
| previews, exports or prints the result | GCodeKit's `GCodeDocument` and `GCodeGuard` |

**What was missing on 2026-12-26** (the app's `main` at `5bb958b94b`). SlicerKit 0.7.0 and 0.8.0 have its part of all of these, and the app's part is in [h3ckman/forge-ios#499](https://github.com/h3ckman/forge-ios/pull/499), except the pictures ([h3ckman/forge-ios#485](https://github.com/h3ckman/forge-ios/issues/485)):
- **Three choices the app makes by OrcaSlicer's names.** [h3ckman/SlicerKit#134](https://github.com/h3ckman/SlicerKit/issues/134) moves them into SlicerKit, before the engine's tests are written (step B3):
  - *what a printer starts with:* the app looks for "0.20mm standard", but a CORE One starts with "0.20mm BALANCED". The guess is wrong for Orca too: 63 of the 120 Creality printers get a print setting made for another one ([h3ckman/SlicerKit#138](https://github.com/h3ckman/SlicerKit/issues/138));
  - *which of the slicer's printers a saved one is:* with no match, the app takes the first in the list ([h3ckman/forge-ios#481](https://github.com/h3ckman/forge-ios/issues/481));
  - *which values a profile comes with:* the app takes supports for an on/off switch, but in 3.0 it's a three-way choice.
- **How big a printer's bed is.** SlicerKit doesn't say, so the app draws the saved printer's bed when it knows the size, and an Ender-3 Pro's when it doesn't. It measures each object's place from the middle of that bed. The slicer starts from the middle of the bed in its own profile, so where the two differ, the print lands somewhere else than the plate shows ([h3ckman/forge-ios#488](https://github.com/h3ckman/forge-ios/issues/488)). [h3ckman/SlicerKit#140](https://github.com/h3ckman/SlicerKit/issues/140) adds the bed and the height to the list of printers, for both slicers. The beta needs it, so it comes before this engine (step 3b in section 11).
- **Which pictures a printer's screen wants** ([h3ckman/forge-ios#485](https://github.com/h3ckman/forge-ios/issues/485)). The same SlicerKit issue adds them.
- **Which of two nozzles.** The CORE One's 0.4 mm nozzle comes in two kinds, plain and high flow, and both fit a printer saved with "0.4". Step B5 puts the one it's sold with first, and Part C asks.
- **Whether a slicer is a beta.** The app should say so, and SlicerKit can tell from the version: `3.0.0-beta1` has a part after the number. Step B2 adds that.
- **What a slicer can't do.** SlicerKit says it, and the app never asks. Part C does.
- **Which slicer a kept plate was made with.** The app keeps the names of the three profiles, but not whose they are. Part C adds that.
- **Nothing checks the rule** except whoever reviews the change. Part C adds a test.

**Android and desktop:**
- **Android** comes after iOS 1.0 ([D-29](../decisions/D-29-native-everywhere-ready-for-android-and-the-web.md)). The slicers, their shims and the C interface are the same there. SlicerKit's own part is Swift, and a trial decides how Android gets it ([h3ckman/forge-android#1](https://github.com/h3ckman/forge-android/issues/1)). If the same Swift code runs there, the app calls it through a thin wrapper. If not, SlicerKit gets a Kotlin version with the same calls, and its tests become files that both versions have to pass. Either way it lives in SlicerKit, not in the app, and nobody writes it before the trial.
- **Desktop:** no desktop app is planned. The iPad app can run as it is on Macs with Apple's chips. A Mac app of its own would use the same Swift package. Windows and Linux would be where Android is.

## 5. Part A: the fork (PrusaCore)
**Result:** a release named `core-v3.0.0-beta1-r1` on PrusaCore, with one archive each for the iPhone, the iOS Simulator and the Mac, each with its SHA-256 and every license.

**Copy from OrcaCore's branch** `core/v2.5.4`, at `03e95098dd`. Take how things ended up there, not the route.
- *Its own files:* `build_core.sh`, `deps/deps-ios.cmake`, `deps/relocate-package.cmake` (for step A7), `cmake/modules/OrcaCorePackage.cmake`, `cmake/modules/OrcaCoreConfig.cmake.in`, `.github/workflows/core.yml` and `.github/ISSUE_TEMPLATE/core_build.yml`. Its `rebase_check.yml` is turned off: leave it out.
- *Its edits to OrcaSlicer's files:* each one is a problem already solved, so read them all before step A1. In Alex's clone of OrcaCore: `git diff v2.5.4 03e95098dd -- CMakeLists.txt deps deps_src src`.

### Where and how
- **A worktree of Alex's clone,** on the branch `feat/core-build`. The clone doesn't ignore `.claude/worktrees/` yet, so add that line to its `.git/info/exclude` first. That file is local and never committed; Orca's clone has the same line.
- **Build folders outside the clone:** `~/Development/prusa-core-build`. Orca's engine build takes 8.2 GB; keep 20 GB free.
- **Rules:** our kit isn't in this repo, so the brief points at forge's `.agents/rules/`. PrusaSlicer's own `CLAUDE.md` and `.claude/rules/` load too and are worth reading. For our commits, ours win.
- **Commits:** one topic each, with plain titles like OrcaCore's ("Add a core-only option to the dependency build"). Every edit to one of PrusaSlicer's files sits behind an option of ours, nothing is deleted, and the desktop build stays as it was. That's what keeps moving to a newer version cheap. Three files are exceptions, because step A9 makes them ours: `README.md` and the two in `.github/ISSUE_TEMPLATE/`. Sign each one off (`git commit -s`): PrusaCore takes OrcaCore's terms (decision 1).
- **Name the repo in every `gh` command:** `--repo h3ckman/PrusaCore`. The clone also knows PrusaSlicer's own repo, as `upstream`. Without a name, `gh` can pick that one, and a pull request would open there, in public.
- **New files** start with `SPDX-License-Identifier: AGPL-3.0-only`.
- **`core/*` branches can't be force-pushed,** so work stays on `feat/core-build` until it's reviewed (step A10).

### A0. Check this page
**Done on 2026-12-26.** Nothing in section 1 differs from the repo or this Mac ([the note](https://github.com/h3ckman/SlicerKit/issues/132#issuecomment-8105252563)).

### A1. Try the risky parts first
**Done on 2026-12-26,** in under half an hour: every risky part builds and runs ([the table](https://github.com/h3ckman/SlicerKit/issues/132#issuecomment-8105252563)).
- **16 libraries for the iOS Simulator:** GMP, MPFR, Boost, TBB, zstd, Blosc, libdeflate, Imath, OpenEXR, OpenVDB, heatshrink, LibBGCode, prusa_fdm_mixer, libdwarf, cpptrace and libassert. 12 more came along for the programs. Of the 30, only CGAL and JPEG haven't been built yet.
- **Two programs, on the Mac and in the simulator:** one lists Prusa's printers from step A5's source files, the other catches a failed internal check (section 3).
- **Start from what it left** in `~/Development/prusa-core-build/a1/`: the rough recipes, the scripts, the logs and the programs. Nothing was committed.
- **Not tried yet:** a build for a real iPhone (step A3), and a slice (step A7).

### A2. Only the libraries we need
An option, `DEPS_CORE_ONLY` in `deps/CMakeLists.txt`, turns `PrusaSlicer_deps_SELECT_ALL` off and picks these 30. zlib comes from the system.

| For | Libraries |
|---|---|
| Geometry and numbers | Boost, TBB, Eigen, CGAL, GMP, MPFR, NLopt, Qhull, Cereal |
| Volumes (organic supports) and compression | OpenVDB, OpenEXR, Imath, Blosc, zstd, libdeflate |
| G-code and pictures | LibBGCode, heatshrink, PNG, JPEG, NanoSVG |
| Mixed filament colors | prusa_fdm_mixer |
| Text, data and logs | fmt, spdlog, expected, magic_enum, json, ryml |
| Internal checks | LibAssert, cpptrace, libdwarf |

**Left out (23):** CLI11, CURL, Catch2, GLEW, Lua, OpenSSL, Paho, Pahocpp, SDL, Sol2, Trumpeloeil, hidapi, libspnav, matdb, sentry, wxWidgets, yamlCpp, yoga, z3, Tracy, OCCT, pugixml and EXPAT. The last two only read 3MF files.

**GMP is 6.3.0, not PrusaSlicer's 6.2.1.** On arm64, 6.2.1 uses a processor register that [Apple reserves](https://developer.apple.com/documentation/xcode/writing-arm64-code-for-apple-platforms), and it can crash when CGAL falls back to exact numbers. OrcaSlicer [moved to 6.3.0 for this](https://github.com/OrcaSlicer/OrcaSlicer/pull/16686) on 2026-10-20. PrusaSlicer's `master` still names 6.2.1 on 2026-12-26. As far as reading the code shows, a plain filament slice never needs those numbers; resin printing and cutting or joining meshes do. Start with 6.3.0 anyway: the fix costs nothing, and GMP's results are exact in both versions, so the G-code shouldn't change.

The other versions stay PrusaSlicer's (section 12), because our G-code has to match its app's. List in the fork's issue which ones are behind their newest release, and any with a security notice.

**Keep Homebrew out of it.** Alex's Mac has libraries of its own in `/opt/homebrew`, and PrusaSlicer's recipes happily use them. Then the package only works on a Mac that has them too. OrcaCore solved all three of these:
- **Hide it from every library's search:** add `CMAKE_IGNORE_PREFIX_PATH` with `/opt/homebrew;/usr/local;/opt/local` to `DEP_CMAKE_OPTS`. Step A1's recipes show how (`a1/recipes/deps/CMakeLists.txt`, line 130).
- **Boost** takes `lzma.h` from Homebrew. Turn LZMA off and leave its `python` part out, as OrcaCore's `deps/Boost/Boost.cmake` does behind the same option.
- **PNG** also builds a Mac framework, unless `PNG_FRAMEWORK` is off (`deps/PNG/PNG.cmake`).

The oldest macOS is 14.0.

**Done when** the Mac builds those 30 and nothing else, nothing in the result names a Homebrew folder, and configuring `deps` without the option still lists the same packages as before (that downloads nothing).

### A3. The same libraries for iOS
`deps/deps-ios.cmake`, starting from OrcaCore's. That one was adapted from [angelo-hub/orcaslicer](https://github.com/angelo-hub/orcaslicer), which only its commit message says (`1cd8be2c35`), so name it in the new file's header. What to watch for:
- **Everything can build for the Mac without a word.** `add_cmake_project` passes the toolchain file and `DEP_CMAKE_OPTS`, but no `CMAKE_SYSTEM_NAME`. Check each library's platform number afterwards: 1 is the Mac, 2 the iPhone, 7 the iOS Simulator (Apple's `mach-o/loader.h`).
- **GMP and MPFR:** GMP's recipe adds `-mmacosx-version-min` and passes an empty `--host`. MPFR's runs `autoreconf` and passes no `--host` on Apple. OrcaCore's two recipes solve both. They also leave GMP's assembly out on iOS, and do without `makeinfo`, which Alex's Mac doesn't have. Copy their configure and build lines, GMP's address and checksum, and `deps/GMP/0001-GMP_GCC15.patch`. Nothing else in them fits, and MPFR stays PrusaSlicer's 4.2.1, where Orca's recipe downloads 4.2.2.
- **Orca's names:** `BINARY_DIR_REL` doesn't exist here. `DESTDIR` and `DEP_DOWNLOAD_DIR` are old names that `deps/CMakeLists.txt` (lines 37–45) turns into its own, `PrusaSlicer_deps_DEP_INSTALL_PREFIX` and `PrusaSlicer_deps_DEP_DOWNLOAD_DIR`; use those, in `deps-ios.cmake` too. Leave out that file's last line, which includes `deps-unix-common.cmake`: there's no such file here, and nothing in it is needed.
- **Boost:** leave out its `process` part on iOS. It needs `sys/proc_info.h`, which only the Mac's SDK has. Of the nine libraries in step A4, only libslic3r uses it, in the script-running part of `PostProcessor.cpp`, and step A6 cuts that out.
- **LibBGCode, OpenVDB and Cereal:** their recipes set `CMAKE_FIND_ROOT_PATH=/`, which lets them find the Mac's libraries. Step A1 took that line out of LibBGCode's.
- **OpenVDB:** line 10 of its recipe looks at the processor's name. CMake leaves that empty for iOS, and then the line is an error. OrcaCore sets the name from the architecture first (`deps/CMakeLists.txt`, 135–139).
- **Patches:** the ones PrusaSlicer's recipes carry are fine as they are. One we add must have no `diff --git` line. `git apply` skips a patch that has one, and reports no error, when the build folder sits inside another git checkout. The other way out, `GIT_CEILING_DIRECTORIES`, is in [h3ckman/OrcaCore#7](https://github.com/h3ckman/OrcaCore/issues/7).
- **Calls newer than iOS 17** are errors in this build. That's wanted: fix them, don't silence them. The recipes for Boost (line 30), TBB (18) and Blosc (17–18) set compiler flags of their own after ours, so nothing is checked there until ours are added to them.

**Done when** all 30 build for the iPhone and the simulator, and a small check script finds the right platform number in every library. Step A8's build script calls that check later.

### A4. Nine libraries, no interface
An option, `PRUSA_CORE_ONLY` in the main build, keeps `slic3r-base`, `slic3r-domain`, `slic3r-biz-algorithms`, `slic3r-biz-cgal-algorithms`, `slic3r-biz-parser`, `slic3r-gcode-reader`, `libpgcode`, `slic3r-jthread` and `libslic3r`. Everything else stays out, `slic3r-biz-observable`, `-crypto`, `-i18n`, `-arrange`, `-lua`, `-mcp` and `occt_wrapper` included.

What the option has to step around:

| File | Lines | What's there |
|---|---|---|
| `CMakeLists.txt` | 32, 83–85 | `SLIC3R_RELEASE_DEBUG_SYMBOLS`, which is on unless we say no. It adds debug information to every Mac build, and garbles compiler flags passed from outside. Turn it off |
| | 95–111 | The material database. The build stops without it, and rewrites `resources/matdb` in the source |
| | 134 | A look at the processor's name. CMake leaves it empty for iOS, and then this line is an error. OrcaCore's `CMakeLists.txt` has the fix (302–307) |
| | 296–304 | Link-time optimization. Libraries built with it only link with the very same compiler |
| | 307 | Translations. They need `hints`, which stays out |
| | 309–365 | Static OpenSSL |
| | 386 | Tests |
| `src/CMakeLists.txt` | 12–52 | The list of libraries, and the error "Non-GUI build is not supported yet." |
| `cmake/modules/GlobalDependencies.cmake` | 21, 75 | EXPAT and Tracy |
| `src/libslic3r/CMakeLists.txt` | 452, 492 | `libexpat`, which nothing in the core includes, and `OCCTWrapper` on Apple |
| `bundled_deps/CMakeLists.txt` | 9, 10, 53 | `hints`, `libnest2d` and `imgui` |

- **NLopt has to be linked by hand.** The resin code in libslic3r uses it, and gets it only through `libnest2d`. Link `NLopt::nlopt` to libslic3r behind our option, or step A7's test project won't link.
- **Apple's Foundation framework has to be linked by hand too.** `slic3r-base` calls it (`DirectoriesMacUtils.mm`, `PlatformInfo_osx.mm`), and no build file names it. Link it to `slic3r-base` behind our option, and name it in step A7's package. A program that reaches that code won't link without it.
- **Configure with `-DCMAKE_DISABLE_FIND_PACKAGE_Doxygen=ON`.** On a Mac that has Doxygen, configuring makes a `doc/doxy/` folder in the source. The two includes for it stay (`CMakeLists.txt`, 292–293), because other files call what's in them.
- **Without our option, the main build can't be tried here.** It stops at line 108 ("Material database not found in CMAKE_PREFIX_PATH"), because the packages it wants are among the 23 we leave out. Check that it still stops there, with the same message.

**Done when** the nine build on the Mac with only the 30 libraries, `git status` is clean after configuring, and a pass over this step's changes finds every edit behind the option. The engineer can make that pass, or a helper that only reads.

### A5. Reading profiles and STL files
A small library of ours, `prusa_core_profiles`, compiles 31 of PrusaSlicer's files where they are; nothing is copied. Thirty sit under `src/slic3r-shared/src/Slic3r/Biz/`:

| Folder | Files |
|---|---|
| `Config/` | `ConfigJson`, `ConfigLegacy`, `ConfigLoad`, `ConfigSerialize`, `FeatureStructurizer`, `GCodeMetadataJson`, `HwConfigJson`, `SelectedPresetJson` |
| `Config/Legacy/` | `Config`, `Point`, `PrintConfig`, `Thumbnails` |
| `Preset/` | `HwBundleEvaluator`, `HwConfigEvaluator`, `JsonUtils`, `PresetCollectionEvaluator`, `PresetEvaluator`, `PresetMatchRuleFactor`, `ValueMapBuilder` |
| `Preset/IO/` | `BundleLoader`, `BundlePaths`, `HwConfigLoader`, `PresetLoader`, `PresetMetadataLegacyLoader` |
| `Yaml/` | `Yaml`, `YamlAdapterRyml`, `YamlSlic3rTypes` |
| here, and `Format/` | `JsonValueJson`, `ProjectMetadataJson`, `Format/STL` |

- **The 31st is `App/DisplayStrings.cpp`,** in the folder beside `Biz/`. It turns 3.0's codes for errors, warnings and progress into English sentences. The shim needs those (step B4), and SlicerKit's rule `ENG-8` forbids copying them there. Every sentence goes through one function, `Slic3r::Biz::_u8`, which PrusaSlicer uses to translate. We supply our own, which returns the English as it is. So `slic3r-biz-i18n` isn't built, but its `include` folder stays on the path: the file includes its header (`Slic3r/Biz/I18N.hpp`, line 3). It also needs libslic3r's `SlicingStatus.hpp`.
- The thirty include only `slic3r-base`, `-domain`, `-biz-algorithms`, `-biz-parser`, LibBGCode (its core and binarize parts, in `Config/Legacy/Config.cpp`) and one header of `slic3r-platform`, `KeyCode.hpp`. Its `KeyCode.cpp` isn't needed.
- **Four things come from `slic3r-shared`'s own `CMakeLists.txt`,** and our library needs them too: the switch `SLIC3R_YAML_RYML` (without it `Yaml.hpp` stops the build), and `find_package` for json, ryml and magic_enum. A fifth is in `src/libslic3r/CMakeLists.txt:35`: `find_package` for LibBGCode.
- `SelectedPresetJson.cpp` includes a yaml-cpp header it doesn't use (line 7). Give it an empty `yaml-cpp/exceptions.h` of ours, as step A1 did (`a1/programs/shim/`), so that PrusaSlicer's file stays as it is.
- PrusaSlicer wants to split `slic3r-shared` too, says a comment in `src/CMakeLists.txt`. Keep ours easy to drop when it does.

**Done when** a small Mac program lists Prusa's printers, puts together a CORE One with a 0.4 mm nozzle, a print setting and a filament, and prints the settings that come out. It also prints one of 3.0's errors as a sentence. Without that, a missing `_u8` would first show in step B4, when the engine is linked.

### A5b. The Ender-3 Pro's profile
Converted from PrusaSlicer's older settings, by PrusaSlicer's own code. What's below comes from reading; nothing was run yet.
- **The source** is the repo Alex picked, and its newest file for Creality: [`live/Creality/0.3.0.ini`](https://github.com/prusa3d/PrusaSlicer-settings/blob/fbd674184d8569ccbdaf3a05d836223909a1b9b8/live/Creality/0.3.0.ini), under AGPL-3.0 (the repo's `License` file). It was written for PrusaSlicer 2.7. Its age costs nothing: the file that came with 2.9.6 has the same values for this printer, all 194 of them, with a 0.4 mm nozzle, PLA, and 0.16 or 0.20 mm layers (compared on 2026-12-26). Two only moved, from the print settings to the printer: the room the head needs (`extruder_clearance_radius` and `extruder_clearance_height`). 3.0 keeps them with the printer too.
- **How much of it:** the printer with a 0.4 mm nozzle, the seven ordinary print settings that fit it (0.08 to 0.28 mm), and the 18 filaments that its own entry lists. It starts with 0.16 mm OPTIMAL and Generic PLA, as the source says.
- **The converter:** 3.0 converts 2.x settings when it opens an old project. `load_config_from_legacy_file` (`Config/ConfigLegacy.cpp`, one of step A5's files) does the same for a settings file; so far only PrusaSlicer's own tests call it. It wants one flat file, so a short script of ours first puts a printer, a print setting and a filament together by following their `inherits` lines.
- **What carries over:** with 0.20 mm layers and PLA, 178 of the 194 settings, and every name that the start and end G-code use. Five we write by hand: the nozzle size, which printers a profile fits, and which profiles are picked first. The other eleven are names, options 3.0 dropped, and the tower for several filaments.
- **The trap:** the converter drops what it can't place, and says nothing. It also changes some values on purpose: widths given in percent, speeds of 0, the print's own flow limit. The script compares names and values, what went in with what came out, and fails on anything it wasn't told to expect.
- **The firmware stays Marlin,** as the source has it, and as Orca's profile for this printer does. Alex's Ender runs Klipper, and Orca's engine gives it Marlin files today. The labels that let a printer skip one object stay comments (`octoprint`); on Alex's Pi, Moonraker turns those into Klipper's own (`enable_object_processing` in `infra/pi/klipper/moonraker.conf`). No Ender that still runs Marlin gets tested, because Alex has none: say so in the release notes.
- **A small vendor of our own,** beside Prusa's under `resources/presets/`, with an id that can't clash with Prusa's. It has to sit exactly two folders down, `<repo>/<vendor>/vendor.yaml`: 3.0 looks nowhere else, and says nothing about a folder it passes over (`Preset/IO/BundleLoader.cpp:94`). 3.0 also has code that saves a profile as YAML (`Preset/IO/PresetSaver.cpp`); use it before writing our own. The vendor lives in PrusaCore, because SlicerKit's rule `ENG-8` keeps AGPL files out of SlicerKit.
- **An index file goes beside its folder,** `<vendor>.idx`, like Prusa's `resources/presets/prusa-research-fff/PrusaResearch.idx`. PrusaSlicer's own app copies that file without checking that it's there (`Preset/IO/BundleLoader.cpp:62`), so it would fail on a vendor without one. Step B6 may want that app to load ours.
- **It needs no license file of its own.** The settings repo's `License` is the same AGPL-3.0 text as PrusaCore's `LICENSE`. The vendor's files name the repo and the commit they come from.
- **It has no `tool_print` profile,** the kind that belongs to one tool, because the source has nothing like it. Step B5 says what fills the gap.
- **When it goes:** when Prusa brings Creality back.

**Done when** the script writes the same folder on every run and fails on a setting it wasn't told to expect; 3.0's own loader reads the folder without an error in its log; and step A5's program finds the Ender-3 Pro with all seven print settings and all 18 filaments, and prints their values. Count them: the loader skips what it can't read, and only logs it. 3.0's schema files are no help here, because `specs/presets/preset-schema.json` refuses Prusa's own profiles too.

### A6. The core for the iPhone and the simulator
iOS 17.0 and up, arm64. On iOS, compile out only the part of `src/libslic3r/src/libslic3r/GCode/PostProcessor.cpp` that runs scripts: the `boost/process.hpp` include and the name made for it (lines 162 and 164), `run_script` (166–197) and `run_post_process_scripts` (983). The rest of that file finishes the G-code and stays.

**Done when** both slices build and every library in them has the right platform number.

### A7. A package other projects can use
`find_package(PrusaCore CONFIG REQUIRED)`, then link `PrusaCore::libslic3r`. The package carries the libraries, `prusa_core_profiles` included, their headers and licenses, and the profiles: Prusa's, and ours from step A5b. The headers of `prusa_core_profiles` sit in two places, `include` and `src` of `slic3r-shared`. Prusa's are `resources/presets/prusa-research-fff` without `PrusaResearch/assets`, 5 MB of pictures and bed models: step A1's program lists the same printers, print settings and filaments without it.

**Two libraries point at Xcode on the Mac that built them.** NanoSVG's and heatshrink's CMake files name Apple's math library by its full path, `/Applications/Xcode.app/…`, and GitHub's Macs keep Xcode somewhere else. OrcaCore's `deps/relocate-package.cmake` turns such a path into the library's plain name: run it on both.

**Other files name the build folder.** In step A1's simulator install, the fuller of the two, those are 20 `.pc` files (17 in `lib/pkgconfig`, three in `share/pkgconfig`), GMP's and MPFR's three `.la` files, and `bin/libpng16-config`. They're for other build tools, so leave them out, unless something in the package turns out to need one.

**Two more places name folders of someone's Mac:**
- `gmp.h` notes how GMP was built, with the path of Apple's SDK in it (`__GMP_CFLAGS`, line 2335). Take the path out.
- libigl's `matlab` and `copyleft/comiso` folders each hold a file with such a path (`matlabinterface.h`, `nrosy.cpp`). The next point leaves both out.

**Of libigl, pack only `igl/Hit.h`.** It's the one file of libigl that the core's headers include (`AABBTreeIndirect.hpp:20`). OrcaCore's packaging copies the whole folder. Here that would ship `igl/ply.h` too, whose own terms say "do not sell the software" (lines 21–38). Only a debug check calls its code (`igl/copyleft/cgal/propagate_winding_numbers.cpp`, 157–221), so a Release library shouldn't hold any of it.

This step can start with the CORE One. Only its last check waits for step A5b.

**Done when** a separate small project slices a 20 mm cube for the CORE One and one for the Ender-3 Pro, does it again after the package folder is moved, and links for the simulator; no text file in the package names `/Applications/` or `/Users/`; and no library in it has a symbol of `igl::ply`.

### A8. The build script and its archives
`build_core.sh`, with the same flags as Orca's. The archives are `PrusaCore-3.0.0-beta1-<platform>-<slice>.tar.xz`, each with a `.sha256`.
- **Set `LC_ALL=en_US.UTF-8` in the script.** In a shell without a UTF-8 locale, CMake can't unpack Boost's archive ("Pathname cannot be converted from UTF-8").
- **Every license,** from the exact version's own file. New here: the build fails when one is missing. Orca's script skips it in silence.
- **Read these yourself:** GitHub can't name the license of CGAL, libjpeg-turbo, libpng, Qhull, NLopt, libdwarf-code, spdlog, zstd or c-blosc. And what it names is today's license: OpenVDB is Apache-2.0 there now, but [MPL-2.0 in the 11.0.0 we use](https://github.com/AcademySoftwareFoundation/openvdb/blob/v11.0.0/LICENSE).
- **CGAL's `LICENSE.md` only points to the texts.** Copy `Installation/LICENSE` and the four beside it (`.GPL`, `.LGPL`, `.BSL` and `.RFL`).
- **Pack PrusaSlicer's `AUTHORS.md` beside its `LICENSE`.** On 2026-08-31 the copyright lines went out of its source files, its own and other people's (`daa5132c8c`), and `AUTHORS.md` names the people instead. OrcaCore's packaging copies only the license (`cmake/modules/OrcaCorePackage.cmake`, line 129).
- **Some of PrusaSlicer's own files hold other people's code,** and each of these needs a notice in the package:

  | Whose | License | Where |
  |---|---|---|
  | CuraEngine: Scott Lenser and Ultimaker, and Thomas Rahm for the tree supports | AGPL-3.0 or later | `Arachne/`, `Fill/Lightning/`, `Feature/Interlocking/`, `Support/Tree*`, `MutablePolygon.cpp` (77 and 269), and four headers of the algorithm libraries: `Geometry/Geometry.hpp`, `PolygonsPointIndex.hpp`, `PolygonsSegmentIndex.hpp` and `VoronoiUtils.hpp` |
  | Arc Welder: Brad Hochgesang | AGPL-3.0 or later | `Geometry/ArcWelder.cpp` |
  | [Bambu Studio](https://github.com/bambulab/BambuStudio/blob/master/LICENSE): Bambu Lab ("BambuStudio 2023 manch1n") | AGPL-3.0 | `GCode/ConflictChecker.cpp` and `.hpp` (`7a82429cf6` names the four commits they came from) |
  | [Marlin](https://github.com/MarlinFirmware/Marlin/blob/2.1.x/Marlin/src/gcode/motion/G2_G3.cpp), based on Sprinter and Grbl: MarlinFirmware, Camiel Gubbels and Erik van der Zalm | GPL-3.0 or later | in `libpgcode`: `ProcessorImpl.cpp` (speed at corners, 733–784; arcs, from 1127) and `TimeMachine.cpp` (40–92) |
  | Grbl, through [Prusa's firmware](https://github.com/prusa3d/Prusa-Firmware/blob/MK3/Firmware/motion_control.cpp): Simen Svale Skogsrud, Sungeun K. Jeon and Brad Hochgesang | GPL-3.0 or later | `ProcessorImpl.cpp` (arcs for other firmwares, from 1200) |
  | Math-PlanePath: Kevin Ryde | GPL-3.0 or later | `Fill/FillPlanePath.cpp` (182) |
  | MathGeoLib: Jukka Jylänki | Apache-2.0 | `Fill/FillAdaptive.cpp` (46) |
  | [Fast-Quadric-Mesh-Simplification](https://github.com/sp4cerat/Fast-Quadric-Mesh-Simplification/blob/master/src.cmd/Simplify.h): Sven Forstmann | MIT | `QuadricEdgeCollapse.cpp` (28–64 and 375–386). Its notice went with a file that PrusaSlicer deleted (`f9bdde5603`) |
  | [SmallVCM](https://github.com/SmallVCM/SmallVCM/blob/master/src/frame.hxx): Tomas Davidovic | MIT | `GCode/ModelVisibility.cpp` (34–99), which names no source |
  | [Color conversion](https://gist.github.com/fairlight1337/4935ae72bcbcc1ba5c72): Jan Winkler | BSD-3-Clause | `Color.cpp` of `slic3r-biz-algorithms` (15–112), which names no source |
  | clonable_ptr: Sebastien Rombauts | MIT | `Config/Legacy/clonable_ptr.hpp` |
  | Boost.Polygon: Andrii Sydorchuk | BSL-1.0 | `VoronoiVisualUtils.hpp`, which `ParabolaUtils.cpp` uses |
  | prio_queue: Björn Fahller | BSL-1.0 | `MutablePriorityQueue.hpp` (204) |

- **Smaller pieces name their source beside them:**
  - **Three need a notice too:** [Catch2's timer](https://github.com/catchorg/Catch2/blob/v2.x/include/internal/catch_timer.cpp) (`Timer.hpp:34`; Two Blue Cubes Ltd, BSL-1.0), [Boost's parser error](https://github.com/boostorg/property_tree/blob/develop/include/boost/property_tree/detail/file_parser_error.hpp) (`FileParserError.hpp:12`; Marcin Kalicinski, BSL-1.0), and Tomas Möller's triangle test (`AABBTreeIndirect.hpp:310`; MIT in [the journal's code archive](https://github.com/erich666/jgt-code)).
  - **One asks for credit:** two searches from cppreference.com (`libslic3r.h:183` and 195), under CC BY-SA 3.0.
  - **The rest need nothing:** a formula from OpenCV (`LayerHeight.cpp:266`), a circle fit from a book (`Geometry/Circle.cpp:34`), line clipping that [its author lets anyone use](http://www.skytopia.com/project/articles/compsci/clipping.html) (`Geometry/Geometry.hpp:88` and 160), and pieces from web pages. Those turned out to need care: PrusaCore's `licenses/prusaslicer-web-pages.txt` credits seven, one of them under CC BY-SA 4.0, and three have no license at all. We write our own code in their place ([h3ckman/PrusaCore#4](https://github.com/h3ckman/PrusaCore/issues/4)).
  - **Covered already:** the search tree from libigl (`AABBTreeIndirect.hpp:4`), by libigl's own license. LLVM's and Boost.Filesystem's code in `utils.cpp` is for Windows and Linux: we don't compile it, but the source we publish has it.
- **How these lists were made:** by searching the nine libraries and step A5's files for "copyright", "credits", links, and "adapted", "ported", "copied", "taken", "borrowed" or "derived from", "based on" and "inspiration". Search again when the version moves. No search finds code that doesn't name its source: a reviewer knew SmallVCM and the color conversion by sight, so there may be more.
- **Bundled libraries whose folder has no license file:** admesh, ankerl, clipper, fast_float, glu-libtess, int128, libigl, localesutils, qoi, semver and the `stb_*` ones. localesutils is Prusa's own code (`5a1441f9b7`), so PrusaSlicer's `LICENSE` covers it.
- **SlicerKit has most of the texts,** in `engines/orca/licenses/` and `engines/orca/Sources/SlicerKitOrca/Licenses/`. Check that the versions match. Alex's checkout is behind, so read them with `git -C ~/Development/SlicerKit show origin/main:<path>`. Not there yet: Marlin, Grbl, the mesh simplifier, SmallVCM, the color conversion, and the three smaller pieces that need a notice ([h3ckman/SlicerKit#143](https://github.com/h3ckman/SlicerKit/issues/143)). Take those from the files linked above.

**Done when** the script builds all three archives on the Mac, and removing one license file makes it fail.

### A9. GitHub's build, the README, the issue form
`core.yml` starts from OrcaCore's. What changes:
- the tag check looks for `version_3.0.0-beta1` in `prusa3d/PrusaSlicer`; Orca's expects tags that start with `v`, in its own upstream;
- the license check drops OCCT and OpenCV, and adds OpenVDB and the other new ones;
- the Mac needs only the tools Orca's job installs. `doc/Build.md` also lists `gettext` and `texinfo`, for the translations and the manuals, and the core has neither (steps A3 and A4);
- it starts on our release tags and by hand. OrcaCore's also runs every week, only so that GitHub doesn't delete its saved libraries. Ours doesn't, so a late release takes longer (decision 5);
- the release is marked as a pre-release for as long as PrusaSlicer's is one.

Its first run is in step A10: GitHub [starts a workflow by hand](https://docs.github.com/en/actions/reference/workflows-and-actions/events-that-trigger-workflows#workflow_dispatch) only when its file is on the default branch.

The README says what this is, that it follows PrusaSlicer's `master` at tagged versions, and that it isn't affiliated with Prusa Research.

The issue form is OrcaCore's `core_build.yml`. It takes the place of Prusa's bug form, and `config.yml` no longer sends people to Prusa's forums. A problem with PrusaSlicer itself still belongs with Prusa, and the form says so.

**Done when** each command in `core.yml` has run on Alex's Mac, with made-up values for what GitHub fills in, and the README's own instructions build the core in a fresh worktree, which needs no second download of the source. Two commands can't run there: the one that installs `ninja`, `autoconf`, `automake` and `libtool`, which the Mac has already, and the one that makes the release, which is step A10.

### A10. Review and release
1. The review happens at the head, on a draft pull request into PrusaCore's `master`. The pull request is only there to read; it's never merged. The engineer opens it, with the fork named in full:
   ```bash
   gh pr create --repo h3ckman/PrusaCore --base master --head feat/core-build --draft --title "PrusaSlicer's core for iOS and the Mac" --body-file <file>
   ```
2. The engineer pushes the reviewed commit as `core/version_3.0.0-beta1`. Alex turns workflows on, if they aren't yet (section 2), and makes that branch the default:
   ```bash
   gh repo edit h3ckman/PrusaCore --default-branch core/version_3.0.0-beta1
   ```
3. One run by hand on that branch saves the built libraries, since a release run can only use ones saved on the default branch.
4. Step A7's test runs on that run's archives, which GitHub keeps for a week. They come from another Mac, so this is the first proof that the package works away from Alex's.
5. Then comes the tag, `core-v3.0.0-beta1-r1`. A release tag can't be moved or deleted, so a release that needs a fix becomes `-r2`.



**Done:** [`core-v3.0.0-beta1-r1`](https://github.com/h3ckman/PrusaCore/releases/tag/core-v3.0.0-beta1-r1) on 2026-12-27, and [`-r2`](https://github.com/h3ckman/PrusaCore/releases/tag/core-v3.0.0-beta1-r2) on 2026-12-29, which leaves out the desktop app's preview to save memory.

## 6. Part B: SlicerKit's engine
**Result:** `SlicerKitPrusa` beside `SlicerKitOrca`, passing the same tests.

SlicerKit has its own list for this, *Adding an engine* in its `docs/engines.md`, and rules in `docs/conventions/engines.md`. Our Orca engine folder is the template: copy what fits. Nothing is pasted from PrusaSlicer's or OrcaSlicer's own sources (`ENG-8`).

**What the first version says it can do:** `cancel`, `progress`, `estimate`, `mesh_input`, `input:stl`, `object_labels`, `thumbnails`, `tree_supports`, `organic_supports` and `arachne_walls`. Not `input:obj` or `input:3mf`: the app hands an engine meshes, and only SlicerKit's shared tests need STL. The shared tests skip what an engine doesn't claim.

### B0. SlicerKit's papers
They still describe 2.9.7 and its INI profiles. They change together with the missing calls ([h3ckman/SlicerKit#134](https://github.com/h3ckman/SlicerKit/issues/134), section 4):
- `README.md` line 53, and `docs/roadmap.md` lines 82–83;
- the decision SK-24 (lines 5 and 7) and its row in `docs/decisions/README.md` (line 36), and SK-07 (line 7);
- `docs/design/overview.md` line 57, `docs/design/upstream.md` line 7, `docs/on-device.md` line 51, `docs/engines/profiles.md` lines 6 and 43, and `docs/engines.md` lines 25 and 110;
- `docs/engines/prusa-build-notes.md`: mark the 2.9.6 recipe as history and point at this plan;
- `docs/roadmap.md`, M4: the Android trial settles how much its Kotlin API has to cover (section 4);
- the last mentions of INI: the comment in `abi/sk_engine.h` (line 98), and an example in `abi/schemas/info.schema.json` (line 24) with its copy in `Sources/SlicerKitConformance/EmbeddedSchemas.swift` (line 145), which `scripts/embed-abi-schemas.py` writes. A change in `abi/` makes GitHub build Orca's engine again, and the missing calls do that anyway.

**Done when** no SlicerKit page, history aside, says that this engine uses 2.9 or INI files, and the docs check passes.

### B1. The lock file
`engines/prusa/engine.lock.json` names 3.0.0-beta1 and gets a `fork` block like Orca's in place of today's `deps` block. Archive addresses and checksums come after step A10. Until then the engine builds from the fork's folder.

**Done when** the lock has the same fields as Orca's, nothing in it says 2.9, and SlicerKit's repo check passes.

### B2. An empty engine that loads
The build script, the framework `PrusaEngineCore`, which exports only `sk_prusa_engine`, and the Swift product. This comes before the tests, because `Package.swift` leaves an engine's product and tests out until its framework or its download address exists.

SlicerKit also learns to say that a slicer is a beta (section 4). It reads that from the version, so an engine has nothing new to report.

**Done when** the framework builds for the iPhone, the simulator and the Mac, exports that one symbol, and a test loads it, reads its name and version, and finds that it's a beta where Orca isn't.

### B3. The tests, before the code
Committed failing, with their output in the pull request:
- SlicerKit's conformance kit, run on this engine;
- a plate with two objects, and one with an object and its copy, both with `complete_objects` on: sliced, with a warning that names the objects. A plate with one object gets none;
- an internal check that fails, in each of the four places that section 3 names: the job fails with a message, and the process stays alive;
- supports on a part with an overhang, once *normal* and once *tree*. SlicerKit's shared tests never slice with supports on;
- a layer height that the nozzle can't print: the job fails, with a sentence that says so;
- a job for one slicer waits while the other one works;
- the first slice after a launch, with a cap of two threads, ends (step B4). It needs a process of its own, because an earlier slice hides the problem;
- a printer moved from Orca's engine to this one and back is still the same printer: the Ender-3 Pro, and the CORE One, which Orca has too;
- for every printer and nozzle in the list, the settings come out of a job as they went in;
- a CORE One job: Marlin 2 G-code, with the printer's own limits written into the file;
- the same job in PLA and in ASA: both pass `GCodeGuard`, the check the app runs on every file ([h3ckman/SlicerKit#133](https://github.com/h3ckman/SlicerKit/issues/133), section 3);
- an Ender-3 Pro job in PLA: Marlin G-code, and it passes `GCodeGuard` too. Today's check should already take its start code: the purge line is thin, and it sits 1 mm outside the bed that the profile draws, where 5 mm is allowed;
- the shared nozzle and bed temperatures reach the first layer as well as the others;
- a brim width makes a brim, and a width of 0 makes none;
- a printer saved as a CORE One with 0.4 mm gets the high-flow nozzle, 0.20mm BALANCED and Prusament PLA, and prints on a bed at 60 °C. An Ender-3 Pro gets 0.16 mm OPTIMAL and Generic PLA. Both are asked for through SlicerKit's calls (section 4 and step B5);
- asked for every printer that fits a CORE One with 0.4 mm, SlicerKit gives both of its nozzles (step B5);
- a profile with `post_process` scripts: they're dropped, never run;
- the finished G-code holds both of PrusaSlicer's settings blocks (step B4);
- `GoldenComparison.swift` reads PrusaSlicer's settings block. Today it knows only Orca's `CONFIG_BLOCK_START` (line 67), so it would compare no settings at all, and pass.

**Done when** each test has been seen failing, and for the reason it was written.

### B4. The shim
The order of calls is load, `init_print`, `update`, `slice`. Read it in `src/slic3r-shared/src/Slic3r/Biz/Slicing/BackgroundProcess.cpp`, and don't start the desktop app's runtime the way its `CLISliceTests.cpp` does.
- **Every call catches every C++ error** and turns it into one of the interface's codes, as Orca's shim does (`engines/orca/shim/engine.cpp:128`). A missing profile folder throws `boost::filesystem::filesystem_error`, for one, and an error that nobody catches ends the app.
- **`update` hands its errors back; it doesn't throw them.** It returns `InvalidData` with a list of errors, or `Empty` when nothing on the plate can be printed, and `slice` never looks (`Print.cpp:529` and `572`). The shim stops on either one, and passes on the warnings that come with `Changed` (the field is spelled `warrnings`). `DisplayStrings.cpp` puts each one in English (step A5). Where Orca has a code for the same thing, use Orca's: SlicerKit itself knows `empty_first_layer`, and tells people what to do about it (`SlicingSession.swift:459`).
- **Settings need their types back.** SlicerKit's job is one flat list of names and values, all of them text. 3.0 wants them in groups, each value with its type, next to a description of the printer's hardware, which is where the nozzle size comes from (`Flow.cpp:176`). So `resolve_profiles` also writes down which printer, nozzle, sheet and profiles it used, under names of our own. `job_create` builds the hardware from those, and sets every setting by its type. A name or a word it doesn't know is an error. Don't use 3.0's converter for old settings files, `ConfigLegacy.cpp`: it replaces what it doesn't know without a word (line 249).
- **The maker is `PrusaResearch` in that hardware,** though the list says `Prusa` (step B5). 3.0 looks at the name to choose between two commands (`GCodeWriter.cpp:689`).
- **The same job gives the same file.** One of SlicerKit's shared tests slices a cube twice and compares (`jobs.deterministic`). 3.0 writes the time and a random id into its JSON block (`BackgroundProcess.cpp:51`, `HwConfigEvaluator.cpp:57`). The shim leaves the time out and uses a fixed id.
- **Progress only goes forward, and ends at 100.** 3.0 goes from 89 percent back to 88, and stops at 90 (`PrintObject.cpp:614`, `Print.cpp:1538` and `1611`). Orca's shim already evens that out (`engines/orca/shim/job.cpp:466`).
- **One job at a time, whichever slicer.** The cap on threads is shared by the whole process (`src/libslic3r/src/libslic3r/utils.cpp:91`), and a phone hasn't the memory for two slices (SlicerKit's `docs/on-device.md:46`). Orca's lock only knows Orca's jobs, so SlicerKit gets one lock for all its engines.
- **Name the threads before any cap.** Once per launch, PrusaSlicer starts one task for each of the device's cores and waits until all of them run at once (`Print.cpp:1487`, `Thread.cpp:226–280`). Under a cap below that number, the last ones never start. The slice never ends, cancel can't stop it, and later slices wait behind it. So when the engine loads, the shim calls `name_tbb_thread_pool_threads_set_locale()` once, without a cap. After that it caps each job, as Orca's shim does (`engines/orca/shim/job.cpp:525`). It leaves PrusaSlicer's own `thread_count` alone, because that cap stays until the app restarts (`utils.cpp:86–97`). Orca's engine has the same problem today: [h3ckman/SlicerKit#142](https://github.com/h3ckman/SlicerKit/issues/142).
- **A cap of one thread needs its own way.** The threading library, TBB 2021.12.0, can lose a cap of one that follows a higher one, and then idle threads keep spinning: in a small test, a run of 3.9 s took 25.7 s of processor time. SlicerKit tells apps to lower the cap when a phone runs hot, which is the worst moment for that. By reading, running the job inside `tbb::task_arena(1)` avoids it. Try it, and measure the processor time in a test.
- **How much memory a plate needs.** The app refuses a plate when the slicer's estimate is more than what's free (`EngineSlicer.swift:104`). 3.0 keeps the whole G-code in memory, and a record of every move beside it (`LineView.hpp:126`, `Types.hpp:150`), so Orca's formula doesn't fit. Start with a careful guess, measure in step B7, and correct it in step B8.
- **Read the profiles once.** SlicerKit makes a new engine for every slice, every list and every look at the settings (`Sources/SlicerKit/NativeEngine.swift`, lines 61 and 75). The shim keeps what it has read for as long as the app runs. For one printer it works out only that one, about 0.07 s on Alex's Mac.
- **Both settings blocks:** the shim hands `update` the function that writes them (`MetadataSerializeFn`). The G-code needs `; prusaslicer_json_config = begin … end` and `; prusaslicer_config = begin … end`. Without the second one, GCodeKit reports the file as cut off.
- **Supports is a three-way choice now.** `support_material` takes `none`, `enforcers_only` or `everywhere`, and starts at `enforcers_only`. SlicerKit's *off* becomes `none`; *normal* becomes `everywhere` with the style `grid`; *tree* becomes `everywhere` with `organic`. The other shared settings keep their 2.9 names. A choice in the schema carries one of SlicerKit's words, so `everywhere` is in it twice, once as *normal* and once as *tree*, and the style beside it says which (SlicerKit's `docs/engines.md`, *Common settings*). A settings screen has to show it once. Sort that out here, with a test.
- **Temperatures come in pairs.** SlicerKit's nozzle temperature sets `temperature` and `first_layer_temperature`; the bed's sets `bed_temperature` and `first_layer_bed_temperature`. Orca's shim does the same (`engines/orca/shim/settings.cpp`).
- **A brim width does nothing alone,** because `brim_type` starts at `no_brim`. The schema gives `no_brim` SlicerKit's word `off`, `outer_only` the word `outer`, and an inner brim none. SlicerKit does the rest, the same way for every slicer ([h3ckman/SlicerKit#136](https://github.com/h3ckman/SlicerKit/pull/136)).
- **An object outside the bed** has to be an error that names it; SlicerKit's shared tests check that. 3.0 only warns, and slices the copies that fit. The shim looks before it slices, as Orca's does (`first_outside` in `engines/orca/shim/job.cpp`).
- **Settings the shim decides:** `post_process` is always empty, and `printer_model` comes from the profile.
- **Object labels:** SlicerKit says only yes or no. Yes keeps the kind that the printer's profile has (`firmware` for Prusa's, `octoprint` for the Ender-3 Pro), and no turns them off.
- **Pictures:** the CORE One asks for three in the QOI format (16×16, 313×173 and 480×240) and a PNG (380×285). Orca's shim draws the ones the job asks for, without a graphics chip. Share that code between the two engines if it comes apart cleanly.
- **Plain text only:** the library always returns plain G-code. PrusaSlicer's app turns it into the binary kind itself, and we don't (section 8).

**Done when** every test from step B3 passes, apart from the ones that need step B5's profiles.

### B5. Profiles
SlicerKit lists printers with a nozzle size, and profiles that name the printers they fit. 3.0 has 17 printers and 10 nozzles, and a condition on each profile instead of a list. Step A5b adds one printer, in the same form.
- **One entry per printer and nozzle,** such as the CORE One with 0.4 and with 0.4 HF (high flow), which are different nozzles. No filament changer (MMU) at first: the entries in `vendor.yaml` that have one stay out. The CORE One INDX isn't in the list, and the XL has one tool, until the G-code check takes their files (section 3).
- **The sheet is the one that the printer's own entry names** (under `printer_config` in `vendor.yaml`), for every nozzle. All 32 entries name one, and PrusaSlicer uses it too (`HwConfigEvaluator.cpp:122`). Never the first sheet that fits: that's the cold one, and with it Prusament PLA would get a bed at 30 °C instead of 60.
- **The nozzle a printer is sold with comes first.** A plain and a high-flow 0.4 mm nozzle both fit a printer saved with "0.4". SlicerKit doesn't pick one for the person: `matchingPrinter` gives no answer when several fit, and the app asks. The list starts with the nozzle in the printer's own entry: high flow for the CORE One, One L, Oak and INDX, the MK4S, the MK3.9S and the XL+; plain for the rest, the MK4 included. Prusa's own help page says the [CORE One comes with a high-flow one](https://help.prusa3d.com/article/core-one-glossary_980046). The wrong one matters: with Prusament PLA the high-flow settings print at 230 °C and up to 24 mm³/s, the plain ones at 225 °C and 15, and the file makes the printer check which nozzle it has (`M862.1`). SlicerKit's two calls for finding a printer give one each (`Carry.swift`), so this step adds one that gives every printer that fits, and the app can ask (Part C).
- **Names people type.** The app saves a printer's model as its owner typed it, without a make, and `matchingPrinter(vendor:model:nozzleDiameter:)` finds it by name. So the shim reports Prusa's make as `Prusa`, and the model by its everyday name: `CORE One`, `MK4S` or `XL+`, not `COREONE` or `XLP`. The Ender-3 Pro's make is `Creality`, Orca's word for it, because SlicerKit only moves a printer to one of the same make (`Carry.swift`). A test finds the right printer for `CORE One`, `Prusa CORE One`, `CORE One+`, `MINI+`, `XL` and `XL+`; the last two are different printers.
- **Five printers go by two names,** with one profile for both (`vendor.yaml`): CORE One and One+, CORE One L and L+, MINI and MINI+, MK3S and MK3S+, MK3.5 and MK3.5S. SlicerKit counts the "+" once [h3ckman/SlicerKit#136](https://github.com/h3ckman/SlicerKit/pull/136) is in, because an XL+ isn't an XL. So the catalog gets one more optional field, a model's other names, and `matchingPrinter` looks at those too. It comes with the bed's size and the pictures, in [h3ckman/SlicerKit#140](https://github.com/h3ckman/SlicerKit/issues/140) (section 4). 3.0's profiles have the bed as `bed_shape` and `max_print_height`.
- **Flexible filament:** Prusa calls its generic one `Generic FLEX`, while the brands' own say TPU. Asked for TPU, a CORE One has to get the generic one, with a test.
- **Which profiles fit** comes from `PresetEvaluator::evaluate`, never from reading the names.
- **What a printer starts with** (section 4) is its `default_print`, and that print setting's `default_material`. A default leaves out the printer's part: `0.20mm BALANCED` stands for `0.20mm BALANCED @COREONE 0.4`. PrusaSlicer compares short names, and takes the first that fits when none matches (`get_named_or_first_from_range` in `PresetInteractor.cpp`).
- **A fourth kind of profile.** SlicerKit knows printers, print settings and filaments. 3.0 also has `tool_print`, the part of a print setting that belongs to one tool. The shim picks it as the desktop app does: the print setting's `default_tool_print`, else the first that fits. When none fits, as for the Ender-3 Pro, the app fills one in from the print setting (`PresetEvaluator::tool_print_placeholder`, used at `PresetInteractor.cpp:2445`), and so does the shim. Only the printers with several tools (XL, XL+ and CORE One INDX) name one, so nobody has to choose yet.
- **Work the list out on several threads,** all sharing one evaluator, as PrusaSlicer's own app does (`src/slic3r-shared/src/Slic3r/Biz/Preset/PresetInteractor.cpp:244`). For the 16 printers with one tool and every nozzle that fits them (119 pairs), one thread took 3.3 to 3.7 s on Alex's Mac and 4.3 s in the simulator; six threads on the Mac took under a second. Reading the files is quick. Nearly all of the time goes into which print settings and filaments fit each printer.
- **SlicerKit asks for one thread when it makes a list** (`NativeEngine.swift`, lines 61 and 75). It passes the number of processors instead, and the shim never uses more threads than it's given.
- **Never list a printer's profiles without what they fit,** to save that time: SlicerKit takes a profile without `compatible_printers` as one that fits every printer (`abi/schemas/catalog.schema.json`).
- **Measure it on a phone** in step B8. If that takes more than a second, work the list out at build time and ship the result.

**Done when** the CORE One shows up with each of its nozzles and the Ender-3 Pro with its one, all of step B3's tests pass, and the times in the simulator are on the issue: for the list, for one printer's settings, and for a small slice from start to end.

### B6. Recorded results, and the desktop app
- **Recorded results** the way `OrcaBaselineTests` keeps them, so a change in the output shows up in a test.
- **A comparison with PrusaSlicer 3.0.0-beta1 on the Mac,** the same version as the core. Slice each case once from its command line (`--slice --export-gcode --output <case>.gcode`, with `--printer-profile`, `--print-profile`, `--tool-print-profile` and `--material-profile`), and keep the G-code with the tests. The name has to end in `.gcode`: the CORE One's profile asks for the binary kind, and the ending decides. Orca's version of this runs on GitHub, on Linux; PrusaSlicer has no Linux download outside Flathub.
- **What the comparison reaches.** The command line finds a printer by its full name, nozzle included, such as `Prusa CORE One & One+ 0.4 HF`, and only among the entries in `vendor.yaml` (`ProfilePresetSelection.cpp:60`). So it covers the CORE One as it's sold, and no other nozzle. By the code, `--datadir` also loads vendors from `<folder>/presets/local/<repo>/<vendor>/`, which could bring in our Ender-3 Pro; try that. If it doesn't work, the Ender's settings rest on step A5b's comparison and Alex's print.

**Done when** the G-code matches apart from what `engines/orca/Tests/Golden/README.md` already allows for Orca, or each new difference is explained there.

### B7. Two engines in one app
SlicerKit's sample app (`Examples/SlicingModels`) gets both engines and a choice between them, and slices five times with each, in turns (forge's spike S12). It finds a printer's profiles through SlicerKit's calls; today it looks for two of Orca's names (`AppModel.swift`, lines 152 and 153). It measures the app's size and start time and each slice's memory, and shows that the two don't mix up each other's code.

The files for step B8 come from this app. It can share a G-code file already, but doesn't check it. Before the Share button works, the file has to pass `GCodeGuard` with that printer's limits. The app also asks for the pictures that the list of printers names ([h3ckman/SlicerKit#140](https://github.com/h3ckman/SlicerKit/issues/140)). Today it asks for none (`SlicingSession.swift:164`), and the CORE One's screen would stay empty in step B8.

**Done when** Alex has the size and the start time, before Part C starts. The app's own size rules are the measure: a warning past 100 MB of download, a failure past 200 MB, and a warning when one change adds 5 MB (forge-ios `docs/app/size.md`). Orca's engine adds 20.4 MB, and the app was at 86.5 MB on 2026-12-22, both counted at worst. A second engine of that size would take it to about 107 MB.

### B8. On real hardware (Alex)
- **An iPhone:** time and memory for the same plates as Orca's, the memory estimate corrected from them (step B4), and how long the list of printers takes (step B5). A check made to fail has to leave the app open here too (section 3).
- **The first print on the CORE One,** from a file that the sample app made and checked (step B7). Check that the printer takes a plain-text file, that its screen shows the picture, and that the first layer and the temperatures look right.
- **One print on the Ender-3 Pro,** the same way. It shows whether the converted settings are right, and whether Klipper is happy with the Marlin file.

**Done when** Alex has seen both finished prints, and the numbers are on the issue.

### B9. GitHub's builds and the watch for new versions
- SlicerKit's four workflows name Orca on 127 lines (`apple.yml` 34, `release.yml` 26, `weekly.yml` 59, `ci.yml` 8). Make them work from a list of engines; don't copy the jobs.
- `latest-upstream-release.sh` can't see betas: it asks GitHub for the latest release, which leaves pre-releases out. Its sorting also puts 3.0.0 before 3.0.0-beta1.
- `weekly.yml` strips only a leading `v` from a tag, and has `OrcaCore-…` and `orca-core/` written into it.
- Add the engine to the scoreboard report and the benchmarks.

**Done when** both engines are built and tested from the one list, and the watch notices a new beta tag in a test.

### B10. Papers and release
- The docs, `third-party.json` rows for `SlicerKitPrusa` and PrusaCore, and the engine's `NOTICE.md`, which also names the code inside PrusaSlicer's own files (step A8).
- Prusa Research's rules for using its name: SlicerKit's `docs/design/upstream.md` says to check them before publishing (Alex).
- The SlicerKit release that adds `SlicerKitPrusa` waits for Alex's OK (gate G2).

**Done when** the release is out, and a new project can add `SlicerKitPrusa` from it and slice.

## 7. Part C: the app
**In review: [h3ckman/forge-ios#499](https://github.com/h3ckman/forge-ios/pull/499)** ([h3ckman/forge-ios#497](https://github.com/h3ckman/forge-ios/issues/497) and [h3ckman/forge-ios#498](https://github.com/h3ckman/forge-ios/issues/498)). It comes before the first TestFlight build (Alex, 2026-12-29), where this plan first put it after. Three fixes came first, and all are in: the G-code check accepts Prusa's start code ([h3ckman/SlicerKit#135](https://github.com/h3ckman/SlicerKit/pull/135)), the app says when no slicer it carries knows a printer ([h3ckman/forge-ios#481](https://github.com/h3ckman/forge-ios/issues/481)), and the plate shows the bed of the printer it slices for ([h3ckman/forge-ios#488](https://github.com/h3ckman/forge-ios/issues/488)).

**Decided while building it:**
- **Which slicer a new plate starts with:** the one that knows its printer, and OrcaSlicer when both do.
- **Choosing the slicer** is an Apple menu on the plate, shown when both know its printer. It came in the same change, so no version of the app carries a slicer nobody can pick. Comparing two slicers stays on the [roadmap](../roadmap.md), Phase 2c.
- **Too big for memory:** the app warns, saves the plate and lets the person slice anyway, with either slicer.
- **A printer with no starting print setting:** the app asks, and never makes one up.

What it had to cover:
- **First, the app's own guesses go** (section 4): `ProfileMatching.swift` and `EngineSlicer.swift` call SlicerKit instead. Do it with Orca's engine alone, before the second one goes in, so that a change in what a plate starts with shows up by itself. The filament may change: the app picks it by name today, and Orca's profile may name another. By my count, two Creality printers will have no starting print setting (the K2 and K2 Pro with a 0.2 mm nozzle), so the app asks for one; 28 name no filament that exists, and get theirs by material.
- **A test guards the rule,** beside `GlossaryLintTests.swift`, which reads the source the same way. It fails when a file other than `SlicerEngines.swift` imports a slicer, when app code compares with a slicer's name, or when it holds one of a slicer's own setting names, taken from that slicer's schema. Names that SlicerKit uses too, such as `layer_height`, don't count. The license list and the problem report do name slicers; they're the test's exceptions, each with its reason.
- **The engine:** add it in `App/Sources/Slicing/SlicerEngines.swift`. That file holds one engine today, and the whole app takes its default from there: the plate, the G-code check and the license notices. The engine also gets a size line in `tools/app-size/config.json`.
- **Where the app names Orca today:** the Licenses screens (`LicenseCatalog.swift`, `LicenseCatalog+SampleData.swift`, `LicenseGroup.swift`, `SettingsLicensesView.swift`), the problem report (`ProblemReports.swift`, `ProblemReportSamples.swift`), and three test files (`LicensesTests.swift`, `ProblemReportsTests.swift`, `EngineSmokeTests.swift`).
- **One trap:** the test `everythingAPackageShipsHasANotice` fails as soon as the app takes a SlicerKit release that has an engine the app doesn't link. Link it in the same change, or add its name to that test's list.
- **A shared setting can be missing.** SlicerKit leaves one out when the profile says something it can't put in one value: 103 of the 118 Creality printers with a starting print setting let Orca work out the brim. The app then says that the profile decides, and never shows 0.
- **Warnings need nothing new:** the app shows what a slicer warns about with the sliced plate (`SliceSummary`). The line in the check before a print comes with the switch for printing one object at a time (section 3).
- **A label:** the app says that this slicer is a beta, for as long as SlicerKit says so (step B2).
- **Hide what a slicer can't do.** SlicerKit lists each slicer's abilities (`descriptor.capabilities`), and the app never looks at them today.
- **Two nozzles of one size:** when a printer has two that fit, the app asks once which one is in it, and saves the answer with the printer (step B5).
- **A kept plate remembers its slicer.** Today it keeps the names of its three profiles (`KeptPlates.swift`), which mean nothing to another slicer. Plates kept before this are Orca's.
- **Pictures:** the app asks the slicer for none today, so the CORE One's screen would have nothing to show. [h3ckman/forge-ios#485](https://github.com/h3ckman/forge-ios/issues/485) fixes that for both engines, after the beta.

**Done when** the app's own slicing test (`EngineSmokeTests.swift`) slices the 20 mm cube with both engines, through the same code, on an iPhone and an iPad, each result says which slicer made it, and the test of the rule passes.

## 8. Not in this plan
- PrusaSlicer 2.9, its desktop app, and resin printers.
- Reading STEP, OBJ and 3MF files in the engine.
- Binary G-code. The desktop app writes it for the CORE One, and Prusa measured [files about 70% smaller](https://github.com/prusa3d/Prusa-Firmware-Buddy/releases/tag/v5.1.0). It can come later.
- Filament changers (MMU) and the CORE One INDX's several tools.
- Sending to a Prusa over the network. That's the PrusaLink connector, [h3ckman/forge-ios#23](https://github.com/h3ckman/forge-ios/issues/23).
- Other makers' printers, apart from the Ender-3 Pro.
- A switch in the app for printing one object at a time. Neither slicer has one today.
- Klipper's own commands in the file. The app knows from the connection which firmware a printer runs; telling the slicer is a piece of work of its own, for both slicers.
- The Android and web versions. Section 4 says what this plan already does for them.
- Offering changes to PrusaSlicer. Alex decides that, after G2.
- Our Claude Code kit in PrusaCore. That's a change to the kit itself.

## 9. Costs and risks
| Risk | What we do about it |
|---|---|
| Something builds for the simulator, as every risky part did in step A1, but not for a real iPhone | Step A3 builds both and checks every library's platform number, before the main build starts |
| 3.0 changes before it's stable | One fixed commit per release, every edit behind an option, and a move only when there's a reason |
| The Ender-3 Pro's converted settings are wrong somewhere | The script compares every setting with the source (A5b), and Alex prints with it before SlicerKit's release (B8). The app's G-code check also runs on the file, but it stops a temperature only past 300 °C for the nozzle and 120 °C for the bed |
| 3.0's beta slices something wrong | The comparison (B6) shows where we differ from Prusa's app, not where Prusa's app is wrong. The app labels it a beta until 3.0 is stable |
| Disk: about 8 GB for the build, on a Mac that needs 20 GB free | The engineer checks before each build |
| The app grows: 103.3 MB of download at worst with both engines (2026-12-29), past our 100 MB warning and under the 200 MB limit | Alex sees the number before the app takes the engine |

**How long:** steps A0 and A1 took the engineer under half an hour (2026-12-26). There's no estimate for the rest. For comparison, OrcaCore's first iOS build was committed in a day (2026-12-10), and its releases had settled by 2026-12-12. This one has more libraries and more to cut away.

## 10. How we'll know it's done
- [x] PrusaCore has a release with an archive for each platform, its checksum and every license.
- [x] `SlicerKitPrusa` passes SlicerKit's conformance kit.
- [x] Its G-code matches PrusaSlicer 3.0.0-beta1's on the same cases, apart from the differences written down.
- [x] Its files pass the app's G-code check: the CORE One's in PLA and in ASA, and the Ender-3 Pro's in PLA.
- [x] A plate printed one object at a time is sliced with a warning when it has more than one, and the warning names the objects.
- [x] A failed internal check fails the job, and the app stays open. Four checks still end the app, in functions that can't report an error ([h3ckman/PrusaCore#5](https://github.com/h3ckman/PrusaCore/issues/5)).
- [x] One app slices with both engines, and each framework exports only its own entry point.
- [ ] Both slicers go through the same code in the app, and a test fails when app code names a slicer or one of its settings.
- [ ] Alex has printed a part on the CORE One and one on the Ender-3 Pro, from files this engine made.

## 11. Steps, in order
| # | Step | Who | Issue | State |
|---|---|---|---|---|
| 1 | The decisions in section 2 | Alex | [h3ckman/SlicerKit#132](https://github.com/h3ckman/SlicerKit/issues/132) | done |
| 2 | The G-code check learns Prusa's start code (section 3) | an engineer in SlicerKit | [h3ckman/SlicerKit#133](https://github.com/h3ckman/SlicerKit/issues/133) | done 2026-12-26: [h3ckman/SlicerKit#135](https://github.com/h3ckman/SlicerKit/pull/135) |
| 3 | The calls every app needs (section 4), with SlicerKit's papers (B0) | the same engineer | [h3ckman/SlicerKit#134](https://github.com/h3ckman/SlicerKit/issues/134) | done 2026-12-27: [h3ckman/SlicerKit#136](https://github.com/h3ckman/SlicerKit/pull/136), in SlicerKit 0.7.0. It also fixed [h3ckman/SlicerKit#138](https://github.com/h3ckman/SlicerKit/issues/138) |
| 3b | How big each printer's bed is, and which pictures its screen wants (section 4) | an engineer in SlicerKit | [h3ckman/SlicerKit#140](https://github.com/h3ckman/SlicerKit/issues/140) | done 2026-12-27, in SlicerKit 0.7.0 |
| 4 | PrusaCore's settings (section 2) | Alex | SlicerKit#132 | done 2026-12-26 |
| 5 | A0–A1: the risky parts | Engineer · PrusaCore | SlicerKit#132 | done 2026-12-26: [every one builds](https://github.com/h3ckman/SlicerKit/issues/132#issuecomment-8105252563) |
| 6 | A2–A9: the core, built and packaged on Alex's Mac | Engineer · PrusaCore | [h3ckman/PrusaCore#1](https://github.com/h3ckman/PrusaCore/issues/1) | done 2026-12-27 |
| 7 | A10: the review, GitHub's build and the release | Engineer · PrusaCore; Alex turns workflows on (section 2) and sets the default branch | the same | done: [r1](https://github.com/h3ckman/PrusaCore/releases/tag/core-v3.0.0-beta1-r1) 2026-12-27, [r2](https://github.com/h3ckman/PrusaCore/releases/tag/core-v3.0.0-beta1-r2) 2026-12-29 |
| 8 | B1–B7: the engine | Engineer · Prusa engine | [h3ckman/SlicerKit#132](https://github.com/h3ckman/SlicerKit/issues/132) | done 2026-12-28: [h3ckman/SlicerKit#154](https://github.com/h3ckman/SlicerKit/pull/154) |
| 9 | B8: a real iPhone, the CORE One and the Ender-3 Pro | Alex | [h3ckman/SlicerKit#132](https://github.com/h3ckman/SlicerKit/issues/132) | set aside by Alex, 2026-12-28. The release and the app don't wait for it |
| 10 | B9–B10: GitHub's builds, papers, release | Engineer · Prusa engine; Alex's OK for the release | [h3ckman/SlicerKit#159](https://github.com/h3ckman/SlicerKit/issues/159) | released 2026-12-29: [SlicerKit 0.8.0](https://github.com/h3ckman/SlicerKit/releases/tag/0.8.0), from Alex's Mac. Left: one run of GitHub's Mac jobs, the scoreboard and the docs site |
| 11 | Part C: the app, before the first TestFlight build (Alex, 2026-12-29) | Engineer · App on 0.8.0 | [h3ckman/forge-ios#498](https://github.com/h3ckman/forge-ios/issues/498) | in review: [h3ckman/forge-ios#499](https://github.com/h3ckman/forge-ios/pull/499) |

**Found on the way, still open:** an estimate that can't be canceled ([h3ckman/SlicerKit#164](https://github.com/h3ckman/SlicerKit/issues/164)), an engine that can hang when it starts ([h3ckman/SlicerKit#171](https://github.com/h3ckman/SlicerKit/issues/171)), an estimate that's too low with a short infill anchor ([h3ckman/SlicerKit#173](https://github.com/h3ckman/SlicerKit/issues/173)), and two places in PrusaSlicer's own code that hold memory or can't be stopped ([h3ckman/PrusaCore#8](https://github.com/h3ckman/PrusaCore/issues/8), [h3ckman/PrusaCore#9](https://github.com/h3ckman/PrusaCore/issues/9)).

## 12. What decision 4 downloads
Read from PrusaSlicer's own recipes at `e45e1e9d08`, except GMP, which comes from OrcaCore's (step A2). Each recipe holds the file's exact address and a checksum, which the build compares. A size with ≤ is the unpacked size, added up from the repository's file list, because the server states none for that archive.

| Library | Version | From | Size |
|---|---|---|---|
| Blosc (c-blosc) | 1.21.6 | [Blosc/c-blosc](https://github.com/Blosc/c-blosc) | ≤ 10.0 MB |
| Boost | 1.86.0 | [boostorg/boost](https://github.com/boostorg/boost) | 158.3 MB |
| Cereal | 1.3.2 | [USCiLab/cereal](https://github.com/USCiLab/cereal) | ≤ 2.2 MB |
| CGAL | 5.6.2 | [CGAL/cgal](https://github.com/CGAL/cgal) | ≤ 292.8 MB |
| cpptrace | 1.0.4 | [jeremy-rifkin/cpptrace](https://github.com/jeremy-rifkin/cpptrace) | ≤ 1.4 MB |
| Eigen | 3.4.0 | [libeigen/eigen](https://gitlab.com/libeigen/eigen) on GitLab | not stated |
| expected | 1.1.0 | [TartanLlama/expected](https://github.com/TartanLlama/expected) | ≤ 0.2 MB |
| fmt | 12.1.0 | [fmtlib/fmt](https://github.com/fmtlib/fmt) | 1.4 MB |
| GMP | 6.3.0 | gnu.org | 2.1 MB |
| heatshrink | 0.4.1 | [atomicobject/heatshrink](https://github.com/atomicobject/heatshrink) | ≤ 0.2 MB |
| Imath | 3.1.12 | [AcademySoftwareFoundation/Imath](https://github.com/AcademySoftwareFoundation/Imath) | ≤ 3.5 MB |
| JPEG (libjpeg-turbo) | 3.0.1 | [libjpeg-turbo/libjpeg-turbo](https://github.com/libjpeg-turbo/libjpeg-turbo) | ≤ 10.1 MB |
| json (nlohmann) | 3.12.0 | [nlohmann/json](https://github.com/nlohmann/json) | ≤ 16.0 MB |
| LibAssert | 2.2.1 | [jeremy-rifkin/libassert](https://github.com/jeremy-rifkin/libassert) | ≤ 0.7 MB |
| LibBGCode | `167c8e19a2` | [prusa3d/libbgcode](https://github.com/prusa3d/libbgcode) | ≤ 2.0 MB |
| libdeflate | 1.26 | [ebiggers/libdeflate](https://github.com/ebiggers/libdeflate) | ≤ 0.8 MB |
| libdwarf | 0.11.1 | [davea42/libdwarf-code](https://github.com/davea42/libdwarf-code) | 2.7 MB |
| magic_enum | 0.9.7 | [Neargye/magic_enum](https://github.com/Neargye/magic_enum) | ≤ 1.0 MB |
| MPFR | 4.2.1 | mpfr.org | 1.7 MB |
| NanoSVG | `abcd277ea4` | [fltk/nanosvg](https://github.com/fltk/nanosvg) | ≤ 0.5 MB |
| NLopt | 2.5.0 | [stevengj/nlopt](https://github.com/stevengj/nlopt) | ≤ 4.9 MB |
| OpenEXR | 3.2.10 | [AcademySoftwareFoundation/openexr](https://github.com/AcademySoftwareFoundation/openexr) | 18.9 MB |
| OpenVDB | 11.0.0 | [AcademySoftwareFoundation/openvdb](https://github.com/AcademySoftwareFoundation/openvdb) | ≤ 20.6 MB |
| PNG (libpng) | 1.6.58 | [pnggroup/libpng](https://github.com/pnggroup/libpng) | ≤ 6.3 MB |
| prusa_fdm_mixer | `09d372aecc` | [prusa3d/prusa-fdm-mixer](https://github.com/prusa3d/prusa-fdm-mixer) | ≤ 3.4 MB |
| Qhull | 8.1-alpha3 | [qhull/qhull](https://github.com/qhull/qhull) | ≤ 6.5 MB |
| ryml (rapidyaml) | 0.10.0 | [biojppm/rapidyaml](https://github.com/biojppm/rapidyaml) | 10.3 MB |
| spdlog | 1.15.3 | [gabime/spdlog](https://github.com/gabime/spdlog) | ≤ 1.2 MB |
| TBB (oneTBB) | 2021.12.0 | [oneapi-src/oneTBB](https://github.com/oneapi-src/oneTBB) | ≤ 11.2 MB |
| zstd | 1.5.6 | [facebook/zstd](https://github.com/facebook/zstd) | 2.4 MB |
| **Creality's settings** (step A5b) | `0.3.0.ini`, at `fbd674184d` | [prusa3d/PrusaSlicer-settings](https://github.com/prusa3d/PrusaSlicer-settings) | 0.1 MB |
| **Prusa's Mac app** | 3.0.0-beta1 | [prusa3d/PrusaSlicer](https://github.com/prusa3d/PrusaSlicer/releases/tag/version_3.0.0-beta1) | nothing: it's installed on Alex's Mac (checked 2026-12-26) |
