# D-73 · One checked license list per repo

**Status:** Decided (Alex, 2026-12-23: "Approved:"), option A, the gentle start in Kit 1.6.0 and strict in Kit 2.0.0 · **Updated:** 2026-12-23

**Changes the license boundaries decision ([D-23](D-23-license-boundaries.md)) in one bullet, not its policy:** "Going forward" gains "and a row in its repo's `third-party.json`", and later dated updates link the row instead of restating a license (D-23's update of 2026-12-23). D-23's table of licenses doesn't change.

**Why:** two wrong license claims reached Alex on 2026-12-22, both typed from memory or a summary: that every bundled font is OFL-1.1 (sampo-3d's `third_party/fonts/README.md` lists Roboto Slab Bold and Yellowtail as Apache-2.0), and that Settings › Licenses credited OrcaSlicer when it had no such row ([h3ckman/forge-ios#418](https://github.com/h3ckman/forge-ios/issues/418), fixed in [h3ckman/forge-ios#419](https://github.com/h3ckman/forge-ios/pull/419)). Each repo lists its third-party things in its own Markdown shape, kept by hand, and nothing checks the app's Licenses screen, the store text or the docs against those lists ([h3ckman/forge#346](https://github.com/h3ckman/forge/issues/346)). The plan, with the evidence, the interfaces and the risks: [`plans/licenses.md`](../plans/licenses.md).

**Decision (Alex, 2026-12-23: option A):**
- **One list per repo:** `third-party.json` at each repo's root, format version 1, one typed row per third-party thing the repo uses: name, version, SPDX license expression, kind, use (`shipped`, `downloaded`, `build`, `test`, `ci`), the products that carry it, its path and license file when they're in the repo, its lock, its source. Family packages a repo pins are `includes`, linking that repo's list at the pinned tag. The schema and an example live in forge `spec/`.
- **The kit checks it:** a `licenses` check, Python standard library only, shipped with the docs check in each kit release (the kit releases decision, [D-66](D-66-kit-releases-pinned-in-every-repo.md)) and run as part of the `kit` check, so each repo's CI runs it with no workflow change. It fails when the list is malformed; when a `third_party/` folder, a locked crate or Swift package, or a remote binary has no row; when a row points at nothing; when a license file's text names a license its row doesn't; when a `NOTICE.md` block rendered from the list was edited by hand; or when an include is off its pin. A missing `python3` fails, never skips. Each Rust repo's CI also compares crate rows with the licenses cargo reports.
- **Derive, then check:** today's `NOTICE.md` tables become blocks rendered from the list, prose kept, so the engine notices D-23 relies on stay. forge-ios's Licenses screen builds its rows from its list, and its store check fails when the content-rights paragraph names a license no row backs.
- **A forge index page,** `docs/guides/licenses.md`, links each repo's list and notices without copying a row.
- **Release:** Kit 1.6.0 adds the check gently and stays minor (Alex, 2026-12-23): it fails in a repo with a list, and in a repo without one prints every missing row as a warning, never a skip. Kit 2.0.0 makes a missing list fail wherever the check finds anything third-party; it's cut once sampo-3d, SlicerKit, forge-ios and forge have lists, and before the first external TestFlight build.

**Alternatives:**

| Option | Cost | Why not |
|---|---|---|
| B. A CycloneDX 1.7 bill of materials per repo | About a day more in forge; a pinned schema validator in every repo and runner | Forge's facts become untyped `properties`; a standard nobody has asked for yet. A can export it when someone does |
| C. The Markdown tables as the source, in one fixed shape | The least: about a day in forge | The app can't read it, so the screen is only ever checked, never derived; parsing tables breaks quietly |
| SPDX 2.3 or 3.0.1 documents | Heavy to write by hand; 3.0.1 needs SHACL to validate | No package field points at a license file |
| REUSE | Its own lint tool in every repo | License per file, with no component name or version |

**Consequences:**
- forge gains the schema, the check, a crate script and the index page (about two days); sampo-3d and SlicerKit about half a day each; forge-ios about a day, in Manager · Forge's lane.
- Every license claim then has one machine-checked source per repo, and the kit's rule that a claim names its file ([`dependencies.md`](../../tools/claude/rules/dependencies.md), Kit 1.5.0) has something to point at.
- A new SPDX id is a kit PR, checked against D-23 there.
- **Revisit** when a buyer, a store or a printer maker asks for a standard bill of materials (export CycloneDX from the lists), or when Apple requires a format for acknowledgements.

Raised in [h3ckman/forge#346](https://github.com/h3ckman/forge/issues/346).
