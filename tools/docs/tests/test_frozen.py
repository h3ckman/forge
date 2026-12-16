# SPDX-License-Identifier: MPL-2.0
"""frozen: reports and finished plans change only in their link targets."""
from __future__ import annotations

import unittest

from helpers import RepoCase, git

PLAN = "# A\n\n**Status:** in progress\n\n" + "".join(f"- step {n}\n" for n in range(20))
REPORT = "docs/reports/2026-01-01-survey.md"
TEXT = "# Survey\n\nWe looked at [the plan](../plans/a.md) and found two things.\n\n[ref]: ../plans/a.md\n"


class FrozenTests(RepoCase):
    def setUp(self) -> None:
        super().setUp()
        self.repo({REPORT: TEXT, "docs/plans/a.md": PLAN})
        self.base = self.commit()

    def frozen(self, *argv: str) -> list[tuple[str, str, int, str]]:
        return self.findings(*argv, kinds={"frozen"})

    def test_a_link_target_fix_passes_staged_and_since(self) -> None:
        self.write(REPORT, TEXT.replace("../plans/a.md", "../plans/done/a.md"))
        self.stage()
        self.assertEqual(self.frozen("--staged"), [])
        self.commit()
        self.assertEqual(self.frozen("--since", self.base), [])

    def test_a_text_change_fails_at_its_line(self) -> None:
        self.write(REPORT, TEXT.replace("two things", "three things"))
        self.stage()
        found = self.frozen("--staged")
        self.assertEqual([(rel, line) for _, rel, line, _ in found], [(REPORT, 3)])
        self.commit()
        self.assertEqual(len(self.frozen("--since", self.base)), 1)

    def test_link_text_changes_fail(self) -> None:
        self.write(REPORT, TEXT.replace("[the plan]", "[the old plan]"))
        self.stage()
        self.assertEqual(len(self.frozen("--staged")), 1)

    def test_a_plan_moved_in_with_edits_passes(self) -> None:
        (self.root / "docs/plans/done").mkdir()
        git(self.root, "mv", "docs/plans/a.md", "docs/plans/done/a.md")
        self.write("docs/plans/done/a.md", PLAN.replace("in progress", "done\n**Outcome:** shipped"))
        self.stage()
        self.assertEqual(self.frozen("--staged"), [])
        self.commit()
        self.assertEqual(self.frozen("--since", self.base), [])

    def test_a_new_report_passes(self) -> None:
        self.write("docs/reports/2026-02-01-new.md", "# New\n")
        self.stage()
        self.assertEqual(self.frozen("--staged"), [])

    def test_a_deletion_fails(self) -> None:
        git(self.root, "rm", "-q", REPORT)
        found = self.frozen("--staged")
        self.assertEqual([rel for _, rel, _, _ in found], [REPORT])
        self.assertIn("deleted", found[0][3])

    def test_moves_within_and_out_fail(self) -> None:
        git(self.root, "mv", REPORT, "docs/reports/2026-01-01-renamed.md")
        self.assertIn("within", self.frozen("--staged")[0][3])
        git(self.root, "mv", "docs/reports/2026-01-01-renamed.md", "docs/research-survey.md")
        self.assertIn("moved out", self.frozen("--staged")[0][3])

    def test_exempt_paths_are_skipped(self) -> None:
        self.write("docs/layout.toml", 'version = 1\n[exempt]\nfrozen = ["docs/reports/*"]\n')
        self.write(REPORT, "# Rewritten\n")
        self.stage()
        self.assertEqual(self.frozen("--staged"), [])

    def test_nothing_without_staged_or_since(self) -> None:
        self.write(REPORT, "# Rewritten\n")
        self.stage()
        self.assertEqual(self.frozen(), [])


if __name__ == "__main__":
    unittest.main()
