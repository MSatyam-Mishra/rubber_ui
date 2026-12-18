import 'package:flutter/widgets.dart';

import '../foundation/rubber_body.dart';
import '../foundation/rubber_color.dart';
import '../foundation/rubber_surface.dart';
import '../foundation/rubber_theme.dart';

/// A container of surface rubber with an optional header (title,
/// description and a header action), content and footer.
///
/// Cards are calm by default so that forms inside them do not wobble while
/// you use them. With [onPressed] the whole card becomes a pressable slab of
/// rubber: it lifts on hover, squashes when pressed and wobbles back. Set
/// [squishy] to make a display card react to the pointer without being
/// pressable.
///
/// Give the card a width (a [SizedBox], [ConstrainedBox] or [Expanded]):
/// its sections stretch across it.
class RubberCard extends StatefulWidget {
  const RubberCard({
    super.key,
    this.title,
    this.description,
    this.action,
    this.child,
    this.footer,
    this.onPressed,
    this.padding = const EdgeInsets.all(24),
    this.gap = 20,
    this.color,
    this.texture,
    this.finish,
    this.squishy,
    this.entrance = RubberEntrance.none,
    this.focusNode,
    this.semanticLabel,
  });

  final Widget? title;

  /// Muted text under the title.
  final Widget? description;

  /// A widget at the top-right of the header (a button, a badge, a menu).
  final Widget? action;

  /// The card's content.
  final Widget? child;

  /// Content at the bottom of the card, usually buttons in a [Row].
  final Widget? footer;

  /// Makes the whole card pressable (tap, Enter, Space).
  final VoidCallback? onPressed;
  final EdgeInsetsGeometry padding;

  /// Vertical space between header, content and footer.
  final double gap;

  /// Rubber of the card. Defaults to the theme's surface.
  final RubberColor? color;
  final RubberTexture? texture;
  final RubberFinish? finish;

  /// Whether hover and press deform the card. Defaults to true only when
  /// [onPressed] is set.
  final bool? squishy;

  /// How the card lands when it first appears.
  final RubberEntrance entrance;
  final FocusNode? focusNode;
  final String? semanticLabel;

  @override
  State<RubberCard> createState() => _RubberCardState();
}

class _RubberCardState extends State<RubberCard> {
  final RubberController _body = RubberController();
  bool _hovered = false;
  bool _focused = false;

  bool get _enabled => widget.onPressed != null;

  void _activate() {
    if (!_enabled) return;
    _body.jiggle(0.7);
    widget.onPressed!();
  }

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final color = widget.color ?? theme.surface;

    Widget? header;
    if (widget.title != null ||
        widget.description != null ||
        widget.action != null) {
      header = Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (widget.title != null)
                  DefaultTextStyle.merge(
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      height: 1.25,
                      letterSpacing: -0.2,
                    ),
                    child: Semantics(header: true, child: widget.title!),
                  ),
                if (widget.title != null && widget.description != null)
                  const SizedBox(height: 5),
                if (widget.description != null)
                  DefaultTextStyle.merge(
                    // Muted, but derived from the rubber so it reads on any color.
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.45,
                      color: color.on.withValues(alpha: 0.68),
                    ),
                    child: widget.description!,
                  ),
              ],
            ),
          ),
          if (widget.action != null) ...[
            const SizedBox(width: 12),
            widget.action!,
          ],
        ],
      );
    }

    final sections = <Widget>[?header, ?widget.child, ?widget.footer];
    final body = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < sections.length; i++) ...[
          if (i > 0) SizedBox(height: widget.gap),
          sections[i],
        ],
      ],
    );

    final lifted = _enabled && (_hovered || _focused);
    Widget card = TweenAnimationBuilder<double>(
      tween: Tween(end: lifted ? 1.6 : 1.0),
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOutBack,
      builder: (context, elevation, child) => RubberBody(
        controller: _body,
        color: color,
        texture: widget.texture,
        finish: widget.finish,
        padding: widget.padding,
        borderRadius: theme.radius * 1.25,
        elevation: elevation,
        interactive: widget.squishy ?? _enabled,
        squishiness: 0.8,
        focused: _focused,
        entrance: widget.entrance,
        child: child,
      ),
      child: body,
    );

    if (!_enabled) {
      return Semantics(
        container: true,
        label: widget.semanticLabel,
        child: card,
      );
    }

    return Semantics(
      button: true,
      label: widget.semanticLabel,
      child: FocusableActionDetector(
        focusNode: widget.focusNode,
        mouseCursor: SystemMouseCursors.click,
        onShowFocusHighlight: (v) => setState(() => _focused = v),
        actions: <Type, Action<Intent>>{
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              _activate();
              return null;
            },
          ),
        },
        child: MouseRegion(
          onEnter: (_) => setState(() => _hovered = true),
          onExit: (_) => setState(() => _hovered = false),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.onPressed,
            child: card,
          ),
        ),
      ),
    );
  }
}
