import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:rubber_ui/rubber_ui.dart';

import '../gallery.dart';

const Demo skeletonDemo = Demo(
  name: 'Skeleton',
  group: 'Display',
  description:
      'A placeholder shown while content loads: rubber wells pressed into the page that breathe gently '
      'while one glossy band of light sweeps across every skeleton on screen.',
  builder: _build,
);

Widget _build(BuildContext context) => const _SkeletonDemo();

class _SkeletonDemo extends StatefulWidget {
  const _SkeletonDemo();

  @override
  State<_SkeletonDemo> createState() => _SkeletonDemoState();
}

class _SkeletonDemoState extends State<_SkeletonDemo> {
  bool _loading = true;
  Timer? _timer;

  void _reload() {
    _timer?.cancel();
    setState(() => _loading = true);
    _timer = Timer(const Duration(milliseconds: 2200), () {
      if (mounted) setState(() => _loading = false);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const DemoSection(
          title: 'Profile',
          child: Row(
            children: [
              RubberSkeleton.circle(size: 52),
              SizedBox(width: 16),
              Flexible(
                child: SizedBox(
                  width: 260,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      RubberSkeleton(height: 15),
                      SizedBox(height: 10),
                      FractionallySizedBox(
                        widthFactor: 0.75,
                        child: RubberSkeleton(height: 15),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        DemoSection(
          title: 'Card',
          child: Align(
            alignment: Alignment.centerLeft,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 340),
              child: const RubberCard(
                padding: EdgeInsets.all(18),
                gap: 14,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    RubberSkeleton(height: 150, borderRadius: 14),
                    SizedBox(height: 16),
                    RubberSkeleton(height: 16),
                    SizedBox(height: 10),
                    FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: 0.6,
                      child: RubberSkeleton(height: 16),
                    ),
                    SizedBox(height: 18),
                    Row(
                      children: [
                        RubberSkeleton(width: 90, height: 32, circle: true),
                        SizedBox(width: 10),
                        RubberSkeleton(width: 70, height: 32, circle: true),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        DemoSection(
          title: 'List',
          description: 'Skeletons are painted, not simulated, so a long list of them stays cheap.',
          child: Column(
            children: [
              for (var i = 0; i < 5; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Row(
                    children: [
                      const RubberSkeleton.circle(size: 40),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            FractionallySizedBox(
                              widthFactor: 0.45 + 0.1 * (i % 3),
                              child: const RubberSkeleton(height: 13),
                            ),
                            const SizedBox(height: 8),
                            FractionallySizedBox(
                              widthFactor: 0.8 - 0.08 * (i % 2),
                              child: const RubberSkeleton(height: 11),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 14),
                      const RubberSkeleton(width: 56, height: 26, circle: true),
                    ],
                  ),
                ),
            ],
          ),
        ),
        DemoSection(
          title: 'Loading, then loaded',
          description: 'Toggle between the placeholder and the real content.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DemoWrap(
                children: [
                  RubberButton(
                    size: RubberButtonSize.sm,
                    variant: RubberButtonVariant.secondary,
                    onPressed: () => setState(() => _loading = !_loading),
                    child: Text(_loading ? 'Show content' : 'Show skeleton'),
                  ),
                  RubberButton(
                    size: RubberButtonSize.sm,
                    variant: RubberButtonVariant.outline,
                    leading: const RubberIcon(RubberIcons.refresh),
                    onPressed: _reload,
                    child: const Text('Reload (2 s)'),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  child: _loading
                      ? const _ProfileSkeleton(key: ValueKey('skeleton'))
                      : const _Profile(key: ValueKey('profile')),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ProfileSkeleton extends StatelessWidget {
  const _ProfileSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading profile',
      child: const RubberCard(
        padding: EdgeInsets.all(20),
        gap: 16,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                RubberSkeleton.circle(size: 48),
                SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FractionallySizedBox(
                        widthFactor: 0.55,
                        child: RubberSkeleton(height: 15),
                      ),
                      SizedBox(height: 8),
                      FractionallySizedBox(
                        widthFactor: 0.35,
                        child: RubberSkeleton(height: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: 18),
            RubberSkeleton(height: 13),
            SizedBox(height: 8),
            RubberSkeleton(height: 13),
            SizedBox(height: 8),
            FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: 0.7,
              child: RubberSkeleton(height: 13),
            ),
          ],
        ),
      ),
    );
  }
}

class _Profile extends StatelessWidget {
  const _Profile({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    return RubberCard(
      padding: const EdgeInsets.all(20),
      gap: 16,
      entrance: RubberEntrance.jiggle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const RubberAvatar(name: 'Ada Lovelace', size: 48),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Ada Lovelace', style: theme.typography.large),
                    Text(
                      '@ada \u00b7 Analyst',
                      style: theme.typography.muted.copyWith(fontSize: 13),
                    ),
                  ],
                ),
              ),
              const RubberBadge(
                variant: RubberBadgeVariant.success,
                child: Text('Online'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Text(
            'Writes programs for engines that do not exist yet. Currently teaching a rubber duck to compute '
            'Bernoulli numbers, with mixed results.',
            style: TextStyle(height: 1.55),
          ),
        ],
      ),
    );
  }
}
