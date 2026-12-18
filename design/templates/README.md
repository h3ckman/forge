# Create templates (frozen)

**Frozen (2026-12-18, D-61):** these format-1 templates are replaced by generator manifests (the settings standard, `spec/generator.schema.json`), whose generators are code in the geometry core (ViewportKit). Nothing new goes here. The folder is deleted at G5, once all seven templates are generators (`docs/plans/generators.md`). The AI reads manifests now (`ai/create.fill-generator.json`).

What they were: the parametric parts Create was to build on device (`docs/design-pipeline.md`, P0; D-45, D-51), each app writing the geometry natively; these files were what the UI, the AI and the geometry engine agreed on: ids, parameters, ranges, defaults and the rules between parameters. Licensed CC BY 4.0, like the docs.

- `create-templates.json`: the templates. Format: [`templates.schema.json`](templates.schema.json).
- Parameters: `number` and `integer` (with `min`, `max`, `step`, `unit` mm or deg), `choice` (with `options`), `boolean`. `description` is the label people see and the AI reads.
- `rules`: `less` must be at least `by` smaller than `than` (a spacer's hole and its outside). A proposal that breaks one can't be built until it's fixed.
- Adding a template: no longer done; a new part is a generator in the geometry core.
