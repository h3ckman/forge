# D-43 · Launch early, on every front

**Status:** Decided (Alex, 2026-12-10), including the store build's engine (D-38): Orca now, our own engine next · **Updated:** 2026-12-24 (what the first beta carries beyond the bar)

**Why now:** software is moving fast, and three hobby iOS Orca ports appeared in 2026 (`research/market-gaps.md`). The first usable, well-presented, open project gets the users, the contributors and the upstream conversation. Ship small and often rather than waiting for the 1.0 bar (`roadmap.md`).

**Four fronts, each with its own launch**
| Front | What ships | When |
|---|---|---|
| **Developers** | SlicerKit 0.1 + OrcaCore's first release (G1), with docs, the sample app, the scoreboard (D-41) | G1: the earliest launch |
| **Makers, beta** | Thingforge public beta on **TestFlight** | G1 + the beta bar below |
| **Makers, store** | Free App Store release with Orca on device (D-38); later the same app on our own engine | After the beta settles |
| **Upstream** | The core-only build offered to OrcaSlicer (D-40) | With G1 (Alex approves contacting maintainers) |

Android and web developers get the same treatment when their packages ship (D-40).

**The public beta bar** (much smaller than 1.0): import STL/3MF/OBJ → place, orient and scale → slice on the device with Orca → layer preview → send through Moonraker or OctoPrint, or export (tiers 0–1, D-39) → the Printer tab → projects with slice records. This path has to work, and testers are told it's the tested one.

**Also in the first beta** (Alex, 2026-12-24): Discover, Create (scanning included) and AI as they are, since the app already has them; MyMiniFactory and Thingiverse too, each once its site agrees ([h3ckman/forge#417](https://github.com/h3ckman/forge/issues/417)). The hub and PrusaSlicer come in later betas.

**Before the first public post**
1. **The name:** done, Thingforge (D-58).
2. **The Apple Developer Program** for TestFlight and the store.
3. **A launch kit:** a landing page, a short demo video, iPhone and iPad screenshots, a privacy policy, App Store privacy labels, an honest limits page, the licenses and a source link in the app (D-38).
4. **Contributor entry points:** `CONTRIBUTING.md` in each repo (DCO for libraries, CLA for apps, D-23), `good first issue` labels, printer connectors and profiles as first contributions (D-39), translations.

**How we post**
- **Alex posts;** Claude drafts posts, replies and changelogs for him to edit. Nothing goes out on Alex's behalf without him.
- **One post per community,** written for it, plainly free and open source, with claims backed by the scoreboard. Stay to answer comments; don't cross-post.
- **Ship often after launch:** a TestFlight build every week or two, each with a short changelog (GitHub Releases and the landing page).

Where each launch is announced, the timing and the measures live in the private **forge-business** repo (DOC-11).
