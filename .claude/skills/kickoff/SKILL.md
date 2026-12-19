---
name: kickoff
description: Start-of-session ritual for Forge. Reads the docs, checks the machine, and writes an interpretation and plan before anything changes.
disable-model-invocation: true
---
Start this session the way `docs/guides/working-with-claude.md` describes.

1. Read `CLAUDE.md`, then `docs/README.md`, `docs/overview.md`, `docs/decisions/README.md` (and the decision files the task touches), `docs/roadmap.md`, `docs/guides/working-with-claude.md`, any plan for this work in `docs/plans/`, and the open issues for the work. For UI or package work also read `docs/ui-design.md` and `docs/platforms.md`; for app work, the app repo's `docs/` (`../forge-ios`, `../forge-android`).
2. Check the real environment: `xcodebuild -version`, `swift --version`, `git status`, whether `~/Development/SlicerKit`, `forge-ios`, `forge-android`, and `sampo-3d` (still in a `ViewportKit` folder until it's moved) exist beside this repo, and the SlicerKit version the app depends on.
3. In plan mode, write: your reading of the task ($ARGUMENTS if given, otherwise the next unchecked item in `docs/roadmap.md`); a step-by-step plan; risks; anything in the docs that looks wrong, missing, or contradictory, with evidence; questions only Alex can answer. For work that spans more than a session, save the approved plan as `docs/plans/<topic>.md`.
4. Respect the gates: no slicing work in Forge before SlicerKit 0.1.0 (with its OrcaSlicer engine) is published (G1).
5. After the plan is approved, build in small verified steps. Before ending: roadmap boxes and decision files updated, the issue closed with what you learned (`track.py close`), an issue for each open question. Once a plan's work has landed, move anything lasting into a decision or a kept-current doc, add an `**Outcome:**` line, and `git mv` the plan to `docs/plans/done/` (DOC-4 in `docs/conventions/docs.md`); never delete a plan.
