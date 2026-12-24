# SPDX-License-Identifier: MPL-2.0
"""The licenses check (tools/docs/checks/licenses.py, D-73): the list's rules, the license matcher on the
family's real license files, rules 2 to 6 in throwaway repos, the gentle start, and the crate script."""
from __future__ import annotations

import contextlib
import io
import json
import shutil
import subprocess
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "checks"))

import licenses  # noqa: E402
from helpers import RepoCase, git  # noqa: E402

FIXTURES = Path(__file__).resolve().parent / "fixtures" / "licenses"
TEXTS = FIXTURES / "texts"


def load(name: str) -> dict:
    return json.loads((FIXTURES / "lists" / name).read_text())


class ListRules(unittest.TestCase):
    """Rule 1, on the list alone: the shapes the schema also checks, then what only the check sees."""

    def test_good_fixtures_pass(self) -> None:
        for path in sorted((FIXTURES / "lists" / "good").glob("*.json")):
            with self.subTest(path.name):
                self.assertEqual(licenses.validate_list(json.loads(path.read_text())), [])

    def test_bad_fixtures_fail(self) -> None:
        bad = sorted((FIXTURES / "lists" / "bad").glob("*.json"))
        self.assertGreaterEqual(len(bad), 30)
        for path in bad:
            with self.subTest(path.name):
                self.assertNotEqual(licenses.validate_list(json.loads(path.read_text())), [])

    def test_a_bad_fixture_names_its_mistake(self) -> None:
        cases = {
            "version-2.json": "version 2",
            "row-unknown-field.json": "licence",
            "row-no-license.json": "license",
            "shipped-without-in.json": "in",
            "font-without-path.json": "path",
            "crate-without-lock.json": "lock",
            "include-both.json": "exactly one of list and notice",
        }
        for name, words in cases.items():
            with self.subTest(name):
                errors = licenses.validate_list(load(f"bad/{name}"))
                self.assertTrue(any(words in e for e in errors), errors)

    def _with(self, change) -> list[str]:
        data = load("good/full.json")
        change(data)
        return licenses.validate_list(data)

    def test_two_rows_with_one_id(self) -> None:
        errors = self._with(lambda d: d["components"].append(dict(d["components"][0])))
        self.assertTrue(any("roboto-slab-bold" in e and "twice" in e for e in errors), errors)

    def test_crate_id_must_match_name_and_version(self) -> None:
        errors = self._with(lambda d: d["components"][1].update(id="crate:itoa@1.0.18"))
        self.assertTrue(any("crate:itoa@1.0.19" in e for e in errors), errors)

    def test_license_outside_the_table(self) -> None:
        errors = self._with(lambda d: d["components"][0].update(license="WTFPL"))
        self.assertTrue(any("WTFPL" in e and "kit's table" in e for e in errors), errors)

    def test_license_expression_that_does_not_parse(self) -> None:
        for expression in ("MIT OR", "MIT AND (Apache-2.0", "MIT Apache-2.0", "", "mit", "MIT/Apache-2.0"):
            with self.subTest(expression):
                errors = self._with(lambda d: d["components"][0].update(license=expression))
                self.assertNotEqual(errors, [])

    def test_0bsd_inside_an_or(self) -> None:
        # adler2@2.0.1's license as cargo writes it (miniz_oxide pulls adler2 in).
        self.assertEqual(self._with(lambda d: d["components"][0].update(license="0BSD OR MIT OR Apache-2.0")), [])

    def test_exception_only_after_with(self) -> None:
        self.assertNotEqual(self._with(lambda d: d["components"][0].update(license="LLVM-exception")), [])
        self.assertNotEqual(self._with(lambda d: d["components"][0].update(license="Apache-2.0 WITH MIT")), [])

    def test_in_names_a_product(self) -> None:
        errors = self._with(lambda d: d["components"][0].update({"in": ["Nope"]}))
        self.assertTrue(any("Nope" in e for e in errors), errors)

    def test_not_an_object(self) -> None:
        self.assertNotEqual(licenses.validate_list([]), [])


