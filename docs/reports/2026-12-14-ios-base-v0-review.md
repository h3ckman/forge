# Review: Thingforge · iOS · Base v0 (Claude Design, Phase 1)

> **Superseded as a plan (Alex, 2026-12-14).** The base is now built in Claude Code, from Apple's Sketch kit ([00-phase-0.md](../plans/polish/00-phase-0.md)). This review stays as the list of v0's traps that the new base must avoid. Where it says "Step 0", read Phase 0.

**Date:** 2026-12-14 · **Reviewed:**
- `v0-baseline/02.zip`: HANDOFF.md and the pack `thingforge-design/` (367 files);
- the live system (artifact `fc31f54e…`, version `1797278149-11c0`);
- the component sheet canvas (`08e64003…`);
- `prep/01.zip` (README, prompts 01 and 02);
- Apple's iOS 27 UI Kit v32 exports (`tokens.json`, the assets zip).

**How:**
- read every rule file;
- compared the pack with the live system by sha256;
- rendered the previews next to Alex's iPhone screenshots (iOS 27, dark);
- checked every native mapping against the iOS 27.2 SDK in Xcode;
- re-derived the tokens from Apple's file;
- read the Design System and Design artifact types' own instructions.

## Verdict
**A good v0, not yet "always correct", and the plumbing around it is the wrong half.**
- **The system itself is solid:**
  - honest fidelity labels;
  - a clear Theme Contract;
  - SwiftUI-named components with native mappings;
  - Light and Dark throughout;
  - a token map back to Apple's file.
- **What it isn't yet:**
  - Most component metrics are estimates, because Apple's export had no component pages.
  - 8 of 190 SwiftUI mappings are wrong.
  - The guides describe iOS 26 and miss what the iOS 27 SDK adds.
  - Some notes give wrong figures.
  - The tokens themselves are an exact, reproducible copy of Apple's.
- **The hand-off around it is configuration we don't need:**
  - a new `thingforge-design` repo;
  - npm and esbuild;
  - Style Dictionary;
  - `/design-sync`;
  - four custom skills copied into other repos or `~/.claude`.

  Claude already reads and writes design systems through the artifacts connector, and forge already turns tokens into Swift.

## What came back
| Part | Contents |
|---|---|
| Tokens | 117 colours (94 `ios-*`, 23 semantic) with Light and Dark values; 56 type styles; 16 spacing, 16 radius, 54 size, 6 effect and 5 shadow tokens |
| Components | 55 components in 6 tiers, plus a cover. Each has a README (use, anatomy, metrics, tokens, SwiftUI and UIKit mapping, accessibility, fidelity) and a Light/Dark preview |
| Canvas | One artboard per tier, and 4 reference screens: a Settings-style list, a tab root, a sheet with the keyboard, and an iPad split view |
| Pack | The same files in a repo layout, a converter for the next kit, a contract checker, and 4 skills |

## What's good
- **The design-to-code bridge already works.**
  - A canvas screen is a tree of the system's components with SwiftUI-named props. For example: `TFiOSBase.NavigationBar title-display-mode="inline"`, `TabBar search-tab`, `ScrollEdgeEffect edge="bottom"`.
  - Claude Code reads that tree straight from the canvas through the artifacts connector.
  - Each component's README gives the SwiftUI to write.
  - No export or import step.
- **Fidelity labels everywhere** (Kit-exact, HIG-derived or Approximation), plus a Gaps list. Nothing pretends.
- **The Theme Contract.** It names brand hooks, app surfaces and platform-locked tokens, so "never fork a component" becomes checkable.
- **Native first, written into every component.** Each component names the SwiftUI to write, and the README says the React never ships.
- **Re-importable.** The token map and the converter turn iOS 28's kit into a diff.
- **Apple's contrast failures are kept and flagged**, not quietly fixed.

## What needs changing
### 1. Native mappings (iOS 27.2 SDK check)
**How it was checked:** every API in the guides was found in the iOS 27.2 SDK's SwiftUI, UIKit, WidgetKit and ActivityKit interfaces. Every snippet was also type-checked with `swiftc` against iPhoneOS27.2.sdk.

**Result:**
- 182 of 190 mentions are right.
- None is missing from the SDK, deprecated, or limited to another platform.

