# D-42 · The project format as an open standard

**Status:** Decided (Alex, 2026-12-10, accepting P5 of `reports/2026-12-10-strategy-review.md`); 3MF part pending spike S17 · **Updated:** 2026-12-10

"Your files, your history, in any slicer." This is the opposite of the vendor clouds, and it's what makes the record (D-24) worth keeping.
- **Spec first:** `forge.json`, `slice.json`, `hardware.json` and print records get JSON Schemas, examples, and a short prose spec in `spec/` (CC BY 4.0; D-29 already plans the schemas). Versioned, with a changelog, so other apps can read and write them.
- **Provenance inside the 3MF too:** when Forge saves a 3MF, it writes its provenance (project, iteration, parent, engine and profile hashes) into the 3MF's metadata under a Forge namespace. A model opened in desktop Orca or Prusa then still carries its history. **Spike S17** checks whether OrcaSlicer, PrusaSlicer and Bambu Studio keep unknown metadata when re-saving. If they drop it, `forge.json` beside the file stays the source of truth and the 3MF copy is best effort.
- **Import losslessly:** Orca, Prusa and Bambu 3MF projects (plates, objects, modifiers, per-object settings) through the engine that wrote them, where SlicerKit supports it.
- **Nothing locked in (D-36, D-12):** plain folders, standard files, nothing only Forge can open.
