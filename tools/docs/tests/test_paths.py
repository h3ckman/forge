# SPDX-License-Identifier: MPL-2.0
"""docs/… paths the repo names exist (docpath); links into sibling repos resolve (sibling)."""
from __future__ import annotations

import unittest

from helpers import RepoCase, git


class DocPathTests(RepoCase):
    def kinds(self) -> list[tuple[str, int, str]]:
        return [(rel, line, msg) for _, rel, line, msg in self.findings(kinds={"docpath"})]

    def test_existing_paths_placeholders_and_other_repos_pass(self) -> None:
        self.repo({
            "docs/guides/setup.md": "# Setup\n",
            "README.md": ("See `docs/guides/setup.md#install`, `docs/guides/setup.md:12-30`, `docs/guides/`.\n"
                          "Placeholders: `docs/<area>/x.md`, `docs/reports/*.md`, `docs/…`.\n"
                          "Elsewhere: forge `docs/gone.md`, forge-ios's `docs/gone.md`, "
                          "[SlicerKit `docs/gone.md`](https://example.com), `../forge/docs/gone.md`.\n"
                          "```\ndocs/gone.md `docs/gone.md`\n```\n"
                          "Prose without code: docs/gone.md\n"),
            "docs/reports/2026-01-01-old.md": "# Old\n`docs/gone.md`\n",
            "tools/docs/tests/fixture.md": "`docs/gone.md`\n",
            "app.swift": 'let x = "docs/gone.md" // see docs/guides/setup.md\n',
            "script.py": 'PATH = "docs/gone.md"  # see docs/guides/setup.md\n',
        })
        self.assertEqual(self.kinds(), [])

    def test_paths_in_a_sibling_repos_clause_and_branch_names_pass(self) -> None:
        self.repo({
            "README.md": ("Shared plan in the `forge` repo: `docs/gone.md`.\n"
                          "SlicerKit's `docs/a.md`,\n`docs/b.md` and `docs/c.md`.\n"
                          "The private forge-business repo (`docs/d.md`).\n"
                          "Branches: `docs/agent-docs`, `feat/x`.\n"),
            "a.swift": "/// The steps (forge\n/// `docs/scanning.md`), in order.\n",
            "b.py": '"""Format:\n\n    # docs/gone.md\n"""\nX = f"## docs/gone.md"\n',
        })
        self.assertEqual(self.kinds(), [])

    def test_issue_links_dont_count_as_another_repo(self) -> None:
        self.repo({"README.md": "Built ([forge-ios#47](https://github.com/h3ckman/forge-ios/issues/47)), see `docs/gone.md`.\n"})
        self.assertEqual([(r, n) for r, n, _ in self.kinds()], [("README.md", 1)])

    def test_missing_paths_in_markdown_are_reported(self) -> None:
        self.repo({"README.md": "Intro.\nSee `docs/gone.md`, and `docs/guides/old.md:12`.\n"})
        found = self.kinds()
        self.assertEqual([(r, n) for r, n, _ in found], [("README.md", 2), ("README.md", 2)])
        self.assertIn("docs/gone.md", found[0][2])
        self.assertIn("docs/guides/old.md", found[1][2])

    def test_missing_paths_in_code_comments_are_reported(self) -> None:
        self.repo({
            "a.swift": "/* Layout:\n * docs/gone-a.md\n */\nlet a = 1 // docs/gone-b.md\n",
            "b.sh": "#!/bin/sh\n# see docs/gone-c.md\n",
            "c.xcconfig": "// docs/gone-d.md\n",
        })
        self.assertEqual(sorted((r, n) for r, n, _ in self.kinds()),
                         [("a.swift", 2), ("a.swift", 4), ("b.sh", 2), ("c.xcconfig", 1)])

    def test_yaml_and_xcode_projects_are_checked_everywhere(self) -> None:
        self.repo({
            ".github/workflows/docs.yml": "on:\n  push:\n    paths: [docs/gone.md, 'docs/**']\n",
            "App.xcodeproj/project.pbxproj": "A = {path = docs/conventions/ui.md; };\n",
        })
        self.assertEqual(sorted((r, n) for r, n, _ in self.kinds()),
                         [(".github/workflows/docs.yml", 3), ("App.xcodeproj/project.pbxproj", 1)])

    def test_exempt_paths_are_skipped(self) -> None:
        self.repo({"README.md": "`docs/gone.md`\n"}, layout='version = 1\n[exempt]\ndocpath = ["README.md"]\n')
        self.assertEqual(self.kinds(), [])


class SiblingTests(RepoCase):
    def setUp(self) -> None:
        super().setUp()
        self.sibling = self.tmp / "forge"
        (self.sibling / "docs").mkdir(parents=True)
        (self.sibling / "docs" / "here.md").write_text("# Here\n", encoding="utf-8")

    def kinds(self) -> list[tuple[str, int]]:
        return [(rel, line) for _, rel, line, _ in self.findings(kinds={"sibling"})]

    def test_links_that_resolve_pass(self) -> None:
        self.repo({
            "README.md": "[here](../forge/docs/here.md#top), `../forge/docs/here.md`, [x](../absent/x.md)\n",
            "docs/a/b.md": "[here](../../../forge/docs/here.md)\n",
        })
        self.assertEqual(self.kinds(), [])

    def test_links_that_dont_resolve_are_reported(self) -> None:
        self.repo({
            "README.md": "[gone](../forge/docs/gone.md)\nSee `../forge/docs/gone.md`.\n",
            "docs/a/b.md": "[gone](../../../forge/docs/gone.md)\n",
            "docs/reports/2026-01-01-old.md": "[gone](../../../forge/docs/gone.md) `../forge/docs/gone.md`\n",
        })
        self.assertEqual(sorted(self.kinds()), [("README.md", 1), ("README.md", 2), ("docs/a/b.md", 1),
                                                ("docs/reports/2026-01-01-old.md", 1)])

    def test_siblings_sit_beside_the_main_checkout_of_a_worktree(self) -> None:
        self.repo({"README.md": "[gone](../forge/docs/gone.md)\n"})
        self.commit()
        worktree = self.tmp / "repo" / ".claude" / "worktrees" / "w"
        git(self.root, "worktree", "add", "-q", str(worktree))
        self.root = worktree
        self.assertEqual(self.kinds(), [("README.md", 1)])


if __name__ == "__main__":
    unittest.main()
