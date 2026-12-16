# SPDX-License-Identifier: MPL-2.0
"""The layout checks: loose docs, unknown folders, small areas and deep docs."""
from __future__ import annotations

import unittest

from helpers import RepoCase

KINDS = {"loose", "folder", "area", "depth"}
LAYOUT = 'version = 1\nareas = ["guides"]\nfolders = ["plans", "decisions"]\nassets = ["docs/art"]\n'
GOOD = {
    "docs/README.md": "# Docs\n",
    "docs/roadmap.md": "# Roadmap\n",
    "docs/LICENSE": "CC BY 4.0\n",
    "docs/guides/README.md": "# Guides\n",
    "docs/guides/a.md": "# A\n",
    "docs/guides/b.md": "# B\n",
    "docs/guides/c.md": "# C\n",
    "docs/plans/p.md": "# P\n",
    "docs/plans/done/q.md": "# Q\n",
    "docs/art/x/y/z/deep.md": "# Deep\n",
}


class LayoutTests(RepoCase):
    def found(self, extra: dict[str, str] | None = None, layout: str = LAYOUT) -> list[tuple[str, str]]:
        self.repo({**GOOD, **(extra or {})}, layout=layout)
        return [(kind, path) for kind, path, _, _ in self.findings(kinds=KINDS)]

    def test_a_good_layout_is_silent(self) -> None:
        self.assertEqual(self.found(), [])

    def test_loose(self) -> None:
        self.assertEqual(self.found({"docs/notes.md": "# Notes\n"}), [("loose", "docs/notes.md")])

    def test_loose_respects_the_list_and_exempt(self) -> None:
        layout = LAYOUT + 'loose = ["README.md", "roadmap.md", "notes.md"]\n[exempt]\nloose = ["docs/x.md"]\n'
        self.assertEqual(self.found({"docs/notes.md": "# N\n", "docs/x.md": "# X\n"}, layout), [])

    def test_folder(self) -> None:
        found = self.found({"docs/misc/a.md": "# A\n", "docs/misc/b.md": "# B\n"})
        self.assertEqual(found, [("folder", "docs/misc")])

    def test_folder_skips_asset_trees(self) -> None:
        self.assertEqual(self.found({"docs/images/x.png": "png"}, LAYOUT.replace('"docs/art"', '"docs/art", "docs/images"')), [])

    def test_area(self) -> None:
        layout = LAYOUT.replace('areas = ["guides"]', 'areas = ["guides", "plans"]').replace('"plans", ', "")
        self.assertEqual(self.found(layout=layout), [("area", "docs/plans")])

    def test_area_min_docs(self) -> None:
        self.assertEqual(self.found(layout=LAYOUT + "min_docs = 4\n"), [("area", "docs/guides")])

    def test_depth(self) -> None:
        self.assertEqual(self.found({"docs/plans/done/a/b.md": "# B\n"}), [("depth", "docs/plans/done/a/b.md")])

    def test_depth_respects_max_depth(self) -> None:
        self.assertEqual(self.found({"docs/plans/done/a/b.md": "# B\n"}, LAYOUT + "max_depth = 3\n"), [])

    def test_depth_respects_exempt(self) -> None:
        layout = LAYOUT + '[exempt]\ndepth = ["docs/plans/done/*/*"]\n'
        self.assertEqual(self.found({"docs/plans/done/a/b.md": "# B\n"}, layout), [])


if __name__ == "__main__":
    unittest.main()
