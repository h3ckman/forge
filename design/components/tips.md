# Tips

_Status: built in forge-ios `ForgeUI` with TipKit (`GuideTip`, `GuideTipView`, `guidePopoverTip`, [forge-ios#31](https://github.com/h3ckman/forge-ios/issues/31)). Android later, as a Forge component built to this spec._

**Purpose:** a one-line hint at the moment it helps, then gone (D-49). It never blocks a task.

**Anatomy:** an optional symbol (in `color.accent`), a title (headline), an optional message (body), and up to two buttons, on `color.surface` with `radius.l`.

**Placement:**
- **Inline:** a card in the flow of a screen, above or beside the control it is about.
- **Popover:** anchored to a control, with an arrow.
The screen chooses which; the content doesn't.

**Behaviour:**
- A tip is eligible when its rule holds (`../app-guides/README.md`). The app evaluates rules on the device from its own events and facts.
- An eligible tip shows up to `maxDisplayCount` times (once by default). Closing it or using a button ends it.
- Buttons open a help page, start an assistant, or ask the app to act.
- Settings › **Show tips** hides every tip. Assistants and help pages stay.
- On iOS, TipKit handles display, frequency, and persistence, and Forge sets only the style: surface, radius, accent.

**States:** hidden (its rule doesn't hold, or tips are off), shown, ended (closed, acted on, or shown enough times).

**Accessibility:** read as one element with its buttons. Reduce Motion is respected (the system's own transitions). It works at every layout class and text size.

**Used in:** the tour after the welcome (Discover, Projects, Printer), the export-only Printer tab, discovery finding nothing (zeroconf, forge-ios#27), the printer doctor's first finding, Create's modes, the Workspace's gestures and first slice. Create's mode carousel and AI control use the spotlight overlay (`app-guides-overlay.md`).
