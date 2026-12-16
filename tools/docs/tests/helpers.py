# SPDX-License-Identifier: MPL-2.0
"""Fixture repos for the docs check's tests: a temporary git repo built from a dict of files."""
from __future__ import annotations

import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

import check  # noqa: E402

LAYOUT = 'version = 1\n'


def git(root: Path, *args: str) -> str:
    env = {"GIT_AUTHOR_NAME": "t", "GIT_AUTHOR_EMAIL": "t@example.com", "GIT_COMMITTER_NAME": "t",
           "GIT_COMMITTER_EMAIL": "t@example.com", "GIT_CONFIG_GLOBAL": "/dev/null", "GIT_CONFIG_NOSYSTEM": "1",
           "PATH": "/usr/bin:/bin:/usr/local/bin:/opt/homebrew/bin", "HOME": str(root)}
    return subprocess.run(["git", "-C", str(root), *args], check=True, capture_output=True, text=True, env=env).stdout


class RepoCase(unittest.TestCase):
    """A test case with `self.repo(files)`, `self.commit()` and `self.findings(...)`."""

    def setUp(self) -> None:
        self.tmp = Path(tempfile.mkdtemp(prefix="docs-check-"))
        self.root = self.tmp / "repo"
        self.root.mkdir()
        git(self.root, "init", "-q", "-b", "main")

    def tearDown(self) -> None:
        shutil.rmtree(self.tmp, ignore_errors=True)

    def repo(self, files: dict[str, str], layout: str | None = LAYOUT) -> Path:
        """Write files (path -> text) into the repo; `layout` is docs/layout.toml (None: no file).
        The layout checks need tomllib, so on Python before 3.11 a test with a layout file is skipped."""
        if layout is not None and sys.version_info < (3, 11):
            self.skipTest("docs/layout.toml needs Python 3.11 or later")
        if layout is not None:
            files = {"docs/layout.toml": layout, **files}
        for rel, text in files.items():
            path = self.root / rel
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(text, encoding="utf-8")
        return self.root

    def write(self, rel: str, text: str) -> None:
        path = self.root / rel
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text, encoding="utf-8")

    def commit(self, message: str = "c") -> str:
        git(self.root, "add", "-A")
        git(self.root, "commit", "-q", "-m", message)
        return git(self.root, "rev-parse", "HEAD").strip()

    def stage(self) -> None:
        git(self.root, "add", "-A")

    def findings(self, *argv: str, kinds: set[str] | None = None) -> list[tuple[str, str, int, str]]:
        """The findings for this repo, optionally only of `kinds`."""
        found, _ = check.collect(check.parse([str(self.root), *argv]))
        return [f for f in found if kinds is None or f[0] in kinds]

    def failing(self, *argv: str) -> set[str]:
        return check.collect(check.parse([str(self.root), *argv]))[1]