class Expressions(unittest.TestCase):
    def test_ids_named(self) -> None:
        self.assertEqual(licenses.parse_expression("MIT OR Apache-2.0"), {"MIT", "Apache-2.0"})
        self.assertEqual(licenses.parse_expression("Apache-2.0 WITH LLVM-exception"), {"Apache-2.0", "LLVM-exception"})
        self.assertEqual(licenses.parse_expression("(MIT OR Apache-2.0) AND Unicode-3.0"), {"MIT", "Apache-2.0", "Unicode-3.0"})
        self.assertEqual(licenses.parse_expression("CC0-1.0 OR MIT-0 OR Apache-2.0"), {"CC0-1.0", "MIT-0", "Apache-2.0"})

    def test_bad_expressions_raise(self) -> None:
        for expression in ("", "OR", "MIT OR", "(MIT", "MIT)", "MIT AND", "NOPE", "MIT WITH", "Apache-2.0 WITH MIT"):
            with self.subTest(expression), self.assertRaises(licenses.ExpressionError):
                licenses.parse_expression(expression)

    def test_every_id_in_the_lists_of_today_is_in_the_table(self) -> None:
        # The ids in sampo-3d's rust/NOTICE.md and third_party/fonts/README.md, SlicerKit's engines/orca/NOTICE.md and
        # engines/native/NOTICE.md, forge-ios's notices and the license boundaries decision (D-23), read on 2026-12-23.
        for spdx in ("MIT", "MIT-0", "Apache-2.0", "MPL-2.0", "AGPL-3.0-only", "AGPL-3.0-or-later", "GPL-3.0-only",
                     "GPL-2.0-or-later", "LGPL-2.1-or-later", "BSD-2-Clause", "BSD-3-Clause", "BSL-1.0", "Zlib",
                     "ISC", "Unlicense", "CC0-1.0", "CC-BY-4.0", "Unicode-3.0", "OFL-1.1", "SGI-B-2.0"):
            with self.subTest(spdx):
                self.assertEqual(licenses.parse_expression(spdx), {spdx})


# Each family file and the license text it holds, as the file that lists it says (fixtures/licenses/README.md).
EXPECTED = {
    "sampo-3d--LICENSE": {"MPL-2.0"},
    "sampo-3d--fonts--inter--OFL.txt": {"OFL-1.1"},
    "sampo-3d--fonts--jetbrains-mono--OFL.txt": {"OFL-1.1"},
    "sampo-3d--fonts--roboto-slab--LICENSE.txt": {"Apache-2.0"},
    "sampo-3d--fonts--yellowtail--LICENSE.txt": {"Apache-2.0"},
    "SlicerKit--LICENSE": {"MPL-2.0"},
    "SlicerKit--engines--native--LICENSE": {"AGPL-3.0"},
    "SlicerKit--engines--orca--LICENSE": {"AGPL-3.0"},
    "SlicerKit--engines--prusa--LICENSE": {"AGPL-3.0"},
    "SlicerKit--engines--orca--licenses--admesh.txt": {"GPL-2.0"},
    "SlicerKit--engines--orca--licenses--ankerl-unordered_dense.txt": {"MIT"},
    "SlicerKit--engines--orca--licenses--Clipper2.txt": {"BSL-1.0"},
    "SlicerKit--engines--orca--licenses--fast_float.txt": {"MIT"},
    "SlicerKit--engines--orca--licenses--glu-libtess.txt": {"SGI-B-2.0"},
    "SlicerKit--engines--orca--licenses--libigl.txt": {"MPL-2.0"},
    "SlicerKit--engines--orca--licenses--libnoise.txt": {"LGPL-2.1"},
    "SlicerKit--engines--orca--licenses--nanosvg.txt": {"Zlib"},
    "SlicerKit--engines--orca--licenses--nlohmann-json.txt": {"MIT"},
    "SlicerKit--engines--orca--licenses--qoi.txt": {"MIT"},
    "SlicerKit--engines--orca--licenses--semver.txt": {"MIT"},
    "SlicerKit--engines--orca--licenses--Shiny.txt": {"MIT"},
    "forge-ios--LICENSE": {"AGPL-3.0"},
    "forge-ios--Packages--PrinterKit--LICENSE": {"MPL-2.0"},
    "forge-ios--Packages--Diagnostics--Tests--DiagnosticsTests--Fixtures--meter--LICENSE": {"BSD-3-Clause"},
    "forge-ios--Packages--ForgeLocalModel--Sources--ForgeLocalModel--Notices--Qwen3.5.txt": {"Apache-2.0"},
    "forge-ios--Packages--ForgeLocalModel--Sources--ForgeLocalModel--Notices--llama.cpp.txt": {"MIT"},
    "forge-ios--llama.cpp--LICENSE": {"MIT"},
    "derived--mit-0-from-llama.cpp.txt": {"MIT-0"},
    "derived--bsd-2-clause-from-meter.txt": {"BSD-2-Clause"},
    "crate--adler2-2.0.1--LICENSE-0BSD": {"0BSD"},
    "crate--libloading-0.8.9--LICENSE": {"ISC"},
}


