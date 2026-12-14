# Buttons

_Status: built in forge-ios `ForgeUI` (`actionButton(_:)`, [forge-ios#221](https://github.com/h3ckman/forge-ios/issues/221)); Android later, with Material's filled, tonal and text buttons in the same roles._

**Purpose:** one size and style for each job a button does, so a button looks the same on every screen.

**Rule:** buttons are the platform's own, styled only by role. No custom frames, padding, fills or capsules to change a button's size; the size comes from the platform's control sizes. A button may stretch to the width of its column (`frame(maxWidth: .infinity)` on its label); its height stays the role's.

| Role | What it's for | iOS |
|---|---|---|
| **Primary** | The one thing a page, card, sheet or empty state is for: Slice, Open in Workspace, Choose G-code…, Find a Model, Make It. At most one per group. | `.actionButton(.primary)`: `.borderedProminent` |
| **Secondary** | Any other bordered button: beside a primary one, a card's actions when none leads, a button in a row (Print Again, a site's Sign In), choice chips. | `.actionButton(.secondary)`: `.bordered` |
| **Text** | Other actions under a primary one in an empty state, and links in tips: Set Up a Printer, Learn More, Import a File. | A plain `Button` or `NavigationLink`, no style: the system draws it as text |

**One size:** every bordered button is the size the platform gives a button in an empty state: on iOS `ContentUnavailableView`'s default, which is `.controlSize(.small)` (28 pt high on iPhone at the default text size). Alex chose it on 2026-12-13 ([forge#121](https://github.com/h3ckman/forge/issues/121)) over regular (34 pt) and large (50 pt), comparing the Printer and Library empty states. iOS sets the size on the button, not by inheriting it: `ContentUnavailableView` draws its actions small but pages draw them regular, so a button that took its container's size would differ between an empty state and a page.

**Exceptions, each the platform's own convention:**
- **Walkthrough and welcome sheets** (`walkthrough-sheet.md`): the full-width buttons pinned under the content are large (50 pt), as in Apple's own welcome screens.
- **Over the camera or the plate:** Liquid Glass buttons (`.glass`, `.glassProminent`), sized for the capture screen as Apple's camera does; Create's camera keeps its own.
- **Toolbars** take the toolbar's size.
- **Destructive actions that can't be undone** use the hold-to-confirm button (`hold-to-confirm-button.md`).

**Accessibility:** sizes scale with Dynamic Type; at accessibility sizes buttons that sat side by side stack. Every button keeps a 44 pt hit target (the platform's).

**Used in:** every screen. Empty states: `empty-state.md`. Tips: `tips.md`.
