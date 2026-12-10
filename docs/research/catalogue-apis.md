# Catalogue sites: official APIs (spike S16, desk research)

_Checked 2026-12-09 from official docs, terms, and announcements. Several official pages refused automated reads (Thingiverse developer and legal pages, MyMiniFactory developer pages, Cults' API page); those facts come from search snippets of the official pages and need a hands-on check. "Unverified" means exactly that. Policy (D-33, Alex 2026-12-09): official APIs only, no scraping._

| Site | Official API | Auth, cost | What it gives | Effort, flags |
|---|---|---|---|---|
| **MyMiniFactory** | REST v2 with an OpenAPI spec | Free API key for browsing; per-user OAuth2 for file downloads; free (rate limit ~5 req/s per a 2020 report, unverified) | Search, metadata, images, per-object licenses; download URLs for signed-in users | **Medium.** Spec repo last updated 2024-06. Guidelines: link to the object page, credit the creator, respect licenses, no scraping, no competing platform |
| **Thingiverse** | REST (api.thingiverse.com) | Free app registration, app token / OAuth2; 300 requests per 5 min; unapproved apps capped at 10 users (snippet) | Search, metadata, images, files, per-Thing license (older docs) | **Medium.** Bought by MyMiniFactory on 2026-02-12. 2026 reports of 401s and Cloudflare blocks (unverified): test before committing. Terms bar redistributing content |
| **Cults3D** | GraphQL | Nickname + free API key; limits unverified | Search, metadata, images; **no files** | **Low–medium.** Cards that open Cults for downloads |
| **Sketchfab** | Data API v3 + Download API | OAuth2 per user; free; limits unpublished | Search, metadata, license; downloads as glTF/USDZ only, **no STL** | **Medium.** Must show license, credit creator and Sketchfab; future unclear after the Fab migration |
| **Printables** | **No** public API (internal GraphQL, unsupported) | — | — | **Link and share sheet only.** Prusa launched a beta MCP server (2026-11-30) for AI assistants with a Prusa account; terms for apps unverified. Worth asking Prusa |
| **MakerWorld** | **No**; partner access on application | — | — | **Link and share sheet only.** Bambu sent a cease-and-desist over reverse engineering in 2026 (secondary source) |
| **Thangs** | Upload/membership APIs only, for Thangs designers | — | No search | Skip |
| **Yeggi** | None found | — | — | Skip |
| **Smithsonian Open Access** | REST (`api.si.edu`); 3D API in alpha | Free api.data.gov key, ~1,000 req/h | CC0; 3D as glTF/GLB/OBJ | **Low.** Museum scans, not FDM designs |
| **NASA 3D Resources** | No API; a GitHub repo (~5 GB) with a 3D-printing folder | None | NASA media guidelines | **Low.** A curated, bundled set for Featured |

Sizes (from the same sources): Thingiverse ~2.5 M+ models and ~8 M users; Sketchfab 1 M+ CC-licensed models; Smithsonian ~2,200 3D models at launch. Others unverified.

## Recommendation
1. **First: MyMiniFactory** (documented spec, free key, license per object, clear app guidelines).
2. **Also first, after a hands-on test: Thingiverse** (largest free catalogue; same owner as MyMiniFactory now, so one conversation could cover both).
3. **Next: Cults3D** as cards that open Cults to download; a **public-domain shelf** (Smithsonian API + a curated NASA set) in Featured.
4. **Later, maybe: Sketchfab** (no STL; not print-oriented).
5. **Links and the share sheet only: Printables, MakerWorld, Thangs, Yeggi.** Watch Prusa's MCP server; ask Prusa about app terms.

## Rules for the app
Store and show license, creator, and source link with every item. Cache metadata, never files; download straight from the source to the user (Thingiverse forbids redistribution). Don't cache expiring download URLs. Catalogue keys never ship in the app binary: per-user sign-in where the site offers it, otherwise a proxy on the hub (D-33). All free at hobby scale; bigger audiences need Thingiverse app approval.

## Next checks (hands-on, before building)
Register a MyMiniFactory key and a Thingiverse app; call search, object, and download endpoints; confirm rate limits, license fields, and current terms; record results here with the date.
