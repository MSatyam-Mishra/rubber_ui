import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:slime_ui/slime_ui.dart';

import '../gallery.dart';

const Demo skeletonDemo = Demo(
  name: 'Skeleton',
  group: 'Display',
  description: 'A placeholder shown while content loads: rubber wells pressed into the page that breathe gently '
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
              SlimeSkeleton.circle(size: 52),
              SizedBox(width: 16),
              Flexible(
                child: SizedBox(
                  width: 260,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SlimeSkeleton(height: 15),
                      SizedBox(height: 10),
                      FractionallySizedBox(widthFactor: 0.75, child: SlimeSkeleton(height: 15)),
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
              child: const SlimeCard(
                padding: EdgeInsets.all(18),
                gap: 14,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SlimeSkeleton(height: 150, borderRadius: 14),
                    SizedBox(height: 16),
                    SlimeSkeleton(height: 16),
                    SizedBox(height: 10),
                    FractionallySizedBox(alignment: Alignment.centerLeft, widthFactor: 0.6, child: SlimeSkeleton(height: 16)),
                    SizedBox(height: 18),
                    Row(
                      children: [
                        SlimeSkeleton(width: 90, height: 32, circle: true),
                        SizedBox(width: 10),
                        SlimeSkeleton(width: 70, height: 32, circle: true),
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
                      const SlimeSkeleton.circle(size: 40),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            FractionallySizedBox(widthFactor: 0.45 + 0.1 * (i % 3), child: const SlimeSkeleton(height: 13)),
                            const SizedBox(height: 8),
                            FractionallySizedBox(widthFactor: 0.8 - 0.08 * (i % 2), child: const SlimeSkeleton(height: 11)),
                          ],
                        ),
                      ),
                      const SizedBox(width: 14),
                      const SlimeSkeleton(width: 56, height: 26, circle: true),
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
                  SlimeButton(
                    size: SlimeButtonSize.sm,
                    variant: SlimeButtonVariant.secondary,
                    onPressed: () => setState(() => _loading = !_loading),
                    child: Text(_loading ? 'Show content' : 'Show skeleton'),
                  ),
                  SlimeButton(
                    size: SlimeButtonSize.sm,
                    variant: SlimeButtonVariant.outline,
                    leading: const SlimeIcon(SlimeIcons.refresh),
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
                  child: _loading ? const _ProfileSkeleton(key: ValueKey('skeleton')) : const _Profile(key: ValueKey('profile')),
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
      child: const SlimeCard(
        padding: EdgeInsets.all(20),
        gap: 16,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                SlimeSkeleton.circle(size: 48),
                SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FractionallySizedBox(widthFactor: 0.55, child: SlimeSkeleton(height: 15)),
                      SizedBox(height: 8),
                      FractionallySizedBox(widthFactor: 0.35, child: SlimeSkeleton(height: 12)),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: 18),
            SlimeSkeleton(height: 13),
            SizedBox(height: 8),
            SlimeSkeleton(height: 13),
            SizedBox(height: 8),
            FractionallySizedBox(alignment: Alignment.centerLeft, widthFactor: 0.7, child: SlimeSkeleton(height: 13)),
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
    final theme = SlimeTheme.of(context);
    return SlimeCard(
      padding: const EdgeInsets.all(20),
      gap: 16,
      entrance: SlimeEntrance.jiggle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const SlimeAvatar(name: 'Ada Lovelace', size: 48),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Ada Lovelace', style: theme.typography.large),
                    Text('@ada \u00b7 Analyst', style: theme.typography.muted.copyWith(fontSize: 13)),
                  ],
                ),
              ),
              const SlimeBadge(variant: SlimeBadgeVariant.success, child: Text('Online')),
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
