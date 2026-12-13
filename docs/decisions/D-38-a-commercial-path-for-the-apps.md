# D-38 · A possible commercial path for the apps

**Status:** **Decided** (Alex, 2026-12-10): free store build with Orca now; our own engine (AGPL-3.0 or commercial, D-32) becomes the store's engine; a paid store build then · **Updated:** 2026-12-12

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

**Update (2026-12-10, Alex: launch early on the App Store, D-43; P6 of the strategy review accepted):**
- **Revenue routes, in order:** (1) optional hosted conveniences behind seams: a relay for remote access without Tailscale, push without a hub, backup and sync of records, cloud slicing or repair for models too big for the phone, AI design credits; (2) **hardware kits:** a pre-flashed Pi image or kit, a USB or Wi-Fi bridge for Marlin printers (D-39 tiers 2–3; GPL software sold on hardware, source offered); (3) a paid or subscription **store build on the native engine** (D-32) while the open build with Orca stays free; (4) sponsorship for SlicerKit and OrcaCore.
- **Protection:** AGPL stops closed clones but not free rebuilds. The moats are the name and trademark (D-43), the services, and being what others build on (D-40, D-41).
- **The store build's engine (open, recommended):** ship the **free** store app with Orca on device, as OrcaPad and PalmSlice do. Full source, notices, licence text and a source link in the app; a written compliance note in `forge-ios`; and a fallback (slicing on the Pi/hub, or the native engine) if a complaint pulls the listing. **Why there's any risk even though we comply:** we can meet everything the AGPL asks of us. But Apple's own terms bind every App Store user (usage rules, DRM, no redistribution of the binary), and the GPL family forbids passing code on with extra restrictions. Apple's EULA now exempts open-source parts "to the extent permitted", which narrows the gap, and no court has ruled. For our own code it doesn't matter (we're the licensor), but any copyright holder in OrcaSlicer's code can ask Apple to remove the app, as happened to VLC in 2011. Removal, not a lawsuit, is the realistic worst case. The public TestFlight beta comes first either way. Alex confirms before the first store submission. Not legal advice.
- **Where exactly (Apple's current texts, read in a third-party analysis dated 2026-09-16):** the Standard EULA's "nontransferable … may not transfer, redistribute or sublicense" has no open-source carve-out; a custom EULA can't remove it (PLA Schedule 1 §3.2, Exhibit B); the Usage Rules (Media Services Terms §F) apply regardless. Against AGPL §10 (no further restrictions) and §12 (if both can't be met, don't convey). Only licensees are bound: our own code under the CLA is fine (Signal's model), libslic3r is where we're a licensee. Apple's lever is Schedule 1 §6.3 (stop distribution on an infringement claim). The Mac via Developer ID has no such conflict. Enforcement so far: GNU Go (2010) and VLC (2011), both removals after a complaint.
- **No reliance on sideloading (Alex, 2026-12-10).** So the store path has two legs: ship Orca on device now and accept the removal risk, with the fallback ready; and make the **native MPL engine (D-32) the store's on-device engine** as soon as the scoreboard (D-41) says its prints are good enough. That removes the conflict entirely and also enables a paid store build. This raises D-32's priority but doesn't put it on the critical path. Details: `forge-ios` › `docs/app-store-compliance.md`.

**Decided (Alex, 2026-12-10): the store path.**
1. **Now:** the free App Store build ships with OrcaSlicer on device, with full source, licence notices, a source link in the app, the corresponding source per release tag, and the compliance note (`forge-ios` › `docs/app-store-compliance.md`). The residual risk above is accepted. If a complaint pulls the listing, the fallback is a build that slices on the Pi/hub, or with our own engine once it's ready.
2. **Next:** our own engine, written from scratch (D-32), becomes the store build's on-device engine as soon as the scoreboard (D-41) shows its prints are good enough. Orca stays available in the open build, through the engine seam, and on the hub. With no third-party AGPL code in the store binary, the conflict is gone.
3. **Then:** a **paid or subscription store build** becomes possible, beside the free one and the hosted services (route 2). Alex sees this as the business path: free with Orca to win users now, our own engine to own the store build later.

**Option kept open (Alex, 2026-12-10): a fully paid store app.** A maybe, not a plan. Once the store build slices only with our own engine, it may be sold outright (a price, a subscription, or in-app purchases), with no free store tier. How: the public repo stays AGPL-3.0, and the store build is distributed under our own terms (dual licensing, Signal's model), which only the copyright holder can do. Conditions that keep the option alive:
- every outside contribution to the apps comes in under the CLA (D-23), from the first merged PR;
- no third-party copyleft code (GPL/AGPL) in the store build; MPL and permissive dependencies only, with their notices (checked against D-23);
- our engine shipped under the project's own rights (it's AGPL-3.0 or commercial, D-32, and its contributions take the CLA), with its source public; Orca stays in the open build only.
Trade-offs: anyone can still build the AGPL app themselves, and moving from free to paid can upset early users, so say "free with Orca now, our own engine later" publicly from the start.

**The owner's side of the paid door (2026-12-10, h3ckman/forge#22).** The CLA covers outside contributors. These are the owner's own items, checked before any paid build, with a lawyer:
- **Employment terms:** if the owner has an employer, confirm that its IP or invention-assignment and side-project clauses don't reach this work (done on personal time and equipment, outside the employer's business). Get a written release if there's doubt.
- **AI-assisted code:** much of the code is written with Claude Code under Alex's direction. Copyright protects the human contribution (direction, selection, review, edits), and git records Alex as the author. The open question is how far that reaches; it matters for enforcing the licences, not for dual licensing (nobody else holds rights in it).
- **Who sells it:** an individual Apple developer account shows the owner's legal name as the seller; an organization account needs a legal entity (and a D-U-N-S number). An LLC also holds the IP, the trademark and the store account, and limits liability. The CLA already lets the project move to such an entity ("any person or entity to which he transfers the project").
- **The brand:** after the rename (D-43), register the domain and file the trademark; the brand isn't licensed (D-23).
- **The store build's ingredients:** before a paid build, list every dependency and asset in it with its licence. No third-party GPL or AGPL code; MPL and permissive code with their notices. As of 2026-12-10 the app's own sources are all ours (SPDX on every file; only local packages), plus SlicerKit (MPL core, AGPL Orca engine).

**Update (2026-12-10): sooner.** Step 2 no longer waits for full parity: as soon as our engine is the default for everyday plates (N1, with the G-code guard and Orca as fallback), the store build can move to it, keeping Orca only where needed off the device or in the open build.

**Update (2026-12-10):** cloud AI features (generation, gap-filling, larger models; D-45) are the most natural subscription: they cost per use and their value is obvious. On-device AI stays free.

**Update (2026-12-11, Alex leaning, not decided):** free app with features gated in-app, rather than a one-time price for the app. A subscription covers what costs us money to run (cloud AI, hosted services); on-device features (slicing, scanning, on-device AI, the printer doctor's checks) stay free or, if ever gated, sit behind a one-time unlock, since makers resent subscriptions for offline tools. StoreKit and the feature seams above are how; nothing built until a paid build is due.