class Matcher(unittest.TestCase):
    """Rule 4's matcher on real license files: it names the text each one holds, and nothing else."""

    def test_every_fixture_is_expected(self) -> None:
        self.assertEqual(sorted(p.name for p in TEXTS.iterdir() if not p.name.startswith(".")), sorted(EXPECTED))

    def test_family_texts(self) -> None:
        for name, texts in EXPECTED.items():
            with self.subTest(name):
                self.assertEqual(licenses.recognize((TEXTS / name).read_text(encoding="utf-8")), texts)

    def test_confusable_pairs(self) -> None:
        mit = licenses.recognize((TEXTS / "forge-ios--llama.cpp--LICENSE").read_text())
        mit0 = licenses.recognize((TEXTS / "derived--mit-0-from-llama.cpp.txt").read_text())
        self.assertEqual((mit, mit0), ({"MIT"}, {"MIT-0"}))
        bsd3 = licenses.recognize((TEXTS / "forge-ios--Packages--Diagnostics--Tests--DiagnosticsTests--Fixtures--meter--LICENSE").read_text())
        bsd2 = licenses.recognize((TEXTS / "derived--bsd-2-clause-from-meter.txt").read_text())
        self.assertEqual((bsd3, bsd2), ({"BSD-3-Clause"}, {"BSD-2-Clause"}))
        zero_bsd = licenses.recognize((TEXTS / "crate--adler2-2.0.1--LICENSE-0BSD").read_text())
        isc = licenses.recognize((TEXTS / "crate--libloading-0.8.9--LICENSE").read_text())
        self.assertEqual((zero_bsd, isc), ({"0BSD"}, {"ISC"}))
        apache = (TEXTS / "sampo-3d--fonts--roboto-slab--LICENSE.txt").read_text()
        self.assertEqual(licenses.recognize(apache + "\n---- LLVM Exceptions to the Apache 2.0 License ----\n"),
                         {"Apache-2.0", "LLVM-exception"})

    def test_an_apache_notice_is_not_a_license(self) -> None:
        notice = "Example\nCopyright 2024 The Example Authors\n\nThis product includes software developed at\nThe Apache Software Foundation (http://www.apache.org/).\n"
        self.assertEqual(licenses.recognize(notice), set())

    def test_unknown_text(self) -> None:
        self.assertEqual(licenses.recognize("Copyright 2026 Somebody. All rights reserved.\n"), set())

    def test_spdx_identifier_line(self) -> None:
        self.assertEqual(licenses.recognize("// SPDX-License-Identifier: MIT OR Apache-2.0\n"), {"MIT", "Apache-2.0"})


def font_list(**row: object) -> dict:
    """A list with one font row, roboto-slab, changed by `row`."""
    base = {"id": "roboto-slab", "name": "Roboto Slab", "version": "1.0", "license": "Apache-2.0", "kind": "font",
            "use": "shipped", "in": ["App"], "path": "third_party/roboto-slab",
            "licenseFile": "third_party/roboto-slab/LICENSE.txt", "source": "https://example.com/roboto-slab"}
    base.update(row)
    return {"version": 1, "repo": "h3ckman/example", "products": {"App": {"description": "The app"}},
            "components": [base]}


