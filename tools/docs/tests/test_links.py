# SPDX-License-Identifier: MPL-2.0
"""link and anchor: relative links reach a file, and section links reach a heading or id it has."""
from __future__ import annotations

import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from checks.core import anchors, slug  # noqa: E402
from helpers import RepoCase  # noqa: E402


class SlugTests(unittest.TestCase):
    def test_github_slugs(self) -> None:
        self.assertEqual(slug("How photo to 3D works"), "how-photo-to-3d-works")
        self.assertEqual(slug("`track.py lint`: the check"), "trackpy-lint-the-check")
        self.assertEqual(slug("The [guide](x.md) & *more*"), "the-guide--more")
        self.assertEqual(slug("Ask Alex first"), "ask-alex-first")
        self.assertEqual(slug("Données_brutes"), "données_brutes")

    def test_repeated_headings_setext_and_html_ids(self) -> None:
        found = anchors(["# Notes", "## Notes", "Setext", "------", '<a id="here"></a>',
                         "```", "# not a heading", "```", "- item", "---"])
        self.assertEqual(found, {"notes", "notes-1", "setext", "here"})


class AnchorTests(RepoCase):
    def kinds(self) -> list[tuple[str, str, int]]:
        return [(k, rel, n) for k, rel, n, _ in self.findings(kinds={"link", "anchor"})]

    def test_good_links_and_anchors_pass(self) -> None:
        self.repo({
            "docs/guide.md": "# Guide\n\n## Ask Alex first\n\nSee [below](#ask-alex-first) and [x](#Ask-Alex-first).\n",
            "README.md": ("[g](docs/guide.md#ask-alex-first), [code](tools/a.py#L3), "
                          "[web](https://example.com/#nowhere), [sib](../other/x.md#gone).\n"),
            "tools/a.py": "x = 1\n",
        }, layout=None)
        self.assertEqual(self.kinds(), [])

    def test_a_broken_anchor_warns_and_fails_where_the_layout_says(self) -> None:
        self.repo({
            "docs/guide.md": "# Guide\n\nSee [nowhere](#nowhere).\n",
            "README.md": "Intro.\n[g](docs/guide.md#gone)\n```\n[skip](docs/guide.md#also-gone)\n```\n",
        }, layout=None)
        self.assertEqual(sorted(self.kinds()), [("anchor", "README.md", 2), ("anchor", "docs/guide.md", 3)])
        self.assertNotIn("anchor", self.failing())
        self.repo({}, layout='version = 1\nfail = ["anchor"]\n')
        self.assertIn("anchor", self.failing())

    def test_a_missing_file_is_a_link_finding_not_an_anchor_one(self) -> None:
        self.repo({"README.md": "[g](docs/gone.md#part)\n"}, layout=None)
        self.assertEqual(self.kinds(), [("link", "README.md", 1)])


if __name__ == "__main__":
    unittest.main()
