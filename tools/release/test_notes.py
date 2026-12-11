# SPDX-License-Identifier: MPL-2.0
"""Tests for notes.py: python3 -m unittest discover tools/release"""
import os, sys, tempfile, unittest
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import notes

TEMPLATE = open(os.path.join(os.path.dirname(__file__), "..", "github", "templates", "pull_request_template.md")).read()
PR = {"number": 7, "html_url": "https://github.com/h3ckman/X/pull/7"}


class Parse(unittest.TestCase):
    def block(self, inner):
        return f"## Release note\n```release-note\n{inner}\n```\n"

    def test_none(self):
        self.assertEqual(notes.parse(self.block("none")), [])
        self.assertEqual(notes.parse(self.block("NONE")), [])

    def test_lines(self):
        got = notes.parse(self.block("Fixed: The legend fits on a phone.\n- new: Slice OBJ files"))
        self.assertEqual(got, [("Fixed", "The legend fits on a phone."), ("New", "Slice OBJ files")])
        self.assertEqual(notes.parse(self.block("Under the hood: SlicerKit 0.1.1")), [("Under the hood", "SlicerKit 0.1.1")])

    def test_missing_or_unfilled(self):
        for body in ("no block here", self.block(""), self.block("Made things better"), self.block("<!-- hi -->")):
            with self.assertRaises(notes.NoteError):
                notes.parse(body)

    def test_template_placeholder_fails(self):
        with self.assertRaises(notes.NoteError):
            notes.parse(TEMPLATE)


class Render(unittest.TestCase):
    entries = [("New", "Slice OBJ files", PR), ("Fixed", "The legend fits", PR), ("Under the hood", "SlicerKit 0.1.1", PR)]

    def test_appstore_has_no_numbers_or_internals(self):
        text = notes.render_appstore(self.entries)
        self.assertIn("• Slice OBJ files.", text)
        self.assertNotIn("#7", text)
        self.assertNotIn("SlicerKit", text)

    def test_appstore_limit(self):
        many = [("New", "x" * 90, PR)] * 100
        self.assertLessEqual(len(notes.render_appstore(many)), notes.APP_STORE_LIMIT + 1)

    def test_changelog_unreleased_kept(self):
        with tempfile.NamedTemporaryFile("w", suffix=".md", delete=False) as f:
            f.write("# Changelog\n\n## Unreleased\n\n### Changed\n- Hand-written.\n\n## 0.1.0 (2026-12-01)\n- Old.\n")
        notes.write_changelog(f.name, notes.render_changelog(self.entries, "0.2.0", "2026-12-12"), "0.2.0")
        text = open(f.name).read()
        self.assertIn("## 0.2.0 (2026-12-12)\n\n### Changed\n- Hand-written.", text)
        self.assertNotIn("Unreleased", text)

    def test_changelog_new_file(self):
        path = os.path.join(tempfile.mkdtemp(), "CHANGELOG.md")
        notes.write_changelog(path, notes.render_changelog(self.entries, "0.1.0", "2026-12-12"), "0.1.0")
        text = open(path).read()
        self.assertTrue(text.startswith("# Changelog"))
        self.assertIn("### Added\n- Slice OBJ files. ([#7]", text)


if __name__ == "__main__":
    unittest.main()
