import 'package:flutter/widgets.dart';
import 'package:rubber_ui/rubber_ui.dart';

import '../gallery.dart';

const Demo breadcrumbDemo = Demo(
  name: 'Breadcrumb',
  group: 'Navigation',
  description:
      'Displays the path to the current resource as a hierarchy of links. Underlines twang like a '
      'plucked rubber band, chevrons wiggle as you pass them, and long trails collapse into an ellipsis popover.',
  builder: _build,
);

Widget _build(BuildContext context) => const _BreadcrumbDemo();

class _BreadcrumbDemo extends StatefulWidget {
  const _BreadcrumbDemo();

  @override
  State<_BreadcrumbDemo> createState() => _BreadcrumbDemoState();
}

class _BreadcrumbDemoState extends State<_BreadcrumbDemo> {
  String _visited = 'Nothing yet';

  RubberBreadcrumbItem _item(String label, {RubberIcons? icon}) =>
      RubberBreadcrumbItem(
        label: Text(label),
        icon: icon == null ? null : RubberIcon(icon),
        onPressed: () => setState(() => _visited = label),
      );

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DemoSection(
          title: 'Basic',
          description: 'Hover a link: its underline twangs and the chevrons beside it wiggle.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              RubberBreadcrumb(
                items: [
                  _item('Home'),
                  _item('Components'),
                  _item('Breadcrumb'),
                ],
              ),
              const SizedBox(height: 12),
              DemoCaption('Last visited: $_visited'),
            ],
          ),
        ),
        DemoSection(
          title: 'Collapsed',
          description: 'With maxItems the middle collapses; the ellipsis opens a popover listing the hidden steps.',
          child: RubberBreadcrumb(
            maxItems: 4,
            items: [
              _item('Home'),
              _item('Documentation'),
              _item('Building your application'),
              _item('Data fetching'),
              _item('Caching'),
              _item('Breadcrumb'),
            ],
          ),
        ),
        DemoSection(
          title: 'Custom separator',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              RubberBreadcrumb(
                separator: Text(
                  '/',
                  style: TextStyle(fontSize: 15, color: theme.mutedForeground),
                ),
                items: [
                  _item('Home'),
                  _item('Components'),
                  _item('Breadcrumb'),
                ],
              ),
              const SizedBox(height: 14),
              RubberBreadcrumb(
                separator: const RubberIcon(RubberIcons.dot, size: 14),
                items: [
                  _item('Settings'),
                  _item('Appearance'),
                  _item('Textures'),
                ],
              ),
            ],
          ),
        ),
        DemoSection(
          title: 'With icons',
          child: RubberBreadcrumb(
            items: [
              _item('Home', icon: RubberIcons.home),
              _item('Library', icon: RubberIcons.folder),
              _item('Rubber.png', icon: RubberIcons.image),
            ],
          ),
        ),
      ],
    );
  }
}
