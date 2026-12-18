import 'package:flutter/widgets.dart';
import 'package:rubber_ui/rubber_ui.dart';

import '../gallery.dart';

const Demo paginationDemo = Demo(
  name: 'Pagination',
  group: 'Navigation',
  description:
      'Pagination with page navigation, next and previous links. The current page sits under one rubber '
      'blob that slides from number to number like goo and wobbles into place.',
  builder: _build,
);

Widget _build(BuildContext context) => const _PaginationDemo();

class _PaginationDemo extends StatefulWidget {
  const _PaginationDemo();

  @override
  State<_PaginationDemo> createState() => _PaginationDemoState();
}

class _Duck {
  const _Duck(this.name, this.color, this.squeak);
  final String name;
  final RubberColor color;
  final int squeak;
}

const List<String> _adjectives = [
  'Bouncy',
  'Glossy',
  'Wobbly',
  'Squishy',
  'Sparkly',
  'Jelly',
  'Stretchy',
  'Bubbly',
];
const List<String> _nouns = ['Duck', 'Blob', 'Bean', 'Drop', 'Gummy', 'Puff'];

final List<_Duck> _ducks = [
  for (var i = 0; i < 47; i++)
    _Duck(
      '${_adjectives[i % _adjectives.length]} ${_nouns[(i * 5) % _nouns.length]} #${i + 1}',
      RubberColor.palette[(i * 3) % RubberColor.palette.length],
      40 + (i * 37) % 60,
    ),
];

class _PaginationDemoState extends State<_PaginationDemo> {
  int _simple = 2;
  int _many = 12;
  int _wide = 25;
  int _listPage = 1;

  static const int _perPage = 6;

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final type = theme.typography;
    final pages = (_ducks.length / _perPage).ceil();
    final start = (_listPage - 1) * _perPage;
    final visible = _ducks.sublist(
      start,
      (start + _perPage).clamp(0, _ducks.length),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DemoSection(
          title: 'Simple',
          child: Align(
            alignment: Alignment.centerLeft,
            child: RubberPagination(
              page: _simple,
              pageCount: 5,
              onChanged: (p) => setState(() => _simple = p),
            ),
          ),
        ),
        DemoSection(
          title: 'Many pages',
          description: 'Gaps collapse into ellipses. siblingCount and boundaryCount control how many numbers stay.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              RubberPagination(
                page: _many,
                pageCount: 50,
                onChanged: (p) => setState(() => _many = p),
              ),
              const SizedBox(height: 18),
              RubberPagination(
                page: _wide,
                pageCount: 50,
                siblingCount: 2,
                boundaryCount: 2,
                showLabels: false,
                onChanged: (p) => setState(() => _wide = p),
              ),
              const SizedBox(height: 18),
              const RubberPagination(page: 3, pageCount: 8),
              const SizedBox(height: 8),
              const DemoCaption('Disabled (no onChanged).'),
            ],
          ),
        ),
        DemoSection(
          title: 'Paging a list',
          description: '47 rubber ducks, six per page.',
          child: Align(
            alignment: Alignment.topLeft,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  RubberBody(
                    color: theme.surface,
                    squishiness: 0.3,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 10,
                    ),
                    child: Column(
                      children: [
                        for (var i = 0; i < _perPage; i++) ...[
                          if (i > 0) const RubberSeparator(interactive: false),
                          SizedBox(
                            height: 48,
                            child: i < visible.length
                                ? _DuckRow(duck: visible[i])
                                : null,
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Center(
                    child: RubberPagination(
                      page: _listPage,
                      pageCount: pages,
                      onChanged: (p) => setState(() => _listPage = p),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Center(
                    child: Text(
                      'Showing ${start + 1}-${start + visible.length} of ${_ducks.length}',
                      style: type.small.copyWith(
                        color: theme.mutedForeground,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _DuckRow extends StatelessWidget {
  const _DuckRow({required this.duck});

  final _Duck duck;

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final type = theme.typography;
    return Row(
      children: [
        Container(
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(colors: duck.color.colors),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Text(
            duck.name,
            style: type.body.copyWith(fontWeight: FontWeight.w500),
            maxLines: 1,
          ),
        ),
        Text(
          '${duck.squeak} dB squeak',
          style: type.small.copyWith(
            color: theme.mutedForeground,
            fontWeight: FontWeight.w400,
          ),
        ),
      ],
    );
  }
}
