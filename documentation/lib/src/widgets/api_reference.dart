import 'package:flutter/widgets.dart';
import 'package:rubber_ui/rubber_ui.dart';

import '../../generated/api.g.dart';
import '../data/models.dart';
import 'code_block.dart';
import 'doc_text.dart';
import 'doc_widgets.dart';

/// The generated API reference for [files] (library file names).
class ApiReference extends StatelessWidget {
  const ApiReference({super.key, required this.files, this.intro});

  final List<String> files;
  final String? intro;

  static int _rank(ApiEntry e) => switch (e.kind) {
    ApiKind.widget => 0,
    ApiKind.function => 1,
    ApiKind.classType => 2,
    ApiKind.enumeration => 3,
    ApiKind.typedef => 4,
  };

  @override
  Widget build(BuildContext context) {
    final entries = <ApiEntry>[
      for (final f in files)
        ...?apiEntries[f]?.where((e) => !(e.superclass?.startsWith('State<') ?? false) || e.members.isNotEmpty),
    ];
    if (entries.isEmpty) return const SizedBox.shrink();
    final sorted = [...entries];
    // Stable sort by kind.
    final order = {for (var i = 0; i < entries.length; i++) entries[i]: i};
    sorted.sort((a, b) {
      final r = _rank(a).compareTo(_rank(b));
      return r != 0 ? r : order[a]!.compareTo(order[b]!);
    });
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DocHeading(
          id: 'api',
          title: 'API reference',
          intro:
              intro ??
              'Generated from the doc comments in ${files.map((f) => 'lib/src/.../$f').join(', ')}. '
                  '${sorted.length} public ${sorted.length == 1 ? 'type' : 'types'}.',
        ),
        for (final e in sorted) _ApiEntryView(entry: e),
      ],
    );
  }
}

class _ApiEntryView extends StatelessWidget {
  const _ApiEntryView({required this.entry});

  final ApiEntry entry;

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final e = entry;
    final kindLabel = switch (e.kind) {
      ApiKind.widget => 'Widget',
      ApiKind.classType => 'Class',
      ApiKind.enumeration => 'Enum',
      ApiKind.function => 'Function',
      ApiKind.typedef => 'Typedef',
    };
    final children = <Widget>[
      Wrap(
        spacing: 10,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            '${e.name}${e.typeParameters ?? ''}',
            style: monoStyle(theme, size: 17, weight: FontWeight.w700).copyWith(height: 1.3),
          ),
          RubberBadge(
            variant: e.kind == ApiKind.widget ? RubberBadgeVariant.primary : RubberBadgeVariant.secondary,
            child: Text(kindLabel),
          ),
          if (e.superclass != null && !e.superclass!.startsWith('_'))
            Text('extends ${e.superclass}', style: monoStyle(theme, size: 12.5, color: theme.mutedForeground)),
        ],
      ),
      if (e.doc.isNotEmpty) ...[const SizedBox(height: 10), DocText(e.doc)],
    ];

    if (e.signature != null && e.kind == ApiKind.typedef) {
      children.addAll([
        const SizedBox(height: 12),
        CodeBlock('typedef ${e.name} = ${e.signature};', collapsedLines: null, showCopy: false),
      ]);
    }

    final showCtorNames = e.constructors.length > 1 || e.kind == ApiKind.function;
    for (final c in e.constructors) {
      if (e.kind == ApiKind.enumeration) continue;
      if (showCtorNames || c.doc.isNotEmpty) {
        children.addAll([
          const SizedBox(height: 18),
          Text(
            '${c.factory ? 'factory ' : ''}${c.name}(${c.params.isEmpty ? '' : '...'})',
            style: monoStyle(theme, size: 14, weight: FontWeight.w600, color: theme.focusRing),
          ),
          if (c.doc.isNotEmpty) ...[const SizedBox(height: 6), DocText(c.doc)],
        ]);
      }
      if (c.params.isNotEmpty) {
        children.addAll([const SizedBox(height: 12), _ParamsTable(params: c.params)]);
      }
    }

    if (e.values.isNotEmpty) {
      children.addAll([const SizedBox(height: 14), _NameTable(header: 'Value', rows: e.values)]);
    }
    if (e.statics.isNotEmpty) {
      children.addAll([
        const SizedBox(height: 18),
        Text('Static members', style: theme.typography.large),
        const SizedBox(height: 10),
        _NameTable(header: 'Name', rows: e.statics),
      ]);
    }
    if (e.members.isNotEmpty) {
      children.addAll([
        const SizedBox(height: 18),
        Text('Members', style: theme.typography.large),
        const SizedBox(height: 10),
        _NameTable(header: 'Signature', rows: e.members, wide: true),
      ]);
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 26),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [...children, const SizedBox(height: 26), const RubberSeparator(interactive: false)],
      ),
    );
  }
}

