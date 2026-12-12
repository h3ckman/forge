# Catalogue sources: registering Thingforge with MyMiniFactory and Thingiverse

_For Alex: the accounts, registrations and one email that turn Discover's external sources on (D-59, [h3ckman/forge#12](https://github.com/h3ckman/forge/issues/12)). Claude can't create accounts or accept terms; everything here is Alex's. The sites' developer pages refuse automated reads, so the click paths below come from their docs and search snippets as of 2026-12-12: if a page looks different, follow the page and tell Claude what changed._

## What you'll end up with
| Site | You get | Secret? | Goes where |
|---|---|---|---|
| MyMiniFactory | a **client key** you choose (`thingforge`), which is also the OAuth client ID, and an **API key** | Client key: no (a public name). API key: yes, never in the app | Client key → forge-ios `Config/Catalog.local.xcconfig` as both `CATALOG_MMF_CLIENT_ID` and `CATALOG_MMF_CLIENT_KEY` (gitignored, copied from `Catalog.local.xcconfig.example`). API key → your password manager only |
| Thingiverse | an app's **client ID** and **client secret** | Client ID: no. Client secret: yes | Client ID → the same xcconfig. Client secret → only the token broker (D-59): the hub's `.env` or the hosted broker's secret store, never the app or the repo |

The redirect URI for both: `app.thingforge://oauth/myminifactory` and `app.thingforge://oauth/thingiverse`.

## 1. MyMiniFactory
1. Sign in at myminifactory.com (or create an account) as **Thingforge**, not your personal account, if you want the app's registration separate from your profile. The thingforge.app email works.
2. Open the developer page: **myminifactory.com › your avatar › Settings › Developer** (or myminifactory.com/pages/for-developers, which links to it). Read the **API guidelines** (myminifactory.com/pages/api-guidelines) and accept them if asked: that acceptance is yours.
3. **Settings › Developers › Register your own MMF application** (as of 2026-12-12 the form has no description or flow choice): Name `Thingforge`; Oauth "client key" or application slug `thingforge`; Homepage URL `https://thingforge.app`; Redirect URI `app.thingforge://oauth/myminifactory`; Associated Email the Thingforge address. Tick the reCAPTCHA and press Save.
4. The app's page then shows the client key and an **API key** (a UUID, under API Keys). There's no separate client ID or secret: the client key is the OAuth client ID. Put `thingforge` in forge-ios `Config/Catalog.local.xcconfig` as `CATALOG_MMF_CLIENT_ID` and `CATALOG_MMF_CLIENT_KEY`. The API key lets anyone browse as Thingforge, so it stays in your password manager: it never goes in the app (D-59) or a repo, and it's only for Claude's checks on your Mac. Done 2026-12-12.
5. Tell Claude "MMF registered". Claude then runs the hands-on checks (`research/catalogue-apis.md` › Next checks) on a simulator signed in with your account and records the results.

## 2. Thingiverse
1. Sign in at thingiverse.com (or create an account; the Thingforge address works).
2. Open **thingiverse.com/developers** › **Create an App** (thingiverse.com/apps/create). Read the **Developer's API License Agreement** (thingiverse.com/legal/api) and accept it: yours to accept.
3. Fill in: name `Thingforge`, description as above, website `https://thingforge.app`, **Callback URL** `app.thingforge://oauth/thingiverse`, type **Web App** (the only one with OAuth; the "Desktop/Mobile" token types are the developer's own token, which can't ship).
4. Copy the **Client ID** and **Client Secret** into your password manager. Client ID → `CATALOG_THINGIVERSE_CLIENT_ID = …` in the same file. The secret stays out of every repo.
5. The app starts **unapproved: at most 10 users** can sign in. That's enough for you and testers. Before a public beta lists Thingiverse, press **Request approval** on the app's page (moderators take 1–3 business days, per their docs).
6. Tell Claude "Thingiverse registered". Claude tests the implicit flow first: if it works, no broker is needed.

## 3. One email to MyMiniFactory (owner of both sites)
MyMiniFactory owns Thingiverse since 2026-02, so one message covers both. Send it from the thingforge.app address to MMF's developer or partnership contact (the "Contact us" form on myminifactory.com, topic API or partnerships). Draft:

> **Subject:** Thingforge: showing MyMiniFactory and Thingiverse models in an iOS app
>
> Hello,
>
> I'm building Thingforge (thingforge.app), a free, open-source 3D-printing app for iPhone and iPad: find a model, slice it on the device and print it. I'd like to list MyMiniFactory and Thingiverse models in its Discover tab through your official APIs. Each person signs in with their own account, every model links back to its page and creator, licences are shown and respected, files download straight from you, and nothing is scraped or re-hosted.
>
> Three questions:
> 1. **Logos:** may the app show the MyMiniFactory and Thingiverse logos (unaltered) on the section headers for your models, e.g. "From MyMiniFactory" with your logo? If yes, which files and rules should we use?
> 2. **Mobile sign-in:** our app is registered with the client key `thingforge` and signs each person in with your implicit grant, which works. Your guide's `/v1/oauth/mobile/login` answers `null` for that key, so people have to sign in again every few minutes. Could you enable mobile login for `thingforge`, or tell us the flow you'd like a downloadable app to use (PKCE, perhaps)? Our API key stays off the app.
> 3. **Thingiverse apps:** is app approval (beyond 10 users) still open, and does the API currently accept requests from apps? We'd request approval before our public beta.
>
> The app is free today. If we ever offer a paid version, we'd ask you first before your content appears in it.
>
> Thanks,
> Alex Heck, Thingforge

## 4. Only if Thingiverse needs the token broker
If Thingiverse's implicit flow no longer works, sign-in needs the token broker (D-59). Two ways:
- **On your hub** (free, only for people with a hub): put the client secret in `services/hub/.env`; no account needed. Claude builds the endpoint when the hub exists.
- **Hosted by Thingforge** (for everyone): a free Cloudflare Workers account (or similar) and a subdomain such as `auth.thingforge.app`. **Ask first:** it's a new account and, past the free tier, about $5 a month. Claude writes the worker and the deploy steps; you create the account and add the secret.

## After registration
Claude turns each source on in a TestFlight build only after its hands-on checks pass and the privacy policy names the sites (forge-ios `docs/store/privacy-policy.md`). Turning a source on in a public build is a release question for you (CLAUDE.md › Releases).
