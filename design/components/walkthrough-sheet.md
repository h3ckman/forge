# Walkthrough sheet

_Status: not built now. forge-ios had a `WalkthroughSheet` driven by shared content ([forge-ios#31](https://github.com/h3ckman/forge-ios/issues/31), [#45](https://github.com/h3ckman/forge-ios/issues/45)); it went with that content in [forge-ios#223](https://github.com/h3ckman/forge-ios/issues/223), and the welcome is its own SwiftUI screen. The printer setup walkthrough (D-48) will build to this spec in code. Android later, as a native sheet._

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
- **Choices:** a step that asks a question lists its answers as rows (symbol, title, explanation, detail such as a download size). Picking one runs its app action or opens the app's screen for it inside the sheet; once that works, the choice is recorded and the walkthrough moves on. The current choice shows a check mark, so a reopened walkthrough shows the settings as they are.
- **Explain-only steps** have one button that moves on (`next`).
- **Hero opening:** a first step with `style: hero` is a welcome screen in the platform's own style: the app's icon (the walkthrough's `symbol` where there is none), a large title, the step's `rows` (symbol in the accent colour, a bold title and one secondary line each), the message under them in a smaller size with a **Learn more** link to the step's help, and one prominent button at the bottom (`next`, "Continue"), with a quiet way out under it only if the walkthrough has `finishEarly`. No progress, no Close. It doesn't count in "Step 1 of 4". A walkthrough whose only step is a hero ends when its button is pressed (no summary).
- Steps and choices with a `when` rule appear only while it holds.
- The end lists every step with its choice, done or skipped, under the walkthrough's `outro`, with its `footer` below.

**Layout:** one readable column, up to 600 pt wide, at every layout class. The buttons are standard system buttons at the large size, one per row at the column's full width: the main action (prominent) first, then the others (bordered), then Skip (borderless). Footers, choice explanations and the progress line use footnote and subheadline sizes, never caption.

**Accessibility:** a step's title is a heading. The result of Do it for me is announced. Every control has a text label.

**Presentation of a one-screen welcome:** a full-screen sheet at compact width, a form sheet at regular width (iPad, wide Split View), never chosen by device (D-25). It can't be swiped away; its button closes it. Reopened from Settings, the button reads **Done**.

**Used in:** the first-launch welcome follows the hero opening and its presentation. Next: the printer setup walkthrough (D-48).
