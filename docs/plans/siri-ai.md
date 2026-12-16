# Plan: Siri AI ([h3ckman/forge#143](https://github.com/h3ckman/forge/issues/143))

**Status:** proposed (Alex asked 2026-12-14) · **Updated:** 2026-12-14

**Goal:** people can check, pause, find, make and slice prints by voice and from Siri's suggestions, while Thingforge's own AI stays on the device. And Thingforge is among the first apps built for Siri AI, ready to be featured when Apple releases it to everyone.

## What Apple shipped on 2026-12-14
- **iOS 27.3** (with iPadOS, macOS, watchOS, visionOS and tvOS 27.3) brought **Siri AI, in beta**: actions across apps, awareness of what's on screen, and personal context.
  - It works on Apple Intelligence devices, in ten languages. In the EU it's on macOS and visionOS only.
  - HomePod mini 2 and Apple TV reach apps through a paired iPhone.
  - It runs on the device and in Apple's Private Cloud Compute, with daily limits.
- **The Siri AI Developer Preview** lets Siri act on an app's own intents and content, not only on Apple's schema domains:
  - **tool intents:** `@AppIntent(.tool)`;
  - **generable entities:** `@AppEntity(.generable)`, so Siri can fill an entity from what was said;
  - **described properties:** titles and descriptions on `@Property`, `@DeferredProperty` and `@ComputedProperty`; `IntentVisibility.internal` hides one;
  - **onscreen context** for our own entities, and `Transferable` representations to pass entities between intents;
  - **app skills:** a `Skills.skillsbundle` of `SKILL.md` files, each with a name, a description and up to 10,000 characters, telling Siri how to do a multi-step job. Siri treats them as guidance, not a fixed order of steps;
  - **no app name needed** while the app is in front, or while one of its Live Activities is on screen;
  - **cards:** `SnippetRepresentableEntity` and `CardSnippet`;
  - **checks:** Siri Integration Advisor in Xcode, and the `SiriEvaluations` framework.
- **Where the preview runs:**
  - 27.3 or later, on an Apple Intelligence device, in a region with Siri AI;
  - only in development builds from Xcode and internal TestFlight. External TestFlight and App Store builds ignore it until Apple releases it, so it can ship early with no effect;
  - the API may still change.
- **One catch:** adding any tool intent takes our App Shortcuts away from Siri. They stay for Spotlight and the Action button.
- **Also worth using,** from iOS 27.0:
  - `LongRunningIntent`, for slicing in the background;
  - `CancellableIntent` and `UndoableIntent`;
  - `OwnershipProvidingEntity`, to confirm before acting on shared things;
  - `RelevantEntities`, `IndexedEntityQuery` and `supportedModes`.

