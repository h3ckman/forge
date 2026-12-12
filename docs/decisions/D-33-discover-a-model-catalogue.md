# D-33 · Discover, a model catalogue

**Status:** Decided (Alex, 2026-12-09): the tab, staged sources, official APIs only, MyMiniFactory then Thingiverse first · **Updated:** 2026-12-12

Finding a model and printing it is the most common loop in 3D printing, more common than designing or scanning, so the catalogue gets a main tab. What makes it Forge's own: the slicer and the printer are already in the app, so every model can show "fits your bed", an on-device estimate with your own profile ("about 1 h 12 m, 9 g of PLA+"), and one tap to Print.
- **Navigation:** Discover · Create · Projects · Printer, plus the system Search tab (`Tab(role: .search)`, set apart at the end of the tab bar) that searches the catalogue and your projects together. Settings moves to a toolbar button (and the bottom of the iPad sidebar). On Android: five destinations in Material's navigation suite. Details: `forge-ios/docs/app-structure.md`, `forge-ios/docs/ios-app.md`, `ui-design.md`.
- **Sources, in stages:**
  1. **Links and the share sheet** (Phase 1): save from Safari or another catalogue app into Forge; Forge keeps the source URL, author, and license.
  2. **Forge Originals** (with Phase 5): the parametric templates (box with lid, bracket, hook, knob…) plus a few hand-made models. Ours, so no license questions, and adjustable.
  3. **Featured** (before 1.0): a curated list kept as a JSON file in `forge` (`catalog/featured.json`): links, licenses, test-print notes. No server. Public-domain collections (NASA 3D models, Smithsonian Open Access) are good seeds.
  4. **Search across sites** (after 1.0): official APIs only, never scraping; sites without one get "open in the browser, share to Forge". Which sites have usable APIs and terms is spike S16.
     First sources from spike S16 (`research/catalogue-apis.md`, 2026-12-09): **MyMiniFactory**, then **Thingiverse** after a hands-on test (same owner since 2026-02), then Cults3D as link-out cards and a public-domain shelf (Smithsonian, NASA). Printables and MakerWorld have no public API: links and the share sheet only.
  5. **Community uploads:** not planned. Hosting, moderation, and takedown handling make it a product of its own; a separate decision if ever.
- **Rules from the first version:** `forge.json` records source, author, and license for every imported model; exports and shares show attribution; Design and AI tools respect licenses (no remixing No-Derivatives models; NonCommercial stays non-commercial); a written content policy and filtering for weapons and similar (`content-policy.md`, 2026-12-12); no site API keys inside the app binary (how: D-59, each person's own sign-in on the device); saved models are ordinary project files, so the catalogue never decides what can be printed.

**Update (2026-12-12):** the content policy is written (`content-policy.md`, word lists in `catalog/content-filter.json`); external sources are reached through each person's own sign-in, with a token broker only where a site's sign-in needs a secret (D-59, Proposed). Research refreshed in `research/catalogue-apis.md`.
