import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../foundation/rubber_body.dart';
import '../foundation/rubber_color.dart';
import '../foundation/rubber_indicator.dart';
import '../foundation/rubber_surface.dart';
import '../foundation/rubber_theme.dart';
import 'separator.dart';

/// Surface style of a [RubberItem] (or of a [RubberItemGroup]'s container).
///
/// (shadcn's "default" variant is called [plain] here, because `default` is
/// a reserved word in Dart.)
enum RubberItemVariant {
  /// No surface at rest; pressable items fade their rubber in on hover.
  plain,

  /// See-through rubber that fills in on hover.
  outline,

  /// Quiet, solid secondary rubber.
  muted,
}

/// Density of a [RubberItem].
enum RubberItemSize {
  /// Regular padding (shadcn's "default" size).
  md,

  /// Compact padding and type.
  sm,
}

/// A flexible row: leading media, a title and description, and trailing
/// actions.
///
/// With [onPressed] it becomes a pressable rubber row: its surface fades in
/// on hover and it squashes when pressed. Inside a [RubberItemGroup] items
/// have no surface of their own; the group slides one rubber highlight blob
/// to whichever item is hovered, focused or pressed.
class RubberItem extends StatefulWidget {
  const RubberItem({
    super.key,
    this.leading,
    this.icon,
    this.title,
    this.description,
    this.trailing,
    this.onPressed,
    this.variant = RubberItemVariant.plain,
    this.size = RubberItemSize.md,
    this.color,
    this.focusNode,
    this.autofocus = false,
    this.semanticLabel,
  }) : assert(
         leading == null || icon == null,
         'Give either leading or icon, not both.',
       );

  /// Media shown as is: an avatar, an image, a custom widget.
  final Widget? leading;

  /// An icon, shown on a small glossy rubber tile (use instead of [leading]).
  final Widget? icon;
  final Widget? title;

  /// Muted text under the title (up to two lines).
  final Widget? description;

  /// Actions at the end of the row (buttons, badges, a chevron).
  final Widget? trailing;

  /// Makes the whole row pressable (tap, Enter, Space). Buttons inside
  /// [trailing] still receive their own taps.
  final VoidCallback? onPressed;

  /// Surface style when standalone. Ignored inside a [RubberItemGroup].
  final RubberItemVariant variant;
  final RubberItemSize size;

  /// Overrides the variant's rubber.
  final RubberColor? color;
  final FocusNode? focusNode;
  final bool autofocus;
  final String? semanticLabel;

  @override
  State<RubberItem> createState() => _RubberItemState();
}

class _RubberItemState extends State<RubberItem> {
  final RubberController _body = RubberController();
  _RubberItemGroupState? _group;
  bool _hovered = false;
  bool _focused = false;

