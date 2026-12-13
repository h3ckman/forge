# SPDX-License-Identifier: MPL-2.0
"""Tests for the pitch kit's tools: uv run --with pytest pytest tools/pitch

build.py and check.py run through `uv run`, which installs their inline dependencies, so this file needs
only pytest. In Claude's sandbox, allow pypi.org and files.pythonhosted.org and set UV_CACHE_DIR.
"""
from __future__ import annotations

import json
import shutil
import subprocess
from pathlib import Path

HERE = Path(__file__).resolve().parent
FIXTURE = HERE / "fixture"


def uv(*args: str) -> subprocess.CompletedProcess:
    return subprocess.run(["uv", "run", "-q", *args], capture_output=True, text=True)


def check(source: Path, out: Path) -> tuple[int, dict]:
    r = uv(str(HERE / "check.py"), "--source", str(source), "--out", str(out), "--json")
    return r.returncode, json.loads(r.stdout)


def test_fixture_builds_opens_and_passes(tmp_path):
    r = uv(str(HERE / "build.py"), "--source", str(FIXTURE), "--out", str(tmp_path))
    assert r.returncode == 0, r.stdout + r.stderr
    assert (tmp_path / "Thingforge-deck.pptx").stat().st_size > 10_000
    assert (tmp_path / "Thingforge-executive-summary.pdf").stat().st_size > 5_000
    assert "screen.png" in (tmp_path / "NOTICE.md").read_text()
    code, found = check(FIXTURE, tmp_path)
    assert code == 0, found["errors"]
    assert found["slides"] == 10        # python-pptx reads the deck back: one slide per ## in the fixture
    assert 1 <= found["pages"] <= 2     # PDFium reads the summary back
    assert any("D-10 is Open" in w for w in found["warnings"])


def test_a_listed_but_missing_image_is_a_placeholder(tmp_path):
    src = seeded(tmp_path, "\n## Library {layout=split}\nEvery project.\n![Library on iPhone](images/library.png)\n")
    entries = json.loads((src / "images.json").read_text())
    entries.append({"file": "library.png", "from": "forge-ios:App/Tests/Snapshots/library.png",
                    "what": "Library on iPhone", "licence": "CC BY 4.0"})
    (src / "images.json").write_text(json.dumps(entries))
    r = uv(str(HERE / "build.py"), "--source", str(src), "--out", str(tmp_path / "out"))
    assert r.returncode == 0, r.stdout + r.stderr
    assert "library.png isn't there" in r.stdout
    from_deck = subprocess.run(["unzip", "-p", str(tmp_path / "out" / "Thingforge-deck.pptx"), "ppt/slides/slide11.xml"],
                               capture_output=True, text=True).stdout
    assert "Library on iPhone" in from_deck and 'name="placeholder"' in from_deck


def seeded(tmp_path: Path, append: str) -> Path:
    src = tmp_path / "src"
    shutil.copytree(FIXTURE, src)
    deck = src / "deck.md"
    deck.write_text(deck.read_text() + append)
    return src


def test_check_fails_on_forge_as_a_name(tmp_path):
    src = seeded(tmp_path, "\n## Built on Forge\nForge does it all. See github.com/h3ckman/forge and forge-ios.\n")
    code, found = check(src, tmp_path / "none")
    assert code == 1
    assert sum("\"Forge\" as a name" in e for e in found["errors"]) == 2   # the heading and the sentence


def test_check_fails_on_an_unlisted_image(tmp_path):
    src = seeded(tmp_path, "\n## A stock photo\n![Someone printing](images/stock.jpg)\n")
    code, found = check(src, tmp_path / "none")
    assert code == 1
    assert any("stock.jpg isn't listed" in e for e in found["errors"])


def test_check_fails_on_a_missing_source_and_overflow(tmp_path):
    long = " ".join(["Words that will not fit on one slide however small they get."] * 60)
    src = seeded(tmp_path, f"\n## Too much\n<!-- draws on: docs/no-such-doc.md, D-999 -->\n{long}\n")
    code, found = check(src, tmp_path / "none")
    assert code == 1
    assert any("no-such-doc.md" in e for e in found["errors"])
    assert any("D-999" in e for e in found["errors"])
    assert any(e.startswith("overflow:") for e in found["errors"])


def test_check_fails_on_a_manifest_entry_without_a_licence(tmp_path):
    src = seeded(tmp_path, "")
    entries = json.loads((src / "images.json").read_text())
    del entries[0]["licence"]
    (src / "images.json").write_text(json.dumps(entries))
    code, found = check(src, tmp_path / "none")
    assert code == 1
    assert any("no licence" in e for e in found["errors"])
