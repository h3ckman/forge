# D-43 · Launch early, on every front

**Status:** Decided (Alex, 2026-12-10): ship as soon as possible, publish to the App Store, announce on Reddit and wherever developers and makers are; rename before the first public post. The store build's engine is D-38's open point · **Updated:** 2026-12-10

**Why now:** software is moving fast, and three hobby iOS Orca ports appeared in 2026 (`research/market-gaps.md`). The first usable, well-presented, open project gets the users, the contributors and the upstream conversation. Ship small and often rather than waiting for the 1.0 bar (`roadmap.md`).

**Four fronts, each with its own launch**
| Front | What ships | When | Where it's announced |
|---|---|---|---|
| **Developers** | SlicerKit 0.1 + OrcaCore's first release (G1), with docs, the sample app, the scoreboard (D-41) | G1: the earliest launch | Swift Forums (Related Projects), r/swift, r/iOSProgramming, Swift Package Index, Hacker News (Show HN), iOS Dev Weekly |
| **Makers, beta** | Forge public beta on **TestFlight** | G1 + the beta bar below | r/klippers, r/ender3, r/OrcaSlicer, r/3Dprinting (read each subreddit's self-promotion rules first), Klipper's Discourse, Printables (an article) |
| **Makers, store** | Free App Store release | After the beta settles and D-38's store route is confirmed | The same, plus r/ipad, r/iosapps, Product Hunt, YouTube makers who review apps |
| **Upstream** | The core-only build offered to OrcaSlicer (D-40) | With G1 | A GitHub Discussion, then small PRs (Alex approves contacting maintainers) |
Android developers (an AAR on Maven Central) and web developers (npm) get the same treatment when those packages ship (D-40): r/androiddev, r/KotlinAndroid, r/webdev.

**The public beta bar** (much smaller than 1.0): import STL/3MF/OBJ → place, orient and scale → slice on the device with Orca → layer preview → send through Moonraker or OctoPrint, or export (tiers 0–1, D-39) → the Printer tab → projects with slice records. Discover beyond links, scanning, model creation, the hub and PrusaSlicer come in later betas.

**Before the first public post**
1. **The name** (D-23): a shortlist checked against the App Store, domains, GitHub, and a basic trademark search in the US and EU. Alex picks. The repos may keep their names.
2. **The Apple Developer Program** (paid) for TestFlight and the store (question 2).
3. **A launch kit:** a landing page (GitHub Pages), a 60–90 s demo video (phone slices a model, the printer starts), iPhone and iPad screenshots, a privacy policy ("collects nothing"), App Store privacy labels, an honest limits page, the licences and a source link in the app (D-38).
4. **Contributor entry points (P7):** `CONTRIBUTING.md` in each repo (DCO for libraries, CLA for apps, D-23), `good first issue` labels, printer connectors and profiles as first contributions (D-39), translations.

**How we post**
- **Alex posts;** Claude drafts posts, replies and changelogs for him to edit. Nothing goes out on Alex's behalf without him.
- **One post per community,** written for it, with the demo, plainly free and open source, with claims backed by the scoreboard. Stay to answer comments, and don't cross-post or repost the same thing.
- **Ship often after launch:** a TestFlight build every week or two, each with a short changelog post in one place (GitHub Releases, plus the landing page).

**Measures:** TestFlight testers, GitHub stars and issues from outside, outside PRs, SlicerKit dependants on the Swift Package Index, store ratings. Reviewed in the log monthly.
