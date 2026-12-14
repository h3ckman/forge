# Tips

_Status: built in forge-ios with TipKit: one `Tip` struct per tip beside its screen, shown with `TipView` or `.popoverTip`, in ForgeUI's `CompactTipViewStyle` ([forge-ios#223](https://github.com/h3ckman/forge-ios/issues/223)). Android later, as a Forge component built to this spec._

**Purpose:** a one-line hint at the moment it helps, then gone (D-49). It never blocks a task.

**Anatomy:** a compact card of a few lines: an optional symbol (in `color.accent`), a short title (subheadline, semibold), an optional message (footnote, secondary), up to two buttons as small links under the text (the **text** role in `buttons.md`), and a close button, on `color.surface` with `radius.l`. Never a large card: the tip sits beside or over the thing it explains and must leave it in view.

**One style:** every tip, inline or popover, on every screen, is drawn this way. No screen draws a tip card of its own or restyles one; a message that appears on two screens is one tip shown in both places (the sign-in card on Discover and Search is `discover.signIn`).

**Placement:**
- **Inline:** a card in the flow of a screen, beside or after the control it is about, so the control stays where it was (the first-slice tip sits under Preview and Export, not above them).
- **Popover:** anchored to a control, with an arrow.
The screen chooses which; the content doesn't.

**Behaviour:**
- A tip is eligible when its rule holds. Rules live with the tip in the app's code (on iOS, TipKit parameters and events) and are evaluated on the device.
- An eligible tip stays until the person ends it: closing it or using a button ends it. An inline tip has no display count: the screen draws it again each time it comes back into view (scrolled back, the tab reopened), and each time counts, so a count would end it before it's read (forge-ios#229). A popover may say how many times it shows.
- **Doing what it says ends it too.** The app ends a tip as soon as the person does what the tip explains (orbiting or selecting on the plate ends the gestures tip; opening the preview or the export ends the first-slice tip), so a tip never stays up, or comes back, after it has been acted on. On iOS: `invalidate(reason: .actionPerformed)`.
- Buttons open a help page or do something in the app; the screen showing the tip handles them.
- Settings › **Show tips** hides every tip; **Reset tips** shows them again from the start. Help pages stay.
- On iOS, TipKit handles display, frequency, and persistence, and Forge sets the style (`CompactTipViewStyle`: the compact card above).

**States:** hidden (its rule doesn't hold, or tips are off), shown, ended (closed, used, or acted on; a popover also after its display count).

**Accessibility:** read as one element with its buttons. Reduce Motion is respected (the system's own transitions). It works at every layout class and text size.

**Used in:** the tour after the welcome (Discover, Printer), the printer doctor's first finding, Create's goals, the Workspace's gestures and first slice, and signing in to sites in Discover and Search.
