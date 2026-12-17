## Unreleased

* Swappable textures: `SlimeTexture` with built-ins (glitter, bubbles, sprinkles, polka, stripes, marble, grain, none), configurable texture classes, `SlimeTexture.layered` and `SlimeTexture.custom`. Replaces the old `glitter` flag.
* Finishes: `SlimeFinish.glossy`, `.satin`, `.matte`.
* Wobblier physics: softer, bouncier presets, idle wobble (`SlimeWobble.idle`), a wiggle when the cursor enters or leaves, bigger press squash and release bounce, bouncier accordion / aspect ratio / dialog springs. `SlimeWobble.copyWith`.

## 0.0.1

* Foundation: `SlimeApp`, `SlimeTheme` (light/dark), `SlimeBody` soft-body surface, `SlimePressable`, `SlimeColor` (holographic presets, two-tone, from seed), `SlimeWobble` presets, `SlimeController`, painted `SlimeIcon`s.
* Components: Accordion, Alert, Alert Dialog, Aspect Ratio, Avatar (+ Avatar Group).
