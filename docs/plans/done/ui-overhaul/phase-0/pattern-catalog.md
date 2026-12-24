# Thingforge pattern catalog, from the iOS 27 survey

**Status:** draft input for Baseline: themes and patterns · **Made:** 2026-12-14 · **Sources:** 385 screenshot notes (`refs-batch-a…c.tsv`, `refs2-batch-0…6.tsv`); the Health, Fitness and inspiration notes; the first cut in `00-phase-0.md`.

**Outcome:** closed with the UI overhaul on 2026-12-24 ([its outcome](https://github.com/h3ckman/forge/issues/212#issuecomment-8021870552)). What this section planned and the overhaul didn't build is tracked in [h3ckman/forge-ios#393](https://github.com/h3ckman/forge-ios/issues/393).

How to read it:
- `0291` means the file `IMG_0291.PNG` (one file is `IMG_0582.jpg`).
- ★ = Thingforge needs it soon; "later" = keep it for later.
- *(new)* = not in the plan's first cut, its "From your references so far" notes, its overlay lists or its Motion section.
- Native recipes are best guesses against the iOS 26/27 SDK. Check each one when the pattern is built.

**The survey:** 385 shots from 33 apps, iPhone only, all Dark Mode. Health 49, Settings 35, Pages 28, Weather 24, Home 24, Notes 17, News 16, Reminders 14, Shortcuts 14, Fitness 13, Support 12, Files 11, Journal 11, Find My 10, Maps 9, Photos 9, Books 9, Music 7, TestFlight 7, Safari 7, Preview 6, Calendar 6, Stocks 6, and 2–5 each from TV, Keynote, Translate, Clips, Camera, Voice Memos, Passwords, App Store, Magnifier and Mail. The 13 shots tagged "light" are light documents inside dark chrome (Pages, Files Quick Look), not Light Mode.

## 1 · Navigation paradigms

| Paradigm | What it is | Apps (e.g.) | Native build (best guess) | Thingforge |
|---|---|---|---|---|
| Floating glass tab bar | A capsule of 3–5 tabs over the content; the selected tab sits in a pill; content scrolls under it | Health, Fitness, News, Books, Files, Home, Support (0343, 0533, 0413) | `TabView` with `Tab`; no styling | The app shell ★ |
| Search split off | Search is its own glass circle beside the tab capsule | Photos, TV, News, Books (0298, 0391, 0543, 0557) | `Tab(role: .search)` | Search leaves the five-tab capsule ★ |
| Minimized, with accessory | On scroll the bar shrinks to a current-tab circle, the accessory and a Search circle. News stacks its mini player above the full bar instead | Music, News (0276, 0280, 0535) | `.tabBarMinimizeBehavior(.onScrollDown)` + `.tabViewBottomAccessory`; read `tabViewBottomAccessoryPlacement` for the compact form | The print-status accessory ★ |
| Tinted by content | The glass takes the colour of what scrolls beneath; the selected pill can pick up a tint | Health, News, Books, Fitness, Find My (0364, 0386, 0543, 0552, 0569) | Automatic. Check contrast; never fight it | Free; test it over renders and the webcam |
| Tab bar inside a sheet or card | The tab capsule lives inside a glass sheet over a map, or inside a document card that drags up to full screen | Find My, Preview, Pages (0587, 0595, 0262, 0266, 0443) | A detent sheet hosting the `TabView`; `DocumentGroupLaunchScene` for document apps | Later: a library sheet over the plate |
| No bar, floating controls | No bar background: glass circles and capsules float and the content runs to the top edge | Music, News article, Photos viewer, Books reader, Weather (0276, 0536, 0293, 0553, 0519) | Toolbar items (`ToolbarItemGroup`, `ToolbarSpacer`) with iOS 26's default glass; `.scrollEdgeEffectStyle` | Model detail, the live printer view ★ |
| Pinned chip row | Horizontal chips under the title filter the page or switch it | Maps, Pages, Shortcuts, News, Home; the Health and Fitness notes (0291, 0439, 0474, 0533, 0627) | A horizontal `ScrollView` of glass buttons in `.safeAreaBar(edge: .top)` | Discover sections, Library filters, Create modes ★ |
| Top segmented capsule | A segmented capsule at the top switches whole pages | Safari, Books, Journal, Translate, Screen Time (0617, 0554, 0496, 0507, 0321) | `Picker` with `.segmented` in `ToolbarItem(placement: .principal)` or a `safeAreaBar` | Library: Models or Prints; Printer: Status or Camera ★ |
| Editor replaces the tab bar | Editing hides the tabs; a mode strip, a tool palette or a tray takes the bottom | Photos, Notes, Pages, Shortcuts, Keynote, Journal (0292, 0404, 0444, 0477, 0469, 0499) | A push or `fullScreenCover` with `.toolbar(.hidden, for: .tabBar)`; bottom-bar and keyboard toolbars | The plate, generators, Measure ★ |
| Full-screen canvas, floating chrome | A map, camera or viewer fills the screen; glass controls sit at the edges; a detent sheet holds the content | Maps, Find My, Weather map, Camera, Magnifier, Home camera (0283, 0587, 0526, 0270, 0624, 0636) | The canvas + controls in a `GlassEffectContainer` + `.sheet` with `presentationDetents` and `.presentationBackgroundInteraction` | The plate, scanning, the webcam ★ |
| Navigation inside a sheet | A task pushes pages inside its sheet; a back circle replaces the X or sits beside it | Calendar, Books, Fitness, Health, App Store (0304, 0551, 0576, 0369, 0579) | `NavigationStack` inside `.sheet` | Printer setup, slicing settings ★ |
| Settings drill-down | Large-title root, centred inline titles below, inset grouped cards; the same chart card repeats at each level | Settings, Screen Time (0273, 0320–0324) | `NavigationStack` + `List` with `.insetGrouped` | App and printer settings ★ |
| Tab-less list app | No tab bar: a bottom search capsule and a glass action circle | Notes, Passwords, TestFlight, Mail (0397, 0489, 0599, 0282) | `.searchable` with `DefaultToolbarItem(kind: .search, placement: .bottomBar)` + a bottom `ToolbarItem` | Long pickers such as filaments and profiles (later) |
| Floating add button | One accent circle, bottom right or centred, for the main create action | Reminders, Journal, Shortcuts, Voice Memos (0425, 0494, 0472, 0486) | A bottom `ToolbarItem` with `.buttonStyle(.glassProminent)` | Sparingly; none on tab roots (later) |
| Paged peers with a dots capsule | Swipe between peers; at the bottom a glass trio: map circle, page dots, list circle | Weather (0509, 0519) | `TabView` with `.tabViewStyle(.page)` and its own indicator in the bottom bar | Several printers on the Printer tab (later) |

**For Thingforge:** the five tabs stay in a floating capsule with Search split off; the print accessory minimizes with the bar; detail pages float their controls with no bar; editors (the plate, Measure) take over the bottom; printer setup and settings are sheets with their own navigation.

## 2 · Pattern catalog

### 2.1 Navigation and filtering (14)

| Pattern | What it is | Seen in (e.g.) | Native recipe | Thingforge use | Pri |
|---|---|---|---|---|---|
| Search tab, split | Search as its own circle with its own landing page | Photos, TV, News (0298, 0391, 0543) | `Tab(role: .search)` | Search tab | ★ |
| Minimized bar + accessory | See §1 | Music, News (0276, 0535) | `tabBarMinimizeBehavior`, `tabViewBottomAccessory` | Print status | ★ |
| Toolbar cluster *(new)* | 2–3 actions in one glass capsule; other actions in their own circles | Reminders, Home, Preview, Music, Stocks (0425, 0627, 0262, 0275, 0559) | `ToolbarItemGroup` split by `ToolbarSpacer(.fixed)` | Library (sort, select, more); Printer (camera, more) | ★ |
| Title menu *(new)* | A title with a chevron opens a menu or switcher | Shortcuts, Files, Home, News, Translate (0478, 0420, 0637, 0544, 0508) | `.toolbarTitleMenu { }` | Printer switcher; renaming a project on the plate | ★ |
| Status subtitle *(new)* | A live line under the large title | Mail, Photos, Notes, Stocks, Home (0282, 0300, 0397, 0559, 0627) | `.navigationSubtitle()` | "Printing · 42%", "12 models" | ★ |
| Chip row, text | Capsules, the selected one filled, running off the edge; icon chips can sit above label chips | News, Pages, Shortcuts (0533, 0439, 0458, 0474) | `.glass` / `.glassProminent` buttons in a horizontal `ScrollView` | Discover sections; Create generators | ★ |
| Chip row, filters | Icon, toggle, menu and sort chips | Maps (0291) | `Button`, `Toggle(.button)`, `Menu` | Discover and Library filters | ★ |
| Chip row, status | Icon (or mini chart) and a two-line label; opens a category | Home (0627); Health notes | Glass buttons with `Gauge` or symbols | Nozzle, bed, fan, job | ★ |
| Chip to token | A tapped chip becomes a token in the search field | Shortcuts, Notes (0474–0475, 0399–0402) | `.searchable(text:tokens:)` | Search by material or printer | ★ |
| Segmented page switcher | A segmented capsule swaps pages; icons or labels | Safari, Books, Journal (0617, 0554, 0496) | `Picker(.segmented)` in the toolbar | Library: Models or Prints | ★ |
| Time-range picker *(new)* | D/W/M/6M/Y segments; Stocks uses text chips with a capsule | Health, Screen Time, Stocks (0348, 0375, 0321, 0563) | `Picker(.segmented)`; the chart rescales | Print and temperature history | ★ |
| Layout, sort and filter menu | One button: Icons/List, sort with a direction subtitle, filters, submenus *(new: view-as)* | Preview, Files, Photos, Notes (0263, 0414, 0298, 0398) | `Menu` with inline `Picker`s | Library grid or list, sort, filter | ★ |
| Section header | Title with › for See All, a trailing text action, or a collapse chevron *(new: collapse)* | Maps, Books, Screen Time, Mail, Safari (0289, 0549, 0321, 0282, 0622) | `Section` header; `Section(isExpanded:)` | Discover shelves; Library folders | ★ |
| Bottom search, search landing | Bottom capsule for long lists, riding the keyboard with a close circle; search tabs put the field under the title, then category tiles, suggestions with bold matches, results grouped with counts *(new: landing, results)* | Settings, Notes, Passwords, News, Books, TV (0337, 0399, 0400, 0489, 0543, 0557, 0395) | `.searchable`, `.searchSuggestions`, `.searchToolbarBehavior(.minimize)` | Library lists; the Search tab | ★ |

### 2.2 Heroes and feeds (12)

| Pattern | What it is | Seen in (e.g.) | Native recipe | Thingforge use | Pri |
|---|---|---|---|---|---|
| Hero carousel | Paged full-bleed hero: badge, title, metadata, white main capsule + glass +, a longer active dot | TV, Health (0393, 0385) | Paged `ScrollView`, `.viewAligned`, `.scrollPosition` | Discover featured models | ★ |
| Shelf | Peeking card carousel, optional … capsule on the art; 2–3-row grid variant | News, TV, Books, Maps, Pages (0534, 0391, 0549, 0289, 0439) | `LazyHStack` / `LazyHGrid` | Discover; Create templates | ★ |
| Colour-wash header *(new)* | A gradient from category, artwork or app colour behind the title, fading to black | Health, Music, Pages, TestFlight, Home (0387, 0280, 0443, 0600, 0646) | Top `LinearGradient` / `MeshGradient` background | Printer header by state; model detail by render | ★ |
| Media detail header *(new)* | Art, centred title and metadata, an action row (circle, white main capsule, circle), blurb with MORE | Music, TestFlight (0275, 0280, 0600) | Stack + glass buttons + `lineLimit` | Model detail: Print, Slice, Save | ★ |
| Info strip *(new)* | Three label/value columns split by dividers | TestFlight, Stocks, Health (0600, 0563, 0352) | `Grid` + `Divider` | Size, layers, time, filament | ★ |
| Continue card | The last item, with cover, text and status | Books (0549) | Card in the feed | Continue the last plate or print | ★ |
| Count tiles *(new)* | Two-column tiles: coloured icon, count, label | Reminders, Passwords (0425, 0489) | `LazyVGrid` of buttons | Library collections (All, Printed, Scans, Generated) | ★ |
| Category tiles *(new)* | Bold gradient tiles with 3D object art | News, Shortcuts (0543, 0472) | `LazyVGrid` | Search and Discover categories | later |
| Mosaic card *(new)* | Photo and map mosaic with a +N tile; 1-up or 2-up by count | Journal (0494, 0497) | `Grid` of images | Project card with renders and print photos | later |
| Sticky compact hero *(new)* | The key value stays pinned, small, while detail scrolls under it | Weather (0520) | `.safeAreaBar(edge: .top)` | Printer: progress and temperatures stay visible | ★ |
| Page header *(new)* | Icon, title, description, Learn more; a card or centred; can hold the master toggle | Settings, Health, Home (0307, 0315, 0347, 0326, 0630) | First `Section` with a custom view | Printer and feature settings | ★ |
| Editorial cards | Illustrated cards, dismissible promos, app-colour banners | Home, Health, Pages (0645, 0386, 0355, 0439) | Cards with `.navigationTransition(.zoom)` | Discover stories; Create ideas | later |

### 2.3 Status, stats and charts (13)

| Pattern | What it is | Seen in (e.g.) | Native recipe | Thingforge use | Pri |
|---|---|---|---|---|---|
| Stat card | Caption, big number, delta, bars, dashed average, right axis, closing row, "Updated" footer | Screen Time, Health (0320, 0323, 0348) | Swift Charts `BarMark` + `RuleMark` | Print history | ★ |
| Metric summary card | Icon + title, date + chevron, big value, mini chart or ring | Health, Fitness (0346, 0387, 0566) | Card + `Chart` / `Gauge` | Printer stats, filament used | ★ |
| Status headline | A state word with a check or info button above the chart | Health (0364, 0375) | HeroMetric headline | "Heating", "Printing fine" | ★ |
| Live line chart *(new)* | Line with a dashed target; dashed past, solid forecast; now marker | Weather, Stocks (0532, 0524, 0563) | `LineMark` + `RuleMark` | Nozzle and bed temperature trace | ★ |
| Chart scrubbing *(new)* | Dragging shows a rule, dots and callout values | Health, Weather (0349, 0524) | `.chartXSelection(value:)` | Temperature and history charts | ★ |
| Highlight card | Coloured title, sentence, two-stat comparison, chart; bars dim when a goal is missed | Health (0349, 0352, 0378) | `BarMark`, conditional style | Weekly print summary | later |
| Range bars *(new)* | Low–high bars with a current dot; a band around a line | Weather, Health (0509, 0523, 0375) | `RectangleMark`, `AreaMark(yStart:yEnd:)` | Temperature stability per print | later |
| Gauge tiles | Dial, compass, gradient scale with a marker *(new: scale)* | Weather (0519, 0520, 0525) | `Gauge` `.accessoryCircular` / `.accessoryLinear` with a `Gradient` tint | Temperature on the heat scale | ★ |
| Capacity bar *(new)* | Segmented used/free bar with legend dots; inline bar in a row | Settings (0337, 0311) | Custom fills or `ProgressView` | Spool left, Pi storage | later |
| Status dot line *(new)* | Green or grey dot and a short status | Health, Settings (0368, 0314) | `Label` + `Circle` | Printer online, Klipper ready | ★ |
| Control tiles *(new)* | Tiles flip to a light fill when on; a large tile for a thermostat | Home (0627, 0643) | `Toggle` with a button-like style | Fan, light, heaters, motors | ★ |
| Camera snapshot tile *(new)* | A live thumbnail with an age stamp | Home (0627) | Frame image + caption | Webcam tile on Printer | ★ |
| Live card footer *(new)* | A card's duration turns into progress and time left; the header button reads "Playing" | News (0535) | State-driven card content | A model card while it prints | ★ |

### 2.4 Cards and rows (13)

| Pattern | What it is | Seen in (e.g.) | Native recipe | Thingforge use | Pri |
|---|---|---|---|---|---|
| Icon-tile row | Icon tile, title, value, chevron; bare tinted glyphs in content lists | Settings, Focus, Mail (0320, 0335, 0325, 0282) | `Label` in `List` | Settings, Library | ★ |
| Row with trailing action *(new)* | Install, View, Open, price, + or ✓, or a text button ("Test", "Enable") | TestFlight, Safari, Books, Stocks, Settings (0599, 0621, 0557, 0562, 0319) | Small capsule `.bordered` button | Download, Print, Connect | ★ |
| Row with … menu *(new)* | A trailing more button opens the row's menu | Music, Maps, TV (0275, 0289, 0395) | `Menu` with an `ellipsis` label | Library rows and tiles | ★ |
| Action row | Tinted text row, no chevron, often with a status footer | Settings, Fitness, Home (0315, 0567, 0629) | `Button` in a `Section` | "Connect a Printer", "Test" | ★ |
| Destructive row *(new)* | Red, centred, alone in its card | TestFlight (0604) | `Button(role: .destructive)` in its own `Section` | Remove printer, delete project | ★ |
| Info rows *(new)* | Read-only label/value, no chevron | Settings, Files, TestFlight (0317, 0336, 0419, 0604) | `LabeledContent` | Firmware, Klipper version, file facts | ★ |
| Link-out row | ↗ instead of a chevron when the row leaves the app | Settings, Weather (0318, 0339, 0525) | `Link` with `arrow.up.right` | Open Fluidd | ★ |
| Device row *(new)* | Product image, name, grey status, accent call-to-action line | Settings (0316, 0338) | Row with an image | Printer with its picture and "Update Klipper" | ★ |
| Companion-app card *(new)* | Big app icon, title, description, full-width grey Open button | Settings, Home (0339, 0635) | Card + `.glass` button | The Fluidd card | ★ |
| Choice and picture cards | Radio cards with title and description; illustrated options with checks below *(new: picture)* | Health, Pages, Settings (0358, 0452, 0333) | Custom `Picker` style | Support type, infill pattern, seam | ★ |
| Numbered step cards *(new)* | Number badge, title, body; revealed one by one | Health (0360, 0361) | `ForEach` with staggered transitions | Levelling steps, how to scan | ★ |
| Feature row | Tinted glyph, bold title, grey body | What's New screens (0396, 0424, 0564) | `Label` with a body | What's New, intros | ★ |
| Split cell | Two halves, each its own target | Focus (0326) | `HStack` of two buttons | Printer: Nozzle and Bed | later |

### 2.5 Lists, selection and editing (6)

| Pattern | What it is | Seen in (e.g.) | Native recipe | Thingforge use | Pri |
|---|---|---|---|---|---|
| Select mode *(new)* | Select capsule; leading circles; title becomes "2 Selected"; bottom action circles enable with a selection | Notes, Photos, Voice Memos (0411, 0412, 0298, 0486) | `List(selection:)`, `EditMode`, bottom toolbar | Library: delete, move, queue | ★ |
| Edit, reorder, pin *(new)* | Minus and drag handles; Edit becomes a check; rows compact; fixed rows pinned or greyed | Weather, News, Health, Magnifier, Music queue (0513, 0541, 0354, 0625, 0277) | `.onMove`, `.onDelete`, `.moveDisabled` | Print queue; pinned Printer tiles | ★ |
| Context menu with lift | Long press lifts the row; quick-action row on top | Files (0416) | `.contextMenu(menuItems:preview:)` | Model tiles | ★ |
| Inline row expansion *(new)* | A selected row grows into a card with actions | Find My, Voice Memos (0590, 0486) | Expanding row with `withAnimation` | Printer list: Pause, Stop | later |
| Outline list *(new)* | Indented hierarchy with trailing values | Books, Files (0555, 0421) | `OutlineGroup`, `DisclosureGroup` | Plates, objects, parts | later |
| Multi-pick list *(new)* | Grouped rows with trailing empty circles | Home (0650) | `List(selection:)` with a `Set` | Choose objects or plates to print | later |

### 2.6 Forms and input (12)

| Pattern | What it is | Seen in (e.g.) | Native recipe | Thingforge use | Pri |
|---|---|---|---|---|---|
| Form sheet | X, centred title, check that stays grey until valid | Calendar, Health, Passwords, Home (0301, 0351, 0491, 0632) | `Button(role: .close)`, `Button(role: .confirm)` + `.disabled` | Add printer, edit profile | ★ |
| Capsule value buttons | Date, time and values as capsules inside rows | Calendar, Health (0301, 0359, 0363) | Compact `DatePicker`, menu `Picker` | Schedule a print | ★ |
| Inline expanding picker *(new)* | A row opens into a wheel or calendar in place, one at a time; the field's colour marks it | Fitness (0570, 0571) | `DatePicker` `.wheel` / `.graphical` in a disclosure | Long-tail values | later |
| Number entry | Field with a docked keypad, example placeholder; stepper as field + −/+ capsule | Health, Reminders, Pages (0351, 0363, 0429, 0454) | `TextField` `.decimalPad` + `Stepper` | Temperatures, offsets, sizes | ★ |
| Identity editor *(new)* | Live icon preview, centred name field, colour swatches with a ring, glyph grid | Focus, Reminders, Passwords (0330, 0433, 0490) | `TextField` + `LazyVGrid` swatches | Printer, collection and filament identity | ★ |
| Field with trailing action *(new)* | Capsule field with scan or mic inside | Calendar, Maps, Notes (0302, 0287, 0399) | `TextField` + trailing button | Printer address with Scan | ★ |
| Describe composer *(new)* | Prompt field with examples, "Describe a change", AI glow | Shortcuts, Calendar, Pages (0481, 0479, 0302, 0448) | `TextField(axis: .vertical)` on glass | Create › Describe | ★ |
| Toggle reveals options *(new)* | Switching on slides in indented sub-options | Weather (0516) | `if` inside the `Section`, animated | Supports, brim, ironing | ★ |
| Consent gate *(new)* | A check row enables Begin | Health (0373) | `Toggle` + `.disabled` | Opting in to anything leaving the device | ★ |
| Chip cloud *(new)* | Wrapping multi-select capsules; two-column chip grid; tag flow with Add field | Health, Weather, Calendar (0383, 0517, 0305) | Flow `Layout` of toggle buttons | Print outcome (stringing, warping), tags | ★ |
| Slider row *(new)* | Slider inside a list row, tinted | Health, Magnifier (0342, 0624) | `Slider` in `List` | Fan, speed and flow factors | ★ |
| Quick-add composer *(new)* | Card over the keyboard with accessory circles | Reminders (0434) | Keyboard `ToolbarItemGroup` | A note on a print | later |

### 2.7 Pickers and menus (12)

How each kind appears: menus grow out of their button with no dimming (0263, 0275); context menus lift the item and dim the rest (0416); submenus open in place as a raised card over the dimmed parent (0295, 0417); menu pickers in rows show the value with ↕ and open a menu (0264, 0514); long choice lists push a page (0367, 0432); sheets carry pickers that need room (0415).

| Pattern | What it is | Seen in (e.g.) | Native recipe | Thingforge use | Pri |
|---|---|---|---|---|---|
| Menu anatomy | Sections; subtitles on items; disabled items stay; destructive last, red | Music, Reminders, Journal, Photos (0278, 0427, 0503, 0296) | `Menu`, `Section`, `role: .destructive` | Every … menu | ★ |
| Quick-action row *(new)* | 2–3 icon-over-label actions across the top | Music, Photos, Notes, Files (0275, 0294, 0408, 0416) | `ControlGroup` inside `Menu` | Print, Slice, Share | ★ |
| Palette picker in a menu *(new)* | A two-option segmented row heads the menu | Photos (0298) | `Picker` `.palette` | Sort: Added or Printed | ★ |
| Checkmark picker in a menu | Inline single choice; sort shows its direction | Preview, Files, Weather (0263, 0414, 0511) | Inline `Picker` in `Menu` | Units, sort | ★ |
| Cascading submenu | Child card over the dimmed parent; header repeats the parent, chevron down | Photos, Files, Pages (0295, 0417, 0446) | Nested `Menu` | Printer actions › Macros | ★ |
| Menu picker row *(new)* | Value with ↕ in a form row | Preview, Calendar, Weather (0264, 0301, 0514) | `Picker` `.menu` | Slicing presets, materials | ★ |
| Choice list *(new)* | Checkmark list inline in a form, or pushed with a footer | Maps, Weather, Health, Print (0288, 0514, 0367, 0432) | `Picker` `.inline` / `.navigationLink` | Printer model, nozzle size | ★ |
| Chip menu | A chip with icon and chevron switches the metric | Weather, Maps (0531, 0291) | `Menu` with a chip label | Chart metric | ★ |
| Switcher menu *(new)* | Rows with images or live thumbnails and a check; Add and Settings below | TV, Home (0392, 0637) | `Menu` with `Picker` + actions | Printer and webcam switcher | ★ |
| Document menu *(new)* | Header with thumbnail, name, type and share; then file actions | Pages, Files (0445, 0422) | `.navigationDocument` + `.toolbarTitleMenu` | Plate › project menu: rename, export | ★ |
| Edit menu | Horizontal glass callout: Delete, Select, more | Notes (0407) | `.contextMenu` / edit menu | Object actions on the plate | later |
| Device picker | Capsule rows; the selected fill doubles as its level | Music AirPlay (0279) | Custom rows | Choose a printer or connection | ★ |

### 2.8 Sheets and presentations (9)

| Pattern | What it is | Seen in (e.g.) | Native recipe | Thingforge use | Pri |
|---|---|---|---|---|---|
| Sheet top bar *(new as one kit)* | Task: X leading, centred title, check trailing. Browse: large leading title, X trailing. Pushed: back circle (+ X). Multi-step: text Next or Send trailing | Maps, Calendar, Books, Home (0287, 0285, 0301, 0551, 0649) | Toolbar placements + close/confirm roles | Every sheet | ★ |
| Detent sheet over a canvas | Medium detent floats inset in tinted glass; large goes full width; can't be dismissed when persistent | Maps, Find My, Stocks, Shortcuts (0291, 0587, 0559, 0482) | `presentationDetents`, `.presentationBackgroundInteraction`, `.interactiveDismissDisabled` | Plate settings and objects | ★ |
| Floating card sheet *(new)* | Small card inset from the edges over a dimmed screen | Journal, Home, Find My (0500, 0639, 0593) | `.presentationDetents([.height(…)])` | "Printer found", quick prompts | ★ |
| Stacked sheets | The lower sheet scales back, its edge showing | Maps, Calendar, Health, Support (0287, 0305, 0377, 0614) | A sheet from a sheet | Setup help over setup | ★ |
| Full-screen cover *(new)* | Black, glass X only, hero, one button | Camera, Health (0272, 0356) | `.fullScreenCover` | Capture, first launch | ★ |
| Info card from a row *(new)* | Card rises from a row's info button; list dims; Pin and Add pair | Shortcuts (0476, 0484) | Small-detent sheet + `.navigationTransition(.zoom)` | Generator or setting details | ★ |
| Metric detail sheet *(new)* | Close leading, centred icon + title, big value, chart on a raised surface, rows | Weather, Health (0521, 0522, 0376) | `.sheet` with a `Chart` | Tap a temperature tile | ★ |
| Help article sheet *(new)* | Eyebrow + title + article rows; reader with a bottom back/forward pill and share; coloured header that collapses | Support, Home (0613, 0614, 0646, 0647) | `NavigationStack` in a sheet | In-app help, getting started | ★ |
| Share sheet | Floating inset glass panel with a header | Notes, Files, News (0409, 0418, 0539) | `ShareLink` | Share a model or G-code | later |

### 2.9 Flows (11, detail in §3)

| Pattern | Seen in (e.g.) | Thingforge use | Pri |
|---|---|---|---|
| What's New sheet | Notes, Reminders, Pages, Shortcuts (0396, 0424, 0438, 0471) | What's New | ★ |
| Welcome + privacy *(new)* | Fitness, Keynote, Support (0564–0565, 0466, 0605) | First launch | ★ |
| In-tab first-use intro *(new)* | Fitness (0568, 0572) | Printer and Create first visits | ★ |
| Setup wizard, Next at the bottom *(new)* | Health BP log (0356–0362) | Printer setup | ★ |
| Picker steps, Next at the top *(new)* | Home automation (0648–0650), Focus (0327–0331) | Slicing and Create choices | ★ |
| Permission primer + system alert | Clips, Support (0581–0583, 0606) | Camera, local network, notifications | ★ |
| Scan-to-add discovery *(new)* | Home, Find My, Print (0639–0642, 0593, 0430) | Connecting a printer | ★ |
| Builder | Shortcuts (0474–0477) | Create steps, the plate | ★ |
| Log entry / questionnaire *(new)* | Health (0373–0374, 0381–0384) | Logging a print's result | later |
| Plan picker / paywall *(new)* | Pages (0451, 0452) | Only if D-38 calls for one | later |
| Code entry *(new)* | App Store (0577, 0578), Home (0642) | Moonraker API key | later |

### 2.10 Overlays and media controls (11)

| Pattern | What it is | Seen in (e.g.) | Native recipe | Thingforge use | Pri |
|---|---|---|---|---|---|
| Capture overlay | Shutter, mode capsule, zoom stops, last capture, labelled circles (Ask, Search) | Camera, Magnifier (0270, 0271, 0624) | Native camera + glass controls | Create › Scan | ★ |
| Controls drawer | Swipe-up glass grid of captioned toggles | Camera (0269) | Sheet with detents | Capture settings | ★ |
| Hint pill | Short instruction over the preview | Translate, Clips (0506, 0584) | Glass `Text` capsule | Coaching | ★ |
| Live camera viewer *(new)* | Title menu for the camera, LIVE pill, thumbnail timeline, corner circles | Home (0636, 0637) | Player view + glass toolbar | Printer webcam, timelapse | ★ |
| One-up viewer *(new)* | Back, two-line title capsule, more; filmstrip scrubber; bottom glass groups | Photos, Books (0293, 0553) | Paged `TabView` + toolbars | Print photos, renders | ★ |
| Floating canvas controls | Vertical glass capsule (mode, locate); extra controls appear with state | Maps, Find My, Weather (0291, 0592, 0526) | `GlassEffectContainer` + `glassEffectID` | Plate view: home, 2D/3D, layers | ★ |
| Playback card | Play, title and time, range segments, tick scrubber over the canvas | Weather (0526) | Glass card + `Slider` | Layer preview playback | ★ |
| View-layer menu *(new)* | Checkmark menu of layers; legend and tint follow | Weather (0528, 0529) | `Menu` + `Picker` | G-code view: feature, speed | ★ |
| Legend card | Glass card with a colour scale and title | Weather (0526, 0529) | Glass card + gradient | G-code colour legend | later |
| Transport controls *(new)* | Scrubber, ±15 s, play, active-state circles | Music, Voice Memos (0277, 0487) | `Slider` + buttons | Timelapse playback | later |
| Inline viewfinder *(new)* | Live camera in a rounded rect inside a sheet with instructions | Home (0639) | Camera layer in a card | Scan a QR to add a printer | later |

### 2.11 Editors and tool strips (8)

| Pattern | What it is | Seen in (e.g.) | Native recipe | Thingforge use | Pri |
|---|---|---|---|---|---|
| Editor top bar *(new)* | Cancel/Done or X/check; undo-redo capsule that appears once you edit; Done dims until a change | Photos, Notes, Pages (0292, 0296, 0406, 0444) | cancellation/confirmation placements + `UndoManager` | The plate | ★ |
| Mode switcher | Glass capsule replacing the tab bar, a marker on the current mode | Photos (0292, 0296) | Custom glass segmented | Plate: Arrange, Paint, Preview | ★ |
| Option circles + ruler | Round options, the active one centred; tick ruler under a fixed line | Photos (0292) | Glass buttons + custom ruler | Rotate and scale | ★ |
| Tool palette | Floating glass palette with a grabber | Photos Markup (0297) | `GlassEffectContainer` | Plate tools | ★ |
| Inspector panel *(new on iPhone)* | Panel that replaces the keyboard or a partial sheet with tabs | Notes, Pages (0405, 0454, 0455) | `.inspector` / detent sheet | Object settings on the plate | ★ |
| Insert library sheet *(new)* | Icon chips, label chips, search at the bottom, grids or rows with info buttons, a Generate pill | Pages, Shortcuts (0456, 0458, 0462, 0474, 0483) | Sheet + chips + `.searchable` | Add to plate: models, shapes, generators | ★ |
| Keyboard format pill | Glass toolbar above the keyboard, clipped to show it scrolls | Notes, Journal, Pages (0404, 0499, 0444) | Keyboard `ToolbarItemGroup` | Units bar (mm or in) | ★ |
| Block editor *(new)* | Cards joined by a line, inline tokens, bottom tray with run | Shortcuts (0473, 0477) | `List` of cards | Automations (later) | later |

### 2.12 Feedback (8)

| Pattern | What it is | Seen in (e.g.) | Native recipe | Thingforge use | Pri |
|---|---|---|---|---|---|
| Alert | Glass card; capsule buttons side by side for two, stacked for three | Health, TestFlight, Pages, Clips (0380, 0601, 0457, 0583) | `.alert` | Stop print? | ★ |
| Inline tip | Dismissible card: icon, title, body, X; or a link row under a divider *(new: action)* | Maps, Settings, Health (0290, 0311, 0313, 0355) | `TipView` | Printer and Create tips | ★ |
| Popover tip *(new)* | Callout with a pointer at the control | Voice Memos, Clips (0488, 0584) | `.popoverTip()` | "Hold to capture", plate gestures | ★ |
| Explainer card | Still card with an illustration, no close | Settings (0334, 0310) | Card | Concepts in settings | later |
| Transient banner *(new)* | Card above the tab bar: icon, title, subtitle, close | News (0539) | Glass card in a bottom inset | "Print finished", "Disconnected" | ★ |
| Success step *(new)* | Ring-check, title, body, Done | Health (0362) | Final page of the flow | Printer connected | ★ |
| Report a concern *(new)* | Link under AI output; form with Send disabled until a choice | Shortcuts, News, Weather (0479, 0538, 0515) | Sheet form | AI results in Create | ★ |
| Privacy note *(new)* | Handshake glyph, fine print, link | Camera, Fitness, Stocks, TestFlight (0272, 0565, 0558, 0597) | Footer view | Every intro and primer (D-24) | ★ |

### 2.13 Empty, loading and error states (9)

| Pattern | What it is | Seen in (e.g.) | Native recipe | Thingforge use | Pri |
|---|---|---|---|---|---|
| Centred empty state | Glyph (or none), title, body | Passwords, Support, Books (0492, 0616, 0556) | `ContentUnavailableView` | Empty Library | ★ |
| Sheet empty state | Top-aligned with a tinted capsule | Maps (0286) | `ContentUnavailableView` + `.bordered` | Empty pickers | ★ |
| Feature intro card *(new)* | Hero icon, three rows, primary and secondary stacked | Health (0345, 0371) | Card in the tab | Printer tab with no printer | ★ |
| Placeholder shapes | Ghost cards keep the real layout | Fitness, Focus, Find My (0573, 0332, 0596) | `.redacted(reason: .placeholder)` | First-run Library | later |
| In-place empty values *(new)* | "None" rows, "No Data" headline, dashed empty chart | Health (0346, 0364, 0366) | Rows and charts with empty states | Offline temperatures "—" | ★ |
| Loading in place *(new)* | The group keeps its shape with a spinner | Settings (0315) | `ProgressView` in the `Section` | Loading printers, files | ★ |
| Discovery state *(new)* | Spinner and label, then the result text in the same layout | Print, Home (0430, 0431, 0640) | State-driven view | Finding printers on the network | ★ |
| Generating card *(new)* | Shimmering text in the result card | Shortcuts (0479) | `PhaseAnimator` shimmer | Create › Describe | ★ |
| Not-downloaded marker *(new)* | Cloud glyph after names; corner badge | Preview, Files, Clips, Books (0262, 0413, 0585, 0552) | Symbol in the caption | iCloud projects | ★ |

### 2.14 Glance (0)
None captured. Only Dynamic Island indicators appear in passing (now playing 0282, 0341; camera 0506). The plan's Live Activity, widgets, controls and notifications stay as they are, without evidence (see §8).

## 3 · Flow templates

| Flow | Anatomy, step by step | Apple's rules | Apps (e.g.) | Thingforge flows |
|---|---|---|---|---|
| What's New | One sheet: left-aligned large title (app icon above in Journal), 1–4 feature rows, optional BETA capsule and link, Continue pinned | One page, no dots; Continue in the app accent; nothing else to tap | Notes, Reminders, Pages, Keynote, Shortcuts, Voice Memos, Journal (0396, 0424, 0438, 0493) | What's New |
| First launch | 1: welcome or feature rows (photo hero in Keynote). 2: privacy page with glyph, fine print and link. Continue each time | No X; no back; privacy always shown; 1–2 pages | Fitness, Keynote, Stocks, TestFlight, Support (0564–0565, 0466–0467, 0558, 0597) | First launch |
| In-tab intro | The tab shows an intro (title, three rows, small print) with the tab bar still visible | Text fades under the pinned button; shown once per tab | Fitness (0568, 0572) | First visit to Printer, Create |
| Setup wizard | Intro (glass X only), then question steps (Back + X), choice cards, schedule rows, step cards, then success | Next at the bottom, disabled until a choice; primary over secondary; last step drops the X and shows Done | Health BP log (0356–0362), hearing test (0379) | Printer setup |
| Picker steps | Sheet with back circle, centred title and a text Next trailing; each step is a list or form | Next disabled until a selection; hints may sit above the bar; the final step's confirm is a check | Home automation (0648–0650, 0643), Focus (0327–0331) | Slicing choices, Create steps |
| Permission primer | App primer (illustration of the result, title, body, Turn On + Not Now), then the system alert | Primer first; the system alert's buttons are capsules; three-way photo access stacks | Support, Clips (0606, 0581–0583) | Camera, local network, notifications |
| Paywall and plan picker | Hero photo, headline, price fine print, accent Accept, See All Plans link; then plan cards with a check | Selected card gets an accent outline; fine print above the button | Pages (0451, 0452) | Only if D-38 needs it |
| Builder | Empty canvas hint, picker sheet at medium detent (search, chips, rows with info), info card, Add | The sheet grows to large on search; info card dims the list | Shortcuts (0482, 0474–0477) | Create steps, the plate |
| Multi-step sheet | A sheet that pushes steps, or swaps them via a segmented control or a stacked sheet | Back circle on pushed steps; X stays; stacked sheets for side tasks | Calendar, Journal, Home (0302–0305, 0495, 0632) | Connecting a printer, slicing |
| Discovery and scan | Floating card: viewfinder or animation, instruction rows; searching state; code entry with Use Camera; help card; success | Card is inset; spinner keeps the layout; one primary at a time | Home, Find My (0639–0642, 0593–0594) | Connecting a printer |

## 4 · Theming choices

| App | Accent | Where the accent appears | Colour from content | Type or wordmark | Surfaces |
|---|---|---|---|---|---|
| Fitness | Lime | Main button, icons, links, selected tab, confirm | Photos, rings | Plain | Black, solid cards; toggles stay green (0576) |
| Notes | Yellow | Done, Continue, selection ring, search highlight | — | Plain | Solid cards, glass bars |
| Pages / Keynote | Orange / blue | Icons, links, Continue, check | Thumbnails; purple for AI and premium | Plain | Light paper in dark chrome |
| Reminders | Blue | Continue, FAB | Each list's colour tints its title and FAB | Plain | Gradient tiles |
| Journal | Indigo-violet | Check, FAB, pills | Photos, maps | App icon on What's New | Violet-tinted background |
| Translate | Teal | Tab, target text, mic, swap | Camera text | Plain | Black, dark cards |
| Home | Orange | Links, rows, check, Next, tab | Wallpaper tints glass and tiles | Two-tone headline | Wallpaper |
| News | Pink-red | Section titles, tab, badge, links | Publisher artwork | Wordmark; publisher type in articles | Black |
| Books | Blue-grey | Progress, NEW | Covers | Serif titles | Alternating bands |
| Stocks | Blue | Two-tone title, links | Red and green market data | Partner wordmark | Market-tinted sheet |
| Weather | None | Blue for rain data | Sky and conditions | Light display numerals | Translucent tiles |
| Health | Blue | Links, tab, Log | Category colours, gradients | Plain | Solid cards |
| Magnifier | Yellow | Slider, check, selection | Camera | Plain | Dark glass panel |
| Clips | Pink-red | Icons, links, Continue | Camera | Plain | Old text bar buttons |

**Rules Apple follows:**
1. One accent per app, on actions, selection, links and confirm, never body text.
2. System controls keep system colours: toggles stay green even in lime Fitness and yellow Magnifier.
3. Data and category colours are separate from the accent (Health categories, Reminders lists, Stocks red and green).
4. The item's own colour carries through its flow: badge, illustration and main button (Focus 0328–0329; State of Mind 0381–0384).
5. AI has its own marks: purple sparkles (Pages 0444, 0456), a green glow (Shortcuts 0481), a BETA capsule.
6. Identity comes from type and art, not from chrome: serif Books, publisher type in News, two-tone headlines.
7. True black ground, solid grey cards, a lighter fill for explainer cards (0334), glass only on controls.

## 5 · Adaptations

| Changes with | What happens | e.g. |
|---|---|---|
| Content beneath | Glass bars, menus and sheets tint to what's behind | 0364, 0543, 0552, 0587, 0561 |
| Scrolling | Large title collapses to inline; bars gain a soft or hard edge | 0342, 0346, 0308, 0332, 0603 |
| Category, artwork, mood | Header gradients and whole sheets recolour | 0387, 0389, 0280, 0381–0384 |
| State | Check grey to tint; Restore dims at default; overdue turns red; charts follow gain/loss; tiles flip when on | 0305, 0514, 0426, 0563, 0627 |
| Edit mode | Cards shrink and drop detail; uneditable rows grey | 0513, 0541, 0411 |
| Layer | A map layer tints the map, legend and controls | 0529 |
| Sheet height | Glass when small, opaque when tall; inset at medium, full width at large | 0591, 0291, 0289 |
| Document | Light paper stays light in dark chrome (Pages); Quick Look turns the chrome and keyboard light | 0444, 0430, 0422–0423 |
| Live state | Card footer becomes progress; button label becomes "Playing" | 0535 |
| Focus | Search moves above the keyboard with a close circle | 0399, 0518, 0562 |

**The survey can't show yet:** Light Mode, large text and accessibility sizes, iPad, landscape, Reduce Transparency and Increase Contrast, right-to-left, and errors.

## 6 · Motion seen

| Frame | What it shows | Native API |
|---|---|---|
| 0295, 0417, 0446, 0464 | Submenu rises over the parent, which shrinks and dims | Nested `Menu` (automatic) |
| 0263, 0408, 0478, 0531 | Menus grow from their button; Notes glows at the origin | `Menu` (Liquid Glass morph) |
| 0266 | A card dragged up to full screen | Sheet detents / `DocumentGroupLaunchScene` |
| 0271 | Mode strip mid-swipe: the capsule stays centred, labels slide under, controls change on settle | `.scrollTargetBehavior(.viewAligned)` + `.scrollPosition` |
| 0360–0361 | Step cards revealed one after another | Staggered `withAnimation(.smooth.delay)` |
| 0377, 0287 | Stacked sheets: the lower one scales back | Automatic |
| 0527, 0590, 0592 | Sheet rises while the map dims; a row expands as the map recentres; a 2D button appears | `glassEffectTransition`, `glassEffectID` |
| 0393, 0386 | Tab pill stretching between tabs; bar tint changing mid-scroll | Automatic |
| 0617, 0619 | Search bar morphing into the address field; bottom controls fading | `glassEffectID` morph |
| 0455 | Format sheet title and chips blur between tabs | `.transition(.blurReplace)` |
| 0403 | Keyboard rising while results blur | Automatic |
| 0479, 0382, 0516 | Shimmer while generating; orb morphs with a slider; sub-rows slide in | `PhaseAnimator`; value-driven; animated `List` insertion |
| 0416, 0420 | Row lifts; folder icon brightens as the lift ends | `.contextMenu` preview |

## 7 · Conventions to adopt

1. **Sheet top bar:** X leading, centred title, check trailing on task sheets; large leading title with X trailing on browse sheets; back circle leading on pushed pages.
2. **Save check:** grey until the form is valid and changed, then filled with the accent. Next, Begin and Send follow the same rule.
3. **Three button weights:** filled for the one main action; tinted for an empty state's action; grey glass for equal or secondary choices. Text-only "Not Now" under a filled button.
4. **Button stack:** full width, primary above secondary, pinned at the bottom, content fading under it. Side by side only in alerts and small cards.
5. **Back is an icon circle;** the last step drops the X and shows Done.
6. **Menus grow from their trigger** without dimming; context menus lift the item and dim the rest; destructive items last, in red; unavailable items stay, dimmed.
7. **One accent per app;** toggles stay system green; red only for destructive; data colours separate.
8. **Search:** a separate circle in the tab bar; at the bottom for long lists; under the title on search-first pages; above the keyboard when focused, with a close circle.
9. **↗ for rows that leave the app,** › for in-app, nothing for read-only values.
10. **Every toggle is explained** by a footer or an inline description.
11. **Empty states:** centred on tab roots, top-aligned in sheets, real shapes as placeholders where a layout exists.
12. **Loading keeps the layout:** a spinner in place, then the result text in the same spot.
13. **Live status goes in the subtitle** under the large title.
14. **Glass only on the control layer;** content cards are solid.
15. **Select mode:** title becomes the count; bottom actions enable with a selection.
16. **Pickers:** a few options → menu picker in the row; options needing explanation → pushed list with footer; visual options → picture cards; instant switches → segmented.
17. **Privacy note** on every first-launch and permission screen.
18. **Inline tips** have only an X, or one link row under a divider; popover tips point at their control.
19. **AI output** carries its mark, a BETA capsule where it applies, and Report a Concern.

## 8 · Gaps and next captures

- **Light Mode** of Settings, Health, Maps, Photos' editor and Home: every rule above is Dark only.
- **Large text** (AX sizes) for tab bars, chips, menus and sheets.
- **iPad and landscape:** sidebar tabs, inspectors, popovers, Camera and Photos in landscape.
- **Glance:** Live Activities (compact, minimal, expanded), widgets, Lock Screen, Control Center controls, notifications with actions.
- **Feedback not captured:** confirmation dialogs, swipe actions, undo toasts, error states, pull to refresh.
- **Health 27.3:** these Health shots show the older Summary / Sharing / Browse tabs, not the metric row in `01-apple-health.md`.
- **Fitness+** capsule row and hero carousel, from the device.
- **Capture:** Measure, Object Capture, VisionKit's live scanner, Camera's video and timer modes.
- **Motion as screen recordings:** sheets, menus, tab minimizing, zoom transitions.
- **Third-party:** Bambu Handy, Polycam, (Not Boring) Camera, Shapr3D, Nomad Sculpt.
- **Accessibility settings:** Reduce Transparency, Increase Contrast, Bold Text.

## 9 · Addendum: the third batch (147 screenshots)
**The batch:**
| App | Screenshots |
|---|---|
| Home | 39 |
| App Store | 32 |
| Games | 27 |
| Mail | 20 |
| Wallet | 17 |
| Settings | 6 |
| FaceTime | 2 |
| Watch | 2 |
| Messages | 1 |
| Share sheet | 1 |

The survey now covers 532 screenshots from 39 apps. All of these new rows are *(new)*.

| Pattern | What it is | Seen in (e.g.) | Native recipe | Thingforge use | Pri |
|---|---|---|---|---|---|
| **Popover tip** | A glass popover with an arrow pointing at its control: the control's own symbol in a circle, a bold title, one line of purpose, and a close X | Games (0769) | TipKit: `.popoverTip(tip)`, using the control's symbol as the tip image | Teach a control once: plate tools, Library filters, the print accessory | ★ |
| Inline tip card, tinted | A dismissible tinted card in the content flow. Its explainer version uses the person's own numbers | Mail (0664, 0670) | `TipView(tip)` inline; a card for personal numbers | "Your nozzle has printed 120 hours", first-print hints | ★ |
| What's New banner | A dismissible card at the top of the home screen, pointing to What's New | Wallet (0788) | An inline `TipView` | After an update | later |
| Filter button that becomes its label | While a filter is on, the filter button grows into a filled capsule ("Filtered by Unread") | Mail (0666) | A `Menu` whose label follows its state | Library and Discover filters | ★ |
| Chips that expand when selected | The selected chip shows icon and label in its own colour; the rest show the icon only | Mail (0668) | Chips with a matched-geometry highlight | Library kinds: models, prints, scans | ★ |
| On/off tiles | Tall tiles: light and coloured when on, dark and grey when off | Home (0677, 0680) | Buttons styled by state | Printer controls: lights, fans, heaters | ★ |
| Event scrubber with a Live chip | A timeline in segments, with a thumbnail strip, the current frame enlarged, and a LIVE chip | Home camera (0694) | A scrubber over `AVPlayer` with thumbnails | Webcam history and time-lapses | ★ |
| Camera switcher with live previews | A popover from a caret, listing cameras with a live thumbnail each | Home (0707) | `Menu` or `.popover` with previews | Several webcams or printers | later |
| Spinner in the button | A button turns into a ring spinner in place while it works | Home (0698, 0704) | A `ProgressView` in the button's label | Connect, update firmware, slice | ★ |
| Floating agreement buttons | Agree and Disagree glass capsules float over the scrolling terms | Home beta (0702) | Two glass buttons in a bottom `safeAreaBar` | Opt-ins that need terms | later |
| Text-style controls | A segmented control with each segment in its own type size; joined B/I/U/S; a joined stepper; a colour-wheel button | Mail compose (0659) | `Picker(.segmented)`, `ControlGroup`, `Stepper`, `ColorPicker` | The Text generator (name plates, signs) | ★ |
| Swatch grid that replaces its panel | A 12 × 10 swatch grid opens in place of the format panel | Mail (0660) | A grid in the same panel | Filament colour picker | ★ |
| Font list with samples | Each row shows a sample set in its own font | Mail (0661) | `List` rows with `Font.custom` | The Text generator's fonts | ★ |
| Text scope tabs | Plain-text scope tabs, with the selected one in a solid pill | Games search (0781–0783) | `.searchScopes` or `Picker(.segmented)` | Search scopes | ★ |
| Category token in search | A grey category token inside the search field | Wallet (0802) | `.searchable(text:tokens:)` | Search by material or printer | ★ |
| Bar that grows an action on scroll | Scrolling past the header makes the bar grow the icon and the main button (Update) | App Store app page (0745, 0748) | A toolbar item shown on scroll (`onScrollGeometryChange`) | Model page: Print appears in the bar | ★ |
| Shortcut capsules, icon above label | Three capsule shortcuts, each with its icon above its label | App Store (0726) | Buttons with a vertical label | Printer quick actions | ★ |
| Outlined badges | Small outlined badges (4+, EN, MB) | App Store (0773) | Text with a border | Model metadata: STL, 3MF, size | ★ |
| Gradient progress bar | A thick progress bar filled with a gradient | Wallet (0790) | `ProgressView` with a gradient tint | Print progress on the heat scale | ★ |
| Card stack | Overlapping cards; a notification card with a layered edge | Wallet (0787, 0788) | Offset cards in a `ZStack` | Several printers, later | later |
| Ranked tiles with 3D icons | Tall cards, a huge rank numeral behind a tilted 3D icon | Games (0762, 0777) | A card | Discover's "Top this week" | later |
| Merged selection | Selected rows merge into one lighter slab | Mail (0672) | `List` selection | Library select mode | later |
| Long page dot | Page dots with a longer active dot | Games (0759, 0764) | iOS 26 page indicator | Heroes | ★ |
| Minus handles sliding in | Edit mode slides in red minus handles | App Store account (0731) | `List` with `editMode` | Library and printers, editing | ★ |
| Onboarding hero | An illustration above one glass button; a hero image with a glass card over it | Settings, satellite (0718, 0720) | The first-launch template | First launch, printer setup | ★ |

**Tips, decided by the evidence:**
- **The default way to teach a control** is Games' popover tip (0769), which is TipKit: it shows once, points at its control, shows that control's symbol, has a title and one line, and closes with an X.
- **Content-level hints** use the inline tip card (Mail 0664).
- **What changed after an update** goes in a What's New banner (Wallet 0788).
- **These agree with our rule** that an inline tip has no display count (forge `design/components/tips.md`). The tips spec is redone on TipKit in Baseline: themes and patterns.

**Icons: the full-colour and flat rule**, from Share sheet 0723, Wallet 0801–0802, Mail and Home:
- **Full colour marks content and identity:**
  - apps, merchants and cards;
  - devices;
  - senders;
  - categories;
  - 3D objects on category cards.
- **Flat, single-colour symbols** in the accent or white mark actions, navigation and generic objects.
- **One screen often has both.** The Share sheet is the clearest: a row of app icons, a row of flat glyphs in circles, then brand logos in a list.
- **For Thingforge:**
  - full colour for printer makes and connectors, filament materials and their colours, catalogue sources, and model kinds;
  - flat for every action.
