# Guidance content

Tips, assistants and help pages as data, shared by every app (D-49). Apps render them natively: TipKit and `WalkthroughSheet` on iOS (forge-ios `ForgeUI`), the same specs on Android (`../components/tips.md`, `walkthrough-sheet.md`). Writing a new user path means adding entries here, not code, wherever the existing pieces fit.

## Layout
- `<id>.json`: one entry per file, a tip or an assistant. The file is named after the id.
- `help/<topic>.md`: one help page per topic, in Markdown. The first `# ` heading is the title. Pages use headings, paragraphs, `-` and `1.` lists, inline emphasis, and links. A `forge-help://<topic>` link opens another page.
- `examples/`: the sample tip and assistant that the framework's previews and tests use. They are not shown in the app.

## Entries
```json
{
  "id": "printer.holdToStop",
  "kind": "tip",
  "title":   { "key": "guidance.printer.holdToStop.title",   "default": "Hold to stop the printer" },
  "message": { "key": "guidance.printer.holdToStop.message", "default": "Press and hold…" },
  "symbol": "exclamationmark.octagon",
  "when": { "all": [ { "fact": "printer.canEmergencyStop", "is": true }, { "event": "printer.opened", "atLeast": 2 } ] },
  "maxDisplayCount": 1,
  "actions": [ { "id": "learnMore", "title": { "key": "guidance.action.learnMore", "default": "Learn more" }, "help": "emergency-stop" } ],
  "help": "emergency-stop"
}
```

| Field | Meaning |
|---|---|
| `id` | Stable, dotted, lowerCamel parts (`area.thing`). It is the contract: TipKit remembers what was shown by id. |
| `kind` | `tip` or `assistant`. |
| `title`, `message` | Text as a String Catalog key plus the English default, used until the catalog has the key. Keys start with `guidance.`. |
| `symbol` | An SF Symbol on Apple platforms. Android maps it to its own icon. |
| `when` | The rule for when it may show (below). If absent, it may show at any time. |
| `maxDisplayCount` | How many times a tip may show (default 1). Dismissing it or acting on it ends it. |
| `actions` | A tip's buttons. Each has an `id`, a `title`, and exactly one of: `help` (a topic to open), `assistant` (an id to start), or `perform` (an app action by name). |
| `help` | The topic the entry links to. |
| `steps` | An assistant's steps: `id`, `title`, `message`, and optional `check` (a fact that is true when the step is already done), `doIt` (an app action for "Do it for me"), `help` (a topic for "Show me how"), and `skippable` (default true). |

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
| _(none yet: the framework landed first; the samples use `printer.opened`, `printer.canEmergencyStop`, `printer.connected`, `printer.enableDiscovery`)_ | | |
