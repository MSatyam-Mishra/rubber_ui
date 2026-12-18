import 'package:flutter/widgets.dart';
import 'package:rubber_ui/rubber_ui.dart';
import 'package:rubber_ui_example/demos/registry.dart';
import 'package:rubber_ui_example/gallery.dart';

import '../generated/api.g.dart';
import '../generated/snippets.g.dart';
import 'data/models.dart';
import 'pages/colors_page.dart';
import 'pages/component_page.dart';
import 'pages/components_overview_page.dart';
import 'pages/dark_mode_page.dart';
import 'pages/icons_page.dart';
import 'pages/installation_page.dart';
import 'pages/introduction_page.dart';
import 'pages/physics_page.dart';
import 'pages/textures_page.dart';
import 'pages/theming_page.dart';

/// A heading on a page that the table of contents and the sidebar link to.
@immutable
class DocSectionRef {
  const DocSectionRef(this.id, this.title);

  final String id;
  final String title;
}

/// One page of the site.
@immutable
class DocPage {
  const DocPage({
    required this.slug,
    required this.title,
    required this.group,
    required this.description,
    required this.builder,
    this.icon,
    this.sections = const [],
    this.demo,
    this.apiFiles = const [],
  });

  /// URL path without the leading slash, e.g. `components/button`.
  final String slug;
  final String title;

  /// The sidebar group the page sits in.
  final DocGroup group;
  final String description;
  final WidgetBuilder builder;
  final RubberIcons? icon;

  /// Linkable headings, in page order.
  final List<DocSectionRef> sections;

  /// The example-gallery demo a component page is built from.
  final Demo? demo;

  /// Library files whose public API the page documents.
  final List<String> apiFiles;

  bool get isComponent => demo != null;
}

/// A titled group of pages in the sidebar.
@immutable
class DocGroup {
  const DocGroup(this.id, this.label, this.icon, {this.description = '', this.components = false});

  final String id;
  final String label;
  final RubberIcons icon;
  final String description;

  /// Whether the group lists components (shown on the components overview).
  final bool components;
}

/// `Sizes & shapes` -> `sizes-shapes`.
String slugify(String text) =>
    text.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-').replaceAll(RegExp(r'^-+|-+$'), '');

const DocGroup gettingStarted = DocGroup('getting-started', 'Getting started', RubberIcons.home);
const DocGroup foundations = DocGroup('foundations', 'Foundations', RubberIcons.layers);

const List<DocGroup> componentGroups = [
  DocGroup(
    'actions',
    'Actions',
    RubberIcons.command,
    description: 'Buttons, toggles and keycaps: everything you press.',
    components: true,
  ),
  DocGroup(
    'forms',
    'Forms',
    RubberIcons.pencil,
    description: 'Text fields, choices and the pieces that label, group and validate them.',
    components: true,
  ),
  DocGroup(
    'date-time',
    'Date & time',
    RubberIcons.calendar,
    description: 'Month grids and pickers for single days, many days and ranges.',
    components: true,
  ),
  DocGroup(
    'data-display',
    'Data display',
    RubberIcons.chart,
    description: 'Show people, numbers, rows and text.',
    components: true,
  ),
  DocGroup(
    'feedback',
    'Feedback',
    RubberIcons.bell,
    description: 'Tell people what happened, what is loading and what is empty.',
    components: true,
  ),
  DocGroup(
    'layout',
    'Layout',
    RubberIcons.panelLeft,
    description: 'Fold, split, scroll and frame content.',
    components: true,
  ),
  DocGroup(
    'overlays',
    'Overlays',
    RubberIcons.copy,
    description: 'Dialogs, sheets and floating panels that pop out of their trigger.',
    components: true,
  ),
  DocGroup(
    'menus',
    'Menus',
    RubberIcons.menu,
    description: 'Lists of commands with keyboard navigation, submenus, checkboxes and radios.',
    components: true,
  ),
  DocGroup(
    'navigation',
    'Navigation',
    RubberIcons.globe,
    description: 'Move between pages, steps and sections of an app.',
    components: true,
  ),
];

