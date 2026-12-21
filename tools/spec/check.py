# SPDX-License-Identifier: MPL-2.0
"""Check forge's shared contracts (D-29): every schema in spec/ is a valid JSON Schema, every example
validates against its schema, and every item in catalog/ is a valid catalogue item.

Examples live in spec/examples/<name>.json or spec/examples/<name>/*.json for spec/<name>.schema.json.

catalog/featured.json and catalog/originals.json hold their items in the shared format
(spec/catalog-item.schema.json, format 2 of the lists, catalog/README.md); each item's id.source
must name its file, and the Featured stories and sections must name items the list holds.

Needs jsonschema (CI pins it in .github/workflows/ci.yml, the spec job): pip install jsonschema in a venv, then run it.
"""
from __future__ import annotations

import json
import sys
from pathlib import Path

from jsonschema import Draft202012Validator, FormatChecker

ROOT = Path(__file__).resolve().parents[2]
# The format of catalog/featured.json and catalog/originals.json; items in it are catalogue items.
LIST_FORMAT = 2


def main() -> int:
    errors: list[str] = []
    spec = ROOT / "spec"
    for schema_path in sorted(spec.glob("*.schema.json")):
        name = schema_path.name.removesuffix(".schema.json")
        schema = json.loads(schema_path.read_text())
        try:
            Draft202012Validator.check_schema(schema)
        except Exception as error:  # noqa: BLE001: report any schema error and go on
            errors.append(f"{schema_path.relative_to(ROOT)}: {error}")
            continue
        validator = Draft202012Validator(schema, format_checker=FormatChecker())
        examples = sorted((spec / "examples" / name).glob("*.json"))
        single = spec / "examples" / f"{name}.json"
        if single.exists():
            examples.append(single)
        for example in examples:
            for error in validator.iter_errors(json.loads(example.read_text())):
                errors.append(f"{example.relative_to(ROOT)}: {'/'.join(map(str, error.path))}: {error.message}")
        print(f"{schema_path.relative_to(ROOT)}: {len(examples)} example(s)")

        if name == "catalog-item":
            for source in ("featured", "originals"):
                path = ROOT / "catalog" / f"{source}.json"
                where = path.relative_to(ROOT)
                content = json.loads(path.read_text())
                if content.get("format") != LIST_FORMAT:
                    errors.append(f"{where}: format is {content.get('format')!r}, expected {LIST_FORMAT}")
                items = content["items"]
                keys: set[str] = set()
                for index, item in enumerate(items):
                    label = item.get("id", {}).get("key", f"item {index}")
                    for error in validator.iter_errors(item):
                        errors.append(f"{where}: {label}: {'/'.join(map(str, error.path))}: {error.message}")
                    if item.get("id", {}).get("source") != source:
                        errors.append(f"{where}: {label}: id.source must be {source!r}")
                    if label in keys:
                        errors.append(f"{where}: {label}: listed twice")
                    keys.add(label)
                for story in content.get("stories", []):
                    if story["item"] not in keys:
                        errors.append(f"{where}: story {story['id']}: no item {story['item']!r}")
                for section in content.get("sections", []):
                    for key in section["items"]:
                        if key not in keys:
                            errors.append(f"{where}: section {section['id']}: no item {key!r}")
                print(f"{where}: {len(items)} item(s)")

    for error in errors:
        print(f"error: {error}", file=sys.stderr)
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
