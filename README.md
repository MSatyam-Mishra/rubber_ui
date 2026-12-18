# slime_ui

Squishy, wobbly, **holographic rubber** components for Flutter.

- **No Material, no Cupertino.** Built on `package:flutter/widgets.dart` only.
- **Rubber look:** iridescent or two-tone gradient, a swappable texture inside (glitter, bubbles, sprinkles, polka, stripes, marble, grain, none, or your own), and a finish (glossy, satin or matte). Colored shadow in the light theme, neon glow in the dark theme.
- **Real physics:** every surface is a soft body (a ring of springs around its outline plus a squash & stretch spring).
  - **Idle:** a gentle wobble while the theme is `alive`.
  - **Hover:** the surface wiggles as the cursor arrives, the edge leans toward it, and the holographic sheen shifts.
  - **Press:** the surface squashes.
  - **Drag past an edge:** the rubber stretches after the pointer, and snaps back when you let go (or pull too far).
  - **Resize:** far edges trail behind and wobble into place.

## Components

All 60, each with a page in the example gallery.

| Component | Widgets |
|---|---|
| Accordion | `SlimeAccordion`, `SlimeAccordionItem` |
| Alert | `SlimeAlert` (`neutral`, `info`, `success`, `warning`, `destructive`) |
| Alert Dialog | `showSlimeAlertDialog`, `SlimeAlertDialog`, `SlimeAlertDialogAction`, `SlimeAlertDialogCancel` |
| Aspect Ratio | `SlimeAspectRatio` (springs to a new ratio) |
| Avatar | `SlimeAvatar`, `SlimeAvatarGroup` |
| Badge | `SlimeBadge` |
| Bottom Navigation | `SlimeBottomNavBar`, `SlimeBottomNavItem`, `SlimeBottomNavAction` (floating or docked; labels always, selected or never; badges; center action) |
| Breadcrumb | `SlimeBreadcrumb`, `SlimeBreadcrumbItem` |
| Button | `SlimeButton` (`primary`, `secondary`, `outline`, `ghost`, `destructive`, `link`; `sm`, `md`, `lg`, `icon`; loading, pill) |
| Button Group | `SlimeButtonGroup`, `SlimeButtonGroupSeparator`, `SlimeButtonGroupText` |
| Calendar | `SlimeCalendar` (single, multiple, range) |
| Card | `SlimeCard` |
| Carousel | `SlimeCarousel`, `SlimeCarouselController` |
| Chart | `SlimeBarChart`, `SlimeLineChart`, `SlimeAreaChart`, `SlimePieChart` |
| Checkbox | `SlimeCheckbox` (tristate) |
| Collapsible | `SlimeCollapsible` |
| Combobox | `SlimeCombobox`, `SlimeComboboxItem` |
| Command | `SlimeCommand`, `SlimeCommandItem`, `SlimeCommandGroup`, `showSlimeCommandDialog` |
| Context Menu | `SlimeContextMenu` |
| Data Table | `SlimeDataTable`, `SlimeDataTableColumn`, `SlimeDataTableAction` (sort, filter, select, paginate) |
| Date Picker | `SlimeDatePicker`, `SlimeDateRangePicker` |
| Dialog | `showSlimeDialog`, `SlimeDialog`, `SlimeDialogClose` |
| Drawer | `showSlimeDrawer`, `SlimeDrawer` (drag to dismiss) |
| Dropdown Menu | `SlimeDropdownMenu` |
| Empty | `SlimeEmpty` |
| Field | `SlimeField`, `SlimeFieldSet`, `SlimeFieldGroup` |
| Form | `SlimeForm`, `SlimeFormField`, `SlimeTextFormField` |
| Hover Card | `SlimeHoverCard` |
| Input | `SlimeInput` |
| Input Group | `SlimeInputGroup`, `SlimeInputGroupAddon`, `SlimeInputGroupText`, `SlimeInputGroupButton` |
| Input OTP | `SlimeInputOtp` |
| Item | `SlimeItem`, `SlimeItemGroup` |
| Kbd | `SlimeKbd`, `SlimeKbdGroup` |
| Label | `SlimeLabel` |
| Menubar | `SlimeMenubar`, `SlimeMenubarMenu` |
| Native Select | `SlimeNativeSelect`, `SlimeNativeSelectOption`, `SlimeNativeSelectGroup` |
| Navigation Menu | `SlimeNavigationMenu`, `SlimeNavigationMenuItem`, `SlimeNavigationMenuLink` |
| Pagination | `SlimePagination` |
| Popover | `SlimePopover` |
| Progress | `SlimeProgress` (determinate and indeterminate) |
| Radio Group | `SlimeRadioGroup`, `SlimeRadioGroupItem` |
| Resizable | `SlimeResizablePanelGroup`, `SlimeResizablePanel`, `SlimeResizableHandle` |
| Scroll Area | `SlimeScrollArea` (rubber-band overscroll) |
| Select | `SlimeSelect`, `SlimeSelectItem`, `SlimeSelectGroup` |
| Separator | `SlimeSeparator` (twangs where the pointer crosses) |
| Sheet | `showSlimeSheet`, `SlimeSheet`, `SlimeSheetHandle` (any side) |
| Sidebar | `SlimeSidebarLayout`, `SlimeSidebar`, `SlimeSidebarGroup`, `SlimeSidebarItem`, `SlimeSidebarTrigger` |
| Skeleton | `SlimeSkeleton` |
| Slider | `SlimeSlider`, `SlimeSliderRange` |
| Sonner | `SlimeSonner.show / success / error / info / warning / loading / custom / dismiss`, `SlimeToasterConfig` |
| Spinner | `SlimeSpinner` (`ring`, `dots`) |
| Switch | `SlimeSwitch` |
| Table | `SlimeTable`, `SlimeTableColumn`, `SlimeTableRow` |
| Tabs | `SlimeTabs`, `SlimeTabsItem` |
| Textarea | `SlimeTextarea` (auto-grow) |
| Toast (legacy) | `SlimeToast.show / dismiss` |
| Toggle | `SlimeToggle` |
| Toggle Group | `SlimeToggleGroup`, `SlimeToggleGroupItem` (single or multiple) |
| Tooltip | `SlimeTooltip` |
| Typography | `SlimeHeading`, `SlimeParagraph`, `SlimeLead`, `SlimeLarge`, `SlimeSmall`, `SlimeMuted`, `SlimeBlockquote`, `SlimeInlineCode`, `SlimeList` |

