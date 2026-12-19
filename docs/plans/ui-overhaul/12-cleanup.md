# 12 · Clean-up

**Status:** Planned; rewritten on the Phase 0 baseline before Phase 3; its app-side part runs in [Phase 2](phase-2.md)'s P2.4 · **Part of:** [the UI overhaul](README.md) · **Session:** S1 (UI duplicates), S3 (RealityKit and plumbing), S7 (docs) · **Size:** M · **Updated:** 2026-12-18

**Goal:** Remove the code that no longer earns its place, merge the duplicates into ForgeUI and shared packages, and bring the docs back in line with the code.

## 1. RealityKit out of the plate and Quick Look (#219, #220)
wgpu has drawn the plate by default since #222 (D-56).
- **#219, the plate fallback.** Remove:
  - `CanvasScene.swift`;
  - the `RealityView` branch in `PlateCanvas.swift:56-76`;
  - `PlateRenderer.swift`;
  - the Developer switch (`DeveloperSettings.swift:9-18`);
  - the no-GPU message pointing at it (`WGPUPlateView.swift:44-46`);
  - `removeOldChoice` (`ForgeApp.swift:35`);
  - the problem-report tag (`RootView.swift:207, 232`);
  - `PlateRendererTests`.
- **#220, Quick Look.** Draw `ModelPreviewView` with ViewportKit's wgpu renderer instead of `RealityView`. The app's new model page ([06](06-library.md)) uses the same view. Then remove `MeshBuilding.swift`.
- **RealityKit that stays:** AR Quick Look and its USDZ writer, Object Capture, CaptureKit's ARKit camera and `PhotogrammetrySession`, and MeshKit's conversion.
- **In the other repos:**
  - SlicerKit's G-code preview keeps a Metal fallback (`GCodeKitUI/PreviewBackend.swift`). Retire it once the app uses ViewportKit's G-code layer.
  - ViewportKit's `ViewportKitWGPU` depends on RealityKit only because `ModelScene` lives in the RealityKit product. Move `ModelScene`.

## 2. Dead code
- **`ForgeCore`:** done, retired 2026-12-19 (Alex): a LICENSE file that nothing imported, deleted in forge-ios; D-35 says so.
- **`Packages/README.md`:** lists `DesignKit`, `HubClient`, `AssistantSheet` and the guide content, none of which exist any more.
- **`PrinterStateBadge`:** used only in tests. Use it ([01](01-design-system.md)) or delete it.
- **Settings:** `showsCancel` is never false. Old welcome-flow comments sit in `PrinterSettings` and `BonjourPrinterDiscovery`.
- **Migrations from pre-beta builds:** `PrinterLibrary.swift:73-93`, `PrinterConnectors.swift:101-107`, `LibraryFolders.swift:49`, `PlateRenderer.swift:16-32`. Remove them once Alex's devices have run them.
- **`SettingsView`** lives in `Placeholders.swift`. Give it its own folder, with one file per section.
- **ViewportKit:** the app links 1 of its 5 products. Fixed by [13](13-viewport.md) (camera and input adopted).

## 3. Duplicates to merge
UI duplicates move into ForgeUI ([01](01-design-system.md)):
- the number fields (6);
- the rows (5 kinds);
- the cards (about 15);
- the empty and loading states;
- the sheet sizes;
- the camera pieces.

Plumbing:
| Duplicate | Into |
|---|---|
| 3 Keychain wrappers (printers, site sign-ins, AI keys) | one `Keychain` in a small shared package |
| 4 `JSONValue` types (PrinterKit, ForgeAI, Diagnostics, ForgeTokens) | one, in the same shared package |
| 3 orbit cameras (ModelViewer, SlicerKit's `GCodeKitUI`, ViewportKit's unused `ViewportCamera`) | ViewportKit's ([13](13-viewport.md)) |
| 2 STL readers (ModelViewer, MeshKit) | ViewportKitFormats (Rust), or MeshKit's |
| 2 `MachineDefinition` types (`PrinterRecord`, ModelViewer `Plate`) | one |
| 2 rows for past jobs (Search, Printer health) | one `PrintRow` |
| Sidebar and Search symbols for the same kinds | the symbol table ([03](03-type-icons-motion.md)) |

## 4. Docs that have drifted
- **forge `docs/roadmap.md`:** still ticks Create's five modes as done.
- **`architecture.md` and forge-ios `CLAUDE.md`:** say SwiftData ([10](10-data.md)).
- **`design/brand/color-roles.md`:** stale values; a token that doesn't exist.
- **`design/tokens/README.md`:** "no modes".
- **`docs/scanning.md`:** check it against [05](05-create.md).
- **`data-layout.md`:** promises tags and iterations.
- **forge-ios `docs/app/overview.md`:** promises `project/<slug>` and `slice/<path>` links ([08](08-sharing.md)).
- **Old wording:** Info.plist:118, `getting-started.md`, the store listing, and the "Forge" message ([04](04-words.md)).
- **Decisions to update when the pass lands:**
  - D-29: tokens, themes and icons.
  - D-33: Discover and categories.
  - D-45: the Create home.
  - D-59: MyMiniFactory without an account.
  - D-61: decided (Alex, 2026-12-18), option A: Generators, on the geometry core in ViewportKit.
  - D-08 and D-19: the Mac's role.
  - D-11: away from home.

## Done when
- [ ] #219 and #220 are closed, and RealityKit remains only where listed.
- [ ] The dead code is gone, and each duplicate row in the table is merged.
- [ ] The docs and decisions above match the code. The docs check passes.
