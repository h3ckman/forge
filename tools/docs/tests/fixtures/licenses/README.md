# The licenses check's fixtures

Test data for `tools/docs/checks/licenses.py` ([`test_licenses.py`](../../test_licenses.py)) and for the comparison with the list's schema in `tools/spec/check.py`.

## `lists/`
`third-party.json` files: every file in `good/` passes both the schema (`spec/third-party.schema.json`) and the check's list rules, and every file in `bad/` fails both. `tools/spec/check.py` runs each through both and fails when the verdicts differ, so the schema and the check can't drift. Mistakes only the check can see (two rows with one id, a license id outside the kit's table, a crate id that doesn't match its name and version) are tested in `test_licenses.py`, not here.

## `texts/`
License files from the family's repos, copied on 2026-12-23 so the matcher is tested on real texts. Each is named `<repo>--<path>` (with `/` as `--` and `third_party/` dropped, so forge's own check doesn't read them as vendored folders), from that repo's `origin/main`:

| Repo | Commit |
|---|---|
| sampo-3d | `89677ccb953ed75c3af6d9257e76d52de76092e2` |
| SlicerKit | `066493ad22442415ad32de8c70f2e58d3f027e0e` |
| forge-ios | `d5bbb35dc3d2a0309b35e43f91d33fed82e55926` |

The license each one holds, as the file that lists it says (the expected verdicts in `test_licenses.py`):
- sampo-3d's fonts: `third_party/fonts/README.md`, the table "The files" (Inter and JetBrains Mono OFL-1.1, Roboto Slab and Yellowtail Apache-2.0).
- SlicerKit's OrcaSlicer source notices: `engines/orca/NOTICE.md`, the table of libraries in OrcaSlicer's sources; the engine packages' `LICENSE`, its line 7 (AGPL-3.0).
- forge-ios: the Meter fixtures' `LICENSE` (BSD-3-Clause, its own first line), `third_party/llama.cpp/LICENSE` and its copy in `Notices/` (MIT, their first line), `Notices/Qwen3.5.txt` (Apache-2.0, its title).
- Each repo's own `LICENSE` and forge-ios's `Packages/PrinterKit/LICENSE`: their titles (MPL-2.0, or AGPL-3.0 for forge-ios).

Two are derived, to test the pairs the plan's risk table names (`docs/plans/licenses.md`, section 6):
- `derived--mit-0-from-llama.cpp.txt`: llama.cpp's MIT text with its condition removed and its title changed, which is MIT No Attribution's shape.
- `derived--bsd-2-clause-from-meter.txt`: the Meter BSD-3-Clause text without its third clause.

Two are crates' own license files, copied on 2026-12-24 from the cargo registry, to tell apart a pair whose grants are nearly the same: `crate--adler2-2.0.1--LICENSE-0BSD` (0BSD, its file name and `Cargo.toml`) and `crate--libloading-0.8.9--LICENSE` (ISC, its `Cargo.toml`). Both crates are in sampo-3d's `rust/Cargo.lock`, and the ISC one in its `rust/NOTICE.md`. Each is named `crate--<name>-<version>--<file>`.

## `crates/`
A Cargo workspace's lock and its `cargo metadata --locked --format-version 1` output, recorded on 2026-12-23 with cargo 1.100.1 from a throwaway workspace: one member, `app`, with `itoa` (normal), `cc` (build, which pulls in `find-msvc-tools` and `shlex`) and `memchr` (dev). Local paths are replaced by `/work` and `/home/user`. `cargo-lock.toml` is the lock; the tests copy it to `Cargo.lock` in a throwaway repo.
