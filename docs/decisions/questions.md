# Questions for Alex

Answered ones stay, marked with the date; the decision they settle is updated too.
1. **Pi:** _answered 2026-12-09: Pi 5, 8 GB, 128 GB microSD._ Camera?
2. **Apple Developer Program:** _needed now for the public TestFlight beta and the store (D-43)._ Paid membership active? Needed for push/Live Activity updates and TestFlight. (Not needed for storage now that Forge uses your own folder.)
3. **LLM billing (D-10):** Anthropic directly, or Claude through a personal Azure subscription (Foundry)?
4. **Mac:** which one (Apple silicon? RAM?), and is it usually awake for `.raw` reconstructions?
5. **Existing projects folder (D-12):** _answered 2026-12-09: it's in iCloud Drive; Forge adopts it in place._ OK for Forge to add a `forge.json` (and its own subfolders) to projects it saves into? A listing of the folder (`find . -maxdepth 3` from inside it) would let us tune the inference rules to your naming.
6. **Public repos (D-14, D-28):** _answered 2026-12-09: Alex's account, `h3ckman`; `SlicerKit` exists._ Still open: keep the personal details in docs (name, "Heck" sign, home network gear) or generalize them before the first push?
7. **Name:** _answered 2026-12-10: rename before the first public post (D-43); the shortlist and checks come first._ Keep "Forge"? (The repo path assumes `~/Development/forge`. "SlicerKit" is settled; no public GitHub repo uses that name as of 2026-12-08.)
8. **Remote access:** Tailscale now, or wait for the ER7206 VPN?
9. **Minis:** structured-light scanner ever on the table, or push photogrammetry as far as it goes?
10. **Licenses (D-23):** _answered 2026-12-09: MPL-2.0 for the libraries (it includes a patent grant), AGPL-3.0 for the apps and engines, CC BY 4.0 for docs._
11. **Outreach (D-22):** _partly answered 2026-12-09: Alex wants to offer the iOS build support to OrcaSlicer (Discussion first, then a PR) once the fork builds cleanly (SlicerKit SK-21)._ Still to confirm at that point: the go-ahead to post, and PrusaSlicer after SlicerKit 0.2.0.
12. **iPad (D-25):** which iPad(s) will you develop and test on? (Checks the layout classes and sets the iPad performance budget.)
13. **SlicerKit core license (D-23, SK-20):** _answered 2026-12-09: MPL-2.0._
14. **PrusaSlicer timing (D-27):** start the second engine right after G1 (proposed), or after Forge 1.0?
15. **Native engine (D-32):** _timing answered 2026-12-09: right after the end-to-end MVP on Orca; licence answered 2026-12-10: MPL-2.0, clean-room._ Was: permissive and clean-room (recommended; needed for D-38's cleanest route) or AGPL with ported code? Name: "Native (Beta)"?
16. **Discover (D-33):** _answered 2026-12-09: official APIs only; MyMiniFactory first, then Thingiverse after a hands-on test._
17. **Repos (D-35):** _answered 2026-12-09: no. Every package starts in `forge-ios`; SlicerKit (with GCodeKit) is the public library now, PrinterKit later._
18. **Commercial path (D-38):** _partly answered 2026-12-10: launch early on the App Store (D-43); revenue from hosted services, hardware kits, a native-engine store build, sponsorship. Store build answered 2026-12-10: Orca on device now, our own MPL engine next, then a paid build (D-38)._ Was: which route to keep in mind first: a permissive on-device engine (D-32), off-device slicing, paid services, or staying free? (No need to decide before there's an app worth showing; it shapes D-32's priority.)
19. **CLA for our own engine (D-32, D-23):** _answered 2026-12-10: yes, the Forge CLA (shared with the apps; a licence grant, no assignment). Location answered 2026-12-10: `SlicerKit/engines/native/`, with its own LICENSE and README calling out the CLA._ Was: SlicerKit takes contributions under the DCO, so outside authors keep their copyright under MPL-2.0. That's enough for our own free, paid and store builds. A CLA for the engine (as the apps have) would only matter to relicense it under other terms later, for example to a printer company. Keep the DCO (simpler, friendlier to contributors) or add a CLA for `SlicerKitNative`?