class RepoRules(RepoCase):
    """Rules 2 to 6 in throwaway repos, reading tracked files only."""

    def put(self, files: dict[str, str], data: dict | None = None) -> None:
        if data is not None:
            files = {**files, "third-party.json": json.dumps(data, indent=2) + "\n"}
        self.repo(files, layout=None)
        self.commit()

    def errors(self) -> list[str]:
        return licenses.check(self.root).errors

    def apache(self) -> str:
        return (TEXTS / "sampo-3d--fonts--roboto-slab--LICENSE.txt").read_text()

    def test_a_listed_folder_passes(self) -> None:
        self.put({"third_party/roboto-slab/LICENSE.txt": self.apache(), "third_party/roboto-slab/a.ttf": "x"}, font_list())
        self.assertEqual(self.errors(), [])

    def test_rule_1_a_list_that_does_not_parse(self) -> None:
        self.repo({"third-party.json": "{ nope"}, layout=None)
        self.commit()
        self.assertTrue(any("third-party.json" in e and "parse" in e for e in self.errors()), self.errors())

    def test_rule_2_an_unlisted_third_party_folder(self) -> None:
        self.put({"third_party/roboto-slab/LICENSE.txt": self.apache(), "third_party/roboto-slab/a.ttf": "x",
                  "Tests/third_party/meter/data.txt": "x"}, font_list())
        errors = self.errors()
        self.assertEqual(len(errors), 1, errors)
        self.assertIn("Tests/third_party/meter", errors[0])

    def test_rule_2_a_row_inside_the_folder_covers_it(self) -> None:
        self.put({"third_party/fonts/roboto-slab/LICENSE.txt": self.apache(), "third_party/fonts/roboto-slab/a.ttf": "x"},
                 font_list(path="third_party/fonts/roboto-slab/a.ttf", licenseFile="third_party/fonts/roboto-slab/LICENSE.txt"))
        self.assertEqual(self.errors(), [])

    def test_rule_2_untracked_files_do_not_count(self) -> None:
        self.put({}, {"version": 1, "repo": "h3ckman/example", "products": {}, "components": []})
        self.write("third_party/build-output/x.txt", "x")
        self.assertEqual(self.errors(), [])

    def test_rule_2_an_unlisted_locked_crate(self) -> None:
        lock = (FIXTURES / "crates" / "cargo-lock.toml").read_text()
        self.put({"rust/Cargo.lock": lock}, {"version": 1, "repo": "h3ckman/example", "products": {}, "components": []})
        errors = self.errors()
        for crate in ("crate:cc@1.15.0", "crate:find-msvc-tools@0.1.18", "crate:itoa@1.0.19", "crate:memchr@2.8.4", "crate:shlex@2.0.1"):
            self.assertTrue(any(crate in e for e in errors), (crate, errors))
        self.assertFalse(any("crate:app@" in e for e in errors), errors)

    def test_rule_2_swift_pins_and_binary_targets(self) -> None:
        resolved = {"pins": [{"identity": "slicerkit", "kind": "remoteSourceControl", "location": "https://github.com/h3ckman/SlicerKit.git",
                              "state": {"revision": "abc", "version": "0.5.0"}},
                             {"identity": "swift-numerics", "kind": "remoteSourceControl", "location": "https://github.com/apple/swift-numerics.git",
                              "state": {"revision": "def", "version": "1.1.1"}}], "version": 3}
        package = 'let package = Package(name: "X", targets: [\n  .binaryTarget(\n    name: "llama",\n    url: "https://example.com/llama.zip",\n    checksum: "00"\n  )\n])\n'
        data = {"version": 1, "repo": "h3ckman/example", "products": {}, "components": [],
                "includes": [{"name": "SlicerKit", "version": "0.5.0", "pin": "App.xcworkspace/xcshareddata/swiftpm/Package.resolved",
                              "notice": "https://example.com/NOTICE.md"}]}
        self.put({"App.xcworkspace/xcshareddata/swiftpm/Package.resolved": json.dumps(resolved), "Packages/Local/Package.swift": package}, data)
        errors = self.errors()
        self.assertTrue(any("swift-numerics" in e for e in errors), errors)
        self.assertTrue(any("https://example.com/llama.zip" in e for e in errors), errors)
        self.assertFalse(any("slicerkit" in e.lower() for e in errors), errors)
        self.assertEqual(len(errors), 2, errors)

    def test_rule_3_a_row_points_at_nothing(self) -> None:
        self.put({"third_party/roboto-slab/a.ttf": "x"}, font_list())
        self.assertTrue(any("third_party/roboto-slab/LICENSE.txt" in e and "isn't there" in e for e in self.errors()), self.errors())

    def test_rule_3_a_license_file_or_lock_that_is_a_folder(self) -> None:
        self.put({"third_party/roboto-slab/LICENSE.txt": self.apache(), "third_party/roboto-slab/a.ttf": "x"},
                 font_list(license="OFL-1.1", licenseFile="third_party/roboto-slab"))
        self.assertTrue(any("third_party/roboto-slab" in e and "a folder" in e for e in self.errors()), self.errors())

    def test_rule_3_a_crate_not_in_its_lock(self) -> None:
        lock = (FIXTURES / "crates" / "cargo-lock.toml").read_text()
        row = {"id": "crate:itoa@1.0.18", "name": "itoa", "version": "1.0.18", "license": "MIT OR Apache-2.0", "kind": "crate",
               "use": "build", "lock": "Cargo.lock", "source": "https://crates.io/crates/itoa/1.0.18"}
        self.put({"Cargo.lock": lock}, {"version": 1, "repo": "h3ckman/example", "products": {}, "components": [row]})
        self.assertTrue(any("crate:itoa@1.0.18" in e and "Cargo.lock" in e for e in self.errors()), self.errors())

    def test_rule_4_a_license_file_that_disagrees(self) -> None:
        ofl = (TEXTS / "sampo-3d--fonts--inter--OFL.txt").read_text()
        self.put({"third_party/roboto-slab/LICENSE.txt": self.apache(), "third_party/roboto-slab/a.ttf": "x"}, font_list(license="OFL-1.1"))
        self.assertTrue(any("Apache-2.0" in e and "OFL-1.1" in e for e in self.errors()), self.errors())
        self.setUp()
        self.put({"third_party/roboto-slab/LICENSE.txt": ofl, "third_party/roboto-slab/a.ttf": "x"}, font_list(license="OFL-1.1"))
        self.assertEqual(self.errors(), [])

    def test_rule_4_unknown_license_text(self) -> None:
        self.put({"third_party/roboto-slab/LICENSE.txt": "All rights reserved.\n", "third_party/roboto-slab/a.ttf": "x"}, font_list())
        self.assertTrue(any("unknown license text: add it to the kit's table, in a kit PR checked against D-23" in e
                            for e in self.errors()), self.errors())

    def test_rule_4_or_names_more_than_the_file_holds(self) -> None:
        self.put({"third_party/roboto-slab/LICENSE.txt": self.apache(), "third_party/roboto-slab/a.ttf": "x"},
                 font_list(license="MIT OR Apache-2.0"))
        self.assertEqual(self.errors(), [])

    def notice_list(self) -> dict:
        data = font_list()
        data["products"]["App"]["notice"] = "NOTICE.md"
        return data

    def test_rule_5_a_rendered_block_passes(self) -> None:
        data = self.notice_list()
        notice = "# Notices\n\nProse stays.\n\n" + licenses.render_block(data, "App") + "\nMore prose.\n"
        self.put({"third_party/roboto-slab/LICENSE.txt": self.apache(), "third_party/roboto-slab/a.ttf": "x", "NOTICE.md": notice}, data)
        self.assertEqual(self.errors(), [])

    def test_rule_5_a_hand_edited_block_fails(self) -> None:
        data = self.notice_list()
        block = licenses.render_block(data, "App").replace("Apache-2.0", "OFL-1.1")
        self.put({"third_party/roboto-slab/LICENSE.txt": self.apache(), "third_party/roboto-slab/a.ttf": "x", "NOTICE.md": block}, data)
        self.assertTrue(any("NOTICE.md" in e and "App" in e for e in self.errors()), self.errors())

    def test_rule_5_a_notice_without_its_block_fails(self) -> None:
        data = self.notice_list()
        self.put({"third_party/roboto-slab/LICENSE.txt": self.apache(), "third_party/roboto-slab/a.ttf": "x", "NOTICE.md": "# Notices\n"}, data)
        self.assertTrue(any("NOTICE.md" in e and "third-party:begin App" in e for e in self.errors()), self.errors())

    def test_rule_5_a_block_for_an_unknown_product_fails(self) -> None:
        data = font_list()
        block = "<!-- third-party:begin Nope -->\n<!-- third-party:end -->\n"
        self.put({"third_party/roboto-slab/LICENSE.txt": self.apache(), "third_party/roboto-slab/a.ttf": "x", "engines/NOTICE.md": block}, data)
        self.assertTrue(any("engines/NOTICE.md" in e and "Nope" in e for e in self.errors()), self.errors())

    def test_rule_5_notices_write_renders_the_blocks(self) -> None:
        data = self.notice_list()
        stale = "# Notices\n\n<!-- third-party:begin App -->\nold\n<!-- third-party:end -->\n\nAfter.\n"
        self.put({"third_party/roboto-slab/LICENSE.txt": self.apache(), "third_party/roboto-slab/a.ttf": "x", "NOTICE.md": stale}, data)
        with contextlib.redirect_stdout(io.StringIO()):
            self.assertEqual(licenses.main(["notices", "--write", str(self.root)]), 0)
        text = (self.root / "NOTICE.md").read_text()
        self.assertTrue(text.startswith("# Notices\n\n") and text.endswith("\nAfter.\n"), text)
        self.assertIn("Roboto Slab", text)
        git(self.root, "add", "-A")
        self.assertEqual(self.errors(), [])

    def test_rule_6_an_include_off_its_pin(self) -> None:
        resolved = {"pins": [{"identity": "slicerkit", "kind": "remoteSourceControl", "location": "https://github.com/h3ckman/SlicerKit.git",
                              "state": {"revision": "abc", "version": "0.6.0"}}], "version": 3}
        data = {"version": 1, "repo": "h3ckman/example", "products": {}, "components": [],
                "includes": [{"name": "SlicerKit", "version": "0.5.0", "pin": "Package.resolved", "notice": "https://example.com/NOTICE.md"}]}
        self.put({"Package.resolved": json.dumps(resolved)}, data)
        self.assertTrue(any("SlicerKit" in e and "0.5.0" in e and "0.6.0" in e for e in self.errors()), self.errors())

    def test_staged_reads_the_index(self) -> None:
        self.put({"third_party/roboto-slab/LICENSE.txt": self.apache(), "third_party/roboto-slab/a.ttf": "x"}, font_list())
        (self.root / "third-party.json").write_text(json.dumps(font_list(license="OFL-1.1")))
        self.assertNotEqual(licenses.check(self.root).errors, [])
        self.assertEqual(licenses.check(self.root, staged=True).errors, [])
        git(self.root, "add", "third-party.json")
        self.assertNotEqual(licenses.check(self.root, staged=True).errors, [])


