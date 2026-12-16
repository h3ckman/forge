# Conventions: cards · Cards and collections

**Status:** Done: merged into `feat/phase-0c` (h3ckman/forge-ios#254), finished by a fresh session · **Updated:** 2026-12-16 · **Part of:** [the conventions plan](../../ui-overhaul/phase-0/conventions.md); how sessions work: [conventions-sessions.md](../../ui-overhaul/phase-0/conventions-sessions.md)

**Outcome:** Every card is a `GroupBox` or a link with the kit's card styles, lists are `List`s, Browse keeps every feature, and `PreviewCard` is gone (h3ckman/forge-ios#254).

- **Session:** `forge-ios · feat/kit-cards · cards and collections, Baseline: conventions · Medium`
- **Branch:** `feat/kit-cards`, from forge-ios `feat/phase-0c` once Baseline: Gallery and Baseline: themes and patterns are in it; the PR targets `feat/phase-0c`. **Issue:** h3ckman/forge-ios#246.
- **Builds:** yes. **Subagents:** allowed for steps 2 and 3, after step 1 is committed (see the end).

**Goal:** every card in the kit and the Gallery is drawn one way, on Apple's two containers (decision UO-1); lists are `List`s; Browse keeps every feature it has today.

## What Browse does today (keep all of it)
- **The View menu** (the "…" button, with a badge counting active filters):
  - Zoom In and Zoom Out at the top, with the menu staying open while you tap them;
  - Grid or List, and Sort By;
  - Thumbnails: Smart Crop (the default), Fill, Fit or None, plus an Edge to Edge switch;
  - Filter, Pinned Only and What's New.
- **Pinch to zoom** the grid, as in Photos.
- **Columns are remembered per window size:** 1–3 on iPhone (default 2) and 2–8 on iPad (default 4), with fewer at big text sizes.
- **Pictures:** all 4:3, and the cards in a row share a height.
- **Smart Crop:** an entry marks the part to show with `.cardFocus`; otherwise the card shows the entry's control, or the top of a full screen. `ScreenPicture` can render part of a screen.
- **Text-only cards,** pins, search and the entry page.
- **The paused Appearance work, to rebuild on the new styles:**
  - Card Style: none, border, shadow or both;
  - Background: Plain, Grouped or Tinted.

  A copy of it, for reading, is `~/.claude/briefs/forge/browse-appearance.patch` (183 lines; it adds `PreviewCardLook`, which you don't carry over, and the menu, settings and page backgrounds, which you rebuild). The comparison sheets `card-treatments.png` and `browse-backgrounds.png` are in the shared notes.

## You own
- **ForgeUI:**
  - `Patterns/Collections/`: `CardBasics.swift`, `CardKinds.swift`, `CollectionBrowser.swift`, `ShelfSection.swift`;
  - `Kit/PreviewCard.swift` (removed in step 4), `Kit/Backdrop.swift`;
  - `Kit/Styles/GroupBoxStyles.swift`, `Kit/Styles/ButtonStyles.swift`;
  - `Patterns/Identity/IdentityViews.swift`, `Patterns/RowsAndStatus/Metrics.swift`.
- **The Gallery:**
  - `Browse/`, `Shell/GalleryLibrary.swift`;
  - `Entries/Patterns/Collections/`, `Entries/Kit/KitStyles.swift`;
  - `Foundations/FoundationsView.swift`;
  - the references of the entries you change, in `Gallery/Tests/Snapshots/`;
  - the Gallery scheme (`Forge.xcodeproj/xcshareddata/xcschemes/Gallery.xcscheme`), for step 6 only.
- **Any call site of the card style** in ForgeUI and the Gallery, for a rename and nothing else.
- **Docs:** `docs/gallery.md`, `docs/components.md`, and `docs/plans/card-paradigm.md` (step 7).

Not yours: `App/`, `Components/`, the Gallery's `Settings/` and `Environment/` (session Conventions: controls, which starts after you merge), and `docs/ui-rules.md` (session Conventions: docs).

## Steps
**Where it stands (2026-12-16):** steps 1–5 and 7 are committed on `claude/kit-cards-b1391d` (`a7d1aa0` … `ac928c7`), cut from `feat/phase-0c` at `9d5006b`. One edit to `docs/components.md` is uncommitted in the kept worktree. Step 8 is left. The re-recording in steps 1–3 is dropped: the final snapshot pass records those pictures (UO-9).

1. **The card styles** (`Kit/Styles`). Name them per decision UO-10, which your brief states: `.card`, or `.surface` if UO-10 keeps it or `.card` is ambiguous with tvOS's `CardButtonStyle`.
   - **The group-box style** (today `SurfaceGroupBoxStyle`): it keeps its look, and now also sets the container shape, content shape and full width itself, so callers stop adding them.
   - **A card button style** for a `NavigationLink` or `Button`:
     - the same surface;
     - a pressed state;
     - `.hoverEffect` and the content shape;
     - it works as a `.contextMenu` preview and a `.matchedTransitionSource`.
   - **Options in the environment,** like `controlSize`: `.cardEdge(_:)` (none, border, shadow, border and shadow; the border is a hairline in the system separator color) and `.cardSize(_:)` (today's `CardSize`). Both styles read them.
   - **The surface:** the page's `backgroundStyle` when one is set, the grouped surface otherwise.
   - **States through Apple's values:**
     - loading uses `.redacted(reason: .placeholder)`;
     - disabled uses `.disabled`;
     - selection comes from the container's select mode;
     - error and offline stay overlays on the content.
   - **A Gallery entry, `kit.card`:** both containers, a variant per edge, the states, and snapshots (the default look in Light and Dark; iPad only if its layout branches). It replaces `kit.preview-card`.

   Commit.
2. **The kinds** (`CardKinds.swift`, `CardBasics.swift`, `IdentityViews.swift`, `Metrics.swift`).
   - No kind draws its own surface any more:
     - Stat, Rows, Summary and Action become content in a `GroupBox` with the card style, with their header as the group box's label;
     - Model, Editorial and Media become the label of a link or button with the card button style;
     - Printer goes by how it's used: tappable, so a link.
   - `ArtCardLayout` stays and places the art: inset, edge to edge, or overlay (today's `CardSize.fullBleed`).
   - Size comes from the environment; `cardSurface()` is removed; the `.cornerRadius` in `CardKinds.swift` becomes `clipShape`.
   - **Rows:**
     - where `RowsCard`, `CardRow` or `.linkRow` show rows on a page that can be a `List` or `Form`, they become sections with `LabeledContent` and link rows;
     - where rows must sit inside a card, they're `LabeledContent` with a kit `LabeledContentStyle`;
     - drop `.linkRow` if nothing needs it any more.
   - Re-record and look at each changed kind's references. Commit, per kind or per group of kinds.
3. **Browse** (`Browse/`, `Shell/GalleryLibrary.swift`):
   - **Cards:** `EntryCard` becomes `NavigationLink(value:) { … }` with the card button style, its picture as the art.
   - **List mode** is a `List` with Pinned and one `Section` per group, as Search does, without the chevron VoiceOver reads aloud.
   - **Grid mode** keeps the zoomed column counts and reduces them at the largest text sizes (rule 44), with `Tokens.Spacing.m` between cards.
   - **The View menu:** move it onto the kit's `CollectionViewMenu` if every item fits without loss (rule 2). Otherwise keep Browse's own, and say why in the PR.
   - **Appearance:** rebuild it from the paused work. Card Style drives `.cardEdge`; Background sets the page's `backgroundStyle` (Plain, Grouped, Tinted). The interim `PreviewCardLook` isn't carried over.
   - **Sheets:** a sheet in `EntryCard.swift` that closes with Done and a check gets the X of a browse sheet (rule 16).
   - Check every feature in the list above. Commit.
4. **Remove `PreviewCard`.**
   - Move what Browse still needs (`ScaledPreview`, the text-only card, the edge-to-edge picture) where it belongs.
   - Delete `Kit/PreviewCard.swift` and `kit.preview-card`'s entry and references; the orphan check confirms nothing is left behind.

   Commit.
5. **Margins:** `CollectionBrowser` and Foundations use `.padding()`'s default for page margins. Foundations' hand-drawn surface becomes the card style. Commit.
6. **Filtered snapshot runs** should already be a plain command (`… GALLERY_SNAPSHOT_ONLY=kit.card`), from the Themes and patterns: finish session ([themes-and-patterns-finish.md](themes-and-patterns-finish.md), step 3). If they aren't, do that step here, and commit.
7. **Docs:**
   - `docs/components.md`: the card section, the two containers, the edge and size options;
   - `docs/gallery.md`: Browse, `kit.card`, the filter command from step 6, and the matrix's label for the conventions step now naming the checks step;
   - `docs/plans/card-paradigm.md`: its status becomes "Superseded: Alex chose Apple's two containers (2026-12-15), forge `docs/plans/ui-overhaul/phase-0/conventions.md`", with an Outcome line; `git mv` it to `docs/plans/done/`.

   Commit.
8. **Tests, then finish** as [conventions-sessions.md](../../ui-overhaul/phase-0/conventions-sessions.md) says, with no snapshot runs (UO-9):
   - commit the `docs/components.md` edit;
   - build the Gallery and Forge schemes;
   - ForgeUI's package tests;
   - the `Unit` plan once (the Gallery's registry tests and orphan check are in it);
   - `kit.card`'s references and the changed kinds' pictures wait for the final snapshot pass (h3ckman/forge-ios#251).

## Done when
- [ ] Both card styles exist, read `.cardEdge` and `.cardSize`, and every kind uses them; no kind draws its own surface
- [ ] `cardSurface()`, `PreviewCard` and `kit.preview-card` are gone; `kit.card` has its variants and states (its snapshots come in the final pass)
- [ ] Browse: every feature in the list works; list mode is a `List`; the Appearance menu drives the card edge and the page background
- [ ] Rows on list pages are `List` or `Form` rows
- [ ] Filtered snapshot runs are a plain command (or the PR says why not)
- [ ] Docs updated; the card-paradigm plan moved to `done/`
- [ ] Builds, package tests and `Unit` pass; PR open, with the feature checklist

## Subagents (optional)
After step 1 is committed, steps 2 and 3 touch different files and can run in parallel:
- **Subagent A:** step 2, in ForgeUI's `Patterns/Collections/`, `Patterns/Identity/IdentityViews.swift`, `Patterns/RowsAndStatus/Metrics.swift`, and the kinds' Gallery entries in `Entries/Patterns/Collections/`.
- **Subagent B:** step 3, in the Gallery's `Browse/` and `Shell/GalleryLibrary.swift`.

They edit and don't build. You build, run the tests and re-record after both report. Brief them as [conventions-sessions.md](../../ui-overhaul/phase-0/conventions-sessions.md) says.
