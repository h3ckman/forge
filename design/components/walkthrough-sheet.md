# Walkthrough sheet

_Status: built in forge-ios `ForgeUI` (`WalkthroughSheet`, [forge-ios#31](https://github.com/h3ckman/forge-ios/issues/31)). Android later, as a native sheet built to this spec._

**Purpose:** a short task in steps, for jobs with choices (D-49). Examples: printer setup (D-48), the first slice, the first scan, calibration prints.

**Anatomy:**
- **Sheet:** medium and large detents on phones, a form sheet on wider windows. A Close button.
- **Progress:** a bar and "Step 2 of 4".
- **Step:** its title (title role), its explanation (body), and its status ("Done", or "That didn't work…" in `status.warning`).
- **Buttons:**
  - **Do it for me** (prominent; only when the step has an app action)
  - **Show me how** (opens the step's help page in the sheet)
  - **Skip** (when the step is skippable)
  - **Next** (once a step is done)
- **End:** every step with done or skipped, and **Finish**.

**Behaviour:**
- A step whose `check` fact is already true shows as done and offers Next.
- **Do it for me** runs the app action and shows progress while it works. On success the step is done. On failure it says so and offers to try again or show how.
- Nothing blocks: Close works at any step. Skipped steps are listed at the end.
- Content comes from an assistant entry in `../app-guides/`.

**Layout:** one readable column, up to 600 pt wide, at every layout class. The buttons sit in a row and stack when the row doesn't fit (narrow windows, large text).

**Accessibility:** a step's title is a heading. The result of Do it for me is announced. Every control has a text label.

**Used in:** no user paths yet. The first is the printer setup assistant (D-48).
