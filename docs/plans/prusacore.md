# Plan: PrusaSlicer's core, built the way OrcaCore is ([h3ckman/SlicerKit#132](https://github.com/h3ckman/SlicerKit/issues/132))

**Status:** proposed (2026-12-26), nothing started; waits on Alex's answers in section 2 · **Updated:** 2026-12-26

**Goal:** Thingforge can slice with PrusaSlicer's core on the iPhone and iPad, beside OrcaSlicer's. The core comes from Alex's fork, [h3ckman/PrusaCore](https://github.com/h3ckman/PrusaCore), built and published the way [h3ckman/OrcaCore](https://github.com/h3ckman/OrcaCore) builds and publishes Orca's.

**Decided already:**
- PrusaSlicer is the second engine ([D-27](../decisions/D-27-more-than-one-slicer.md), SlicerKit's SK-24).
- A fork holds the core-only build, and SlicerKit holds the engine package (SK-21).
- **The base is PrusaSlicer's own `master`,** which is 3.0.0-beta1 today (Alex, 2026-12-26), not the older 2.9 line.

This plan is how.

**Three parts, in order.** A is the fork, B is SlicerKit's engine, C is the app. A and B are one engineer session each, because they are two repos. C is small.

## 1. What's there today
Read on 2026-12-26. The engineer checks each again before relying on it. File names are PrusaCore's, at `e45e1e9d08`, unless another repo is named.

| Thing | State |
|---|---|
| PrusaCore | A plain fork made on 2026-12-26. Its only branch, `master`, is at `e45e1e9d08781ef3aac1bfaed6af4be1e14b23fb`, the commit PrusaSlicer tagged `version_3.0.0-beta1` on 2026-12-16. No tags, issues off, and GitHub lists no workflows for it yet |
| Alex's clone | `~/Development/PrusaCore`, clean, with `origin` (the fork) and `upstream` (prusa3d/PrusaSlicer). It holds the source already, so starting needs no download |
| Desktop app to compare with | [3.0.0-beta1](https://github.com/prusa3d/PrusaSlicer/releases/tag/version_3.0.0-beta1), for Mac and Windows. Linux gets it through Flathub only |
| SlicerKit `engines/prusa` | A `LICENSE`, and an `engine.lock.json` that names 2.9.7. No code |
| SlicerKit's notes | `docs/engines/prusa-build-notes.md` describes an older iOS recipe for 2.9.6. Its dependency problems are worth reading; its patches and stubs don't apply |

### What 3.0 makes easier
- **Prusa's own printers come with it,** Alex's new one included. This plan reads "Prusa One" as the CORE One (or One+, which shares its profile); Alex confirms. The first version needs no profile of ours.
- **A small slicing interface:** `init_print`, then `update`, then `slice` (`src/libslic3r/include/libslic3r/InitPrint.hpp` and `IPrint.hpp`). Errors and warnings are codes that name the setting. Progress and cancel are built in. The G-code comes back in memory.
- **No shared plate map.** The process-wide state that 2.9's command line had to fill is gone.
- **The slicing library stands alone.** It needs nothing from the interface's code, and plastic slicing reads no data file except profiles.
- **Less to build than the list suggests:** STEP import (OCCT) and the profiler (Tracy) can stay out.

### What 3.0 makes harder
- **It won't build without the interface:** `src/CMakeLists.txt` stops with an error when `SLIC3R_GUI` is off.
- **The code that reads profiles sits in the interface's library,** `slic3r-shared`, which has 626 source files. We need 30 of them (step A5).
- **More libraries:** 54 recipes, where 2.9 had 28. The core needs 30, plus zlib from the system (step A2).
- **Printers are put together from parts:** a printer, its nozzle, a feeder and a sheet. Each print setting and filament carries a condition that says which of those it fits (step B5).
- **It's C++20,** and a beta that can still change.
- **Three things are missing** that Orca's engine does for us. They're section 3: read it before writing code.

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
| Profiles | JSON, from many makers | YAML, from Prusa only |
| Version | `SoftFever_VERSION` in `version.inc` | `SLIC3R_VERSION` in `version.inc` |
| Desktop app to compare with | A Linux AppImage | A Mac download |
| Prints made one object at a time | Checked before slicing | Not checked |

## 2. Before anyone starts (Alex)
### Decisions
Nothing starts without an answer to the first one.

1. **When does it start?** The beta doesn't need a second slicer.
   - *Now:* it competes with the beta for the same Mac, disk and reviews.
   - *After the first TestFlight build is with testers* (**recommended**): the beta loses nothing.
   - *When 3.0 is stable:* the least rework, at an unknown date.
   - No answer: it waits.
2. **Which printers?** 3.0 comes with Prusa's own printers only (section 3).
   - *Prusa's own* (**recommended**): nothing to write, and Alex has had one to print on since 2026-12-26. Every other printer stays with Orca's engine.
   - *The Ender-3 Pro too:* its 2.9 settings, converted by PrusaSlicer's own code (section 3), and then checked on the real printer. Orca's engine covers that printer already.
   - No answer: Prusa's own.
3. **Prints made one object at a time?** 3.0 doesn't check that the print head clears a finished object (section 3).
   - *Refuse them when there's more than one object* (**recommended**): safe, and one feature fewer than Orca's engine.
   - *Write our own check first:* the engine ships later, because the check needs tests on a real printer.
   - No answer: refused.
4. **May the engineer download what the build needs?** That's 30 source archives and Prusa's Mac app, under 1 GB in all. Section 11 lists each file, its source and its size.
   - *Yes, on that list* (**recommended**).
   - No answer: no downloads, so no build.
5. **May it use Mac CI?** It's free on public repos, but the runners are shared with the app's checks. A full run is three jobs; Orca's took about two hours on 2026-12-20 ([run](https://github.com/h3ckman/OrcaCore/actions/runs/50647321943)).
   - *One run to fill the caches, then one per release* (**recommended**).
   - No answer: no release.

**Which commit of `master`.** Each of our releases is built from one fixed commit, starting with today's head. We move when Prusa tags a newer version and there's a reason to. It has to be a tagged version, because the comparison tests need a desktop app of exactly the same one. Each move is a new `core/…` branch, as in OrcaCore.

### Settings only Alex can change
Once decision 1 is yes, in this order, and before the engineer's first push: some of PrusaSlicer's own workflows start on every push.

1. Open [PrusaCore's Actions page](https://github.com/h3ckman/PrusaCore/actions) and turn workflows on.
2. Turn off PrusaSlicer's own workflows:
   ```bash
   for id in $(gh api 'repos/h3ckman/PrusaCore/actions/workflows?per_page=100' --jq '.workflows[].id'); do gh workflow disable $id --repo h3ckman/PrusaCore; done
   ```
3. Check that it worked. This must list 12 workflows, all `disabled_manually`. An empty list means step 2 did nothing: stop there and tell Claude.
   ```bash
   gh workflow list --repo h3ckman/PrusaCore --all
   ```
4. Match OrcaCore's repo settings:
   ```bash
   gh repo edit h3ckman/PrusaCore --enable-issues --enable-projects --enable-wiki=false --enable-discussions=false --enable-squash-merge --squash-merge-commit-message pr-title-commits --enable-merge-commit=false --enable-rebase-merge=false --enable-auto-merge --delete-branch-on-merge --homepage "" --description "PrusaSlicer's slicing engine (libslic3r) built per platform without the desktop app, iOS first. A fork of PrusaSlicer; not affiliated." --add-topic 3d-printing,cmake,cpp,cross-compilation,gcode,ios,libslic3r,prebuilt-binaries,prusaslicer,slicer,slicing
   ```
5. Copy OrcaCore's two protections, for `core/*` branches and `core-v*` tags:
   ```bash
   for id in 29814547 29215123; do gh api repos/h3ckman/OrcaCore/rulesets/$id --jq '{name,target,enforcement,conditions,rules,bypass_actors}' | gh api -X POST repos/h3ckman/PrusaCore/rulesets --input -; done
   ```

The default branch changes later, in step A10.

## 3. Three things 3.0 doesn't do for us
Read this before writing code. Each has a test that's written before the code (step B3).

### Prints made one object at a time (safety)
When a plate prints one object at a time, the print head can hit an object that's already finished. Orca's engine checks for that before it slices. PrusaSlicer 3.0.0-beta1 doesn't: the call to its check is commented out (`src/libslic3r/src/libslic3r/Print.cpp:1597`), and the code behind it isn't built.

- **What we do:** the shim (our thin layer between SlicerKit and the engine) refuses a job that has `complete_objects` on and more than one object on the plate, and names the objects. Copies count as objects.
- **Don't trust `sequential_collision_detected`** in the result: in this version it's always empty. 3.0 does warn when toolpaths cross (`GCodeConflict`), but that's a different check and no replacement.
- **Later, as its own piece of work:** a check of our own. PrusaSlicer 2.x had a simple one to start from. It grows each object's outline by the space the head needs and looks for overlaps, then compares the height of all but the last object with the room under the gantry (`git show 'e43ff45dac^:src/libslic3r/Print.cpp'` in Alex's clone, lines 435–517). If Prusa turns its own check back on first, we use that.

### Other makers' printers
3.0 comes with Prusa's own printers. [Prusa's profile server](https://preset-repo-api.prusa3d.com/v2/repos) offers no others today, and [Prusa says](https://github.com/prusa3d/PrusaSlicer/releases/tag/version_3.0.0-alpha11) the other makers' profiles are put off. Profiles are a new YAML format, so 2.9's vendor files don't load as they are. 3.0 can convert the settings inside them, though.

- **What we do:** offer Prusa's printers and no others. Someone with another printer uses Orca's engine, and the app has to say so. Today it would pick the first printer in the list without a word; [h3ckman/forge-ios#481](https://github.com/h3ckman/forge-ios/issues/481) fixes that, and it comes before Part C.
- **Later, as its own piece of work: the Ender-3 Pro,** converted from 2.9 by PrusaSlicer's own code. What it takes:
  - *The source:* 2.9.6's Creality file, which is already in Alex's clone (`git show '5a6500425f^2:resources/profiles/Creality.ini'`) under PrusaSlicer's AGPL-3.0. That folder has 31 more files from other makers. Nothing newer is online: [PrusaSlicer-settings](https://github.com/prusa3d/PrusaSlicer-settings) stopped before 2.8 and has the same settings in an older file, and [the repo that followed it](https://github.com/prusa3d/PrusaSlicer-settings-non-prusa-fff) has this same version, with no license that GitHub can see.
  - *The converter:* 3.0 converts 2.x settings when it opens an old project. `load_config_from_legacy_file` (`Config/ConfigLegacy.cpp`, one of step A5's files) does the same for a settings file; so far only PrusaSlicer's own tests call it. It wants one flat file, so a short script of ours first puts a printer, a print setting and a filament together by following their `inherits` lines.
  - *What carries over:* with a 0.4 mm nozzle, 0.20 mm layers and PLA, 185 of the 194 settings, and every name that the start and end G-code use. The nozzle size doesn't: it goes into the printer's description, which we write. The other eight don't matter for a print with one filament. All of this comes from reading the code; nothing was run.
  - *The trap:* the converter drops what it can't place, and says nothing. The script compares what went in with what came out, and fails on anything it wasn't told to expect.
  - *A small vendor of our own,* with an id that can't clash with Prusa's: one printer, a few print settings, the common filaments. It lives in PrusaCore, because SlicerKit's rule `ENG-8` keeps AGPL files out of SlicerKit.
  - *The checks:* 3.0's own schemas (`specs/presets/vendor-schema.json` and `preset-schema.json`), then a real print.
  - *Klipper:* it's the first printer that needs the two Klipper settings (`gcode_label_objects` as `firmware`, and `machine_limits_usage` not `emit_to_gcode`, which 3.0 refuses for Klipper at `Print.cpp:832`).
  - *When it goes:* when Prusa brings Creality back.
- **Other makers after that** can take the same route. These settings are untested with 3.0, so each printer needs a check of its own, and Alex's word first.

### A failed internal check ends the app
3.0's code is full of internal checks (`ASSERT` and its relatives). In the libraries we build, more than 250 of them stay on in release builds, and a failed one stops the whole program. On an iPhone, Thingforge would close in the middle of a slice.

- **What we do:** the checks come from the library libassert, which lets a program [set its own failure handler](https://github.com/jeremy-rifkin/libassert/blob/v2.2.1/README.md#custom-failure-handlers). Ours throws an error, so the job fails with a message and the app stays open. `Slic3r::ScopedAssertHandler` (`src/slic3r-base/include/Slic3r/Assert.hpp`) already sets one and puts the old one back.
- **Test it** with a check made to fail on purpose, once in the calling thread and once inside a parallel step. A check that fails inside a `noexcept` function still ends the app; list the ones you find.
- **PrusaSlicer does this itself** while it works out profiles: `preset_eval_assert_handler` (`PresetCollectionEvaluator.cpp`) throws. So the approach works on the desktop; iOS and slicing are what's left to prove. The handler is one per process: set ours once, when the engine is created.
- **If libassert won't build for iOS,** use a small header of ours whose macros throw. Don't use the browser fallback in `Assert.hpp`: it always ends the program.

## 4. Part A: the fork (PrusaCore)
**Result:** a release named `core-v3.0.0-beta1-r1` on PrusaCore, with one archive each for the iPhone, the iOS Simulator and the Mac, each with its SHA-256 and every license.

**Copy from OrcaCore's branch** `core/v2.5.4`, at `03e95098dd`. Take how things ended up there, not the route.
- *Its own files:* `build_core.sh`, `deps/deps-ios.cmake`, `deps/relocate-package.cmake` (for step A7), `cmake/modules/OrcaCorePackage.cmake`, `cmake/modules/OrcaCoreConfig.cmake.in`, `.github/workflows/core.yml` and `.github/ISSUE_TEMPLATE/core_build.yml`. Its `rebase_check.yml` is turned off: leave it out.
- *Its edits to OrcaSlicer's files:* each one is a problem already solved, so read them all before step A1. In Alex's clone of OrcaCore: `git diff v2.5.4 03e95098dd -- CMakeLists.txt deps deps_src src`.

### Where and how
- **A worktree of Alex's clone,** on the branch `feat/core-build`. The clone doesn't ignore `.claude/worktrees/` yet, so add that line to its `.git/info/exclude` first. That file is local and never committed; Orca's clone has the same line.
- **Build folders outside the clone:** `~/Development/prusa-core-build`. Orca's engine build takes 8.2 GB; keep 20 GB free.
- **Rules:** our kit isn't in this repo, so the brief points at forge's `.agents/rules/`. PrusaSlicer's own `CLAUDE.md` and `.claude/rules/` load too and are worth reading. For our commits, ours win.
- **Commits:** one topic each, with plain titles like OrcaCore's ("Add a core-only option to the dependency build"). Every edit to one of PrusaSlicer's files sits behind an option of ours, nothing is deleted, and the desktop build stays as it was. That's what keeps moving to a newer version cheap. Sign each one off (`git commit -s`): PrusaCore takes OrcaCore's terms, the DCO ([D-23](../decisions/D-23-license-boundaries.md)).
- **New files** start with `SPDX-License-Identifier: AGPL-3.0-only`.
- **`core/*` branches can't be force-pushed,** so work stays on `feat/core-build` until it's reviewed (step A10).

### A0. Check this page
Go through section 1 again, then cut the branch from `e45e1e9d08`, or from the tagged version Alex names by then.

### A1. Try the risky parts first
Commit nothing. After three failed tries at one thing, stop and report.
- **On the iOS Simulator,** build GMP and MPFR; zstd, Blosc, libdeflate, Imath, OpenEXR and OpenVDB; heatshrink and LibBGCode; prusa_fdm_mixer; libdwarf, cpptrace and libassert.
- **On the Mac,** write two small programs: one lists Prusa's printers with the sources of step A5, the other catches an internal check that fails inside `tbb::parallel_for`.

**Done when** the issue has a table with a line for each: pass, or the error. Nobody can say how long the rest takes before that.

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

The other versions stay PrusaSlicer's (section 11), because our G-code has to match its app's. List in the fork's issue which ones are behind their newest release, and any with a security notice.

**Done when** the Mac builds those 30 and nothing else, and a build without the option still picks the same packages as before.

### A3. The same libraries for iOS
`deps/deps-ios.cmake`, starting from OrcaCore's; keep its credit to angelo-hub/orcaslicer. What to watch for:
- **Everything can build for the Mac without a word.** `add_cmake_project` passes the toolchain file and `DEP_CMAKE_OPTS`, but no `CMAKE_SYSTEM_NAME`. Check each library's platform number afterwards: 1 is the Mac, 2 the iPhone, 7 the iOS Simulator (Apple's `mach-o/loader.h`).
- **GMP and MPFR:** GMP's recipe adds `-mmacosx-version-min` and passes an empty `--host`. MPFR's runs `autoreconf` and passes no `--host` on Apple. OrcaCore's two recipes solve both. They also leave GMP's assembly out on iOS, and do without `makeinfo`, which Alex's Mac doesn't have.
- **Boost, Blosc, LibBGCode, PNG:** Boost's recipe doesn't turn LZMA off, Blosc's sets its own C flags, LibBGCode's sets `CMAKE_FIND_ROOT_PATH=/`, and PNG's also builds a Mac framework unless `PNG_FRAMEWORK` is off.
- **Patches that don't apply:** OpenVDB, cpptrace, libdwarf and json carry patches. The recipes apply them with `git apply`, which does nothing, and reports no error, when the build folder sits inside another git checkout. The fix, `GIT_CEILING_DIRECTORIES`, is in [h3ckman/OrcaCore#7](https://github.com/h3ckman/OrcaCore/issues/7).
- **Calls newer than iOS 17** are errors in this build. That's wanted: fix them, don't silence them.

**Done when** all 30 build for the iPhone and the simulator, and the build script checks every library's platform number.

### A4. Nine libraries, no interface
An option, `PRUSA_CORE_ONLY` in the main build, keeps `slic3r-base`, `slic3r-domain`, `slic3r-biz-algorithms`, `slic3r-biz-cgal-algorithms`, `slic3r-biz-parser`, `slic3r-gcode-reader`, `libpgcode`, `slic3r-jthread` and `libslic3r`. Everything else stays out, `slic3r-biz-observable`, `-crypto`, `-i18n`, `-arrange`, `-lua`, `-mcp` and `occt_wrapper` included.

What the option has to step around:

| File | Lines | What's there |
|---|---|---|
| `CMakeLists.txt` | 95–111 | The material database. The build stops without it, and rewrites `resources/matdb` in the source |
| | 134 | A look at the processor's name. CMake leaves it empty for iOS, and then this line is an error. OrcaCore's `CMakeLists.txt` has the fix (302–307) |
| | 292–293 | Targets for Doxygen and the Lua docs |
| | 296–304 | Link-time optimization. Libraries built with it only link with the very same compiler |
| | 307 | Translations. They need `hints`, which stays out |
| | 309–365 | Static OpenSSL |
| | 386 | Tests |
| `src/CMakeLists.txt` | 12–52 | The list of libraries, and the error "Non-GUI build is not supported yet." |
| `cmake/modules/GlobalDependencies.cmake` | 21, 75 | EXPAT and Tracy |
| `src/libslic3r/CMakeLists.txt` | 452, 492 | `libexpat`, which nothing in the core includes, and `OCCTWrapper` on Apple |
| `bundled_deps/CMakeLists.txt` | 9, 10, 53 | `hints`, `libnest2d` and `imgui` |

**Done when** the nine build on the Mac with only the 30 libraries, `git status` is clean after configuring, and a review finds every edit behind the option.

### A5. Reading profiles and STL files
A small library of ours, `prusa_core_profiles`, compiles 30 of PrusaSlicer's files where they are; nothing is copied. They sit under `src/slic3r-shared/src/Slic3r/Biz/`:

| Folder | Files |
|---|---|
| `Config/` | `ConfigJson`, `ConfigLegacy`, `ConfigLoad`, `ConfigSerialize`, `FeatureStructurizer`, `GCodeMetadataJson`, `HwConfigJson`, `SelectedPresetJson` |
| `Config/Legacy/` | `Config`, `Point`, `PrintConfig`, `Thumbnails` |
| `Preset/` | `HwBundleEvaluator`, `HwConfigEvaluator`, `JsonUtils`, `PresetCollectionEvaluator`, `PresetEvaluator`, `PresetMatchRuleFactor`, `ValueMapBuilder` |
| `Preset/IO/` | `BundleLoader`, `BundlePaths`, `HwConfigLoader`, `PresetLoader`, `PresetMetadataLegacyLoader` |
| `Yaml/` | `Yaml`, `YamlAdapterRyml`, `YamlSlic3rTypes` |
| here, and `Format/` | `JsonValueJson`, `ProjectMetadataJson`, `Format/STL` |

- They include only `slic3r-base`, `-domain`, `-biz-algorithms`, `-biz-parser` and one header of `slic3r-platform`, `KeyCode.hpp`. Its `KeyCode.cpp` may have to come along.
- `SelectedPresetJson.cpp` includes a yaml-cpp header it doesn't use (line 7). Take the line out in a commit of its own.
- PrusaSlicer wants to split `slic3r-shared` too, says a comment in `src/CMakeLists.txt`. Keep ours easy to drop when it does.

**Done when** a small Mac program lists Prusa's printers, puts together a CORE One with a 0.4 mm nozzle, a print setting and a filament, and prints the settings that come out.

### A6. The core for the iPhone and the simulator
iOS 17.0 and up, arm64. On iOS, compile out only the part of `src/libslic3r/src/libslic3r/GCode/PostProcessor.cpp` that runs scripts: the `boost/process.hpp` include (line 162), `run_script` (166–197) and `run_post_process_scripts` (983). The rest of that file finishes the G-code and stays.

**Done when** both slices build and every library in them has the right platform number.

### A7. A package other projects can use
`find_package(PrusaCore CONFIG REQUIRED)`, then link `PrusaCore::libslic3r`. The package carries the libraries, the headers, the licenses, and `resources/presets` without its `assets` folder (5.1 MB of pictures and bed models; check that profiles load without it).

**Done when** a separate small project slices a 20 mm cube for the CORE One, does it again after the package folder is moved, and links for the simulator.

### A8. The build script and its archives
`build_core.sh`, with the same flags as Orca's. The archives are `PrusaCore-3.0.0-beta1-<platform>-<slice>.tar.xz`, each with a `.sha256`.
- **Every license,** from the exact version's own file. New here: the build fails when one is missing. Orca's script skips it in silence.
- **Read these yourself:** GitHub can't name the license of libdwarf-code, spdlog, zstd or c-blosc.
- **Bundled libraries whose folder has no license file:** admesh, ankerl, clipper, fast_float, glu-libtess, int128, libigl, localesutils, qoi, semver and the `stb_*` ones. SlicerKit has texts for most of them (`engines/orca/licenses/`, `Sources/SlicerKitOrca/Licenses/`); check that the versions match.

**Done when** the script builds all three archives on the Mac, and removing one license file makes it fail.

### A9. GitHub's build, the README, the issue form
`core.yml` starts from OrcaCore's. What changes:
- the tag check looks for `version_3.0.0-beta1` in `prusa3d/PrusaSlicer`; Orca's expects tags that start with `v`, in its own upstream;
- the license check drops OCCT and OpenCV, and adds OpenVDB and the other new ones;
- the Mac needs only the tools Orca's job installs. `doc/Build.md` also lists `gettext` and `texinfo`, for the translations and the manuals, and the core has neither (steps A3 and A4);
- it starts on our release tags and by hand. No weekly run yet (decision 5);
- the release is marked as a pre-release for as long as PrusaSlicer's is one.

The README says what this is, that it follows PrusaSlicer's `master` at tagged versions, and that it isn't affiliated with Prusa Research.

### A10. Review and release
1. The review happens at the head, on a draft pull request into PrusaCore's `master`. The pull request is only there to read; it's never merged.
2. The reviewed commit is pushed as `core/version_3.0.0-beta1`, and Alex makes that the default branch:
   ```bash
   gh repo edit h3ckman/PrusaCore --default-branch core/version_3.0.0-beta1
   ```
3. One run by hand on that branch fills the caches, since a release run can only use caches made on the default branch. Then comes the tag, `core-v3.0.0-beta1-r1`. A release tag can't be moved or deleted, so a release that needs a fix becomes `-r2`.

**Done when** the release has its three archives, each with a checksum and every license, and the package test of step A7 passes with a published archive.

## 5. Part B: SlicerKit's engine
**Result:** `SlicerKitPrusa` beside `SlicerKitOrca`, passing the same tests.

SlicerKit has its own list for this, *Adding an engine* in its `docs/engines.md`, and rules in `docs/conventions/engines.md`. Our Orca engine folder is the template: copy what fits. Nothing is pasted from PrusaSlicer's or OrcaSlicer's own sources (`ENG-8`).

**What the first version says it can do:** `cancel`, `progress`, `estimate`, `mesh_input`, `input:stl`, `object_labels`, `thumbnails`, `organic_supports` and `arachne_walls`. Not `input:obj` or `input:3mf`: the app hands an engine meshes, and only SlicerKit's shared tests need STL. The shared tests skip what an engine doesn't claim.

### B0. SlicerKit's papers (before Part A)
They still describe 2.9.7 and its INI profiles. One docs-only pull request fixes:
- `README.md` line 53, and `docs/roadmap.md` lines 82–83;
- the decision SK-24 (lines 5 and 7) and its row in `docs/decisions/README.md` (line 36);
- `docs/design/upstream.md` line 7, and `docs/engines.md` lines 25 and 110;
- `docs/engines/prusa-build-notes.md`: mark the 2.9.6 recipe as history and point at this plan;
- the note in `engines/prusa/engine.lock.json`, and the comment about INI bundles in `abi/sk_engine.h`.

### B1. The lock file
`engines/prusa/engine.lock.json` names 3.0.0-beta1 and gets a `fork` block like Orca's in place of today's `deps` block. Archive addresses and checksums come after step A10. Until then the engine builds from the fork's folder.

### B2. An empty engine that loads
The build script, the framework `PrusaEngineCore`, which exports only `sk_prusa_engine`, and the Swift product. This comes before the tests, because `Package.swift` leaves an engine's product and tests out until its framework or its download address exists.

### B3. The tests, before the code
Committed failing, with their output in the pull request:
- SlicerKit's conformance kit, run on this engine;
- a plate with two objects, and one with an object and its copy, both with `complete_objects` on: refused, naming the objects;
- an internal check that fails, in the calling thread and in a parallel step: the job fails with a message, and the process stays alive;
- a CORE One job: Marlin 2 G-code, with the printer's own limits written into the file;
- a profile with `post_process` scripts: they're dropped, never run;
- the finished G-code holds both of PrusaSlicer's settings blocks (step B4);
- `GoldenComparison.swift` reads PrusaSlicer's settings block. Today it knows only Orca's `CONFIG_BLOCK_START` (line 67), so it would compare no settings at all, and pass.

### B4. The shim
The order of calls is load, `init_print`, `update`, `slice`. Read it in `src/slic3r-shared/src/Slic3r/Biz/Slicing/BackgroundProcess.cpp`, and don't start the desktop app's runtime the way its `CLISliceTests.cpp` does.
- **One job at a time per process.** The cap on threads is shared by the whole process (`src/libslic3r/src/libslic3r/utils.cpp:91`).
- **Both settings blocks:** the shim hands `update` the function that writes them (`MetadataSerializeFn`). The G-code needs `; prusaslicer_json_config = begin … end` and `; prusaslicer_config = begin … end`. Without the second one, GCodeKit reports the file as cut off.
- **Supports is a three-way choice now.** `support_material` takes `none`, `enforcers_only` or `everywhere`, and starts at `enforcers_only`. SlicerKit's *off* becomes `none`; *normal* becomes `everywhere` with the style `grid`; *tree* becomes `everywhere` with `organic`. The other shared settings keep their 2.9 names.
- **Settings the shim decides:** `post_process` is always empty, and `printer_model` comes from the profile.
- **Pictures:** the CORE One asks for three in the QOI format (16×16, 313×173 and 480×240) and a PNG (380×285). Orca's shim draws the ones the job asks for, without a graphics chip. Share that code between the two engines if it comes apart cleanly.
- **Plain text only:** the library always returns plain G-code. PrusaSlicer's app turns it into the binary kind itself, and we don't (section 7).

### B5. Profiles
SlicerKit lists printers with a nozzle size, and profiles that name the printers they fit. 3.0 has 17 printers and 10 nozzles, and a condition on each profile instead of a list.
- **One entry per printer and nozzle,** such as the CORE One with 0.4 and with 0.4 HF (high flow), which are different nozzles. No filament changer (MMU) at first, and the first sheet that fits, as PrusaSlicer picks it.
- **Which profiles fit** comes from `PresetEvaluator::evaluate`, never from reading the names.
- **Measure how long the whole list takes on a phone.** If it's more than a second, work it out at build time and ship the result.

### B6. Recorded results, and the desktop app
- **Recorded results** the way `OrcaBaselineTests` keeps them, so a change in the output shows up in a test.
- **A comparison with PrusaSlicer 3.0.0-beta1 on the Mac,** the same version as the core. Slice each case once from its command line (`--slice --export-gcode`, with `--printer-profile`, `--print-profile`, `--tool-print-profile` and `--material-profile`), and keep the G-code with the tests. Start with the CORE One. Orca's version of this runs on GitHub, on Linux; PrusaSlicer has no Linux download outside Flathub.

**Done when** the G-code matches apart from what `Tests/Golden/README.md` already allows for Orca, or each new difference is explained there.

### B7. Two engines in one app
A test app links both engines and slices five times with each, in turns (forge's spike S12). It measures the app's size and start time, and shows that the two don't mix up each other's code.

### B8. On real hardware (Alex)
- **An iPhone:** time and memory for the same plates as Orca's.
- **The first print on the CORE One,** from an exported file. Check that the printer takes a plain-text file, that its screen shows the picture, and that the first layer and the temperatures look right.

### B9. GitHub's builds and the watch for new versions
- SlicerKit's four workflows name Orca on 127 lines (`apple.yml` 34, `release.yml` 26, `weekly.yml` 59, `ci.yml` 8). Make them work from a list of engines; don't copy the jobs.
- `latest-upstream-release.sh` can't see betas: it asks GitHub for the latest release, which leaves pre-releases out. Its sorting also puts 3.0.0 before 3.0.0-beta1.
- `weekly.yml` strips only a leading `v` from a tag, and has `OrcaCore-…` and `orca-core/` written into it.
- Add the engine to the scoreboard report and the benchmarks.

### B10. Papers and release
- The docs, and `third-party.json` rows for `SlicerKitPrusa` and PrusaCore.
- Prusa Research's rules for using its name: SlicerKit's `docs/design/upstream.md` says to check them before publishing (Alex).
- The SlicerKit release that adds `SlicerKitPrusa` waits for Alex's OK (gate G2).

## 6. Part C: the app
Small, and only after the SlicerKit release. [h3ckman/forge-ios#481](https://github.com/h3ckman/forge-ios/issues/481) comes first (section 3).
- **The engine:** add it in `App/Sources/Slicing/SlicerEngines.swift`, with a size line in `tools/app-size/config.json`.
- **Where the app names Orca today:** the Licenses screens (`LicenseCatalog.swift`, `LicenseGroup.swift`, `SettingsLicensesView.swift`), the problem report (`ProblemReports.swift`), and three test files (`LicensesTests.swift`, `ProblemReportsTests.swift`, `EngineSmokeTests.swift`).
- **One trap:** the test `everythingAPackageShipsHasANotice` fails as soon as the app takes a SlicerKit release that has an engine the app doesn't link. Link it in the same change, or add its name to that test's list.
- **A label:** until 3.0 is stable, the app says that this slicer is a beta.
- **Pictures:** the app asks the slicer for none today, so the CORE One's screen would have nothing to show. [h3ckman/forge-ios#485](https://github.com/h3ckman/forge-ios/issues/485) fixes that for both engines.
- **Choosing the slicer** on the plate is Phase 2c on the [roadmap](../roadmap.md), with its own design.

**Done when** the same STL is sliced by both engines on an iPhone and an iPad, and each result says which slicer made it.

## 7. Not in this plan
- PrusaSlicer 2.9, its desktop app, and resin printers.
- Reading STEP, OBJ and 3MF files in the engine.
- Binary G-code. The desktop app writes it for the CORE One, and Prusa measured [files about 70% smaller](https://github.com/prusa3d/Prusa-Firmware-Buddy/releases/tag/v5.1.0). It can come later.
- Filament changers (MMU) and the CORE One INDX's several tools.
- Sending to a Prusa over the network. That's the PrusaLink connector, [h3ckman/forge-ios#23](https://github.com/h3ckman/forge-ios/issues/23).
- The Ender-3 Pro's profile (section 3), Android and the web.
- Offering changes to PrusaSlicer. Alex decides that, after G2.
- Our Claude Code kit in PrusaCore. That's a change to the kit itself.

## 8. Costs and risks
| Risk | What we do about it |
|---|---|
| OpenVDB, libassert or the profile sources don't build for iOS | Step A1 tries them first, before anything is committed |
| 3.0 changes before it's stable | One fixed commit per release, every edit behind an option, and a move only when there's a reason |
| 3.0's beta slices something wrong | The comparison (B6) shows where we differ from Prusa's app, not where Prusa's app is wrong. The app labels it a beta until 3.0 is stable |
| Disk: about 8 GB for the build, on a Mac that needs 20 GB free | The engineer checks before each build |
| The app grows. OrcaCore's archives are about 70 MB each | B7 measures it before the app takes the engine |

**How long:** no estimate before step A1. For comparison, OrcaCore's first iOS build was committed in a day (2026-12-10), and its releases had settled by 2026-12-12. This one has more libraries and more to cut away.

## 9. How we'll know it's done
- [ ] PrusaCore has a release with an archive for each platform, its checksum and every license.
- [ ] `SlicerKitPrusa` passes SlicerKit's conformance kit.
- [ ] Its G-code matches PrusaSlicer 3.0.0-beta1's on the same cases, apart from the differences written down.
- [ ] A plate printed one object at a time is refused when it has more than one, with a clear message.
- [ ] A failed internal check fails the job, and the app stays open.
- [ ] One app slices with both engines, and each framework exports only its own entry point.
- [ ] Alex has printed a part on the CORE One from a file this engine made.

## 10. Steps, in order
| # | Step | Who | Issue | State |
|---|---|---|---|---|
| 1 | The five decisions in section 2 | Alex | [h3ckman/SlicerKit#132](https://github.com/h3ckman/SlicerKit/issues/132) | waiting |
| 2 | B0: SlicerKit's papers | Claude | the same | not started |
| 3 | PrusaCore's settings (section 2) | Alex | the same | not started |
| 4 | A0–A1: the risky parts | Engineer · PrusaCore | opened in PrusaCore when it starts | not started |
| 5 | A2–A10: the core and its release | Engineer · PrusaCore | the same | not started |
| 6 | B1–B7: the engine | Engineer · Prusa engine | SlicerKit#132 | not started |
| 7 | B8: a real iPhone and the CORE One | Alex | SlicerKit#132 | not started |
| 8 | B9–B10: GitHub's builds, papers, release | Engineer · Prusa engine; Alex's OK for the release | SlicerKit#132 | not started |
| 9 | Part C: the app | an engineer in forge-ios | opened there when it starts | not started |

Steps 5 and 6 overlap: once the Mac build of step A7 works, the engine can be written against the fork's folder.

## 11. What decision 4 downloads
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
| **Prusa's Mac app** | 3.0.0-beta1 | [prusa3d/PrusaSlicer](https://github.com/prusa3d/PrusaSlicer/releases/tag/version_3.0.0-beta1), `PrusaSlicer-3.0.0-beta1.dmg` | 144.9 MB |
