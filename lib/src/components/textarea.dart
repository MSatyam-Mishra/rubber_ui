import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../foundation/rubber_color.dart';
import '../foundation/rubber_theme.dart';
import 'input.dart';

/// A multi-line text field: a [RubberInput] well that grows with its text.
///
/// It starts [minLines] tall and grows line by line up to [maxLines] (null:
/// no limit), then scrolls. With [maxLength] a character counter sits under
/// the well; it turns red at the limit and jiggles when you try to type
/// past it.
class RubberTextarea extends StatefulWidget {
  const RubberTextarea({
    super.key,
    this.controller,
    this.focusNode,
    this.placeholder,
    this.minLines = 3,
    this.maxLines,
    this.maxLength,
    this.showCounter = true,
    this.enabled = true,
    this.readOnly = false,
    this.autofocus = false,
    this.invalid = false,
    this.textCapitalization = TextCapitalization.sentences,
    this.textInputAction,
    this.inputFormatters,
    this.onChanged,
    this.onSubmitted,
    this.style,
    this.color,
    this.semanticLabel,
  }) : assert(maxLines == null || maxLines >= minLines);

  final TextEditingController? controller;
  final FocusNode? focusNode;

  /// Hint shown while the field is empty.
  final String? placeholder;

  /// Height of the empty field, in lines.
  final int minLines;

  /// The field grows up to this many lines, then scrolls. Null: no limit.
  final int? maxLines;

  /// Maximum number of characters (enforced).
  final int? maxLength;

  /// Show the "12/200" counter when [maxLength] is set.
  final bool showCounter;
  final bool enabled;
  final bool readOnly;
  final bool autofocus;

  /// Draws a destructive ring (validation failed).
  final bool invalid;
  final TextCapitalization textCapitalization;
  final TextInputAction? textInputAction;
  final List<TextInputFormatter>? inputFormatters;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final TextStyle? style;

  /// Tint of the well. Defaults to the theme's surface.
  final RubberColor? color;
  final String? semanticLabel;

  @override
  State<RubberTextarea> createState() => _RubberTextareaState();
}

class _RubberTextareaState extends State<RubberTextarea>
    with SingleTickerProviderStateMixin {
  late final AnimationController _jiggle = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
  );
  TextEditingController? _ownController;
  int _count = 0;

  TextEditingController get _controller =>
      widget.controller ?? (_ownController ??= TextEditingController());

  @override
  void initState() {
    super.initState();
    _controller.addListener(_changed);
    _count = _controller.text.characters.length;
  }

  @override
  void didUpdateWidget(RubberTextarea oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      (oldWidget.controller ?? _ownController)?.removeListener(_changed);
      _controller.addListener(_changed);
      _count = _controller.text.characters.length;
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_changed);
    _ownController?.dispose();
    _jiggle.dispose();
    super.dispose();
  }

  void _changed() {
    final count = _controller.text.characters.length;
    if (count == _count) return;
    final max = widget.maxLength;
    final hitLimit = max != null && count >= max && _count < max;
    setState(() => _count = count);
    if (hitLimit) _shake();
  }

  void _shake() {
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) return;
    if (_jiggle.isAnimating && _jiggle.value < 0.3) return;
    _jiggle.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final max = widget.maxLength;
    final input = RubberInput(
      controller: _controller,
      focusNode: widget.focusNode,
      placeholder: widget.placeholder,
      enabled: widget.enabled,
      readOnly: widget.readOnly,
      autofocus: widget.autofocus,
      maxLines: widget.maxLines,
      minLines: widget.minLines,
      keyboardType: TextInputType.multiline,
      textInputAction: widget.textInputAction,
      textCapitalization: widget.textCapitalization,
      inputFormatters: [
        if (max != null) _LimitFormatter(max, _shake),
        ...?widget.inputFormatters,
      ],
      onChanged: widget.onChanged,
      onSubmitted: widget.onSubmitted,
      invalid: widget.invalid,
      style: widget.style,
      color: widget.color,
      semanticLabel: widget.semanticLabel,
    );
    if (max == null || !widget.showCounter) return input;

    final full = _count >= max;
    final counter = AnimatedBuilder(
      animation: _jiggle,
      builder: (context, child) {
        final v = _jiggle.value;
        final active = _jiggle.isAnimating;
        final dx = active ? 5 * math.sin(v * math.pi * 7) * (1 - v) : 0.0;
        final scale = active ? 1 + 0.18 * math.sin(v * math.pi) * (1 - v) : 1.0;
        return Transform.translate(
          offset: Offset(dx, 0),
          child: Transform.scale(
            scale: scale,
            alignment: Alignment.centerRight,
            child: child,
          ),
        );
      },
      child: AnimatedDefaultTextStyle(
        duration: const Duration(milliseconds: 160),
        style: theme.typography.small.copyWith(
          color: full
              ? (theme.glow
                    ? theme.destructive.colors.first
                    : theme.destructive.deep)
              : theme.mutedForeground,
          fontWeight: full ? FontWeight.w700 : FontWeight.w500,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
        child: Text(
          '$_count/$max',
          semanticsLabel: '$_count of $max characters',
        ),
      ),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        input,
        const SizedBox(height: 6),
        Align(alignment: AlignmentDirectional.centerEnd, child: counter),
      ],
    );
  }
}

/// Enforces the character limit and reports attempts to type past it.
class _LimitFormatter extends TextInputFormatter {
  _LimitFormatter(this.max, this.onOverflow);

  final int max;
  final VoidCallback onOverflow;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.text.characters.length <= max) return newValue;
    onOverflow();
    if (oldValue.text.characters.length == max && oldValue.selection.isValid) {
      return oldValue;
    }
    final text = newValue.text.characters.take(max).toString();
    final sel = newValue.selection;
    final composing = newValue.composing;
    return TextEditingValue(
      text: text,
      selection: sel.copyWith(
        baseOffset: math.min(sel.baseOffset, text.length),
        extentOffset: math.min(sel.extentOffset, text.length),
      ),
      composing: !composing.isCollapsed && composing.end <= text.length
          ? composing
          : TextRange.empty,
    );
  }
}
