# Questions for Alex

Answered ones stay, marked with the date; the decision they settle is updated too.
1. **Pi:** _answered 2026-12-09: Pi 5, 8 GB, 128 GB microSD._ Camera?
2. **Apple Developer Program:** paid membership active? Needed for push/Live Activity updates and TestFlight. (Not needed for storage now that Forge uses your own folder.)
3. **LLM billing (D-10):** Anthropic directly, or Claude through a personal Azure subscription (Foundry)?
4. **Mac:** which one (Apple silicon? RAM?), and is it usually awake for `.raw` reconstructions?
5. **Existing projects folder (D-12):** _answered 2026-12-09: it's in iCloud Drive; Forge adopts it in place._ OK for Forge to add a `forge.json` (and its own subfolders) to projects it saves into? A listing of the folder (`find . -maxdepth 3` from inside it) would let us tune the inference rules to your naming.
6. **Public repos (D-14, D-28):** _answered 2026-12-09: Alex's account, `h3ckman`; `SlicerKit` exists._ Still open: keep the personal details in docs (name, "Heck" sign, home network gear) or generalize them before the first push?
7. **Name:** keep "Forge"? (The repo path assumes `~/Development/forge`. "SlicerKit" is settled; no public GitHub repo uses that name as of 2026-12-08.)
8. **Remote access:** Tailscale now, or wait for the ER7206 VPN?
9. **Minis:** structured-light scanner ever on the table, or push photogrammetry as far as it goes?
10. **Licenses (D-23):** MIT for the standalone packages, or Apache-2.0 (adds an explicit patent grant)?
11. **Outreach (D-22):** OK to contact the OrcaSlicer maintainers once SlicerKit 0.1.0 works with golden parity (and the PrusaSlicer maintainers after SlicerKit 0.2.0 with SlicerKitPrusa)?
12. **iPad (D-25):** which iPad(s) will you develop and test on? (Checks the layout classes and sets the iPad performance budget.)
13. **SlicerKit core license (D-23, SK-20):** OK to make the engine-neutral core MIT? Engine packages and Forge stay AGPL-3.0 either way.
14. **PrusaSlicer timing (D-27):** start the second engine right after G1 (proposed), or after Forge 1.0?
15. **Native engine (D-32):** permissive and clean-room (recommended) or AGPL with ported code? Spike right after G1, or after Forge 1.0? Name: "Native (Beta)"?
16. **Discover (D-33):** _partly answered 2026-12-09: official APIs only, Alex is OK with that._ Proposed first sources (`research/catalogue-apis.md`): MyMiniFactory, then Thingiverse after a hands-on test. OK?
17. **Repos (D-35):** OK to move the portable packages into `forge`'s root package (shared with Android later), with everything Apple-only in `forge-ios`?
