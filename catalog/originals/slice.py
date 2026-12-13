# SPDX-License-Identifier: MPL-2.0
"""Slice each original with OrcaSlicer's command line at Thingforge's reference settings and write
the print time and filament weight into catalog/originals.json.

    python3 catalog/originals/slice.py --profiles <OrcaSlicer source>/resources/profiles [key …]

Reference settings: Creality Ender-3 Pro, 0.4 mm nozzle, Klipper, Orca's Generic PLA (PLA+ prints
the same within a few per cent), the layer height and options in REFERENCE below. Orca's packaged
app keeps its profiles in a compressed bundle, so the presets are read from a source checkout of
the same version and flattened into standalone user presets. The numbers are estimates until an
item is test-printed (printing.tested).
"""

from __future__ import annotations

import argparse
import json
import os
import subprocess
import tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
CATALOG = HERE.parent / "originals.json"
ORCA = os.environ.get("ORCA", "/Applications/OrcaSlicer.app/Contents/MacOS/OrcaSlicer")
MACHINE = "Creality Ender-3 Pro 0.4 nozzle"
FILAMENT = "Generic PLA @System"

# Per model: Orca process preset and overrides (Orca's own keys stay in this tool; the catalogue
# records SlicerKit common settings and notes).
REFERENCE: dict[str, dict] = {
    "cable-clips": {"process": "0.12mm Fine @Creality Ender3 Pro 0.4", "set": {}},
    "flagstone-bases": {"process": "0.12mm Fine @Creality Ender3 Pro 0.4", "set": {}},
    "phone-stand": {"process": "0.20mm Standard @Creality Ender3 Pro 0.4", "set": {}},
    "bag-clip": {"process": "0.12mm Fine @Creality Ender3 Pro 0.4", "set": {}},
    "hex-key-rack": {"process": "0.20mm Standard @Creality Ender3 Pro 0.4", "set": {}},
    "dice-tray-hex": {"process": "0.20mm Standard @Creality Ender3 Pro 0.4", "set": {}},
    "gyroid-sphere": {"process": "0.12mm Fine @Creality Ender3 Pro 0.4", "set": {}},
    "fit-test": {"process": "0.20mm Standard @Creality Ender3 Pro 0.4", "set": {}},
    "gridfinity-bins": {"process": "0.20mm Standard @Creality Ender3 Pro 0.4", "set": {}},
    "gridfinity-baseplate": {"process": "0.20mm Standard @Creality Ender3 Pro 0.4", "set": {}},
    "dice-tower": {"process": "0.20mm Standard @Creality Ender3 Pro 0.4", "set": {}},
    "condition-rings": {"process": "0.20mm Standard @Creality Ender3 Pro 0.4", "set": {}},
    "initiative-tracker": {"process": "0.20mm Standard @Creality Ender3 Pro 0.4", "set": {}},
    "planetary-fidget": {"process": "0.20mm Standard @Creality Ender3 Pro 0.4", "set": {}},
    "vase-twist": {
        "process": "0.20mm Standard @Creality Ender3 Pro 0.4",
        "set": {"spiral_mode": "1", "wall_loops": "1", "top_shell_layers": "0", "sparse_infill_density": "0%", "bottom_shell_layers": "4"},
    },
}


def presets(root: Path) -> dict[str, dict]:
    found: dict[str, dict] = {}
    for f in root.rglob("*.json"):
        try:
            d = json.loads(f.read_text())
        except (json.JSONDecodeError, UnicodeDecodeError):
            continue
        if isinstance(d, dict) and "name" in d and "type" in d:
            found.setdefault(d["name"], d)
    return found


def flatten(index: dict[str, dict], name: str) -> dict:
    d = index[name]
    out = flatten(index, d["inherits"]) if d.get("inherits") else {}
    out.update(d)
    return out


def user_preset(index: dict[str, dict], name: str, rename: str, extra: dict) -> dict:
    d = flatten(index, name)
    for key in ("instantiation", "setting_id", "base_id"):
        d.pop(key, None)
    d.update({"from": "User", "inherits": "", "name": rename, "compatible_printers": []}, **extra)
    return d


def slice_one(key: str, index: dict[str, dict], work: Path) -> dict:
    ref = REFERENCE[key]
    run = work / key
    for sub in ("datadir", "out", "tmp"):
        (run / sub).mkdir(parents=True, exist_ok=True)
    files = {
        "machine.json": user_preset(index, MACHINE, "Thingforge reference printer", {"gcode_flavor": "klipper", "printer_settings_id": "Thingforge reference printer"}),
        "process.json": user_preset(index, ref["process"], "Thingforge reference process", {"print_settings_id": "Thingforge reference process", **ref["set"]}),
        "filament.json": user_preset(index, FILAMENT, "Thingforge reference PLA", {"filament_settings_id": ["Thingforge reference PLA"]}),
    }
    for name, d in files.items():
        (run / name).write_text(json.dumps(d))
    cmd = [ORCA, "--datadir", str(run / "datadir"), "--load-settings", f"{run / 'machine.json'};{run / 'process.json'}",
           "--load-filaments", str(run / "filament.json"), "--arrange", "1", "--slice", "0", "--export-statistics",
           "--outputdir", str(run / "out"), str(HERE / "models" / f"{key}.3mf")]
    result = subprocess.run(cmd, capture_output=True, text=True, cwd=run, env={**os.environ, "TMPDIR": str(run / "tmp")})
    stats = run / "out" / "plate_1.statistics.json"
    if result.returncode != 0 or not stats.exists():
        raise SystemExit(f"{key}: Orca failed ({result.returncode}): {(result.stdout + result.stderr)[-800:]}")
    summary = json.loads(stats.read_text())["summary"]
    return {"time": round(summary["time"] / 60), "weight": round(summary["weight"], 1), "layers": summary["layer_count"]}


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--profiles", type=Path, required=True, help="OrcaSlicer source checkout's resources/profiles")
    ap.add_argument("keys", nargs="*")
    args = ap.parse_args()
    index = presets(args.profiles)
    catalog = json.loads(CATALOG.read_text())
    items = {i["id"]["key"]: i for i in catalog["items"]}
    with tempfile.TemporaryDirectory(prefix="originals-slice-") as tmp:
        for key in args.keys or list(REFERENCE):
            numbers = slice_one(key, index, Path(tmp))
            print(f"{key}: {numbers['time']} min, {numbers['weight']} g, {numbers['layers']} layers")
            if key in items:
                printing = items[key].setdefault("printing", {})
                printing["time"], printing["weight"] = numbers["time"], numbers["weight"]
    CATALOG.write_text(json.dumps(catalog, indent=2, ensure_ascii=False) + "\n")


if __name__ == "__main__":
    main()
