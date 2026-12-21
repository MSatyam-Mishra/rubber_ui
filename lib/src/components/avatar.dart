import 'package:flutter/physics.dart';
import 'package:flutter/widgets.dart';

import '../foundation/rubber_body.dart';
import '../foundation/rubber_color.dart';
import '../foundation/rubber_surface.dart';
import '../foundation/rubber_theme.dart';

/// A round rubber avatar: shows [image] encased in glossy rubber, or
/// initials on a holographic rubber disc while loading / when unavailable.
class RubberAvatar extends StatelessWidget {
  const RubberAvatar({
    super.key,
    this.image,
    this.name,
    this.fallback,
    this.size = 40,
    this.color,
    this.interactive = true,
    this.texture,
    this.finish,
    this.semanticLabel,
  });

  final ImageProvider? image;

  /// Used for initials and to pick a stable color.
  final String? name;

  /// Text shown instead of initials (e.g. "+3").
  final String? fallback;
  final double size;
  final RubberColor? color;
  final bool interactive;

  /// Pattern inside the disc (defaults to the theme's texture).
  final RubberTexture? texture;
  final RubberFinish? finish;
  final String? semanticLabel;

  /// "Ada Lovelace" -> "AL", "plato" -> "PL".
  static String initialsOf(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) {
      return parts.first.characters.take(2).toString().toUpperCase();
    }
    return (parts.first.characters.first + parts.last.characters.first)
        .toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final group = _RubberAvatarGroupScope.maybeOf(context);
    final c = color ?? RubberColor.pick(name ?? fallback ?? '');
    final text = fallback ?? (name != null ? initialsOf(name!) : '?');

    final fallbackWidget = Center(
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.clip,
        style: TextStyle(
          fontSize: size * 0.36,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.3,
          height: 1,
          color: c.on,
        ),
      ),
    );

    final child = image == null
        ? fallbackWidget
        : Image(
            image: image!,
            fit: BoxFit.cover,
            width: size,
            height: size,
            gaplessPlayback: true,
            frameBuilder: (context, child, frame, wasSync) =>
                (frame == null && !wasSync) ? fallbackWidget : child,
            errorBuilder: (context, error, stack) => fallbackWidget,
          );

    return Semantics(
      image: true,
      label: semanticLabel ?? name,
      child: SizedBox.square(
        dimension: size,
        child: RubberBody(
          circle: true,
          color: c,
          clipChild: image != null,
          texture: texture,
          finish: finish,
          interactive: interactive,
          elevation: 0.8,
          ringColor: group?.ringColor,
          ringWidth: group == null ? 0 : 2.5,
          child: SizedBox.expand(child: ExcludeSemantics(child: child)),
        ),
      ),
    );
  }
}

/// A row of overlapping [RubberAvatar]s that springs apart on hover.
class RubberAvatarGroup extends StatefulWidget {
  const RubberAvatarGroup({
    super.key,
    required this.children,
    this.size = 40,
    this.overlap = 0.3,
    this.max,
    this.spreadOnHover = true,
    this.ringColor,
  });

  final List<Widget> children;

  /// Size of each avatar (the group lays them out at this size).
  final double size;

  /// Fraction of each avatar hidden under the next one.
  final double overlap;

  /// Show at most this many avatars, then a "+N" avatar.
  final int? max;
  final bool spreadOnHover;

  /// Ring separating the avatars. Defaults to the page background.
  final Color? ringColor;

  @override
  State<RubberAvatarGroup> createState() => _RubberAvatarGroupState();
}

class _RubberAvatarGroupState extends State<RubberAvatarGroup>
    with SingleTickerProviderStateMixin {
  static const _spring = SpringDescription(
    mass: 1,
    stiffness: 260,
    damping: 11,
  );
  late final AnimationController _spread = AnimationController.unbounded(
    vsync: this,
  );

  void _to(double target) {
    _spread.animateWith(
      SpringSimulation(
        _spring,
        _spread.value,
        target,
        _spread.velocity,
        snapToEnd: true,
      ),
    );
  }

  @override
  void dispose() {
    _spread.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final size = widget.size;
    var items = widget.children;
    final max = widget.max;
    if (max != null && items.length > max) {
      final rest = items.length - max;
      items = [
        ...items.take(max),
        RubberAvatar(
          fallback: '+$rest',
          size: size,
          color: theme.secondary,
          texture: RubberTexture.none,
        ),
      ];
    }
    final n = items.length;

    return _RubberAvatarGroupScope(
      ringColor: widget.ringColor ?? theme.background,
      child: MouseRegion(
        onEnter: widget.spreadOnHover ? (_) => _to(1) : null,
        onExit: widget.spreadOnHover ? (_) => _to(0) : null,
        child: AnimatedBuilder(
          animation: _spread,
          builder: (context, _) {
            final closed = size * (1 - widget.overlap);
            final open = size * 1.12;
            final step = closed + (open - closed) * _spread.value;
            return SizedBox(
              width: size + step * (n - 1),
              height: size,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  for (var i = 0; i < n; i++)
                    Positioned(
                      left: i * step,
                      top: 0,
                      width: size,
                      height: size,
                      child: items[i],
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _RubberAvatarGroupScope extends InheritedWidget {
  const _RubberAvatarGroupScope({
    required this.ringColor,
    required super.child,
  });

  final Color ringColor;

  static _RubberAvatarGroupScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_RubberAvatarGroupScope>();

  @override
  bool updateShouldNotify(_RubberAvatarGroupScope oldWidget) =>
      ringColor != oldWidget.ringColor;
}
