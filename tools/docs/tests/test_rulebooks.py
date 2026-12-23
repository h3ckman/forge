# SPDX-License-Identifier: MPL-2.0
"""Rulebooks (rule, rules-index), the instruction files' caps (cap, front-door), and doc length."""
from __future__ import annotations

import unittest

from helpers import RepoCase

GOOD_BOOK = """---
title: UI
---
# UI rules

Intro.

## Layout

### 1. Use the standard controls

Text.

**Check:** no custom pills.

### 2. Lay out by size class

**Check:** previews at every class.
"""

INDEX = """# Conventions

| Rulebook | What |
|---|---|
| [UI](docs/conventions/ui.md) | screens |
"""


def lines(n: int, first: str = "# Doc") -> str:
    return first + "\n" + "x\n" * (n - 1)


class RuleTests(RepoCase):
    def rule_findings(self, text: str) -> list[tuple[int, str]]:
        self.repo({"docs/conventions/ui.md": text})
        return [(line, m) for _, _, line, m in self.findings(kinds={"rule"})]

    def test_a_good_rulebook_passes(self) -> None:
        self.assertEqual(self.rule_findings(GOOD_BOOK), [])

    def test_a_rulebook_without_rules_passes(self) -> None:
        self.assertEqual(self.rule_findings("# Notes\n\n## Topic\n\nText.\n"), [])

    def test_readme_is_not_a_rulebook(self) -> None:
        self.repo({"docs/conventions/README.md": "# Conventions\n\n### Notes\n"})
        self.assertEqual(self.findings(kinds={"rule"}), [])

    def test_a_heading_that_isnt_a_rule(self) -> None:
        found = self.rule_findings(GOOD_BOOK + "\n### Notes\n")
        self.assertEqual([n for n, _ in found], [20])

    def test_headings_in_code_fences_count(self) -> None:
        found = self.rule_findings(GOOD_BOOK + "\n```\n### Example\n```\n")
        # Line 21 isn't a rule, and the fence it opened leaves rule 2 at line 16 without a last Check line.
        self.assertEqual([n for n, _ in found], [16, 21])

    def test_a_repeated_number_names_the_first(self) -> None:
        found = self.rule_findings(GOOD_BOOK + "\n### 1. Again\n\n**Check:** it.\n")
        self.assertEqual(len(found), 1)
        self.assertIn("line 10", found[0][1])

    def test_a_rule_before_any_topic(self) -> None:
        found = self.rule_findings("# UI\n\n### 1. Early\n\n**Check:** it.\n\n## Topic\n")
        self.assertEqual([n for n, _ in found], [3])

    def test_missing_empty_and_extra_check_lines(self) -> None:
        text = ("# UI\n\n## Topic\n\n### 1. No check\n\nText.\n\n### 2. Empty check\n\n**Check:**\n\n"
                "### 3. Check not last\n\n**Check:** it.\n\nMore text.\n\n### 4. Two checks\n\n**Check:** a.\n**Check:** b.\n")
        found = self.rule_findings(text)
        self.assertEqual([n for n, _ in found], [5, 9, 13, 19])

    def test_a_second_title_line_is_reported_even_in_a_fence(self) -> None:
        text = GOOD_BOOK.replace("Text.\n", "```sh\n# a shell comment\n```\n")
        found = self.rule_findings(text)
        self.assertEqual([n for n, _ in found], [13])

    def test_a_title_line_doesnt_end_a_rule(self) -> None:
        # The heading at line 5 would otherwise end rule 1 before its Check line.
        found = self.rule_findings("# UI\n\n## A\n\n### 1. One\n\n# Retitled\n\n**Check:** it.\n")
        self.assertEqual([n for n, _ in found], [7])

    def test_missing_numbers_are_reported_order_isnt(self) -> None:
        text = "# UI\n\n## A\n\n### 4. Four\n\n**Check:** it.\n\n### 2. Two\n\n**Check:** it.\n"
        found = self.rule_findings(text)
        self.assertEqual([(n, m[:17]) for n, m in found], [(1, "rule 1 is missing"), (1, "rule 3 is missing")])

    def test_a_split_rulebook_is_numbered_as_one(self) -> None:
        self.repo({"docs/conventions/ui.md": "# UI\n\n## A\n\n### 1. One\n\n**Check:** it.\n",
                   "docs/conventions/ui-more.md": "# More UI\n\n## B\n\n### 3. Three\n\n**Check:** it.\n\n"
                                                  "### 1. Again\n\n**Check:** it.\n",
                   "docs/conventions/uikit.md": "# UIKit\n\n## C\n\n### 2. Two\n\n**Check:** it.\n"})
        found = sorted((p, n, m[:28]) for _, p, n, m in self.findings(kinds={"rule"}))
        self.assertEqual(found, [("docs/conventions/ui-more.md", 9, "rule 1 is numbered again (fi"),
                                 ("docs/conventions/ui.md", 1, "rule 2 is missing: a retired"),
                                 ("docs/conventions/uikit.md", 1, "rule 1 is missing: a retired")])
        again = [m for _, p, _, m in self.findings(kinds={"rule"}) if p.endswith("ui-more.md")]
        self.assertIn("docs/conventions/ui.md, line 5", again[0])

    def test_a_part_without_its_rulebook_stands_alone(self) -> None:
        found = self.rule_findings("# UI\n\n## A\n\n### 1. One\n\n**Check:** it.\n")
        self.repo({"docs/conventions/code-style.md": "# Code\n\n## A\n\n### 2. Two\n\n**Check:** it.\n"})
        self.assertEqual(found, [])
        self.assertEqual([(p, m[:17]) for _, p, _, m in self.findings(kinds={"rule"})],
                         [("docs/conventions/code-style.md", "rule 1 is missing")])

    def test_a_rule_ends_at_a_topic(self) -> None:
        found = self.rule_findings("# UI\n\n## A\n\n### 1. One\n\n**Check:** it.\n\n## B\n\nTopic text.\n")
        self.assertEqual(found, [])


