# Buttons

_Status: built in forge-ios `ForgeUI` (`actionButton(_:)`, [forge-ios#221](https://github.com/h3ckman/forge-ios/issues/221)); Android later, with Material's filled, tonal and text buttons in the same roles._

**Purpose:** one size and style for each job a button does, so a button looks the same on every screen.

**Rule:** buttons are the platform's own, styled only by role. No custom frames, padding, fills or capsules to change a button's size; the size comes from the platform's control sizes. A button may stretch to the width of its column (`frame(maxWidth: .infinity)` on its label); its height stays the role's.

| Role | What it's for | iOS | Height on iPhone (default text size) |
|---|---|---|---|
| **Primary** | The one thing a page, card, sheet or empty state is for: Slice, Open in Workspace, Choose G-code…, Find a Model, Make It. At most one per group. | `.actionButton(.primary)`: `.borderedProminent`, regular size | 34 pt |
| **Secondary** | Another action beside a primary one, or a card's actions when none leads: Preview, Save, Share, Pause, Details. | `.actionButton(.secondary)`: `.bordered`, regular size | 34 pt |
| **Inline** | A button inside a row or beside a line of text: Print Again, Open (a kept plate), Sign In (a site row), choice chips. | `.actionButton(.inline)`: `.bordered`, small size | 28 pt |
| **Text** | Other actions under a primary one in an empty state, and links in tips: Set Up a Printer, Learn More, Import a File. | A plain `Button` or `NavigationLink`, no style: the system draws it as text | the text's line |

**Why regular, not large:** `ContentUnavailableView` draws its buttons small (28 pt), and `.controlSize(.large)` is 50 pt. Empty states used both and looked unrelated; Alex asked for one size between them (2026-12-13, [forge#121](https://github.com/h3ckman/forge/issues/121)), and regular (34 pt) is the platform's size between the two. Setting the size on the button, not inheriting it, is what keeps empty states and pages alike: a container can't shrink or grow them.

**Exceptions, each the platform's own convention:**
- **Walkthrough and welcome sheets** (`walkthrough-sheet.md`): the full-width buttons pinned under the content are large (50 pt), as in Apple's own welcome screens.
- **Over the camera or the plate:** Liquid Glass buttons (`.glass`, `.glassProminent`), sized for the capture screen as Apple's camera does; Create's camera keeps its own.
- **Toolbars** take the toolbar's size.
- **Destructive actions that can't be undone** use the hold-to-confirm button (`hold-to-confirm-button.md`).

**Accessibility:** sizes scale with Dynamic Type; at accessibility sizes buttons that sat side by side stack. Every button keeps a 44 pt hit target (the platform's).

**Used in:** every screen. Empty states: `empty-state.md`. Tips: `tips.md`.
