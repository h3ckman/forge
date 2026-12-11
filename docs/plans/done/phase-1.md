# Plan: Phase 1, the control app ([h3ckman/forge-ios#2](https://github.com/h3ckman/forge-ios/issues/2))

_Started 2026-12-09. Delete when Phase 1 lands (rule 4 in `docs/README.md`); the lasting parts go into decisions and the app's docs._

**Goal (roadmap Phase 1):** an app used daily for printer control on iPhone and iPad, with projects in iCloud Drive; every tab useful on its own (D-36).

## Slices, in order
| # | Slice | Issue | State |
|---|---|---|---|
| 1 | UX review of printer-control apps | [forge-ios#1](https://github.com/h3ckman/forge-ios/issues/1) | in progress |
| 2 | App shell: XcodeGen `project.yml`, tabs (Discover · Create · Projects · Printer + Search), Settings, `ForgeUI.WorkspaceLayout`, placeholders that say what each tab does | forge-ios#2 | written; type-checks for iOS 27; builds once XcodeGen is installed |
| 3 | PrinterKit: Moonraker client, `pk-probe` | [forge-ios#3](https://github.com/h3ckman/forge-ios/issues/3) | in progress |
| 4 | Printer tab v1: connect, live status (temps, progress, ETA), pause/resume/cancel with confirmations, emergency stop (guarded), presets; compact and expanded layouts from the UX review | [forge-ios#4](https://github.com/h3ckman/forge-ios/issues/4) | in progress: live status and set temperature checked on the real printer; pause/cancel/E-stop untested on hardware |
| 5 | Projects v1: pick the folder (security-scoped bookmark), list projects and G-code with header metadata (GCodeKit from SlicerKit) | [forge-ios#5](https://github.com/h3ckman/forge-ios/issues/5) | in progress |
| 6 | Files and printing: upload with checksum, start with the preflight sheet (D-17) | new issue | after 5 |
| 7 | Discover v1: Saved, import from a link and the share sheet with source and license | new issue | after 6 |
| 8 | Current-print accessory and a local Live Activity | new issue | after 6 |

## How the two tracks meet
- **SlicerKit track B** ([SlicerKit#6](https://github.com/h3ckman/SlicerKit/issues/6)) gives the app **GCodeKit** now: Projects reads Cura and Orca G-code headers (time, filament, layer height) through it. `project.yml` points at `../SlicerKit` until SlicerKit 0.1.0 is tagged (D-31), then at the release.
- Slicing itself waits for G1 (Phase 2b).

## Building
`brew install xcodegen` once; `scripts/generate.sh` makes `Forge.xcodeproj` (gitignored); packages test with `swift test`. The iOS Simulator is driven through the Simulator tools (outside Claude's sandbox).
