import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../foundation/rubber_fade.dart';
import '../foundation/rubber_theme.dart';
import 'label.dart';

/// How a [RubberField] lays out its label and control.
enum RubberFieldOrientation {
  /// Label above the control (text fields, selects, text areas).
  vertical,

  /// Label beside the control (checkboxes, switches, radios).
  horizontal,
}

/// Ink used for validation messages and invalid labels.
Color _errorInk(RubberThemeData theme) =>
    theme.glow ? theme.destructive.colors.first : theme.destructive.deep;

/// A form control with its label, helper text and validation message.
///
/// ```dart
/// RubberField(
///   label: const Text('Email'),
///   description: const Text('We never share it.'),
///   error: emailError,
///   child: RubberInput(placeholder: 'you@example.com'),
/// )
/// ```
///
/// When [error] appears or changes, the whole field shakes like a jolted
/// block of rubber (a horizontal jiggle that leans with its speed and rings
/// down) and the message drops in under the control with a little bounce.
class RubberField extends StatefulWidget {
  const RubberField({
    super.key,
    required this.child,
    this.label,
    this.description,
    this.error,
    this.orientation = RubberFieldOrientation.vertical,
    this.trailingControl = false,
    this.labelWidth,
    this.required = false,
    this.disabled = false,
    this.focusNode,
    this.onLabelTap,
    this.shakeToken,
    this.gap = 8,
  });

  /// The control: an input, checkbox, switch, select...
  final Widget child;

  /// Caption, usually a [Text]. Rendered with [RubberLabel].
  final Widget? label;

  /// Muted helper text under the control (or under the label when horizontal).
  final Widget? description;

  /// Validation message. Non-null marks the field invalid: the label turns
  /// destructive, the message drops in and the field shakes.
  final String? error;

  final RubberFieldOrientation orientation;

  /// Horizontal only: put the control after the label (a switch at the end
  /// of a settings row) instead of before it (a checkbox).
  final bool trailingControl;

  /// Horizontal with [trailingControl]: give the label column a fixed width
  /// and let the control fill the rest (label beside a text field).
  final double? labelWidth;

  /// Adds an asterisk to the label.
  final bool required;

  /// Mutes the label (the control itself must be disabled separately).
  final bool disabled;

  /// Focused when the label is tapped.
  final FocusNode? focusNode;

  /// Called when the label is tapped (e.g. to toggle a checkbox).
  final VoidCallback? onLabelTap;

  /// Change this value (e.g. a submit counter) to shake the field again
  /// while it shows an [error]. The field also shakes on its own whenever
  /// [error] appears or changes.
  final Object? shakeToken;

  /// Space between label, control and messages.
  final double gap;

  @override
  State<RubberField> createState() => _RubberFieldState();
}

class _RubberFieldState extends State<RubberField>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 620),
  );

  @override
  void didUpdateWidget(RubberField oldWidget) {
    super.didUpdateWidget(oldWidget);
    final error = widget.error;
    if (error == null) return;
    if (error != oldWidget.error || widget.shakeToken != oldWidget.shakeToken) {
      shake();
    }
  }

  /// Plays the rubber shake.
  void shake() {
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) return;
    _shake.forward(from: 0);
  }

  @override
  void dispose() {
    _shake.dispose();
    super.dispose();
  }

  /// Horizontal offset of the shake at time [t] (0..1): a few decaying swings.
  static double _offset(double t) =>
      9 * math.exp(-4.2 * t) * math.sin(t * math.pi * 2 * 4.2) * (1 - t);

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final invalid = widget.error != null;
    final horizontal = widget.orientation == RubberFieldOrientation.horizontal;

    Widget? label;
    if (widget.label != null) {
      label = RubberLabel.rich(
        focusNode: widget.focusNode,
        onTap: widget.onLabelTap,
        required: widget.required,
        disabled: widget.disabled,
        style: TextStyle(
          color: invalid ? _errorInk(theme) : null,
          fontWeight: horizontal ? FontWeight.w500 : null,
          fontSize: horizontal ? 14 : null,
        ),
        child: widget.label!,
      );
    }

    Widget? description;
    if (widget.description != null) {
      description = DefaultTextStyle.merge(
        style: theme.textStyle.copyWith(
          fontSize: 13,
          height: 1.45,
          color: theme.mutedForeground,
        ),
        child: widget.description!,
      );
    }

    final message = _RubberFieldMessage(
      error: widget.error,
      topGap: widget.gap * 0.75,
    );

    Widget content;
    if (!horizontal) {
      content = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (label != null) ...[label, SizedBox(height: widget.gap)],
          widget.child,
          if (description != null) ...[
            SizedBox(height: widget.gap * 0.75),
            description,
          ],
          message,
        ],
      );
    } else {
      final text = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ?label,
          if (description != null) ...[
            SizedBox(height: label != null ? 3 : 0),
            description,
          ],
          message,
        ],
      );
      if (widget.trailingControl) {
        content = Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (widget.labelWidth != null)
              SizedBox(width: widget.labelWidth, child: text)
            else
              Expanded(child: text),
            const SizedBox(width: 16),
            if (widget.labelWidth != null)
              Expanded(child: widget.child)
            else
              widget.child,
          ],
        );
      } else {
        content = Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            widget.child,
            const SizedBox(width: 12),
            Flexible(
              child: Padding(
                padding: const EdgeInsets.only(top: 2),
                child: text,
              ),
            ),
          ],
        );
      }
    }

    return Semantics(
      container: true,
      child: AnimatedBuilder(
        animation: _shake,
        builder: (context, child) {
          // Always wrap in a Transform (identity at rest) so the control's
          // state survives the shake.
          final m = Matrix4.identity();
          if (_shake.isAnimating) {
            final t = _shake.value;
            final dx = _offset(t);
            // The rubber leans against its own motion: skew by the velocity.
            final v = (_offset(math.min(1, t + 0.012)) - dx) / 0.012;
            m
              ..setTranslationRaw(dx, 0, 0)
              ..setEntry(0, 1, (-v / 900).clamp(-0.06, 0.06));
          }
          return Transform(
            transform: m,
            alignment: Alignment.center,
            child: child,
          );
        },
        child: content,
      ),
    );
  }
}

