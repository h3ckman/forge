# D-26 · Device floor

**Status:** Proposed (2026-12-09) · **Updated:** 2026-12-10

Full features on **A17 Pro / M1 and later (8 GB RAM)**: iPhone 15 Pro and later, iPads with M1 or later, iPad mini with A17 Pro. It's the same floor as Apple Intelligence, which on-device design help needs (D-09), and it leaves memory headroom for slicing big plates (SlicerKit `docs/on-device.md`). Older devices still control the printer and slice what fits; SlicerKit warns before a plate is too big.

**Update (2026-12-10): the OS minimum isn't the device filter.** iOS 27 runs on the same iPhones as iOS 26, from the iPhone 11 and the 2nd-generation SE (A13, 3–4 GB) up ([AppleInsider](https://appleinsider.com/articles/26/06/08/ios-27-keeps-iphone-11-and-newer-compatibility)). So targeting iOS 27 doesn't exclude the memory-constrained phones, and moving the minimum back to iOS 26 wouldn't add any; that choice is about APIs, not reach. Devices between iPhone 11 and the A17 Pro floor get the graceful path: printer control, projects, Discover, and slicing within a memory budget with clear advice when a plate is too big (SlicerKit `docs/native-engine.md` › *Old and low-end hardware*, `docs/on-device.md`). Measured with SlicerKit's per-class fixtures before the beta.

