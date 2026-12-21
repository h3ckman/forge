# SPDX-License-Identifier: MPL-2.0
"""Offline tests for ghlib and family.json, and setup.py's dry run: python3 -m unittest discover -s tools/github"""
from __future__ import annotations

import json
import os
import subprocess
import sys
import tempfile
import unittest

from ghlib import PRODUCTS, REPO_KEYS, FamilyError, family_repos, full_repo, load_family, parse_ref, repo_name
from standin import HERE, PROJECT, StandIn


class RepoNameTests(unittest.TestCase):
    def test_earlier_names_of_sampo_3d_resolve(self) -> None:
        for old in ("ViewportKit", "forge-core", "sampo-3d"):
            self.assertEqual(repo_name(old), "sampo-3d")
            self.assertEqual(full_repo(old), "h3ckman/sampo-3d")
            self.assertEqual(full_repo(f"h3ckman/{old}"), "h3ckman/sampo-3d")
            self.assertEqual(parse_ref(f"{old}#9"), ("h3ckman/sampo-3d", 9))
            self.assertEqual(parse_ref(f"h3ckman/{old}#9"), ("h3ckman/sampo-3d", 9))
        self.assertEqual(parse_ref("https://github.com/h3ckman/ViewportKit/issues/39"), ("h3ckman/sampo-3d", 39))

    def test_other_repos_and_owners_are_left_alone(self) -> None:
        self.assertEqual(full_repo("forge-ios"), "h3ckman/forge-ios")
        self.assertEqual(parse_ref("forge#269"), ("h3ckman/forge", 269))
        self.assertEqual(full_repo("someone/ViewportKit"), "someone/ViewportKit")
        self.assertEqual(parse_ref("someone/forge-core#1"), ("someone/forge-core", 1))

    def test_sampo_3d_keeps_the_projects_product_option(self) -> None:
        self.assertEqual(PRODUCTS[repo_name("ViewportKit")], "ViewportKit")

    def test_the_fork_goes_by_its_github_name(self) -> None:
        self.assertEqual(full_repo("OrcaSlicer"), "h3ckman/OrcaCore")
        self.assertEqual(PRODUCTS["OrcaCore"], "OrcaCore")


class FamilyTests(unittest.TestCase):
    def test_family_json_lists_the_repos_by_kind(self) -> None:
        self.assertEqual(family_repos(fork=False, private=False), [
            "h3ckman/forge", "h3ckman/forge-ios", "h3ckman/forge-android", "h3ckman/SlicerKit", "h3ckman/sampo-3d"])
        self.assertEqual(family_repos(fork=True), ["h3ckman/OrcaCore"])
        self.assertEqual(family_repos(private=True), ["h3ckman/forge-business"])
        self.assertNotIn("forge", PRODUCTS)

    def bad(self, change) -> str:
        with open(os.path.join(HERE, "family.json")) as f:
            fam = json.load(f)
        change(fam)
        with tempfile.NamedTemporaryFile("w", suffix=".json", delete=False) as f:
            json.dump(fam, f)
        self.addCleanup(os.unlink, f.name)
        with self.assertRaises(FamilyError) as ctx:
            load_family(f.name)
        return str(ctx.exception)

    def test_a_bad_family_file_fails_loudly(self) -> None:
        self.assertIn("version", self.bad(lambda f: f.update(version=2)))
        self.assertIn("'owner'", self.bad(lambda f: f.pop("owner")))
        self.assertIn("product", self.bad(lambda f: f["repos"]["forge"].pop("product")))
        self.assertIn("unknown keys", self.bad(lambda f: f["repos"]["forge"].update(prodcut="x")))
        self.assertIn("names both", self.bad(lambda f: f["repos"]["forge"].update(aliases=["ViewportKit"])))

    def test_the_schema_names_the_keys_the_reader_knows(self) -> None:
        with open(os.path.join(HERE, "family.schema.json")) as f:
            schema = json.load(f)
        repo = schema["properties"]["repos"]["additionalProperties"]["properties"]
        self.assertEqual(set(repo), REPO_KEYS)
        self.assertEqual(set(schema["required"]), {"version", "owner", "project", "labels", "repos"})


class SetupDryRunTests(unittest.TestCase):
    def test_a_dry_run_reads_every_family_repo_and_writes_nothing(self) -> None:
        gh = StandIn()
        self.addCleanup(gh.close)
        gh.on("projectsV2(first:20)", stdout=PROJECT)
        gh.on("issue list", stdout="[]")
        gh.on(stdout="")
        r = subprocess.run([sys.executable, os.path.join(HERE, "setup.py")], env=gh.env(), capture_output=True,
                           text=True, stdin=subprocess.DEVNULL)
        self.assertEqual(r.returncode, 0, r.stderr)
        for repo in ("h3ckman/forge-ios", "h3ckman/OrcaCore", "h3ckman/forge-business"):
            self.assertIn(f"{repo}: labels", r.stdout)
        self.assertIn("enable Issues in the fork", r.stdout)
        self.assertEqual(gh.writes(), [])


if __name__ == "__main__":
    unittest.main()
