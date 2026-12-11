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