class IndexTests(RepoCase):
    def index_findings(self, files: dict[str, str]) -> list[tuple[int, str]]:
        self.repo(files)
        return [(line, m) for _, _, line, m in self.findings(kinds={"rules-index"})]

    def test_a_complete_index_passes(self) -> None:
        self.assertEqual(self.index_findings({"CONVENTIONS.md": INDEX, "docs/conventions/ui.md": GOOD_BOOK,
                                              "docs/conventions/README.md": "# Conventions\n"}), [])

    def test_no_index_no_check(self) -> None:
        self.assertEqual(self.index_findings({"docs/conventions/ui.md": GOOD_BOOK}), [])

    def test_an_unlisted_rulebook_and_a_row_that_isnt_one(self) -> None:
        index = INDEX + "| [Guide](docs/guides/x.md) | other |\n"
        found = self.index_findings({"CONVENTIONS.md": index, "docs/conventions/ui.md": GOOD_BOOK,
                                     "docs/conventions/code.md": "# Code\n", "docs/guides/x.md": "# X\n"})
        self.assertEqual(sorted(n for n, _ in found), [1, 6])
        self.assertTrue(any("docs/conventions/code.md" in m for _, m in found))


class CapTests(RepoCase):
    def test_under_the_caps_passes(self) -> None:
        self.repo({"AGENTS.md": lines(80), "CLAUDE.md": "# Claude\n\n@AGENTS.md\n", "CONVENTIONS.md": INDEX,
                   "docs/conventions/ui.md": GOOD_BOOK})
        self.assertEqual(self.findings(kinds={"cap", "front-door"}), [])

    def test_over_the_caps(self) -> None:
        self.repo({"AGENTS.md": lines(81), "CLAUDE.md": "# Claude\n@AGENTS.md\n" + "x\n" * 30,
                   "CONVENTIONS.md": INDEX + "\n" * 150, "docs/conventions/ui.md": GOOD_BOOK + "\n" * 400})
        found = sorted(p for _, p, _, _ in self.findings(kinds={"cap"}))
        self.assertEqual(found, ["AGENTS.md", "CLAUDE.md", "CONVENTIONS.md", "docs/conventions/ui.md"])

    def test_caps_come_from_the_layout(self) -> None:
        self.repo({"AGENTS.md": lines(81)}, layout="version = 1\n[caps]\nagents = 100\n")
        self.assertEqual(self.findings(kinds={"cap"}), [])

    def test_front_door_missing(self) -> None:
        self.repo({"CLAUDE.md": "# Claude\n\nRead AGENTS.md.\n@AGENTS.md\n"})
        self.assertEqual([(p, n) for _, p, n, _ in self.findings(kinds={"front-door"})], [("CLAUDE.md", 3)])

    def test_exempt_skips_cap_and_front_door(self) -> None:
        self.repo({"CLAUDE.md": lines(40)}, layout='version = 1\n[exempt]\ncap = ["CLAUDE.md"]\nfront-door = ["CLAUDE.md"]\n')
        self.assertEqual(self.findings(kinds={"cap", "front-door"}), [])



