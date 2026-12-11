# Printer-state badge

_Status: built in forge-ios `ForgeUI` (`PrinterStateBadge`, [forge-ios#25](https://github.com/h3ckman/forge-ios/issues/25)); Android later._

**Purpose:** a printer's state at a glance, the same on every screen and platform.

**Anatomy:** a symbol, the state's word, and an optional detail (progress, a temperature), on a capsule tinted with the state's color at 15 %.

**States and tokens:**

| State | Word | Symbol (Apple) | Color |
|---|---|---|---|
| offline | Not connected | wifi with a slash | `color.printer.offline` |
| idle | Ready | check in a circle | `color.printer.idle` |
| heating | Heating | flame, pulsing unless Reduce Motion | `color.printer.heating` |
| printing | Printing | stacked layers | `color.printer.printing` |
| paused | Paused | pause in a circle | `color.printer.paused` |
| error | Error | warning triangle | `color.printer.error` (= `status.critical`) |
| done | Finished | checkered flag | `color.printer.done` (= `status.success`) |

**Behaviour:** color is never the only cue, because every state has its own symbol and word. A screen that knows more can replace the word ("Halted", "Starting up") but keeps the state's color and symbol.

**Sizes:** callout type, semibold; the detail uses tabular figures. Padding is `spacing.s` × `spacing.xs`, and the gap is `spacing.xs`. The badge is the same at every layout class and grows with the text size.

**Accessibility:** one element; it reads its word and detail.

**Used in:** the Printer tab header and printer list rows (follow-up), widgets and the Live Activity (later).
