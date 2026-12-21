## Unreleased

* Much faster, above all on the web, with the same look. Shadows, lips, grooves and reflections are drawn once per look into an image that bends with the rubber, instead of from scratch on every frame.
* The idle wobble and twinkle of all surfaces share one clock. Surfaces that are scrolled away or hidden stand still, and a slow device gets a slower clock.
* Glitter, sprinkles, polka dots, marble and grain draw in one go instead of piece by piece.
* Components only take a compositing layer when they need one: a page takes about a quarter of the layers it did.
* `RubberTextureContext.pixelRatio`: the screen's pixel density, for textures that draw images.

## 0.1.1

* README: opens with what rubber_ui is for (games and apps) and shows screenshots.
* pubspec: eight screenshots for the pub.dev page.

## 0.1.0

* Color schemes are now 30 gradients (`ember`, `honey`, `citrus`, `scarlet`, `raspberry`, `sorbet`, `blush`, `magenta`, `berry`, `wine`, `orchid`, `plum`, `dusk`, `amethyst`, `royal`, `cobalt`, `twilight`, `deepSea`, `harbor`, `steel`, `teal`, `emerald`, `lagoon`, `fern`, `moss`, `olive`, `clay`, `slate`, `graphite`, `onyx`). A scheme's gradient is the primary rubber exactly as given (`RubberScheme.colors`, `RubberScheme.primary`). The default is `royal`. **Breaking:** `holo`, `ocean`, `mint`, `sunset`, `cherry`, `grape`, `lemon` and `mono` are gone (the `RubberColor` presets of the same names stay).
* `RubberColor.gradient(colors)`: keeps a gradient's stops exactly and derives the rim, depth and readable ink.
* Code Block: `RubberCodeBlock` highlights Dart, YAML, JSON and shell, with a file header, line numbers, highlighted lines, copy and fold. It wears the theme's texture and finish, and `RubberCodePalette.of(theme)` takes keyword and type colors from the scheme.
* Color themes: `RubberScheme` for `RubberThemeData.light` / `.dark`, and `RubberThemeData.fromSeed(seed, accent:)` for your own colors. Each tints the page, surfaces, secondary controls, text and focus ring, with readable contrast in light and dark.
* Solid mode: `gradient: false` on any theme flattens every rubber, including colors passed to a single component (`RubberThemeData.resolve`). `RubberColor.solid`, `RubberColor.toSolid()` and `RubberColor.isSolid`.
* Charts: the first series defaults to the theme's primary rubber.
* All 60 components. New since 0.0.1:
  * **Actions:** Button, Button Group, Toggle, Toggle Group, Kbd.
  * **Forms:** Input, Input Group, Input OTP, Textarea, Label, Field, Form, Checkbox, Radio Group, Switch, Slider, Select, Native Select, Combobox, Calendar, Date Picker.
  * **Display:** Badge, Card, Carousel, Chart (bar, line, area, pie), Empty, Item, Progress, Separator, Skeleton, Spinner, Table, Data Table, Typography.
  * **Navigation and layout:** Bottom Navigation, Breadcrumb, Collapsible, Menubar, Navigation Menu, Pagination, Resizable, Scroll Area, Sidebar, Tabs.
  * **Overlays:** Command, Context Menu, Dialog, Drawer, Dropdown Menu, Hover Card, Popover, Sheet, Sonner, Toast (legacy), Tooltip.
* `RubberIndicator` / `RubberIndicatorTarget`: a gooey blob that slides between items.
* `RubberAnchor` / `RubberPanel` / `RubberPlacement`: floating panels with an elastic pop, flip and clamp, Escape and outside-tap to close.
* `RubberBody.inset` (sunken well) and `RubberBody.surfaceOpacity`.
* About 55 more `RubberIcons`.
* Example: a gallery app with a page per component and live theme, wobble, texture and finish switches.
* Swappable textures: `RubberTexture` with built-ins (glitter, bubbles, sprinkles, polka, stripes, marble, grain, none), configurable texture classes, `RubberTexture.layered` and `RubberTexture.custom`. Replaces the old `glitter` flag.
* Finishes: `RubberFinish.glossy`, `.satin`, `.matte`.
* Wobblier physics: softer, bouncier presets, idle wobble (`RubberWobble.idle`), a wiggle when the cursor enters or leaves, bigger press squash and release bounce, bouncier accordion / aspect ratio / dialog springs. `RubberWobble.copyWith`.

## 0.0.1

* Foundation: `RubberApp`, `RubberTheme` (light/dark), `RubberBody` soft-body surface, `RubberPressable`, `RubberColor` (holographic presets, two-tone, from seed), `RubberWobble` presets, `RubberController`, painted `RubberIcon`s.
* Components: Accordion, Alert, Alert Dialog, Aspect Ratio, Avatar (+ Avatar Group).
