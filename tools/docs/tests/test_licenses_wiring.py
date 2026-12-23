# SPDX-License-Identifier: MPL-2.0
"""The licenses check as tools/claude/check.sh runs it (D-73): under its own name, with --only licenses and
whenever kit is asked for, gently without a list, never a skip, and a failure without python3."""
from __future__ import annotations

import json
import os
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path

from helpers import git

FORGE = Path(__file__).resolve().parents[3]
CHECK = FORGE / "tools" / "claude" / "check.sh"


class Wiring(unittest.TestCase):
    def setUp(self) -> None:
        self.tmp = Path(tempfile.mkdtemp(prefix="licenses-wiring-"))
        self.root = self.tmp / "repo"
        self.root.mkdir()
        git(self.root, "init", "-q", "-b", "main")
        # The check as a kit release copies it into a repo other than forge: scripts/docs-check/.
        copy = self.root / "scripts" / "docs-check"
        copy.mkdir(parents=True)
        shutil.copy(FORGE / "tools" / "docs" / "check.py", copy / "check.py")
        shutil.copytree(FORGE / "tools" / "docs" / "checks", copy / "checks", ignore=shutil.ignore_patterns("__pycache__"))

    def tearDown(self) -> None:
        shutil.rmtree(self.tmp, ignore_errors=True)

    def files(self, files: dict[str, str]) -> None:
        for rel, text in files.items():
            path = self.root / rel
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(text, encoding="utf-8")
        git(self.root, "add", "-A")
        git(self.root, "commit", "-q", "-m", "c")

    def run_check(self, *args: str, path: str | None = None) -> subprocess.CompletedProcess:
        env = {**os.environ, "GIT_CONFIG_GLOBAL": "/dev/null", "GIT_CONFIG_NOSYSTEM": "1"}
        if path is not None:
            env["PATH"] = path
        return subprocess.run(["bash", str(CHECK), *args], cwd=self.root, capture_output=True, text=True, env=env)

    def listed(self) -> str:
        return json.dumps({"version": 1, "repo": "h3ckman/example", "products": {}, "components": []})

    def test_an_unlisted_folder_fails_under_its_own_name(self) -> None:
        self.files({"third-party.json": self.listed(), "third_party/thing/a.c": "x"})
        out = self.run_check("--only", "licenses", "--all")
        self.assertEqual(out.returncode, 1, out.stdout + out.stderr)
        self.assertIn("FAIL  licenses", out.stdout)
        self.assertIn("third_party/thing", out.stdout)

    def test_kit_runs_it_too(self) -> None:
        self.files({"third-party.json": self.listed(), "third_party/thing/a.c": "x"})
        for only in ("kit", "docs,kit"):
            with self.subTest(only):
                out = self.run_check("--only", only, "--all")
                self.assertIn("FAIL  licenses", out.stdout)
                self.assertEqual(out.returncode, 1, out.stdout)

    def test_staged(self) -> None:
        self.files({"third-party.json": self.listed(), "README.md": "x\n"})
        (self.root / "third_party" / "thing").mkdir(parents=True)
        (self.root / "third_party" / "thing" / "a.c").write_text("x")
        git(self.root, "add", "third_party/thing/a.c")
        out = self.run_check("--staged", "--only", "licenses")
        self.assertIn("FAIL  licenses", out.stdout)

    def test_a_listed_repo_passes(self) -> None:
        self.files({"third-party.json": self.listed(), "README.md": "x\n"})
        out = self.run_check("--only", "licenses", "--all")
        self.assertEqual(out.returncode, 0, out.stdout + out.stderr)
        self.assertIn("ok    licenses", out.stdout)

    def test_gently_without_a_list(self) -> None:
        self.files({"third_party/thing/a.c": "x", "third_party/other/b.c": "x"})
        out = self.run_check("--only", "licenses", "--all")
        self.assertEqual(out.returncode, 0, out.stdout + out.stderr)
        warns = [line for line in out.stdout.splitlines() if line.startswith("warn  licenses")]
        self.assertEqual(len(warns), 3, out.stdout)
        self.assertIn("would fail: 2 folders; required from kit 2.0.0", out.stdout)
        self.assertNotIn("skip", out.stdout)

    def test_skip_licenses_leaves_it_out_and_skip_kit_does_not(self) -> None:
        self.files({"third-party.json": self.listed(), "third_party/thing/a.c": "x"})
        self.assertNotIn("licenses", self.run_check("--all", "--only", "licenses,json", "--skip", "licenses").stdout)
        self.assertIn("FAIL  licenses", self.run_check("--all", "--only", "licenses", "--skip", "kit").stdout)

    def test_other_checks_do_not_run_it(self) -> None:
        self.files({"third-party.json": self.listed(), "third_party/thing/a.c": "x", "a.json": "{}"})
        self.assertNotIn("licenses", self.run_check("--all", "--only", "json").stdout)

    def test_without_python3_it_fails(self) -> None:
        self.files({"third-party.json": self.listed(), "README.md": "x\n"})
        bin_dir = self.tmp / "bin"
        bin_dir.mkdir()
        for folder in ("/bin", "/usr/bin", "/usr/local/bin", "/opt/homebrew/bin"):
            if not os.path.isdir(folder):
                continue
            for name in os.listdir(folder):
                if name.startswith("python") or os.path.lexists(bin_dir / name):
                    continue
                (bin_dir / name).symlink_to(os.path.join(folder, name))
        out = self.run_check("--only", "licenses", "--all", path=str(bin_dir))
        self.assertEqual(out.returncode, 1, out.stdout + out.stderr)
        self.assertIn("FAIL  licenses", out.stdout)
        self.assertIn("python3", out.stdout)
        self.assertNotIn("skip", out.stdout)


if __name__ == "__main__":
    unittest.main()