**Wrong; fix in v1:**
| Component | As written | Fix |
|---|---|---|
| BarButtonGroup | `ToolbarItem(…) { Button(…) }.buttonStyle(.glassProminent)`: doesn't compile | Put `.buttonStyle` on the `Button` |
| List | `Section("Header") { … } footer: { … }`: no such initializer | `Section { … } header: { … } footer: { … }`, as ListSection already shows |
| Toolbar | `ToolbarSpacer(.flexible)` between bottom-bar items: lands in the top bar | `ToolbarSpacer(.flexible, placement: .bottomBar)` |
| LiveActivity | "ActivityKit `ActivityConfiguration`" | `ActivityConfiguration` and `DynamicIsland` are WidgetKit's; ActivityKit has `ActivityAttributes` |
| Alert, ConfirmationDialog | `UIAlertController(preferredStyle:)` | `UIAlertController(title:message:preferredStyle:)` |
| ListRow | `.customView(UISwitch)` | `.customView(configuration: .init(customView: UISwitch(), placement: .trailing()))` |
| Widget | `containerBackground(for: .widget)` | `.containerBackground(.fill.tertiary, for: .widget)` or the closure form |

**Compiles, but the guide should say it better:**
- **Button:** `.contentShape` doesn't enlarge the tap area. Use a 44 pt frame.
- **IconTile:** needs its 30 × 30 frame.
- **ListRow:** use `Button("Delete", role: .destructive)`, not the label-less iOS 26 form.
- **Text:** use iOS 26's `.lineHeight(.loose / .tight)`, which matches the type tokens. `.lineSpacing` only approximates them.
- **TextEditor:** has no placeholder. Use `TextField(…, axis: .vertical)`.
- **ColorScheme:** name SwiftUI's `accessibilityReduceTransparency` and `colorSchemeContrast`.
- **Widget:** "tinted" and "clear" rendering aren't API names. WidgetKit's are `.fullColor`, `.accented` and `.vibrant`.
- **EditMenu:** use the iOS 26 `UITextView` delegate method.
- **Picker (UIKit):** needs `changesSelectionAsPrimaryAction`.

**Guides that lead to hand-building what iOS already gives you:**
- **GlassSurface and the README** list bars, tab bars, toolbars, menus and sheets as places for `.glassEffect()`. Those get glass on their own, so adding it makes glass on glass. `.glassEffect` belongs only on custom floating controls.
- **Sheet** draws its header by hand. Natively it's a `.toolbar` with `.cancellationAction` and `.confirmationAction`, or iOS 26's `Button(role: .close)` and `Button(role: .confirm)`.
- **ScrollEdgeEffect:** custom bars should use `safeAreaBar(edge:)` to get the system's edge effect.
- **Sidebar and SplitView:** a tabbed app gets its iPad sidebar from `TabView` with `.tabViewStyle(.sidebarAdaptable)`.

**iOS 27 itself is barely in it.** The guides describe iOS 26's APIs. They miss what the iOS 27 SDK adds, which a base called "iOS 27" should show:
- **Tab bar:**
  - `Tab(role: .prominent)`, a prominent tab (Create?); search tabs get the prominent look by default in UIKit;
  - `defaultTabBarPlacement`;
  - `TabSection` expansion.
- **Toolbars:**
  - minimizing on scroll (`toolbarMinimizationBehavior`);
  - what overflows (`visibilityPriority`, `ToolbarOverflowMenu`);
  - `.topBarPinnedTrailing`;
  - `toolbarTitleAlignment` (27.2).
- **Text fields:** `.textFieldStyle(.bordered)` with `textInputBorderShape(.capsule)`.
- **Pickers:** `.pickerStyle(.tabs)`.
- **Alerts:** `alert(error:)`.
- **Sheets:**
  - `presentationPlacement` (leading, center, trailing);
  - `dismissalConfirmationDialog`;
  - the `.crossFade` transition.
- **iPhone Duo:** `DeviceHinge` and `onHingeChange` (27.1), which bear on the Duo frame gap.
- **Also from iOS 26, missing:**
  - `buttonSizing(.flexible)`;
  - `.glass(.clear)` buttons;
  - `ConcentricRectangle`, the native answer to "approximated continuous corners";
  - `glassEffectUnion` and `glassEffectTransition`;
  - `searchToolbarBehavior(.minimize)`;
  - `backgroundExtensionEffect()`.