Menus (dropdown, context menu, menubar) share `SlimeMenuItem`, `SlimeMenuCheckboxItem`, `SlimeMenuRadioGroup`, `SlimeMenuRadioItem`, `SlimeMenuLabel`, `SlimeMenuGroup`, `SlimeMenuSeparator` and `SlimeSubmenu`, with keyboard navigation and typeahead.

### Foundation

- `SlimeApp`, `SlimeTheme`, `SlimeColor`, `SlimeTexture`, `SlimeFinish`, `SlimeWobble`.
- `SlimeBody`: the soft-body surface everything is built from. `inset: true` paints a sunken well (inputs, tracks, checkboxes); `surfaceOpacity` fades the rubber in and out (ghost and outline buttons).
- `SlimePressable`, `SlimeController` (`jiggle()`, `splat()`, `poke()`).
- `SlimeIndicator` and `SlimeIndicatorTarget`: a gooey blob that slides between items, stretching as it goes. Tabs, toggle groups, menus, navigation, the sidebar, the calendar and pagination all use it.
- `SlimeAnchor`, `SlimePanel` and `SlimePlacement`: floating panels that pop out of their trigger with an elastic overshoot, flip and clamp to the screen, and close on Escape or an outside tap. Popovers, tooltips, hover cards, selects, comboboxes and menus all use them.
- `SlimeIcon` with about 70 built-in `SlimeIcons`, drawn with paths (no icon font).

## Quick start

```yaml
dependencies:
  slime_ui:
    path: ../slime_ui
```

