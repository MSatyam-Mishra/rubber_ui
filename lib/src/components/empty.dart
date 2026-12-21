import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../foundation/rubber_body.dart';
import '../foundation/rubber_color.dart';
import '../foundation/rubber_physics.dart';
import '../foundation/rubber_surface.dart';
import '../foundation/rubber_theme.dart';

/// An empty state: a big rubber blob holding an icon, a title, a short
/// description and some actions.
///
/// The blob is soft jelly: it idly bobs and breathes (when the theme is
/// alive), and splats when tapped. With [outlined] the whole state sits in
/// a well pressed into the page.
class RubberEmpty extends StatefulWidget {
  const RubberEmpty({
    super.key,
    this.media,
    this.title,
    this.description,
    this.actions = const <Widget>[],
    this.footer,
    this.outlined = false,
    this.compact = false,
    this.color,
  });

  /// Icon or small image shown inside the blob (icons get a fitting size).
  final Widget? media;
  final Widget? title;
  final Widget? description;

  /// Buttons under the description, laid out in a centered wrap.
  final List<Widget> actions;

  /// Extra content under the actions (e.g. a "Learn more" link).
  final Widget? footer;

  /// Put the whole state in an inset rubber well.
  final bool outlined;

  /// Smaller blob, type and spacing (for cards and side panels).
  final bool compact;

  /// Rubber of the blob. Defaults to the theme's primary.
  final RubberColor? color;

  @override
  State<RubberEmpty> createState() => _RubberEmptyState();
}

class _RubberEmptyState extends State<RubberEmpty>
    with SingleTickerProviderStateMixin {
  late final AnimationController _bob = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3600),
  );
  final RubberController _blob = RubberController();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final alive = RubberTheme.of(context).alive && !reduce;
    if (alive && !_bob.isAnimating) {
      _bob.repeat();
    } else if (!alive && _bob.isAnimating) {
      _bob
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _bob.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final compact = widget.compact;
    final blobSize = compact ? 54.0 : 78.0;
    final iconSize = compact ? 22.0 : 32.0;

    Widget? blob;
    if (widget.media != null) {
      blob = GestureDetector(
        onTap: () => _blob.splat(0.8),
        child: SizedBox.square(
          dimension: blobSize,
          child: RubberBody(
            controller: _blob,
            circle: true,
            color: widget.color ?? theme.primary,
            wobble: RubberWobble.jelly,
            elevation: 1.1,
            entrance: RubberEntrance.splat,
            child: Center(
              child: IconTheme.merge(
                data: IconThemeData(size: iconSize),
                child: widget.media!,
              ),
            ),
          ),
        ),
      );
      blob = AnimatedBuilder(
        animation: _bob,
        child: ExcludeSemantics(child: blob),
        builder: (context, child) {
          final a = 2 * math.pi * _bob.value;
          final lift = (compact ? 3.0 : 5.0) * math.sin(a);
          // Breathe twice per bob: wider when low, taller when high.
          final breath = 0.03 * math.sin(2 * a + math.pi / 2);
          return Transform.translate(
            offset: Offset(0, -lift),
            child: Transform(
              alignment: Alignment.bottomCenter,
              transform: Matrix4.diagonal3Values(1 + breath, 1 - breath, 1),
              child: child,
            ),
          );
        },
      );
      blob = Padding(
        padding: EdgeInsets.only(top: compact ? 4 : 6),
        child: blob,
      );
    }

    final children = <Widget>[
      ?blob,
      if (widget.title != null) ...[
        SizedBox(height: blob == null ? 0 : (compact ? 14 : 22)),
        DefaultTextStyle.merge(
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: compact ? 15 : 18,
            fontWeight: FontWeight.w700,
            height: 1.3,
          ),
          child: Semantics(header: true, child: widget.title!),
        ),
      ],
      if (widget.description != null) ...[
        SizedBox(height: compact ? 4 : 6),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: DefaultTextStyle.merge(
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: compact ? 13 : 14,
              height: 1.5,
              color: theme.mutedForeground,
            ),
            child: widget.description!,
          ),
        ),
      ],
      if (widget.actions.isNotEmpty) ...[
        SizedBox(height: compact ? 14 : 22),
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 10,
          runSpacing: 10,
          children: widget.actions,
        ),
      ],
      if (widget.footer != null) ...[
        SizedBox(height: compact ? 10 : 16),
        widget.footer!,
      ],
    ];

    Widget result = Padding(
      padding: compact
          ? const EdgeInsets.all(16)
          : const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: Column(mainAxisSize: MainAxisSize.min, children: children),
    );
    if (widget.outlined) {
      result = RubberBody(
        inset: true,
        texture: RubberTexture.none,
        elevation: 0,
        interactive: false,
        borderRadius: theme.radius * 1.25,
        color: theme.surface,
        child: Center(heightFactor: 1, child: result),
      );
    } else {
      result = Center(heightFactor: 1, child: result);
    }
    return Semantics(container: true, child: result);
  }
}
