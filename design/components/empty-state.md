# Empty state

_Status: built in forge-ios with the system's `ContentUnavailableView` and `actionButton(.primary)` ([forge-ios#221](https://github.com/h3ckman/forge-ios/issues/221)); Android later, as a centred column with Material's buttons._

**Purpose:** say why a screen or pane has nothing in it, and offer the way to fill it.

**Anatomy:** the platform's empty-state view, centred in the space it fills:
- a symbol and a short title ("No printer", "Nothing on the plate");
- one or two sentences of description;
- **actions**, when there is something to do: one **primary** button (`buttons.md`), then any others as **text** buttons under it. Never two filled or bordered buttons. Search results that found nothing use the platform's search variant ("No results for …"), with no actions.

**Behaviour:** the primary action is the most likely way out (Choose G-code… on Printer, Find a Model in Library, Add Model… on the plate). The others are alternatives (Set Up a Printer, Import a File, Learn More). A loading state may show a progress indicator in place of the symbol.

**Sizes:** the same at every layout class: the primary button at the app's one button size (`buttons.md`), the platform's own size for an empty state's actions. Over a canvas (the empty plate) the empty state sits on a material panel so the bed's lines don't run through the text.

**Accessibility:** the system's reading order: title, description, then the actions. At accessibility text sizes it scrolls rather than clips.

**Used in:** Library (empty, can't read the folder, an empty folder), Printer (no printer), the plate (nothing on the plate), Create (a model that couldn't be built, no suggestion), kept plates, logs, problem reports, Search and Library searches with no results.
