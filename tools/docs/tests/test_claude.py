# SPDX-License-Identifier: MPL-2.0
"""What Claude Code can't load as written: paths with spaces, split or quoted @ imports, long rules.
These run in every repo, so the fixtures have no layout file and run on Python 3.9 too."""
from __future__ import annotations

import os
import unittest

from helpers import RepoCase

KINDS = {"path-space", "import-space", "import-quoted", "rule-size"}


class ClaudeCase(RepoCase):
    def found(self) -> list[tuple[str, str, int]]:
        self.commit()
        return sorted((k, rel, n) for k, rel, n, _ in self.findings(kinds=KINDS))


class PathSpaceTests(ClaudeCase):
    def test_clean_paths_pass(self) -> None:
        self.repo({"docs/a-b.md": "# A\n", ".claude/rules/x.md": "# X\n"}, layout=None)
        self.assertEqual(self.found(), [])

    def test_one_warning_per_topmost_name_with_a_space(self) -> None:
        self.repo({"Design Docs/a.md": "# A\n", "Design Docs/b c.md": "# B\n",
                   "third_party/My File.txt": "x\n", ".claude/rules/a b.md": "# R\n"}, layout=None)
        self.assertEqual(self.found(), [("path-space", ".claude/rules/a b.md", 1),
                                        ("path-space", "Design Docs", 1),
                                        ("path-space", "third_party/My File.txt", 1)])


class ImportTests(ClaudeCase):
    def test_imports_that_resolve_or_arent_imports_pass(self) -> None:
        self.repo({
            "CLAUDE.md": "@AGENTS.md\n",
            "AGENTS.md": ("Read @Design\\ Docs/a.md first.\n"
                          "Not imports: `@Design Docs/a.md`, mail me at a@b.example docs/x.md.\n"
                          "<!-- @Design Docs/a.md -->\n"
                          "<!--\n@Design Docs/a.md\n-->\n"
                          "```\n@Design Docs/a.md\n\"@x.md\"\n```\n"
                          "Use @MainActor final classes.\n"),
            "Design Docs/a.md": "# A\n",
        }, layout=None)
        self.assertEqual([k for k in self.found() if k[0] != "path-space"], [])

    def test_an_unescaped_space_warns(self) -> None:
        self.repo({"CLAUDE.md": "# Repo\n\n@Design Docs/a.md\nSee @Release Notes/v1.md.\n",
                   "Design Docs/a.md": "# A\n"}, layout=None)
        self.assertEqual([k for k in self.found() if k[0] != "path-space"],
                         [("import-space", "CLAUDE.md", 3), ("import-space", "CLAUDE.md", 4)])

    def test_each_quoted_form_warns(self) -> None:
        self.repo({"AGENTS.md": "\"@a.md\"\n'@a.md'\n@\"a.md\"\n@'a.md'\n", "a.md": "# A\n"}, layout=None)
        self.assertEqual(self.found(), [("import-quoted", "AGENTS.md", n) for n in (1, 2, 3, 4)])

    def test_rules_and_imported_files_are_checked_up_to_four_hops(self) -> None:
        files = {".claude/rules/r.md": "@../../notes/h1.md\n"}
        for hop in range(1, 6):
            files[f"notes/h{hop}.md"] = f"@h{hop + 1}.md\n\"@q{hop}.md\"\n"
        self.repo(files, layout=None)
        self.assertEqual([rel for _, rel, _ in self.found()], [f"notes/h{hop}.md" for hop in range(1, 5)])

    def test_imports_out_of_the_repo_are_not_followed(self) -> None:
        self.repo({"CLAUDE.md": "@~/x.md\n@/etc/hosts\n@../outside.md\n"}, layout=None)
        (self.tmp / "outside.md").write_text("\"@q.md\"\n", encoding="utf-8")
        self.assertEqual(self.found(), [])

    @unittest.skipUnless(hasattr(os, "symlink"), "needs symlinks")
    def test_a_linked_folder_of_rules_is_read(self) -> None:
        shared = self.tmp / "shared"
        shared.mkdir()
        (shared / "s.md").write_text("'@x.md'\n", encoding="utf-8")
        (self.root / ".claude").mkdir()
        os.symlink(shared, self.root / ".claude/rules")
        self.assertEqual(self.found(), [("import-quoted", ".claude/rules/s.md", 1)])


