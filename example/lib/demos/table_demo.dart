import 'package:flutter/widgets.dart';
import 'package:rubber_ui/rubber_ui.dart';

import '../gallery.dart';

const Demo tableDemo = Demo(
  name: 'Table',
  group: 'Display',
  description:
      'A responsive table on a rubber card with grooves between rows. One rubber blob follows the '
      'hovered row and oozes from row to row; selected rows are tinted.',
  builder: _build,
);

Widget _build(BuildContext context) => const _TableDemo();

typedef _Invoice = ({String id, String status, String method, double amount});

const List<_Invoice> _invoices = [
  (id: 'INV001', status: 'Paid', method: 'Credit Card', amount: 250),
  (id: 'INV002', status: 'Pending', method: 'PayPal', amount: 150),
  (id: 'INV003', status: 'Unpaid', method: 'Bank Transfer', amount: 350),
  (id: 'INV004', status: 'Paid', method: 'Credit Card', amount: 450),
  (id: 'INV005', status: 'Paid', method: 'PayPal', amount: 550),
  (id: 'INV006', status: 'Pending', method: 'Bank Transfer', amount: 200),
  (id: 'INV007', status: 'Unpaid', method: 'Credit Card', amount: 300),
];

String _money(double v) {
  final whole = v.truncate().toString();
  final b = StringBuffer();
  for (var i = 0; i < whole.length; i++) {
    if (i > 0 && (whole.length - i) % 3 == 0) b.write(',');
    b.write(whole[i]);
  }
  return '\$$b.${(v * 100).round().remainder(100).toString().padLeft(2, '0')}';
}

class _TableDemo extends StatefulWidget {
  const _TableDemo();

  @override
  State<_TableDemo> createState() => _TableDemoState();
}

class _TableDemoState extends State<_TableDemo> {
  final Set<String> _picked = {'INV002'};
  int? _hovered;

  static const _columns = [
    RubberTableColumn(header: Text('Invoice'), width: 92),
    RubberTableColumn(header: Text('Status')),
    RubberTableColumn(header: Text('Method'), flex: 2),
    RubberTableColumn(
      header: Text('Amount'),
      alignment: AlignmentDirectional.centerEnd,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final total = _invoices.fold(0.0, (a, i) => a + i.amount);
    final pickedTotal = _invoices
        .where((i) => _picked.contains(i.id))
        .fold(0.0, (a, i) => a + i.amount);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DemoSection(
          title: 'Invoices',
          description: 'Header, body rows, a footer with the total and a caption. Move the pointer over the rows.',
          child: RubberTable(
            caption: const Text('A list of your recent invoices.'),
            columns: _columns,
            minWidth: 440,
            onHoverChanged: (i) => setState(() => _hovered = i),
            rows: [
              for (final inv in _invoices)
                RubberTableRow(
                  cells: [
                    Text(
                      inv.id,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    Text(inv.status),
                    Text(inv.method),
                    Text(_money(inv.amount)),
                  ],
                ),
            ],
            footer: [
              const Text('Total'),
              const SizedBox(),
              const SizedBox(),
              Text(_money(total)),
            ],
          ),
        ),
        DemoSection(
          title: 'Striped, selectable rows',
          description: 'Tap rows to select them; status dots are painted, not extra rubber.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              RubberTable(
                striped: true,
                dense: true,
                minWidth: 440,
                columns: _columns,
                rows: [
                  for (final inv in _invoices)
                    RubberTableRow(
                      selected: _picked.contains(inv.id),
                      semanticLabel: 'Invoice ${inv.id}',
                      onTap: () => setState(
                        () => _picked.contains(inv.id)
                            ? _picked.remove(inv.id)
                            : _picked.add(inv.id),
                      ),
                      cells: [
                        Text(
                          inv.id,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        _Status(inv.status),
                        Text(inv.method),
                        Text(_money(inv.amount)),
                      ],
                    ),
                ],
                footer: [
                  Text('${_picked.length} selected'),
                  const SizedBox(),
                  const SizedBox(),
                  Text(_money(pickedTotal)),
                ],
              ),
              const SizedBox(height: 10),
              DemoCaption(
                _hovered == null
                    ? 'Hover the first table to see onHoverChanged.'
                    : 'Hovering ${_invoices[_hovered!].id} in the first table.',
              ),
            ],
          ),
        ),
        DemoSection(
          title: 'Plain',
          description: 'No hover blob, no footer.',
          child: RubberTable(
            hoverHighlight: false,
            color: theme.secondary,
            columns: const [
              RubberTableColumn(header: Text('Flavor')),
              RubberTableColumn(
                header: Text('Squish'),
                alignment: AlignmentDirectional.center,
              ),
              RubberTableColumn(
                header: Text('Price'),
                alignment: AlignmentDirectional.centerEnd,
              ),
            ],
            rows: const [
              RubberTableRow(
                cells: [Text('Bubblegum'), Text('High'), Text('\$4.00')],
              ),
              RubberTableRow(
                cells: [Text('Lime'), Text('Medium'), Text('\$3.50')],
              ),
              RubberTableRow(
                cells: [Text('Honey'), Text('Low'), Text('\$5.25')],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Status extends StatelessWidget {
  const _Status(this.status);

  final String status;

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final color = switch (status) {
      'Paid' => theme.success,
      'Pending' => theme.warning,
      _ => theme.destructive,
    };
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(colors: color.colors),
            boxShadow: [
              BoxShadow(
                color: color.deep.withValues(alpha: 0.35),
                blurRadius: 3,
                offset: const Offset(0, 1),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Text(status),
      ],
    );
  }
}
