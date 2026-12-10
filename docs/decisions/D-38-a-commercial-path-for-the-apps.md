# D-38 · A possible commercial path for the apps

**Status:** Proposed (Alex's direction, 2026-12-09); the route is **Open** · **Updated:** 2026-12-09

Forge and SlicerKit are personal, unpaid work, done so they're genuinely useful. If enough people adopt it, the Forge apps (never SlicerKit) might earn money later, for example the iOS app in the App Store. Nothing changes today, but choices from now on keep that door open.

**The catch:** the apps are AGPL-3.0 because they link OrcaSlicer's engine (libslic3r). Selling AGPL software is allowed, but:
- Anyone may rebuild and give away the same app from its source.
- Apple's App Store terms add restrictions that the GPL family forbids, so any copyright holder in the shipped code can object (VLC was pulled in 2011 for this). libslic3r has hundreds of copyright holders (Slic3r, Prusa Research, Bambu Lab, Orca contributors), so their permission can't be collected. Other AGPL and GPL apps are in the store, but the risk is real.

**Routes that keep the option open** (to decide before any store release):
1. **No AGPL code in the shipped app:** on-device slicing through SlicerKit's own permissive engine (D-32, clean-room), with Orca and Prusa slicing kept for builds outside the store, or done off the device (on the user's Pi through forge-hub, D-05). This is the strongest reason to pursue D-32.
2. **Sell what isn't the AGPL code:** optional hosted services (remote access, notifications, cloud slicing, the catalogue's extras), support, or a paid build under our own brand, with the AGPL source public.
3. **Stay free and AGPL;** earn through sponsorship. The fallback if neither of the above works.

**What this means now:**
- **Own the app's code.** For outside contributions to `forge-ios` and `forge-android`, use a contributor license agreement (CLA) so the app's own code can be offered under other terms later; SlicerKit keeps DCO only (D-23).
- **Keep the brand:** pick a distinctive name before 1.0, then the domain and trademark (D-23 already leaves the name and logo unlicensed).
- **Keep the engine seam clean** (D-27, SlicerKit's engine ABI), so the app can ship with any engine, including a permissive one.
- **Nothing proprietary goes into SlicerKit;** it stays MPL-2.0 for everyone.
- Marketing (the name, a landing page, the store listing, a launch story) waits until there's an app worth showing; it gets its own plan then.

Not legal advice: talk to a lawyer before charging for anything or submitting to the App Store.