class GentleStart(RepoCase):
    """Kit 1.6.0: without third-party.json every finding is a warning, with a count; never a skip."""

    def test_no_list_and_nothing_third_party(self) -> None:
        self.repo({"README.md": "x\n"}, layout=None)
        self.commit()
        result = licenses.check(self.root)
        self.assertEqual((result.has_list, result.errors, result.warnings), (False, [], []))

    def test_no_list_and_only_uncounted_warnings(self) -> None:
        self.repo({"NOTICE.md": "<!-- third-party:begin App -->\n<!-- third-party:end -->\n"}, layout=None)
        self.commit()
        result = licenses.check(self.root)
        self.assertEqual(len(result.warnings), 1, result.warnings)
        self.assertEqual(licenses.summary(result), "would fail: 1 other finding; required from kit 2.0.0")

    def test_no_list_warns_every_missing_row(self) -> None:
        lock = (FIXTURES / "crates" / "cargo-lock.toml").read_text()
        self.repo({"third_party/fonts/inter/OFL.txt": "x", "rust/Cargo.lock": lock}, layout=None)
        self.commit()
        result = licenses.check(self.root)
        self.assertEqual(result.errors, [])
        self.assertEqual(len(result.warnings), 6, result.warnings)
        self.assertIn("would fail: 5 crates, 1 folder; required from kit 2.0.0", licenses.summary(result))

    def test_cli_exit_codes(self) -> None:
        self.repo({"third_party/fonts/inter/OFL.txt": "x"}, layout=None)
        self.commit()
        out = subprocess.run([sys.executable, str(Path(licenses.__file__)), str(self.root)], capture_output=True, text=True)
        self.assertEqual(out.returncode, 3, out.stdout + out.stderr)
        self.assertIn("third_party/fonts: has no row", out.stdout)
        self.assertIn("required from kit 2.0.0", out.stdout)
        self.assertNotIn("skip", out.stdout)
        self.write("third-party.json", json.dumps({"version": 1, "repo": "h3ckman/example", "products": {}, "components": []}))
        self.commit()
        out = subprocess.run([sys.executable, str(Path(licenses.__file__)), str(self.root)], capture_output=True, text=True)
        self.assertEqual(out.returncode, 1, out.stdout + out.stderr)
        self.assertIn("error:", out.stdout)


