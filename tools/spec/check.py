# SPDX-License-Identifier: MPL-2.0
"""Check forge's shared contracts (D-29): every schema in spec/ is a valid JSON Schema, every example
validates against its schema, and every catalog/ item maps to a valid catalogue item.

Examples live in spec/examples/<name>.json or spec/examples/<name>/*.json for spec/<name>.schema.json.

catalog/featured.json and catalog/originals.json are written in their own authoring format
(catalog/README.md); `catalog_item` maps one of their items to spec/catalog-item.schema.json, the
mapping spec/catalog-item.md documents, so the two can't drift apart.

Needs jsonschema (CI pins it in .github/workflows/spec-check.yml): pip install jsonschema in a venv, then run it.
"""
from __future__ import annotations

import json
import sys
from pathlib import Path

from jsonschema import Draft202012Validator, FormatChecker

ROOT = Path(__file__).resolve().parents[2]


def size(values: list[float] | None) -> dict | None:
    return dict(zip("xyz", values)) if values and len(values) == 3 else None


def catalog_item(source: str, item: dict) -> dict:
    """One item of catalog/featured.json or catalog/originals.json in the shared format."""
    out: dict = {"id": {"source": source, "key": item["id"]}, "name": item["title"]}
    if "summary" in item:
        out["description"] = item["summary"]
    if "page" in item:
        out["url"] = item["page"]
    if "creator" in item:
        out["creator"] = item["creator"]
    out["license"] = item["license"]
    if item.get("images"):
        out["image"] = [{"contentUrl": url} for url in item["images"]]
    if item.get("files"):
        files = []
        for f in item["files"]:
            file = {"name": f["name"], "contentUrl": f["url"], "encodingFormat": f["format"]}
            if "bytes" in f:
                file["contentSize"] = f["bytes"]
            if f.get("units", "mm") != "mm":
                file["units"] = f["units"]
            if size(f.get("dimensions")):
                file["size"] = size(f["dimensions"])
            files.append(file)
        out["encoding"] = files
    if item.get("links"):
        out["links"] = [{"name": link["title"], "url": link["url"]} for link in item["links"]]
    if item.get("tags"):
        out["keywords"] = item["tags"]
    if item.get("categories"):
        out["categories"] = item["categories"]
    if "added" in item:
        out["datePublished"] = item["added"]
    if size(item.get("dimensions")):
        out["size"] = size(item["dimensions"])
    printing = {}
    if item.get("tested"):
        printing["tested"] = True
    if item.get("notes"):
        printing["notes"] = item["notes"]
    if printing:
        out["printing"] = printing
    if "shape" in item:
        shape = {"kind": item["shape"], "parameters": item.get("parameters", [])}
        if item.get("rules"):
            shape["rules"] = item["rules"]
        out["shape"] = shape
    return out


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
                items = json.loads(path.read_text())["items"]
                for item in items:
                    for error in validator.iter_errors(catalog_item(source, item)):
                        errors.append(f"{path.relative_to(ROOT)}: {item['id']}: {'/'.join(map(str, error.path))}: {error.message}")
                print(f"{path.relative_to(ROOT)}: {len(items)} item(s) mapped")

    for error in errors:
        print(f"error: {error}", file=sys.stderr)
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
