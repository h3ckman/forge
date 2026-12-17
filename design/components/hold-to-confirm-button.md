# Hold-to-confirm button

_Status: built in forge-ios `ForgeUI` (`HoldToConfirmButton`, [forge-ios#25](https://github.com/h3ckman/forge-ios/issues/25)); Android later._

**Purpose:** acting on something that can't be undone, without a stray tap and without a dialog in the way.

**Anatomy:**
- **Bar:** a capsule with a symbol and a title, the tint at 15 % behind it. While held, a solid `color.accentFill` fills from the leading edge, and the text under the fill turns `color.onAccent` (white).
- **Ring:** a symbol with a ring that closes while held, for toolbars.

**Behaviour:**
- Acts only after a hold of `motion.duration.holdToConfirm` (1 s).
- Letting go early cancels, and the fill runs back in `motion.duration.quick`.
- A heavy haptic marks the moment it acts.
- The fill is feedback, not decoration, so it stays with Reduce Motion.

**States:** idle, holding (fill from 0 to 1), fired, disabled (40 % opacity, no gesture, no action). The destructive role tints it with `color.status.critical`; otherwise it uses `color.accent`.

**Rules:**
- Only for actions that can't be undone.
- The emergency stop uses the ring, only where the stop is immediate (D-39 `EmergencyStopping`), and never in widgets or the Live Activity (D-17).

**Accessibility:** the screen reader gets a named action with the button's title (a deliberate choice, like the hold), and a hint saying to press and hold.

**Used in:** the Printer tab's emergency stop.