class _ParamsTable extends StatelessWidget {
  const _ParamsTable({required this.params});

  final List<ApiParam> params;

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final small = theme.typography.body.copyWith(fontSize: 13.5, height: 1.5);
    TextStyle mono({Color? color, FontWeight? weight}) =>
        monoStyle(theme, size: 12.5, color: color, weight: weight).copyWith(height: 1.45);
    return RubberTable(
      dense: true,
      minWidth: 640,
      columns: const [
        RubberTableColumn(header: Text('Property'), flex: 3),
        RubberTableColumn(header: Text('Type'), flex: 3),
        RubberTableColumn(header: Text('Default'), flex: 2),
        RubberTableColumn(header: Text('Description'), flex: 5),
      ],
      rows: [
        for (final p in params)
          RubberTableRow(
            cells: [
              Wrap(
                spacing: 6,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(p.name, style: mono(weight: FontWeight.w700)),
                  if (p.required)
                    RubberBadge(
                      variant: RubberBadgeVariant.destructive,
                      child: Text(p.positional ? 'positional' : 'required', style: const TextStyle(fontSize: 10.5)),
                    )
                  else if (p.positional)
                    const RubberBadge(
                      variant: RubberBadgeVariant.secondary,
                      child: Text('positional', style: TextStyle(fontSize: 10.5)),
                    ),
                ],
              ),
              Text(p.type == 'dynamic' ? 'inherited' : p.type, style: mono(color: theme.focusRing)),
              Text(_shortDefault(p) ?? '–', style: mono(color: theme.mutedForeground)),
              p.doc.isEmpty
                  ? Text('–', style: small.copyWith(color: theme.mutedForeground))
                  : DocText(p.doc, style: small, compact: true),
            ],
          ),
      ],
    );
  }
}

class _NameTable extends StatelessWidget {
  const _NameTable({required this.header, required this.rows, this.wide = false});

  final String header;
  final List<ApiValue> rows;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final small = theme.typography.body.copyWith(fontSize: 13.5, height: 1.5);
    return RubberTable(
      dense: true,
      minWidth: 560,
      columns: [
        RubberTableColumn(header: Text(header), flex: wide ? 6 : 3),
        RubberTableColumn(header: const Text('Description'), flex: wide ? 5 : 7),
      ],
      rows: [
        for (final v in rows)
          RubberTableRow(
            cells: [
              Text(v.name, style: monoStyle(theme, size: 12.5, weight: FontWeight.w600).copyWith(height: 1.45)),
              v.doc.isEmpty
                  ? Text('–', style: small.copyWith(color: theme.mutedForeground))
                  : DocText(v.doc, style: small, compact: true),
            ],
          ),
      ],
    );
  }
}

/// `RubberButtonVariant.primary` reads as `.primary` when the type already
/// says which enum it is (Dart's dot shorthand).
String? _shortDefault(ApiParam p) {
  final value = p.defaultValue;
  if (value == null) return null;
  final type = p.type.endsWith('?') ? p.type.substring(0, p.type.length - 1) : p.type;
  final prefix = '$type.';
  if (value.startsWith(prefix) && RegExp(r'^[a-z]\w*$').hasMatch(value.substring(prefix.length))) {
    return value.substring(type.length);
  }
  return value;
}