/// The validation message: drops in with a bounce, collapses away.
class _RubberFieldMessage extends StatefulWidget {
  const _RubberFieldMessage({required this.error, required this.topGap});

  final String? error;
  final double topGap;

  @override
  State<_RubberFieldMessage> createState() => _RubberFieldMessageState();
}

class _RubberFieldMessageState extends State<_RubberFieldMessage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 560),
    reverseDuration: const Duration(milliseconds: 180),
    value: widget.error != null ? 1 : 0,
  );
  late String? _shown = widget.error;

  /// Whether the space under the control grows too (false when only the
  /// text of an already visible message changes).
  bool _grow = true;

  @override
  void didUpdateWidget(_RubberFieldMessage oldWidget) {
    super.didUpdateWidget(oldWidget);
    final error = widget.error;
    if (error == oldWidget.error) return;
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (error == null) {
      if (reduce) {
        _c.value = 0;
      } else {
        _c.reverse();
      }
      return;
    }
    _grow =
        oldWidget.error == null ||
        _c.status == AnimationStatus.reverse ||
        _c.value < 0.5;
    _shown = error;
    if (reduce) {
      _c.value = 1;
    } else {
      _c.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final text = Padding(
      padding: EdgeInsets.only(top: widget.topGap),
      child: Semantics(
        liveRegion: true,
        child: Text(
          _shown ?? '',
          style: theme.textStyle.copyWith(
            fontSize: 13,
            height: 1.4,
            fontWeight: FontWeight.w500,
            color: _errorInk(theme),
          ),
        ),
      ),
    );
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) {
        final t = _c.value;
        if (t <= 0.001 && widget.error == null) return const SizedBox.shrink();
        final reversing = _c.status == AnimationStatus.reverse;
        double height, opacity, dy, sy;
        if (reversing) {
          height = Curves.easeIn.transform(t);
          opacity = t;
          dy = 0;
          sy = 1;
        } else {
          height = _grow
              ? Curves.easeOutCubic.transform(math.min(1, t * 2.2))
              : 1;
          opacity = math.min(1, t * 3.5);
          // Falls from above, lands, squashes and bounces once or twice.
          final ring = math.exp(-5.5 * t) * (1 - t);
          dy = -10 * ring * math.cos(t * 15);
          sy = 1 + 0.22 * ring * math.sin(t * 15);
        }
        return ClipRect(
          clipper: const _MessageClip(),
          child: Align(
            alignment: Alignment.topLeft,
            heightFactor: height.clamp(0.0, 1.0),
            child: RubberFade(
              opacity: opacity.clamp(0.0, 1.0),
              child: Transform(
                alignment: Alignment.bottomLeft,
                transform: Matrix4.diagonal3Values(1, sy, 1)
                  ..setTranslationRaw(0, dy, 0),
                child: child,
              ),
            ),
          ),
        );
      },
      child: text,
    );
  }
}

/// Clips the collapsing message vertically but lets the drop-in bounce
/// poke out a little above.
class _MessageClip extends CustomClipper<Rect> {
  const _MessageClip();

  @override
  Rect getClip(Size size) =>
      Rect.fromLTRB(-40, -16, size.width + 40, size.height);

  @override
  bool shouldReclip(_MessageClip oldClipper) => false;
}

/// A group of related fields with a legend, like an HTML `<fieldset>`.
///
/// ```dart
/// RubberFieldSet(
///   legend: const Text('Billing address'),
///   description: const Text('The address tied to your card.'),
///   children: [RubberField(...), RubberField(...)],
/// )
/// ```
class RubberFieldSet extends StatelessWidget {
  const RubberFieldSet({
    super.key,
    required this.children,
    this.legend,
    this.description,
    this.spacing = 20,
    this.disabled = false,
  });

  final List<Widget> children;

  /// Title of the group, usually a [Text].
  final Widget? legend;

  /// Muted text under the legend.
  final Widget? description;

  /// Space between the children.
  final double spacing;

  /// Dims every control in the set and blocks input and focus.
  final bool disabled;

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    Widget body = RubberFieldGroup(spacing: spacing, children: children);
    if (disabled) {
      body = ExcludeFocus(
        child: IgnorePointer(child: RubberFade(opacity: 0.55, child: body)),
      );
    }
    return Semantics(
      container: true,
      enabled: !disabled,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (legend != null)
            DefaultTextStyle.merge(
              style: theme.typography.large.copyWith(height: 1.3),
              child: Semantics(header: true, child: legend!),
            ),
          if (description != null) ...[
            SizedBox(height: legend != null ? 4 : 0),
            DefaultTextStyle.merge(
              style: theme.textStyle.copyWith(
                fontSize: 13.5,
                color: theme.mutedForeground,
              ),
              child: description!,
            ),
          ],
          if (legend != null || description != null)
            SizedBox(height: spacing * 0.8),
          body,
        ],
      ),
    );
  }
}

/// Stacks fields (or field sets) with consistent spacing.
class RubberFieldGroup extends StatelessWidget {
  const RubberFieldGroup({
    super.key,
    required this.children,
    this.spacing = 20,
  });

  final List<Widget> children;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) SizedBox(height: spacing),
          children[i],
        ],
      ],
    );
  }
}
