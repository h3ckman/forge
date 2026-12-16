# SPDX-License-Identifier: MPL-2.0
"""docs/layout.toml: read, defaults, mistakes reported, and no layout checks without it."""
from __future__ import annotations

import subprocess
import sys
import unittest
from pathlib import Path

from helpers import RepoCase, check


class LayoutFileTests(RepoCase):
    def test_no_layout_file_runs_only_the_core_checks(self) -> None:
        self.repo({"docs/README.md": "# Docs\n", "docs/loose.md": "# Loose\n"}, layout=None)
        self.assertEqual(self.findings(), [])

    def test_no_layout_file_never_imports_tomllib(self) -> None:
        # Python before 3.11 has no tomllib, and repos without a layout file must still run there.
        self.repo({"docs/README.md": "# Docs\n"}, layout=None)
        code = ("import sys; sys.path.insert(0, sys.argv[1]); import check; "
                "check.collect(check.parse([sys.argv[2]])); print('tomllib' in sys.modules)")
        out = subprocess.run([sys.executable, "-c", code, str(Path(check.__file__).parent), str(self.root)],
                             check=True, capture_output=True, text=True).stdout
        self.assertEqual(out.strip(), "False")

    @unittest.skipIf(sys.version_info >= (3, 11), "Python 3.11 and later read the layout file")
    def test_before_python_3_11_a_layout_file_gives_one_warning_even_strict(self) -> None:
        self.write("docs/layout.toml", "version = 1\n")
        self.write("docs/loose.md", "# Loose\n")
        self.assertEqual([k for k, *_ in self.findings()], ["layout-skipped"])
        result = subprocess.run([sys.executable, str(Path(check.__file__)), str(self.root), "--strict"],
                                capture_output=True, text=True)
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertIn("warning [layout-skipped] layout checks skipped: they need Python 3.11+; CI runs them",
                      result.stdout)

    def test_a_good_layout_file_is_silent(self) -> None:
        self.repo({"docs/README.md": "# Docs\n"}, layout='version = 1\nfail = ["loose"]\n[caps]\ndoc = 500\n')
        self.assertEqual(self.findings(kinds={"layout"}), [])
        self.assertIn("loose", self.failing())

    def test_unknown_keys_and_names_are_reported_and_fail(self) -> None:
        self.repo({"docs/README.md": "# Docs\n"},
                  layout='version = 2\nfolder = []\nfail = ["lose"]\n[caps]\nagent = 1\n[exempt]\nnames = []\n')
        messages = [m for _, _, _, m in self.findings(kinds={"layout"})]
        self.assertEqual(len(messages), 5, messages)
        self.assertIn("layout", self.failing())

    def test_a_broken_file_is_reported(self) -> None:
        self.repo({"docs/README.md": "# Docs\n"}, layout="version = \n")
        self.assertEqual([k for k, *_ in self.findings(kinds={"layout"})], ["layout"])


class CitationTests(RepoCase):
    def test_another_repo_cites_forge_doc_rules(self) -> None:
        self.repo({"docs/README.md": "# Docs\n", "docs/loose.md": "# Loose\n"})
        (message,) = [m for _, _, _, m in self.findings(kinds={"loose"})]
        self.assertTrue(message.endswith("(forge DOC-12)"), message)

    def test_forge_cites_its_own_doc_rules(self) -> None:
        self.repo({"docs/README.md": "# Docs\n", "docs/loose.md": "# Loose\n", "tools/docs/check.py": "\n"})
        (message,) = [m for _, _, _, m in self.findings(kinds={"loose"})]
        self.assertTrue(message.endswith("(DOC-12)") and "forge DOC" not in message, message)

    def test_without_a_layout_file_messages_are_unchanged(self) -> None:
        self.repo({"docs/plans/x.md": "# X\n"}, layout=None)
        (message,) = [m for _, _, _, m in self.findings(kinds={"status"})]
        self.assertNotIn("DOC-", message)


if __name__ == "__main__":
    unittest.main()
