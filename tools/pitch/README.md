# Pitch kit tools

Build Thingforge's pitch kit, the deck and the two-page executive summary, from Markdown in `docs/pitch/`, and check it. The plan and the reasons: [`docs/plans/pitch-kit.md`](../../docs/plans/pitch-kit.md). Refreshing the kit at a milestone: the `pitch` skill, [`SKILL.md`](SKILL.md).

```bash
uv run tools/pitch/build.py            # docs/pitch/*.md → Thingforge-deck.pptx, Thingforge-executive-summary.pdf, NOTICE.md; then check.py
uv run tools/pitch/build.py --pull     # first fetch every image in images.json (always, at a refresh)
uv run tools/pitch/check.py            # check the sources and the built files without building
uv run tools/pitch/preview.py          # PNGs of the summary's pages and rough pictures of the slides, in $TMPDIR/pitch-preview
uv run --with pytest pytest tools/pitch
```
Options for `build.py`: `--source DIR` (default `docs/pitch`), `--out DIR` (default: the source), `--only deck|summary`, `--no-check`. In Claude's sandbox: `export UV_CACHE_DIR=$TMPDIR/uv` and allow `pypi.org` and `files.pythonhosted.org`.

| File | What it does |
|---|---|
| `build.py` | Parses the sources, lays out the deck with python-pptx (native, editable text boxes and shapes, 16:9) and the summary with ReportLab (US Letter), writes `NOTICE.md` from `images.json`, runs `check.py`. `--pull` fetches `forge-ios:<path>` images from forge-ios's `origin/main` (the checkout beside this one, or `FORGE_IOS_DIR`; else `gh api`) and copies `forge:<path>` ones |
| `check.py` | Fails on "Forge" as a product name, an image not in `images.json` (or an entry without `file`, `what`, `licence`, `from`), a `draws on` source that doesn't exist, text estimated to overflow its box or a summary over its pages, a built file over 10 MB. Warns on a cited decision that's Open and a missing image |
| `preview.py` | Renders the summary exactly (PDFium) and the deck roughly (Pillow; nothing in the sandbox renders PPTX, so Keynote stays the real check) |
| `SKILL.md` | The `pitch` skill. Alex links it once from the forge checkout: `ln -s ../../tools/pitch .claude/skills/pitch` |
| `fixture/`, `test_build.py` | A small kit using every layout, and tests that build it, read both files back and seed failures |

**Dependencies** (declared inline, PEP 723; build tools only, nothing ships, D-23): python-pptx (MIT; brings lxml BSD-3, Pillow MIT-CMU, XlsxWriter BSD-2), Python-Markdown (BSD-3), ReportLab (BSD-3), pypdfium2 (Apache-2.0 or BSD-3; PDFium BSD-3).

## The source format
Both sources share it; the deck and the summary read it a little differently.

```markdown
---
title: Thingforge
subtitle: Make It Real            (optional)
as-of: 2026-12-12
milestone: SlicerKit 0.2.0 released
author: Alex Heck · Founder
pages: 2                          (summary only, optional: the page limit check.py holds it to)
---

## Five tabs, one loop {layout=cards}
<!-- draws on: D-33, docs/flows.md › Library, forge-ios:docs/screens.md -->
A lead paragraph under the title.
### Discover
Find something someone else made, and print it.
![Discover on iPhone](images/discover-compact.png)
### Create
…
Notes: What to say. Everything from here to the next ## is speaker notes; links are written out.
```
- **Slides and sections:** one `##` each. `{layout=…}` is `title`, `statement`, `cards`, `flow`, `layers`, `timeline`, `split` (the default) or `closing`.
- **Blocks:** `###` makes a card (`cards`), a step (`flow`), a layer (`layers`, top to bottom as written; `### Hub {optional}` is drawn dashed and marked Optional; bullets in a layer become chips), a point (`timeline`; a title ending in ` ✓` is done, the first one not done is drawn in ember as next), or a column (`split`, `closing`).
- **Body:** paragraphs, bullets (two levels), Markdown tables (on `split` slides and in the summary), `**bold**`, `*italic*`, `` `code` ``, links. `![alt](images/x.png)` places an image: in a card or step below its text, on a `split` slide to the right of the text; screenshots are fitted, never stretched or cropped. An image listed in `images.json` but not in `images/` is drawn as a placeholder with its `what`.
- **Never shown:** `<!-- … -->` comments. `<!-- draws on: a, b -->` names the sources: repo-root paths (anything after the first space, like `› Vision`, is a note), `D-NN` for `docs/decisions/D-NN-*.md`, or `forge-ios:`, `SlicerKit:`, `ViewportKit:`, `forge-android:`, `OrcaCore:` paths in the checkout beside this one.
- **Deck slides:** `title` and `closing` are dark graphite with the icon: the `##` text is the title, the first paragraph the tagline (or `subtitle`), and the byline comes from `author`, `as-of` and `milestone`. `statement` sets its first paragraph large. Text shrinks to fit, down to 14 pt for body text; below that `check.py` reports an overflow.
- **Summary:** a header from the front matter, then any text before the first `##` as the lead, then the sections flowing over the pages. `{layout=cards}` sets a section's `###` blocks as a grid (`{columns=N}` to choose), otherwise they're subheadings; consecutive images sit in one row with their alt text as captions; `{break}` starts a section on a new page.
- **`images.json`:** a list of `{"file": "x.png", "from": "forge-ios:<path>" | "forge:<path>", "what": "…", "licence": "…"}`; `file` is the name under `images/`.

**Look:** colours from `design/tokens/` (graphite from the icon, ember only for links and the next gate), Helvetica, no rules under titles, titles in the same place on every content slide, and on every slide and page the footer "Text CC BY 4.0 · the Thingforge name and logo are not licensed", the as-of date and the number.
