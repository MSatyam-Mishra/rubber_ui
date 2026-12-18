import 'package:flutter/widgets.dart';
import 'package:rubber_ui/rubber_ui.dart';

import '../gallery.dart';

const Demo navigationMenuDemo = Demo(
  name: 'Navigation Menu',
  group: 'Navigation',
  description:
      'A collection of links for navigating websites. The panel stays open while you move between '
      'triggers and springs like jelly to the size of the new content, while one blob follows the hovered link.',
  builder: _build,
);

Widget _build(BuildContext context) => const _NavigationMenuDemo();

const List<(String, String)> _components = [
  (
    'Alert Dialog',
    'A modal dialog that interrupts the user with important content and expects a response.',
  ),
  (
    'Hover Card',
    'For sighted users to preview content available behind a link.',
  ),
  (
    'Progress',
    'Displays an indicator showing the completion progress of a task, typically displayed as a progress bar.',
  ),
  ('Scroll-area', 'Visually or semantically separates content.'),
  (
    'Tabs',
    'A set of layered sections of content, known as tab panels, that are displayed one at a time.',
  ),
  (
    'Tooltip',
    'A popup that displays information related to an element when it receives keyboard focus or the mouse hovers over it.',
  ),
];

class _NavigationMenuDemo extends StatefulWidget {
  const _NavigationMenuDemo();

  @override
  State<_NavigationMenuDemo> createState() => _NavigationMenuDemoState();
}

class _NavigationMenuDemoState extends State<_NavigationMenuDemo> {
  String _visited = 'nothing yet';
  String _page = 'Home';

  void _visit(String page) => setState(() => _visited = page);

  RubberNavigationMenuLink _link(String title, String description) =>
      RubberNavigationMenuLink(
        description: Text(description),
        onPressed: () => _visit(title),
        child: Text(title),
      );

  Widget _gettingStarted() {
    return SizedBox(
      width: 470,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: 170,
              child: _FeaturedCard(onPressed: () => _visit('rubber/ui')),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _link(
                    'Introduction',
                    'Re-usable rubber components built with nothing but Flutter widgets.',
                  ),
                  _link(
                    'Installation',
                    'How to add the package and wrap your app in a RubberApp.',
                  ),
                  _link(
                    'Typography',
                    'Styles for headings, paragraphs, lists and more.',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _componentsGrid() {
    return SizedBox(
      width: 484,
      child: Wrap(
        spacing: 4,
        children: [
          for (final (title, description) in _components)
            SizedBox(width: 240, child: _link(title, description)),
        ],
      ),
    );
  }

  Widget _withIcon() {
    RubberNavigationMenuLink status(String label, RubberIcons icon) =>
        RubberNavigationMenuLink(
          leading: RubberIcon(icon),
          onPressed: () => _visit(label),
          child: Text(label),
        );
    return SizedBox(
      width: 200,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          status('Backlog', RubberIcons.circleAlert),
          status('To Do', RubberIcons.circle),
          status('Done', RubberIcons.circleCheck),
        ],
      ),
    );
  }

  Widget _simpleList(List<String> titles) {
    return SizedBox(
      width: 200,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final title in titles)
            RubberNavigationMenuLink(
              active: title == _page,
              onPressed: () => setState(() => _page = title),
              child: Text(title),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DemoSection(
          title: 'Site navigation',
          description:
              'Hover a trigger, then slide to the next one: the panel keeps its place and wobbles to the '
              'new size. Tab to a trigger and press Enter or ArrowDown to walk the links with the keyboard.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              RubberNavigationMenu(
                semanticLabel: 'Site',
                children: [
                  RubberNavigationMenuItem(
                    label: const Text('Getting started'),
                    content: _gettingStarted(),
                  ),
                  RubberNavigationMenuItem(
                    label: const Text('Components'),
                    content: _componentsGrid(),
                  ),
                  RubberNavigationMenuItem(
                    label: const Text('With Icon'),
                    content: _withIcon(),
                  ),
                  RubberNavigationMenuLink(
                    onPressed: () => _visit('Docs'),
                    child: const Text('Docs'),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              DemoCaption('Visited: $_visited'),
            ],
          ),
        ),
        DemoSection(
          title: 'Centered with an active page',
          description:
              'The panel can line up under the middle of the bar. The current page is marked in the '
              'primary ink.',
          child: Column(
            children: [
              RubberNavigationMenu(
                align: RubberAlign.center,
                semanticLabel: 'Pages',
                children: [
                  RubberNavigationMenuLink(
                    active: _page == 'Home',
                    onPressed: () => setState(() => _page = 'Home'),
                    child: const Text('Home'),
                  ),
                  RubberNavigationMenuItem(
                    label: const Text('Products'),
                    content: _simpleList(const [
                      'Gloves',
                      'Boots',
                      'Bouncy balls',
                    ]),
                  ),
                  RubberNavigationMenuItem(
                    label: const Text('Company'),
                    content: _simpleList(const ['About', 'Careers', 'Press']),
                  ),
                  const RubberNavigationMenuItem(
                    enabled: false,
                    label: Text('Store'),
                    content: SizedBox(),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              DemoCaption('Current page: $_page'),
            ],
          ),
        ),
      ],
    );
  }
}

/// The big rubber card on the left of "Getting started".
class _FeaturedCard extends StatelessWidget {
  const _FeaturedCard({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    return RubberPressable(
      color: theme.primary,
      padding: const EdgeInsets.all(16),
      squishiness: 0.8,
      semanticLabel: 'rubber/ui',
      onPressed: () {
        RubberNavigationMenu.close(context);
        onPressed();
      },
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const RubberIcon(RubberIcons.sparkles, size: 26),
          const SizedBox(height: 14),
          const Text(
            'rubber/ui',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            'Wobbly holographic rubber components for Flutter. Poke everything.',
            style: TextStyle(
              fontSize: 13,
              height: 1.4,
              color: theme.primary.on.withValues(alpha: 0.8),
            ),
          ),
        ],
      ),
    );
  }
}
