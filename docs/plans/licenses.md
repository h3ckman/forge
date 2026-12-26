# Plan: one checked license list per repo ([h3ckman/forge#346](https://github.com/h3ckman/forge/issues/346))

**Status:** accepted (Alex, 2026-12-23: "Approved:"): option A, gentle in Kit 1.6.0, strict in Kit 2.0.0; decided in the one checked license list decision ([D-73](../decisions/D-73-one-license-list-per-repo.md)). Steps 1 to 5 are done; the strict check is left · **Updated:** 2026-12-26

**Goal:** every Forge repo keeps one machine-readable list of the third-party things it ships, and a kit check fails when something lands without a row or a row's license disagrees with the file that states it. The app's Licenses screen and the App Store text are read from those lists or checked against them, so no license claim is typed from memory again. The license boundaries decision ([D-23](../decisions/D-23-license-boundaries.md)) stays the policy.

## 1. The question
Two wrong license claims reached Alex on 2026-12-22, both typed from memory or a summary ([h3ckman/forge#346](https://github.com/h3ckman/forge/issues/346)):
1. "Every bundled font is OFL-1.1", relayed into [h3ckman/forge-ios#418](https://github.com/h3ckman/forge-ios/issues/418) and the store's content-rights paragraph. sampo-3d's font table says otherwise: Roboto Slab Bold and Yellowtail are Apache-2.0 (sampo-3d `third_party/fonts/README.md`, the rows `yellowtail` and `roboto-slab-bold`, at `origin/main` `a102148d21d895025b81357a22c051c3e81bd8da`).
2. The store paragraph claimed Settings › Licenses credits OrcaSlicer, when the screen had no such row. [h3ckman/forge-ios#419](https://github.com/h3ckman/forge-ios/pull/419) fixed both, and now derives the fonts' line from the fonts themselves.

The ask is points 1 to 4 of the issue:
1. one machine-readable source per repo (name, version, SPDX license, path), grown from the lists that exist;
2. the Licenses screen and the store text derived from those lists, or checked against them;
3. a kit check that fails when a third-party file, crate or package lands without a row, or a row's license differs from the file's own `LICENSE`;
4. a forge index page that links each repo's list without copying it.

**Constraints:**
- **Contract first, versioned** (the kit's `engineering.md`, "Contract first" and "Version what's saved or sent"): the list has a JSON Schema, a valid example and a version.
- **One fact, one place:** the forge index links; it doesn't copy.
- **The kit's release rule** (the kit releases decision, [D-66](../decisions/D-66-kit-releases-pinned-in-every-repo.md); `tools/claude/CHANGELOG.md` line 5): a check that fails docs or files that passed makes a release major.
- **No weakened checks** (the Kit 1.6 wave's rule): a check that skips because its tool is missing counts as weakened, so the check installs its pinned tool or fails.
- **Each repo's list stays in that repo;** the kit only checks it. The engines' `NOTICE.md` files stay: D-23 (its "Hard constraints" echo in forge `AGENTS.md`) needs them for the in-app Licenses screen.
- **The door to selling stays open** (the commercial path decision, [D-38](../decisions/D-38-a-commercial-path-for-the-apps.md)): nothing here ties a store build to a copyleft tool or rules out a paid build.

## 2. What exists today
Read at each repo's `origin/main` on 2026-12-23 (SlicerKit `066493ad22442415ad32de8c70f2e58d3f027e0e`, sampo-3d `a102148d21d895025b81357a22c051c3e81bd8da`, forge-ios `3490f613d2beb1b56e7999fd629d6239b1752fb2`; OrcaCore at `origin/core/v2.5.4`).

| Repo | Lists it has | Shape | Kept by |
|---|---|---|---|
| SlicerKit | `engines/orca/NOTICE.md` (12 libraries in OrcaSlicer's sources, each with a license and where its text is; the texts in `engines/orca/licenses/*.txt`); `engines/native/NOTICE.md` (the native engine's crates, versions and licenses, grouped) | Markdown tables | Hand; the native one says binaries "must carry their licence texts (a packaging step, generated from `cargo metadata`)" |
| sampo-3d | `rust/NOTICE.md` (229 lines, 177 crate rows of "name vX.Y.Z \| license", in sections per crate group); `third_party/fonts/README.md` (19 fonts: id, file, source, license, reserved name, bytes, SHA-256) | Markdown tables | Hand-run `cargo tree … --format '{p} {l}'` commands written above each table; the fonts' hashes are checked by `sampo3d-text`'s tests (the README's last line) |
| forge-ios | `third_party/llama.cpp/` (`LICENSE`, `README.md`, `VERSION`); `Packages/ForgeLocalModel/Sources/ForgeLocalModel/Notices/` (`llama.cpp.txt`, `Qwen3.5.txt`, read by `Notices.swift`); `Packages/README.md` (each package's own license); the Meter fixtures' `LICENSE` under `Packages/Diagnostics/Tests/…/third_party/meter/` | Files and a Markdown table | Hand |
| forge-ios, the screen | `App/Sources/Settings/SettingsLicensesView.swift`: llama.cpp and the model from `ThirdPartyNotice.localModel` (lines 9–21), OrcaSlicer and SlicerKit as links at the pinned release (lines 28–29), Sampo3D's `LICENSE` at `main` (line 36), the fonts' line read from `Generators.fonts` (line 46), Meter (line 52) | Swift, typed | `App/Tests/LicensesTests.swift` checks only that `SlicerKitRelease.version` equals the SlicerKit pin in `Package.resolved` |
| forge-ios, the store | `docs/store/listing.md` line 30, the content-rights paragraph | Prose | `tools/store/check_listing.py` checks lengths and the privacy page, not licenses |
| forge | `design/brand/NOTICE.md` (no third-party assets); `catalog/originals/LICENSE.md`; D-23's dated updates (a running log of checked dependencies) | Markdown | Hand |
| forge-business | `docs/pitch/NOTICE.md`, written by `tools/pitch/build.py` from `docs/pitch/images.json`; forge's `tools/pitch/check.py` fails on an image the sources use that `images.json` doesn't list (lines 19, 154–172) | JSON list, generated page, a check | The pitch kit: the pattern this plan grows |
| forge-android | Nothing third-party: `LICENSE`, docs and scripts only | — | — |
| OrcaCore | OrcaSlicer's own `LICENSE.txt` and the license files in `deps_src/*/` | Upstream's layout | Upstream; SlicerKit's `engines/orca/NOTICE.md` lists what the engine ships |

**Found while reading** (reported, not fixed here):
- D-23's update of 2026-12-11 points at SlicerKit `gpu/NOTICE.md`, which isn't there: `gpu/` moved to ViewportKit, now sampo-3d, in [h3ckman/SlicerKit@8bd0355](https://github.com/h3ckman/SlicerKit/commit/8bd035566ee8d59eb298a8bba540f8b859a8d90a); its crates are in sampo-3d `rust/NOTICE.md`, "The renderer (spike)".
- The Licenses screen's Sampo3D row links sampo-3d's `LICENSE` at `main` (`SettingsLicensesView.swift` line 36), not its `rust/NOTICE.md` at the pinned `0.7.0` (`Package.resolved`). The app ships the 177 crates that notice lists, UniFFI (MPL-2.0) and a fork of wgpu among them, with no row on the screen. [h3ckman/forge-ios#419](https://github.com/h3ckman/forge-ios/pull/419) named the `main` links as out of scope.
- The binary llama.cpp XCFramework is a remote `binaryTarget` in `Packages/ForgeLocalModel/Package.swift` (lines 25–28), so it never appears in `Package.resolved`: a check reading only lockfiles would miss it.
- The brief's paths that moved: the screen is `App/Sources/Settings/SettingsLicensesView.swift`, not `App/Sources/AI/LicensesView.swift`; ForgeLocalModel does carry notices (`Sources/ForgeLocalModel/Notices/`).

## 3. Formats we could reuse
Read on 2026-12-23 by a researcher, from each project's own docs:
- **CycloneDX 1.7** (2025-10-21, also ECMA-424; <https://cyclonedx.org/specification/overview/>): a component needs only `type` and `name`, and can carry `version`, `licenses[]` (an SPDX `id` or a full `expression`), `evidence.occurrences[].location` (a path) and free `properties` (<https://cyclonedx.org/docs/1.7/json/>). Its JSON Schema is published (<https://github.com/CycloneDX/specification/blob/master/schema/bom-1.7.schema.json>) and references a separate `spdx.schema.json`. A Rust generator exists, cargo-cyclonedx (<https://github.com/CycloneDX/cyclonedx-rust-cargo>), whose README doesn't say whether licenses come through.
- **SPDX 2.3 and 3.0.1:** a 2.3 package needs a name, an id and a download location; no package field points at a license file, and a file entry needs a SHA-1 (<https://spdx.github.io/spdx-spec/v2.3.1/package-information/>, <https://spdx.github.io/spdx-spec/v2.3.1/file-information/>). 3.0.1 is a JSON-LD graph whose full validation needs the model and its SHACL rules (<https://spdx.github.io/spdx-spec/v3.0.1/serializations/>). Heavy to write by hand.
- **REUSE 3.3** (<https://reuse.software/spec-3.3/>): license per file, with no component name or version; `reuse lint` checks that declarations and `LICENSES/` agree, not that a text matches its id (<https://reuse.readthedocs.io/en/stable/man/reuse-lint.html>) (the tool: <https://codeberg.org/fsfe/reuse-tool>).
- **Rust:** cargo-about writes a JSON or templated list with each license's text and fails on a license outside its accepted list (<https://embarkstudios.github.io/cargo-about/cli/generate/output.html>); cargo-deny fails on licenses outside an allow list and says it doesn't check a crate's `Cargo.toml` license against its `LICENSE` files (<https://embarkstudios.github.io/cargo-deny/checks/licenses/index.html>).
- **Swift:** `Package.resolved` holds pins (identity, location, version or revision) and no license; a remote `binaryTarget` isn't in it at all (forge-ios's llama.cpp, above). LicensePlist (<https://github.com/mono0926/LicensePlist>) and swift-package-list (<https://github.com/FelixHerrmann/swift-package-list>) build lists from it, the first calling GitHub's API unless `--sandbox-mode`.
- **Reading a license file offline:** licensee (a Ruby tool; <https://github.com/licensee/licensee>) compares a file with a named license, but knows only choosealicense.com's licenses, and whether OFL-1.1, Zlib or BSL-1.0 are among them isn't stated (<https://github.com/licensee/licensee/blob/main/docs/what-we-look-at.md>). ClearlyDefined is a hosted service, not a local scan.

**What none of them does:** list vendored fonts, prebuilt XCFrameworks, downloaded model files or test data without hand-written entries. Those are half of what went wrong on 2026-12-22, so hand-written rows are needed whichever format we pick.

## 4. Options

### Option A: our own small list, `third-party.json`, checked by the kit (chosen)
**How it works:** each repo keeps `third-party.json` at its root: format version 1, one row per third-party thing, with typed fields (below, section 5). The format's JSON Schema and an example live in forge `spec/`, like the other shared contracts, and forge's spec check validates the example. The check is Python with the standard library only, beside the docs check in `tools/docs/` (already copied into every repo as `scripts/docs-check/` by each kit release, D-66), so it runs offline in every repo with nothing to install. Crate rows are written by a kit script from `cargo metadata`, as sampo-3d's hand-run `cargo tree` commands do today (`rust/NOTICE.md`, above each table); fonts, vendored code, binaries, models and test data are rows written by hand. The tables in today's `NOTICE.md` files become blocks rendered from the list between markers, with their prose kept, and the check fails when a block differs from its render: the pattern forge-business's pitch kit already uses (`docs/pitch/images.json`, `NOTICE.md` written by `tools/pitch/build.py`, unlisted images failed by forge's `tools/pitch/check.py`).
- **Costs:** forge, about two days for one engineer: the schema and example, the check and its tests, the crate script, the index page, a changelog line. sampo-3d, about half a day (267 locked crates, 19 fonts; much of it generated). SlicerKit, about half a day (OrcaSlicer, its 12 source-notice libraries, 76 locked crates for the native engine). forge-ios, about a day in Manager · Forge's lane (a handful of rows, the screen and the store check). forge-android and forge-business, nothing until they ship something.
- **Risk:** a format of our own to keep; a license-text matcher of our own (section 6).
- **Rules out:** nothing. Every field maps onto CycloneDX 1.7 (name, version, `licenses[].expression`, `evidence.occurrences[].location`, the rest as `properties`), so a standard bill of materials can be exported when a store, a printer maker or a buyer asks for one (D-38).
- **Decisions:** adds one; changes one bullet of the license boundaries decision (D-23) (section 7); the kit releases decision's (D-66) checks gain one.
- **Release:** with the gentle start below, Kit 1.6.0 stays minor; it turns strict in Kit 2.0.0.

### Option B: a CycloneDX 1.7 bill of materials per repo
**How it works:** each repo keeps `third-party.cdx.json`, a CycloneDX 1.7 BOM. Crates come from cargo-cyclonedx, everything else is hand-written components, and Forge's own facts (which product, shipped or test, where the license text is) go in `properties` as name and value strings. The check validates the file against CycloneDX's published schema, then runs the same coverage and license-file rules as option A.
- **Costs:** as option A, plus: the schema check needs `jsonschema` (or another validator) installed and pinned in every repo's check, locally and on CI, since the standard library can't validate a schema that size; the 1.7 schema and its `spdx.schema.json` are vendored into the kit and moved with each CycloneDX version. Forge's fields are untyped strings in `properties`, which the kit's "Types carry meaning" rule argues against. About a day more in forge, and each hand-written row is longer.
- **Risk:** cargo-cyclonedx's license output is unconfirmed; the spec moves (1.6 to 1.7 within a year); a missing `jsonschema` must fail, never skip, so every session's Mac and every runner needs it.
- **Rules out:** nothing; it's the standard.
- **Release:** as option A.

### Option C: keep the Markdown tables as the source, in one fixed shape
**How it works:** every `NOTICE.md` and the fonts' README keep their tables, rewritten to one column order (name, version, license, path, use), with a format version in a comment. The check parses the tables and runs the same coverage and license-file rules.
- **Costs:** the least: about a day in forge, an hour or two per repo to reorder columns.
- **Risk:** parsing Markdown is brittle (a split cell, a link in a name, a merged row); the app can't read the tables, so the Licenses screen and store text are only ever checked, never derived; the "schema" describes parsed rows, not a file, which is a weak contract.
- **Rules out:** deriving the screen from the list, and a clean export to a standard format.
- **Release:** as option A.

| | A: `third-party.json` | B: CycloneDX 1.7 | C: Markdown tables |
|---|---|---|---|
| Forge work | about 2 days | about 3 days | about 1 day |
| New tool in every repo | none (Python standard library) | a pinned schema validator | none |
| The app can read it | yes | yes | no |
| Typed fields | yes | Forge's facts as strings | no |
| A standard export later | a mapping | already standard | a rewrite |
| Kit 1.6.0 minor | yes, gently | yes, gently | yes, gently |

## 5. The interfaces (option A; B and C carry the same facts)

### The list: `third-party.json` at each repo's root
At the root because the third-party things in a repo sit in several folders (`rust/`, `third_party/`, `Packages/`, `engines/`), and the root is where a repo's `LICENSE` is.

| Field | Type | Required | What |
|---|---|---|---|
| `version` | integer | yes | The format's version, `1`. A reader accepts older versions; a change is additive, and a breaking one is version 2 with a migration |
| `repo` | string | yes | `owner/name` |
| `products` | object | yes | What the repo ships, by id (`"SlicerKitOrca"`, `"Sampo3DFFI"`, `"app"`): a `description` and, where one exists, the `notice` file whose generated block lists that product's rows |
| `components` | array of rows | yes | One row per third-party thing, below |
| `includes` | array | no | Family packages this repo pins (forge-ios's SlicerKit and Sampo3D): `name`, `version`, `pin` (the lockfile that pins it) and `list` (that repo's `third-party.json` at that tag) or, for a tag older than the lists, its `notice` |

A row:
| Field | Type | Required | What |
|---|---|---|---|
| `id` | string | yes | Unique in the file: `crate:<name>@<version>` for crates, a kebab-case name otherwise |
| `name`, `version` | string | yes | As upstream names them; a version is a release, a tag or a commit |
| `license` | string | yes | An SPDX license expression (`MIT OR Apache-2.0`, `Apache-2.0 WITH LLVM-exception`), every id in the kit's table |
| `kind` | enum | yes | `crate`, `swift-package`, `binary`, `code` (vendored source), `font`, `model`, `data`, `tool` |
| `use` | enum | yes | `shipped` (in something people get), `downloaded` (fetched by the app when asked), `build`, `test`, `ci` |
| `in` | array of product ids | when `shipped` or `downloaded` | Which products carry it |
| `path` | string | for `code`, `font`, `data` and in-repo `binary` | Where it sits in the repo |
| `licenseFile` | string | when the text is in the repo | The repo path of its license text |
| `lock` | string | for `crate` and `swift-package` | The lockfile that pins it |
| `source` | string | yes | Where it comes from: a URL, with the commit or tag |
| `notes` | string | no | What a person needs: a Reserved Font Name, "subset", "never in git" |

An example, two rows from sampo-3d as it is on 2026-12-23 (the font from `third_party/fonts/README.md`'s `roboto-slab-bold` row, the crate from `rust/NOTICE.md`'s `uniffi v0.33.0` row):

```json
{
  "version": 1,
  "repo": "h3ckman/sampo-3d",
  "products": {
    "Sampo3DFFI": { "description": "The Rust library, shipped as Sampo3DFFI.xcframework", "notice": "rust/NOTICE.md" }
  },
  "components": [
    {
      "id": "roboto-slab-bold", "name": "Roboto Slab", "version": "google/fonts@ba5b6e57f9ba58c967fbe54dafb5eaa12fcc77c9",
      "license": "Apache-2.0", "kind": "font", "use": "shipped", "in": ["Sampo3DFFI"],
      "path": "third_party/fonts/roboto-slab/RobotoSlab-Bold.ttf", "licenseFile": "third_party/fonts/roboto-slab/LICENSE.txt",
      "source": "https://github.com/google/fonts/tree/ba5b6e57f9ba58c967fbe54dafb5eaa12fcc77c9/apache/robotoslab",
      "notes": "Instanced at wght=700 and subset"
    },
    {
      "id": "crate:uniffi@0.33.0", "name": "uniffi", "version": "0.33.0",
      "license": "MPL-2.0", "kind": "crate", "use": "shipped", "in": ["Sampo3DFFI"],
      "lock": "rust/Cargo.lock", "source": "https://crates.io/crates/uniffi/0.33.0"
    }
  ]
}
```

The schema goes in forge as `spec/third-party.schema.json` with `spec/examples/third-party.json`, so forge's spec check (`tools/spec/check.py`) validates the example. Its rows are strict (`additionalProperties: false`), so a misspelt field fails. The kit check can't use `jsonschema` (it isn't in Python's standard library), so it checks the same rules in code; forge's tests run every fixture, good and bad, through both and require the same verdict, so the schema and the check can't drift apart.

### The check: `licenses`, a new kit check
It runs in `scripts/check.sh` with the fast checks (with `--staged` too: it reads files only). It reports under its own name, `licenses`, and also runs whenever the `kit` check is asked for (Alex, 2026-12-23), so each repo's Linux CI, which already runs `scripts/check.sh --only docs,kit` (the kit releases decision, D-66), runs it with no workflow change; a repo that has to edit a workflow would make the release major (`tools/claude/CHANGELOG.md` line 5). `--only licenses` runs it alone. It reads tracked files only (`git ls-files`), so build output and worktrees under `.claude/worktrees/` never count. It needs only `python3`, which the docs check already needs; if `python3` is missing it fails, never skips. It fails when:
1. **The list is wrong:** it doesn't parse; its `version` isn't one the kit knows; a required field is missing, a field is unknown, or two rows share an id; a license expression doesn't parse or names an id outside the kit's table.
2. **Something has no row:** a folder directly under any `third_party/` with no row whose `path` is that folder or inside it (sampo-3d's `third_party/fonts/` is covered by its font rows); a `[[package]]` in any `Cargo.lock` with a `source` (crates.io or git: not the repo's own crates) without a row of that name and version; a pin in any `Package.resolved` without a row or an `includes` entry; a `binaryTarget` with a `url:` in any `Package.swift` without a row whose `source` is that URL.
3. **A row points at nothing:** its `path`, `licenseFile` or `lock` isn't there, or its crate isn't in its lock at that version.
4. **A license text disagrees with its row:** the kit's table recognizes the text of a row's `licenseFile` as a license its expression doesn't name, or recognizes no license in it ("unknown license text: add it to the kit's table, in a kit PR checked against D-23").
5. **A generated block differs:** a `NOTICE.md` block between `<!-- third-party:begin <product> -->` and `<!-- third-party:end -->` isn't what the list renders for that product.
6. **An include is off its pin:** an `includes` version differs from the pin in its `pin` file.

**The check doesn't enforce the policy:** an id in the kit's table passes in any repo, so an AGPL row in an MPL-2.0 package isn't caught here; D-23 stays the policy, applied when a row is added and reviewed.

**The kit's license table** holds, for each SPDX id the family uses, its name and the phrases that identify its text (the opening lines of the Apache-2.0, MPL-2.0, AGPL-3.0, OFL-1.1, BSL-1.0 texts; MIT's and Zlib's permission sentences; BSD-3-Clause's third clause). It starts with the ids in today's lists and D-23. A new id is a kit PR, which is when it's checked against D-23. The tests run the matcher on every license file in the family's repos as fixtures.

**Not in the check, but in each Rust repo's CI:** the crate script (`licenses.py crates --verify`) compares each crate row's license with the `license` field cargo reports for that version (`cargo metadata --locked`), in the Rust CI job, where the pinned toolchain and the fetched crates already are. Without `cargo` it fails. `--write` regenerates the crate rows and keeps the hand-written ones; it sets `use` from the dependency kind (normal, build, dev), as sampo-3d's `cargo tree -e normal` commands do today.

### The gentle start, and when it turns strict
- **Kit 1.6.0 (minor):** in a repo with `third-party.json`, every rule fails. In a repo without one, the check still runs, against an empty list, and prints each missing row as a `warn  licenses` line with a count ("would fail: 267 crates, 19 fonts; required from kit 2.0.0"). It never prints `skip`, so nobody can read it as passing.
- **Kit 2.0.0 (major):** a repo without `third-party.json` fails when it has anything rule 2 would list. forge-android and forge-business, which ship nothing third-party today, pass with no list.
- **When:** Kit 2.0.0 is cut once sampo-3d, SlicerKit, forge-ios and forge have lists, and before the first external TestFlight build, the bar [h3ckman/forge-ios#418](https://github.com/h3ckman/forge-ios/issues/418) sets for the notices. One tracking issue holds that checklist, opened with Kit 1.6.0.

### The Licenses screen and the store text (point 2; forge-ios's lane)
- **The screen reads the list.** forge-ios's `third-party.json` (llama.cpp, the Qwen model as `downloaded`, the Meter fixtures as `test`, SlicerKit and Sampo3D as `includes`) is bundled with the app, and `SettingsLicensesView` builds its rows from it: its own rows with their texts (as `ThirdPartyNotice` does today), each include as a link to that repo's list or notice at the pinned tag. The hard-coded rows go (one way to do a thing).
- **`LicensesTests` generalizes:** every `includes` version equals its pin in `Package.resolved`. It replaces today's SlicerKit-only test.
- **The store text is checked, not generated:** `tools/store/check_listing.py` fails when the content-rights paragraph names a license, or says something is credited in Settings › Licenses, that no row backs. The paragraph's claims are marked by row id in a small table under it in `docs/store/listing.md`, so the checker needn't parse prose. Included repos' lists are read from the resolved package checkouts; if they aren't resolved, it fails.
- **When SlicerKit and Sampo3D ship their lists as package resources** (SlicerKit asks for the Orca notice as a resource in [h3ckman/SlicerKit#117](https://github.com/h3ckman/SlicerKit/issues/117)), the screen shows their rows in the app instead of linking.

### The forge index page (point 4)
`docs/guides/licenses.md`: how the lists work, the schema, the check and the crate script, then one row per repo linking its `third-party.json` and its `NOTICE.md` files at `main`. No component rows are copied. D-23 links it, and the docs map lists it.

## 6. What could go wrong, and how we'd find out early
| Risk | How we'd find out | What we'd do |
|---|---|---|
| The license matcher misreads a text (MIT and MIT-0, BSD-2 and BSD-3, an Apache `NOTICE` mistaken for a license) | Its tests run on every license file in the family as fixtures, before the check ships; in the gentle start each repo's first run shows its verdicts | Tighten the phrases; a text it can't place fails loudly, never passes |
| Generated crate rows go stale | Rule 2 fails offline on any lock change without a row, in `--staged` too | Run `licenses.py crates --write` |
| A prebuilt archive hides what's inside (OrcaCore's engine framework, the llama.cpp XCFramework, `Sampo3DFFI.xcframework`) | The check sees the archive's row, not its contents | Rows for what's inside come from the archive's own sources (SlicerKit's `engines/orca/NOTICE.md` from OrcaCore's `Licenses/`); a packaging step that reads the archive is a follow-up |
| The gentle start never ends | Every run in a repo without a list prints `warn  licenses` lines; the tracking issue holds the 2.0.0 checklist | Kit 2.0.0 before the first external TestFlight build |
| Lists bloat with build and test rows | sampo-3d's lock has 267 packages; the screen would drown | `use` keeps the screen to `shipped` and `downloaded`; build, test and CI rows stay for D-23's checks |
| An include's tag predates the lists (SlicerKit 0.5.0, Sampo3D 0.7.0) | Rule 6 and the screen need something at the tag | An include names the `notice` at that tag until the next release carries a list |
| A hand edit inside a generated block | Rule 5 fails | Edit the list, then render |
| The store paragraph drifts from the screen | `check_listing.py` fails | Fix the paragraph or add the row |

## 7. Recommendation, and Alex's pick
**Option A, with the gentle start: Kit 1.6.0 stays minor, and Kit 2.0.0 makes it strict.** Alex approved all three recommendations on 2026-12-23 ("Approved:"): option A, this release plan, and D-23's bullet.
- **Why A:** it's the only option that needs no new tool in any repo and still gives the app a list it can read. Its rows carry typed facts (`use`, `in`, `licenseFile`) that the screen and the check need and that CycloneDX would hold only as strings. It grows the pattern the family already runs for the pitch kit's images (a JSON list, a generated notice, a check that fails on an unlisted item). It keeps the door to a standard bill of materials open through a field-by-field mapping (D-38).
- **Why not B now:** a schema validator to install and pin in every repo and runner, for a standard nobody has asked us for yet. If a buyer, a store or a printer maker asks, A exports it.
- **Why not C:** the app can't read Markdown, so point 2 could only ever check, never derive; and parsing tables is where a check quietly breaks.
- **D-23 changes in one bullet, not its policy:** "Going forward" gains "and a row in its repo's `third-party.json`", and later dated updates link the row instead of restating licenses. Done in D-23's update of 2026-12-23.

**Rollout:**
1. **forge, for Kit 1.6 (Engineer · Licenses):** the schema and example in `spec/`; the check, its license table and tests in `tools/docs/`; `licenses.py crates`; the `licenses` check in `tools/claude/check.sh` with the gentle start; forge's own `third-party.json` (its CI tools, such as lychee, as `ci` rows), so the check runs on forge before it ships; `docs/guides/licenses.md`, which D-23 then links; a changelog line (minor); the tracking issue for 2.0.0.
2. **After Kit 1.6.0 reaches the repos, one session per repo:** sampo-3d first (the most rows; `rust/NOTICE.md` and the fonts' table become generated blocks), then SlicerKit (OrcaSlicer, its source-notice libraries, the native engine's crates; both `NOTICE.md` files become generated blocks). Each is about half a day, and neither needs the other.
3. **forge-ios, through Manager · Forge:** its list, the screen read from it, `LicensesTests` generalized, the store check. It doesn't wait for the others: its includes name the notices at today's tags.
4. **Kit 2.0.0:** when the tracking issue's checklist is done, before the first external TestFlight build.

## 8. The gaps
- **Not confirmed:** whether the app ships SlicerKit's native engine today (its crates would then be `shipped` rows); what's inside OrcaCore's prebuilt `Licenses/` folder (not opened); the license of the SPDX license-list data, which option A doesn't vendor (its table is the kit's own); cargo-cyclonedx's license output (matters only for option B); licensee's coverage of OFL-1.1, Zlib and BSL-1.0 (not used by any option).
- **The estimates** are a reading of the row counts above, not measured.
- **What would change the pick:** a buyer, a store or a printer maker asking for a standard bill of materials now (then B, or A with its export first); Alex wanting the lightest start and no app reading (then C); Apple requiring a specific acknowledgements format (then that format becomes an export of A).

## Steps, in order
| # | Step | Issue | State |
|---|---|---|---|
| 1 | This proposal: Alex picks an option and the release | [h3ckman/forge#346](https://github.com/h3ckman/forge/issues/346) | done (Alex, 2026-12-23: option A) |
| 2 | forge: the schema, the check, the crate script, forge's list, the index page (Kit 1.6.0) | [h3ckman/forge#346](https://github.com/h3ckman/forge/issues/346) | done ([Kit 1.6.0](https://github.com/h3ckman/forge/releases/tag/kit-v1.6.0)) |
| 3 | sampo-3d's list, its notices as generated blocks | [h3ckman/sampo-3d#109](https://github.com/h3ckman/sampo-3d/issues/109) | done ([h3ckman/sampo-3d#118](https://github.com/h3ckman/sampo-3d/pull/118)) |
| 4 | SlicerKit's list, its notices as generated blocks | [h3ckman/SlicerKit#123](https://github.com/h3ckman/SlicerKit/issues/123) | done ([h3ckman/SlicerKit#126](https://github.com/h3ckman/SlicerKit/pull/126)) |
| 5 | forge-ios: its list, the screen and the store check (Manager · Forge) | [h3ckman/forge-ios#436](https://github.com/h3ckman/forge-ios/issues/436) | done ([h3ckman/forge-ios#474](https://github.com/h3ckman/forge-ios/pull/474)) |
| 6 | Kit 2.0.0: the check turns strict | [h3ckman/forge#394](https://github.com/h3ckman/forge/issues/394) | not started |

## How we'll know it's done
- `scripts/check.sh --only licenses` passes in sampo-3d, SlicerKit, forge-ios and forge, and fails on a fixture repo with an unlisted `third_party/` folder, an unlisted locked crate, and a font whose row says OFL-1.1 beside an Apache-2.0 `LICENSE.txt`.
- forge-ios's Licenses screen has no hard-coded rows, and `check_listing.py` fails when the content-rights paragraph names a license no row backs.
- `docs/guides/licenses.md` links every repo's list, and no forge doc restates a component's license.
