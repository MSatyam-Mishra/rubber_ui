# rubber_ui docs

The documentation website for [rubber_ui](../README.md), written in Flutter
with nothing but rubber_ui widgets (no Material, no Cupertino).

- **Sidebar** – Getting started, Foundations (theming, dark mode, colors,
  textures & finishes, physics, icons) and the 61 components in nine groups
  (Actions, Forms, Date & time, Data display, Feedback, Layout, Overlays,
  Menus, Navigation). The open page unfolds a sub-menu of its sections that
  follows the scroll.
- **Top bar** – breadcrumb, search (<kbd>Ctrl</kbd>/<kbd>⌘</kbd> <kbd>K</kbd>)
  and, top right, the theme controls: color scheme, texture, a full
  customizer (fill, finish, wobble, idle wobble, corner radius, copy the
  theme code) and the light / dark switch.
- **Component pages** – description, install line, every live example from
  the example gallery with a Preview / Code toggle and copy button, and an
  API reference generated from the doc comments in `lib/`.
- **On this page** – table of contents on wide screens; a drawer sidebar on
  phones.

## Run it

```sh
cd documentation
flutter pub get
flutter run -d chrome
```

Build and serve the release site:

```sh
flutter build web --release --wasm
python tool/serve.py 8099        # http://localhost:8099
```

`tool/serve.py` serves `build/web` with caching off, so a rebuild shows up on
the next reload. It also sends the two `Cross-Origin-*` headers from
`vercel.json`, which let the WebAssembly build draw on a second thread. Any
static host works for deploying `build/web`; without those headers the site
draws on one thread. Pages use hash URLs (`#/components/button`), so no rewrite
rules are needed. A query after the page opens it with those theme settings:
`#/components/button?dark&scheme=cobalt&texture=bubbles` (also `light` and
`solid`). Without a query it opens in light mode with the Steel scheme, glitter,
the matte finish and the jelly wobble (`DocsSettings` in `lib/src/settings.dart`).

### Deploy on Vercel

Import the GitHub repo on Vercel and set the project's **Root Directory** to
`documentation`. `vercel.json` takes it from there: `tool/vercel_build.sh`
installs the pinned Flutter (keep `FLUTTER_VERSION` in step with yours),
builds the site and serves `build/web`. Every push then deploys: `main` to
production, other branches as previews. The docs read `../lib` and
`../example`, so leave Vercel's "Include files outside the root directory"
setting on (the default).

## Regenerate the code and API data

The Code tabs and API tables come from generated files in `lib/generated/`.
Run the generator after changing a demo in `../example/lib/demos/` or a public
API in `../lib/`:

```sh
dart run tool/generate.dart
```

- `snippets.g.dart` – the source of each `DemoSection` in the example
  gallery, formatted, plus the private helpers it uses.
- `api.g.dart` – the public classes, enums, functions and typedefs exported by
  `package:rubber_ui/rubber_ui.dart`, with constructors, parameters, defaults
  and doc comments.

## Where things are

| Path | What |
| --- | --- |
| `lib/src/app.dart` | `DocsApp`: theme settings, URL handling |
| `lib/src/registry.dart` | every page, its group, icon and sections |
| `lib/src/shell/` | sidebar, top bar, table of contents, search, theme controls |
| `lib/src/pages/` | the guide pages and the component page |
| `lib/src/widgets/` | code block, highlighter, example card, API tables |
| `test/pages_test.dart` | opens every page at desktop and phone sizes |

The live examples are the example app's demos (`package:rubber_ui_example`),
so the docs and the gallery never drift apart. Code is set in Roboto Mono
(Apache 2.0, see `assets/fonts/NOTICE.md`).
