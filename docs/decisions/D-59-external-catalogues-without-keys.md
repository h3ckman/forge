# D-59 · External catalogues: your own sign-in, on the device

**Status:** Proposed (2026-12-12; the default unless Alex objects; accounts, terms and any hosting need Alex) · **Updated:** 2026-12-12

**Why:** Alex wants Discover to search MyMiniFactory and Thingiverse beside Thingforge's own models (D-33), with their branding on their sections if allowed. D-33 rules out site keys in the app binary. The research (`research/catalogue-apis.md`, 2026-12-12) found: both sites let a **signed-in user** browse and search with their own token, no app key needed; MyMiniFactory's implicit grant and mobile login need no client secret; Thingiverse's documented sign-in needs one to exchange the code for a token. Discover must work with no hub (D-36), keep everything on the device unless the user opts in (D-24), and leave room for a paid build (D-38).

**Decision:**
- **Each person signs in to each site, in the app, and the app talks to the site directly.** Settings › Discover › Sources lists MyMiniFactory and Thingiverse, each off until the person turns it on and signs in (`ASWebAuthenticationSession`, tokens in the Keychain). Searches, browsing and downloads go from the device to the site with that person's token. Nothing passes through Thingforge or the hub. Signing out removes the token and the source.
- **Where a site's sign-in needs the client secret, a token broker does only that step.** One tiny, stateless endpoint holds the secret, swaps the code (and refresh token) for an access token, returns it, and stores and logs nothing; it never sees a search. The same code runs in two places: on the person's **hub** (`forge-hub`, optional, when they have one) and **hosted by Thingforge** on a serverless platform's free tier (Cloudflare Workers or similar) for everyone else. The app picks the hub if it's set up, otherwise the hosted one. Today only Thingiverse may need it, and only if its implicit flow no longer works.
- **No anonymous browsing through an app key.** It would need a key in the binary or a proxy that sees everyone's searches. **Without sign-in, Discover shows Thingforge's own content** (Saved, Featured, Originals, the public-domain shelves) **plus one link-out card per site** ("Browse Thingiverse": opens the site in Safari; share a model back to Thingforge to save it with its licence, D-33 stage 1). Search covers Thingforge's content and each signed-in source.
- **Search is federated on the device:** one query goes to every enabled source at once; results come back grouped by source (a section per site, in a fixed order, each with "See all"), filtered by the content policy before they show; a slow or failing source shows its own error without holding up the others.
- **Branding:** sources are named in text ("From MyMiniFactory", "by @name on Thingiverse") with a link back. Logos or icons only once the site gives written permission, in the form it gives. Smithsonian and NASA marks never.
- **Content:** `content-policy.md` applies to every source: adult content, working weapons and paid items never show; reports go to the site; hiding is on the device.
- **Other sites:** Cults3D gets link-out cards (its API gives no files and its keys belong to an account). Smithsonian and NASA come in through hand-picked entries in `catalog/featured.json`, with no API at runtime.

**Alternatives:**
- **Hub proxy for all catalogue traffic:** keeps keys off the device, but Discover's external sources would then need a hub (against D-36) and the hub would see every search.
- **A hosted proxy for all traffic** (app key on our server, anonymous browsing): browsing without sign-in, but we'd see everyone's searches (the privacy label would change from "Data Not Collected"), run a service with real traffic and cost, and answer to the sites for all users under one key and one rate limit (Thingiverse: 300 requests per 5 minutes per token).
- **Key in the binary, obfuscated:** extractable, against D-33 and both sites' terms.
- **Each person pastes their own API key:** possible for Cults3D and Smithsonian, but a chore no one does; kept as a developer setting at most.

**Consequences:**
- **Costs:** nothing for the app and MyMiniFactory. The hosted broker fits a free tier at hobby scale (a sign-in every few weeks per user); a paid tier is about $5 a month if ever needed. **Alex's call before it's hosted** (an account on the platform, a subdomain of thingforge.app). Until then Thingiverse works for hub users only, or stays off.
- **Privacy:** sign-in happens on the site's own page; the broker briefly handles a token in memory and keeps nothing, so the privacy label can stay "Data Not Collected" (forge-ios `docs/store/privacy-label.md` gets a line when the broker ships; Alex confirms). The privacy policy names the sites a person connects to.
- **D-38:** the broker is the kind of small hosted convenience a paid tier could carry later; nothing here depends on it. The sites' terms don't clearly allow showing their content in a **paid** app: ask before charging (Thingiverse: no commercialising users' content without permission).
- **Needs Alex:** MyMiniFactory and Thingiverse developer accounts and app registrations (his accounts, his acceptance of their terms; steps in `guides/catalogue-sources.md`); one email to MyMiniFactory (which owns both) about logos, the `client_key`, and Thingiverse approval beyond 10 users; hosting the broker, if Thingiverse needs it.
- **Built now, off until then:** forge-ios's providers ship behind the Sources switch with fixture tests; with no client IDs configured, the sources don't appear.
- **Revisit** if Thingiverse's API keeps refusing apps (drop it to link-out cards), or if a site starts supporting PKCE (drop the broker).

Raised in [h3ckman/forge#73](https://github.com/h3ckman/forge/issues/73).
