# SPDX-License-Identifier: MPL-2.0
"""The naming checks: kebab-case names (name), dated reports (dated), no stutter (stutter)."""
from __future__ import annotations

import unittest

from helpers import RepoCase

NAMING = {"name", "dated", "stutter"}


class NameTests(RepoCase):
    def test_kebab_case_and_upper_stems_pass(self) -> None:
        self.repo({"docs/README.md": "# D\n", "docs/LICENSE": "x\n", "docs/guides/set-up-2.md": "# S\n",
                   "docs/guides/AGENTS.md": "# A\n", "docs/guides/img/logo.png": "x"})
        self.assertEqual(self.findings(kinds={"name"}), [])

    def test_bad_names_are_reported_and_a_folder_once(self) -> None:
        self.repo({"docs/guides/Setup.md": "# S\n", "docs/guides/set_up.md": "# S\n",
                   "docs/guides/notes.MD": "# N\n", "docs/My Notes/a.md": "# A\n", "docs/My Notes/b.md": "# B\n"})
        paths = sorted(p.removeprefix("docs/") for _, p, _, _ in self.findings(kinds={"name"}))
        self.assertEqual(paths, ["My Notes", "guides/Setup.md", "guides/notes.MD", "guides/set_up.md"])

    def test_assets_exempt_and_dotfiles_are_skipped(self) -> None:
        self.repo({"docs/art/Big_Logo.png": "x", "docs/decisions/D-01-x.md": "# D\n", "docs/guides/.DS_Store": "x",
                   "docs/reports/2026-12-12-app-icon/Icon_1.png": "x", "docs/reports/2026-12-12-app-icon.md": "# R\n"},
                  layout='version = 1\nassets = ["docs/art"]\n[exempt]\nname = ["docs/decisions/D-*.md"]\n')
        self.assertEqual(self.findings(kinds={"name"}), [])


class DatedTests(RepoCase):
    def test_good_reports_and_image_folders_pass(self) -> None:
        self.repo({"docs/reports/README.md": "# R\n", "docs/reports/2026-12-12-app-icon.md": "# R\n",
                   "docs/reports/2026-12-12-app-icon/a.png": "x"})
        self.assertEqual(self.findings(kinds={"dated"}), [])

    def test_bad_reports_are_reported(self) -> None:
        self.repo({"docs/reports/app-icon.md": "# R\n", "docs/reports/2026-02-30-x.md": "# R\n",
                   "docs/reports/2999-01-01-future.md": "# R\n", "docs/reports/2026-01-01-orphan/a.png": "x",
                   "docs/reports/images/a.png": "x"})
        paths = sorted(p.removeprefix("docs/reports/") for _, p, _, _ in self.findings(kinds={"dated"}))
        self.assertEqual(paths, ["2026-01-01-orphan", "2026-02-30-x.md", "2999-01-01-future.md", "app-icon.md",
                                 "images"])


class StutterTests(RepoCase):
    def test_distinct_names_pass(self) -> None:
        self.repo({"docs/guides/github.md": "# G\n", "docs/guides/README.md": "# G\n",
                   "docs/plans/done/phase-0.md": "# P\n", "docs/guidelines.md": "# G\n"})
        self.assertEqual(self.findings(kinds={"stutter"}), [])

    def test_names_repeating_their_folder_are_reported(self) -> None:
        self.repo({"docs/guides/guide-github.md": "# G\n", "docs/plans/phase-0-plan.md": "# P\n",
                   "docs/stories/story.md": "# S\n", "docs/plans/plans/a.md": "# A\n"})
        paths = sorted(p.removeprefix("docs/") for _, p, _, _ in self.findings(kinds={"stutter"}))
        self.assertEqual(paths, ["guides/guide-github.md", "plans/phase-0-plan.md", "plans/plans", "stories/story.md"])

    def test_exempt_paths_are_skipped(self) -> None:
        self.repo({"docs/plans/phase-0-plan.md": "# P\n"},
                  layout='version = 1\n[exempt]\nstutter = ["docs/plans/*"]\n')
        self.assertEqual(self.findings(kinds={"stutter"}), [])


if __name__ == "__main__":
    unittest.main()
