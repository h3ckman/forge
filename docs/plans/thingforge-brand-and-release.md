# Plan: Thingforge, the brand, and getting ready for the App Store

_Status: in progress, updated 2026-12-24. The name is decided and claimed: domains, email, the GitHub org and the social handles are Alex's. Steps 2–5 and 7 are done; Alex's register checks (step 1) and App Store readiness (step 6) remain; what's left of both is the Done when list of [h3ckman/forge#60](https://github.com/h3ckman/forge/issues/60). Source: Alex's design session (the brand kit made as "Layersmith": `icon-direction.md`, `color-roles.md`, the icon layers and `build.py`). The name is recorded in [D-58](../decisions/D-58-thingforge-name.md); tracked in [h3ckman/forge#60](https://github.com/h3ckman/forge/issues/60)._

## Decided (Alex, 2026-12-12)
- **Name: Thingforge.** One word, one capital, everywhere.
  - It covers the whole app: scan a thing, create it, slice it, print it.
  - "Forge" keeps the anvil icon, the cooling palette and the link to the internal project name.
- **IDs: `app.thingforge`** for everything: the app, its extensions, the app group and the iCloud container. It's the reverse of `thingforge.app`, which Alex owns.
- **App Store name: "Thingforge: Make It Real"** (24 of 30 characters). Proposed subtitle: "Scan, design, slice and print" (29), which is also where search weighs keywords.
- **Claimed (2026-12-12):** `thingforge.app` (the main domain), plus `thingforge.net`, `thingforge.store` and `thingforge.ai`, held so nobody else takes them; the GitHub org `thingforge`. `thingforge.co` wasn't taken. Email at `thingforge.app` for the social accounts (step 1).
- **Privacy: nothing leaves the device by default.** The Claude provider is the user's own choice, with their own key.
- **The brand kit's assets are cleared for use** (the reference images included).
- **The theme stays as it is.** The brand adds an icon, a name and a few tokens, not a restyle (step 5).

**Names ruled out, and why:**
- **Layerforge:** a pending US application for LAYERFORGE covers 3D-printing filament (serial 99738948).
- **Layersmith:** clean, but its `.com`, `.app` and most handles are taken.
- **"Layer" names in general:** they only describe printing.

## What changes, and what doesn't
| Name | What it is | Changes? |
|---|---|---|
| **Thingforge** | The app, the project and the brand: the only name people see | **New** |
| Forge | Left on the repos (forge, forge-ios, forge-android), folders, Swift modules (`ForgeUI`, `ForgeTokens`…), targets and schemes from before the rename | Not renamed for now (Alex deciding); never in anything people read |
| SlicerKit, sampo-3d, OrcaCore | Developer libraries with their own names | Stays |


## Native first (the rule for every step)
- System fonts, SF Symbols, system controls, lists, sheets and Liquid Glass stay as they are. No custom chrome, bevels, textures or fonts.
- Colour comes only through `ForgeTokens`; no hex in views. System colours stay for success, warning and error.
- Any change to how a screen looks gets before/after screenshots in its PR (light, dark, Increase Contrast) and Alex's OK.

## Steps
### 0. Gate: Alex checks the current build on his iPhone
Version 0.1.0 with SlicerKit 0.1.2 (the wgpu G-code preview). Nothing below starts until that's done.

### 1. Claim the name (Alex, now)
**Checked by Claude, 2026-12-12** (quick checks, not legal clearance):
| Check | Result |
|---|---|
| USPTO | No THINGFORGE marks, live or dead |
| Domains | `thingforge.com` taken, with nothing found running there; `.app`, `.co`, `.io`, `.dev` free |
| Handles | X, TikTok, YouTube free; Facebook, Pinterest taken; Instagram not checked |
| GitHub | `thingforge` free |
| App Store, web | Nothing named Thingforge |

**The one risk:** "Thing" echoes Thingiverse (UltiMaker).
- "Thing" is an everyday word used by many brands (Thinger.io, Nordic's Thingy, PTC's ThingWorx), and the names differ overall.
- Trademark and clearance work is tracked in the private forge-business repo (DOC-11).

**Alex:**
- [x] Domains: `thingforge.app`, `.net`, `.store`, `.ai` (Squarespace), with WHOIS privacy on for all four.
- [x] GitHub org `thingforge`.
- [x] Email at `thingforge.app` by **Squarespace email forwarding** (2026-12-12): `hello@` (public, social sign-ups), `support@` (the App Store listing) and `devs@` (GitHub, Apple developer accounts), all forwarding to Alex's inbox. All three verified. Replies come from his own address; a real inbox later (iCloud+ Custom Email Domain or Google Workspace) means removing the forwarding rules first, and the addresses stay the same.
- [x] Social handles claimed (2026-12-12), signed up with `hello@thingforge.app`; YouTube in its own Google account on that address.
- [ ] WIPO's Global Brand Database and the UK register, by hand.

Recorded as **[D-58](../decisions/D-58-thingforge-name.md)** (2026-12-12): the name, the IDs, "Forge" as the internal family. It fulfils D-43's "Name" item.

### 2. Bring the brand kit into forge (`design/brand/`, `tools/icons/`)
**Done 2026-12-12:** the kit is in `design/brand/` and `tools/icons/`, renamed to Thingforge; the build reproduces (33 exports, 10 composed SVGs); the Icon Composer steps for Alex are in `design/brand/icon/README.md`.
- Copy the kit, renaming Layersmith to Thingforge in file names, text and `build.py`.
- Rebuild with `python3 tools/icons/build.py` (needs `librsvg` and `imagemagick`) and check `export/preview/preview.png`. The artwork itself doesn't change.
- `design/brand/NOTICE.md`:
  - every asset is original or cleared by Alex (2026-12-12);
  - the name and icon are all rights reserved, outside the open licences (D-23);
  - trademark is their real protection.

### 3. The app icon (forge-ios)
- The deployment target is iOS 27, so the Icon Composer `.icon` file is the only icon needed (no asset-catalog fallback).
- **The artwork is v2, the spark (2026-12-12):** a faceted steel anvil with a spark burst on deep graphite, one appearance, made with Gemini; the layered anvil was dropped (`design/brand/icon-direction.md`).
- **Alex builds `Thingforge.icon` in Icon Composer (about five minutes)**, from the layers in `design/brand/icon/export/icon-composer/`, glass off (`design/brand/icon/README.md`). Previously: groups Glow / Anvil / Hot, light and dark, tinted and clear. It's a GUI app Claude can't drive.
- Claude adds it to the target, removes the old `AppIcon`, and screenshots every appearance on iPhone and iPad into the PR.
- Widgets and the share extension show the app's icon.

### 4. The name and IDs in the app (forge-ios)
- **IDs:**
  - `FORGE_BUNDLE_PREFIX = app.thingforge` in `Config/Base.xcconfig`;
  - `PRODUCT_BUNDLE_IDENTIFIER` becomes `$(FORGE_BUNDLE_PREFIX)`, giving the app `app.thingforge`;
  - extensions: `app.thingforge.share`, `app.thingforge.widgets`, `app.thingforge.liveactivity`…;
  - `group.app.thingforge` (app group), `iCloud.app.thingforge` (iCloud container), and the keychain group to match.
- **The free-team trap:** a bundle ID registered by the free Personal Team can't later be used by the paid team.
  - Local builds keep `Signing.local.xcconfig`'s own prefix (`com.alexheck`), so `app.thingforge` is only ever registered in the paid account.
  - Check that the override still applies after the change.
- **What the switch does on Alex's phone:**
  - the renamed app installs as a new app next to the old "Forge";
  - projects in the old iCloud Drive folder and the stored Claude key stay with the old app.
  - No users exist, so there's no migration. Alex re-adds his printer and key, then deletes the old app.
- **User-facing text:** `CFBundleDisplayName` "Thingforge", with extension names meant for people. Every user-facing "Forge" changes:
  - permission prompts in `Info.plist`;
  - the String Catalogs;
  - help and guidance content;
  - App Shortcuts phrases (via `${applicationName}`);
  - Live Activity and widget text;
  - the About screen.
  
  Found by search, so nothing is missed.
- Targets, modules, folders and internal URL schemes don't change.

### 5. Colour: keep the theme, add only what earns its place
Today's theme already is the icon's palette:
- **The accent:** `#E0531B` in light mode and `#FF6A2E` in dark, with Increase Contrast variants. The icon's hot layer runs to `#E0450C`, a shade most people can't tell apart.
- **Background and text:** system backgrounds and greys.

**By default, nothing visible changes.**
1. **Keep `color.accent` as it is.** Swapping to `#E0450C` gains almost nothing: contrast on white goes from 3.9 to 4.2, and neither reaches 4.5 for small text.
2. **Add `color.accentText` (`#C2410C`, 5.2:1 on white)** for small accent-coloured text and links in light mode, only where such text exists.
3. **Add the brand tokens unused:** `brand.secondary` (bronze), `brand.tertiary` (steel), `ember-line`, `temperature.*`. They're ready for later features (the "hot line" progress, temperature graphs, compare mode), each with its own screenshots.
4. **Printer-state colours stay as they are.** The kit's ember / bronze / steel mapping is an idea for later.

_Done 2026-12-12: `color.accentText` and `design/tokens/brand.tokens.json`; `git grep accentText` lists where it is used._

### 6. App Store readiness (Alex signs and submits; Claude prepares)
| Item | Who | Notes |
|---|---|---|
| Apple Developer Program (paid) | Alex | **Enrolled, Alex, 2026-12-12** |
| App Store Connect record: name, `app.thingforge`, SKU | Alex | Reserves "Thingforge" in the store |
| Upload pipeline: archive, sign, upload to TestFlight from CI | Claude | **Built 2026-12-12** ([forge-ios#92](https://github.com/h3ckman/forge-ios/issues/92)): forge-ios's **Tester release** workflow archives, signs automatically with an App Store Connect API key, uploads, creates the GitHub tester release (D-57) and sets What to Test. Without the secrets a run skips cleanly. Alex's setup, click by click: forge-ios `docs/guides/testflight.md` (App IDs and group, app record, an **Admin** API key, four repo secrets) |
| Demo content for screenshots and review | Claude | **Done 2026-12-12** ([forge-ios#93](https://github.com/h3ckman/forge-ios/issues/93)): Settings › Demo mode (and `-demo.enabled YES` for UI tests) shows sample projects made on the device (a vase with its slice, a gear, a cube; CC BY-NC-SA 4.0) and a simulated printer part way through a print; the person's own printers and folder come back when it's off. Explained in forge-ios `docs/store/app-review.md` |
| Screenshots: iPhone 6.9″, iPad 13″, light and dark | Claude | **Flow done 2026-12-12**: the `Screenshots` scheme's UI test and `tools/store/screenshots.sh` (own simulators, 9:41 status bar) write forge-ios `docs/store/screenshots/`; Alex picks the set |
| Privacy label and policy | Claude drafts, Alex approves | **Drafted 2026-12-12**: forge-ios `docs/store/privacy-policy.md` (and the generated page for `thingforge.app/privacy`, not published), `privacy-label.md`: **Data Not Collected**, checked against Apple's definitions (the Claude provider is the user's own account, straight to Anthropic; nothing reaches us), and `App/Sources/PrivacyInfo.xcprivacy`. The in-app opt-in wording (Settings › AI › Claude) was already clear. Alex approves, then publishes the page |
| Export compliance | Claude | **Done 2026-12-12**: `ITSAppUsesNonExemptEncryption = NO` (HTTPS through URLSession, CryptoKit hashing, the Keychain; the Orca core has no OpenSSL) |
| Age rating, content rights | Claude drafts | **Drafted 2026-12-12**: forge-ios `docs/store/age-rating.md` (4+) and content rights in `listing.md` |
| Open-source obligations | Claude | The Orca engine is AGPL (D-38): the Licenses screen links the exact source for each release (OrcaCore tag, SlicerKit version), and every NOTICE is bundled. **Not met yet (2026-12-24):** OrcaSlicer's, SlicerKit's and Sampo3D's rows open GitHub instead of a bundled text, and Sampo3D's Rust crates aren't listed ([h3ckman/forge-ios#436](https://github.com/h3ckman/forge-ios/issues/436)) |
| Name, subtitle, description, keywords, What's New | Claude drafts, Alex approves | Name "Thingforge: Make It Real"; subtitle "Scan, design, slice and print". **Drafted 2026-12-12** in forge-ios `docs/store/listing.md` (description, promotional text, keywords, category, checked by `tools/store/check_listing.py`). What's New comes from `tools/release/notes.py --format appstore` |
| Support URL, marketing page | Claude | On `thingforge.app` (GitHub Pages behind the domain), with the icon (`export/web/`); support email `support@thingforge.app`. **Planned 2026-12-12** in forge-ios `docs/store/listing.md`: `/support` and `/privacy` must be live before external TestFlight and submission; not built or published yet |
| Legal checks before any paid build | Alex | Tracked in the private forge-business repo; not blocking TestFlight |

### 7. Docs and repos
**Done 2026-12-12:** the READMEs of forge, forge-ios, forge-android, SlicerKit and sampo-3d, and forge's overview, summary, pitch kit (now private), roadmap and `CLAUDE.md`, say Thingforge; the icon heads forge's and forge-ios's READMEs. Each repo's GitHub description names Thingforge, with `thingforge.app` as the homepage of forge and forge-ios.
- READMEs, the overview and summary docs name Thingforge, and nothing else (Alex, 2026-12-12: no "built on Forge", no dated status in READMEs).
- **The social preview (Alex, by hand: GitHub has no API for it):** for **forge** and **forge-ios**, open the repo › **Settings** › General › **Social preview** › **Edit** › **Upload an image…**, and choose `design/brand/icon/export/github/social-preview-1280x640.png` from a forge checkout (1280×640, under GitHub's 1 MB). SlicerKit and sampo-3d are libraries and keep GitHub's default card.
- The roadmap's launch track and the Project's "Store" gate link this plan. Repo names don't change.

## Order and size
| Step | Size | Blocks |
|---|---|---|
| 1: claims (Alex), then D-58 | S | 2–7 |
| 2: brand kit | S | 3 |
| 3: icon (Alex in Icon Composer, then Claude) | S | |
| 4: IDs and name | M | 6 |
| 5: two tokens | S | |
| 6: demo content, screenshots, privacy, pipeline | L | TestFlight |
| 7: docs (done) | S | |

Steps 3, 4 and 5 can run as three separate PRs in forge-ios at once; 6 needs 4 merged.

## Out of scope
- Renaming repos, modules or targets.
- Android's icon (ready in `export/android/`; with D-29).
- Alternate app icons, including the D&D variant (later).
- Printer-state recolouring.
- A custom anvil symbol.

## Still for Alex
1. The WIPO and UK register checks (step 1).
2. The Icon Composer session.
3. The Developer Program and the App Store Connect record.