```dart
import 'package:flutter/widgets.dart';
import 'package:slime_ui/slime_ui.dart';

void main() => runApp(
      SlimeApp(
        theme: SlimeThemeData.dark(),
        home: Builder(
          builder: (context) => Center(
            child: SlimeButton(
              onPressed: () => showSlimeAlertDialog<bool>(
                context: context,
                builder: (_) => const SlimeAlertDialog(
                  title: Text('Are you absolutely sure?'),
                  description: Text('This action cannot be undone.'),
                  actions: [
                    SlimeAlertDialogCancel(child: Text('Cancel')),
                    SlimeAlertDialogAction(child: Text('Continue')),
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

`SlimeApp` wraps `WidgetsApp` and provides the theme, text and icon defaults, a `Navigator` and an `Overlay`. You can use your own `WidgetsApp` instead and put a `SlimeTheme` above it.

## Colors and themes

**Color any component.** Every surface takes a `SlimeColor`:

```dart
SlimeButton(color: SlimeColor.lime, ...)                                       // a preset
SlimeButton(color: SlimeColor.twoTone(Color(0xFFFFB199), Color(0xFF9CC9FF)), ...) // two-color gradient
SlimeButton(color: SlimeColor.fromSeed(Color(0xFF39C6B5)), ...)                // holographic set from one color
SlimeButton(color: SlimeColor.solid(Color(0xFFFF8FC0)), ...)                   // one flat color, no gradient
SlimeButton(color: SlimeColor.grape.toSolid(), ...)                            // any rubber, flattened
```

Presets: `holo` (the signature lavender / blue / sky / pink), `lime`, `ocean`, `honey`, `cherry`, `grape`, `bubblegum`, plus `frost` and `lilac` (light surfaces) and `nebula` and `dusk` (dark surfaces).

**Color the whole kit.** A `SlimeScheme` tints everything: the page, surfaces, quiet controls, text and focus ring. There are eight: `holo` (default), `ocean`, `mint`, `sunset`, `cherry`, `grape`, `lemon` and `mono`. Each works in light and dark.

```dart
SlimeThemeData.light(scheme: SlimeScheme.ocean)
SlimeThemeData.dark(scheme: SlimeScheme.sunset, primary: SlimeColor.cherry) // swap just the accent
```

**Your own colors.** `fromSeed` grows a full theme from one brand color; `accent` steers where the gradient goes.

```dart
SlimeThemeData.fromSeed(Color(0xFFE11D48), accent: Color(0xFFF59E0B), brightness: Brightness.dark)
```

**Gradient or solid.** `gradient: false` makes every rubber one flat color, including colors you give a single component. The gloss, rim, texture and wobble stay.

```dart
SlimeThemeData.light(scheme: SlimeScheme.mint, gradient: false)
```

The gallery's **Theming** page shows all of this, and its settings bar switches scheme and fill live.

## Textures & finishes

Set them for the whole app on the theme, or per surface (`SlimeBody`, `SlimePressable`, `SlimeAvatar`, ...):

```dart
SlimeThemeData.light(texture: SlimeTexture.polka, finish: SlimeFinish.matte)

SlimeBody(texture: SlimeTexture.bubbles, finish: SlimeFinish.satin, child: ...)
```

- **Finishes:** `glossy` (wet look: bright edge, glassy lip, white streaks, star glint), `satin` (soft diffused sheen), `matte` (no reflections, soft bevel only).
- **Built-in textures:** `glitter`, `bubbles`, `sprinkles`, `polka`, `stripes`, `marble`, `grain`, `none`.
- **Configure one:** `SlimeGlitterTexture(density: 2, stars: false)`, `SlimeStripesTexture(width: 6, gap: 6, angle: 0.8)`, `SlimePolkaTexture(spacing: 14, color: ...)`, `SlimeSprinklesTexture(colors: [...])`, ...
- **Stack several:** `SlimeTexture.layered([SlimeTexture.bubbles, SlimeTexture.glitter])`
- **Paint your own:** the canvas is already clipped to the rubber outline.

```dart
final hearts = SlimeTexture.custom((canvas, ctx) {
  // ctx.size, ctx.time (for animation), ctx.tilt (pointer parallax), ctx.color,
  // ctx.seed and ctx.memo(...) for random layouts that stay put between frames.
});
```

## Physics

```dart
SlimeThemeData.dark(wobble: SlimeWobble.jelly)   // .firm, .rubber (default), .jelly, or your own constants
SlimeWobble.rubber.copyWith(damping: 3, idle: 1) // tweak a preset: lower damping = longer wobble
SlimeThemeData.light(alive: false)               // stop the ambient twinkle/sheen (interaction physics still run)
```

Wrap anything in a `SlimeBody` to make it rubber. Use a `SlimeController` to trigger `jiggle()`, `splat()` or `poke()` yourself. When the platform asks for reduced motion, the ambient animation turns off.

## Example

The example is a gallery with a page per component, plus switches for theme, wobble, texture and finish that re-skin every page.

```sh
cd example
flutter run -d windows   # or: -d chrome, -d macos, -d linux
```

On the web, `#/<component>` opens a page directly (for example `#/data-table`). Options: `?light` starts in the light theme, `scheme=<name>` picks a color scheme, and `solid` turns gradients off (`#/calendar?light&scheme=mint&solid`).