**The glass setting has no API.** The iOS 27 slider is real (press coverage), but the SDK has nothing an app can read or set:
- `Glass` has `.regular`, `.clear` and `.identity`;
- the only related settings an app can see are Reduce Transparency and Increase Contrast.

So `intensity` is a review setting: check designs at all three. The system applies it to its own glass. The README shouldn't imply code can set or read it. "Brighter specular" and "darkened edge" are rendering claims that no API can confirm.

### 2. Tokens (re-derived from Apple's file)
**Faithful and reproducible.** The audit worked on copies, with Apple's file byte-identical to your download.
- **Exact matches:**
  - All 162 values the token map attributes to Apple paths match, in the right mode.
  - All 6 of Apple's aliases resolve correctly.
  - The 56 type styles match exactly.
  - Both `tokens.css` copies agree with `tokens.json`.
- **Reproducible:**
  - The converter and the DTCG script regenerate every token file byte for byte.
  - The contract check gives the reported result: 0 errors and 7 contrast failures, all inherited from Apple.
- **Format:** the token file passes the Design System format.
  - 214 valid, unique names.
  - Valid colours and aliases.
  - Every family under its cap.
  - Shadows per theme are allowed by the format.

**Fix in v1:**
- **Wrong figures in notes:**
  - `ios-glass-regular-overlay` says Dark medium glass's second fill is 90%. Apple's is 30%; only large glass is 90%.
  - Three contrast figures are wrong: `ios-separator` and `ios-track-unfilled` are 1.3:1, not 1.2:1; `ios-keyboard-key-label` is 20.8:1, not 19.6:1.
- **Values that disagree with their own notes:**
  - `ios-radius-sheet-bottom` is 58 px, but its note's "concentric with the display minus the 8 pt inset" gives 62 − 8 = 54.
  - Four measured values are rounded away from the measurement in their own note: island height 37 vs 36.7; home indicator 5 vs 4.5; home indicator bottom 8 vs 8.5; keyboard 334 vs 334.3.
  - `ios-radius-capsule` (999 px) is a CSS idiom, but it's labelled Kit-exact.
- **Five "measured" tokens name no asset or figure:** island width and top; keyboard predictive bar, accessory bar and accessory gap.
- **Fillers with no source:** `ios-material-*-blend` in Dark is `#00000000`, and `ios-knob-pressed-inner` in Dark reuses the Light value. Label them, or leave them out.
- **Optional, for exactness:** 53 alphas are rounded to 1/255 (the largest error is 0.002). The format accepts `rgb(r g b / a)`, which would be exact.

**Known and fine:**
- 51 of 97 metric tokens are estimates, the same gap as section 3. Only 32 cite an asset and 10 the HIG.
- 46 loose and tight variants of non-default styles were left out on purpose. Prompt 01 kept 56 styles under the format's 80-style cap.
- 8 Liquid Glass fill layers live only in notes, because glass is rebuilt in CSS.
- The 5 `x- Kit` canvas colours were skipped, as briefed.

### 3. Component fidelity
- **Where the components came from.** Apple's assets export is 151 files:
  - 136 keyboard keys;
  - 11 keyboard examples;
  - 1 colour picker;
  - 1 edit-menu handle;
  - 1 Lock Screen;
  - `Shape.svg`.

  So only the keyboard, the colour picker, the floating sheet's geometry and the segmented control could be measured. Bars, buttons, rows, alerts and menus are UIKit-based estimates.
- **Next to the iPhone (iOS 27, Dark):**
  - The floating tab bar is right in structure: a capsule and a selection platter. It's thinner, with smaller icons and labels. The real bar is about 61 pt tall, inset about 21 pt.
  - Inset grouped rows look short, with small corner radii. The real sheet's list uses about 26 pt corners and rows of about 48 pt.
  - The alert's new left-aligned layout with capsule buttons matches iOS 26/27.
