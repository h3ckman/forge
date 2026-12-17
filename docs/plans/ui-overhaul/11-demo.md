# 11 · Demo mode

**Status:** Planned; rewritten on the Phase 0 baseline, with what Phase 1 taught, before its wave in Phase 2 · **Part of:** [the UI overhaul](README.md) · **Session:** S6 Finish (Wave 3) · **Size:** S–M

**Goal:** Anyone can try all of Thingforge in a minute without a printer or an account. It's what you show friends, what the screenshots are made from, and a gentle first step for new people.

## Today
- **What it has:**
  - three generated sample projects (Twisted Vase with its G-code, Desk Gear, Calibration Cube);
  - a simulated Klipper printer, "Workshop", part way through a print that follows the clock, with files, macros, pause, resume, cancel, an emergency stop and temperatures.
- **Where it's used:** turned on in Settings or by a launch argument. The store-screenshot UI test and the App Review notes use it.
- **What it doesn't have:** a webcam, job history, logs (so Printer health has nothing to show), captures, Discover content.
- **The trap:** while it's on, the samples replace every Library folder **and become where new projects save**. Anything saved during demo mode vanishes when it's turned off. Demo projects also get indexed in Spotlight.

## The plan
- **Easy to find:**
  - **Try the demo** on the welcome;
  - **Try with a demo printer** in the Printer tab when empty;
  - the Settings switch.
  - A small "Demo" label in the tab bar's accessory area while it's on, with Exit.
- **Its own library.** Demo content lives apart and never mixes with yours. Saving during demo mode asks where, or goes to your real Library. It's never indexed.
- **A complete tour:**
  - **Printer:**
    - a looping webcam clip, bundled;
    - history with good and failed prints, plus logs, so Printer health shows a real finding;
    - notifications and the Live Activity.
  - **Create:** a sample draft with measurements and photos, and a sample scan to walk through review and Make printable.
  - **Library:** a project with two versions and three prints with photos. This shows the iteration record.
  - **Discover:** an offline sample feed, so screenshots never depend on the network.
- **Uses:**
  - the screens kit ([15](15-screens-kit.md));
  - App Store screenshots;
  - UI tests;
  - "Showroom" later (after the pass), which loops the tour on an iPad at a maker faire.

## Done when
- [ ] Demo mode can be turned on from the welcome, Printer and Settings, is labelled, and exits cleanly.
- [ ] Your data is never touched.
- [ ] Every tab has meaningful demo content, including the webcam, history, health, a draft, a scan and a project with versions and photos.
- [ ] The screens kit and the store screenshots run entirely in demo mode.
