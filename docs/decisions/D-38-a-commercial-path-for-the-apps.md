# D-38 · A possible commercial path for the apps

**Status:** Proposed (Alex's direction, 2026-12-09); the route is **Open** · **Updated:** 2026-12-09

Forge and SlicerKit are personal, unpaid work, done so they're genuinely useful. **Free for a while, or forever, is fine** (Alex, 2026-12-09). But if a user base makes it an option, a paid app or a **subscription** for the Forge apps (never SlicerKit) should be possible without rework. So nothing changes today, and choices from now on keep that door open: plan for it, don't build for it.

**The catch:** the apps are AGPL-3.0 because they link OrcaSlicer's engine (libslic3r). Selling AGPL software is allowed, but:
- Anyone may rebuild and give away the same app from its source.
- Apple's App Store terms add restrictions that the GPL family forbids, so any copyright holder in the shipped code can object (VLC was pulled in 2011 for this). libslic3r has hundreds of copyright holders (Slic3r, Prusa Research, Bambu Lab, Orca contributors), so their permission can't be collected. Other AGPL and GPL apps are in the store, but the risk is real.

**Routes that keep the option open** (to decide before any store release):
1. **No AGPL code in the shipped app:** on-device slicing through SlicerKit's own permissive engine (D-32, clean-room), with Orca and Prusa slicing kept for builds outside the store, or done off the device (on the user's Pi through forge-hub, D-05). This is the strongest reason to pursue D-32.
2. **Sell what isn't the AGPL code:** a subscription for optional hosted services (remote access without Tailscale, push notifications through our server, cloud slicing, catalogue extras, sync), support, or a paid build under our own brand, with the AGPL source public. A subscription fits this best: it pays for running servers, which the free app doesn't need.
3. **Stay free and AGPL;** earn through sponsorship. The fallback if neither of the above works.

**Planned for, not built (so a paid tier needs no rework):**
- **Features stay separable:** anything that could be paid later (hosted services, cloud features) is optional and behind a clear seam: the app works fully without it (D-36), so it can be added or switched on later.
- **Account-free by default:** the app never requires an account; a paid tier would add one only for the services that need it.
- **Store-ready basics when the time comes:** privacy policy, App Store privacy labels, StoreKit for purchases or subscriptions; none of it now.

**What this means now:**
- **Own the app's code.** For outside contributions to `forge-ios` and `forge-android`, use a contributor license agreement (CLA) so the app's own code can be offered under other terms later; SlicerKit keeps DCO only (D-23).
- **Keep the brand:** pick a distinctive name before 1.0, then the domain and trademark (D-23 already leaves the name and logo unlicensed).
- **Keep the engine seam clean** (D-27, SlicerKit's engine ABI), so the app can ship with any engine, including a permissive one.
- **Nothing proprietary goes into SlicerKit;** it stays MPL-2.0 for everyone.
- Marketing (the name, a landing page, the store listing, a launch story) waits until there's an app worth showing; it gets its own plan then.

Not legal advice: talk to a lawyer before charging for anything or submitting to the App Store.
