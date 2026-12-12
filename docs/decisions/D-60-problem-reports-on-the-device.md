# D-60 · Problem reports stay on the device; sending one is the person's choice

**Status:** Decided (Alex, 2026-12-12) · **Updated:** 2026-12-12

**Why:** testers' crashes and hangs reached us only through TestFlight and Xcode's Organizer: aggregated, only from TestFlight or App Store builds, only from people who share analytics with developers, and with nothing about what the app was doing. Crash SDKs (Crashlytics, Sentry) send by themselves and would break D-24 and the *Data Not Collected* label. ChimeHQ/Meter only parses payloads, is dormant, isn't `Sendable`, and its on-device `dladdr` symbolication can't name our code in a stripped build.

**Decision:**
- **Our own package, no SDK:** forge-ios `Packages/Diagnostics` (MPL-2.0, no dependencies, written from scratch after studying Meter) subscribes to MetricKit and reads crash, hang, CPU-exception, disk-write and launch diagnostics and the daily metrics into our own `Sendable` types. One bad entry never fails a payload, and MetricKit's raw JSON is kept. Only the subscriber, signposts and the Mach-O reader need Apple; the rest is Foundation only and tested on Linux, so Android can reuse the shapes.
- **On the device:** reports live in Application Support, out of backups, for 30 days or 10 MB, oldest first. Each carries the app's **context at the time of the problem**: versions, binary UUIDs, the hardware model, the OS, the screen, the printer connector's kind, feature switches and demo mode. Never file, project or printer names, addresses, keys or typed text; the types and a unit test enforce it.
- **Sent only by the person:** Settings › Help › Problem reports shows each report with its raw JSON, and Send (share sheet, or Mail to `support@thingforge.app`) is always their action. *Offer to send after a crash* is off by default. Nothing goes automatically or in the background, so the App Store label stays *Data Not Collected* (Apple's optional, user-initiated disclosure).
- **Readable on our side:** every tester release carries its dSYMs. forge-ios `tools/diagnostics` symbolicates a received report by binary UUID and files or updates one issue per **signature**: kind, crash ending and the top five frames (UUID + offset, per build), plus a function-name signature once symbolicated (across builds).
- **Signposts:** our intervals (launch, slicing, profiles, printer connection, catalogue) use `mxSignpost`, so one call feeds Instruments and MetricKit's daily signpost metrics. Names follow D-54's `area.stage`; when PerfKit's `PerfTrace` exists, this becomes its MetricKit sink.

**Alternatives:**
- **Crashlytics, Sentry or similar:** they upload by themselves, add a third party and an SDK, and change the privacy label.
- **ChimeHQ/Meter:** parsing only, dormant, not Swift 6 ready. Its test payloads are used as test data (BSD-3-Clause, under `third_party/`).
- **Apple's reports only (Organizer, App Store Connect):** kept as well. A daily App Store Connect job is a follow-up (forge-ios#116); it needs Alex's API key and gives no app context.
- **Automatic sending to a hub of ours:** breaks D-24 and needs a server. Revisit only with an explicit opt-in and a label change.

**Consequences:**
- Reports arrive a launch after the problem, and only from devices: MetricKit doesn't run in the simulator, so test with Xcode's *Simulate MetricKit Payloads* or the developer setting's sample reports.
- A signature changes with every build until symbolicated, so the same bug can open one issue per build until someone symbolicates it.
- dSYMs are public release assets; the app's source is public anyway (AGPL-3.0, D-23).
- Revisit when Android needs the same (ApplicationExitInfo), or if Apple adds diagnostics a person can share from the system.

Raised in [h3ckman/forge-ios#115](https://github.com/h3ckman/forge-ios/issues/115).
