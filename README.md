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

## Components (so far)

| Component | Widgets |
|---|---|
| Accordion | `SlimeAccordion`, `SlimeAccordionItem` |
| Alert | `SlimeAlert` (`neutral`, `info`, `success`, `warning`, `destructive`) |
| Alert Dialog | `showSlimeAlertDialog`, `SlimeAlertDialog`, `SlimeAlertDialogAction`, `SlimeAlertDialogCancel` |
| Aspect Ratio | `SlimeAspectRatio` (springs to a new ratio) |
| Avatar | `SlimeAvatar`, `SlimeAvatarGroup` |

Foundation: `SlimeApp`, `SlimeTheme`, `SlimeBody`, `SlimePressable`, `SlimeColor`, `SlimeTexture`, `SlimeFinish`, `SlimeWobble`, `SlimeController`, `SlimeIcon`.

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

```sh
cd example
flutter run -d windows   # or: -d chrome
```

## Roadmap

Next up: Badge, Breadcrumb, Button, Button Group, Calendar, Card, Carousel, Chart, Checkbox, Collapsible, Combobox, Command, Context Menu, Data Table, Date Picker, Dialog, Drawer, Dropdown Menu, Empty, Field, Form, Hover Card, Input, Input Group, Input OTP, Item, Kbd, Label, Menubar, Native Select, Navigation Menu, Pagination, Popover, Progress, Radio Group, Resizable, Scroll Area, Select, Separator, Sheet, Sidebar, Skeleton, Slider, Sonner, Spinner, Switch, Table, Tabs, Textarea, Toggle, Toggle Group, Tooltip, Typography.