/// Which sidebar group each component (by demo slug) belongs to.
const Map<String, String> _componentGroup = {
  'button': 'actions',
  'button-group': 'actions',
  'toggle': 'actions',
  'toggle-group': 'actions',
  'kbd': 'actions',
  'input': 'forms',
  'input-group': 'forms',
  'input-otp': 'forms',
  'textarea': 'forms',
  'label': 'forms',
  'field': 'forms',
  'form': 'forms',
  'checkbox': 'forms',
  'radio-group': 'forms',
  'switch': 'forms',
  'slider': 'forms',
  'select': 'forms',
  'native-select': 'forms',
  'combobox': 'forms',
  'calendar': 'date-time',
  'date-picker': 'date-time',
  'avatar': 'data-display',
  'badge': 'data-display',
  'card': 'data-display',
  'item': 'data-display',
  'table': 'data-display',
  'data-table': 'data-display',
  'chart': 'data-display',
  'typography': 'data-display',
  'code-block': 'data-display',
  'alert': 'feedback',
  'progress': 'feedback',
  'skeleton': 'feedback',
  'spinner': 'feedback',
  'empty': 'feedback',
  'sonner': 'feedback',
  'toast': 'feedback',
  'accordion': 'layout',
  'collapsible': 'layout',
  'aspect-ratio': 'layout',
  'separator': 'layout',
  'carousel': 'layout',
  'resizable': 'layout',
  'scroll-area': 'layout',
  'dialog': 'overlays',
  'alert-dialog': 'overlays',
  'drawer': 'overlays',
  'sheet': 'overlays',
  'popover': 'overlays',
  'hover-card': 'overlays',
  'tooltip': 'overlays',
  'dropdown-menu': 'menus',
  'context-menu': 'menus',
  'menubar': 'menus',
  'command': 'menus',
  'sidebar': 'navigation',
  'navigation-menu': 'navigation',
  'tabs': 'navigation',
  'breadcrumb': 'navigation',
  'pagination': 'navigation',
  'bottom-navigation': 'navigation',
};

/// Library files documented on a component page, when not `<slug>.dart`.
const Map<String, List<String>> _componentApiFiles = {
  'bottom-navigation': ['bottom_nav_bar.dart'],
  'dropdown-menu': ['dropdown_menu.dart', 'menu.dart'],
  'context-menu': ['context_menu.dart', 'menu.dart'],
  'menubar': ['menubar.dart', 'menu.dart'],
  'popover': ['popover.dart', 'rubber_overlay.dart'],
};

/// Demos that are guides rather than components.
const Set<String> _guideDemos = {'overview', 'theming'};

/// The headings of the example-gallery demo [slug], one per DemoSection.
List<DocSectionRef> demoSectionRefs(String slug) => [
  for (final s in demoSnippets[slug] ?? const <DemoSnippet>[]) DocSectionRef(slugify(s.title), s.title),
];

