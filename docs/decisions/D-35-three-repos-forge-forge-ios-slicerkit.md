# D-35 · Three repos: `forge`, `forge-ios`, `SlicerKit`

**Status:** forge-ios created (Alex, 2026-12-09); layout Proposed · **Updated:** 2026-12-09

Alex created `h3ckman/forge-ios` for the iOS-specific app, with `forge` staying the parent that Android and desktop apps will share.
- **`forge`** holds what every app shares: the plan (`docs/`), contracts (`spec/`, `api/`), design tokens and domain icons, profiles, the catalogue's Featured list, the hub, the Pi setup, the Mac helper, and one Swift package (root `Package.swift`) with the portable packages: `ForgeCore`, `PrinterKit`, `ProjectFormat`, and `ForgeTokens` (token values generated from `design/tokens/`, no SwiftUI).
- **`forge-ios`** holds the iPhone and iPad app: the Xcode project, extensions (widgets, Live Activity, share extension), the Apple-only packages (`ForgeUI`, `ProjectStore`, `CaptureKit`, `ModelViewer`, `DesignKit`, `HubClient`, `LiveActivityShared`), and the String Catalog (moved to `forge` when a second app needs the strings).
- **How they connect:** `forge-ios` depends on tagged releases of `forge` and SlicerKit through Swift Package Manager (`upToNextMinor`, pinned in `Package.resolved`), the same way any app would. Local work across repos uses `Forge-dev.xcworkspace` in `forge-ios` with `../forge` and `../SlicerKit` as local packages. `forge-android` (repo created by Alex 2026-12-09; plan docs only until after 1.0, D-29: `README.md`, `docs/app-structure.md`, `docs/architecture.md`) consumes the same tags (tokens and schemas generated into Kotlin; portable Swift through the Swift SDK for Android if spike S13 holds up).
- **Versions:** `forge` is tagged SemVer (0.x until the contracts settle); an app release lists the `forge`, SlicerKit, and engine versions it was built with (release notes and the About screen). "Coordinated release" means bumping those pins together, not one repo.
- **Why not submodules:** same as D-21: a submodule pins a commit just like `Package.resolved`, with extra Git friction.
- **Why not a monorepo now:** separate CI per platform, a small app repo, and Android free to live on its own tools later. Reversible: if most changes start spanning `forge` and `forge-ios`, `git subtree add` folds the app into `forge/apps/ios` with its history.
- Licenses are unchanged (D-14, D-23): the app is AGPL-3.0 because it links the engine packages; the portable packages are MIT.
