# 08 · Sharing and links

**Status:** Done, built in part (2026-12-21) · **Part of:** [the UI overhaul](../../ui-overhaul/README.md) · **Size:** M · **Updated:** 2026-12-21

**Outcome:** Phases 1 and 2 built Share from Library, the share extension as Save to Thingforge, `forge://` links for every page and Spotlight. Left for after the overhaul: `thingforge://` and universal links, Handoff, print cards, catalog-page import, "Open in" landing in Library ([h3ckman/forge-ios#393](https://github.com/h3ckman/forge-ios/issues/393)).

**Goal:** Anything in Thingforge can go out, and anything 3D can come in. Links open the right page, between your devices and from the web.

## Today
- **Out:**
  - **Possible:** sharing a Discover page's URL, and exporting G-code.
  - **Not possible:** sharing a model, a project or a print.
- **In:**
  - **The share extension** takes STL, 3MF, OBJ, G-code, USDZ and links. Any web page becomes a project that holds only the link.
  - **Document types:** STL, 3MF, OBJ and G-code are registered. Opening a model makes a temporary plate (not in Library), and may replace an open plate without asking.
  - **Not handled:** USDZ, PLY, STEP, `.g` and `.bgcode`.
- **Links:**
  - Only `forge://printer` and `forge://projects` work.
  - There are no universal links (no associated-domains entitlement) and no Handoff.
- **Spotlight** has only projects and printers. Entries are never removed, and demo mode's samples get indexed.

## Out
- **From a model page or Library:**
  - share the model file (STL, 3MF, OBJ);
  - share the project (a 3MF with provenance, D-42, or a zip);
  - share G-code.

  Everything goes through the share sheet: AirDrop, Files, Mail, and "Open in Shapr3D or Nomad".
- **A print card:**
  - An image built from your photo of the print, or a studio render.
  - It shows the name, printer, time, filament and layer height, with a small Thingforge mark.
  - It follows the theme.
  - It's made for Messages, Reddit and Discord (Strava-style).
  - Later: a **print passport** that sums up a project's versions.
- **Catalogue links:** the page's URL, as today.

## In
- **The share extension knows catalogue pages:**
  - MyMiniFactory and Thingiverse URLs: read the details through the API, download the files (where your sign-in allows), and save a project with its source, creator and licence.
  - Other sites: save the link and offer **Open page**. Files downloaded in Safari import with the source attached.
  - It says where things went: "Saved to Library › Hook", with an **Open** button.
- **"Open in" and document types:**
  - models arrive **in Library** (the Inbox location), then open on the model page;
  - G-code opens on the G-code page;
  - add USDZ and PLY (view), `.g`, `.bgcode` (if readable) and STEP (Info only, said plainly);
  - opening a file while a plate is open asks first.

## Links
- **Scheme:** rename it to `thingforge://`, keeping `forge://` as an alias for one release.
- **Routes:** `project/<path>`, `model/<path>`, `printer/<id>`, `create/measure`, `create/template/<id>`, `discover/<site>/<id>`.
- **Universal links:** on `thingforge.app`, from a static `apple-app-site-association` file on the future website (GitHub Pages works). Each has a web fallback. Anything private, such as a printer's address, goes in the URL **fragment**, so it never reaches a server.
- **Pairing QR:** a printer QR opens Add printer, filled in ([09](09-printers.md)).
- **Handoff:** `NSUserActivity` for the model page, project, plate and a Discover item, between iPhone and iPad (and a Mac app later).

## Spotlight, Siri, dragging
- **Spotlight:** index models, projects and G-code from the index ([10](../../ui-overhaul/10-data.md)), with thumbnails and sizes. Remove deleted items. Never index demo content.
- **App Intents:** "Open my hook project", "Print the last thing I made". The entities match the index. "Slice a File" stops offering USDZ.
- **Drag and drop:** out of Library and the model page, and into Library (iPad and Mac).

## Later
App Clips for a printer QR need an App Store build (D-38).

## Done when
- [ ] Models, projects, G-code and print cards can be shared.
- [ ] A MyMiniFactory or Thingiverse page shared from Safari becomes a project with files and licence.
- [ ] "Open in Thingforge" lands in Library.
- [ ] The `thingforge://` routes and universal links work, and Handoff moves a model page from iPhone to iPad.
- [ ] Spotlight finds models with thumbnails, never shows deleted or demo items, and finds no USDZ in "Slice a File".
