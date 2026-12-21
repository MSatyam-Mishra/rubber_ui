import 'package:flutter/widgets.dart';
import 'package:rubber_ui/rubber_ui.dart';

import '../gallery.dart';

const Demo dataTableDemo = Demo(
  name: 'Data Table',
  group: 'Display',
  description:
      'A rubber table with filtering, sorting, row selection, column visibility, pagination and row '
      'actions. Sort chevrons flip on a spring, checkboxes pop and the row menu wobbles open.',
  builder: _build,
);

Widget _build(BuildContext context) => const _DataTableDemo();

@immutable
class _Payment {
  const _Payment(this.id, this.amount, this.status, this.email);

  final String id;
  final double amount;
  final String status;
  final String email;
}

const List<_Payment> _payments = [
  _Payment('m5gr84i9', 316, 'success', 'ken99@example.com'),
  _Payment('3u1reuv4', 242, 'success', 'Abe45@example.com'),
  _Payment('derv1ws0', 837, 'processing', 'Monserrat44@example.com'),
  _Payment('5kma53ae', 874, 'success', 'Silas22@example.com'),
  _Payment('bhqecj4p', 721, 'failed', 'carmella@example.com'),
  _Payment('p7xk21qa', 129, 'pending', 'lola.k@example.com'),
  _Payment('q9ty54ln', 455.5, 'success', 'marcus@example.com'),
  _Payment('w2re88vb', 612, 'processing', 'nina.r@example.com'),
  _Payment('z1ui09ty', 98, 'failed', 'omar_h@example.com'),
  _Payment('c4vb77xx', 1290, 'success', 'priya@example.com'),
  _Payment('h8jk65fg', 377.25, 'pending', 'quinn@example.com'),
  _Payment('n3mm02cd', 540, 'success', 'rosa.m@example.com'),
];

String _usd(double v) {
  final whole = v.truncate().toString();
  final b = StringBuffer();
  for (var i = 0; i < whole.length; i++) {
    if (i > 0 && (whole.length - i) % 3 == 0) b.write(',');
    b.write(whole[i]);
  }
  return '\$$b.${(v * 100).round().remainder(100).toString().padLeft(2, '0')}';
}

class _DataTableDemo extends StatefulWidget {
  const _DataTableDemo();

  @override
  State<_DataTableDemo> createState() => _DataTableDemoState();
}

class _DataTableDemoState extends State<_DataTableDemo> {
  String _log = 'Open a row menu with the "..." button.';
  List<_Payment> _selection = const [];

  void _say(String text) => setState(() => _log = text);

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final selectedTotal = _selection.fold(0.0, (a, p) => a + p.amount);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DemoSection(
          title: 'Payments',
          description:
              'Filter by email, sort by email or amount, select rows, hide columns, page through the '
              'results and run row actions.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              RubberDataTable<_Payment>(
                data: _payments,
                rowId: (p) => p.id,
                pageSize: 5,
                minWidth: 520,
                filterText: (p) => p.email,
                filterPlaceholder: 'Filter emails...',
                onSelectionChanged: (rows) => setState(() => _selection = rows),
                columns: [
                  RubberDataTableColumn(
                    id: 'status',
                    label: 'Status',
                    cell: (context, p) =>
                        Text(p.status[0].toUpperCase() + p.status.substring(1)),
                  ),
                  RubberDataTableColumn(
                    id: 'email',
                    label: 'Email',
                    flex: 2,
                    sortValue: (p) => p.email.toLowerCase(),
                    cell: (context, p) => Text(
                      p.email.toLowerCase(),
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                    ),
                  ),
                  RubberDataTableColumn(
                    id: 'amount',
                    label: 'Amount',
                    alignment: AlignmentDirectional.centerEnd,
                    sortValue: (p) => p.amount,
                    cell: (context, p) => Text(
                      _usd(p.amount),
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
                actions: [
                  RubberDataTableAction(
                    label: 'Copy payment ID',
                    icon: RubberIcons.copy,
                    onSelected: (p) => _say('Copied payment ID ${p.id}.'),
                  ),
                  RubberDataTableAction(
                    label: 'View customer',
                    icon: RubberIcons.user,
                    separatorBefore: true,
                    onSelected: (p) => _say('Viewing customer ${p.email}.'),
                  ),
                  RubberDataTableAction(
                    label: 'View payment details',
                    icon: RubberIcons.creditCard,
                    onSelected: (p) => _say(
                      'Payment ${p.id}: ${_usd(p.amount)}, ${p.status}.',
                    ),
                  ),
                  RubberDataTableAction(
                    label: 'Refund',
                    icon: RubberIcons.refresh,
                    destructive: true,
                    separatorBefore: true,
                    onSelected: (p) => _say(
                      'Refund of ${_usd(p.amount)} requested for ${p.id}.',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              DemoCaption(_log),
              const SizedBox(height: 4),
              DemoCaption(
                _selection.isEmpty
                    ? 'No payments selected.'
                    : '${_selection.length} selected, ${_usd(selectedTotal)} in total.',
              ),
            ],
          ),
        ),
        DemoSection(
          title: 'Without selection',
          description: 'Read-only columns, striped rows, sorted by amount (descending) from the start.',
          child: RubberDataTable<_Payment>(
            data: _payments,
            rowId: (p) => p.id,
            selectable: false,
            striped: true,
            pageSize: 4,
            initialSortColumn: 'amount',
            initialSortAscending: false,
            minWidth: 420,
            columns: [
              RubberDataTableColumn(
                id: 'id',
                label: 'Payment',
                hideable: false,
                cell: (context, p) => Text(p.id),
              ),
              RubberDataTableColumn(
                id: 'status',
                label: 'Status',
                sortValue: (p) => p.status,
                cell: (context, p) => Text(
                  p.status,
                  style: TextStyle(color: theme.mutedForeground),
                ),
              ),
              RubberDataTableColumn(
                id: 'amount',
                label: 'Amount',
                alignment: AlignmentDirectional.centerEnd,
                sortValue: (p) => p.amount,
                cell: (context, p) => Text(_usd(p.amount)),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
