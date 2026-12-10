# D-10 · Model providers

**Status:** Open (billing) · **Updated:** 2026-12-09

- **Default: Apple's on-device model** through Foundation Models (Apple Intelligence devices, D-26). Free, offline, private.
- **Opt-in, privacy-preserving: Apple's Private Cloud Compute model** (iOS 27): larger, with reasoning and a 32K-token context; Apple says it's for apps with fewer than 2 million downloads, by application, with usage limits.
- **Opt-in: Claude** for the free-form OpenSCAD loop on the hub. Billing still open: Anthropic API directly, or Claude in Microsoft Foundry (Azure billing; personal subscription separate from work). Keys on the hub only; monthly spend cap.
- One provider interface; Foundation Models' model abstraction (iOS 27) may front Claude too, which would let the app switch models without changing call sites.
