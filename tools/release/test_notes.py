# SPDX-License-Identifier: MPL-2.0
"""Tests for notes.py: python3 -m unittest discover tools/release"""
import contextlib, io, os, sys, tempfile, unittest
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


class Dependabot(unittest.TestCase):
    """Dependabot's PRs pass with no edit by a person, as Under the hood (h3ckman/forge#316)."""
    BODY = "Bumps [serde](https://github.com/serde-rs/serde) from 1.0.210 to 1.0.215.\n\nDependabot will resolve any conflicts..."

    def check(self, author, title, body, labels=""):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        tmp = folder.name
        paths = {k: os.path.join(tmp, k) for k in ("output", "summary")}
        env = {"PR_AUTHOR": author, "PR_TITLE": title, "PR_BODY": body, "PR_LABELS": labels,
               "GITHUB_OUTPUT": paths["output"], "GITHUB_STEP_SUMMARY": paths["summary"]}
        old = {k: os.environ.get(k) for k in env}
        os.environ.update(env)
        self.addCleanup(lambda: [os.environ.pop(k) if v is None else os.environ.__setitem__(k, v) for k, v in old.items()])
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            code = notes.cmd_check(None)
        read = lambda k: open(paths[k]).read() if os.path.exists(paths[k]) else ""
        return code, out.getvalue(), read("output"), read("summary")

    def test_a_dependabot_pr_passes_as_under_the_hood(self):
        code, out, output, summary = self.check("dependabot[bot]", "Bump serde from 1.0.210 to 1.0.215", self.BODY)
        self.assertEqual(code, 0)
        self.assertEqual(out, "Under the hood: Bump serde from 1.0.210 to 1.0.215\n")
        self.assertEqual(output, "")   # no label: Dependabot's runs have a read-only token
        self.assertIn("Not labeled note:under-the-hood: a run Dependabot starts has a read-only token.", summary)

    def test_a_dependabot_pr_keeps_a_block_a_person_added(self):
        code, out, _, _ = self.check("dependabot[bot]", "Bump zip", "```release-note\nFixed: Large archives open.\n```\n")
        self.assertEqual((code, out), (0, "Fixed: Large archives open.\n"))

    def test_a_malformed_block_on_a_dependabot_pr_fails(self):
        code, out, _, _ = self.check("dependabot[bot]", "Bump zip", "```release-note\nMade things better\n```\n")
        self.assertEqual(code, 1)
        self.assertIn("can't read 'Made things better'", out)

    def test_note_none_label_wins_over_the_title(self):
        code, out, _, summary = self.check("dependabot[bot]", "Bump zip", self.BODY, "dependencies,note:none")
        self.assertEqual((code, out), (0, "none\n"))
        self.assertIn("Release note: none", summary)

    def test_a_dependabot_pr_with_no_title_fails(self):
        code, out, _, _ = self.check("dependabot[bot]", "  ", self.BODY)
        self.assertEqual(code, 1)
        self.assertIn("no title", out)

    def test_other_bots_and_people(self):
        self.assertEqual(self.check("github-actions[bot]", "Kit 1.4.1", "")[:3], (0, "github-actions[bot]: automated pull request, no note needed.\n", ""))
        self.assertEqual(self.check("someone", "Bump serde", self.BODY)[0], 1)

    def test_release_notes_carry_one_line_per_bump_group(self):
        pr = lambda n, login, title, body="": {"number": n, "html_url": f"https://github.com/h3ckman/X/pull/{n}",
                                               "user": {"login": login}, "title": title, "body": body, "labels": []}
        prs = [pr(1, "dependabot[bot]", "bump the cargo group across 1 directory with 3 updates", self.BODY),
               pr(2, "dependabot[bot]", "Bump actions/checkout from 6 to 7", self.BODY),
               pr(3, "github-actions[bot]", "Kit 1.4.1"),
               dict(pr(4, "dependabot[bot]", "Bump zip", self.BODY), labels=[{"name": "note:none"}])]
        entries, fallback = notes.notes_for(prs, "h3ckman/X")
        self.assertEqual([(c, t, p["number"]) for c, t, p in entries],
                         [("Under the hood", "Bump the cargo group across 1 directory with 3 updates", 1),
                          ("Under the hood", "Bump actions/checkout from 6 to 7", 2)])
        self.assertEqual(fallback, [])


if __name__ == "__main__":
    unittest.main()
