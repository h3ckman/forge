# Explaining Thingforge to different people

_How to pitch the project at the right level, and which files to show, in order. Less is more for most audiences: lead with the one thing they care about, and stop when they stop asking. The facts behind every line: [`summary.md`](summary.md)._

## The one-liners
- **The name:** "Thingforge: make it real." Thingforge is the app; Forge is the project and its repos ("Thingforge, built on Forge", D-58). Link [thingforge.app](https://thingforge.app).
- **Plain:** "An app that turns a 3D model into a print, all on your phone, no computer or cloud needed."
- **Technical:** "A native iPhone app that runs OrcaSlicer's C++ slicing engine on the device, through an open, engine-neutral Swift library and a fork of OrcaSlicer that builds its engine for each platform."
- **Product:** "One private app from idea to print. The engines are open source; the apps are native per platform and can become a product later."

## By audience
| Audience | They care about | Say | Show, in order | Skip |
|---|---|---|---|---|
| **Family and friends** | What it does for someone, that it works | The plain one-liner; "today it's a computer, an SD card and three apps; this is one app on your phone" | The app on your phone; a print it made | Repos, licences, C++ |
| **Friends who print** | Their own workflow | No more SD cards or vendor clouds; slices on the phone with Orca's engine and profiles; works with Klipper | The app; [`summary.md`](summary.md) › What it solves | The build system |
| **Engineers** | How it's built, what's hard | The technical one-liner; the layering; one C interface so engines are swappable; the fork as a template for any slicer's core | [`summary.md`](summary.md) › The pieces, Why it's split; [SlicerKit's README](https://github.com/h3ckman/SlicerKit) and [`engines.md`](https://github.com/h3ckman/SlicerKit/blob/main/docs/engines.md); [OrcaCore's README](https://github.com/h3ckman/OrcaCore); `sk_engine.h` | Product plans, unless asked |
| **Managers and directors** | Outcome, risk, effort, judgement | The problem, the result (a desktop engine slicing a part in 0.04 s on a phone), how risk was cut (layers, released versions, CI, tests), what's next | [`summary.md`](summary.md) top to Where it stands; the [Forge Project](https://github.com/users/h3ckman/projects/1) board | Build details, licence mechanics |
| **Stakeholders (if it becomes a product)** | Market, moat, cost, licensing | The gaps it fills; native and private as the difference; open libraries build reach; the licence route for a paid app | [`summary.md`](summary.md) › What it solves, Why it's split; [`research/market-gaps.md`](research/market-gaps.md) (its verdict first); [D-38](decisions/D-38-a-commercial-path-for-the-apps.md) | Code |
| **App developers** | Can I use it, on what terms | SlicerKit: slice in your app with a few lines of Swift; MPL core, AGPL engines | [SlicerKit's README](https://github.com/h3ckman/SlicerKit) (the code sample); its `docs/api.md` | Thingforge's own plans |
| **The OrcaSlicer team** | Their engine, their users, small reviewable changes | Orca's engine on new platforms through a core-only build in Orca's own CMake; one topic per commit, desktop untouched; offered upstream | [OrcaCore's README](https://github.com/h3ckman/OrcaCore) (fork notice, version parity); the release notes' commit list | Thingforge, SlicerKit, any product talk |

## Your part, if asked
You set the direction and make the calls: what it is and what ships, the layering and the open-source split, licensing, and what goes upstream. You validate with real prints on your own printer, which no test can replace. Much of the code is written with Claude Code under that direction, tracked in GitHub issues.

## Order of files, from least to most detail
1. [`summary.md`](summary.md): the whole thing in one page.
2. [`overview.md`](overview.md): vision, goals, the scope ladder, glossary.
3. [`roadmap.md`](roadmap.md) and the [decisions](decisions/README.md): what's next and why each choice was made.
4. The repos' READMEs: [forge-ios](https://github.com/h3ckman/forge-ios), [SlicerKit](https://github.com/h3ckman/SlicerKit), [OrcaCore](https://github.com/h3ckman/OrcaCore).
5. Engineers only: SlicerKit's `docs/engines.md` and `abi/sk_engine.h`; OrcaCore's `build_core.sh` and `deps/deps-ios.cmake`.
