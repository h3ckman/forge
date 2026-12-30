# Plans

Plans for work that spans sessions: one file per topic (`pressure-advance.md`), written when the work is planned (usually at `/kickoff`). Start from [`../templates/plan.md`](../templates/plan.md).

- Say what's being done, in what order, and how we'll know it's done. Link to decisions and docs instead of repeating them.
- Keep the **Status:** line current; tick the roadmap as tasks land.
- When the work lands (or stops being the plan): move anything lasting into a decision (`../decisions/`) or a kept-current doc, set the status to done or superseded, add an **Outcome:** line, and `git mv` the plan to [`done/`](done/). Plans are kept, never deleted (D-46).

The long-lived plan is [`../roadmap.md`](../roadmap.md). Finished plans: [`done/`](done/).
- [shared-viewport.md](shared-viewport.md): one 3D viewport for every 3D view (D-52, SlicerKit#36), in progress
- [perfkit.md](perfkit.md): PerfKit, tracing and benchmarks for any app (D-54, forge#31), proposed
- [wgpu-viewport.md](wgpu-viewport.md): one wgpu renderer for every 3D view (D-56, sampo-3d#9), in progress
- [repo-lines-and-rust.md](repo-lines-and-rust.md): SlicerKit makes G-code, sampo-3d shows 3D, one Rust library in the app (D-55, forge#32), in progress
- [release-notes.md](release-notes.md): release notes in every PR, Project views, versions as milestones, metrics (D-57, forge#43), in progress
- [generators.md](generators.md): models made on the device from a few settings: text, boxes, Gridfinity, lithophanes, image prints, as Rust generators in sampo-3d with JSON Schema settings (D-61, forge#90); in progress: G0, G1, G2, G4, G7's mesh tools and G8 done, G3 in part
- [thingforge-brand-and-release.md](thingforge-brand-and-release.md): the Thingforge name, brand kit, icon, rename and App Store readiness (D-58, forge#60), in progress
- [originals.md](originals.md): Originals worth printing, built from a script, sliced, pictured (forge#91), in progress
- [gh-track.md](gh-track.md): `track.py` as a `gh` extension, `gh track`, so tracking runs in the sandbox without a prompt (forge#184), proposed
- [siri-ai.md](siri-ai.md): Siri AI on iOS 27.3: tool intents, app skills and Siri cards over printers, prints and models, with our AI on the device (forge#143), proposed
- [camera-monitoring.md](camera-monitoring.md): cameras from anywhere, linked to any printer: Apple Home, printer hosts, MJPEG and snapshot addresses first (forge#141), proposed
- [command-guards.md](command-guards.md): one command guard for every folder, generic with a Forge section, registered once and failing closed (D-65, forge#217), decided; Manager · Kit build builds it with D-66
- [docs-mcp.md](docs-mcp.md): library docs for sessions through a `docs-lookup` skill instead of a docs MCP server (D-68, forge#230), decided; the skill is next
- [code-state-switch-over.md](code-state-switch-over.md): code moves in one layer, into `main`: no wave or umbrella branches, worktrees cut from `origin/main` and never switched, ready means ready (D-67, forge#226), accepted; starts after the post-baseline checkpoint
- [kit-1-2-0.md](kit-1-2-0.md): kit 1.2.0, what goes in, where, the test for each and its source (D-66, forge#220), accepted; built after `kit-v1.1.0`
- [xcode-mcp-sessions.md](xcode-mcp-sessions.md): Xcode 27's MCP server as a second lane for sessions while Alex is present, with ten session rules (forge#248), accepted; the rules ship in kit 1.2.0
- [mac-runner.md](mac-runner.md): trusted Mac CI on a managed runner: Blacksmith on `thingforge` after a trial on a fork, Namespace as the fallback, fork pull requests on GitHub's free runner (D-72, forge#376), parked (Alex, 2026-12-23: not ready to pay for a managed runner); Blacksmith's trial ran 2.3× faster than GitHub's runner; restart from forge#376
- [local-mac-runner.md](local-mac-runner.md): Alex's Mac as an optional GitHub runner, off by default, one hand-started job at a time, never a pull request's (D-70, forge#376), in progress
- [scad-engine.md](scad-engine.md): our own SCAD engine in sampo-3d, so `.scad` files open, customize and print on the device; research in [`research/scad-engine.md`](../research/scad-engine.md) (D-69, forge-ios#375), accepted (Alex, 2026-12-19)
- [scad-engine-support.md](scad-engine-support.md): the SCAD engine's support matrix for its early phases, hand-kept until S1's conformance runs generate it (D-69), accepted with the plan
- [making-after-the-overhaul.md](making-after-the-overhaul.md): the making work after the UI overhaul's switch-on (the rest of G3 with AI fill, SCAD, G6, a smaller G5, an OCCT trial), placed by the model research (rounds 1–4) in [`research/ai-models.md`](../research/ai-models.md) (forge#323), accepted; all ten answered
- [photo-to-3d.md](photo-to-3d.md): photo to 3D, from our own TripoSR export to the app: the seam: each platform's runtime for the image model (Core ML, LiteRT), Sampo3D after the triplane; one Apple-hosted pack, the Rust route parked, TripoSG next; research in [`research/photo-to-3d.md`](../research/photo-to-3d.md) (D-09, forge#336), accepted (Alex, 2026-12-22), seam decided (Alex, 2026-12-23)
- [front-desk.md](front-desk.md): a front desk at thingforge.ai: answers, a request desk and a later build lane; options, trust boundaries, phases and the dry run's rubric; research in [`research/front-desk.md`](../research/front-desk.md) (D-71, forge-business#10), proposed
- [3d-memory.md](3d-memory.md): keeping big models within each device's memory, and what Sampo3D reuses: one device map read at run time, Quick Look measured now, Metal's memory thresholds in our wgpu fork, one dialog for big models, guarded uploads, a simplifier trial, labels and 3D text; research in [`research/3d-memory-and-reuse.md`](../research/3d-memory-and-reuse.md) (forge#329), accepted (Alex, 2026-12-22); iOS's limit measured on a 12 GB iPhone and the iOS GPU cap ruled (2026-12-23)
- [licenses.md](licenses.md): one checked license list per repo, the Licenses screen and store text read from or checked against it, a kit check, a forge index page (D-73, forge#346), accepted (Alex, 2026-12-23); only the strict check is left
- [agents-layout.md](agents-layout.md): `AGENTS.md` as the one instructions file with a one-line `CLAUDE.md`, the kit's rules in `.agents/rules/` with `.claude/rules/` linking to them, and a session-start warning when either is missing (forge#386), accepted (Alex, 2026-12-23)
- [ci-budget.md](ci-budget.md): CI minutes measured per repo, the cuts (forge-ios's Mac tests on every push without the Linux gate, Rust caching, the daily Orca watch, OrcaCore on xcode-27), and the PR `edited` question; budgets and the weekly minutes report parked with the managed runner (forge#377), accepted in part (Alex, 2026-12-23)
- [prusacore.md](prusacore.md): PrusaSlicer's core built and published from Alex's fork the way OrcaCore is, then as SlicerKit's second engine and in the app (D-27, SlicerKit SK-24, SlicerKit#132), and one slicing layer that every app calls (SlicerKit#134), in progress: released in SlicerKit 0.8.0 (2026-12-29), the app in review