- **The full Sketch kit settles it.** Alex supplied `Apple iOS 27 UI Kit.sketch`, kit 27.1.3, in `Documents/Thingforge/Design/Apple iOS 27/`.
  - It has 36 pages and about 1,900 components and examples.
  - Sketch's command-line tool renders any of them as PNG; four example screens took 2 seconds.
  - The file's JSON gives exact frames.

  Base estimates against the kit:

  | Component | Base v0 | Kit 27.1.3 |
  |---|---|---|
  | List row | 44 pt (subtitle 58) | **52 pt** (large 68) |
  | Glass button, large | 50 pt | **46 pt** (regular 34 and small 28 match) |
  | Segmented control | 32 pt only | 32 pt small, **48 pt large** |
  | Text field | not measured | **288 × 52 pt** |
  | Toggle | 63 × 28 | **64 × 28** |
  | Navigation bar | 54 pt | 54 pt; large title 105 pt; sheet bar 70 pt (large 121 pt) |
  | Tab bar | 62 pt | 62 pt, 346 pt wide |
  | Alert | 300 pt wide | 300 pt wide; 184 pt with two buttons |

- **It also fills gaps v0 listed:**
  - Dynamic Type tables, including the accessibility sizes;
  - iPhone Duo bezels and layout guides, plus its tab bars, toolbars, sheets and keyboards;
  - the Dark keyboard examples;
  - a change log from 27.0.0 to 27.1.3. For example, the iPad sheet radius went from 30 to 32 pt, and Liquid Glass appearance updates.
- **Tracking closes as kit-exact.** The kit's text styles carry no tracking either: SF Pro applies its own.
- **The asset export adds nothing.** `Asset Export.zip` is the same 151 slices as the first assets zip.
- **So v1 is measured, not estimated** (Step 0, part 1). Claude Code extracts a metrics file and renders of every component from the `.sketch` file, and Claude Design applies them. Like the kit itself, both stay private.

### 4. The Theme Contract against what forge already has
- **Brand values already exist in forge `design/tokens`.** Prompt 02's blanks should be filled from them, not reinvented:
  - accent `#E0531B` / `#FF6A2E`;
  - accent text `#C2410C`;
  - on-accent white / `#1A0800`;
  - surfaces;
  - printer states;
  - G-code colours;
  - the canvas.

  `design/brand/color-roles.md` still lists older values (`#E0450C` / `#FF6B1A`). The tokens file wins, and the doc needs updating.
- **A fourth class is missing: product tokens.** These are Thingforge meanings no base component reads:
  - printer states;
  - temperature scale;
  - G-code features;
  - the 3D canvas.

  They're new tokens in the theme. They don't override anything in the base.
- **Secondary text conflicts.** The contract locks `text-secondary` to Apple's label (3.4:1 in Light), but forge's tokens override it with opaque `#6C6C70` (5.2:1). Pick one (decision 3).
- **Radii conflict.** The contract's `radius-container` is 26 pt. Forge's radii are 6, 8, 14 and 20, and the app uses 8, 10, 16 and 22. Prompt 02 should set the card radius once, as an app-surface value.
- **Small fixes:**
  - The README's "Read by" lists repeat Stepper and Picker in two rows.
  - The component sheet's tiles hard-code `border-radius: 26px`, where `var(--radius-container)` holds that value.
- **iOS 27's glass setting is real.** Press coverage of iOS 27 describes a continuous slider in Settings › Appearance › Liquid Glass, from More Clear through Default to More Tinted. It replaced iOS 26's Clear/Tinted toggle. The base models it as `intensity` clear, default or tinted. That fits as a review setting, but no API exists to set or read it (section 1).

### 5. The plumbing: keep it simple
| In the pack | Keep? | Why |
|---|---|---|
| `thingforge-design` repo | **No** | Every h3ckman repo is public (D-28), and the pack holds Apple's files. Forge already has `design/` for our side |
| npm, esbuild, `dist/` builds | **No** | The live system already holds the bundle. Nothing in our repos renders it |
| Style Dictionary | **No** | `forge-tokens` already turns `design/tokens` into Swift, and CI checks it |
| `/design-sync`, `.design-sync/conventions.md`, the `extraEntries` workaround | **No** | That's for a React library kept in a repo. Its tool targets standalone Claude Design, which closes today. Rules reach agents through the system's README |
| `thingforge-design-system` skill | **No** | It repeats the README, which every agent reads first through the type's own skill. Three lines in forge-ios `CLAUDE.md` point there |
| `contract-check`, `import-platform-kit`, `add-component` | **Archive** | Keep them in the private pack. The converter runs once a year for a new kit. The contract and contrast checks move into forge's token checks |
| HANDOFF's "copy skills into `~/.claude/skills`" | **No** | Your rule: project rules stay in repos. The sandbox also blocks it |

