# Shared contracts

_Formats that cross a platform, process or service boundary (D-29): a JSON Schema (draft 2020-12) for each, examples in `examples/<name>.json` or `examples/<name>/`, and a prose spec when the schema's descriptions aren't enough. Every app's tests read the examples. Licensed CC BY 4.0 (D-23)._

| Schema | What it describes | Spec |
|---|---|---|
| [`catalog-item.schema.json`](catalog-item.schema.json) | A 3D model from any catalogue (Featured, Originals, MyMiniFactory, Thingiverse…), with field names from schema.org `3DModel` | [`catalog-item.md`](catalog-item.md) |
| [`generator.schema.json`](generator.schema.json) | **Draft** (D-61): a parametric model made on the device: settings, rules and a CSG recipe | [`../docs/plans/generators.md`](../docs/plans/generators.md) |
| [`csg-program.schema.json`](csg-program.schema.json) | A part as a declarative geometry program the apps evaluate on the device (D-51) | `ai/README.md` |
| [`printed-toolpath.schema.json`](printed-toolpath.schema.json) | The path the printed reveal draws a picture along, layer by layer; `tools/icons/motion.py` writes the icon's | [`../docs/research/printed-icon.md`](../docs/research/printed-icon.md) |

Project files (`capture.json`, `slice.json` and the rest) are still in forge-ios's `spec/` and move here when Android starts (D-35).

## Checking
`tools/spec/check.py` checks that every schema is valid, every example validates, and every `catalog/` item is a valid catalogue item. CI runs it on changes to `spec/`, `catalog/` or the tool (`.github/workflows/spec-check.yml`). Locally, in a virtual environment with `jsonschema` installed:

```bash
python3 tools/spec/check.py
```
