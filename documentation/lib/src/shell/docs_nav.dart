import 'package:flutter/widgets.dart';

/// GlobalKeys for the linkable headings of the current page, so the table of
/// contents and the sidebar can scroll to them and track which one is in view.
class DocAnchors {
  final Map<String, GlobalKey> _keys = {};

  GlobalKey keyFor(String id) => _keys.putIfAbsent(id, () => GlobalKey(debugLabel: 'section:$id'));

  GlobalKey? existing(String id) => _keys[id];
}

/// Navigation for pages: where we are and how to go somewhere else.
class DocsNav extends InheritedWidget {
  const DocsNav({
    super.key,
    required this.slug,
    required this.anchors,
    required this.onGo,
    required this.onSearch,
    required super.child,
  });

  /// The current page.
  final String slug;
  final DocAnchors anchors;
  final void Function(String slug, String? section) onGo;
  final VoidCallback onSearch;

  /// Opens [slug] (a page path like `components/button`), optionally scrolled
  /// to the heading [section].
  void go(String slug, {String? section}) => onGo(slug, section);

  static DocsNav of(BuildContext context) {
    final nav = context.dependOnInheritedWidgetOfExactType<DocsNav>();
    assert(nav != null, 'No DocsNav above this widget.');
    return nav!;
  }

  @override
  bool updateShouldNotify(DocsNav oldWidget) => oldWidget.slug != slug || oldWidget.anchors != anchors;
}
