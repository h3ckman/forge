# D-02 · Repos side by side under `~/Development`

**Status:** Decided (rev 4; SlicerKit as one repo, D-28; `forge-ios` split out, D-35). **Partly superseded by [D-62](D-62-one-repo-for-the-apps.md)** (2026-12-14): forge-ios and forge-android move into `forge` as `apps/ios` and `apps/android`; the libraries stay side by side. · **Updated:** 2026-12-14

- **`~/Development/forge`** → public GitHub repo: `docs/` (the plan for every repo), `infra/pi`, and later `services/hub` (with `api/openapi.yaml`), `apps/mac-helper`, `profiles/` (Alex's tuned Ender 3 Pro profiles), `catalog/`, `third_party/` (small vendored assets such as BOSL2), `tools/`.
- **`~/Development/forge-ios`** → public GitHub repo for the iPhone and iPad app: the Xcode project, extensions, every Swift package the app uses for now (portable ones included), `spec/` and `design/`, the String Catalog (D-35).
- **`~/Development/SlicerKit`** → public GitHub repo for the engine-neutral slicing library: Swift API, engine ABI, GCodeKit, conformance kit (D-21).
- Inside SlicerKit, each slicer engine has a folder (`engines/orca`, later `engines/prusa`) with its build scripts, patches, lock file, and prebuilt binary releases (D-27, D-28). Build dependencies (upstream sources, Boost/TBB/CGAL builds, iOS sysroots) live outside the repos in `~/Development/SlicerKit-deps/<engine>/`.
- `forge-ios` depends on **published versions** of SlicerKit and the engine packages through Swift Package Manager (D-21, D-31, D-35). No submodules (D-62). Changes that span repos use Xcode's local package override (`Forge-dev.xcworkspace` in `forge-ios`, with `../SlicerKit`).
- Code never lives in iCloud Drive; only print projects do (D-12).
