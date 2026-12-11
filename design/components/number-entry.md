# Number entry

_Status: built in forge-ios `ForgeUI` (`NumberEntry`, [forge-ios#25](https://github.com/h3ckman/forge-ios/issues/25)); Android later._

**Purpose:** a number people can type or step, for temperatures, layer heights, and percentages. The platform's own stepper has no field and no unit.

**Anatomy:** a title; then a − button, a number field with its unit, and a + button. The buttons are `size.hitTarget` circles on `color.surfaceSecondary` with symbols in `color.accent`. The field is a `radius.m` well in the numeric type role, with its unit in `color.text.secondary`.

**Behaviour:**
- Type a value, or step it by `step`; holding a button repeats.
- Values stay inside the range and are rounded to the digits shown. The precision is part of each use: 0 for temperatures, 2 for layer heights.
- A button is disabled at its end of the range.
- The keyboard is numeric, with a decimal point only when the precision needs one.

**Sizes:** the title sits on the left and the controls on the right. At accessibility text sizes the title goes above the controls.

**Accessibility:** the field reads its title, value, and unit, and adjusts with the increment and decrement gestures. The buttons are labelled Increase and Decrease.

**Used in:** temperature targets on the Printer tab and numeric settings in the inspector (follow-ups).
