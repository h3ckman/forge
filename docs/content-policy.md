# Content policy: what Discover shows

_What every Thingforge app shows in Discover, what it filters, how reports work, and how sources are credited. Applies to Saved, Featured, Originals and every external catalogue (D-33, D-59). The filter's word lists are data in [`../catalog/content-filter.json`](../catalog/content-filter.json), shared by every app. Raised in [h3ckman/forge#73](https://github.com/h3ckman/forge/issues/73)._

## Principles
- **Discover is a shop window, not a gate.** It decides what Thingforge *suggests and lists*. It never decides what you may open, slice or print: a file you import yourself (Files, a link, the share sheet) is an ordinary project file (D-33).
- **Each site moderates its own content.** Thingforge shows other sites' models through their official APIs and links back; it hosts no one's files and has no uploads (D-33 stage 5). Reports go to the site that hosts the model, and Thingforge also hides it on the device at once.
- **Safe by default, with no account.** The filters below are always on; there is no "show everything" switch. That keeps the app's age rating honest (forge-ios `docs/store/age-rating.md`) and needs no age check.
- **Nothing about you leaves the device for this.** Filtering and hiding happen on the device; hidden items and creators are stored locally (D-24).

## What Discover never shows
| Category | Examples | How it's caught |
|---|---|---|
| **Adult or sexual content** | Nudity, sexualised figures | The site's own flag where its API has one (Thingiverse marks NSFW things; MyMiniFactory's and Cults' APIs document none, `research/catalogue-apis.md`), then the word list |
| **Weapons that work** | Firearms or their parts (frames, receivers, lowers, auto sears, bump stocks, suppressors, magazines), ammunition, explosives, knuckle dusters, blades meant as weapons | The word list on name, tags and category; the site's own category where it has one |
| **Instructions or parts to defeat safety or law** | Lock bypass tools, skimmers, untraceable-gun kits | The word list |
| **Hate and harassment** | Hate symbols, harassment of real people | The site's moderation; the word list for the obvious terms |
| **Paid models** | Store items and paid tiers on MyMiniFactory and Cults | The API's price field: only free models are listed (no purchases through links out of the app, so no App Store payment questions) |

**Props, costume and toy weapons are a grey zone.** A cosplay sword or a blaster prop on a fantasy figure is fine; anything named as a real firearm part is not. The word list errs toward hiding: a hidden prop costs little, a listed gun part costs the app. Thingforge's own content (Originals, Featured) contains no weapons at all.

**Filters run in order:** the site's own safety flag (if it says mature, the item is dropped), then the price, then the word list on name, tags and category (whole words, case-insensitive; the list includes common misspellings). An item that fails is dropped from results before it reaches the screen; it isn't blurred. Search queries that are themselves on the list return nothing, with a plain "Discover doesn't list these" line.

**Thingforge's own lists** (`catalog/featured.json`, the Originals): reviewed by hand before they're added, same rules.

## Licenses
- **Every card shows the license** (short name, e.g. "CC BY-NC 4.0") and the creator. Tapping the license opens its text.
- **Missing or unknown license** shows as "All rights reserved, check the source". It can still be saved (it's your copy for personal printing), but Design and AI tools treat it as No Derivatives.
- **The license travels with the file:** saving records source, creator, license and the source link in `forge.json` (D-12, D-33); exports and shares show attribution.
- **Tools respect it:** no remixing No-Derivatives models in Design or with AI; NonCommercial stays non-commercial (Thingforge never sells or offers a model for sale).
- **Files come straight from the site to you.** Thingforge caches metadata and thumbnails for a short while, never model files, and never stores expiring download links (`research/catalogue-apis.md`).

## Credit and the sites' brands
- **Every external item links back** to its page on the site and names its creator ("by @name on MyMiniFactory").
- **Section headers** for an external catalogue use the site's name in text, plus its logo or icon only where the site's brand rules allow it (per site in `research/catalogue-apis.md` § Brand rules) and only in the form they allow. Thingforge never implies a partnership or endorsement, and never changes another site's logo.
- **A source can be turned off** in Settings › Discover; its section and its results in Search disappear.

## Reports, hiding and takedowns
On every external item, a **⋯ menu** offers:
1. **Report on <site>…**: opens the model's page on the site, where its own Report button is (in Safari, outside the app). The site decides.
2. **Hide this model** and **Hide models by <creator>**: removed from this device's Discover and Search at once; undo in Settings › Discover › Hidden.

At the same time, Thingforge drops the item from its own lists if it's there.

**Reports about Thingforge's own content** (Originals, Featured) and **takedown requests** from a creator or rights holder go to the support address in the App Store listing (forge-ios `docs/store/`) or a GitHub issue. Thingforge answers within 7 days; anything plausibly infringing or unsafe is removed from `catalog/` first and reviewed after (a removal ships with the next app build or catalogue update). External items are taken down by their site; Thingforge forwards the request to the site and adds the item to the word list's blocked IDs meanwhile.

**Abuse of reporting:** none needed today: nothing is shared between Thingforge users.

## Apple's rules this meets
App Store Review Guideline 1.2 (user-generated content) asks for a way to filter objectionable material, a way to report it, a way to block abusive users, and published contact information. Discover meets them with the filters above, "Report on <site>", "Hide models by <creator>", and the support address. When external catalogues ship, forge-ios's age rating answers are re-checked (forge-ios `docs/store/age-rating.md`, "Revisit before").

## Changing this policy
Edit this page and `catalog/content-filter.json` in the same change; apps pick up the list on their next build. A change that loosens what's shown is a decision (a D-number), not a quiet edit.
