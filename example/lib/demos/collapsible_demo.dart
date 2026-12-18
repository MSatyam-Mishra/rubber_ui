import 'package:flutter/widgets.dart';
import 'package:rubber_ui/rubber_ui.dart';

import '../gallery.dart';

const Demo collapsibleDemo = Demo(
  name: 'Collapsible',
  group: 'Display',
  description:
      'A section that expands and collapses its content. The content springs open with a rubbery '
      'overshoot, stretching as it grows and jiggling as it settles.',
  builder: _build,
);

Widget _build(BuildContext context) => const _CollapsibleDemo();

class _CollapsibleDemo extends StatefulWidget {
  const _CollapsibleDemo();

  @override
  State<_CollapsibleDemo> createState() => _CollapsibleDemoState();
}

class _CollapsibleDemoState extends State<_CollapsibleDemo> {
  bool _advanced = false;
  final Map<String, bool> _options = {
    'Bouncy scrolling': true,
    'Glitter trails': false,
    'Squeak on press': true,
  };

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DemoSection(
          title: 'Repositories',
          child: Align(
            alignment: Alignment.centerLeft,
            child: SizedBox(
              width: 350,
              child: RubberCollapsible(
                gap: 8,
                builder: (context, open, toggle) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(left: 16),
                      child: Row(
                        children: [
                          const Expanded(
                            child: Text(
                              '@peduarte starred 3 repositories',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          RubberButton.icon(
                            icon: const RubberIcon(RubberIcons.chevronsUpDown),
                            semanticLabel: open
                                ? 'Hide repositories'
                                : 'Show repositories',
                            variant: RubberButtonVariant.ghost,
                            onPressed: toggle,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    const _RepoRow('@radix-ui/primitives'),
                  ],
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _RepoRow('@radix-ui/colors'),
                    SizedBox(height: 8),
                    _RepoRow('@stitches/react'),
                  ],
                ),
              ),
            ),
          ),
        ),
        DemoSection(
          title: 'Controlled',
          description: 'The checkbox owns the open state; the collapsible just follows it.',
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: RubberCollapsible(
              open: _advanced,
              onOpenChanged: (v) => setState(() => _advanced = v),
              gap: 14,
              builder: (context, open, toggle) => RubberCheckbox(
                value: open,
                onChanged: (_) => toggle(),
                label: const Text('Show advanced options'),
                description: Text(
                  open ? 'Careful: these get wobbly.' : 'Hidden by default.',
                ),
              ),
              child: RubberBody(
                inset: true,
                texture: RubberTexture.none,
                elevation: 0,
                interactive: false,
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final entry in _options.entries)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: RubberCheckbox(
                          value: entry.value,
                          size: 20,
                          onChanged: (v) =>
                              setState(() => _options[entry.key] = v ?? false),
                          label: Text(entry.key),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
        DemoSection(
          title: 'Order details',
          description:
              'Initially open, with a chevron that turns on the same toggle.',
          child: Align(
            alignment: Alignment.centerLeft,
            child: SizedBox(
              width: 380,
              child: RubberCard(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 18),
                child: RubberCollapsible(
                  initiallyOpen: true,
                  gap: 12,
                  builder: (context, open, toggle) => Row(
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Order #3102',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            SizedBox(height: 2),
                            RubberBadge(
                              variant: RubberBadgeVariant.success,
                              child: Text('Shipped'),
                            ),
                          ],
                        ),
                      ),
                      RubberButton(
                        variant: RubberButtonVariant.ghost,
                        size: RubberButtonSize.sm,
                        onPressed: toggle,
                        trailing: AnimatedRotation(
                          turns: open ? 0.5 : 0,
                          duration: const Duration(milliseconds: 260),
                          curve: Curves.easeOutBack,
                          child: const RubberIcon(RubberIcons.chevronDown),
                        ),
                        child: Text(open ? 'Hide' : 'Details'),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      for (final (item, price) in const [
                        ('Rubber duck, large', r'$12.00'),
                        ('Glitter refill x3', r'$7.50'),
                        ('Squeaky hammer', r'$9.99'),
                      ])
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            children: [
                              Expanded(child: Text(item)),
                              Text(
                                price,
                                style: TextStyle(color: theme.mutedForeground),
                              ),
                            ],
                          ),
                        ),
                      const RubberSeparator(margin: 4),
                      const Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Total',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                          Text(
                            r'$29.49',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// One repository row: a small slab of quiet rubber with monospace text.
class _RepoRow extends StatelessWidget {
  const _RepoRow(this.name);

  final String name;

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    return RubberBody(
      color: theme.surface,
      texture: RubberTexture.none,
      elevation: 0.6,
      borderRadius: theme.radius * 0.7,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Text(
        name,
        style: const TextStyle(
          fontFamily: 'Consolas',
          fontFamilyFallback: [
            'Cascadia Mono',
            'Menlo',
            'Roboto Mono',
            'Courier New',
            'monospace',
          ],
          fontSize: 13.5,
        ),
      ),
    );
  }
}
