import 'package:flutter/widgets.dart';

import '../foundation/slime_body.dart';
import '../foundation/slime_color.dart';
import '../foundation/slime_icons.dart';
import '../foundation/slime_theme.dart';

enum SlimeAlertVariant { neutral, info, success, warning, destructive }

/// A callout that draws attention to a message. It lands with a splat when
/// it appears and stays squishy to the touch.
class SlimeAlert extends StatelessWidget {
  const SlimeAlert({
    super.key,
    this.variant = SlimeAlertVariant.neutral,
    this.icon,
    this.title,
    this.description,
    this.action,
    this.color,
    this.entrance = SlimeEntrance.splat,
  });

  final SlimeAlertVariant variant;

  /// Leading icon. Defaults to one that matches [variant].
  final Widget? icon;
  final Widget? title;
  final Widget? description;

  /// Optional trailing widget (e.g. a close button).
  final Widget? action;

  /// Overrides the variant's rubber material.
  final SlimeColor? color;
  final SlimeEntrance entrance;

  @override
  Widget build(BuildContext context) {
    final theme = SlimeTheme.of(context);
    final c = color ??
        switch (variant) {
          SlimeAlertVariant.neutral => theme.surface,
          SlimeAlertVariant.info => theme.info,
          SlimeAlertVariant.success => theme.success,
          SlimeAlertVariant.warning => theme.warning,
          SlimeAlertVariant.destructive => theme.destructive,
        };
    final defaultIcon = switch (variant) {
      SlimeAlertVariant.neutral => SlimeIcons.terminal,
      SlimeAlertVariant.info => SlimeIcons.info,
      SlimeAlertVariant.success => SlimeIcons.circleCheck,
      SlimeAlertVariant.warning => SlimeIcons.triangleAlert,
      SlimeAlertVariant.destructive => SlimeIcons.circleAlert,
    };

    return Semantics(
      container: true,
      liveRegion: variant == SlimeAlertVariant.destructive,
      child: SlimeBody(
        color: c,
        entrance: entrance,
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: icon ?? SlimeIcon(defaultIcon, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (title != null)
                    DefaultTextStyle.merge(
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, height: 1.3),
                      child: title!,
                    ),
                  if (title != null && description != null) const SizedBox(height: 4),
                  if (description != null)
                    DefaultTextStyle.merge(
                      style: TextStyle(fontSize: 14, height: 1.45, color: c.on.withValues(alpha: 0.8)),
                      child: description!,
                    ),
                ],
              ),
            ),
            if (action != null) ...[const SizedBox(width: 12), action!],
          ],
        ),
      ),
    );
  }
}
