# D-58 · The product and the project are named Thingforge

**Status:** Decided (Alex, 2026-12-12; updated 2026-12-12: Thingforge only) · Plan: [thingforge-brand-and-release](../plans/thingforge-brand-and-release.md)

**Why:** D-43 asks for a new name before any public post, checked against the App Store, domains, GitHub and a basic trademark search. "Forge" alone is crowded and descriptive. Alex's design session produced an anvil icon and a cooling palette under the working name "Layersmith".

**Decision:**
- **The app and brand are "Thingforge"**: one word, one capital. App Store name **"Thingforge: Make It Real"**; proposed subtitle "Scan, design, slice and print". It covers the whole app (scan, create, slice, print), not only printing.
- **Thingforge everywhere (Alex, 2026-12-12):** the product and the project are just Thingforge, in READMEs, docs and everything people read; no "built on Forge". Repo, folder, Swift module (`ForgeCore`, `ForgeUI`…), target and scheme names keep "forge"/"Forge" from before the rename and stay as they are for now (Alex, 2026-12-12); developer docs say so in one plain sentence where it helps, and nothing people read uses Forge as a name. SlicerKit, ViewportKit and OrcaCore keep their own names.
- **Identifiers: `app.thingforge`** for everything (the app, extensions, app group, iCloud container, keychain group), the reverse of `thingforge.app`. They're created only in the paid developer account, never by the free Personal Team.
- **Claimed by Alex (2026-12-12):**
  - domains `thingforge.app` (main), `.net`, `.store`, `.ai`, with WHOIS privacy on all four;
  - email forwarding for `hello@`, `support@` and `devs@` `thingforge.app`;
  - the GitHub org `thingforge`;
  - the social handles.
- **The brand kit** (anvil icon, cooling palette) carries over unchanged. The theme stays as it is (the plan's step 5).

**Checks (Claude, 2026-12-12; quick checks, not legal clearance):**
- USPTO: no THINGFORGE marks, live or dead.
- `thingforge.com` is taken, with nothing found running there.
- Nothing named Thingforge on the App Store, GitHub or the web.
- The risk: "Thing" echoes Thingiverse (UltiMaker), but it's an everyday word in many brands and the names differ overall.
- WIPO and the UK register were not searched (their bot checks block automated searches); Alex checks them by hand.

**Alternatives:**
- **Layerforge:** a pending US application for LAYERFORGE covers 3D-printing filament (serial 99738948, filed 2026-04-01), too close to a 3D-printing app.
- **Layersmith:** clean in the US, but its `.com`, `.app` and most handles were taken.
- **Layerwright, Anvilry, Benchforge, Anvilight:**
  - Layerwright and Anvilry are clean, but they say "layer" or have taken handles.
  - Benchforge and Anvilight are clean too.
  - Alex preferred Thingforge: simple, available, broad.
- **Emberline:** crowded, with 8 US marks.

**Consequences:**
- The app's display name, bundle IDs and user-facing text change before the App Store Connect record is made. On Alex's phone the renamed app installs beside the old one; there are no users to migrate.
- A lawyer's clearance search comes before any paid build (D-38), with Thingiverse as the mark to look at.
- A US application (class 9 and 42) is optional, once the free release is near.

Fulfils D-43's "Name" item. Tracked in [h3ckman/forge#60](https://github.com/h3ckman/forge/issues/60).