  bool get _enabled => widget.onPressed != null;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final group = context
        .dependOnInheritedWidgetOfExactType<_ItemGroupScope>()
        ?.state;
    if (group != _group) {
      _group?._release(this);
      _group = group;
    }
  }

  @override
  void didUpdateWidget(RubberItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_enabled && oldWidget.onPressed != null) {
      _hovered = false;
      _focused = false;
      _group?._release(this);
    }
  }

  @override
  void dispose() {
    _group?._release(this);
    super.dispose();
  }

  void _activate() {
    if (!_enabled) return;
    if (_group != null) {
      _group!._bump();
    } else {
      _body.jiggle(0.8);
    }
    widget.onPressed!();
  }

  ({
    EdgeInsets padding,
    double gap,
    double title,
    double description,
    double tile,
    double iconSize,
  })
  get _metrics => switch (widget.size) {
    RubberItemSize.md => (
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      gap: 14,
      title: 14.5,
      description: 13.5,
      tile: 40,
      iconSize: 19,
    ),
    RubberItemSize.sm => (
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      gap: 11,
      title: 14,
      description: 12.5,
      tile: 32,
      iconSize: 16,
    ),
  };

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final m = _metrics;
    final group = _group;

    Widget? media = widget.leading;
    if (widget.icon != null) {
      // On quiet secondary rubber the tile switches to surface for contrast.
      final onMuted =
          (group?.widget.variant ?? widget.variant) == RubberItemVariant.muted;
      media = _IconTile(
        size: m.tile,
        color: onMuted ? theme.surface : theme.secondary,
        glow: theme.glow,
        iconSize: m.iconSize,
        child: widget.icon!,
      );
    }

    final text = <Widget>[
      if (widget.title != null)
        DefaultTextStyle.merge(
          style: TextStyle(
            fontSize: m.title,
            fontWeight: FontWeight.w600,
            height: 1.3,
          ),
          child: widget.title!,
        ),
      if (widget.title != null && widget.description != null)
        const SizedBox(height: 2),
      if (widget.description != null)
        DefaultTextStyle.merge(
          style: TextStyle(
            fontSize: m.description,
            height: 1.4,
            color: theme.mutedForeground,
          ),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          child: widget.description!,
        ),
    ];

    final content = Row(
      children: [
        if (media != null) ...[media, SizedBox(width: m.gap)],
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: text,
          ),
        ),
        if (widget.trailing != null) ...[
          SizedBox(width: m.gap),
          IconTheme.merge(
            data: IconThemeData(size: 18, color: theme.mutedForeground),
            child: widget.trailing!,
          ),
        ],
      ],
    );

    Widget visual;
    if (group != null) {
      // The group's blob is the surface; just mark the row as a target.
      visual = Padding(padding: m.padding, child: content);
      if (_focused) {
        visual = DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(theme.radius * 0.7),
            border: Border.all(
              color: theme.focusRing.withValues(alpha: 0.85),
              width: 2,
            ),
          ),
          child: visual,
        );
      }
      visual = RubberIndicatorTarget(id: this, child: visual);
    } else {
      final variant = widget.variant;
      final color =
          widget.color ??
          (variant == RubberItemVariant.muted
              ? theme.secondary
              : theme.surface);
      final rest = switch (variant) {
        RubberItemVariant.plain => 0.0,
        RubberItemVariant.outline => 0.5,
        RubberItemVariant.muted => 1.0,
      };
      if (!_enabled && rest == 0) {
        visual = Padding(padding: m.padding, child: content);
      } else {
        final target = _enabled && (_hovered || _focused) ? 1.0 : rest;
        visual = TweenAnimationBuilder<double>(
          tween: Tween(end: target),
          duration: const Duration(milliseconds: 170),
          builder: (context, o, child) => RubberBody(
            controller: _body,
            color: color,
            padding: m.padding,
            borderRadius: theme.radius * 0.85,
            texture: RubberTexture.none,
            elevation: switch (variant) {
              RubberItemVariant.plain => 0.8 * o,
              RubberItemVariant.outline => 0.35 + 0.45 * o,
              RubberItemVariant.muted => 0.7,
            },
            surfaceOpacity: o,
            // An invisible surface does not need to animate.
            alive: o < 0.01 ? false : null,
            interactive: _enabled,
            focused: _focused,
            child: child,
          ),
          child: content,
        );
      }
    }

    if (!_enabled) {
      return Semantics(
        container: true,
        label: widget.semanticLabel,
        child: visual,
      );
    }

    return Semantics(
      button: true,
      label: widget.semanticLabel,
      child: FocusableActionDetector(
        focusNode: widget.focusNode,
        autofocus: widget.autofocus,
        mouseCursor: SystemMouseCursors.click,
        onShowFocusHighlight: (v) {
          setState(() => _focused = v);
          group?._focus(this, v);
        },
        actions: <Type, Action<Intent>>{
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              _activate();
              return null;
            },
          ),
        },
        // Plain MouseRegion: a hovered row lights up whatever the focus
        // highlight mode is.
        child: MouseRegion(
          onEnter: (_) => _setHovered(true),
          onExit: (_) => _setHovered(false),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: group == null
                ? null
                : (d) => group._press(this, d.localPosition),
            onTapUp: group == null ? null : (_) => group._press(this, null),
            onTapCancel: group == null ? null : () => group._press(this, null),
            onTap: widget.onPressed,
            child: visual,
          ),
        ),
      ),
    );
  }

  void _setHovered(bool value) {
    if (_hovered == value) return;
    setState(() => _hovered = value);
    _group?._hover(this, value);
  }
}

/// A list of [RubberItem]s separated by embossed grooves.
///
/// The group is one rubber container (see [variant]) and items inside it
/// share a single rubber highlight that slides like goo to the hovered,
/// focused or pressed item, so long lists stay cheap.
class RubberItemGroup extends StatefulWidget {
  const RubberItemGroup({
    super.key,
    required this.children,
    this.variant = RubberItemVariant.outline,
    this.separators = true,
    this.color,
    this.highlightColor,
  });

  /// Usually [RubberItem]s.
  final List<Widget> children;

  /// The container: [RubberItemVariant.plain] has none, [RubberItemVariant.outline]
  /// is surface rubber, [RubberItemVariant.muted] is quiet secondary rubber.
  final RubberItemVariant variant;

  /// Draw a groove between items.
  final bool separators;

  /// Overrides the container's rubber.
  final RubberColor? color;

  /// Rubber of the sliding highlight.
  final RubberColor? highlightColor;

  @override
  State<RubberItemGroup> createState() => _RubberItemGroupState();
}

class _RubberItemGroupState extends State<RubberItemGroup> {
  final RubberController _blob = RubberController();
  Object? _hovered;
  Object? _focused;
  Object? _pressed;

