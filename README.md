# slime_ui

Squishy, wobbly, **holographic rubber** components for Flutter.

- **No Material, no Cupertino.** Built on `package:flutter/widgets.dart` only.
- **Glossy rubber look:** iridescent gradient, glitter and twinkling star sparkles, a thick glassy lip with an inset groove, white specular streaks, colored shadow (light theme) or neon glow (dark theme).
- **Real physics:** every surface is a soft body (a ring of springs around its outline plus a squash & stretch spring).
  - **Hover:** the edge leans toward the cursor and the holographic sheen shifts.
  - **Press:** the surface squashes.
  - **Drag past an edge:** the rubber stretches after the pointer, and snaps back when you let go (or pull too far).
  - **Resize:** far edges trail behind and wobble into place.

## Components (so far)

| Component | Widgets |
|---|---|
| Accordion | `SlimeAccordion`, `SlimeAccordionItem` |
| Alert | `SlimeAlert` (`neutral`, `info`, `success`, `warning`, `destructive`) |
| Alert Dialog | `showSlimeAlertDialog`, `SlimeAlertDialog`, `SlimeAlertDialogAction`, `SlimeAlertDialogCancel` |
| Aspect Ratio | `SlimeAspectRatio` (springs to a new ratio) |
| Avatar | `SlimeAvatar`, `SlimeAvatarGroup` |

Foundation: `SlimeApp`, `SlimeTheme`, `SlimeBody`, `SlimePressable`, `SlimeColor`, `SlimeWobble`, `SlimeController`, `SlimeIcon`.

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
            child: SlimePressable(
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

## Materials

Every surface takes a `SlimeColor`:

```dart
SlimeColor.holo                                     // lavender / blue / sky / pink (the signature look)
SlimeColor.lime, .ocean, .honey, .cherry, .grape, .bubblegum
SlimeColor.frost, .lilac                            // light surfaces
SlimeColor.nebula, .dusk                            // dark surfaces
SlimeColor.twoTone(Color(0xFFFFB199), Color(0xFF9CC9FF))   // two-color gradient mode
SlimeColor.fromSeed(Color(0xFF39C6B5))              // full holographic set from one color
```

## Physics

```dart
SlimeThemeData.dark(wobble: SlimeWobble.jelly)   // .firm, .rubber (default), .jelly, or your own constants
SlimeThemeData.light(alive: false)               // stop the ambient twinkle/sheen (interaction physics still run)
```

Wrap anything in a `SlimeBody` to make it rubber. Use a `SlimeController` to trigger `jiggle()`, `splat()` or `poke()` yourself. When the platform asks for reduced motion, the ambient animation turns off.

## Example

```sh
cd example
flutter run -d windows   # or: -d chrome
```

## Roadmap

Next up: Badge, Breadcrumb, Button, Button Group, Calendar, Card, Carousel, Chart, Checkbox, Collapsible, Combobox, Command, Context Menu, Data Table, Date Picker, Dialog, Drawer, Dropdown Menu, Empty, Field, Form, Hover Card, Input, Input Group, Input OTP, Item, Kbd, Label, Menubar, Native Select, Navigation Menu, Pagination, Popover, Progress, Radio Group, Resizable, Scroll Area, Select, Separator, Sheet, Sidebar, Skeleton, Slider, Sonner, Spinner, Switch, Table, Tabs, Textarea, Toggle, Toggle Group, Tooltip, Typography.
