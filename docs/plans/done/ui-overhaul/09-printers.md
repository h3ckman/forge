# 09 · Printers

**Status:** Done, built in part (2026-12-21) · **Part of:** [the UI overhaul](../../ui-overhaul/README.md) · **Size:** L · **Updated:** 2026-12-21

**Outcome:** Phase 1 built Add Printer with its connection step, the API key and Test Connection, and the Printer tab (h3ckman/forge-ios#378). Left for after the overhaul: the printer-model catalog and model-first setup, filtered profiles, an away-from-home address, the connector descriptor ([h3ckman/forge-ios#393](https://github.com/h3ckman/forge-ios/issues/393)).

**Goal:**
- Adding a printer takes at most four steps, and knows which printer it is.
- The profile list holds only that printer's own presets.
- Using it away from home is guided and safe.
- The next connectors drop in without touching four places in the app.

## Today
- **Setup:** two taps to reach discovery. Bonjour finds Moonraker, OctoPrint and PrusaLink.
  - Picking a printer opens a form, and saving closes the whole sheet, so there's no "add all". Printers already saved aren't marked.
  - The model is typed as free text. There's no connection test, and the build volume is filled in later.
- **Profiles:**
  - Only the Creality bundle ships: **120 entries over 57 models**, one per nozzle, in one long list. Each printer then offers about 37 processes and 35 filaments.
  - `ProfileMatching` guesses from a substring, and falls back to "Ender-3 Pro".
  - The Machine choice is never saved per printer.
  - The plate's bed comes from the printer record, not the chosen profile.
- **Orca already holds the printer database:** 72 vendors, 458 models, nozzle variants, beds and `compatible_printers` for each preset. SlicerKit throws it away: its catalogue keeps only the model and nozzle.
- **Moonraker keys:** sent if present, but **the app never asks for one**. The "enter a new key in Settings › Printers" error points at a field that doesn't exist. There's no JWT login and no one-shot tokens. The log URL is unauthenticated.
- **Away from home:** nothing. One address per printer. App Transport Security allows local networking only. D-11 is a single line.
- **Connectors:**
  - **Moonraker:** 11 of 12 capabilities.
  - **OctoPrint:** 7, and never tested against a real printer.
  - **PrusaLink:** discovery only.
  - **Elegoo and Bambu:** nothing yet.
  - **Adding one** means touching `PrinterConnectors`, a duplicate name switch, `NSBonjourServices` and a credentials section hard-coded for OctoPrint.

## Adding printers (one sheet)
1. **Find.** Discovery starts at once.
   - Every printer found is listed **already ticked**, with printers already saved marked: "Add 3 printers".
   - Below the list: **Enter an address**, **Scan a pairing QR** and **No printer: just save files**.
   - Discovery falls back to an address, because Moonraker's `[zeroconf]` is off by default.
2. **Which printer is it?** Thingforge suggests the model from what the printer reports (Moonraker's kinematics, bed size and name, matched against the catalogue). Otherwise you pick:
   - **Vendor → Model**, searchable, from SlicerKit's printer catalogue (P1, with our own icons, not Orca's bed images);
   - or **Other**, with a bed size.
3. **Nozzle:** the variants that model has (0.2 · 0.4 · 0.6 · 0.8), and optionally the build plate.
4. **Connect and test.**
   - **Moonraker:**
     - Call `/access/info` first, and never send an empty key (that revokes trusted access).
     - If a login is needed: an **API key** field (paste it, with "Where do I find this?"), or a Moonraker user and password (a JWT, kept in the Keychain).
   - **OctoPrint:** the AppKeys flow (approve in OctoPrint).
   - **Result:** ✓ connected, with the firmware and bed size read back. The **printer profile is saved for this printer**: model plus nozzle, written to `MachineDefinition.profile`.

## Profiles that fit the printer
- **Process:** filtered to the presets compatible with this model and nozzle. Grouped by layer height, with plain names ("0.12 mm Fine", "0.20 mm Standard", "0.28 mm Draft"). Favourites sit on top.
- **Filament:** filtered and grouped by material (PLA, PETG, TPU…), with your loaded filament first.
- **Escape hatch:** **All printers…**.
- **Bed:** the plate's bed comes from the chosen profile.
- **Words:** *Machine* becomes **Printer profile** ([04](../../ui-overhaul/04-words.md)).

## Away from home
For each printer, **Away from home**:
- **A second address**, with automatic switching. Try home, then away. The status says which route is in use ("via Tailscale").
- **Tailscale (recommended):**
  - a guided page: install the app on the phone and the Pi, sign in, use the MagicDNS name;
  - `infra/pi` sets up `tailscale serve` (HTTPS, reachable only inside the tailnet);
  - don't trust the Tailscale range in Moonraker; use the key or a login.
- **Obico tunnel (opt-in):** their documented app flow returns a URL with credentials. Free tier: 300 MB a month. OctoEverywhere is later, and needs an app ID from them.
- **Cloudflare Tunnel:** a help page for advanced users.
- **Never port forwarding.**

## Security, quietly
- **One-shot tokens** for log and file URLs.
- **Printer health warnings** when:
  - `trusted_clients` covers whole networks;
  - CORS is `*`;
  - the webcam is open (nginx serves `/webcam/` with no authentication).
- **One Keychain wrapper** for printer keys, site tokens and AI keys ([12](../../ui-overhaul/12-cleanup.md)).

## Many printers
- **Switching:** the title menu (as today), with **groups**.
- **Import and export:**
  - a printer list as a file, or a pairing QR (without secrets);
  - keys are entered on the device, or shared through iCloud Keychain sync where possible.
- **After the UI overhaul, free** (Mobileraker charges for this):
  - a fleet view on iPad (a grid of printers with camera, progress and state);
  - group actions: preheat, pause all, send one file to many;
  - Moonraker's job queue.

## The Printer tab
- **Status header:** a symbol, state, and time left in `numericDisplay` ([03](03-type-icons-motion.md)).
- **Heater rows:** use the heat scale.
- **Job card:** layer, filament and an ETA, with the camera, macros and health.

## Connectors
- **A connector descriptor:** name, icon, discovery service types, credential fields, setup help and capabilities. A new connector means PrinterKit plus one descriptor, with no app switches.
- **Next:**
  - **PrusaLink** (S–M): REST, digest auth or a key. Implement it from the OpenAPI spec; don't copy GPL code.
  - **Elegoo** (M): their **official Apache-2.0 SDK** (Elegoo Link), keeping its NOTICE. Needs Apple's **multicast entitlement** for UDP discovery, which takes time to get, so **request it early**.
- **Creality K1/K2:** work through Moonraker today. Add them to the catalogue.
- **Bambu LAN** (L): MQTT and FTPS. Since January 2025 control needs Bambu-signed commands unless Developer Mode is on. Later, keeping D-39's rule.

## Done when
- [ ] Find → model → nozzle → connect works, including "Add 3 printers", a pairing QR and export-only.
- [ ] The Process list shows only this printer's presets, grouped. The choice is remembered, and the bed matches it.
- [ ] A Moonraker key or login can be entered and tested, and no error points at a missing field.
- [ ] A second, away-from-home address switches automatically, and the Tailscale guide exists in the app and in `infra/pi`.
- [ ] The connector descriptor is in place, with PrusaLink as its first new user (or an issue, if it slips).