class ClaudeMdTests(RepoCase):
    """forge DOC-14 (h3ckman/forge#386): CLAUDE.md is the one line @AGENTS.md, beside an AGENTS.md."""

    def claude_md(self, files: dict[str, str], layout: str = "version = 1\n") -> list[tuple[str, int]]:
        self.repo(files, layout=layout)
        return [(p, n) for _, p, n, _ in self.findings(kinds={"claude-md"})]

    def test_the_one_line_passes(self) -> None:
        self.assertEqual(self.claude_md({"AGENTS.md": "# Guide\n", "CLAUDE.md": "@AGENTS.md\n"}), [])

    def test_more_than_the_import_warns_at_the_first_other_line(self) -> None:
        self.assertEqual(self.claude_md({"AGENTS.md": "# Guide\n", "CLAUDE.md": "# CLAUDE.md\n\n@AGENTS.md\n\n- a line\n"}),
                         [("CLAUDE.md", 1)])
        self.assertEqual(self.claude_md({"AGENTS.md": "# Guide\n", "CLAUDE.md": "@AGENTS.md\n\n## Claude Code only\n"}),
                         [("CLAUDE.md", 3)])

    def test_agents_md_without_claude_md_warns(self) -> None:
        self.assertEqual(self.claude_md({"AGENTS.md": "# Guide\n"}), [("AGENTS.md", 1)])

    def test_a_repo_with_neither_says_nothing(self) -> None:
        self.assertEqual(self.claude_md({"docs/README.md": "# Docs\n"}), [])

    def test_it_is_a_warning_and_front_door_still_fails(self) -> None:
        self.repo({"AGENTS.md": "# Guide\n", "CLAUDE.md": "# C\nRead AGENTS.md.\n@AGENTS.md\n"},
                  layout='version = 1\nfail = ["front-door"]\n')
        found = {k for k, *_ in self.findings()}
        self.assertEqual({"front-door", "claude-md"} & found, {"front-door", "claude-md"})
        self.assertIn("front-door", self.failing())
        self.assertNotIn("claude-md", self.failing())

    def test_exempt_skips_it(self) -> None:
        self.assertEqual(self.claude_md({"AGENTS.md": "# Guide\n", "CLAUDE.md": "@AGENTS.md\nmore\n"},
                                        layout='version = 1\n[exempt]\nclaude-md = ["CLAUDE.md"]\n'), [])

class LengthTests(RepoCase):
    def length_paths(self, files: dict[str, str], layout: str = "version = 1\n", *argv: str) -> list[str]:
        self.repo(files, layout=layout)
        return sorted(p for _, p, _, _ in self.findings(*argv, kinds={"length"}))

    def test_short_docs_pass_and_long_ones_warn_once(self) -> None:
        self.assertEqual(self.length_paths({"docs/a.md": lines(700), "docs/b.md": lines(701)}), ["docs/b.md"])

    def test_cap_comes_from_the_layout(self) -> None:
        self.assertEqual(self.length_paths({"docs/b.md": lines(701)}, "version = 1\n[caps]\ndoc = 800\n"), [])

    def test_rulebooks_templates_and_exempt_globs_are_skipped(self) -> None:
        files = {"docs/conventions/ui.md": GOOD_BOOK + "\n" * 701, "docs/templates/t.md": lines(701),
                 "docs/big.md": lines(701), "docs/other.md": lines(701)}
        found = self.length_paths(files, 'version = 1\n[exempt]\nlength = ["docs/other.md"]\n', "--exempt", "docs/big.md")
        self.assertEqual(found, [])

    def test_generated_on_the_first_line_or_in_frontmatter(self) -> None:
        files = {"docs/first.md": lines(701, "# Options (generated)"),
                 "docs/front.md": "---\ngenerated: tools/gen.py\n---\n" + "x\n" * 701,
                 "docs/third.md": "# Title\n\n<!-- generated by a tool -->\n" + "x\n" * 701}
        self.assertEqual(self.length_paths(files), ["docs/third.md"])

    def test_message_matches_core(self) -> None:
        self.repo({"docs/b.md": lines(701)})
        self.assertTrue(self.findings(kinds={"length"})[0][3].startswith(
                         "701 lines, over 700 (the rule's limit is about 1000): split it or move history out"))


if __name__ == "__main__":
    unittest.main()
