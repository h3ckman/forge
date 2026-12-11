# D-47 · The Xcode project is committed, with synchronized folders

**Status:** Decided (Alex, 2026-12-11) · **Updated:** 2026-12-11

**Why:** with XcodeGen, a fresh clone of forge-ios had nothing to open until you installed XcodeGen and ran `scripts/generate.sh`. Alex wants the app to open straight from a clone, and fewer scripts overall: a script stays only if it saves repeated multi-step work.

**Decision**
- `Forge.xcodeproj` is committed. XcodeGen, `project.yml` and `scripts/generate.sh` are gone.
- The targets use Xcode's **synchronized folders** (`PBXFileSystemSynchronizedRootGroup`): `App/Sources` belongs to `Forge`, `App/Tests` to `ForgeTests`. Adding, moving or deleting files never edits `project.pbxproj`, so parallel sessions don't collide in it. The project file changes only for targets, build settings, packages and schemes; shared settings live in `Config/Base.xcconfig`.
- Signing stays in the gitignored `Config/Signing.local.xcconfig` (copied from its `.example`); a Team ID is never committed (D-14).
- SlicerKit comes by URL at a published version (`exactVersion`, D-31), with `Package.resolved` committed, so nothing needs to sit beside the clone. CI calls `xcodebuild` directly; no wrapper scripts.
- `Forge-dev.xcworkspace` opens the app with the local `../SlicerKit` (overriding the pinned version) and `../forge`.

**Supersedes:** the XcodeGen setup from Phase 1's app shell (`plans/phase-1.md`) and the `project.local.yml` example in D-14.

**Work:** [h3ckman/forge-ios#16](https://github.com/h3ckman/forge-ios/issues/16), PR [h3ckman/forge-ios#21](https://github.com/h3ckman/forge-ios/pull/21).
