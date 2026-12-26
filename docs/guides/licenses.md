# Third-party licenses: one list per repo

_The license list decision ([D-73](../decisions/D-73-one-license-list-per-repo.md)): every Forge repo keeps one checked list of the third-party things it uses, and the kit checks it. Which licenses may sit where is still the license boundaries decision's ([D-23](../decisions/D-23-license-boundaries.md)). The plan, with the reasons and the risks: [`plans/licenses.md`](../plans/licenses.md). This page links each repo's list and notices; it never copies a row._

## How the lists work
- **One file per repo,** `third-party.json` at its root: one row per third-party thing the repo uses (a crate, a Swift package, a binary, vendored code, a font, a model, data, a tool), with its version, its SPDX license expression, what it's for (`shipped`, `downloaded`, `build`, `test` or `ci`), the products that carry it, and where it and its license text sit. Family packages a repo pins (forge-ios's SlicerKit and Sampo3D) are `includes`, linking that repo's list or notice at the pinned tag.
- **The format** is [`spec/third-party.schema.json`](../../spec/third-party.schema.json), version 1, with an example in [`spec/examples/third-party.json`](../../spec/examples/third-party.json). A reader accepts older versions; a change is additive, and a breaking one is version 2 with a migration.
- **Notices are rendered from the list.** A `NOTICE.md` keeps its prose; each product's table sits between `<!-- third-party:begin <product> -->` and `<!-- third-party:end -->`, written by `licenses.py notices --write`. Change the list, then render; never edit the table.
- **A license claim names its row.** The app's Licenses screen, the store text and the decisions point at a row (D-23's later updates link the row instead of restating a license).

## The check
`licenses`, a kit check (`tools/docs/checks/licenses.py`, copied into each repo as `scripts/docs-check/checks/licenses.py` by a kit release), runs in `scripts/check.sh` with the fast checks and whenever the `kit` check runs, so each repo's CI runs it with no workflow change. It reads the files git tracks, needs only `python3` (it fails without it, never skips), and fails when:
1. the list doesn't parse, has a version the kit doesn't know, a missing or unknown field, an id twice, or a license expression that doesn't parse or names an id outside the kit's table (`tools/docs/checks/license_table.py`);
2. something has no row: a folder directly under any `third_party/`, a crate with a source in any `Cargo.lock`, a pin in any `Package.resolved`, or a `binaryTarget` with a `url:` in any `Package.swift`;
3. a row points at nothing: its `path`, `licenseFile` or `lock` isn't there, or its crate or package isn't in its lock at that version;
4. a row's license file holds a license its expression doesn't name, or none the kit's table knows ("unknown license text");
5. a notice's generated block differs from what the list renders, or a product's notice has no block;
6. an include's version differs from its pin.

**The gentle start:** until Kit 2.0.0, a repo without `third-party.json` gets every missing row as a `warn  licenses` line and a count ("would fail: …; required from kit 2.0.0"), never a skip. From Kit 2.0.0 a missing list fails wherever the check finds anything third-party.

**The kit's table** names each SPDX id the family uses and the phrases that identify its text. It names a license; it doesn't allow one. A new id is a kit PR, checked against D-23 there.

Run it: `scripts/check.sh --only licenses` (forge: `./tools/claude/check.sh --only licenses`), or the script itself, `python3 scripts/docs-check/checks/licenses.py`.

## The crate script
In a repo with a Cargo workspace, the crate rows come from cargo, not by hand:
- `python3 scripts/docs-check/checks/licenses.py crates --write --in <product>` writes a row for every locked crate from `cargo metadata --locked`, keeping hand-written rows and each shipped crate's products. A crate reached through normal dependencies is `shipped`, through a build dependency `build`, through a dev dependency `test`.
- `crates --verify`, in the repo's Rust CI job, fails when a crate row's license differs from the one cargo reports, or a locked crate has no row.

Both need `cargo` and fail without it. `--lock <path>` limits them to one workspace.

## The lists
At each repo's `main`. A repo with no list yet gets warnings from the check until Kit 2.0.0.

| Repo | List | Notices |
|---|---|---|
| forge | [`third-party.json`](../../third-party.json) (CI tools) | [`design/brand/NOTICE.md`](../../design/brand/NOTICE.md) |
| sampo-3d | [`third-party.json`](https://github.com/h3ckman/sampo-3d/blob/main/third-party.json) | [`rust/NOTICE.md`](https://github.com/h3ckman/sampo-3d/blob/main/rust/NOTICE.md), [`third_party/fonts/README.md`](https://github.com/h3ckman/sampo-3d/blob/main/third_party/fonts/README.md) |
| SlicerKit | [`third-party.json`](https://github.com/h3ckman/SlicerKit/blob/main/third-party.json) | [`engines/orca/NOTICE.md`](https://github.com/h3ckman/SlicerKit/blob/main/engines/orca/NOTICE.md), [`engines/native/NOTICE.md`](https://github.com/h3ckman/SlicerKit/blob/main/engines/native/NOTICE.md) |
| forge-ios | [`third-party.json`](https://github.com/h3ckman/forge-ios/blob/main/third-party.json) | [`third_party/llama.cpp/`](https://github.com/h3ckman/forge-ios/tree/main/third_party/llama.cpp), [`Packages/ForgeLocalModel/Sources/ForgeLocalModel/Notices/`](https://github.com/h3ckman/forge-ios/tree/main/Packages/ForgeLocalModel/Sources/ForgeLocalModel/Notices) |
| forge-android | none needed: nothing third-party | none |
| OrcaCore | none: SlicerKit's Orca engine package lists what its engine ships | upstream's own layout |