## Why it's worth it
- **It's new.** The preview came out with 27.3, so few apps will be ready, and Apple features apps that adopt its new technology. A 3D-printing app that works with Siri AI is an easy story to tell.
- **It fits printing:** hands are busy, the printer is in another room, and the question is always "how's it going?". With HomePod and Apple TV reaching apps through the iPhone, it's also "Siri, how's my print?" from the kitchen.
- **Thingforge already has a start:** printer and project entities, and intents for status, time left, pause, resume and slicing (forge-ios#50, `App/Sources/Intents`).
- **The honest catch:** featuring needs the app in the App Store, and the preview needs Apple to release it. Thingforge isn't in the store yet (D-38, D-43). So the plan is to build now, test on Alex's devices, and be ready for the store release and the next big iOS launch.

## What people can say
Examples only. Each one is a tool intent over our entities, answered with a card from the kit.

| Ask | What happens | Safety |
|---|---|---|
| "How's my print?", "How long is left?" | Progress, layer, time left and temperatures, plus a camera still if the camera gives images we can keep | — |
| "Pause it," while the print's Live Activity is up | Pauses after a confirmation | Confirms |
| "Resume," "Cancel the print" | Resumes or cancels | Confirms, and needs Face ID away from home (`IntentAuthenticationPolicy`) |
| "Preheat for PETG" | Heats the bed and the nozzle | Confirms; at home only, unless the person allows it away |
| "Print the hook I made yesterday" | Finds it, checks that it fits, slices it, and opens the preflight in the app | **Never starts a print.** The person starts it in the preflight (D-17) |
| "Find a spool holder for a 1 kg spool" | Searches the catalogue, and shows a card with the top results | — |
| "Make a 40 mm hook that holds 2 kg" | Siri fills a generator request. Our generators and our on-device model build it, and it opens on the plate to review | Our AI stays on the device (D-24, D-61) |
| "Slice this in PETG at 0.2 mm," on a model's page | Slices on the device in the background, then a card with time and grams | — |
| "How much white PLA is left?" | Reads the spools, through Spoolman | — |
| "Show the printer camera" | Opens the live view ([cameras](camera-monitoring.md)) | Face ID for camera stills on a locked phone |
| "Why did my print fail?" | Reads the printer's logs and explains, with our on-device model | — |
| "Send this model to Sam" | Shares the 3MF or STL (`Transferable`) | — |

## The pieces
- **Entities:** Printer, Print (the job), Model, Project, Catalogue model, Spool, Camera and Slice result, plus a generable Generator request (`@AppEntity(.generable)`). Each is:
  - indexed for Spotlight (`IndexedEntity`);
  - available on screen where it shows: the Printer tab, a model's page, the plate;
  - for a print, in context through its Live Activity.
- **Tool intents** over them:
  - confirmations (`requestConfirmation`) and authentication policies on anything that touches the printer;
  - `LongRunningIntent` for slicing and generating.
- **App skills,** written in Markdown like our rules:
  - check on my printer;
  - print something: find or make a model, check the fit, slice, open the preflight;
  - make a part;
  - restock filament.
- **Cards** from the kit: print status, search results, slice result, and a confirmation. They're family 18 in the Gallery (Baseline: themes and patterns), shown with sample data.
- **Checks:**
  - a `SiriEvaluations` suite of phrases and the intents they should reach, run like our other tests;
  - Siri Integration Advisor before each release.

## Our AI stays on the device
- **Our intents run on the device.** Generating, explaining and filling templates use Apple's on-device Foundation Models (D-24, D-61). We call no cloud model.
- **Siri AI is Apple's.** It works out what was said on the device or in Apple's Private Cloud Compute, under the person's own Apple settings. The privacy policy says so plainly.
- **Sensitive things ask first:** camera stills and printer controls use `IntentAuthenticationPolicy` when the phone is locked or away from home.

## Steps, in order
| # | Step | Issue | State |
|---|---|---|---|
| 1 | Update to Xcode 27.3 and to iOS 27.3 on Alex's iPhone, and try the preview against today's intents | — | not started |
| 2 | **Cards in the kit:** family 18 in the Gallery (Baseline: themes and patterns), in all its variations, and scene 10, Ask Siri | h3ckman/forge-ios#234 | planned |
| 3 | **Entities** with described properties, indexing and onscreen context. Print, Model, Catalogue model, Spool and Camera join Printer and Project | to open in forge-ios | not started |
| 4 | **Tool intents:** status, pause, resume, cancel, preheat, search, slice, camera, share; their confirmations and authentication; a `SiriEvaluations` suite | to open | not started |
| 5 | **The print's Live Activity in context,** so no app name is needed | with the Live Activity work (roadmap) | not started |
| 6 | **Generator requests** and the "make a part" skill, with our on-device model | to open | not started |
| 7 | **App skills:** check on my printer, print something, restock filament | to open | not started |
| 8 | **Ready for featuring:** App Store text and screenshots that show Siri, once Apple releases the API and Thingforge is in the store | — | waits on D-38 and D-43 |

Steps 3, 4 and 7 can start beside the UI overhaul: they touch `App/Sources/Intents`, not the screens. Step 2 belongs to the Gallery.

## How we'll know it's done
- **On Alex's iPhone with iOS 27.3,** these all work: "How's my print?", "pause it" during a print, "find a spool holder" and "make a hook". No app name is needed while a print's Live Activity is up.
- **Nothing moves or heats the printer without a confirmation,** and nothing starts a print.
- **The `SiriEvaluations` suite passes.**
