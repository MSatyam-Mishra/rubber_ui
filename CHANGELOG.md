## Unreleased

* Color themes: `SlimeScheme` (holo, ocean, mint, sunset, cherry, grape, lemon, mono) for `SlimeThemeData.light` / `.dark`, and `SlimeThemeData.fromSeed(seed, accent:)` for your own colors. Each tints the page, surfaces, secondary controls, text and focus ring, with readable contrast in light and dark.
* Solid mode: `gradient: false` on any theme flattens every rubber, including colors passed to a single component (`SlimeThemeData.resolve`). `SlimeColor.solid`, `SlimeColor.toSolid()` and `SlimeColor.isSolid`.
* Charts: the first series defaults to the theme's primary rubber.
* All 60 components. New since 0.0.1:
  * **Actions:** Button, Button Group, Toggle, Toggle Group, Kbd.
  * **Forms:** Input, Input Group, Input OTP, Textarea, Label, Field, Form, Checkbox, Radio Group, Switch, Slider, Select, Native Select, Combobox, Calendar, Date Picker.
  * **Display:** Badge, Card, Carousel, Chart (bar, line, area, pie), Empty, Item, Progress, Separator, Skeleton, Spinner, Table, Data Table, Typography.
  * **Navigation and layout:** Bottom Navigation, Breadcrumb, Collapsible, Menubar, Navigation Menu, Pagination, Resizable, Scroll Area, Sidebar, Tabs.
  * **Overlays:** Command, Context Menu, Dialog, Drawer, Dropdown Menu, Hover Card, Popover, Sheet, Sonner, Toast (legacy), Tooltip.
* `SlimeIndicator` / `SlimeIndicatorTarget`: a gooey blob that slides between items.
* `SlimeAnchor` / `SlimePanel` / `SlimePlacement`: floating panels with an elastic pop, flip and clamp, Escape and outside-tap to close.
* `SlimeBody.inset` (sunken well) and `SlimeBody.surfaceOpacity`.
* About 55 more `SlimeIcons`.
* Example: a gallery app with a page per component and live theme, wobble, texture and finish switches.
* Swappable textures: `SlimeTexture` with built-ins (glitter, bubbles, sprinkles, polka, stripes, marble, grain, none), configurable texture classes, `SlimeTexture.layered` and `SlimeTexture.custom`. Replaces the old `glitter` flag.
* Finishes: `SlimeFinish.glossy`, `.satin`, `.matte`.
* Wobblier physics: softer, bouncier presets, idle wobble (`SlimeWobble.idle`), a wiggle when the cursor enters or leaves, bigger press squash and release bounce, bouncier accordion / aspect ratio / dialog springs. `SlimeWobble.copyWith`.

## 0.0.1

* Foundation: `SlimeApp`, `SlimeTheme` (light/dark), `SlimeBody` soft-body surface, `SlimePressable`, `SlimeColor` (holographic presets, two-tone, from seed), `SlimeWobble` presets, `SlimeController`, painted `SlimeIcon`s.
* Components: Accordion, Alert, Alert Dialog, Aspect Ratio, Avatar (+ Avatar Group).
