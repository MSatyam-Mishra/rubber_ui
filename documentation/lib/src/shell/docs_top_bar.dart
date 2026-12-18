import 'package:flutter/foundation.dart' show TargetPlatform, defaultTargetPlatform;
import 'package:flutter/widgets.dart';
import 'package:rubber_ui/rubber_ui.dart';

import '../registry.dart';
import 'docs_nav.dart';
import 'theme_controls.dart';

bool get _mac => defaultTargetPlatform == TargetPlatform.macOS || defaultTargetPlatform == TargetPlatform.iOS;

/// Breadcrumb on the left; search and the theme controls on the right.
class DocsTopBar extends StatelessWidget {
  const DocsTopBar({super.key, required this.page});

  final DocPage page;

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final nav = DocsNav.of(context);
    final group = page.group;
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final compact = w < 1180;
        final tiny = w < 720;
        final crumbs = [
          RubberBreadcrumbItem(label: const Text('Docs'), onPressed: () => nav.go('introduction')),
          if (page.isComponent)
            RubberBreadcrumbItem(label: const Text('Components'), onPressed: () => nav.go('components')),
          RubberBreadcrumbItem(
            label: Text(group.label),
            onPressed: page.isComponent
                ? () => nav.go('components', section: group.id)
                : () => nav.go(docPages.firstWhere((p) => p.group == group).slug),
          ),
          RubberBreadcrumbItem(label: Text(page.title)),
        ];
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 64,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Row(
                  children: [
                    const RubberSidebarTrigger(),
                    const SizedBox(width: 6),
                    SizedBox(height: 22, child: Container(width: 1, color: theme.foreground.withValues(alpha: 0.12))),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: w < 520
                            // Phones: just the page; the sidebar shows where it lives.
                            ? Text(
                                page.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textStyle.copyWith(fontWeight: FontWeight.w600),
                              )
                            : RubberBreadcrumb(items: tiny ? crumbs.sublist(crumbs.length - 2) : crumbs),
                      ),
                    ),
                    const SizedBox(width: 12),
                    if (tiny)
                      RubberButton.icon(
                        icon: const RubberIcon(RubberIcons.search, size: 17),
                        variant: RubberButtonVariant.ghost,
                        semanticLabel: 'Search',
                        onPressed: nav.onSearch,
                      )
                    else
                      _SearchButton(onPressed: nav.onSearch, compact: compact),
                    const SizedBox(width: 10),
                    ThemeControls(compact: compact, tiny: tiny),
                  ],
                ),
              ),
            ),
            Container(height: 1, color: theme.foreground.withValues(alpha: 0.07)),
          ],
        );
      },
    );
  }
}

class _SearchButton extends StatelessWidget {
  const _SearchButton({required this.onPressed, required this.compact});

  final VoidCallback onPressed;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    return SizedBox(
      width: compact ? 128 : 230,
      child: RubberButton(
        variant: RubberButtonVariant.outline,
        size: RubberButtonSize.sm,
        onPressed: onPressed,
        leading: const RubberIcon(RubberIcons.search, size: 15),
        expand: true,
        child: Row(
          children: [
            Expanded(
              child: Text(
                compact ? 'Search' : 'Search docs...',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: theme.mutedForeground, fontWeight: FontWeight.w500),
              ),
            ),
            if (!compact) RubberKbdGroup.keys([_mac ? '⌘' : 'Ctrl', 'K'], separator: null),
          ],
        ),
      ),
    );
  }
}
