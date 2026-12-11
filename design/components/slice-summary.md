# Slice summary

_Status: built in forge-ios `ForgeUI` (`SliceSummary`, [forge-ios#25](https://github.com/h3ckman/forge-ios/issues/25)); Android later._

**Purpose:** what a slice produced and which slicer made it (D-27: every result names its slicer).

**Anatomy:**
- Figures, each a value in the numeric type role over a label in caption: print time; filament (grams when the density is known, meters otherwise); layers.
- The slicer and version ("OrcaSlicer 2.5.3"), in caption, `color.text.secondary`.
- The engine's warnings, each with a warning symbol, in `color.status.warning`.

**Behaviour:** the figures sit in a row `spacing.xl` apart and stack when the row doesn't fit (a narrow inspector, large text). Times show hours and minutes, or seconds under a minute. Names and versions are not translated.

**States:** with or without filament weight, layers, and warnings. A result older than the plate is marked by its container ("The plate changed since this slice"), not by the component.

**Accessibility:** each figure is one element (label, then value). Times are spoken in full words ("1 hour, 52 minutes").

**Used in:** the Workspace inspector after a slice; Compare's difference table (later).
