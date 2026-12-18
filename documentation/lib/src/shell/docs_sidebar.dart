import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/widgets.dart';
import 'package:rubber_ui/rubber_ui.dart';

import '../registry.dart';
import 'docs_nav.dart';

/// Version of the documented package (keep in step with ../pubspec.yaml).
const String rubberUiVersion = '0.0.1';

/// The site navigation: collapsible groups of pages; every page opens a
/// sub-menu of its sections, and the active section follows the scroll.
class DocsSidebar extends StatefulWidget {
  const DocsSidebar({super.key, required this.page, required this.activeSection});

  final DocPage page;
  final ValueListenable<String?> activeSection;

  @override
  State<DocsSidebar> createState() => _DocsSidebarState();
}

class _DocsSidebarState extends State<DocsSidebar> {
  final GlobalKey _current = GlobalKey(debugLabel: 'current page');

  DocPage get page => widget.page;

  @override
  void initState() {
    super.initState();
    _reveal();
  }

  @override
  void didUpdateWidget(DocsSidebar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.page.slug != widget.page.slug) _reveal();
  }

  /// Scrolls the current page's item into view when it is off screen (opened
  /// from search, a link or the URL).
  void _reveal() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final item = _current.currentContext;
      if (!mounted || item == null) return;
      final box = item.findRenderObject() as RenderBox?;
      final viewport = Scrollable.maybeOf(item)?.context.findRenderObject() as RenderBox?;
      if (box == null || viewport == null || !box.attached || !viewport.attached) return;
      final top = box.localToGlobal(Offset.zero, ancestor: viewport).dy;
      if (top >= 0 && top + 44 <= viewport.size.height) return;
      Scrollable.ensureVisible(
        item,
        alignment: 0.15,
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final nav = DocsNav.of(context);
    final activeSection = widget.activeSection;
    return ValueListenableBuilder<String?>(
      valueListenable: activeSection,
      builder: (context, active, _) {
        return RubberSidebar(
          semanticLabel: 'Documentation',
          header: const _Brand(),
          footer: const _Footer(),
          children: [
            for (final (group, pages) in docGroups)
              RubberSidebarGroup(
                key: ValueKey(group.id),
                label: group.label,
                collapsible: true,
                children: [for (final p in pages) _item(nav, p, active)],
              ),
          ],
        );
      },
    );
  }

  Widget _item(DocsNav nav, DocPage p, String? active) {
    final current = p.slug == page.slug;
    final subs = [
      for (final s in p.sections)
        if (s.id != 'installation') s,
    ];
    final activeSub = current && subs.any((s) => s.id == active);
    final item = RubberSidebarItem(
      // A new key when the page becomes current, so its sub-menu opens.
      key: ValueKey('${p.slug}|$current'),
      label: p.title,
      icon: p.icon == null ? null : RubberIcon(p.icon!),
      active: current && !activeSub,
      initiallyOpen: current,
      onPressed: () => nav.go(p.slug),
      items: [
        for (final s in subs)
          RubberSidebarItem(
            label: s.title,
            active: current && s.id == active,
            onPressed: () => nav.go(p.slug, section: s.id),
          ),
      ],
    );
    return current ? KeyedSubtree(key: _current, child: item) : item;
  }
}

class _Brand extends StatelessWidget {
  const _Brand();

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final nav = DocsNav.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 4, 2, 4),
      child: Row(
        children: [
          SizedBox.square(
            dimension: 36,
            child: RubberBody(
              circle: true,
              color: theme.primary,
              child: const Center(child: RubberIcon(RubberIcons.sparkles, size: 18)),
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: GestureDetector(
              onTap: () => nav.go('introduction'),
              child: MouseRegion(
                cursor: SystemMouseCursors.click,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('Rubber UI', style: theme.typography.large.copyWith(fontWeight: FontWeight.w800)),
                    Text(
                      'v$rubberUiVersion · Flutter',
                      style: theme.typography.small.copyWith(color: theme.mutedForeground, fontSize: 11.5),
                    ),
                  ],
                ),
              ),
            ),
          ),
          RubberTooltip(
            message: 'Search (Ctrl K)',
            child: RubberButton.icon(
              icon: const RubberIcon(RubberIcons.search, size: 17),
              variant: RubberButtonVariant.ghost,
              semanticLabel: 'Search',
              onPressed: nav.onSearch,
            ),
          ),
        ],
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer();

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 6, 10, 4),
      child: Row(
        children: [
          RubberIcon(RubberIcons.heart, size: 14, color: theme.mutedForeground),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Built with rubber_ui only.\nNo Material, no Cupertino.',
              style: theme.typography.small.copyWith(color: theme.mutedForeground, fontSize: 11.5, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}
