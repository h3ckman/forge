# Shared contracts

_Formats that cross a platform, process or service boundary (D-29): a JSON Schema (draft 2020-12) for each, examples in `examples/<name>.json` or `examples/<name>/`, and a prose spec when the schema's descriptions aren't enough. Every app's tests read the examples. Licensed CC BY 4.0 (D-23)._

| Schema | What it describes | Spec |
|---|---|---|
| [`catalog-item.schema.json`](catalog-item.schema.json) | A 3D model from any catalog (Featured, Originals, MyMiniFactory, Thingiverse…), with field names from schema.org `3DModel` | [`catalog-item.md`](catalog-item.md) |
| [`generator.schema.json`](generator.schema.json) | The settings standard (D-61): a generator's manifest, format 2, with its settings as a JSON Schema object; the geometry core generates each one from its code | [`../docs/plans/generators.md`](../docs/plans/generators.md) |
| [`generator-run.schema.json`](generator-run.schema.json) | A generator's values, saved: the record beside a made model (`generator.json`), or a person's preset (`.tfpreset`) | [`../docs/plans/generators.md`](../docs/plans/generators.md) |
| [`generator-vectors.schema.json`](generator-vectors.schema.json) | Conformance vectors: a generator's values and the volume, bounds and pieces they must make, within tolerance, on every platform | [`examples/generator-vectors/README.md`](examples/generator-vectors/README.md) |
| [`csg-program.schema.json`](csg-program.schema.json) | A part as a declarative geometry program the apps evaluate on the device: the AI's free-form format (D-51); format 2 uses OpenSCAD's op names, format 1 still validates | `ai/README.md` |
| [`third-party.schema.json`](third-party.schema.json) | A repo's list of the third-party things it uses (`third-party.json` at its root, D-73), which the kit's `licenses` check reads; `tools/spec/check.py` also checks that the schema and that check agree on every fixture | [`../docs/guides/licenses.md`](../docs/guides/licenses.md) |
| [`printed-toolpath.schema.json`](printed-toolpath.schema.json) | The path the printed reveal draws a picture along, layer by layer; `tools/icons/motion.py` writes the icon's | [`../docs/research/printed-icon.md`](../docs/research/printed-icon.md) |

Project files (`capture.json`, `slice.json` and the rest) are still in forge-ios's `spec/` and move here when Android starts (D-35).

## Checking
`tools/spec/check.py` checks that every schema is valid, every example validates, and every `catalog/` item is a valid catalogue item. CI runs it on every pull request and push to `main` (the `spec` job in `.github/workflows/ci.yml`). Locally, with `jsonschema` (through `uv`, or in a virtual environment):

```bash
uv run --with jsonschema python3 tools/spec/check.py
```
