import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/widgets.dart';
import 'package:rubber_ui/rubber_ui.dart';

import '../registry.dart';

/// "On this page": the headings of the current page. A rubber blob follows
/// the section in view.
class DocsToc extends StatelessWidget {
  const DocsToc({super.key, required this.page, required this.active, required this.onSelect});

  final DocPage page;
  final ValueListenable<String?> active;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    return RubberScrollArea(
      padding: const EdgeInsets.fromLTRB(8, 38, 22, 40),
      child: ValueListenableBuilder<String?>(
        valueListenable: active,
        builder: (context, current, _) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 12, bottom: 12),
              child: Row(
                children: [
                  RubberIcon(RubberIcons.alignLeft, size: 15, color: theme.mutedForeground),
                  const SizedBox(width: 8),
                  Text(
                    'On this page',
                    style: theme.typography.small.copyWith(fontWeight: FontWeight.w700, fontSize: 13),
                  ),
                ],
              ),
            ),
            RubberIndicator(
              active: current,
              color: theme.secondary,
              texture: RubberTexture.none,
              elevation: 0.35,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final s in page.sections)
                    RubberIndicatorTarget(
                      id: s.id,
                      child: _TocLink(title: s.title, selected: s.id == current, onTap: () => onSelect(s.id)),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TocLink extends StatefulWidget {
  const _TocLink({required this.title, required this.selected, required this.onTap});

  final String title;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_TocLink> createState() => _TocLinkState();
}

class _TocLinkState extends State<_TocLink> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final color = widget.selected ? theme.secondary.on : (_hover ? theme.foreground : theme.mutedForeground);
    return Semantics(
      link: true,
      selected: widget.selected,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Text(
              widget.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                height: 1.35,
                color: color,
                fontWeight: widget.selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
