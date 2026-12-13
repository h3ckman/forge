# App guides content

Tips, walkthroughs and help pages as data, shared by every app (D-49). Apps render them natively: TipKit and `WalkthroughSheet` on iOS (forge-ios `ForgeUI`), the same specs on Android (`../components/tips.md`, `walkthrough-sheet.md`). Writing a new user path means adding entries here, not code, wherever the existing pieces fit.

## Layout
- `<id>.json`: one entry per file, a tip or a walkthrough. The file is named after the id.
- `help/<topic>.md`: one help page per topic, in Markdown. The first `# ` heading is the title. Pages use headings, paragraphs, `-` and `1.` lists, inline emphasis, and links. A `forge-help://<topic>` link opens another page.
- `examples/`: the sample tip and walkthrough that the framework's previews and tests use. They are not shown in the app.

## Entries
```json
{
  "id": "printer.holdToStop",
  "kind": "tip",
  "title":   { "key": "guides.printer.holdToStop.title",     "default": "Hold to stop the printer" },
  "message": { "key": "guides.printer.holdToStop.message",   "default": "Press and hold…" },
  "symbol": "exclamationmark.octagon",
  "when": { "all": [ { "fact": "printer.canEmergencyStop", "is": true }, { "event": "printer.opened", "atLeast": 2 } ] },
  "maxDisplayCount": 1,
  "actions": [ { "id": "learnMore", "title": { "key": "guides.printer.holdToStop.learnMore", "default": "Learn more" }, "help": "emergency-stop" } ],
  "help": "emergency-stop"
}
```

| Field | Meaning |
|---|---|
| `id` | Stable, dotted, lowerCamel parts (`area.thing`). It is the contract: TipKit remembers what was shown by id. |
| `kind` | `tip` or `walkthrough`. |
| `title`, `message` | Text as a String Catalog key plus the English default, used until the catalog has the key. Keys are `guides.<entry id>.…` (`app-guides-overlay.md`, Words). |
| `symbol` | An SF Symbol on Apple platforms. Android maps it to its own icon. |
| `when` | The rule for when it may show (below). If absent, it may show at any time. |
| `maxDisplayCount` | How many times a tip may show (default 1). Dismissing it or acting on it ends it. |
| `actions` | A tip's buttons. Each has an `id`, a `title`, and exactly one of: `help` (a topic to open), `walkthrough` (an id to start), or `perform` (an app action by name). |
| `help` | The topic the entry links to. |
| `steps` | A walkthrough's steps: `id`, `title`, `message`, and optional `check` (a fact that is true when the step is already done), `doIt` (an app action for "Do it for me"), `help` (a topic for "Show me how"), and `skippable` (default true). |

| `finishEarly` | A walkthrough's way out on its first step, such as "Just start". |
| `outro` | A walkthrough's line above the summary at the end. |
| `footer` | A walkthrough's line under the summary at the end, such as where new projects save and where to change it. |

### Walkthrough steps
Beyond `id`, `title`, `message`, `check`, `doIt`, `help` and `skippable`, a step may have:

| Field | Meaning |
|---|---|
| `style` | `standard` (default) or `hero`: the full-screen opening of a walkthrough like the welcome, with the entry's `symbol` as its mark, a large title and big buttons. It doesn't count in the progress. |
| `symbol`, `badge` | A symbol for the step; on a hero step, with `badge`, a short line beside it ("Runs on your device"). |
| `next` | The title of a button that just moves on, for a step that only explains. |
| `choices`, `choiceFact` | Answers to pick from. Each has `id`, `title`, optional `message` and `symbol`, at most one of `perform` (an app action) or `opens` (an app screen that completes the choice, such as a printer form), optional `detail` (a fact whose text it shows, such as a download size) and optional `when`. The picked choice's id is stored in `choiceFact`; a step whose fact is set shows its current choice and counts as done. |
| `footer` | A line under the step, such as where to change it later. |
| `when` | The step is part of the walkthrough only while the rule holds: the seam for a step whose feature isn't there yet. |

## Rules
Rules read **events** (things the user did, counted on the device) and **facts** (what the app knows):

| Rule | True when |
|---|---|
| `{"event": "slice.finished", "atLeast": 2, "withinDays": 30}` | The event happened at least 2 times; `withinDays` is optional. `atLeast` defaults to 1. |
| `{"fact": "printer.configured", "is": false}` | The fact has this value (bool, number, or string). An unset fact counts as `false`. |
| `{"fact": "projects.count", "atLeast": 3}` | The fact is a number at least this large. |
| `{"all": [...]}`, `{"any": [...]}`, `{"not": {...}}` | Combinations. |

Events, facts and their values stay on the device (D-24). Nothing is sent or counted elsewhere. Each app evaluates rules itself; on iOS, TipKit then decides when an eligible tip actually appears.

## Names the apps provide
App actions (`perform`, `doIt`), events and facts are named here as their user paths land, so every app implements the same ones:

| Name | Kind | Meaning |
|---|---|---|
| `guides.showTips`, `guides.hideTips` | action | Settings › Show tips on or off; handled by the app-guides layer itself. |
| `ai.useForgeModel`, `ai.useDeviceModel`, `ai.off` | action | Settings › AI: Forge's on-device model, the device's own model, or no AI. |
| `printer.exportOnly` | action | No printer: the Printer tab exports G-code. |
| `printer.add` | screen | Find a printer on the network or enter it (`opens`). |
| `welcome.seen` | fact | The welcome was closed, however; the tour's tips wait for it. |
| `setup.ai`, `setup.printer`, `setup.tips` | fact | The welcome's choices, mirroring the current settings (`device`/`none`, `find`/`exportOnly`, `on`/`off`). |
| `ai.deviceModel.available` | fact | The device's own model is ready (Apple Intelligence on iOS). |
| `ai.forgeModel.offered`, `ai.forgeModel.downloadSize` | fact | Forge's own model can be offered here, and its download size as text. |
| `printer.configured` | fact | A printer is selected (not export only). |
| `printer.health.needsLook` | fact | The printer doctor has found something worth a look. |
| `discover.openSources` | action | Settings › Discover › Sources over the current screen, to sign in to a site. |
| `discover.needsSignIn` | fact | Other sites are offered and none is signed in; the sign-in card on Discover and Search waits for it. |
| `printer.opened` | event | The Printer tab opened. |
| `create.opened`, `create.modeChanged` | event | Create opened; its mode changed. |
| `workspace.opened`, `slice.finished` | event | The Workspace opened; a slice finished. |

The samples also use `printer.connected`, `printer.canEmergencyStop` and `printer.enableDiscovery`.

## Entries in use
- `welcome`: the first-launch walkthrough (D-49): the intro, then AI, printer and tips, then the summary with where new projects save. It asks nothing about storage (D-12 rev 6).
- `tour.start`, `tour.projects` (Library), `tour.printer`: the tour, on the real tabs after the welcome.
- `printer.exportOnly`, `printer.health`: the Printer tab, the printer doctor. When discovery finds nothing, Add a printer explains zeroconf in the screen itself rather than in a one-time tip, since it's needed every time (forge-ios#27).
- `create.modes`, `create.aiControl` (spotlighted), `create.mode.<mode>`: Create.
- `workspace.gestures`, `workspace.firstSlice`: the Workspace.

Help pages: `getting-started`, `privacy`, `printers`, `zeroconf`, `projects-folder` (Library and where projects save; the topic id stays), `ai`, `workspace`, `slicing`, `printer-doctor`.
