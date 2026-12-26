# Catalogue sources: registering Thingforge with MyMiniFactory and Thingiverse

_For Alex: the accounts, registrations and one email that turn Discover's external sources on (D-59, [h3ckman/forge#12](https://github.com/h3ckman/forge/issues/12)). Claude can't create accounts or accept terms; everything here is Alex's. The sites' developer pages refuse automated reads, so the click paths below come from their docs and search snippets as of 2026-12-12: if a page looks different, follow the page and tell Claude what changed._

**Where this stands (2026-12-24):** Thingforge is registered at both sites, and both worked in the app on 2026-12-12. Left for you, before the first beta: Thingiverse's **Request approval** (section 2, step 5) and the message in section 3, tracked in [h3ckman/forge#417](https://github.com/h3ckman/forge/issues/417).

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
3. Fill in: name `Thingforge`, description as above, website `https://thingforge.app`, **Callback URL** `app.thingforge://oauth/thingiverse`, type **Web App** (the only one with OAuth; the "Desktop/Mobile" token types are the developer's own token, which can't ship). Thingforge has its registration already, so keep it: on 2026-12-25 the form looked as if it took only **Thing App**, with every other type grayed out.
4. Copy the **Client ID** and **Client Secret** into your password manager. Client ID → `CATALOG_THINGIVERSE_CLIENT_ID = …` in the same file. The secret stays out of every repo.
5. The app starts **unapproved: at most 10 users** can sign in. That's enough for you and testers. Before a public beta lists Thingiverse, press **Request approval** on the app's page (moderators take 1–3 business days, per their docs).
6. Tell Claude "Thingiverse registered". Claude tests the implicit flow first: if it works, no broker is needed.

## 3. One email to MyMiniFactory (owner of both sites)
MyMiniFactory owns Thingiverse since 2026-02, so one message covers both: logos on the section headers, mobile sign-in for the client key `thingforge`, whether an app anyone can download may carry that key, and Thingiverse app approval beyond 10 users. Send it from the thingforge.app address through the "Contact us" form on myminifactory.com (topic API). The draft is in the private forge-business repo (`docs/partners.md`).

## 4. Only if Thingiverse needs the token broker
If Thingiverse's implicit flow no longer works, sign-in needs the token broker (D-59). Two ways:
- **On your hub** (free, only for people with a hub): put the client secret in `services/hub/.env`; no account needed. Claude builds the endpoint when the hub exists.
- **Hosted by Thingforge** (for everyone): a free Cloudflare Workers account (or similar) and a subdomain such as `auth.thingforge.app`. **Ask first:** it's a new account and, past the free tier, about $5 a month. Claude writes the worker and the deploy steps; you create the account and add the secret.

## After registration
Claude turns each source on in a TestFlight build only after its hands-on checks pass and the privacy policy names the sites (forge-ios `docs/store/privacy-policy.md`). You put both in the first public beta on 2026-12-24; the build side is [h3ckman/forge-ios#105](https://github.com/h3ckman/forge-ios/issues/105).
