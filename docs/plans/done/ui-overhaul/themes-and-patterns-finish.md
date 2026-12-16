# Themes and patterns: finish · to the themes and patterns review

**Status:** Done: #239 merged into `feat/gallery-0a`, and h3ckman/forge-ios#236 took Baseline: Gallery and Baseline: themes and patterns to `main` · **Updated:** 2026-12-16 · **Part of:** [Phase 0](../../ui-overhaul/00-phase-0.md), Baseline: themes and patterns; how sessions work: [conventions-sessions.md](../../ui-overhaul/phase-0/conventions-sessions.md)

**Outcome:** The trimmed snapshot matrix, #239 merged at the themes and patterns review, and h3ckman/forge-ios#236 took both Baseline steps to `main`.

- **Session:** `forge-ios · feat/gallery-0b · Baseline: themes and patterns to its review, PR #239 · Medium`
- **Worktree:** your own, from `feat/gallery-0b` at `c1a83cc`. Push only as `git push origin HEAD:refs/heads/feat/gallery-0b`.
- **Issue:** h3ckman/forge-ios#234. **PR:** h3ckman/forge-ios#239, a draft now; you mark it ready, and Alex merges it at the review (decision UO-3).
- **Builds:** yes. **Subagents:** no.

**Goal:** the themes and patterns review is ready for Alex. The Gallery step's trimmed matrix is merged in and the themes and patterns step's own pictures are trimmed the same way, the matrix is confirmed, and #239's body and the review report are written. The themes and patterns step's extra pictures then never reach `main`'s history.

Every rule in [conventions-sessions.md](../../ui-overhaul/phase-0/conventions-sessions.md) applies, the mantra first: Browse, the scenes and every entry keep working as they do now.

## Read first
- The run-2 hand-off and its update at archive on #234 (https://github.com/h3ckman/forge-ios/issues/234#issuecomment-7751533420 and the comments after it).
- The full hand-off, `polish-0b-run2-handoff.md`, and the drafts `pr-239-body.md`, `polish-0b-coverage.md` and `complexion-sheets/`, in the shared notes folder. If you can't find that folder, tell the coordinator and write the body and report from #234's comments.
- The Gallery step's trim on #236: its body lists the matrix rule, the marked entries and why (rule commit `37f10ac`).

## Steps
1. **Start clean:** `git fetch origin`, then confirm `HEAD` is `c1a83cc`, `origin/feat/gallery-0b`'s tip.
2. **Merge `origin/feat/gallery-0a`** (`bf347cf`, which includes `main`).
   - **Conflicts are expected** in the snapshot references, and maybe in `GallerySnapshotTests.swift`, `Entry.swift`, `docs/gallery.md`, `docs/snapshot-tests.md` and `CLAUDE.md`.
   - **Keep the Gallery step's versions of the matrix pieces:** the matrix code, `branchesAtRegularWidth`, the orphan check, the `GALLERY_SNAPSHOT_ONLY` filter and the `.gitignore` line.
   - **Keep the themes and patterns step's other changes,** and both sides of `CLAUDE.md`.
   - **For a picture the Gallery step deleted and the themes and patterns step changed:** keep it deleted if the matrix no longer draws it (`iphone-ax3`, `iphone-dark-contrast`, or an iPad picture of an unmarked entry); otherwise keep the themes and patterns step's version.

   Commit the merge.
3. **A plain command for filtered runs:**
   - In the Gallery scheme's test action (`Forge.xcodeproj/xcshareddata/xcschemes/Gallery.xcscheme`), set the environment variable `GALLERY_SNAPSHOT_ONLY` to `$(GALLERY_SNAPSHOT_ONLY)`.
   - Check that `xcodebuild test -project Forge.xcodeproj -scheme Gallery -destination 'platform=iOS Simulator,name=<your simulator>' ARCHS=arm64 GALLERY_SNAPSHOT_ONLY=kit.preview-card` draws only that entry.
   - Add the command to `docs/gallery.md`. If xcodebuild doesn't pass the setting through, undo the change and say so.

   Commit.
4. **Trim the themes and patterns step's own entries:**
   - mark `branchesAtRegularWidth: true` on the themes and patterns entries whose layout branches at the regular width, by the same test as the Gallery step's (a size-class or `workspaceLayout` branch, a split view, sidebar or inspector, a presentation that adapts);
   - run the orphan check, and delete the references it lists.

   Commit, saying how many pictures went and how many MB.
5. **Re-record what the Browse merge changed:**
   - `kit.preview-card` and any other entry whose picture now differs;
   - check `kit.temperature-chart` after the LivePrint fix.

   Use filtered runs, and look at every new picture. Commit.
6. **ForgeTokens from forge's `main`.** Alex picked Ember (2026-12-15), which adds no tokens: it's the app as it is. The forge side of Baseline: themes and patterns is h3ckman/forge#166, which auto-merges to forge `main`. When the coordinator says it has merged:
   - check that forge's main checkout is at that merge;
   - regenerate ForgeTokens with `swift run --package-path Packages/ForgeTokens forge-tokens`, so the forge commit it records is on `main`;
   - expect no color changes; re-record and look at any entry that does change.

   Commit. If the message hasn't come by step 10, say so in the PR and finish without it.
7. **Confirm:**
   - one full Gallery run: every snapshot, the registry tests and the orphan check;
   - the app's `Unit` plan (`-scheme Forge -testPlan Unit`).

   The full Forge plan runs nightly on `main`. Five Discover and Search sign-in-tip tests already fail locally on `main` on this Mac; don't chase them.
8. **#239's body** from `pr-239-body.md`, updated with:
   - the trim: before and after counts and sizes, and the entries you marked, with reasons;
   - the Browse grid merge: the View menu, zoom and pinch, thumbnails, Smart Crop, remembered columns;
   - Alex's checkpoint decisions (2026-12-15), all as recommended:
     - **complexion:** Ember. Removing Steel, Bronze and the picker is the Conventions: controls session's (#247);
     - **HUD toggle:** iOS's glass toggle, also done in Conventions: controls;
     - **icon redesign:** kept;
     - **style names:** kept;
     - **the System theme's blue switches:** accepted;
   - what's not done: VoiceOver, device and iPad checks of scenes 6–10, a looping camera clip, forge `tools/icons/build.py`'s export of the printed mark, and the app's welcome adopting `WelcomeScreen`;
   - the release note.
9. **The review report** on #234 with `track.py note`: what to run and look at, the coverage table from `polish-0b-coverage.md`, and where the complexion sheets are.
10. **Finish:**
   - push once, and check that #239's head SHA matches `git rev-parse HEAD`;
   - mark it ready: `gh pr ready 239 -R h3ckman/forge-ios`;
   - don't merge;
   - send the coordinator a short message with links.

## Done when
- [ ] the Gallery step's branch is merged in, with its matrix rule intact
- [ ] the themes and patterns step's entries are trimmed; the orphan check passes
- [ ] Filtered runs are a plain command (or the PR says why not)
- [ ] `kit.preview-card` and the other changed pictures are re-recorded and looked at; one full Gallery run passes
- [ ] `Unit` passes
- [ ] #239's body and the #234 report are written; #239 is ready, not merged

## Not this session's
The clean-up of the old Gallery and themes and patterns worktrees and build folders is the coordinator's, with Alex's OK: `gallery-capture-plan-c42393`, `g0a-fix`, `great-carson-e19fe5`, and DerivedData `g0b`, `g0b-sheets` and `g0a-fix`.
