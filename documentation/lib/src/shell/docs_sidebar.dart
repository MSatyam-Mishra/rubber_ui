import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/widgets.dart';
import 'package:rubber_ui/rubber_ui.dart';

import '../registry.dart';
import 'docs_nav.dart';

/// Version of the documented package (keep in step with ../pubspec.yaml).
const String rubberUiVersion = '0.1.2';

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

  bool _rail = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final rail = RubberSidebarLayout.maybeOf(context)?.rail ?? false;
    // Back from the icon rail: once the labels have sprung open, bring the
    // current page (often a component, hidden in the rail) into view.
    if (_rail && !rail) {
      Future<void>.delayed(const Duration(milliseconds: 450), () {
        if (mounted) _reveal();
      });
    }
    _rail = rail;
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
      if (!mounted || item == null || (RubberSidebarLayout.maybeOf(context)?.rail ?? false)) return;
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
    final rail = RubberSidebarLayout.maybeOf(context)?.rail ?? false;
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
            children: [
              for (final p in pages)
                // Only the current page follows the scroll, so that a new
                // section doesn't rebuild the whole sidebar.
                if (p.slug == page.slug)
                  ValueListenableBuilder<String?>(
                    key: ValueKey('${p.slug}|current'),
                    valueListenable: widget.activeSection,
                    builder: (context, active, _) => _item(nav, p, active, rail),
                  )
                else
                  _item(nav, p, null, rail),
            ],
          ),
      ],
    );
  }

  Widget _item(DocsNav nav, DocPage p, String? active, bool rail) {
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
      // Component pages have no icon, so they fold away in the icon rail;
      // there the Components page stands in for them.
      active: (current && !activeSub) || (rail && p.slug == 'components' && page.isComponent),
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

/// Fades with the sidebar's labels: shown when it is open, gone in the icon
/// rail.
class _LabelFade extends StatelessWidget {
  const _LabelFade({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final progress = RubberSidebarLayout.maybeOf(context)?.labelProgress ?? kAlwaysCompleteAnimation;
    return AnimatedBuilder(
      animation: progress,
      child: child,
      builder: (context, child) {
        final p = progress.value.clamp(0.0, 1.0);
        return IgnorePointer(
          ignoring: p < 0.5,
          child: Opacity(
            opacity: p,
            child: Transform.translate(offset: Offset(-10 * (1 - p), 0), child: child),
          ),
        );
      },
    );
  }
}

/// Logo, name and search. In the icon rail only the logo stays, centered
/// over the item icons; search lives in the top bar too.
class _Brand extends StatelessWidget {
  const _Brand();

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final nav = DocsNav.of(context);
    final progress = RubberSidebarLayout.maybeOf(context)?.labelProgress ?? kAlwaysCompleteAnimation;
    return AnimatedBuilder(
      animation: progress,
      builder: (context, child) =>
          Padding(padding: EdgeInsets.fromLTRB(6 * progress.value.clamp(0.0, 1.0), 4, 2, 4), child: child),
      child: Row(
        children: [
          RubberTooltip(
            message: 'Rubber UI',
            child: Semantics(
              link: true,
              label: 'Rubber UI home',
              child: MouseRegion(
                cursor: SystemMouseCursors.click,
                child: GestureDetector(
                  onTap: () => nav.go('introduction'),
                  child: SizedBox.square(
                    dimension: 36,
                    child: RubberBody(
                      circle: true,
                      color: theme.primary,
                      child: const Center(child: RubberIcon(RubberIcons.sparkles, size: 18)),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: _LabelFade(
              child: GestureDetector(
                onTap: () => nav.go('introduction'),
                child: MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Rubber UI',
                        maxLines: 1,
                        softWrap: false,
                        style: theme.typography.large.copyWith(fontWeight: FontWeight.w800),
                      ),
                      Text(
                        'v$rubberUiVersion · Flutter',
                        maxLines: 1,
                        softWrap: false,
                        style: theme.typography.small.copyWith(color: theme.mutedForeground, fontSize: 11.5),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          _LabelFade(
            child: RubberTooltip(
              message: 'Search (Ctrl K)',
              child: RubberButton.icon(
                icon: const RubberIcon(RubberIcons.search, size: 17),
                variant: RubberButtonVariant.ghost,
                semanticLabel: 'Search',
                onPressed: nav.onSearch,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A note at the bottom; it folds away in the icon rail.
class _Footer extends StatelessWidget {
  const _Footer();

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final progress = RubberSidebarLayout.maybeOf(context)?.labelProgress ?? kAlwaysCompleteAnimation;
    final note = Padding(
      padding: const EdgeInsets.fromLTRB(10, 6, 10, 4),
      child: Row(
        children: [
          RubberIcon(RubberIcons.heart, size: 14, color: theme.mutedForeground),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Built with rubber_ui only.\nNo Material, no Cupertino.',
              softWrap: false,
              style: theme.typography.small.copyWith(color: theme.mutedForeground, fontSize: 11.5, height: 1.4),
            ),
          ),
        ],
      ),
    );
    return AnimatedBuilder(
      animation: progress,
      child: note,
      builder: (context, child) {
        final p = progress.value.clamp(0.0, 1.0);
        return ExcludeSemantics(
          excluding: p < 0.5,
          child: ClipRect(
            child: Align(
              alignment: Alignment.bottomLeft,
              heightFactor: p,
              child: Opacity(opacity: p, child: child),
            ),
          ),
        );
      },
    );
  }
}
