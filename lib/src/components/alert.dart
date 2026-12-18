import 'package:flutter/widgets.dart';

import '../foundation/rubber_body.dart';
import '../foundation/rubber_color.dart';
import '../foundation/rubber_icons.dart';
import '../foundation/rubber_theme.dart';

enum RubberAlertVariant { neutral, info, success, warning, destructive }

/// A callout that draws attention to a message. It lands with a splat when
/// it appears and stays squishy to the touch.
class RubberAlert extends StatelessWidget {
  const RubberAlert({
    super.key,
    this.variant = RubberAlertVariant.neutral,
    this.icon,
    this.title,
    this.description,
    this.action,
    this.color,
    this.entrance = RubberEntrance.splat,
  });

  final RubberAlertVariant variant;

  /// Leading icon. Defaults to one that matches [variant].
  final Widget? icon;
  final Widget? title;
  final Widget? description;

  /// Optional trailing widget (e.g. a close button).
  final Widget? action;

  /// Overrides the variant's rubber material.
  final RubberColor? color;
  final RubberEntrance entrance;

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final c =
        color ??
        switch (variant) {
          RubberAlertVariant.neutral => theme.surface,
          RubberAlertVariant.info => theme.info,
          RubberAlertVariant.success => theme.success,
          RubberAlertVariant.warning => theme.warning,
          RubberAlertVariant.destructive => theme.destructive,
        };
    final defaultIcon = switch (variant) {
      RubberAlertVariant.neutral => RubberIcons.terminal,
      RubberAlertVariant.info => RubberIcons.info,
      RubberAlertVariant.success => RubberIcons.circleCheck,
      RubberAlertVariant.warning => RubberIcons.triangleAlert,
      RubberAlertVariant.destructive => RubberIcons.circleAlert,
    };

    return Semantics(
      container: true,
      liveRegion: variant == RubberAlertVariant.destructive,
      child: RubberBody(
        color: c,
        entrance: entrance,
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: icon ?? RubberIcon(defaultIcon, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (title != null)
                    DefaultTextStyle.merge(
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        height: 1.3,
                      ),
                      child: title!,
                    ),
                  if (title != null && description != null)
                    const SizedBox(height: 4),
                  if (description != null)
                    DefaultTextStyle.merge(
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.45,
                        color: c.on.withValues(alpha: 0.8),
                      ),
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
