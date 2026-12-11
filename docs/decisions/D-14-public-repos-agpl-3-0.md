# D-14 · Public repos, AGPL-3.0

**Status:** Decided (Alex) · **Updated:** 2026-12-09

- All repos are public. Licenses per D-23 (AGPL-3.0 for the apps and engine packages, MPL-2.0 for the libraries, CC BY for docs). Third-party notices live in `third_party/*/LICENSE*`, each engine package's `NOTICE.md`, and an in-app Licenses screen.
- Personal installs via Xcode/TestFlight for now; a possible store release later depends on D-38.
- **Public-repo hygiene (every repo, enforced in each `CLAUDE.md`):**
  - Never commit secrets: API keys, APNs `.p8`, Moonraker keys, Tailscale auth keys. Use `.env.example` and `*.local.*` templates; `.gitignore` the real files. gitleaks as a pre-commit hook and in CI.
  - Signing: Team ID and bundle-ID prefix in a gitignored local config (forge-ios: the gitignored `Config/Signing.local.xcconfig`, D-47).
  - No personal network details in committed config: tailnet names, LAN ranges, IPs, serial-device IDs. Use placeholders + local overrides.
  - Docs mention Alex's name, printer, and personal projects (e.g., the "Heck" sign in the eval set). Review before the first push and generalize anything he doesn't want public.
