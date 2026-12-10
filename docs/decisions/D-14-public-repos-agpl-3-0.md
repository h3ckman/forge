# D-14 · Public repos, AGPL-3.0

**Status:** Decided (Alex) · **Updated:** 2026-12-09

- All repos are public. **AGPL-3.0:** the app and the engine packages (SlicerKitOrca, SlicerKitPrusa), which embed libslic3r. **SlicerKit's core** carries no engine code and is proposed MIT (D-23, SlicerKit SK-20); until Alex decides it's AGPL-3.0 too. Third-party notices live in `third_party/*/LICENSE*`, each engine package's `NOTICE.md`, and an in-app Licenses screen. Standalone packages are MIT (D-23).
- Personal installs via Xcode/TestFlight; no App Store plans.
- **Public-repo hygiene (every repo, enforced in each `CLAUDE.md`):**
  - Never commit secrets: API keys, APNs `.p8`, Moonraker keys, Tailscale auth keys. Use `.env.example` and `*.local.*` templates; `.gitignore` the real files. gitleaks as a pre-commit hook and in CI.
  - Signing: Team ID and bundle-ID prefix in a gitignored local config (e.g., XcodeGen with a gitignored `project.local.yml`).
  - No personal network details in committed config: tailnet names, LAN ranges, IPs, serial-device IDs. Use placeholders + local overrides.
  - Docs mention Alex's name, printer, and personal projects (e.g., the "Heck" sign in the eval set). Review before the first push and generalize anything he doesn't want public.
