# 07 · Discover and Search

**Status:** Built in part in [Phase 2](phase-2.md) (P2.2): categories on the page, the model page, the failed-source states. Deferred: browsing without an account (Phase 2 decision 8). Left for after the overhaul: the daily Featured list, the on-device estimate, photos marked as photos ([h3ckman/forge-ios#393](https://github.com/h3ckman/forge-ios/issues/393)) · **Part of:** [the UI overhaul](README.md) · **Size:** L · **Updated:** 2026-12-21

**Outcome:** closed with the UI overhaul on 2026-12-24 ([its outcome](https://github.com/h3ckman/forge/issues/212#issuecomment-8021870552)). What this section planned and the overhaul didn't build is tracked in [h3ckman/forge-ios#393](https://github.com/h3ckman/forge-ios/issues/393).

**Goal:** Discover is different every day. It shows real prints, puts categories on the page, works without an account wherever a site allows that, and its model page answers "will this print well on *my* printer?"

## Today
- **The feed is fixed.** Signed out, the same nine NASA models fill the hero, Featured, "Space" and "Kits", and one model can appear four times.
  - There's no rotation, date logic or refresh. Site rows are cached for 6 hours.
  - `featured.json` ships inside the app.
- **Pictures are renders**, never photos of printed objects.
  - MyMiniFactory's photos of other people's prints are counted, then thrown away.
  - `CatalogImage` can't mark a picture as a photo.
- **Categories** are a single row that opens Search.
- **Sign-in:** MyMiniFactory and Thingiverse exist only once you sign in (D-59).
  - That's our policy, not the sites' limit:
    - MyMiniFactory's guidelines say browsing doesn't need the user to log in;
    - Thingiverse accepts a read-only app token.
  - MyMiniFactory sign-ins expire after about 10 minutes.
- **The model page has no** 3D view, estimate, file chooser or collapsible description.

## The front page (top to bottom)
1. **Today:** one large hero (a story or a model) that changes every day. A soft ember glow sits behind the picture, with the date label "Sunday, 14 December".
2. **Categories:** tiles with our domain icons:
   - Calibration
   - Around the house
   - Tools
   - Gadgets
   - Toys & games
   - Minis
   - Learning
   - Art & decor
   - Hobbies

   Each opens a category page across every source.
3. **Make your own:** templates, including Thingforge Originals. *Customize* opens the template page ([05](05-create.md)).
4. **Fits your printer · Quick prints:** models that fit your bed and print in under about an hour, using on-device estimates (below).
5. **Trending this week:** MyMiniFactory without an account, and Thingiverse when you're signed in.
6. **Real prints:** photos of finished prints (MyMiniFactory's makes, and "Your recent prints" from your own print records).
7. **Stories:** editorial, from `featured.json`.
8. **Seasonal:** shelves with start and end dates (holidays, back to school, contests linking to the sites).
9. **Bookmarks and Recent:** a toolbar button, plus a shelf when not empty.

## Freshness, without tracking
- **Daily rotation:** shelves rotate with the date plus a random value kept on the device. No model appears twice on one screen. An item seen three times without a tap moves down.
- **A curated feed outside the app:** `featured.json` gets `start` and `end` dates and is fetched weekly from a **static file** (thingforge.app or GitHub Pages). It's a plain GET with no identifiers and no server logic. The copy bundled in the app is the fallback.
- **Pull to refresh.** A line says when the curated list last changed.

## Catalogues
The research is in the session notes. Recommendation (decision 4):
| Site | Browse and search without an account | With your sign-in |
|---|---|---|
| **MyMiniFactory** | **Yes, with Thingforge's app key**, straight from the device (no proxy). Its guidelines allow browsing without login. If the key is revoked, we fall back to sign-in | downloads, likes, collections, posting a make, uploads |
| **Thingiverse** | **No** for now: one app token would be a single rate-limit bucket for everyone, Cloudflare blocks scripts, and its terms put a paid build at risk (D-38) | search, downloads, likes, makes, collections |
| Printables, MakerWorld, Cults3D, Thangs | no public API: **link-out cards** that open the site in the app's browser, then importing through the share sheet | — |

- **Amend D-59** for MyMiniFactory. Ask MyMiniFactory (which owns Thingiverse) in the email D-59 already plans. Contacting them is Alex's call.
- **Cache metadata, never files.** Thingiverse bans redistribution, and MakerWorld sues over re-uploads.
- **Fix the 10-minute MyMiniFactory sign-in** with a refresh and a clear "signed out" state.

## The model page
- **Pictures:** tap the hero and it becomes an **interactive 3D view**. The gallery shows photos of real prints first, each marked as a photo or a render.
- **Basics:** creator, licence (plain words: "You can print it and share it, not sell it"), and source.
- **Files:** each file with its size in mm. For multi-file models, a chooser lets you pick which files go on the plate.
- **An estimate:** "About 2 h 10 m · 24 g on your Ender 3". It comes from a quick slice on the device in the background, cached, and only when a printer is set up (D-36).
- **Actions:**
  - **Print…** (primary);
  - **Download** (to Library, once), which becomes **Open** afterwards;
  - **Bookmark**;
  - **Share**;
  - **Open on the site**.

  The description is collapsible. Report and Hide stay in ⋯.

## Search
- **Sources:** one field across MyMiniFactory (without an account), your sites when signed in, templates, Library, the printer's files and Help.
- **Filters:** licence, fits my printer, free, and has photos of prints.
- **Later:** search by shape (as Thangs does) and Visual Intelligence ("models like this part", [14](14-platform.md)).

## After the UI overhaul
These need sign-in and the sites' APIs. Both MyMiniFactory and Thingiverse have APIs for them.
- **Post a make** (a photo of your print) and save to collections.
- **Publish your own designs** from Library.
- **Later, a profile on thingforge.app.** Keep `CatalogAccount` general: search, download, bookmark, collect, post a make, upload.

## Done when
- [ ] The front page differs on three days in a row and repeats nothing within a screen.
- [ ] The categories are on the page.
- [ ] MyMiniFactory works without an account (if decision 4 is yes).
- [ ] The model page has the 3D view, files, estimate, licence in plain words, and photos marked as photos.
- [ ] `featured.json` has dates and is fetched from a static file. Snapshots in the matrix.
