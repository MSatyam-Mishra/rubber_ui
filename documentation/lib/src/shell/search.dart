import 'package:flutter/widgets.dart';
import 'package:rubber_ui/rubber_ui.dart';

import '../registry.dart';

/// Opens the command palette with every page, section and API name.
Future<void> showDocsSearch(BuildContext context, {required void Function(String slug, String? section) onGo}) async {
  final groups = <RubberCommandEntry>[];
  for (final (group, pages) in docGroups) {
    groups.add(
      RubberCommandGroup(
        heading: group.label,
        items: [
          for (final p in pages)
            RubberCommandItem(
              label: p.title,
              icon: RubberIcon(p.icon ?? group.icon),
              keywords: [group.label, ...p.sections.map((s) => s.title), ...apiNamesFor(p)],
              onSelected: () => onGo(p.slug, null),
            ),
        ],
      ),
    );
  }
  // Every example and heading, e.g. "Button › Sizes".
  groups.add(
    RubberCommandGroup(
      heading: 'Sections',
      items: [
        for (final p in docPages)
          for (final s in p.sections)
            if (s.id != 'installation')
              RubberCommandItem(
                label: '${p.title} › ${s.title}',
                icon: const RubberIcon(RubberIcons.alignLeft),
                onSelected: () => onGo(p.slug, s.id),
              ),
      ],
    ),
  );
  await showRubberCommandDialog(
    context: context,
    placeholder: 'Search components, guides, examples and APIs...',
    emptyText: 'Nothing squishy matches that.',
    width: 620,
    maxHeight: 420,
    children: groups,
  );
}
