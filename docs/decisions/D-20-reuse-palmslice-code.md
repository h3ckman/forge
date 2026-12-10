# D-20 · Reuse PalmSlice code

**Status:** Superseded (rev 6, Alex, 2026-12-09) · **Updated:** 2026-12-09

Alex doesn't want to depend on PalmSlice going forward. It's archived as prior art (full-history git bundle, kept outside the repos), its build scripts and 2.4.2 iOS patch are adapted into SlicerKitOrca with AGPL notices (moved there from SlicerKit in rev 7), and what we learned lives in SlicerKit's `docs/orca-build-notes.md`. SlicerKit writes its own engine ABI and Swift layer and doesn't track PalmSlice. AGPL-derived code may only enter AGPL targets, never the MPL-2.0 packages (D-23). See SlicerKit SK-03.
