# Operations

_Status: proposed (2026-12-09). Where things run, how they're secured, and what happens when something fails. Components: [`architecture.md`](architecture.md); the Pi runbook: [`guides/print-server.md`](guides/print-server.md)._

## Deployment
- **Mac:** three repos side by side in `~/Development`: `forge`, `forge-ios`, and `SlicerKit`; `Forge-dev.xcworkspace` (in `forge-ios`) builds the app against the local `forge` and SlicerKit checkouts (D-21, D-35). Engine build deps in `~/Development/SlicerKit-deps/<engine>` (only needed when building an engine binary); Xcode 27. The Mac helper runs from the Forge build.
- **Pi:** Raspberry Pi OS Lite 64-bit. Klipper, Moonraker, and Fluidd installed natively by `infra/pi` (first boot or `deploy.sh`, D-34); Crowsnest added when a camera is. forge-hub via Docker Compose; worker capped (`cpus: 1.5`, `mem_limit: 1g`) with `HEAVY_JOBS_WHILE_PRINTING=defer`, because Klipper's host is timing-sensitive.
- **Backups:** a copy of `~/printer_data/config` + Klipper config versioned (templated, no secrets) in `infra/pi`; nightly copy of the hub's data. Projects: iCloud Drive syncs but isn't a backup; Time Machine on the Mac covers the Forge folder when it's kept downloaded.
- Runbook: `guides/print-server.md`.

## Security model
- No port forwarding. Tailscale MagicDNS + HTTPS (`tailscale serve`) for remote access, or the home VPN.
- Moonraker: API key for the app; `trusted_clients` limited to the LAN and Tailscale range; CORS limited to local and Tailscale hostnames.
- Hub: revocable device tokens (phone, Mac helper); job sandbox (no network, temp dir, timeouts, memory caps, non-root); LLM and APNs keys in `.env` or Docker secrets, on the hub only, never in the app binary.
- iOS: secrets in the Keychain only; ATS allows local networking only; HTTPS for Tailscale names; Local Network permission; iCloud container entitlement; security-scoped bookmarks for a chosen folder.
- Alex's Mac as a GitHub runner: off by default, one hand-started job at a time in an account of its own, never a pull request's ([`guides/mac-runner.md`](guides/mac-runner.md)).
- Public repos: secret scanning in pre-commit + CI; local-only config for signing and network details (D-14).

## Failure modes and safety
- **Heater faults:** Klipper's `verify_heater` checks stay at defaults; smoke detector near the printer.
- **Remote-start preflight** (D-17).
- **Hub down:** printing, control, slicing, design on device, projects, and Mac reconstructions all still work. Only notifications and opt-in hub jobs pause.
- **Plate too big for the device:** SlicerKit's `estimate()` warns before slicing; decimate, split the plate, or slice that job with the desktop slicer on the Mac. A memory-pressure cancel shows the same advice instead of a crash.
- **Phone away mid-print:** Klipper keeps printing; the app resubscribes on reconnect.
- **iCloud offline or off:** the app works on local copies and iCloud catches up later; with iCloud off, projects stay on the phone (D-12).
- **iCloud conflicts:** folders are append-only; a conflicting small file becomes a visible conflict copy, never an overwrite.
- **Mac asleep:** detailed captures wait in iCloud until it wakes.

## Spikes that de-risk this
S7 engine build (in SlicerKitOrca, SlicerKit milestone M0; critical path; the first local engine build starts on day one) · S12 two engines in one app · S4 Moonraker client in Swift · S2 USDZ → STL units/axes/scale · S8 Mac `.raw` reconstruction · S1 Orca CLI on arm64 · S3 OpenSCAD on arm64 · S6 LLM → OpenSCAD on the eval set · S13–S14 Android and web proofs. Details in `roadmap.md`.
