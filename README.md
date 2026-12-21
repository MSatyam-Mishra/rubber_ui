# rubber_ui

**A Flutter UI library for games and apps.** Every button, card, menu and dialog is a soft body of glossy rubber: it squashes when you press it, stretches when you pull it, and wobbles back into shape.

- **For games:** main menus, pause and settings screens, shops, level select, pop-ups and toasts with the bounce and personality a game needs, without drawing every button yourself.
- **For apps:** 61 components, from forms and date pickers to data tables, charts and navigation, with light and dark themes, color schemes, keyboard focus and screen-reader labels.

**[Documentation and live demos: rubberui.space](https://rubberui.space)**: every component to poke at, with its code and API reference, and a theme customizer.

![Rubber buttons, a sign-in form, switches, a slider, a pricing card and texture swatches in the dark Royal theme](https://raw.githubusercontent.com/MSatyam-Mishra/rubber_ui/v0.1.1/screenshots/hero-dark.webp)

- **No Material, no Cupertino.** Built on `package:flutter/widgets.dart` only.
- **Rubber look:** iridescent or two-tone gradient, a swappable texture inside (glitter, bubbles, sprinkles, polka, stripes, marble, grain, none, or your own), and a finish (glossy, satin or matte). Colored shadow in the light theme, neon glow in the dark theme.
- **Real physics:** every surface is a soft body (a ring of springs around its outline plus a squash & stretch spring).
  - **Idle:** a gentle wobble while the theme is `alive`.
  - **Hover:** the surface wiggles as the cursor arrives, the edge leans toward it, and the holographic sheen shifts.
  - **Press:** the surface squashes.
  - **Drag past an edge:** the rubber stretches after the pointer, and snaps back when you let go (or pull too far).
  - **Resize:** far edges trail behind and wobble into place.

## Screenshots

| A game pause menu | A phone app with bottom navigation |
| --- | --- |
| ![A game pause menu with stars, Resume and Restart buttons, a quest list and sound settings, in the Ember scheme](https://raw.githubusercontent.com/MSatyam-Mishra/rubber_ui/v0.1.1/screenshots/game-menu.webp) | ![Two phones: a floating bottom bar with badges, and a docked bar with a round add button](https://raw.githubusercontent.com/MSatyam-Mishra/rubber_ui/v0.1.1/screenshots/bottom-navigation.webp) |

| Color schemes, light and dark | The light theme |
| --- | --- |
| ![One card in eight color schemes: Royal, Ember, Emerald, Raspberry, Deep Sea, Citrus, Amethyst and Graphite](https://raw.githubusercontent.com/MSatyam-Mishra/rubber_ui/v0.1.1/screenshots/color-schemes.webp) | ![The same components in the light theme with the Cobalt scheme](https://raw.githubusercontent.com/MSatyam-Mishra/rubber_ui/v0.1.1/screenshots/hero-light.webp) |

| Charts | Date range |
| --- | --- |
| ![A rubber line chart and a donut chart in the light Emerald scheme](https://raw.githubusercontent.com/MSatyam-Mishra/rubber_ui/v0.1.1/screenshots/charts.webp) | ![A two-month calendar with a stretched rubber band over the picked range](https://raw.githubusercontent.com/MSatyam-Mishra/rubber_ui/v0.1.1/screenshots/calendar.webp) |

![A data table of payments with filtering, sorting, row checkboxes and pagination](https://raw.githubusercontent.com/MSatyam-Mishra/rubber_ui/v0.1.1/screenshots/data-table.webp)

## Components

All 61, each with a page in the example gallery.

| Component | Widgets |
|---|---|
| Accordion | `RubberAccordion`, `RubberAccordionItem` |
| Alert | `RubberAlert` (`neutral`, `info`, `success`, `warning`, `destructive`) |
| Alert Dialog | `showRubberAlertDialog`, `RubberAlertDialog`, `RubberAlertDialogAction`, `RubberAlertDialogCancel` |
| Aspect Ratio | `RubberAspectRatio` (springs to a new ratio) |
| Avatar | `RubberAvatar`, `RubberAvatarGroup` |
| Badge | `RubberBadge` |
| Bottom Navigation | `RubberBottomNavBar`, `RubberBottomNavItem`, `RubberBottomNavAction` (floating or docked; labels always, selected or never; badges; center action) |
| Breadcrumb | `RubberBreadcrumb`, `RubberBreadcrumbItem` |
| Button | `RubberButton` (`primary`, `secondary`, `outline`, `ghost`, `destructive`, `link`; `sm`, `md`, `lg`, `icon`; loading, pill) |
| Button Group | `RubberButtonGroup`, `RubberButtonGroupSeparator`, `RubberButtonGroupText` |
| Calendar | `RubberCalendar` (single, multiple, range) |
| Card | `RubberCard` |
| Carousel | `RubberCarousel`, `RubberCarouselController` |
| Chart | `RubberBarChart`, `RubberLineChart`, `RubberAreaChart`, `RubberPieChart` |
| Checkbox | `RubberCheckbox` (tristate) |
| Code Block | `RubberCodeBlock`, `RubberCodePalette`, `RubberCodeLanguage` (Dart, YAML, JSON, shell; line numbers, highlighted lines, copy, fold; colors follow the theme) |
| Collapsible | `RubberCollapsible` |
| Combobox | `RubberCombobox`, `RubberComboboxItem` |
| Command | `RubberCommand`, `RubberCommandItem`, `RubberCommandGroup`, `showRubberCommandDialog` |
| Context Menu | `RubberContextMenu` |
| Data Table | `RubberDataTable`, `RubberDataTableColumn`, `RubberDataTableAction` (sort, filter, select, paginate) |
| Date Picker | `RubberDatePicker`, `RubberDateRangePicker` |
| Dialog | `showRubberDialog`, `RubberDialog`, `RubberDialogClose` |
| Drawer | `showRubberDrawer`, `RubberDrawer` (drag to dismiss) |
| Dropdown Menu | `RubberDropdownMenu` |
| Empty | `RubberEmpty` |
| Field | `RubberField`, `RubberFieldSet`, `RubberFieldGroup` |
| Form | `RubberForm`, `RubberFormField`, `RubberTextFormField` |
| Hover Card | `RubberHoverCard` |
| Input | `RubberInput` |
| Input Group | `RubberInputGroup`, `RubberInputGroupAddon`, `RubberInputGroupText`, `RubberInputGroupButton` |
| Input OTP | `RubberInputOtp` |
| Item | `RubberItem`, `RubberItemGroup` |
| Kbd | `RubberKbd`, `RubberKbdGroup` |
| Label | `RubberLabel` |
| Menubar | `RubberMenubar`, `RubberMenubarMenu` |
| Native Select | `RubberNativeSelect`, `RubberNativeSelectOption`, `RubberNativeSelectGroup` |
| Navigation Menu | `RubberNavigationMenu`, `RubberNavigationMenuItem`, `RubberNavigationMenuLink` |
| Pagination | `RubberPagination` |
| Popover | `RubberPopover` |
| Progress | `RubberProgress` (determinate and indeterminate) |
| Radio Group | `RubberRadioGroup`, `RubberRadioGroupItem` |
| Resizable | `RubberResizablePanelGroup`, `RubberResizablePanel`, `RubberResizableHandle` |
| Scroll Area | `RubberScrollArea` (rubber-band overscroll) |
| Select | `RubberSelect`, `RubberSelectItem`, `RubberSelectGroup` |
| Separator | `RubberSeparator` (twangs where the pointer crosses) |
| Sheet | `showRubberSheet`, `RubberSheet`, `RubberSheetHandle` (any side) |
| Sidebar | `RubberSidebarLayout`, `RubberSidebar`, `RubberSidebarGroup`, `RubberSidebarItem`, `RubberSidebarTrigger` |
| Skeleton | `RubberSkeleton` |
| Slider | `RubberSlider`, `RubberSliderRange` |
| Sonner | `RubberSonner.show / success / error / info / warning / loading / custom / dismiss`, `RubberToasterConfig` |
| Spinner | `RubberSpinner` (`ring`, `dots`) |
| Switch | `RubberSwitch` |
| Table | `RubberTable`, `RubberTableColumn`, `RubberTableRow` |
| Tabs | `RubberTabs`, `RubberTabsItem` |
| Textarea | `RubberTextarea` (auto-grow) |
| Toast (legacy) | `RubberToast.show / dismiss` |
| Toggle | `RubberToggle` |
| Toggle Group | `RubberToggleGroup`, `RubberToggleGroupItem` (single or multiple) |
| Tooltip | `RubberTooltip` |
| Typography | `RubberHeading`, `RubberParagraph`, `RubberLead`, `RubberLarge`, `RubberSmall`, `RubberMuted`, `RubberBlockquote`, `RubberInlineCode`, `RubberList` |

Menus (dropdown, context menu, menubar) share `RubberMenuItem`, `RubberMenuCheckboxItem`, `RubberMenuRadioGroup`, `RubberMenuRadioItem`, `RubberMenuLabel`, `RubberMenuGroup`, `RubberMenuSeparator` and `RubberSubmenu`, with keyboard navigation and typeahead.

### Foundation

- `RubberApp`, `RubberTheme`, `RubberColor`, `RubberTexture`, `RubberFinish`, `RubberWobble`.
- `RubberBody`: the soft-body surface everything is built from. `inset: true` paints a sunken well (inputs, tracks, checkboxes); `surfaceOpacity` fades the rubber in and out (ghost and outline buttons).
- `RubberPressable`, `RubberController` (`jiggle()`, `splat()`, `poke()`).
- `RubberIndicator` and `RubberIndicatorTarget`: a gooey blob that slides between items, stretching as it goes. Tabs, toggle groups, menus, navigation, the sidebar, the calendar and pagination all use it.
- `RubberAnchor`, `RubberPanel` and `RubberPlacement`: floating panels that pop out of their trigger with an elastic overshoot, flip and clamp to the screen, and close on Escape or an outside tap. Popovers, tooltips, hover cards, selects, comboboxes and menus all use them.
- `RubberIcon` with about 70 built-in `RubberIcons`, drawn with paths (no icon font).

## Quick start

```sh
flutter pub add rubber_ui
```

or add it to `pubspec.yaml` yourself:

```yaml
dependencies:
  rubber_ui: ^0.1.0
```

```dart
import 'package:flutter/widgets.dart';
import 'package:rubber_ui/rubber_ui.dart';

void main() => runApp(
      RubberApp(
        theme: RubberThemeData.dark(),
        home: Builder(
          builder: (context) => Center(
            child: RubberButton(
              onPressed: () => showRubberAlertDialog<bool>(
                context: context,
                builder: (_) => const RubberAlertDialog(
                  title: Text('Are you absolutely sure?'),
                  description: Text('This action cannot be undone.'),
                  actions: [
                    RubberAlertDialogCancel(child: Text('Cancel')),
                    RubberAlertDialogAction(child: Text('Continue')),
                  ],
                ),
              ),
              child: const Text('Show Dialog'),
            ),
          ),
        ),
      ),
    );
```

`RubberApp` wraps `WidgetsApp` and provides the theme, text and icon defaults, a `Navigator` and an `Overlay`. You can use your own `WidgetsApp` instead and put a `RubberTheme` above it.

## Colors and themes

**Color any component.** Every surface takes a `RubberColor`:

```dart
RubberButton(color: RubberColor.lime, ...)                                       // a preset
RubberButton(color: RubberColor.twoTone(Color(0xFFFFB199), Color(0xFF9CC9FF)), ...) // two-color gradient
RubberButton(color: RubberColor.fromSeed(Color(0xFF39C6B5)), ...)                // holographic set from one color
RubberButton(color: RubberColor.solid(Color(0xFFFF8FC0)), ...)                   // one flat color, no gradient
RubberButton(color: RubberColor.grape.toSolid(), ...)                            // any rubber, flattened
```

Presets: `holo` (the signature lavender / blue / sky / pink), `lime`, `ocean`, `honey`, `cherry`, `grape`, `bubblegum`, plus `frost` and `lilac` (light surfaces) and `nebula` and `dusk` (dark surfaces).

**Color the whole kit.** A `RubberScheme` is a gradient: it is the primary rubber exactly as given, and it tints the page, surfaces, quiet controls, text and focus ring. There are 30, each working in light and dark:

- warm: `ember`, `honey`, `citrus`, `scarlet`, `raspberry`, `sorbet`, `blush`
- pink and purple: `magenta`, `berry`, `wine`, `orchid`, `plum`, `dusk`, `amethyst`
- blue: `royal` (default), `cobalt`, `twilight`, `deepSea`, `harbor`, `steel`
- green: `teal`, `emerald`, `lagoon`, `fern`, `moss`, `olive`
- neutral: `clay`, `slate`, `graphite`, `onyx`

```dart
RubberThemeData.light(scheme: RubberScheme.cobalt)
RubberThemeData.dark(scheme: RubberScheme.ember, primary: RubberColor.cherry) // swap just the accent
```

Keep any gradient exactly, CSS stops included, with `RubberColor.gradient([Color(0xFF363795), Color(0xFF005C97)])`.

**Your own colors.** `fromSeed` grows a full theme from one brand color; `accent` steers where the gradient goes.

```dart
RubberThemeData.fromSeed(Color(0xFFE11D48), accent: Color(0xFFF59E0B), brightness: Brightness.dark)
```

**Gradient or solid.** `gradient: false` makes every rubber one flat color, including colors you give a single component. The gloss, rim, texture and wobble stay.

```dart
RubberThemeData.light(scheme: RubberScheme.fern, gradient: false)
```

The gallery's **Theming** page shows all of this, and its settings bar switches scheme and fill live.

## Textures & finishes

Set them for the whole app on the theme, or per surface (`RubberBody`, `RubberPressable`, `RubberAvatar`, ...):

```dart
RubberThemeData.light(texture: RubberTexture.polka, finish: RubberFinish.matte)

RubberBody(texture: RubberTexture.bubbles, finish: RubberFinish.satin, child: ...)
```

- **Finishes:** `glossy` (wet look: bright edge, glassy lip, white streaks, star glint), `satin` (soft diffused sheen), `matte` (no reflections, soft bevel only).
- **Built-in textures:** `glitter`, `bubbles`, `sprinkles`, `polka`, `stripes`, `marble`, `grain`, `none`.
- **Configure one:** `RubberGlitterTexture(density: 2, stars: false)`, `RubberStripesTexture(width: 6, gap: 6, angle: 0.8)`, `RubberPolkaTexture(spacing: 14, color: ...)`, `RubberSprinklesTexture(colors: [...])`, ...
- **Stack several:** `RubberTexture.layered([RubberTexture.bubbles, RubberTexture.glitter])`
- **Paint your own:** the canvas is already clipped to the rubber outline.

```dart
final hearts = RubberTexture.custom((canvas, ctx) {
  // ctx.size, ctx.time (for animation), ctx.tilt (pointer parallax), ctx.color,
  // ctx.seed and ctx.memo(...) for random layouts that stay put between frames.
});
```

## Physics

```dart
RubberThemeData.dark(wobble: RubberWobble.jelly)   // .firm, .rubber (default), .jelly, or your own constants
RubberWobble.rubber.copyWith(damping: 3, idle: 1) // tweak a preset: lower damping = longer wobble
RubberThemeData.light(alive: false)               // stop the ambient twinkle/sheen (interaction physics still run)
```

Wrap anything in a `RubberBody` to make it rubber. Use a `RubberController` to trigger `jiggle()`, `splat()` or `poke()` yourself. When the platform asks for reduced motion, the ambient animation turns off.

## Performance

Surfaces are drawn once and then bent, so a page full of rubber keeps up with the screen. Two things help further:

- **On the web, build with WebAssembly:** `flutter build web --wasm`. Browsers that can't run it get the JavaScript build. Serve the site with the headers `Cross-Origin-Opener-Policy: same-origin` and `Cross-Origin-Embedder-Policy: credentialless`, and it also draws on a second thread.
- **Judge speed in a release build** (`flutter run --release`). Debug builds are many times slower.

## Example

The example is a gallery with a page per component, plus switches for theme, wobble, texture and finish that re-skin every page. The same demos run live on [rubberui.space](https://rubberui.space).

```sh
cd example
flutter run -d windows   # or: -d chrome, -d macos, -d linux
```

On the web, `#/<component>` opens a page directly (for example `#/data-table`). Options: `?light` starts in the light theme, `scheme=<name>` picks a color scheme, and `solid` turns gradients off (`#/calendar?light&scheme=fern&solid`).

## Documentation

`documentation/` is the docs website, built with rubber_ui only: a sidebar of guides and components grouped by kind, live examples with their code, generated API tables, search, and theme controls (scheme, texture, finish, wobble, light / dark) in the top right.

```sh
cd documentation
flutter run -d chrome
```

See [documentation/README.md](https://github.com/MSatyam-Mishra/rubber_ui/blob/main/documentation/README.md) for building, serving and regenerating the code snippets and API data.