  Object? get _active => _focused ?? _pressed ?? _hovered;

  void _set(VoidCallback change) {
    if (!mounted) return;
    final before = _active;
    change();
    if (_active != before) setState(() {});
  }

  void _hover(Object item, bool on) => _set(() {
    if (on) {
      _hovered = item;
    } else if (_hovered == item) {
      _hovered = null;
    }
  });

  void _focus(Object item, bool on) => _set(() {
    if (on) {
      _focused = item;
    } else if (_focused == item) {
      _focused = null;
    }
  });

  void _press(Object item, Offset? at) {
    _set(() {
      if (at != null) {
        _pressed = item;
      } else if (_pressed == item) {
        _pressed = null;
      }
    });
    if (at != null) {
      // Same coordinates as the blob: it sits exactly on the item.
      _blob.poke(at, 0.55);
    } else {
      _blob.jiggle(0.3);
    }
  }

  void _bump() => _blob.jiggle(0.7);

  void _release(Object item) {
    if (_hovered != item && _focused != item && _pressed != item) return;
    // Called while items unmount: defer the rebuild.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _set(() {
        if (_hovered == item) _hovered = null;
        if (_focused == item) _focused = null;
        if (_pressed == item) _pressed = null;
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final variant = widget.variant;
    final children = widget.children;

    Widget list = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0 && widget.separators)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 14),
              child: RubberSeparator(),
            ),
          children[i],
        ],
      ],
    );
    list = RubberIndicator(
      active: _active,
      controller: _blob,
      color:
          widget.highlightColor ??
          (variant == RubberItemVariant.muted
              ? theme.surface
              : theme.secondary),
      texture: RubberTexture.none,
      borderRadius: theme.radius * 0.7,
      elevation: 0.6,
      child: list,
    );
    if (variant != RubberItemVariant.plain) {
      list = RubberBody(
        color:
            widget.color ??
            (variant == RubberItemVariant.muted
                ? theme.secondary
                : theme.surface),
        texture: variant == RubberItemVariant.muted ? RubberTexture.none : null,
        interactive: false,
        elevation: variant == RubberItemVariant.muted ? 0.6 : 0.9,
        padding: const EdgeInsets.all(6),
        child: list,
      );
    }
    return _ItemGroupScope(
      state: this,
      child: Semantics(container: true, explicitChildNodes: true, child: list),
    );
  }
}

class _ItemGroupScope extends InheritedWidget {
  const _ItemGroupScope({required this.state, required super.child});

  final _RubberItemGroupState state;

  @override
  bool updateShouldNotify(_ItemGroupScope oldWidget) =>
      oldWidget.state != state;
}

/// A small glossy rubber tile for item icons, painted in a few strokes (no
/// simulation) so a long list of items stays cheap.
class _IconTile extends StatelessWidget {
  const _IconTile({
    required this.size,
    required this.color,
    required this.glow,
    required this.iconSize,
    required this.child,
  });

  final double size;
  final RubberColor color;
  final bool glow;
  final double iconSize;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _TilePainter(RubberTheme.of(context).resolve(color), glow),
      child: SizedBox.square(
        dimension: size,
        child: Center(
          child: IconTheme.merge(
            data: IconThemeData(size: iconSize, color: color.on),
            child: child,
          ),
        ),
      ),
    );
  }
}

class _TilePainter extends CustomPainter {
  _TilePainter(this.color, this.glow);

  final RubberColor color;
  final bool glow;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(w * 0.28),
    );
    canvas.drawRRect(
      rrect.shift(const Offset(0, 2)),
      Paint()
        ..color = color.deep.withValues(alpha: glow ? 0.5 : 0.2)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );
    final colors = color.colors;
    canvas.drawRRect(
      rrect,
      Paint()
        ..shader = ui.Gradient.linear(Offset.zero, Offset(w, h), colors, [
          for (var i = 0; i < colors.length; i++) i / (colors.length - 1),
        ]),
    );
    canvas.drawRRect(
      rrect,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset.zero,
          Offset(0, h),
          [
            const Color(0x00000000),
            color.deep.withValues(alpha: glow ? 0.3 : 0.14),
          ],
          const [0.45, 1.0],
        ),
    );
    // Glossy lip: bright at the top-left, fading towards the bottom.
    canvas.drawRRect(
      rrect.deflate(0.7),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3
        ..shader = ui.Gradient.linear(Offset.zero, Offset(w * 0.6, h), [
          const Color(0xFFFFFFFF).withValues(alpha: glow ? 0.55 : 0.9),
          color.rim.withValues(alpha: 0.1),
        ]),
    );
    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = color.deep.withValues(alpha: glow ? 0.4 : 0.18),
    );
  }

  @override
  bool shouldRepaint(_TilePainter old) =>
      old.color != color || old.glow != glow;
}
