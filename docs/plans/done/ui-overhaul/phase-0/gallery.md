# The Gallery: Thingforge's kit, in an app

**Status:** Current for Phase 0: built in Baseline: Gallery and Baseline: themes and patterns; its quick checks are in Baseline: checks, the rest wait for Ship · **Updated:** 2026-12-16 · **Part of:** [Phase 0](../00-phase-0.md) and [D-63](../../../../decisions/D-63-design-systems-live-in-the-repos.md)

**Outcome:** closed with the UI overhaul on 2026-12-24 ([its outcome](https://github.com/h3ckman/forge/issues/212#issuecomment-8021870552)). What this section planned and the overhaul didn't build is tracked in [h3ckman/forge-ios#393](https://github.com/h3ckman/forge-ios/issues/393).

The Gallery is a small app in forge-ios that shows everything Thingforge's screens are built from:
- iOS's own controls, as Apple ships them;
- our components and patterns (the kit, in ForgeUI);
- demo scenes that combine them;
- the foundations: colour, type, symbols, motion.

It's where a session looks before it builds, where Alex reviews the look, and where the tests get their cases. It shows the code that ships, so there's one source of truth.

This spec is detailed on purpose, because it sets the standard. Once the kit and its checks exist, later briefs can say "kit first" and little more.

## How the Gallery works
- **First pass, then build-out.** Each step's review isn't "done". After it, a build-out pass adds more variants, states and entries where the Gallery is thin, until Alex calls the first pass done.
- **It uses itself.** Its own screens are built only from the kit, so it's the first example of every rule. That includes:
  - the tab bar with Search in its own circle;
  - the horizontal menu;
  - search with scopes and tokens;
  - nested sort and filter menus;
  - an inspector;
  - a What's New sheet;
  - a popover tip;
  - empty states.

  If something looks wrong in the Gallery, it's wrong in the kit.
- **No setup.** It needs no printer, account, network or app data: sample data ships inside it. It depends only on ForgeUI and ForgeTokens, so it builds in seconds. It runs in the Simulator and on Alex's iPhone and iPad.
- **Everything is live.** Previews are the real views, not pictures. Buttons press, menus open, sheets present.
- **One list drives it.** Every entry is declared once, in the registry. The Gallery's pages, the snapshot images, the accessibility audits and the UI tests are all generated from that list.

## The shell
- **Tabs:** Browse · Scenes · Foundations · Rules, and Search in its own circle at the trailing end (`Tab(role: .search)`). It's the same shape as Thingforge's own tab bar, so the Gallery shows the shell in use.
- **On iPad,** `.sidebarAdaptable` puts the tabs in a bar at the top that turns into a sidebar. In the sidebar, Browse lists its groups as sections (`TabSection`), so "Menus & pickers" is one tap away.
- **On iPhone,** the bar minimizes as you scroll (`.tabBarMinimizeBehavior(.onScrollDown)`).
- **Settings** opens from a gear in the toolbar, and from the bottom of the sidebar on iPad, as in Thingforge (D-33).
- **Its icon** is a variant of the Thingforge icon, built by forge's `tools/icons/build.py` from the same layers, with Light, Dark and Mono alternates.
- **The environment bar** sits in the tab bar's bottom accessory (`tabViewBottomAccessory`).
  - It's a compact capsule showing the current settings, for example "Dark · Thingforge · Ember · AX2".
  - It moves inline beside the minimized bar, and tapping it opens the Environment sheet.
  - It's the same slot Thingforge uses for print status, so it shows that pattern too.
- **First launch:** a popover tip points at the environment bar: "Change appearance, theme and text size here."

## Browse
- **Title:** a large "Gallery", with a subtitle that counts what's there: "186 entries · 4 drafts" (`navigationSubtitle`).
- **Under the title, the horizontal menu:** All · Native · Components · Patterns · Scenes · Drafts, each with its count. It sticks under the navigation bar as the page scrolls (`safeAreaBar`).
- **Toolbar:** a View menu, nested a few levels on purpose, because it's our nested-menu example. It holds:
  - Sort by: Group, Name, Recently changed, Most used;
  - Show as: Grid, List;
  - Filter: Platform (iPhone, iPad), Status (Settled, Draft, Needs review), Has open issues;
  - Pinned only.
- **Pinned** comes first when anything is pinned: a horizontal shelf of cards.
- **Then one section per group,** each with a header ("Lists & rows · 18") and See All. The groups, used everywhere in the Gallery:
  - Navigation;
  - Lists & rows;
  - Collections & cards;
  - Status & data;
  - Forms & input;
  - Menus & pickers;
  - Presentations;
  - Feedback & teaching;
  - Glass & overlays;
  - Media & capture;
  - Glance.
- **Cards** show:
  - a live, scaled-down render of the entry's default variant on its stage;
  - its name and one line on when to use it;
  - small marks for its layer (Native, Component, Pattern, Scene), its status (settled, draft, needs review) and its checks (snapshots, audit).

  On iPhone there are two columns, or a list with thumbnails. On iPad there's an adaptive grid of three to five columns.
- **Long-press a card** for a context menu with a larger live preview. It offers Pin, Copy Code, Open a Scene That Uses It, and Show Rules.
- **When filters leave nothing,** the empty state says which filters are on and offers Clear Filters.

## Settings
A real Settings screen, built with the settings-form pattern, so it's also that pattern's best example.
- **Appearance:** the Environment sheet's switches. Both read and write the same environment, so they never disagree.
- **App Icon:** a grid of the Gallery's icons, with a check on the current one: Default, Light, Dark and Mono, plus any fun variants. It uses `setAlternateIconName`, and the icons come from forge's icon tool. Thingforge gets the same picker later.
- **Developer,** duplicating the environment where that's handy:
  - animation speed, and Slow;
  - overlays: layout bounds, tap targets under 44 pt, safe areas;
  - right to left, and pseudo-language;
  - Reset Tips and Reset What's New;
  - registry ids on cards;
  - Export Contact Sheets.
- **About:** the version; the registry's counts of entries, variants and states; the rules' version; and the licences.

## Search
- On iPhone, the field sits at the bottom, where iOS 27 puts it for a search tab.
- **Scopes:** All · Native · Kit · Scenes · Rules (`searchScopes`).
- **Tokens** for exact searches, for example `group:`, `status:` and `rule:`. Typing "rule:7" finds everything that follows rule 7 (`searchable(text:tokens:)`).
- **Before you type:** recent searches, and suggestions such as Sheets, Drafts and Glass.
- **Results:** grouped by layer, with the matching words highlighted. No results shows the system's search empty state.

## The entry page
Tapping a card or a result opens its workbench.
- **The stage,** at the top, shows the live entry at real size.
  - Its backdrop switches between Plain, Grouped, Photo, Dark Photo and Busy Texture, because glass has to be judged over real content.
  - It's interactive.
- **Variants,** under the stage, in the horizontal menu. For What's New, for example: One Button · Two Buttons · Steps · Links · Video.
- **States** as tabs (`.pickerStyle(.tabs)`): Full · Empty · Loading · Error · Disabled, whichever the entry has.
- **Controls** (Storybook's "knobs"):
  - On iPad, an inspector on the trailing side (`.inspector`).
  - On iPhone, a Controls sheet at a medium detent. You can keep touching the stage behind it (`presentationBackgroundInteraction`).
  - Each entry has its own controls, such as text length (Short, Long, Stress), item count, Show Image, Show Badge, and its own options.
  - **Size controls,** on every entry where size matters:
    - control size, from mini to extra large;
    - width and height sliders whose range deliberately goes past sensible, to show how the piece breaks;
    - padding and spacing;
    - a Stress preset that breaks it on purpose, and Reset.
- **Toolbar:**
  - Pin.
  - Compare: splits the stage into System beside Thingforge, or Light beside Dark.
  - Replay: plays how the entry appears again.
  - Share: an image of the stage (`ShareLink`).
- **About,** below the stage:
  - When to use it, and when not to.
  - The rules it follows, as chips; tap one to see its text in a popover.
  - Used in: the app screens that use it.
  - Built from: its native parts, for example `List`, `.swipeActions` and `ContentUnavailableView`.
  - Code: the call to use it, with a Copy button.
  - Checks: snapshots, audit, contrast (with the lowest ratio) and hit targets, each with a tick or a warning.
  - History: when it was added and last changed.

## Scenes
- **Big editorial cards,** one per scene, as in the App Store. Each shows a live render, a title, one line, and a chip row of the patterns it uses.
- **Opening one:** the card zooms into the running scene (`matchedTransitionSource`, `.navigationTransition(.zoom)`).
  - The scene runs full screen, with its own navigation and a small floating glass Close button.
  - The environment bar stays.
- **Live sample data:** progress ticks, temperatures drift, and a print finishes. The scenes themselves are listed below.

## Foundations
- **Colour:** every colour role as a swatch in the current theme, appearance and contrast, with its contrast ratio against its usual background. Tap a swatch to see its value in every theme, appearance and contrast.
- **Type:** the text styles at the current size, with a slider to scrub through all twelve sizes, and the **Type lab**:
  - **What changes:**
    - text style;
    - point size, beyond Dynamic Type's steps;
    - weight;
    - width, from condensed to expanded;
    - design: default, rounded, serif or monospaced;
    - leading and tracking;
    - case: upper or small caps;
    - line limit and truncation;
    - alignment;
    - monospaced digits;
    - font family: Apple's system families, and any font we license and bundle.
  - **Where it applies:** everything, or only navigation and page titles, headers, body, captions, buttons or numbers.
  - **Behaviours:** Dynamic Type limits, minimum scale, wrap or truncate, and a Bold Text preview.
  - **Live everywhere:** overrides apply at once to every entry and scene, and a set of them can be saved into a complexion.
- **Spacing and shapes:** our spacing steps. Corners are shown concentric with their containers (`ConcentricRectangle`), never as fixed radii.
- **Symbols:**
  - the symbol language: each meaning, its symbol, its rendering modes and its effect, playing;
  - the full-colour icon tiles;
  - our custom symbols.
- **Motion:**
  - each motion token with a Play button, and its Reduce Motion version;
  - **the printed reveal** ([research](../../../../research/printed-icon.md)): any view drawn bead by bead behind a moving hot end. For the Thingforge icon it uses the icon's own layers: the anvil is printed, the glow follows the nozzle, and the reflection and spark arrive with the strike, ending on the real icon.
    - It's a Pattern entry, with variants Icon · Wordmark · Symbol · Shape · Your Text, and states Playing · Done · Reduced.
    - Its controls are technique, order, progress, duration, layer height, line width, nozzle, perspective, easing, cooling, colours and finale.
- **Haptics:** a button for each haptic we use (on a device).
- **Glass:** regular, clear, tinted and interactive glass over the five backdrops, and glass shapes merging in a container (`GlassEffectContainer`).
- **Art:** the generated art sets for personal touches, by category, with seed and color controls.

## Rules
- **One copy.** The rules page is read from the same Markdown file the repo keeps (forge-ios `docs/conventions/ui.md`, bundled into the app).
- **Grouped by topic:** Structure, Presentation, Content, Colour and glass, Type and symbols, Motion, Accessibility.
- **Each rule shows** its number, title and text, the entries that follow it, and the automated check that covers it, with its last result.

## The Environment sheet
It opens from the environment bar. Everything in it applies live, to every page and every scene.

| Setting | Options |
|---|---|
| Appearance | Light, Dark, Device |
| Theme | System (iOS's defaults), Thingforge |
| Complexion | The candidates, as small preview cards, until one is chosen |
| Text size | A slider through all twelve sizes, with their names |
| Contrast | Standard, Increased |
| Direction | Left to right, Right to left |
| Language (sample text only) | English; Long (German-length); Pseudo (accented and padded); Arabic (right to left) |
| Width (iPad) | Full, Compact, Regular: narrows the stage to test layouts |
| Motion (our animations) | A speed slider, from a quarter speed to twice, with Slow (five times slower, to study a transition) as a preset; and Reduced. It's one `MotionPolicy` in ForgeUI's environment. Our patterns read it, native motion follows the device, and Reduce Motion always wins ([design](../../../../research/printed-icon.md)) |

Reset to Device puts everything back. Reduce Transparency and Bold Text come from the device's Settings, because SwiftUI can't override them inside an app.

## What's New in the Gallery
When the registry has entries added since you last opened it, a What's New sheet (our pattern) lists them. Each is a row with an icon tile and an Open button, and Continue closes the sheet.

## The registry
The registry is the one list. Each entry declares:
- an id, a name, one line, its group, its layer and its status;
- its named variants and states;
- its controls;
- the rules it follows, the native parts it's built from, and the app screens that use it;
- a usage snippet;
- the view, built from the variant, state, controls and environment.

From that list come:
- Browse, Search and the entry pages;
- the snapshot matrix;
- the accessibility audits and UI tests (Baseline: checks).

Accessibility identifiers come from the ids, so tests never need retrofitting.

## Native entries (Baseline: Gallery)
Every iOS 27 control we use, as Apple ships it, with its useful variants. A native entry is never restyled beyond what the theme sets: the tint, the accent and our colour roles. The Theme switch shows each one first as iOS draws it, then themed.

| Group | Entries |
|---|---|
| Navigation | **Tab bar:** four tabs with Search in its own circle; five equal tabs (D-33's option); badges; the bottom accessory, expanded and inline; minimized · **Sidebar and split view:** two and three columns · **Navigation bar:** large and inline titles, subtitle, title menu, search in the bar, scroll edge effects · **Toolbars:** top and bottom, grouped with `ToolbarSpacer`, overflow, keyboard toolbar, minimizing · **Search:** field, tab, scopes, tokens, suggestions |
| Lists & rows | List styles (plain, inset grouped, sidebar); rows with icons, values and badges; swipe actions; selection and edit mode; disclosure groups; section headers and footers |
| Collections & cards | Lazy grids; scrolling shelves with paging and scroll transitions |
| Status & data | Progress (linear and circular, determinate or not); gauges; Swift Charts (line, area, bar) |
| Forms & input | Text fields (prompt, secure, number formats, multi-line, focus); toggles; sliders, with ticks; steppers; date and time pickers; the colour picker; photo and file pickers |
| Menus & pickers | Menus (sections, submenus, pickers inside, primary action, control groups); context menus with previews; pickers (segmented, tabs, menu, inline, wheel, palette, navigation) |
| Presentations | Sheets (detents, drag indicator, background interaction, navigation inside); full-screen cover; inspector; popover, and how it adapts on iPhone; alerts; confirmation dialogs; the share sheet |
| Feedback & teaching | Tips (inline, popover, with actions); `ContentUnavailableView` (search, custom); placeholders (`redacted`); sensory feedback |
| Glass & overlays | Glass button styles; `glassEffect` (regular, clear, tinted, interactive); glass containers and morphing (`glassEffectID`); background extension under bars |
| Media & capture | Image and video placeholders; a camera placeholder for capture |
| Glance | Live Activity (compact, minimal, expanded); widgets (small, medium, large, and extra large for iPad and HomeView, which have to read from across a room; Lock Screen); a Control Center control, all shown as views with sample data |
| iPad | Sidebar, inspector, popovers, keyboard shortcuts and the menu bar, pointer hover effects, window sizes |

## Starter patterns (Baseline: themes and patterns)
Twenty-two families with about 100 variants. Each was chosen because a Thingforge page needs it soon, or every page does. ★ marks Alex's picks. More come with each area, kit first.

1. ★ **What's New and welcome sheets.**
   - **Variants:**
     - one button;
     - two buttons (primary, and Not Now);
     - steps: paged, with a progress row, Back and Next;
     - links: inline Learn More rows that open a page or Safari;
     - features: full-colour icon tiles, each with a title and one line;
     - hero: a symbol animation or a short looping video;
     - hand-off: closes into a popover tip on the feature it introduced.
   - **States:** first launch, after an update.
   - **Used by:** first launch, updates, new features.
2. ★ **Rich rows,** so lists aren't boring. All of them take swipe actions and context menus.
   - **Variants:**
     - top result: large artwork, title, subtitle and a primary button;
     - stat: a big value with its unit and a trend sparkline;
     - progress: title, bar, time left and Pause;
     - media: thumbnail, title and metadata chips;
     - icon tile: a full-colour tile, label, value and chevron, settings style;
     - ranked: a number, artwork and two lines;
     - status: a live badge and detail;
     - expandable: inline detail on tap;
     - card in a list: an inset image card.
   - **Used by:** Library, Printer, Discover, Settings, Search.
3. ★ **The horizontal menu:** secondary navigation under a title.
   - **Variants:**
     - single select: switches the page's content, like the top menus in Health and Fitness;
     - multi-select filters: chips with counts, and All;
     - anchors: jumps through a long page and highlights as you scroll;
     - sticky under the bar (`safeAreaBar`);
     - text only, symbol and text, or with counts.
   - **Native first:** `.pickerStyle(.tabs)` where the options fit; the scrolling chip row where they don't.
   - **Used by:** Library, Discover, Search, printer history, the Gallery itself.
4. ★ **Nested presentations,** each hop with its rule for how it closes:
   1. a page;
   2. a sheet with its own navigation;
   3. a step pushed inside the sheet;
   4. a menu with submenus and a picker inside;
   5. a popover on iPad, a sheet on iPhone;
   6. a confirmation dialog;
   7. an alert.

   The rules cover one sheet at a time, confirming before discarding changes, the keyboard, and detents.
   - **Used by:** printer setup, slicing settings, export.
5. ★ **Nested menus:**
   - sort and filter menus (the Gallery's View menu);
   - menus with pickers inside, inline and as submenus;
   - toolbar menus with a primary action;
   - the title menu (switch printer);
   - a context menu with a preview.
6. **Task sheet:**
   - Close on the left, a centred title, and the check on the right, which stays grey until the form is valid and changed;
   - confirm before discarding;
   - detents, with a form inside.
   - **Used by:** Add Printer, Edit Filament, Rename.
7. **Status hero:** the big live card at the top of a page.
   - It shows the state, a big value (42%), time left, a progress ring or bar, metric chips, and primary and secondary actions.
   - It updates live with `numericText`.
   - **Used by:** Printer, a print's page.
8. **Metric chips and stat tiles:**
   - small rounded tiles with a value, unit, label and trend;
   - a scrolling row of them, or a grid.
   - **Used by:** Printer, a print's summary, slicing results.
9. **Shelves and section headers:**
   - a header with a title, a count and See All;
   - a horizontally scrolling row of cards, with paging;
   - zoom from a card into its page.
   - **Used by:** Discover, Library's home.
10. **Collection browser:**
    - grid and list;
    - the horizontal menu as filters, search, and the sort menu;
    - select mode with a bottom toolbar;
    - context menus with previews;
    - empty results.
    - **Used by:** Library, Discover's search, the Gallery itself.
11. **Settings form:** a grouped form with:
    - full-colour icon tiles;
    - toggles, pickers (inline, menu, navigation) and steppers;
    - number entry with units;
    - a destructive section, and an About row.
    - **Used by:** Settings, printer settings.
12. **Tips:**
    - a popover tip pointing at a control, like the Library Filters tip in Games;
    - an inline tip in a list, and a tip with an action;
    - the rules for when tips appear and in what order.
    - **Used by:** the first run of each tab.
13. **Empty, loading and error,** for any content view:
    - empty, with a call to action;
    - loading, as placeholders (`redacted`);
    - error, with Retry and details;
    - offline, and permission denied.
    - **Used by:** every page.
14. **Floating glass controls** over full-bleed content (a canvas, a camera, a photo):
    - a glass tool palette, and grouped glass buttons;
    - a bottom tool strip;
    - an inspector or a sheet;
    - the editor taking over the bottom from the tab bar.
    - **Used by:** the plate, capture, the model viewer.
15. **Overlays on media:** scrims, vibrant labels, instruction capsules, reticles and dials over imagery. The overlay study picks one treatment each for the camera, the plate and photos.
    - **Used by:** capture, the plate, model pages.
16. **The bottom accessory and live view:** a status capsule in the tab bar's accessory that zooms open into a live page (print status into the live printer).
    - **Used by:** Thingforge's whole shell.
17. **Live camera** (for [cameras from anywhere](../../../camera-monitoring.md)):
    - **a camera tile:** a live view or a refreshing snapshot, the camera's name and source, and a Live mark. It zooms open into the live view.
    - **the live view:** full screen, with the print status on top using the overlay study's treatment (progress, layer, temperatures, time left). It has pinch to zoom, rotation and flip, Snapshot and Share, a camera switcher, and the print controls with their safety rules.
    - **states:** connecting, live, snapshots only, offline, no permission, not available away from home.
    - **the source picker:** cameras grouped as This Printer, Apple Home, On This Network and By Address.
    - **a grid** of cameras, for several printers.
    - **sample source:** a looping clip of a print, and still frames, all ours.
    - **Used by:** Printer, the remote-start preflight, and monitor mode later.
18. **Siri cards and the places around Siri** (for the [Siri AI plan](../../../siri-ai.md)), every one in Light and Dark and at every text size:
    - **print status:** printing (progress ring, layer, time left, temperatures), heating, paused, finished (with a done mark), failed (with the reason), idle and offline. Each comes with or without a camera still, for one printer or several;
    - **confirmations:** pause; resume (it moves the printer); cancel (destructive); preheat (heats, at home only); and each one asking for Face ID away from home;
    - **search results:** one result, three, none. Results are marked for fitting your printer and for their licence;
    - **make a part:** the generator's result: a preview, its size, its settings, and Open on the Plate;
    - **slice result:** time, grams and layers; with warnings; with several plates;
    - **spools:** grams left, colour and material, and a low-stock warning;
    - **camera:** a still marked "taken 3 s ago", or "open Thingforge for the live view" for a camera that can't give stills (HomeKit);
    - **why it failed:** the likely cause, the evidence (a log line, a still), and what to try next;
    - **errors:** printer unreachable; away from home without Tailscale; needs the app; not allowed while the phone is locked;
    - **around Siri:** Spotlight rows for printers, models and projects; the print Live Activity in every state; App Shortcuts; the Control Center pause control.

    Siri's own interface is never redrawn: the cards are shown as Siri would hold them.
    - **Used by:** Siri, Spotlight, Shortcuts, Control Center.
19. **Cards:**
    - **kinds:**
      - a model card: thumbnail, name, source, a fits-your-printer mark;
      - a printer card: state, progress, a camera thumbnail;
      - an editorial card: a big image and headline, which zooms into its page;
      - a stat card;
      - an action card;
      - a media card with an overlay;
      - a glass card over imagery, with controls for the glass (regular, clear, tint) and the image behind it;
      - a card holding a few rows;
      - a summary card, such as a slice summary.
    - **sizes:** compact, regular, large, wide and full-bleed, in iPhone and iPad grids.
    - **states:** loading (placeholders), selected, disabled, error and offline, with long text.
    - **behaviour:** a context menu with a preview, zooming into a page, and pinning.
    - **Used by:** Discover, Library, Printer, Search, and the Gallery's own Browse.
20. **Personal touches** (Alex, 2026-12-15). Things people name, printers first and projects later, can carry an identity, the way Apple's Home app does with homes and rooms:
    - **a color** from a short curated set, and **a symbol** (SF Symbols and ours), picked from a grid like Reminders' list picker;
    - **a hero image:** a photo of your own, or generated art from a category. All the art is our own and generated from a seed, so each printer keeps the same image. The categories:
      - printing: infill patterns such as gyroid, honeycomb and lightning;
      - printer hardware;
      - 3D modeling: wireframes and meshes;
      - fantasy tabletop: dice, map tiles and runes, our own art rather than anyone's brand;
      - plain patterns with a color overlay;
    - **presets:** a few complete looks to start from;
    - **where it shows:**
      - cards use the hero image;
      - status badges, the Live Activity and widgets use the color to tell printers apart;
      - the printer's page shows the hero under glass at the top;
      - nothing overrides the theme's controls or text colors;
    - **optional:** a printer gets a color and art picked from its name, and people can ignore all of it. If we ever let people pick an app-wide accent (the Filament idea, where it follows the loaded filament's color; polish section 02), it's one tint at the root, not a theme engine;
    - **Used by:** printer setup and settings, the Printer tab with several printers, and Library's projects later.
21. **Profile and account,** drawing on Alex's private Design references:
    - signed out, signing in, signed in with an avatar, syncing, and an error;
    - the catalog sites' sign-ins (D-59), and deleting the account;
    - a mock account in the Gallery's Settings.
22. **Guides and tutorials,** at four levels (D-49):
    - **app:** onboarding with branching paths;
    - **page:** an intro card at the top of a page;
    - **overlay:** coach marks, with a dimmed spotlight cut out around a control;
    - **tip:** TipKit's ordered tip groups.
    - **Used by:** first launch, each tab's first run, and new features.

## The scenes (Baseline: themes and patterns)
Demo screens built only from kit pieces, with Thingforge sample data, live and interactive. Each one is also a UI-test flow in Baseline: checks.

1. **Printer dashboard:**
   - the title menu switches printers ("Ender 3 Pro · Printing"), and each printer wears its own color and hero image (personal touches);
   - the status hero: tower.3mf, 42%, 1 h 12 min left;
   - metric chips: nozzle 215 °C, bed 60 °C, speed 100%, fan 80%;
   - a temperature chart that drifts live;
   - Pause, and Stop, which asks to confirm;
   - a camera tile, which zooms into the live camera view;
   - the bottom accessory shows the print on the other tabs.

   After a minute the print finishes, and its symbol effect and haptic play.
2. **Library:**
   - the collection browser with All · Models · Prints · Captures;
   - search, and the View menu;
   - grid and list;
   - a context menu with a preview;
   - select mode, with Share and Delete in the bottom toolbar;
   - an empty search.
3. **Discover:**
   - a hero carousel;
   - shelves with See All;
   - ranked top rows;
   - editorial cards that zoom into a model page.
4. **Model page:**
   - full-bleed media with floating glass controls;
   - actions first: Open on the Plate, Add to Library;
   - metadata chips and the licence row;
   - a collapsed description with More, then the files;
   - scroll edge effects as the title moves into the bar.
5. **Add a printer:** the nested-presentations pattern end to end.
   - the task sheet;
   - discovery rows appearing as printers are "found";
   - a pushed step for the connection;
   - a menu inside the sheet;
   - a confirmation when you discard;
   - the check turning on when the form is valid.
6. **Settings:** the settings form, with icon tiles and every input type.
7. **Plate editor:**
   - a full-screen canvas placeholder;
   - the floating glass tool palette;
   - the inspector on iPad, a sheet on iPhone;
   - the bottom tool strip, with undo and redo;
   - the tab bar giving way.
8. **Capture:**
   - a camera-like backdrop: a looping sample video;
   - the chosen overlay treatment and an instruction capsule;
   - a capture dial filling up.
9. **First launch and What's New:**
   - the welcome, whose hero is the Thingforge icon in the printed reveal;
   - a permission primer;
   - the What's New variants;
   - tips appearing in order.
10. **Ask Siri:** our Siri cards in the order a real conversation would show them:
    1. "How's my print?" gives the status card;
    2. "Pause it" gives the confirmation, then the paused card;
    3. "Find a spool holder" gives results;
    4. "Make a 40 mm hook" gives the generator's result;
    5. "Why did it fail?" gives the explanation.

    The cards sit on a plain stage; nothing of Siri's own interface is copied.

**Sample data** covers printers, models, prints and filaments, made up and ours. Images are our own renders, or our own photos with no personal details: never Apple's assets, and never the reference screenshots.

## Checks generated from the registry
Baseline: Gallery starts these, and Baseline: checks completes them.
- **Snapshots:** every entry, variant and state in a lean matrix (trimmed in Baseline: themes and patterns, [00-phase-0.md](../00-phase-0.md), that step's item 10):
  - iPhone, Light, System theme: each entry's default look, and each other variant and state once;
  - iPhone, Dark, Thingforge: each entry's default look;
  - iPad, Light, Thingforge: only where the entry's layout branches at the regular width, and iPad-only entries.

  `accessibility3`, Increased Contrast, and the full text-size and complexion sweeps are rendered on demand and not committed.
- **Contact sheets** (on demand) are what the visual pass looks at:
  - one image per entry, with all its variants and states;
  - one per complexion, with every pattern;
  - one per text size.
- **Stress:** long and pseudo-localized text, right to left, 0, 1, 3, 50 and 500 items, and missing images.
- **Accessibility audits** (Baseline: checks): `performAccessibilityAudit()` on every entry and scene. It checks contrast, hit regions, labels, Dynamic Type and clipped text.
- **Contrast:** every text and icon colour role against its backgrounds, in every theme, complexion, appearance and contrast. It fails below the rule's ratio.
- **Interaction** (Baseline: checks):
  - a generated UI test opens every entry, steps through its variants and states, and presses what it declares, opening and closing sheets, menus and popovers;
  - each scene runs its flow.
- **The registry itself:**
  - every entry has a rule, a state and an id;
  - every rule it cites exists;
  - every ForgeUI component has an entry.
- **No literals:** a lint fails on a colour, font or spacing literal outside ForgeUI, the camera and the 3D views (the UI overhaul README's done list).

## Built to last: iOS 28 and 29
The kit should mostly keep working on new iOS releases, and only new things should need work. How:
- **Compose, don't redraw.** Use Apple's controls, styles (`.glass`, `.borderedProminent`), semantic colours, text styles, materials and glass (`glassEffect`), and SF Symbols by name. When iOS restyles them, the kit inherits the change.
- **No copied metrics.** Never put Apple's sizes (bar heights, insets, radii) in our tokens; let containers size themselves, and use concentric shapes. Our tokens are only for our own things: the brand, printer states, the heat scale, and the spacing inside our patterns.
- **One accent, everything else iOS's own.** The app sets its AccentColor; text, backgrounds and controls use iOS's own colors, so they follow iOS. Our product colors are named colors in ForgeTokens.
- **One wrapper per moving part.** APIs likely to change sit behind one small modifier of ours, with any `#available` branches inside it. A change in iOS is then a change in one place.
- **Nothing fragile:** no reaching into UIKit's view hierarchy, no private API, no pixel assumptions.
- **Deprecations fail the build** in ForgeUI and the Gallery, so a new SDK's deprecations show up at once.
- **Patterns describe intent, not pixels.** When Apple ships a native version of one of our patterns, its implementation switches to the native one behind the same API, and screens don't change.
- **The yearly pass.** When the iOS 28 beta ships in June, run the Gallery on its simulator. The snapshot differences show everything that changed, in one place. Each one is either:
  - accepted: Apple restyled it, and the references update;
  - fixed: our pattern broke;
  - adopted: a new native control replaces our pattern.

  Most entries should need nothing.
