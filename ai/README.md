# AI instruction sets

Every AI feature in Forge, written once and run on whichever model the person picks (D-51): Apple's on-device model, their own Claude account, later others. Apps load these files; they never hard-code prompts. Licensed CC BY 4.0, like the docs.

## Layout
- `<feature>.json`: one instruction set per feature, named by its id (`create.fill-template.json`). Format: [`spec/instruction-set.schema.json`](spec/instruction-set.schema.json).
- `evals/<feature>.json`: the feature's eval set, inputs and checks on the structured output, run against every provider. Format: [`spec/eval-set.schema.json`](spec/eval-set.schema.json).
- Data a feature reads lives with the rest of the design data: Create's templates are in [`../design/templates/`](../design/templates/).

## An instruction set
| Field | Meaning |
|---|---|
| `id`, `version` | `area.feature`; raise `version` whenever instructions, tools or output change. Results and eval reports record both. |
| `requires` | What a provider needs: `structuredOutput`, `toolCalls`, `images`, `minimumContextTokens`. Apps don't offer the feature on a provider that lacks one. |
| `instructions` | The system instructions, one paragraph per line. Written for a small on-device model: short, concrete, one rule per line. |
| `assistance` | Lines added per AI level (D-45): `help` (the person leads, AI fills gaps), `lead` (AI drafts). |
| `providerNotes` | Optional lines for one provider family only (`apple`, `anthropic`, `openai`): that model's quirks. The feature itself stays provider-neutral. |
| `input` | JSON Schema of the document the app sends. The app checks it before sending. |
| `tools` | What the model may call, shaped like MCP tools: `name`, `description`, `inputSchema`. Tools are deterministic app code (read a template, convert units); a model can only ask, and actions still go through Forge's consent rules (D-48). |
| `output` | JSON Schema of the typed document the model must fill. Providers enforce what they can (guided generation on device, JSON outputs on Claude); the app checks the full schema afterwards, then the feature's own rules. |
| `examples` | Inputs with a good output; each must fit both schemas. |

**Schemas** use a subset every provider handles: `type`, `properties`, `required`, `additionalProperties: false` on every object, `items`, `enum`, `anyOf` of simple types, `description`, `minimum`, `maximum`, `minItems`, `maxItems`. No `$ref` and no recursion (trees are flat lists of nodes that name their children). Property order is generation order on device: put the choice before the values that depend on it.

## Standards we follow, and why
- **JSON Schema** for every tool input and output, in the subset above. Every provider takes JSON Schema in some form: Anthropic's `input_schema` and structured outputs, OpenAI's function `parameters` and strict `json_schema`, Gemini's function declarations, and Apple's Foundation Models through a `GenerationSchema` built at run time. One schema, checked by the app afterwards whatever the provider enforced.
- **MCP tool shape** (`name`, `description`, `inputSchema`) for tools, so Forge's tools can later be offered to outside assistants (Claude Desktop, ChatGPT) over the Model Context Protocol without redefining them. There is no MCP server yet.
- **Wire formats are adapters, never these files.** The apps translate an instruction set into each API: Apple's Foundation Models on device, the Anthropic Messages API, and the OpenAI Chat Completions API, which also covers OpenAI-compatible servers at another base URL (Azure OpenAI, Ollama, LM Studio, the hub later). Provider rules live in the adapters (Anthropic drops numeric limits from JSON outputs; OpenAI's strict mode wants every property required, so optional ones go as nullable and the nulls are removed from the answer).
- **Programs are data, not code.** `create.csg-program` answers with a declarative JSON tree (`../spec/csg-program.schema.json`) that the app checks and evaluates itself; nothing a model writes is executed, which keeps it deterministic, on device, and App Store-safe.

## Rules
- A model proposes; the app checks; the person decides. No feature lets a model write geometry, settings or files directly: it fills a typed document the app validates (for Create, `FilledTemplate` in forge-ios `ForgeAI`).
- Measurements are the truth: instructions say to use them exactly, and the app relabels a "measured" value that matches no measurement as AI's.
- Every AI result is labelled as AI and names the provider (D-45).

## Features
| Id | What it does | Used by |
|---|---|---|
| `create.fill-template` | From a description, measurements and photo facts, choose a Create template and propose its parameters, with up to three questions | Create's Help and Lead (D-45), on every provider including the on-device model |
| `create.csg-program` | Design a part from scratch, or edit a scan or imported model, as a CSG program (`../spec/csg-program.schema.json`) the app evaluates with Manifold and checks; a `check_program` tool lets the model fix problems before answering | Parts no template covers, on larger models (needs 32k context); Create's manual edit tools write the same format |

## Evals
Each check names something about the output. `create.fill-template`: `template`, `fit`, `parameter` (`equals` within 0.01, `between`, `option`, `flag`), `basis`, `questions` (`atLeast`, `atMost`), `asks` (a question mentions a word). `create.csg-program`: `uses` (an op), `sizeWithin` (bounding box), `parameters` (count), `parameterValue` (a measurement kept), `usesMesh`, `questions`. `valid` is always applied. Apps run every case against every provider and write a report (forge-ios `forge-ai-eval`); CI runs a stub provider that answers each case from its own checks, so every case stays satisfiable.

## Writing for the on-device model
Instruction sets the on-device model runs follow D-51's rules for small models: one small job each, choose from lists rather than invent, guided generation into the output schema, short context with worked examples, multi-step work sequenced by the app, Forge's checks after every answer. Each set's eval results decide which provider tier it ships on; what the on-device model fails stays Forge Pro only.
