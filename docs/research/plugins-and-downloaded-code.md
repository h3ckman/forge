# Plug-ins, downloaded code and AI-made content: what Apple allows, and what it opens for Thingforge

_Researched 2026-12-23 ([h3ckman/forge#369](https://github.com/h3ckman/forge/issues/369)). App Store rules and libraries change; re-check before relying on it. Refresh in place and update this date. (unverified) marks single-source claims._

**Where the facts live:**
- **Apple's rules,** with links to each guideline and the license agreement, and what each asks of Thingforge: forge-ios [`docs/store/plug-ins-and-generated-content.md`](https://github.com/h3ckman/forge-ios/blob/main/docs/store/plug-ins-and-generated-content.md).
- **The precedent,** an App Store app whose plug-ins run downloaded JavaScript: forge-ios [`docs/reports/2026-12-23-paseo-plugins.md`](https://github.com/h3ckman/forge-ios/blob/main/docs/reports/2026-12-23-paseo-plugins.md).
- **This doc:** what they mean for us, the design rules we borrow, and the libraries that could draw downloaded UI in a native app.

## TL;DR
- **Thingforge is what Apple's guideline 1.2 calls an AI content creation app.** What people make with it, by hand, from templates or with AI, is content. Content may include the program that makes a part, as long as it adds content to our own experiences and not features to the app (1.2.1; the license agreement's 3.3.1(B) allows interpreted code on those terms).
- **The biggest door: AI-written generators.** A sentence becomes a SCAD script plus a parameter manifest that people can re-edit, keep and share. We already build every piece: generator manifests in JSON Schema (D-61), our own SCAD engine, and AI fill. [h3ckman/forge#370](https://github.com/h3ckman/forge/issues/370).
- **The second door: plug-ins on the hub,** in Paseo's shape. Code runs on hardware the person owns, and the app draws only the screen bodies, inside frames it owns. [h3ckman/forge#371](https://github.com/h3ckman/forge/issues/371).
- **In-app script UI isn't needed to start.** Data-driven screens (our manifests, or Yandex's DivKit) give most of the benefit. Scripting engines exist (Lynx, React Native) if we ever need them, and NativeScript conflicts with guideline 4.7.2 by default.
- **Paid generators and plug-ins** would sell through in-app purchase (3.1.1, via 4.7.1). Apple's [Mini Apps Partner Program](https://developer.apple.com/programs/mini-apps-partner/) offers a lower commission on qualifying mini-app purchases. The business side is in the private forge-business repo.

## The precedent: Paseo
An open-source (Apache-2.0) agent supervisor with a native app on the App Store.
- **The model:** its plug-ins live on the person's Mac. The phone downloads each plug-in's compiled JavaScript, checks it against a SHA-256 the server gives, and runs it in the app's own JavaScript engine with only the app's components.
- **Consent:** the app asks on each device before any plug-in code runs.
- **Apple's position:** it fits guideline 4.7's plug-ins and is on the App Store. Apple's reasoning about it isn't public.
- **The full record:** the forge-ios report above.

## Door 1: AI-written generators, as content
| What we have | Where |
|---|---|
| Generators with a JSON Schema manifest of their settings, a form built from it, findings, and a saved recipe | D-61; forge-ios `docs/features/create.md`, *Generators*; [`generators.md`](generators.md) |
| Our own SCAD engine, planned | [`../plans/scad-engine.md`](../plans/scad-engine.md), [`scad-engine.md`](scad-engine.md) |
| AI that fills a generator's settings, and a CSG-program feature | [`../plans/making-after-the-overhaul.md`](../plans/making-after-the-overhaul.md); D-51 |

**What it would be:** a generator whose body is a SCAD script and whose settings are a manifest. AI writes both from a sentence, the person adjusts the settings like any generator, and the recipe makes it again exactly.

**What keeps it content, not code that changes the app:**
- **Geometry only:** a script makes geometry and nothing else, with no network, files or device access from inside it.
- **Our own engine runs it,** so it never bypasses signing or the sandbox (3.3.1(B)).
- **It adds parts, not app features** (1.2.1).

**What sharing adds:**
- 1.2's filtering, reporting, blocking and contact details;
- 1.2.1(a)'s age gate;
- 5.1.2(i)'s consent when a cloud model writes it. On the device is the default (D-24).

## Door 2: plug-ins on the hub
Printer integrations, vendor connectors, G-code post-processing, print-farm workflows and notifications could run on the hub, as Paseo's run on the Mac.
- **Where it runs:** the plug-in reaches printers and files there, never through the phone's APIs (4.7.2).
- **What the phone gets:** screen bodies to draw, preferably as data.
- **If plug-in code ever runs in the app,** the 4.7.1–4.7.5 duties apply: privacy and moderation, no native APIs, consent per plug-in, an index with universal links, and an age gate.

## Design rules we borrow, improved for Thingforge
Alex, 2026-12-23: "Agreed, borrow it all. Improve our design and conventions." The draft rules for any generator, script or plug-in that isn't in the app's binary:
1. **The app owns the frame; the extension owns only the body,** drawn with the app's own components, themes, sizes and accessibility. Nothing an extension draws can look like system UI.
2. **Contract first, checked at both ends:**
   - JSON Schema for every manifest and every call, with a valid example (our rule already);
   - append-only changes;
   - a version handshake: each extension declares the versions it supports.
3. **Consent fails closed:** nothing runs until the person allows it on this device, and the answer is stored per extension. Data or permissions go to an extension only with consent each time (4.7.3).
4. **Pinned and reviewed:**
   - every bundle is pinned by SHA-256 and checked before each run;
   - registry entries are reviewed;
   - updates are previewed, then applied in two steps, and a failed update leaves the old version running.
5. **Isolated failures:** an extension's crash or error is caught and named against it, never the app's; an extension's notifications are rate-limited.
6. **Geometry only, by default:** a generator script can't reach the network, files or devices. A capability an extension needs is a named, host-registered function, never a native API (4.7.2).
7. **Nothing hidden:**
   - every extension is listed with its source, version and permissions (4.7.4, 2.5.19);
   - the App Review notes describe the mechanism;
   - our docs say plainly what is and isn't sandboxed.
8. **Deterministic and saved:** what an extension makes is saved with its recipe, so the part rebuilds the same without running the extension again, as photo-to-3D saves its triplane.

## Drawing downloaded screens in a native SwiftUI app
Alex asked whether something already exists. Plenty does:

| Option | Kind | License | Latest | SwiftUI | Native APIs to downloaded code | Updates over the air | Source |
|---|---|---|---|---|---|---|---|
| **DivKit** (Yandex) | JSON with a published JSON Schema; code generated from it | Apache | 33.15.0, 2026-12-08, weekly | Yes (`DivHostingView`) | Only through extensions the host registers by ID | Yes, its purpose; used across Yandex's apps | [repo](https://github.com/divkit/divkit), [iOS](https://divkit.tech/docs/en/quickstart/ios), [extensions](https://divkit.tech/docs/en/concepts/extensions) |
| **Lynx** (ByteDance) | JavaScript, drawing native views | Apache-2.0 | 4.3.0, 2026-12-14 | Not stated | Only through modules the host registers | Not stated | [repo](https://github.com/lynx-family/lynx), [native modules](https://lynxjs.org/guide/use-native-modules.html) |
| **Valdi** (Snap) | TypeScript compiled to native views | MIT | 1.0.0, 2026-11-30 | No (UIKit) | Generated, typed bindings | Not stated | [repo](https://github.com/Snapchat/Valdi) |
| **React Native in an existing app** (Callstack, Expo) | JavaScript | MIT (unverified) | — | Yes (Expo's `ReactNativeView`) | Registered modules (unverified) | JavaScript and assets only, never native code | [react-native-brownfield](https://github.com/callstack/react-native-brownfield), [Expo](https://docs.expo.dev/brownfield/isolated-approach/), [EAS Update](https://docs.expo.dev/eas-update/introduction/) |
| **NativeScript** | JavaScript | MIT (runtime) | — | No | **Every native API, by default**: conflicts with 4.7.2 | — | [metadata](https://docs.nativescript.org/guide/metadata) |
| **Hippy** (Tencent) | JavaScript | Apache-2.0 | 2.17.6, 2026-03-30 | No | Not stated | Bundles (unverified) | [repo](https://github.com/Tencent/Hippy) |
| **Weex** | JavaScript | Apache | Archived 2021 | — | — | — | [status](https://incubator.apache.org/projects/weex.html) |
| **JavaScriptCore → SwiftUI bridges** (swiftjsx, sveltenative, swiftui-tsx) | JavaScript | Mixed | Small, experimental | Yes | Whatever the bridge registers | — | [swiftjsx](https://github.com/hipstersmoothie/swiftjsx), [sveltenative](https://github.com/sveltenative/swiftui) |
| **JSON → SwiftUI libraries** (DynamicUI, swiftui-json-render, FlowUI) | JSON | Mixed, mostly unverified | 2026, young | Native | None | Yes | [DynamicUI](https://github.com/0xWDG/DynamicUI), [swiftui-json-render](https://github.com/bipa-app/swiftui-json-render) |
| **WasmKit** | A WebAssembly interpreter in Swift | Apache (unverified) | 0.5.x | Bring your own | Host functions only | One vendor claims App Store use (unverified); 4.7 doesn't name WebAssembly | [repo](https://github.com/swiftwasm/WasmKit) |

**How they fit our rules** (app-owned frame, host components, JSON Schema contracts):
1. **Our own manifests first.** A generator's form is already a screen described as data and drawn by the app. Extending that vocabulary covers most plug-in screens, with no new dependency.
2. **DivKit,** if richer screens are needed: mature, schema-based, SwiftUI-ready, and it reaches native code only through extensions we register. Its app-size cost isn't published, so measure it first.
3. **Lynx or React Native,** only if extensions need real scripting in the app. Both are heavy, and both keep native access behind host-registered modules.

**Never NativeScript:** it hands every native API to downloaded code by default.

When the first extension point is built, these become a rulebook entry (forge-ios `CONVENTIONS.md` and the relevant `docs/conventions/` page) and the architecture's extension section ([h3ckman/forge#371](https://github.com/h3ckman/forge/issues/371)).

## Paying for generators and plug-ins
A possible way to earn (Alex: "Interesting idea for monetization opportunities. Note it for later").
- **Apple's rules:** anything sold inside a generator or plug-in goes through in-app purchase (3.1.1, via 4.7.1 and the license agreement's 3.3.1(C)). Apple's Mini Apps Partner Program lowers the commission on qualifying mini-app purchases, for apps that adopt its Declared Age Range and Advanced Commerce APIs.
- **The limit:** a catalog of generators isn't a store for other apps, which the license agreement's 3.3.1(B) forbids, because generators make content.
- **Prices and plans:** these are business detail, kept in forge-business `docs/pricing.md`.

## What it means for us
- **AI-written generators:** [h3ckman/forge#370](https://github.com/h3ckman/forge/issues/370), with the SCAD engine and AI fill after the switch-on ([`../plans/making-after-the-overhaul.md`](../plans/making-after-the-overhaul.md)).
- **Hub plug-ins:** [h3ckman/forge#371](https://github.com/h3ckman/forge/issues/371), with the hub ([`../architecture.md`](../architecture.md)).
- **Before any submission:** forge-ios's compliance checklist now checks everything beyond the binary against the rules page.

## Not confirmed
- **4.7.4 for user-hosted plug-ins:** how the index of all software with universal links applies to plug-ins hosted by the user, and how Paseo meets it.
- **Library details:** app-size costs for every library above; several licenses, marked unverified; integration claims, read from READMEs and docs rather than built.
- **The Mini Apps Partner Program's eligibility,** taken from Apple's news posts, not its own terms.
