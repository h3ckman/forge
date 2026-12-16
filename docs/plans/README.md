# Plans

Plans for work that spans sessions: one file per topic (`pressure-advance.md`), written when the work is planned (usually at `/kickoff`). Start from [`../templates/plan.md`](../templates/plan.md).

- Say what's being done, in what order, and how we'll know it's done. Link to decisions and docs instead of repeating them.
- Keep the **Status:** line current; tick the roadmap as tasks land.
- When the work lands (or stops being the plan): move anything lasting into a decision (`../decisions/`) or a kept-current doc, set the status to done or superseded, add an **Outcome:** line, add a line to the log, and `git mv` the plan to [`done/`](done/). Plans are kept, never deleted (D-46).

The long-lived plan is [`../roadmap.md`](../roadmap.md). Finished plans: [`done/`](done/).
- [shared-viewport.md](shared-viewport.md): one 3D viewport for every 3D view (D-52, SlicerKit#36), in progress
- [perfkit.md](perfkit.md): PerfKit, tracing and benchmarks for any app (D-54, forge#31), proposed
- [wgpu-viewport.md](wgpu-viewport.md): one wgpu renderer for every 3D view (D-56, ViewportKit#9), in progress
- [repo-lines-and-rust.md](repo-lines-and-rust.md): SlicerKit makes G-code, ViewportKit shows 3D, one Rust library in the app (D-55, forge#32), in progress
- [docs-check.md](docs-check.md): the docs check fails on the obvious, warns on related docs, runs before commit (forge#41), and learns the layout from `docs/layout.toml` (h3ckman/forge#179), in progress
- [release-notes.md](release-notes.md): release notes in every PR, Project views, versions as milestones, metrics (D-57, forge#43), in progress
- [generators.md](generators.md): models made on the device from a few settings: text, boxes, Gridfinity, lithophanes, image prints (D-61, forge#90), planned; building after the navigation checkpoint and TestFlight
- [thingforge-brand-and-release.md](thingforge-brand-and-release.md): the Thingforge name, brand kit, icon, rename and App Store readiness (D-58, forge#60), in progress
- [originals.md](originals.md): Originals worth printing, built from a script, sliced, pictured (forge#91), in progress
- [gh-track.md](gh-track.md): `track.py` as a `gh` extension, `gh track`, so tracking runs in the sandbox without a prompt (forge#184), proposed
- [siri-ai.md](siri-ai.md): Siri AI on iOS 27.3: tool intents, app skills and Siri cards over printers, prints and models, with our AI on the device (forge#143), proposed
- [camera-monitoring.md](camera-monitoring.md): cameras from anywhere, linked to any printer: Apple Home, printer hosts, MJPEG and snapshot addresses first (forge#141), proposed
- [claude-config.md](claude-config.md): forge as the source of Claude Code's hooks, rules and checks; one check per repo, layered on a forge base and shared with the git hooks (forge#128), in progress