class Crates(RepoCase):
    """licenses.py crates: --verify and --write against a recorded `cargo metadata`; without cargo it fails."""

    def setUp(self) -> None:
        super().setUp()
        self.metadata = FIXTURES / "crates" / "metadata.json"
        self.repo({"Cargo.lock": (FIXTURES / "crates" / "cargo-lock.toml").read_text(), "Cargo.toml": "[workspace]\n"}, layout=None)

    def list_with(self, rows: list[dict]) -> None:
        data = {"version": 1, "repo": "h3ckman/example", "products": {"App": {"description": "The app"}}, "components": rows}
        self.write("third-party.json", json.dumps(data, indent=2) + "\n")
        self.commit()

    def crates(self, *args: str) -> int:
        with contextlib.redirect_stdout(io.StringIO()):
            return licenses.main(["crates", *args, "--metadata", str(self.metadata), str(self.root)])

    def test_write_then_verify(self) -> None:
        font = font_list()["components"][0]
        self.list_with([font])
        self.assertEqual(self.crates("--write", "--in", "App"), 0)
        data = json.loads((self.root / "third-party.json").read_text())
        rows = {r["id"]: r for r in data["components"]}
        self.assertEqual(data["components"][0]["id"], "roboto-slab")
        self.assertEqual(rows["crate:itoa@1.0.19"]["use"], "shipped")
        self.assertEqual(rows["crate:itoa@1.0.19"]["in"], ["App"])
        self.assertEqual(rows["crate:cc@1.15.0"]["use"], "build")
        self.assertEqual(rows["crate:shlex@2.0.1"]["use"], "build")
        self.assertEqual(rows["crate:memchr@2.8.4"]["use"], "test")
        self.assertEqual(rows["crate:memchr@2.8.4"]["license"], "Unlicense OR MIT")
        self.assertEqual(rows["crate:itoa@1.0.19"]["source"], "https://crates.io/crates/itoa/1.0.19")
        self.assertEqual(rows["crate:itoa@1.0.19"]["lock"], "Cargo.lock")
        self.assertNotIn("crate:app@0.1.0", rows)
        self.assertEqual(licenses.validate_list(data), [])
        git(self.root, "add", "-A")
        self.assertEqual(self.crates("--verify"), 0)

    def test_write_keeps_a_shipped_rows_products(self) -> None:
        self.list_with([{"id": "crate:itoa@1.0.19", "name": "itoa", "version": "1.0.19", "license": "MIT OR Apache-2.0", "kind": "crate",
                         "use": "shipped", "in": ["App"], "lock": "Cargo.lock", "source": "https://crates.io/crates/itoa/1.0.19"}])
        self.assertEqual(self.crates("--write"), 0)
        rows = {r["id"]: r for r in json.loads((self.root / "third-party.json").read_text())["components"]}
        self.assertEqual(rows["crate:itoa@1.0.19"]["in"], ["App"])

    def test_write_keeps_a_rows_notes(self) -> None:
        self.list_with([{"id": "crate:itoa@1.0.19", "name": "itoa", "version": "1.0.19", "license": "MIT OR Apache-2.0", "kind": "crate",
                         "use": "shipped", "in": ["App"], "lock": "Cargo.lock", "source": "https://crates.io/crates/itoa/1.0.19",
                         "notes": "Checked by hand"}])
        self.assertEqual(self.crates("--write"), 0)
        rows = {r["id"]: r for r in json.loads((self.root / "third-party.json").read_text())["components"]}
        self.assertEqual(rows["crate:itoa@1.0.19"].get("notes"), "Checked by hand")

    def test_write_needs_a_product_for_a_new_shipped_crate(self) -> None:
        self.list_with([])
        self.assertEqual(self.crates("--write"), 1)

    def test_verify_names_a_cargo_license_outside_the_table(self) -> None:
        metadata = json.loads(self.metadata.read_text())
        for package in metadata["packages"]:
            if package["name"] == "itoa":
                package["license"] = "WTFPL"
        self.metadata = self.tmp / "metadata.json"
        self.metadata.write_text(json.dumps(metadata))
        self.list_with([{"id": "crate:itoa@1.0.19", "name": "itoa", "version": "1.0.19", "license": "MIT", "kind": "crate",
                         "use": "shipped", "in": ["App"], "lock": "Cargo.lock", "source": "https://crates.io/crates/itoa/1.0.19"}])
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            rc = licenses.main(["crates", "--verify", "--metadata", str(self.metadata), str(self.root)])
        self.assertEqual(rc, 1)
        self.assertIn("crate:itoa@1.0.19", out.getvalue())
        self.assertIn("WTFPL", out.getvalue())
        self.assertIn("kit's table", out.getvalue())

    def test_verify_fails_on_a_license_that_differs(self) -> None:
        self.list_with([{"id": "crate:itoa@1.0.19", "name": "itoa", "version": "1.0.19", "license": "MIT", "kind": "crate",
                         "use": "shipped", "in": ["App"], "lock": "Cargo.lock", "source": "https://crates.io/crates/itoa/1.0.19"}])
        self.assertEqual(self.crates("--verify"), 1)

    def test_verify_reads_the_same_expression_in_another_order(self) -> None:
        self.assertTrue(licenses.same_expression("MIT OR Apache-2.0", "Apache-2.0 OR MIT"))
        self.assertTrue(licenses.same_expression("MIT/Apache-2.0", "MIT OR Apache-2.0"))
        self.assertFalse(licenses.same_expression("MIT AND Apache-2.0", "MIT OR Apache-2.0"))

    def test_without_cargo_it_fails(self) -> None:
        self.list_with([])
        script = str(Path(licenses.__file__))
        bin_dir = self.tmp / "bin"
        bin_dir.mkdir()
        (bin_dir / "git").symlink_to(shutil.which("git"))
        out = subprocess.run([sys.executable, script, "crates", "--verify", str(self.root)], capture_output=True, text=True,
                             env={"PATH": str(bin_dir)})
        self.assertEqual(out.returncode, 1, out.stdout + out.stderr)
        self.assertIn("cargo isn't installed", out.stdout + out.stderr)


class ForgeOwnList(unittest.TestCase):
    """forge's own third-party.json passes the check (rules 1 to 6) as committed."""

    def test_forge_passes(self) -> None:
        root = Path(__file__).resolve().parents[3]
        if shutil.which("git") is None:
            self.fail("git isn't installed")
        result = licenses.check(root)
        self.assertTrue(result.has_list)
        self.assertEqual(result.errors, [])


if __name__ == "__main__":
    unittest.main()
