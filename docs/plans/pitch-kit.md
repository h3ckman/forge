# Plan: a pitch kit, the whole plan as an executive summary and a deck ([h3ckman/forge#103](https://github.com/h3ckman/forge/issues/103))

**Status:** in progress (built 2026-12-12; waiting for Alex to link the skill) · **Updated:** 2026-12-12

**Goal:** an executive summary (PDF, two pages) and a deck (PPTX, about 15 slides) that tell Thingforge's whole plan: the vision, the problem, what's different, the pieces, the flow, where it stands, the roadmap, the business door and the brand. Both are built from Markdown in `docs/pitch/` by one command, and a `pitch` skill refreshes them at milestones, not on every PR.

## What's wrong with the current two files
Alex's design-LLM files (`Thingforge overview.pptx`, 20 slides; `Thingforge executive summary.pdf`, 2 pages; 2026-12-12) are a good design review of the navigation rework, but not a pitch for Thingforge.
- **They tell one work item.** The deck's title slide is "Navigation rework (forge-ios #119) · round-3 reference". Slides 4 to 20 and the PDF's second page cover the tab audit, Create's camera page, Library, the plate's front doors, the build order and the success checks.
- **Most of the plan is missing:**
  - the slicing stack (OrcaCore → SlicerKit → app) and why it's split;
  - ViewportKit, PrinterKit's connectors, the optional hub and Mac helper;
  - our own engine (D-32), the open libraries and upstream work;
  - the gates and the launch track (G1, G2, Beta, the free App Store release, 1.0, then Android and the web);
  - the business path (D-38) and the brand (D-58).
- **Some facts are wrong or stale:**
  - "iOS 26 Liquid Glass": the target is iOS 27 (D-01).
  - Saving "to iCloud Drive › Thingforge without asking" (deck slide 18, PDF): D-12 rev 6 saves on the device and offers iCloud after the first save.
  - "Send to a Klipper or OctoPrint printer": the promise is any printer, through connectors and export (D-39).
  - "Your own Claude account": D-51 says any provider the person chooses, on device by default.
  - "Built … and intended to be sold" overstates D-38: free first, a paid store build only after our own engine, and SlicerKit never.
