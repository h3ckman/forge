# SPDX-License-Identifier: MPL-2.0
"""Offline tests for ghlib's repo names: python3 -m unittest discover -s tools/github -p 'test_*.py'"""
from __future__ import annotations

import unittest

from ghlib import PRODUCTS, full_repo, parse_ref, repo_name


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


if __name__ == "__main__":
    unittest.main()
