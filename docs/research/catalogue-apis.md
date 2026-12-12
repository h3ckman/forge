# Catalogue sites: official APIs (spike S16, desk research)

_First checked 2026-12-09; terms, auth, limits and brand rules re-checked 2026-12-12 ([h3ckman/forge#73](https://github.com/h3ckman/forge/issues/73)). Official Thingiverse, MyMiniFactory and Cults pages refuse automated reads (HTTP 403), so their terms come from search snippets of those pages; MyMiniFactory's OpenAPI spec and OAuth doc were read directly from GitHub; Thingiverse's endpoints come from an active third-party client's source. (unverified) marks single-source or snippet-only claims. Policy (D-33): official APIs only, no scraping. How Thingforge reaches them: D-59. What Discover shows: [`../content-policy.md`](../content-policy.md)._

## TL;DR
- **MyMiniFactory:** browse and search work with a user's sign-in, no key needed; downloads need the sign-in. Its **implicit grant plus "mobile login"** needs no client secret, so the app can sign in on its own (if the `client_key` it uses isn't a secret: ask MMF).
- **Thingiverse:** the documented code flow needs the client secret, so it needs a tiny token broker (D-59); the old implicit flow may avoid it (unverified). 300 requests per 5 minutes per token; unapproved apps are capped at 10 users. **Reliability is at risk right now:** a client's README (2026-12-02) says Thingiverse blocks automated requests.
- **Logos:** neither site publishes rules that let an app show its logo. Text names with a link back are fine; logos need written permission. MyMiniFactory owns both since 2026-02, so **one email to MMF** can ask about both logos, the `client_key`, and Thingiverse app approval.
- **Cults3D:** each key belongs to a Cults account, no files through the API: link-out cards only. **Smithsonian:** CC0 files, but the API key must not be shared: a curated shelf in `featured.json`, no runtime API. **NASA:** curated set; never the insignia.

## The sites
| Site | Official API | Auth, cost | What it gives | Effort, flags |
|---|---|---|---|---|
| **MyMiniFactory** | REST v2, OpenAPI 3.0 spec ([`myminifactory-api.yaml`](https://github.com/MyMiniFactory/api-documentation), last commit 2024-06-26) | API key (`key=`) **or** a user's OAuth2 token (scope `basic`); free; rate limits undocumented | Search, objects, images, files, categories, tags, per-object licence flags; download URLs **only with a signed-in user** | **Medium.** Spec has a malformed `tokenUrl` and mismatched security names: trust the OAuth markdown |
| **Thingiverse** | REST (`api.thingiverse.com`) | App token (the developer's own, so a secret) or per-user OAuth2 (code exchange needs `client_secret`); free; 300 req / 5 min per token; 10 users until moderators approve the app (1–3 business days) | Search with licence and category filters, featured/newest/popular/verified, things, files, downloads (redirect), images | **Medium, at risk.** Bought by MyMiniFactory 2026-02-12, runs as its own brand; bot blocking reported 2026-10 and 2026-12 (unverified, no official statement); a blog claims new app approvals stopped (unverified) |
| **Cults3D** | GraphQL (`POST cults3d.com/graphql`) | HTTP Basic: Cults nickname + API key made per account (read-only keys since 2025-08); "dynamic" limits in `x-ratelimit-*` headers (~60/30 s, ~500/day, unverified) | `creationsSearchBatch`, creation fields (name, url, creator, licence, price: field names unverified); **no files** ("hosted on Cults for legal reasons") | **Link-out cards.** No API terms found; Cults asks developers to contact them |
| **Sketchfab** | Data API v3 + Download API | OAuth2 per user; free | Search, licence; glTF/USDZ only, **no STL** | **Later, maybe** (unchanged from 2026-12-09) |
| **Printables** | **No** public API | — | — | **Links and share sheet.** Prusa's hosted MCP server (`mcp.prusa3d.com/mcp`, beta, Prusa sign-in) is for AI assistants, not apps; terms not read |
| **MakerWorld** | **No**; only reverse-engineered APIs behind Cloudflare | — | — | **Links and share sheet.** Ruled out by "official APIs only" |
| **Thangs, Yeggi** | No search API | — | — | Skip |
| **Smithsonian Open Access** | REST `api.si.edu` (api.data.gov key); 3D API at `3d-api.si.edu` "1.0, still alpha" | Key "should be kept private and should not be shared"; 1,000 req/h per key | CC0; glTF/GLB and OBJ (no STL found); GitHub repo archived 2026-05-21, bulk files on AWS Open Data | **Curated shelf** in `catalog/featured.json` |
| **NASA 3D Resources** | No API; [`nasa/NASA-3D-Resources`](https://github.com/nasa/NASA-3D-Resources) (active) and science.nasa.gov/3d-resources | None | "Free and without copyright"; STL and GLB | **Curated shelf** |

## Sign-in without a secret in the app
| Site | Flow | Secret needed? | Token life | Source |
|---|---|---|---|---|
| MyMiniFactory | Authorize `https://auth.myminifactory.com/web/authorize?client_id&redirect_uri&response_type=code\|token&state`; code exchange `POST /v1/oauth/tokens` with HTTP Basic `client_id:client_secret` | Code flow: **yes**. Implicit (`response_type=token`): **no** | Code: 3,600 s + refresh token (refresh needs the secret). Implicit on mobile: 10 min, then `POST /v1/oauth/mobile/login` (`client_key`, `access_token`, `device_info`) → 2 h, renewed with `/v1/oauth/mobile/refresh` (`device_id`). Whether `client_key` is secret: **unverified, ask MMF** | [`oauth2-instructions.md`](https://github.com/MyMiniFactory/api-documentation/blob/master/oauth2-instructions.md), read 2026-12-12 |
| Thingiverse | Authorize `https://www.thingiverse.com/login/oauth/authorize?client_id=…`; exchange `POST /login/oauth/access_token` (`client_id`, `client_secret`, `code`); check `POST /login/oauth/tokeninfo` | Code flow: **yes** ("Client Secret should not be shared or sent to the browser", snippet). A 2016 tutorial shows `response_type=token` (implicit): works today? **unverified** | Undocumented (unverified) | thingiverse.com/developers/getting-started (snippet); [`thingiverse-mcp-v2`](https://github.com/JohnnyTheTank/thingiverse-mcp-v2) `src/auth/provider.ts`, read 2026-12-12 |

Neither documents PKCE.

## Endpoints Thingforge uses
**MyMiniFactory** (`https://www.myminifactory.com/api/v2`, `Authorization: Bearer <user token>`):
- `GET /search?q&page&per_page(30)&sort=visits|date|popularity&order&cat&featured` → `{total_count, items: [Object]}`. No NSFW parameter or field in the spec.
- `GET /objects/{id}`, `/objects/{id}/files`, `/categories`, `/tags/{tag}/objects`, `/users/{username}/objects`.
- Object: `id, url, name, description, views, likes, published_at, featured, designer{username, name, profile_url, avatar_url}, images[{is_primary, thumbnail|standard|large{url,width,height}}], files[{id, filename, download_url, viewer_url, size}], tags[], categories[], license, licenses[{type: mention|remix|commercial-use|exclusivity|share|store, value}], archive_download_url`.

**Thingiverse** (`https://api.thingiverse.com`, `Authorization: Bearer <user token>`):
- `GET /search/{term}/?type=things&sort=relevant|popular|makes|newest&page&per_page&license&category_id` (per_page max 30 or 100: sources disagree).
- `GET /featured`, `/newest`, `/popular`, `/categories`, `/things/{id}`, `/things/{id}/files`, `/files/{id}/download` (redirects to the file).
- Search item: `id, name, public_url, thumbnail|preview_image, creator{name, public_url, thumbnail}, like_count, collect_count, make_count`. Detail adds `license, allows_derivatives, tags[{name}], download_count, file_count`.

## Terms, attribution, content flags
| Site | Terms that matter | Attribution | Adult / weapons |
|---|---|---|---|
| MyMiniFactory | [API guidelines](https://www.myminifactory.com/pages/api-guidelines) (snippet): no scraping or recreating the platform, don't change the logo, don't compete directly; users sign in to download in the app; browsing works without sign-in | Link to the object page, credit the creator with a link to their profile, object licences apply | No NSFW flag in the spec: filter in the app. Policy page not readable (unverified) |
| Thingiverse | [API licence](https://www.thingiverse.com/legal/api) and [developer FAQ](https://www.thingiverse.com/developers/faq) (snippets): don't sell or commercialise users' content without permission, don't redistribute content on other platforms, only actions the user started, handle Thing licences properly; approval revocable | No API-specific rule; the CC licences require creator, licence and link | Firearms and their parts banned, AI screening since 2025 ([The Register](https://www.theregister.com/2025/07/23/thingiverse_drops_3d_gun_designs)); NSFW things are refused without a user token, so **with** a user token they may appear: filter in the app |
| Cults3D | No API terms found | — | No safe/NSFW field documented (unverified) |
| Smithsonian | CC0 "without any attribution, permission, or fee"; the name and sunburst logo are **not** Open Access and need written permission ([si.edu/termsofuse](https://www.si.edu/termsofuse)) | Optional, encouraged | — |
| NASA | Insignia, logotype and seal "may not be used for any purpose without explicit permission"; no implied endorsement ([NASA brand center](https://www.nasa.gov/nasa-brand-center/nasa-logo-use/)) | Credit NASA as the source | — |

## Brand rules: may Discover show their name and logo?
| Site | Name in text | Logo or icon | What to do |
|---|---|---|---|
| MyMiniFactory | Yes, as the source ("From MyMiniFactory") | No public press kit; creator-only promotional assets; guidelines forbid changing the logo | **Ask MMF in writing**; text until then |
| Thingiverse | Yes, describing the relationship accurately (MakerBot's [branding guidelines](https://www.makerbot.com/legal/branding-guidelines/), 2016, the newest found) | Needs "an express written trademark license" | **Ask MMF** (the owner now); text until then |
| Cults3D | Yes, as the source | Press page offers logo files; no rules for apps found | Text; ask if we ever list Cults inside the app |
| Smithsonian, NASA | Factual source line only ("Smithsonian Open Access", "NASA 3D Resources") | **Never** | Text only |

None asks for "Powered by".

## Recommendation (updated 2026-12-12)
1. **MyMiniFactory first**, signed in on the device with the implicit grant and mobile login (no secret), once MMF confirms `client_key` may ship.
2. **Thingiverse second**, through D-59's token broker if its implicit flow is gone, and only after a hands-on test shows the API answers apps today. Ask for approval before passing 10 users.
3. **Cults3D** as link-out cards; **Smithsonian and NASA** as hand-picked shelves in `catalog/featured.json`.
4. **Printables, MakerWorld:** links and the share sheet. Watch Prusa's MCP server.

## Rules for the app
Store and show licence, creator, and source link with every item. Cache metadata, never files; download straight from the source to the user (Thingiverse forbids redistribution). Don't store expiring download URLs. No catalogue key or secret in the app binary (D-33, D-59). Filter adult content in the app for every source (neither API guarantees it with a user token). Text source names; logos only with written permission.

## Next checks (hands-on, [h3ckman/forge#12](https://github.com/h3ckman/forge/issues/12))
With Alex's accounts: MMF implicit + mobile login on a phone; Thingiverse implicit flow, search, thing, files, download; real rate-limit headers; whether search hides mature items for a signed-in user; licence field values. Record results here with the date.