- **The images are design mockups,** not the app (the PDF's footer says so). They come from the mockup kit, whose exports have carried a watermarked stock photo before, and their sources aren't recorded. None of them are reused.
- **They can't be refreshed.** Binaries with no source: nothing to diff, review or regenerate, and no link from a claim to the doc it rests on.

What they get right, and the kit keeps: the four-step loop, "use as much or as little as you want", private by default, accuracy you can see, and a clean, quiet look.

## The story
One story, told twice: the deck for talking, the summary for reading. Each slide and section names the docs it draws on. The source files carry those links as comments, so a refresh knows where to look. The facts stay in the kept-current docs; the pitch says them shortly, as of a date.

### The deck (about 15 slides)
| # | Slide (one message) | Draws on |
|---|---|---|
| 1 | **Thingforge: Make It Real.** The icon, the tagline, thingforge.app, "Alex Heck · Founder", the as-of date | [D-58](../decisions/D-58-thingforge-name.md), [`design/brand/`](../../design/brand/README.md) |
| 2 | **From "I need a thing" to "it's printing", in one app.** The loop: scan or describe → printable model → slice on the device → print at home or away → a record of every version | [`overview.md`](../overview.md) › Vision |
| 3 | **Today it's a computer, an SD card and three apps.** Today's workflow, and parts that fit something real mean CAD and calipers | [`overview.md`](../overview.md) › Why; [`summary.md`](../summary.md) › What it solves |
| 4 | **Who it's for.** Makers with a home printer; people without one (export); developers (SlicerKit); OrcaSlicer's community (its engine on new platforms) | [`summary.md`](../summary.md) › What it solves; [`pitch/README.md`](../pitch/README.md) › By audience |
| 5 | **What makes it different.** Six tiles: on device and private (D-24); all in one (D-24); any printer (D-39); no account (D-38); use as much or as little as you want (D-36); native on iPhone and iPad (D-25, D-29) | those decisions |
| 6 | **Others slice on a phone; nobody does the whole loop.** Early Orca ports each carry their own engine build; nobody publishes the shared engine layer or one private, vendor-neutral app from idea to print | [`research/market-gaps.md`](../research/market-gaps.md) › verdict |
| 7 | **Five tabs, one loop.** Discover · Create · Library · Printer · Search, each a sentence, with real app screenshots | [D-33](../decisions/D-33-discover-a-model-catalogue.md), [D-45](../decisions/D-45-create-camera-first-fused-capture.md), [D-12](../decisions/D-12-project-storage.md), [`flows.md`](../flows.md) |
| 8 | **The pieces, in layers.** OrcaCore → SlicerKit → the app; ViewportKit for every 3D view; PrinterKit connectors; the optional Pi hub and Mac helper, drawn as optional | [`summary.md`](../summary.md) › The pieces; [`architecture.md`](../architecture.md); D-28, D-35, D-56, D-05, D-19 |
| 9 | **Open where others build, protected where it counts.** MPL libraries, AGPL engines, the name and logo kept; built to go upstream | [`summary.md`](../summary.md) › Why it's split; D-22, D-23, D-40 |
| 10 | **Our own engine, in parallel.** Clean-room Rust, behind the same interface, the default for supported plates from N1, then the store build's engine | [D-32](../decisions/D-32-a-native-engine-explored.md); SlicerKit `docs/native-engine.md` |
| 11 | **Where it stands** (the slide every refresh rewrites). Released versions, what works on the real printer, Discover's sources, the navigation build | [`roadmap.md`](../roadmap.md) ticks; [`log/`](../log/); [`summary.md`](../summary.md) › Where it stands |
| 12 | **The road, gate by gate.** G1 ✓ → G2 → Beta on TestFlight → free App Store release → 1.0 → Android and the web; our own engine alongside | [`roadmap.md`](../roadmap.md) › Gates, Launch track, 1.0; D-43, D-40 |
| 13 | **The business door.** Free store build with Orca now; our own engine becomes the store's engine; then a paid build, hosted conveniences, hardware kits, sponsorship; never SlicerKit. The moats: the name, the services, being what others build on. "Not legal advice" stays | [D-38](../decisions/D-38-a-commercial-path-for-the-apps.md), [D-51](../decisions/D-51-ai-providers-shared-instructions.md) › paid AI |
| 14 | **The brand.** The name and why, the anvil and spark, the cooling palette, the tone; claimed domains and handles | [`design/brand/`](../../design/brand/README.md); [brand plan](thingforge-brand-and-release.md) |
| 15 | **How it's made, and what's next.** One owner setting direction, Claude Code writing much of the code, every step tracked in GitHub; the next milestone and the ask for this audience | [`pitch/README.md`](../pitch/README.md) › Your part; D-37; [`roadmap.md`](../roadmap.md) |

Speaker notes carry the detail and the links. An appendix slide lists the repos and decisions, for engineers only (repo names appear only as GitHub links there, D-58).

### The executive summary (two pages)
| Section | Draws on |
|---|---|
| Header: name, tagline, "Alex Heck · Founder", one-paragraph pitch, as-of date | D-58; [`overview.md`](../overview.md) › Vision, Positioning |
| The problem, and who it's for | [`overview.md`](../overview.md) › Why; [`summary.md`](../summary.md) › What it solves; [`research/market-gaps.md`](../research/market-gaps.md) |
| How it works: the loop and the five tabs, with three or four screenshots | D-33, D-45, D-12; [`flows.md`](../flows.md) |
| What makes it different (the six tiles) | D-24, D-36, D-38, D-39, D-25, D-29 |
| How it's built: the pieces, open and protected | [`summary.md`](../summary.md); D-23, D-32, D-40 |
| Where it stands, and the road (a small gate table) | [`roadmap.md`](../roadmap.md); [`log/`](../log/) |
| The business door | D-38 |
| The brand, the team, links | [`design/brand/`](../../design/brand/README.md); [`pitch/README.md`](../pitch/README.md) › Your part |

## Format and storage
**Where:** `docs/pitch/`, linked from [`../README.md`](../README.md)'s doc map.

| Path | What |
|---|---|
| `docs/pitch/README.md` | How to explain Thingforge to each audience: today's `docs/pitch.md`, moved here (`git mv`, links updated), plus what's in the kit and when it was last refreshed |
| `docs/pitch/deck.md` | The deck's source |
| `docs/pitch/executive-summary.md` | The summary's source |
| `docs/pitch/images/` and `NOTICE.md` | Every image the kit uses, each with its source, how it was made and its licence |
| `docs/pitch/Thingforge-deck.pptx`, `Thingforge-executive-summary.pdf` | The built files, committed so they can be downloaded from GitHub. Rebuilt only at a refresh |
| `tools/pitch/build.py` | Markdown → PPTX and PDF, one command |
| `tools/pitch/check.py` | Names, images, links and sizes (also run by `build.py`) |
| `tools/pitch/SKILL.md` | The `pitch` skill (see below) |

**Markdown is the source; the binaries are built.** Hand-editing the PPTX would bring back the problem we're fixing.
- **Deck: python-pptx** (MIT). It writes native, editable text and shapes, so the deck still works in Keynote and PowerPoint.
- **Summary: ReportLab** (BSD-3) with Python-Markdown (BSD-3). It writes the PDF directly, with no browser.
- **The tools run in Claude's sandbox.** `build.py` declares its dependencies inline (PEP 723), so `uv run tools/pitch/build.py` is the whole command. Tried 2026-12-12: python-pptx 1.0.2 and ReportLab install from PyPI and import in the sandbox.
- **Ruled out:**
  - Headless Chrome (HTML → PDF): it can't start in the sandbox; it fails to bind its socket.
  - Marp: its PPTX is pictures of slides, not editable text, and it needs Chrome.
  - Pandoc: not installed, and its PPTX output is hard to style.
  - pptxgenjs: it would be forge's first Node tool.
- **Licences (D-23):** build tools only, nothing is shipped; all permissive. The kit's text is CC BY 4.0 like the other docs. Every page or slide footer says: "Text CC BY 4.0 · the Thingforge name and logo are not licensed."

**The source format** is fixed here, so the tooling and the content can be built in parallel:
```markdown
---
title: Thingforge
as-of: 2026-12-12
milestone: SlicerKit 0.2.0 released; the navigation build landing
---

## Five tabs, one loop {layout=cards}
<!-- draws on: docs/decisions/D-33-discover-a-model-catalogue.md, docs/flows.md -->
### Discover
Find something someone else made, and print it.
![Discover on iPhone](images/discover-compact.png)
### Create
…
Notes: what to say, with links.
```
- One `##` per slide. `{layout=…}` is one of `title`, `statement`, `cards`, `flow`, `layers`, `timeline`, `split`, `closing`.
- `###` blocks become cards or columns. `![]()` places an image. A trailing `Notes:` paragraph becomes the speaker notes.
- `<!-- draws on: … -->` lists the sources; it's never shown.
- The summary uses the same front matter, `##` sections and `draws on` comments.

**Look:** colours from `design/tokens/` (`brand.tokens.json`, `color.tokens.json`: the cooling palette, with ember for accents only). Fonts are Helvetica and Arial, which every reader has and ReportLab needs no embedding for. SF Pro is licensed for Apple-platform UI mockups only, so it isn't used. The title and closing slides are dark graphite with the icon; the content slides are light. There are no accent bars.

**Images:** only what we made, each listed in `docs/pitch/images.json`, from which `build.py` writes `docs/pitch/NOTICE.md`.
- **The manifest** (`images.json`) is a list of `{"file": "discover.png", "from": "forge-ios:App/Tests/Snapshots/discover-compact.png", "what": "Discover on iPhone, from the app's snapshot test", "licence": "CC BY 4.0; shows the Thingforge name and logo, which are not licensed"}`. `from` is `forge-ios:<path>` (read from forge-ios's `main`) or `forge:<path>` (this repo).
- **Pulled at build time (Alex, 2026-12-12: "whatever's latest"):** `build.py --pull` fetches every `forge-ios:` image from forge-ios's `origin/main` (`git -C ../forge-ios fetch` and `git show origin/main:<path>`; through `gh api` when there's no checkout) into `docs/pitch/images/`, then builds. The pulled copies are committed, so a build without network gives the same files.
- **Placeholders:** an image that's listed but missing is drawn as a neutral box with its `what` text, so content can be written before the screens land.
- **Brand:** the icon and mark from `design/brand/icon/export/` (not licensed, as the footer says).
- **The app:** forge-ios's snapshot-test images (`App/Tests/Snapshots/`, rendered from the real app: Discover, Create, Library, the plate, Printer), copied in at a refresh.
- **Later:** the store screenshots (`forge-ios/docs/store/screenshots/`, made by `tools/store/screenshots.sh` in Alex's terminal, since the simulator can't start in the sandbox) replace the snapshots once they exist.
- **Prints:** the Originals' pictures (`catalog/originals/images/`, our renders) for print examples.
- **Diagrams:** drawn as native shapes by `build.py` (the layers, the gates), not as pictures.
- **Never:** stock photos, the mockup kit's images, or anything from Downloads. `check.py` fails on any image not listed in `NOTICE.md`.

## The skill: `pitch`
**Where:** the sandbox can't write `.claude/skills/`. So the skill is committed as `tools/pitch/SKILL.md`, and Alex links it once, from the forge checkout:
```bash
ln -s ../../tools/pitch .claude/skills/pitch
```
The link is then committed like any file. Until it exists, "refresh the pitch kit, following `tools/pitch/SKILL.md`" works the same.

**What it does** (quick and dirty, about one session):
1. **Gather.** Read the kit's `as-of` and find what changed since: `git log --since=<as-of>` on `docs/roadmap.md`, `docs/decisions/`, `docs/overview.md`, `docs/summary.md`, `design/brand/` and the month's log; `gh release list` for SlicerKit, ViewportKit and OrcaCore; closed milestones in forge-ios. List the changes in chat first.
2. **Fix the source of truth first.** If `summary.md` › Where it stands or `overview.md` › Status lags, update those (one fact, one place), then the pitch.
3. **Update the sources.** Always slide 11 and the gate timeline; other slides only where a decision their `draws on` names has changed. Bump `as-of` and `milestone`.
4. **Refresh the images.** Always `uv run tools/pitch/build.py --pull`, so the newest screens from forge-ios's `main` come in; switch a manifest entry to a better source (store screenshots) when one exists.
5. **Build and check.** `uv run tools/pitch/build.py`. `check.py` fails on:
   - "Forge" as a product name (`\bForge\b` not inside "Thingforge" or a GitHub URL);
   - an image missing from `NOTICE.md`;
   - a `draws on` path that doesn't exist;
   - text that overflows its box (estimated);
   - output files over 10 MB.

   It warns on decisions that are Open but described as settled.
6. **Look.** Render the summary's pages to PNG and look at every one. For the PPTX, ask Alex to open it in Keynote once; nothing in the sandbox renders PPTX.
7. **Ship.** A `docs/pitch-<milestone>` branch, an issue through `track.py`, a PR with release-note `none`, a log entry. Never post or send the files anywhere: Alex decides who sees them.

## When to refresh
At milestones, not per PR:
- G2 (SlicerKit 0.2.0 with PrusaSlicer, the second slicer);
- the public TestFlight beta;
- the free App Store release;
- 1.0;
- the first Android or web app;
- whenever D-38, D-58 or the brand changes;
- before a specific audience sees it.

To catch a missed one, the skill's step 1 can run as a check, and (optional) `tools/docs/check.py` warns when a roadmap gate is ticked after the kit's `as-of`.

## Other ideas in the same spirit (all optional)
- **Fact sheet:** one page with the one-liners, the six differences, the pieces, status and links. A third output of `build.py` from the summary's front half.
- **Press kit** (`docs/pitch/press/`):
  - boilerplate in 25, 50 and 100 words;
  - the icon in its export sizes;
  - four screenshots;
  - the founder line, and the contact `hello@thingforge.app`.

  Ready for the Beta posts (D-43).
- **README hero:** forge's README opens with the icon, "Make It Real", the loop in one line, and links to the deck and summary. No status, by the README rule.
- **Changelog to pitch:** `tools/release/notes.py` lists the `New:` lines since the last refresh and feeds slide 11 and an optional "since last time" slide.
- **A Project status update** at each refresh (`guides/github.md` › Status updates), drafted by the skill from the same gather step.
- **A spoken version:** a two-minute talk track in the deck's notes, and an answer each to "why not just Orca on a Mac?" and "how do you make money?".

## Build split (Phase 2, after Alex agrees)
Two sub-sessions on separate files, run in parallel, then integration here. The source format above is their contract.

| Session | Owns | Done when |
|---|---|---|
| **A: tooling** | `tools/pitch/` (`build.py`, `check.py`, `SKILL.md`, `README.md`) and a small test fixture | `uv run tools/pitch/build.py --source <fixture>` writes a PPTX and a PDF that open and pass `check.py`; every layout is shown once; colours come from the tokens |
| **B: content** | `docs/pitch/` (`deck.md`, `executive-summary.md`, `README.md` moved from `docs/pitch.md`, `images.json`); `docs/summary.md` › Where it stands and `overview.md` › Status refreshed; the doc map and the links to `pitch.md` updated | every slide and section above is written, with `draws on` links that resolve; images listed in the manifest (placeholders until the screens land); docs check clean |
| **Here: integrate** | the first build, visual QA, fixes in either branch, the built files committed, the log entry; the screenshot pass (`--pull`) once Create (forge-ios#162) is on `main` | both PRs merged when green; the files' paths and how to run the skill reported; the `ln -s` line handed to Alex |

The optional ideas wait for Alex to pick; none is in this split.

## Steps, in order
| # | Step | Issue | State |
|---|---|---|---|
| 1 | This plan, agreed by Alex | forge#103 | done |
| 2 | Tooling (session A): `tools/pitch/`, forge#107 | forge#103 | done |
| 3 | Content (session B): `docs/pitch/`, forge#105 | forge#103 | done |
| 4 | Integrate, build, look, merge (screens pulled after forge-ios#162) | forge#103 | done |
| 5 | Alex links the skill and opens the deck in Keynote; the first refresh at the next milestone | forge#103 | not started |

## How we'll know it's done
- `uv run tools/pitch/build.py` rebuilds both files from `docs/pitch/` in the sandbox, and `check.py` passes.
- Someone new reads the summary and can say what Thingforge is, how it's built, where it stands and how it could pay, without the navigation rework coming up.
- No "Forge" as a product name; every image has a line in `NOTICE.md`; no stock images.
- The `pitch` skill, run with no changes since `as-of`, reports "nothing to refresh".

## Alex's answers (2026-12-12)
1. One general kit now; an investor version only later.
2. Our own engine: AGPL-3.0 or commercial (D-32).
3. `docs/pitch.md` moves into `docs/pitch/README.md`.
4. The built PPTX and PDF are committed.
5. Screenshots: whatever's latest, pulled from forge-ios's `main` at build time; the screenshot pass waits until the navigation build's Create (forge-ios#162) is on `main`, with placeholders until then.
6. "Alex Heck · Founder" on the title slide and the summary.
