# D-51 · AI in Forge: one set of instructions, any model the user picks

**Status:** Proposed (Alex's direction, 2026-12-11) · **Updated:** 2026-12-11

**The idea:** every AI feature (Create's Help and Lead modes, D-45; the printer doctor's questions, D-50; profile help, D-44; guidance answers, D-49) is written once as **instructions, tools and output formats**, and runs on whichever model the user chooses. Building that layer doesn't wait for any paid tier: the free, private default works now.

**Providers, in order of what we nudge**
| Provider | Cost to the user | Privacy | Notes |
|---|---|---|---|
| **On device** (Apple's Foundation Models on iOS; the platform's own on Android later) | Free | Nothing leaves the device (D-24) | The default. Small model: good at filling templates, short answers over findings, tool calls; not long design work |
| **Your own account** (Claude, ChatGPT, Gemini…: the user's API key in the Keychain, or a sign-in where the provider offers one) | The user's own plan | Opt-in; requests go to that provider only | For people who already pay for a model. Forge never sees or proxies the key |
| **Forge's subscription** (later, D-38) | Our price | Opt-in; through our relay, with names and addresses stripped | Bundled with the other hosted features; no key to manage |
| **The hub** (opt-in, D-24) | Free | Stays at home | Heavy local jobs (OpenSCAD) and a local model if the user runs one |

**Shared underneath (what we build now)**
- **Instruction sets as data** in forge `ai/` (or `design/ai/`): one per feature, with its system instructions, the tools it may call, the output schema it must fill, and examples. Versioned and tested like the guidance content (D-49); apps load them, never hard-code prompts.
- **Tools, not free text:** models act through the same tools everywhere (read a printer's findings, propose a template's parameters, propose a setting change), and every action goes through Forge's normal consent rules (D-48). A model can suggest; only the user applies.
- **Structured outputs:** each feature's answer is a typed document (template parameters, a findings summary, a list of setting changes), so any provider's answer renders the same way and can be checked before use.
- **A provider protocol** in the app (`any AIProvider`: capabilities, context size, structured generation, tool calls) with the on-device provider first, then the user's own account. The same eval set runs against every provider, like the slicer conformance kit, so we know what each one can handle.
- **Labels:** every AI result says it's AI and which provider made it (D-45).

**Not now:** Forge's own subscription and relay (waits for D-38's paid build); Android's on-device provider (with the Android app).

**Update (2026-12-11): the shared layer is built** ([h3ckman/forge-ios#38](https://github.com/h3ckman/forge-ios/issues/38)). Instruction sets live in `ai/` (one JSON file per feature: instructions, AI-level lines, input and output JSON Schemas, tools, examples; format in `ai/spec/`), eval sets in `ai/evals/`, and Create's templates in `design/templates/`. forge-ios's `ForgeAI` package (MPL-2.0, portable) has the `AIProvider` protocol, the Claude provider (the person's own API key in the Keychain, requests straight to Anthropic, default `claude-opus-5-5`), `FilledTemplate` (the app's check of a proposal: clamp, measurements win, rules) and the eval runner; `ForgeAIApple` adds the on-device provider (Foundation Models guided generation and tools). First feature: `create.fill-template`, wired into Create's Help mode. Second: `create.csg-program`, where larger models write a declarative CSG program (`spec/csg-program.schema.json`: primitives, existing meshes by project path and SHA-256, transforms, resize, plane cuts, booleans, named parameters and arithmetic expressions in mm) that the app checks (`CSGChecker`, a `check_program` tool for the model) and will evaluate with Manifold on device; Create's manual edit tools will write the same format, so AI and hand edits are the same replayable steps. The bounding-box stand-in kernel is in; the Manifold evaluator is a follow-up. Tools are MCP-shaped (`inputSchema`); instruction files stay provider-neutral with optional `providerNotes`; adapters exist for Foundation Models, the Anthropic Messages API and OpenAI Chat Completions with any compatible base URL (Azure OpenAI, Ollama, LM Studio, the hub). The models never run code. The Claude eval run is manual (`forge-ai-eval`); CI runs a stub. Next: building parts from templates (DesignKit), then the printer doctor (D-50) as the second feature.

**Update (2026-12-11, Alex): organic models, a possibility, not now.** AI mesh generators (image or text to 3D: TRELLIS, Meshy, Tripo…) suit minis and figurines but need a GPU server or a paid API, so they wait; they'd be opt-in, cloud or hub-GPU only, and a natural paid-tier candidate. Kept as P4 in `design-pipeline.md`. What's built covers functional parts (templates, CSG programs), scans with edits, and help around the model.

**Update (2026-12-11, Alex): how AI is offered.**
- **Free, built in, now:** the on-device model; Apple's Private Cloud Compute model too, if its terms and limits suit third-party apps (to verify). No keys, no accounts, private.
- **Forge Pro (paid, later, D-38):** frontier models (Claude Opus, GPT) through Forge's relay, for from-scratch design (`create.csg-program`) and deep log analysis (D-50), bundled with the hosted features. The only AI we charge for, because it's the only AI that costs us money.
- **Your own API key:** kept, but in advanced settings and not marketed. Consumer subscriptions (ChatGPT Plus, Claude Pro) don't include API keys, so it suits developers only.
- **Your assistant drives Forge:** Forge's tools exposed as App Intents (Siri, Shortcuts, Apple's assistant integrations), and later an MCP connector, so a user's own AI subscription does the thinking and Forge does the building.
- **Prescriptive for small models:** instruction sets for the on-device model are narrow and explicit: one small task each, choose from lists rather than invent, guided generation into the schema, short context, worked examples, multi-step jobs split into steps the app sequences, and Forge's checks after every answer. Each feature's eval set says which provider tier it needs; anything the on-device model fails stays Pro-only rather than shipping unreliable.
