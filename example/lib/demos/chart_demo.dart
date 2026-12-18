import 'package:flutter/widgets.dart';
import 'package:rubber_ui/rubber_ui.dart';

import '../gallery.dart';

const Demo chartDemo = Demo(
  name: 'Chart',
  group: 'Display',
  description:
      'Bar, line, area and donut charts painted as glossy rubber. Bars grow in with an elastic '
      'overshoot, hovered bars bulge and dots pop, and donut segments spring outward with a wobble.',
  builder: _build,
);

const _months = ['January', 'February', 'March', 'April', 'May', 'June'];

const _visitors = [
  RubberChartSeries(name: 'Desktop', values: [186, 305, 237, 73, 209, 214]),
  RubberChartSeries(
    name: 'Mobile',
    values: [80, 200, 120, 190, 130, 140],
    color: RubberColor.bubblegum,
  ),
];

String _short(String month) => month.substring(0, 3);

Widget _build(BuildContext context) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const DemoSection(
        title: 'Bar chart',
        description: 'Grouped bars for two series. Hover a month for the rubber tooltip.',
        child: _ChartCard(
          title: 'Bar Chart - Multiple',
          subtitle: 'January - June 2024',
          footer: 'Trending up by 5.2% this month',
          child: RubberBarChart(
            labels: _months,
            series: _visitors,
            labelFormatter: _short,
          ),
        ),
      ),
      DemoSection(
        title: 'Stacked',
        child: _ChartCard(
          title: 'Bar Chart - Stacked',
          subtitle: 'Total visitors per month',
          child: RubberBarChart(
            labels: _months,
            series: _visitors,
            stacked: true,
            height: 220,
            labelFormatter: _short,
            valueFormatter: (v) => v >= 1000
                ? '${(v / 1000).toStringAsFixed(1)}k'
                : v.round().toString(),
          ),
        ),
      ),
      const DemoSection(
        title: 'Line chart',
        description: 'A glossy rubber line; the dots of the hovered month pop.',
        child: _ChartCard(
          title: 'Line Chart - Multiple',
          subtitle: 'January - June 2024',
          child: RubberLineChart(
            labels: _months,
            series: _visitors,
            labelFormatter: _short,
          ),
        ),
      ),
      const DemoSection(
        title: 'Area chart',
        description: 'Stacked areas with a holographic gradient fill.',
        child: _ChartCard(
          title: 'Area Chart - Stacked',
          subtitle: 'Showing total visitors for the last 6 months',
          child: RubberAreaChart(
            labels: _months,
            series: [
              RubberChartSeries(
                name: 'Mobile',
                values: [80, 200, 120, 190, 130, 140],
                color: RubberColor.ocean,
              ),
              RubberChartSeries(
                name: 'Desktop',
                values: [186, 305, 237, 73, 209, 214],
                color: RubberColor.grape,
              ),
            ],
            stacked: true,
            labelFormatter: _short,
          ),
        ),
      ),
      const DemoSection(
        title: 'Donut',
        description:
            'Hover a segment: it springs outward. The total sits in the hole.',
        child: _ChartCard(
          title: 'Pie Chart - Donut with Text',
          subtitle: 'January - June 2024',
          footer: 'Showing total visitors for the last 6 months',
          center: true,
          child: RubberPieChart(
            centerLabel: 'Visitors',
            slices: [
              RubberChartSlice(label: 'Chrome', value: 275),
              RubberChartSlice(label: 'Safari', value: 200),
              RubberChartSlice(label: 'Firefox', value: 287),
              RubberChartSlice(label: 'Edge', value: 173),
              RubberChartSlice(label: 'Other', value: 190),
            ],
          ),
        ),
      ),
    ],
  );
}

/// A rubber card with a title, a subtitle, the chart and a footer line.
class _ChartCard extends StatelessWidget {
  const _ChartCard({
    required this.title,
    required this.subtitle,
    required this.child,
    this.footer,
    this.center = false,
  });

  final String title;
  final String subtitle;
  final String? footer;
  final bool center;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final type = theme.typography;
    return Align(
      alignment: Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620),
        child: RubberBody(
          color: theme.surface,
          squishiness: 0.25,
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: center
                ? CrossAxisAlignment.center
                : CrossAxisAlignment.stretch,
            children: [
              Text(title, style: type.large.copyWith(color: theme.foreground)),
              const SizedBox(height: 2),
              Text(subtitle, style: type.muted.copyWith(fontSize: 13)),
              const SizedBox(height: 18),
              child,
              if (footer != null) ...[
                const SizedBox(height: 16),
                Text(footer!, style: type.muted.copyWith(fontSize: 13)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
