# D-38 · A possible commercial path for the apps

**Status:** **Decided** (Alex, 2026-12-10): free store build with Orca now; our own engine (AGPL-3.0 or commercial, D-32) becomes the store's engine; a paid store build then · **Updated:** 2026-12-15 (the business detail moved to the private forge-business repo)

Thingforge and SlicerKit are personal, unpaid work, done so they're genuinely useful. **Free for a while, or forever, is fine** (Alex, 2026-12-09). But if a user base makes it an option, a paid version of the Thingforge apps (never SlicerKit) should be possible without rework. So choices from now on keep that door open: plan for it, don't build for it.

**The catch:** the apps are AGPL-3.0 because they link OrcaSlicer's engine (libslic3r). Selling AGPL software is allowed, but:
- Anyone may rebuild and give away the same app from its source.
- Apple's App Store terms add restrictions that the GPL family forbids, so any copyright holder in the shipped code can object (VLC was pulled in 2011 for this). libslic3r has hundreds of copyright holders, so their permission can't be collected. Other AGPL and GPL apps are in the store, but the risk is real. The analysis and what we do about it: `forge-ios` › `docs/app-store-compliance.md`.

**Decided (Alex, 2026-12-10): the store path.**
1. **Now:** the free App Store build ships with OrcaSlicer on device, with full source, license notices, a source link in the app, the corresponding source per release tag, and the compliance note. The residual risk is accepted. If a complaint pulls the listing, the fallback is a build that slices on the Pi/hub, or with our own engine once it's ready. No reliance on sideloading.
2. **Next:** our own engine, written from scratch (D-32), becomes the store build's on-device engine as soon as it's the default for everyday plates (N1, with the G-code guard and Orca as fallback) and the scoreboard (D-41) says its prints are good enough. Orca stays available in the open build, through the engine seam, and on the hub. With no third-party AGPL code in the store binary, the conflict is gone.
3. **Then:** a paid store build becomes possible. Free with Orca now, our own engine later: said publicly from the start, so nobody is surprised.

**What keeps the door open (rules for every change):**
- **Features stay separable:** anything that could cost money to run (hosted services, cloud AI) is optional and behind a clear seam; the app works fully without it (D-36).
- **Account-free by default:** the app never requires an account.
- **Own the app's code:** outside contributions to `forge-ios`, `forge-android` and our own engine come in under the CLA (D-23), from the first merged PR; SlicerKit's core keeps the DCO.
- **No third-party copyleft code in a store build on our own engine:** MPL and permissive dependencies only, with their notices (checked against D-23).
- **Keep the engine seam clean** (D-27, SlicerKit's engine ABI), so the app can ship with any engine.
- **Nothing proprietary goes into SlicerKit;** its core stays MPL-2.0 for everyone.
- **Keep the brand:** the name and logo aren't licensed (D-23, D-58).
- **Store-ready basics only when they're due:** privacy policy, privacy labels and, if a paid build comes, StoreKit; none of it built early.

Revenue ideas, pricing, the owner's legal checklist and the business reasoning live in the private **forge-business** repo (docs rule 11). Not legal advice.
