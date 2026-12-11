# Create templates

The parametric parts Create builds on device (`docs/design-pipeline.md`, P0; D-45, D-51). Each app builds the geometry natively (forge-ios `DesignKit`, Manifold); these files are what the UI, the AI and the geometry engine agree on: ids, parameters, ranges, defaults and the rules between parameters. Licensed CC BY 4.0, like the docs.

- `create-templates.json`: the templates. Format: [`templates.schema.json`](templates.schema.json).
- Parameters: `number` and `integer` (with `min`, `max`, `step`, `unit` mm or deg), `choice` (with `options`), `boolean`. `description` is the label people see and the AI reads.
- `rules`: `less` must be at least `by` smaller than `than` (a spacer's hole and its outside). A proposal that breaks one can't be built until it's fixed.
- Adding a template: add it here, add its id to the `templateId` enum in `ai/create.fill-template.json` (a test checks they match), and build its geometry in each app.