### 6. Privacy and licences
- **Apple's files stay private.** That covers:
  - the tokens export;
  - the kit images;
  - the `.sketch` kit, which embeds the SF fonts;
  - renders and metrics extracted from it;
  - the React recreation built from them.

  They live in the owner-only artifact and in your iCloud folder, never in a public repo. Don't share the systems with your whole Claude organization. Apple's SF font licence allows it only for mock-ups of apps on Apple platforms; the system uses the system font stack and ships no font files, which is right.
- **Our side is public** (CC BY 4.0, D-23): the semantic names, the contract, our brand tokens and the rules.
- **Retention.** Artifacts sit in your Claude organization, and its retention settings apply. Git (forge tokens) and the private pack stay the record.

## Rules to add (and where they live)
1. **Bases are frozen and versioned.**
   - After v1, the base is never edited.
   - Its version id is pinned in forge `design/README.md`, and a session checks it before use.
   - A new Apple kit makes a new base (iOS 28 · Base), and the theme moves onto it.
   - Lives in: the base README's first line, D-63, `design/README.md`.
2. **The theme changes tokens only.**
   - Its component files are byte-identical to the base's, which the connector's sha256 list checks.
   - It may add product tokens.
   - Lives in: the theme README, D-63.
3. **Brand values live in forge.**
   - The theme's `tokens.json` mirrors forge `design/tokens` and records the commit (`meta.source`).
   - A token change in forge updates the theme in the same change.
   - Nobody types brand values into Claude Design.
   - Lives in: D-63, `design/tokens/README.md`, the theme README.
4. **Designs use the theme; code uses SwiftUI.**
   - Canvases mount the theme's components; the Design type already insists on that.
   - Claude Code writes each component's Native mapping with ForgeTokens.
   - The React never ships, and approximated metrics never become code.
   - Lives in: forge-ios `CLAUDE.md`, the base README.
5. **Private by default.**
   - Apple-derived files never go into a public repo.
   - The systems stay owner-only.
   - Lives in: D-63, a D-23 note.
6. **Proposals, not forks.**
   - A design that needs a locked value becomes an issue (a contract proposal).
   - Lives in: the base README (already there), D-63.

## Prompt 02: changes before sending
- **Fill the brand inputs from forge:**
  - **Accent (tint):** Light `#C2410C` (decision 2; else `#E0531B`), Dark `#FF6A2E`.
  - **On-accent:** Light `#FFFFFF` (5.2:1 on `#C2410C`), Dark `#1A0800` (6.8:1).
  - **Accent as text:** Light `#C2410C` (5.2:1 on white, 4.6:1 on grouped `#F2F2F7`), Dark `#FF6A2E` (6.0:1 on `#1C1C1E`).
  - **Typeface:** SF Pro, the system font (forge: no custom fonts).
  - **App-owned surfaces:** cards use one radius (pick it); flat (no elevation).
  - **Iconography:** SF Symbols. Domain glyphs come later, from `design/icons/`.
  - **App icon:** attach the exports from `design/brand/icon` (all rights reserved; fine inside a private artifact).
  - **Personality:** your three words. Suggestions from the brand docs: warm, precise, hands-on.
- **Add product tokens** as `tf-*`, each with a usage note:
  - printer states;
  - the temperature scale;
  - status colours: success green, warning yellow (not orange), critical red;
  - the canvas background.
- **Remove the repo, `/design-sync` and "export-ready" wording** from the Checkpoint. Replace it with "components byte-identical to the base; values recorded as coming from forge `design/tokens`".
- **Naming:**
  - Use the default only if decision 4 says so.
  - Name the system "Thingforge · iOS (Ember)", so the base stays the System theme's reference.

## The HANDOFF's asks, and where they land
| Ask | Where |
|---|---|
| Screen inventory mapped to components | Step 0, part 5 |
| Token needs per screen, by class | Step 0, part 5 |
| Problems: custom chrome, glass on content, colour-only meaning, fixed sizes, contrast | Step 0, part 5 |
| Phase 2 inputs | Prompt 02 above |
| Sequencing | Step 0, then the waves |
| Risks | This review, sections 3–6 |