class RuleSizeTests(ClaudeCase):
    def test_40000_characters_pass(self) -> None:
        self.repo({".claude/rules/r.md": "x" * 40_000}, layout=None)
        self.assertEqual(self.found(), [])

    def test_a_final_newline_counts(self) -> None:
        self.repo({".claude/rules/r.md": "x" * 40_000 + "\n"}, layout=None)
        self.assertEqual(self.found(), [("rule-size", ".claude/rules/r.md", 1)])

    def test_an_import_ending_a_sentence_is_followed(self) -> None:
        self.repo({"CLAUDE.md": "Read @notes/a.md.\n", "notes/a.md": "\"@b.md\"\n"}, layout=None)
        self.assertEqual(self.found(), [("import-quoted", "notes/a.md", 1)])

    def test_40001_characters_warn(self) -> None:
        self.repo({".claude/rules/r.md": "x" * 40_001, "pkg/CLAUDE.md": "y" * 40_001}, layout=None)
        self.assertEqual(self.found(), [("rule-size", ".claude/rules/r.md", 1), ("rule-size", "pkg/CLAUDE.md", 1)])



class AgentsRulesTests(ClaudeCase):
    """The kit's rules live in .agents/rules/, with .claude/rules/ linking to them (h3ckman/forge#386)."""

    def found(self) -> list[tuple[str, str, int]]:
        self.commit()
        return sorted((k, rel, n) for k, rel, n, _ in self.findings(kinds=KINDS | {"rule-home"}))

    def link(self, rel: str, target: str) -> None:
        path = self.root / rel
        path.parent.mkdir(parents=True, exist_ok=True)
        os.symlink(target, path)

    def test_agents_md_and_linked_rules_pass(self) -> None:
        self.repo({"AGENTS.md": "# Guide\n", "CLAUDE.md": "@AGENTS.md\n", ".agents/rules/r.md": "# R\n"}, layout=None)
        self.link(".claude/rules/r.md", "../../.agents/rules/r.md")
        self.assertEqual(self.found(), [])

    def test_an_oversized_agents_rule_warns(self) -> None:
        self.repo({".agents/rules/r.md": "x" * 40_001}, layout=None)
        self.assertEqual(self.found(), [("rule-size", ".agents/rules/r.md", 1)])

    def test_an_oversized_rule_reached_by_a_link_warns_once(self) -> None:
        self.repo({".agents/rules/r.md": "x" * 40_001}, layout=None)
        self.link(".claude/rules/r.md", "../../.agents/rules/r.md")
        self.assertEqual([k for k, _, _ in self.found()], ["rule-size"])

    def test_a_plain_file_in_claude_rules_warns(self) -> None:
        self.repo({".claude/rules/own.md": "# Own\n"}, layout=None)
        self.assertEqual(self.found(), [("rule-home", ".claude/rules/own.md", 1)])

    def test_a_repo_rulebook_link_passes(self) -> None:
        self.repo({"docs/conventions/ui.md": "# UI\n"}, layout=None)
        self.link(".claude/rules/ui.md", "../../docs/conventions/ui.md")
        self.assertEqual(self.found(), [])

    def test_a_file_the_kit_pins_is_the_kit_checks(self) -> None:
        self.repo({".claude/rules/ci.md": "# CI\n",
                   ".claude/kit.json": '{"version": "1.5.0", "commit": "c", "files": {".claude/rules/ci.md": {"mode": "100644", "blob": "b"}}}\n'},
                  layout=None)
        self.assertEqual(self.found(), [])

if __name__ == "__main__":
    unittest.main()
