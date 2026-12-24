# Plan: Baseline: finish, the Gallery seen live and the conventions tightened ([h3ckman/forge-ios#326](https://github.com/h3ckman/forge-ios/issues/326))

**Status:** in progress: wrap-up (2026-12-17), agreed with Alex 2026-12-17 · **Updated:** 2026-12-17 · **Part of:** [Phase 0](../00-phase-0.md) of [the UI overhaul](../README.md)

**Outcome:** closed with the UI overhaul on 2026-12-24 ([its outcome](https://github.com/h3ckman/forge/issues/212#issuecomment-8021870552)). What this section planned and the overhaul didn't build is tracked in [h3ckman/forge-ios#393](https://github.com/h3ckman/forge-ios/issues/393).

**Goal:** before Thingforge is built on the baseline, every area of the Gallery has been seen live and judged against our conventions (Apple's, or extended properly, with native feel), what's wrong is fixed, the rulebooks are a solid base, and Alex has called the baseline done.

## Why
Phase 0 built the Gallery and the ForgeUI kit on Apple's conventions, and it's on forge-ios `feat/ui-overhaul` (h3ckman/forge-ios#302). But nobody has *seen* most of it:
- the review against Apple's guidelines (h3ckman/forge-ios#260) and the follow-ups (#273) read the code;
- the checks looked only at still frames: each entry's default variant, at two text sizes.

That PR's description said Alex had called the baseline done; he hadn't (2026-12-17). Phase 1's plan, built on that claim, is on hold (h3ckman/forge#213, #212).

Alex wants, before Thingforge is built on it:
- the Gallery checked **visually**, live, against our conventions;
- **another pass on the conventions themselves**, so they're a solid base;
- fast iteration on screens, in the simulator or any other way.

## The spirit
- **The Gallery mantra (Alex):** "I love the way the Gallery app works right now. I don't want to lose functionality… I'm ok extending and customizing views… as long as we follow the right patterns." Keep every feature and look; judge *how* it's built, never push it plainer.
- **Rule 52, Apple in spirit (UO-18):**
  - strict on mechanism (style protocols, roles, environment, containers, documented behavior), accessibility minimums, no private API and no deprecations: these are must-fixes;
  - flexible where Apple's own apps vary: pick a precedent, name it and keep it consistent: these are notes.
- **Evidence order:** what SwiftUI really draws > Apple's docs and the HIG > Apple's design kit > Apple's current apps > Apple's samples > taste. Where two disagree, say which won and why.
- **Speed mode:** no full snapshot matrix; a change re-records only what it touches; CI runs once, when `feat/baseline-finish` goes into `feat/ui-overhaul`.
- **Don't:** lose a feature; invent a rule or change a rule's meaning without Alex; push the Gallery plainer; commit anything from the private sources; touch the app's own screens, which are Phase 1's.

## What's known (2026-12-17)
**Never seen rendered:**
- interaction states: pressed, open menus, sheets moving between detents, scroll-edge effects, glass over scrolling content;
- non-default variants;
- Reduce Transparency, Increase Contrast, right-to-left, the middle text sizes (xxxL, AX1–AX3);
- iPad at medium width, Stage Manager resizing, iPad in Dark;
- VoiceOver, Full Keyboard Access, the floating scene control's first focus.

**Open:**
- about 20 breaks at the largest text size (h3ckman/forge-ios#298);
- the white band above Window sizes' windows;
- both printer scenes still marked `needsReview`;
- the dashboard's one-hold cancel, against UI-21's confirmation;
- the live camera and the two-column dashboard exist only in the Gallery;
- the Printer tab uses almost no kit piece, and `PrintAccessory` draws its own progress ring: both Phase 1's.

**The Gallery:** 206 entries (84 native, 112 kit, 10 scenes) in its registry, and one launch flag (`-GalleryOpenEntry <id>`). There's no flag for variant, state, theme, scene step or text size; the tune settings are `UserDefaults` keys, so launch arguments can probably set them.

**The rulebooks:**
- forge-ios `docs/conventions/ui.md` holds 53 UI rules at 93% of the load limit;
- the four `swiftui*.md` hold about 108 unnumbered rules with no Check lines (h3ckman/forge-ios#310), and the Rules page's parser drops a rule (#309);
- the same fact lives in two places for tint, sheets and the X, cards, strings and previews;
- some status lines are stale, and no rule is checked mechanically.

**Answered in #273:** Alex decided empty-state weight (G1), the camera scrim (G2), Siri rows and native loading on 2026-12-16, written into forge-ios rules 23, 33, 51 and 47 (h3ckman/forge-ios#274). The lead shows him each in its area's looks, so he confirms or changes them.

## Who does what
One manager, **Manager · Baseline finish**, runs the effort for the director, on a forge-ios integration branch `feat/baseline-finish` cut from `feat/ui-overhaul`. Pull requests into it skip the App workflow. One writer per set of files:

| Session | Role, effort | Owns | Does |
|---|---|---|---|
| Reviewer · Conventions (the conventions lead) | Reviewer, High | nothing: reads at a SHA, and looks live on Looks' simulators, taking turns with it, so builds stay at two | Judges every look and every PR against the rules, Apple's sources and the references; verdicts as GitHub entries at exact SHAs. Shows Alex the looks behind his #273 decisions |
| Engineer · Looks | Engineer, Medium | the Gallery's launch handling (`Gallery/Sources/Shell/`, opening an entry's page on a variant and state), its settings keys (`Gallery/Sources/Environment/GallerySettings.swift`), a new `tools/gallery-looks/` | **Seeing it fast, first:** launch flags for theme, appearance, variant, state, scene and step, and text size; one script that builds the Gallery once into its own simulator and screenshots each look. Then captures each area's looks on request. Captures; never judges |
| Engineer · Gallery fixes | Engineer, High | `Packages/ForgeUI`, `Gallery/Sources/Entries`, `Gallery/Sources/Scenes`, `Gallery/Sources/Environment/EnvironmentSheet.swift` | Fixes the lead's must-fixes and the notes Alex accepts, one PR per area, with before and after looks: including #298, the white band, the printer scenes' review state and UI-21's confirmation |
| Engineer · Rules | Engineer, High | `docs/conventions/*`, `CONVENTIONS.md`, rule text in `docs/ui/*`, `Gallery/Sources/Rules` | The conventions pass, alongside (below) |

Two build slots, for Looks and Gallery fixes; Rules builds only for #309.

## Steps, in order
| # | Step | Issue | State |
|---|---|---|---|
| 1 | This plan, and Phase 0's status corrected | h3ckman/forge-ios#326 | done |
| 2 | `feat/baseline-finish` cut; the children started | h3ckman/forge-ios#326 | done |
| 3 | Looks' launch flags and capture script (about a day) | h3ckman/forge-ios#326 | done |
| 4 | The visual pass: Glass & overlays | h3ckman/forge-ios#260 | done: merged (#339, lead ok at 785a236), and Alex's nine notes merged (#346, 6dea100, lead ok at eb94734) |
| 5 | The visual pass: Presentations & Navigation, live | h3ckman/forge-ios#260 | done: merged with Menus & pickers (#344, 72a14a8, lead ok at 451cb94) |
| 6 | The visual pass: the 10 scenes | h3ckman/forge-ios#260 | in review (#349) |
| 7 | The visual pass: the other sections, judged in one batch by the lead from the final verifier's full capture | h3ckman/forge-ios#260 | not started |
| 8 | The conventions pass, alongside steps 3–7 | h3ckman/forge-ios#310, #309 | done (#331, #334, #335, #348) |
| 9 | Alex's gate: a tour per area, his #273 decisions confirmed on the looks, his call; then the `design/baseline` tag | h3ckman/forge-ios#326 | not started |
| 10 | `feat/baseline-finish` into `feat/ui-overhaul`, through one PR the manager opens and the director merges | h3ckman/forge-ios#326 | not started |

**Each area, as a loop:**
1. Looks captures the area's matrix (below) and sends the lead a contact sheet. Sheets stay local, never committed.
2. The lead posts its verdicts on #260, each a must-fix or a note under rule 52, citing rule numbers and its evidence.
3. Gallery fixes fixes the must-fixes, in one PR per area into `feat/baseline-finish`. The notes wait for Alex.
4. Looks re-captures; the lead posts "Approved at <SHA>" on the PR, and the manager merges it into `feat/baseline-finish` before Alex looks.
5. The manager brings Alex the area: the looks, the verdicts, what was fixed, and the notes as decisions, each with a recommendation. His calls on the notes become the next fix PR and steer the next area. The next area's capture may start while he looks; its fixes wait for his calls.

VoiceOver and the keyboard get the lead's spot check on the scenes and the floating control; full audits stay at Ship.

**The look matrix,** per area, kept small:
- **Devices and sizes:** iPhone 18 Pro Max, compact; iPad at medium and regular width.
- **Appearance:** Light and Dark.
- **Text size:** Large, xxxL and AX5.
- **Accessibility:** Reduce Transparency and Increase Contrast on glass and overlays.
- **Right-to-left:** a spot check.
- **Interaction states:** where an entry has them, through the variant and state flags.
- **Live behavior** (sheets moving, menus, scrolling): the Simulator tools (Alex allowed them).

## Where it stands (2026-12-17)
- **The other sections** (step 7, Alex): the lead judges them in one batch from the final verifier's full capture. Must-fixes only for crashes, contrast failures and accessibility breaks; smaller notes go to a Phase 1 list on h3ckman/forge-ios#326.
- **Live checks:** Verifier · Live ran Presentations and Glass; results and a summary of open items are in `~/Development/thingforge-captures/live/` (local, never committed). It found an iPhone crash, iPad popover and dialog problems, and Glass palette touch problems: each fixed or carried. Its remaining items go to the final verifier.
- **Alex's decisions today:**
  - no hold-to-confirm anywhere: every stop confirms with a dialog (h3ckman/forge#239);
  - rule 16's new wording for a task's pushed step (h3ckman/forge#243, h3ckman/forge-ios#348);
  - SWIFTUI-49's new search wording;
  - the capture scene's coaching keeps its glass (G2);
  - the accent fill (`accentFill`, h3ckman/forge#227) for words on ember.
- **Snapshots on CI:** the Gallery's alert snapshots fail on CI's macOS 27 runner, because alerts arrive after the snapshot helper stops waiting. `main` marks them a known issue (h3ckman/forge-ios#347); a fix to `TestSupport/Snapshot.swift` is in testing (h3ckman/forge-ios#345). The baseline takes the same fix before the overhaul goes to `main`.

**The wrap-up, in order** (Alex, 2026-12-17):
1. Merge the scenes PR (#349).
2. One leftovers PR: the accent fill's forge-ios side; the hold-to-confirm removal, the app's emergency stop included; SWIFTUI-49's wording; the Gallery's search move; the batch's must-fixes.
3. A final verifier on the combined branch: the checks, a full capture to `~/Development/thingforge-captures/`, the open live items, `PROCESS.md` and a proposed "screen check" standard.
4. Alex's tour and sign-off.
5. The annotated tag `design/baseline` on the signed-off commit. An earlier tag of that name was deleted: it claimed a sign-off that hadn't happened.
6. A showcase: contact sheets as a pre-release on that tag, and a short page in forge-ios `docs/reports/`.
7. `feat/baseline-finish` into `feat/ui-overhaul`, then to `main` at [D-67](../../../../decisions/D-67-one-layer-into-main.md)'s checkpoint.

## The conventions pass (Engineer · Rules)
- **h3ckman/forge-ios#310:** the four `swiftui*.md` become numbered `SWIFTUI-n` rules, each three lines at most and ending with a `**Check:**` line; `CONVENTIONS.md`'s table updated; citations "by section" become rule numbers.
- **`ui.md` split by topic,** as #323 did for `swiftui.md`: every UI-n number kept, each piece well under 15,000 characters, with its `paths:` front matter and its `.claude/rules/` link.
- **One fact, one place:** tint (UI-53 and swiftui-style), sheets and the X (UI-16 and swiftui-navigation), cards (ui and swiftui-layout), strings (CONV-15, UI-29 and SWIFT-8) and previews (TEST-5 and swiftui.md) each get one owner, and the others link to it.
- **Stale lines fixed,** such as `swiftui.md`'s "once Phase 0c is done".
- **Re-checked against Apple's current sources:** Develop in Swift, the SwiftUI docs for iOS 27 and the HIG; the changes listed in the PR.
- **#309:** the Rules parser keeps a rule above the first topic, with a test.
- **Mechanical checks,** proposed as a separate PR for Alex, since the repo check is his: private `_` API, `.tint(nil)` below the root, `DispatchQueue.main`, hard-coded user-facing strings and the old-spellings lint. Each rule's Check line names its script.
- **No rule changes meaning without Alex.** Proposed meaning changes go to him in one list, with the lead's recommendation. UI-n numbers never change.

## Sources
| Source | What it's for |
|---|---|
| [SwiftUI docs](https://developer.apple.com/documentation/swiftui), [App organization](https://developer.apple.com/documentation/swiftui/app-organization) | Mechanism and documented behavior: the strict part of rule 52 |
| [Human Interface Guidelines](https://developer.apple.com/design/human-interface-guidelines/) | Intent; where it's loose, rule 52's flexible reading |
| [Design resources](https://developer.apple.com/design/resources/), Apple's iOS 27 UI Kit for Sketch (Alex's local copy) | Apple's own metrics and layouts for controls, bars, sheets and lists: a side-by-side check for a look |
| [Develop in Swift](https://developer.apple.com/tutorials/develop-in-swift/update-the-ui-with-state), [App Dev Training](https://developer.apple.com/tutorials/app-dev-training/making-classes-observable) | Apple's current teaching: state, properties, composition, `@Observable` models, environment, navigation, lists and cards. Patterns, not spellings |
| Apple's sample projects on stacks, lists, edit views, navigation and cards (Alex's local copies) | How Apple writes them, compared with the kit's code |
| Alex's reference screenshots of Apple's current apps (his local copies) | Apple's current practice, the best evidence where the HIG is vague |

**How they're handled:**
- **Private, read-only:** the design kit, the screenshots and anything drawn from them stay off GitHub. No images, kit renders or values copied wholesale go in a commit, an issue or a PR; findings name the app, screen or kit component in words. The kit's license allows mock-ups only.
- **The sample projects** are unpacked into a scratch folder and read, never built or run. Apple's sample code license allows reuse with its notice (checked against D-23 before any line is copied); we copy patterns, not code.
- **The tutorials** render in the browser, so sessions read their DocC JSON, as [`apple-tutorials.md`](../../../../research/apple-tutorials.md) records, and extend that digest rather than start another.

**Later, not in this pass:** a Researcher · Ideas session that browses design showcases and writes ideas as words in an issue list, each tagged with where it could fit, never copying a design or an image. Proposed after the baseline is done, to feed Phase 1.

## Alex's calls (2026-12-17)
1. **The Simulator tools** (the live panel, taps, gestures): yes, for Looks and the lead. Each one's first use of a device asks Alex once.
2. **His review:** after each area. Step 9 is then the final tour and his call.
3. **Fixes:** as found, area by area, in small PRs into `feat/baseline-finish`.

## How we'll know it's done
- **Per area:** a contact sheet at the integration branch's SHA; the lead's verdicts on h3ckman/forge-ios#260, ending "ok at <SHA>"; the fixes' before and after looks.
- **The combined branch:** the Gallery builds with `xcodebuild`; `GalleryTests` pass with `GALLERY_SNAPSHOT_ONLY` for every entry touched; `scripts/check.sh` passes; the docs check passes with `--strict` in forge-ios and forge; the lead's final verdict is at one SHA.
- **Alex's call,** recorded on h3ckman/forge#132, before anything merges into `feat/ui-overhaul`. Then Phase 1 resumes from h3ckman/forge#213, revised.

<!-- When it's finished: set **Status:** done (<date>), add the line below, move anything lasting into a decision or a kept-current doc, and move this file to docs/plans/done/ (git mv). Never delete a plan. -->
<!-- **Outcome:** <what landed, what didn't, where it lives now> -->
