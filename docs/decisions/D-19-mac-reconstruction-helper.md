# D-19 · Mac reconstruction helper

**Status:** Proposed (rev 4, updated 2026-12-09) · **Updated:** 2026-12-09

Swift CLI/menu-bar app in `apps/mac-helper`, from Apple's photogrammetry command-line sample. It watches the projects folder on the Mac (Alex's `~/Documents/Interests/3d Printing`) for captures whose `request.json` asks for detail. It downloads any files iCloud evicted, runs `PhotogrammetrySession` at `.raw`/`.full` (with the capture's checkpoint when present), and writes `model_raw.usdz` plus `status.json` next to the capture. The phone sees the model arrive and continues; the helper can also ask the hub to push "scan ready" (`/v1/notify`).
- macOS asks once to let the helper read the Documents folder.
- Set Finder's **Keep Downloaded** on the 3d Printing folder so captures arrive without a manual download.
- If the app's own iCloud folder is used instead (D-12 option 2), the helper shares that iCloud container (same Team ID) and finds captures with `NSMetadataQuery`.
- Fallback if iCloud turns out too slow for big captures: upload them to the hub and let the Mac pull from there (rev 3's broker design).