List<DocPage> _buildPages() {
  final pages = <DocPage>[
    DocPage(
      slug: 'introduction',
      title: 'Introduction',
      group: gettingStarted,
      icon: RubberIcons.sparkles,
      description: 'Squishy, wobbly, holographic rubber components for Flutter.',
      builder: (_) => const IntroductionPage(),
      sections: IntroductionPage.sections,
    ),
    DocPage(
      slug: 'installation',
      title: 'Installation',
      group: gettingStarted,
      icon: RubberIcons.download,
      description: 'Add rubber_ui to a Flutter app and wrap it in a RubberApp.',
      builder: (_) => const InstallationPage(),
      sections: InstallationPage.sections,
    ),
    DocPage(
      slug: 'components',
      title: 'Components',
      group: gettingStarted,
      icon: RubberIcons.layers,
      description: 'Every component, by category.',
      builder: (_) => const ComponentsOverviewPage(),
      sections: [for (final g in componentGroups) DocSectionRef(g.id, g.label)],
    ),
    DocPage(
      slug: 'theming',
      title: 'Theming',
      group: foundations,
      icon: RubberIcons.settings,
      description: 'Color the whole kit with a scheme, a seed color or your own tokens.',
      builder: (_) => const ThemingPage(),
      sections: ThemingPage.sections,
      apiFiles: const ['rubber_theme.dart', 'rubber_app.dart'],
    ),
    DocPage(
      slug: 'dark-mode',
      title: 'Dark mode',
      group: foundations,
      icon: RubberIcons.moon,
      description: 'Glowing rubber on a night page, and switching at runtime.',
      builder: (_) => const DarkModePage(),
      sections: DarkModePage.sections,
    ),
    DocPage(
      slug: 'colors',
      title: 'Colors',
      group: foundations,
      icon: RubberIcons.heart,
      description: 'RubberColor: presets, two-tone gradients, seeds and solids.',
      builder: (_) => const ColorsPage(),
      sections: ColorsPage.sections,
      apiFiles: const ['rubber_color.dart'],
    ),
    DocPage(
      slug: 'textures',
      title: 'Textures & finishes',
      group: foundations,
      icon: RubberIcons.star,
      description: 'The pattern inside the rubber and the shine on top of it.',
      builder: (_) => const TexturesPage(),
      sections: TexturesPage.sections,
      apiFiles: const ['rubber_surface.dart'],
    ),
    DocPage(
      slug: 'physics',
      title: 'Physics & motion',
      group: foundations,
      icon: RubberIcons.refresh,
      description: 'Soft bodies, wobble presets, controllers and the goo indicator.',
      builder: (_) => const PhysicsPage(),
      sections: PhysicsPage.sections,
      apiFiles: const ['rubber_physics.dart', 'rubber_body.dart', 'rubber_indicator.dart'],
    ),
    DocPage(
      slug: 'icons',
      title: 'Icons',
      group: foundations,
      icon: RubberIcons.image,
      description: 'About seventy icons drawn with paths: no icon font needed.',
      builder: (_) => const IconsPage(),
      sections: IconsPage.sections,
      apiFiles: const ['rubber_icons.dart'],
    ),
  ];

  final groupsById = {for (final g in componentGroups) g.id: g};
  final byGroup = <String, List<DocPage>>{};
  for (final demo in allDemos) {
    if (_guideDemos.contains(demo.slug)) continue;
    final group =
        groupsById[_componentGroup[demo.slug]] ??
        componentGroups.firstWhere((g) => g.label == demo.group, orElse: () => componentGroups.last);
    final apiFiles = _componentApiFiles[demo.slug] ?? ['${demo.slug.replaceAll('-', '_')}.dart'];
    final hasApi = apiFiles.any(apiEntries.containsKey);
    final page = DocPage(
      slug: 'components/${demo.slug}',
      title: demo.name,
      group: group,
      description: demo.description,
      demo: demo,
      apiFiles: apiFiles,
      builder: (_) => ComponentPage(slug: 'components/${demo.slug}'),
      sections: [
        const DocSectionRef('installation', 'Installation'),
        ...demoSectionRefs(demo.slug),
        if (hasApi) const DocSectionRef('api', 'API reference'),
      ],
    );
    (byGroup[group.id] ??= []).add(page);
  }
  for (final g in componentGroups) {
    final list = byGroup[g.id];
    if (list == null) continue;
    list.sort((a, b) => a.title.compareTo(b.title));
    pages.addAll(list);
  }
  return pages;
}

/// Every page, in sidebar order.
final List<DocPage> docPages = _buildPages();

final Map<String, DocPage> _bySlug = {for (final p in docPages) p.slug: p};

DocPage? pageForSlug(String slug) => _bySlug[slug];

/// Groups in sidebar order, with their pages.
List<(DocGroup, List<DocPage>)> get docGroups {
  final out = <(DocGroup, List<DocPage>)>[];
  for (final p in docPages) {
    if (out.isEmpty || out.last.$1 != p.group) {
      out.add((p.group, [p]));
    } else {
      out.last.$2.add(p);
    }
  }
  return out;
}

/// Component pages of [group].
List<DocPage> componentsIn(DocGroup group) => [
  for (final p in docPages)
    if (p.isComponent && p.group == group) p,
];

/// All public API names documented on [page] (for search).
List<String> apiNamesFor(DocPage page) => [for (final f in page.apiFiles) ...?apiEntries[f]?.map((e) => e.name)];
