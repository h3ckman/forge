# App guides overlay

_Status: built in forge-ios `ForgeUI` (`.guideSpotlight(tipID)` on the control, `.guideSpotlightHost(paused:)` on the container, [forge-ios#45](https://github.com/h3ckman/forge-ios/issues/45)): scrim with a feathered opening, accent ring that breathes once, callout beside the target, one per visit, paused while busy, VoiceOver focus and escape. Not yet: walkthroughs that step across real screens, background blur, iCloud sync of closed tips. The welcome's hero opening is in `walkthrough-sheet.md`._

The layer app guides draw over the app (D-49): it points at a control, says one useful thing, and gets out of the way. Used by tips that need a spotlight, walkthroughs that point at real screens (the first-launch tour, printer setup), "what's new" notes, and printer-doctor alerts that point at a control. Plain inline tips and popover tips use TipKit's own presentation (`tips.md`); this spec covers the overlay mode.

## Parts
| Part | What it is |
|---|---|
| **Scrim** | A dimming layer over the whole window, token `color.scrim` (light 30 %, dark 50 %, higher with Increase Contrast). Never opaque: people must still see where they are. With Reduce Transparency it stays a solid dim, no blur. |
| **Spotlight** | An opening in the scrim around the target control, following the control's shape with `radius` tokens and `spacing.s` padding. The target stays live: tapping it does the real action and advances the guide. |
| **Callout** | The card that speaks: optional symbol, a title (one line), a body (one or two short sentences), and at most two actions. Surface `color.surface`, `radius.l`, system shadow; a pointer toward the target when placed beside it. |
| **Progress** | For walkthroughs only: "2 of 4" as text, or dots if there's no room. |
| **Controls** | Always present: Close (×) or "Not now". Walkthroughs add Back / Next; the last step says what happens ("Done", "Start printing"). |

## Placement
- Beside the target on the side with the most room; never covering the target, the keyboard, or the system bars.
- Compact width: below or above the target, full width minus `spacing.l`; compact height: beside it.
- Inside sheets and popovers, the overlay belongs to that container, not the window.
- Targets are found by a stable anchor id on the view (an `anchorPreference`-style key in SwiftUI), never by screen coordinates in content files.

## Behaviour
- **Never blocks:** tapping the scrim closes a tip (a walkthrough asks "Leave the tour?" once); the app underneath keeps working after close.
- **One at a time:** an overlay waits while another, a system alert, or a sheet is showing; at most one unprompted overlay per screen visit.
- **Not while busy:** no unprompted overlay during a print start, a slice, a capture, or text entry.
- **Remembers:** closed means closed (per entry, synced in iCloud key-value storage); "Show tips" off turns all unprompted overlays off; Settings › Help can replay walkthroughs.

## Motion
Scrim fades in (`motion.duration.short`), the callout scales from 0.96 with the standard easing; the spotlight moves between steps instead of re-fading. Reduce Motion: fades only.

## Look and feel (stylized, draws the eye, stays calm)
Studied: Apple's own first-run flows and TipKit guidance (Human Interface Guidelines › Offering help, Popovers), and mobile coach-mark galleries (Mobbin's coach marks, roundups of onboarding examples, 2026). What works: one spotlight at a time on a live control, short copy, acting instead of reading, hints spread over sessions rather than one long first tour.
- **Spotlight with presence:** a soft, feathered edge on the opening (not a hard cut-out), plus an accent-coloured ring (`color.accent`, 2 pt) that breathes once (scale 1.0 → 1.08 → 1.0 over ~1.2 s) when the step appears, then rests. Reduce Motion: no breathing, a static ring.
- **Callout as a floating card:** the platform's material (Liquid Glass / thick material on iOS 27) over `color.surface`, `radius.l`, a soft shadow, and a small pointer to the target. Title in `typography.headline`, body in `typography.body` with the secondary text role. An accent-tinted SF Symbol leads the title on walkthrough steps; plain popover tips skip imagery (Apple's advice: the tip already points at the feature).
- **Scrim with depth:** `color.scrim` plus a light background blur where the platform's material allows it, so the app recedes without disappearing. Reduce Transparency: dim only.
- **Arrival:** the scrim fades, the callout rises 8 pt and scales from 0.96, and a light selection haptic plays once. Between steps the spotlight glides to the next target.
- **The welcome is the one hero moment:** full-screen, large title, Forge's mark with a gentle animated glow, a privacy shield symbol beside "Runs on your device", and big primary / quiet secondary buttons ("Set up Forge" / "Just start"). Everything after it is small and in context.
- **Interact, don't tell:** where a step can be done for real (tap the Slice button), the step waits for the real action instead of a "Next" tap.
- **Pacing:** at most one unprompted tip per screen visit, and spread over days (Apple suggests no more than about one a day for apps with many tips); tips only for features of three actions or fewer, otherwise a walkthrough or a help page.

## Accessibility
- VoiceOver: focus moves to the callout; its title is read first, then the body, then the actions; the target is described ("Points at: Slice button"). The scrim isn't an element; a "Close" action is always reachable (escape gesture too).
- Dynamic Type up to the largest accessibility sizes: the callout grows and scrolls; it never truncates the body.
- Contrast: callout text uses the text roles on `color.surface` (AA or better); the spotlight edge gets an outline with Increase Contrast.
- Keyboard and pointer on iPad: Return = primary action, Escape = close, arrow keys = Back / Next.

## Words
- **Talk about the person's goal, not the UI:** "Slice to see how long it takes", not "Tap the Slice button".
- **Short:** title up to ~5 words, body up to ~20 words, sentence case, no exclamation marks, no "simply" or "just".
- **Actions say what happens:** "Find my printer", "Show me", "Not now". Never "OK" or "Got it" when a real action is possible.
- **Privacy is stated plainly when it matters:** "Runs on this iPhone. Nothing leaves it."
- **The same names everywhere:** tips, walkthroughs, help; "assistant" only for AI (D-49 names).
- Strings live in the String Catalog under `guides.<entry id>.*`.

## Platforms
iOS and iPadOS: SwiftUI overlay at the root of each container, TipKit for plain tips. Android later: the same parts, tokens and words with a Compose overlay. Visual details (materials, shadows) follow each platform; parts, placement, behaviour and words don't.
