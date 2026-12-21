import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../foundation/rubber_body.dart';
import '../foundation/rubber_color.dart';
import '../foundation/rubber_fade.dart';
import '../foundation/rubber_surface.dart';
import '../foundation/rubber_theme.dart';

/// A text field pressed into the rubber like a well.
///
/// Built directly on [EditableText] (no Material): mouse and touch selection,
/// keyboard editing, undo, IME and autofill all work. The well jiggles when
/// it gains focus and dimples where the caret is as you type.
///
/// Set [maxLines] to null (or above 1) for multi-line text.
class RubberInput extends StatefulWidget {
  const RubberInput({
    super.key,
    this.controller,
    this.focusNode,
    this.placeholder,
    this.leading,
    this.trailing,
    this.obscureText = false,
    this.enabled = true,
    this.readOnly = false,
    this.autofocus = false,
    this.maxLines = 1,
    this.minLines,
    this.maxLength,
    this.keyboardType,
    this.textInputAction,
    this.textCapitalization = TextCapitalization.none,
    this.inputFormatters,
    this.autofillHints,
    this.onChanged,
    this.onSubmitted,
    this.onEditingComplete,
    this.onTap,
    this.invalid = false,
    this.style,
    this.textAlign = TextAlign.start,
    this.padding,
    this.color,
    this.borderRadius,
    this.semanticLabel,
    this.wobble = true,
  });

  final TextEditingController? controller;
  final FocusNode? focusNode;

  /// Hint shown while the field is empty.
  final String? placeholder;

  /// Widgets inside the well before / after the text (icons, buttons).
  final Widget? leading;
  final Widget? trailing;
  final bool obscureText;
  final bool enabled;
  final bool readOnly;
  final bool autofocus;

  /// 1 for a single line; null to grow without limit.
  final int? maxLines;
  final int? minLines;

  /// Maximum number of characters (enforced; no counter is shown).
  final int? maxLength;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final TextCapitalization textCapitalization;
  final List<TextInputFormatter>? inputFormatters;
  final Iterable<String>? autofillHints;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onEditingComplete;
  final VoidCallback? onTap;

  /// Draws a destructive ring (validation failed).
  final bool invalid;
  final TextStyle? style;
  final TextAlign textAlign;
  final EdgeInsetsGeometry? padding;

  /// Tint of the well. Defaults to the theme's surface.
  final RubberColor? color;
  final double? borderRadius;
  final String? semanticLabel;

  /// Jiggle on focus and dimple while typing.
  final bool wobble;

  @override
  State<RubberInput> createState() => _RubberInputState();
}

class _RubberInputState extends State<RubberInput>
    implements TextSelectionGestureDetectorBuilderDelegate {
  @override
  final GlobalKey<EditableTextState> editableTextKey =
      GlobalKey<EditableTextState>();
  final GlobalKey _bodyKey = GlobalKey();
  final RubberController _body = RubberController();
  late final _GestureBuilder _gestures = _GestureBuilder(this);

  TextEditingController? _ownController;
  FocusNode? _ownFocus;
  bool _focused = false;
  bool _hovered = false;
  String _lastText = '';

  TextEditingController get _controller =>
      widget.controller ?? (_ownController ??= TextEditingController());
  FocusNode get _focus =>
      widget.focusNode ?? (_ownFocus ??= FocusNode(debugLabel: 'RubberInput'));

  @override
  bool get forcePressEnabled => false;

  @override
  bool get selectionEnabled => widget.enabled;

  @override
  void initState() {
    super.initState();
    _focus.addListener(_focusChanged);
    _controller.addListener(_textChanged);
    _lastText = _controller.text;
    _focused = _focus.hasFocus;
  }

  @override
  void didUpdateWidget(RubberInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      (oldWidget.focusNode ?? _ownFocus)?.removeListener(_focusChanged);
      _focus.addListener(_focusChanged);
    }
    if (oldWidget.controller != widget.controller) {
      (oldWidget.controller ?? _ownController)?.removeListener(_textChanged);
      _controller.addListener(_textChanged);
      _lastText = _controller.text;
    }
  }

  @override
  void dispose() {
    _focus.removeListener(_focusChanged);
    _controller.removeListener(_textChanged);
    _ownController?.dispose();
    _ownFocus?.dispose();
    super.dispose();
  }

  void _focusChanged() {
    if (_focus.hasFocus == _focused) return;
    setState(() => _focused = _focus.hasFocus);
    if (_focused && widget.wobble) _body.jiggle(0.35);
  }

  void _textChanged() {
    final text = _controller.text;
    if (text == _lastText) return;
    final grew = text.length > _lastText.length;
    _lastText = text;
    setState(() {});
    if (widget.wobble && _focused) _dimpleAtCaret(grew ? 0.22 : -0.16);
  }

  /// Pokes the well where the caret is, so it reacts to each keystroke.
  void _dimpleAtCaret(double strength) {
    final editable = editableTextKey.currentState?.renderEditable;
    final body = _bodyKey.currentContext?.findRenderObject();
    final sel = _controller.selection;
    if (editable == null ||
        body is! RenderBox ||
        !sel.isValid ||
        !editable.attached ||
        !body.attached) {
      return;
    }
    final caret = editable.getLocalRectForCaret(
      TextPosition(offset: sel.extentOffset),
    );
    final local = body.globalToLocal(editable.localToGlobal(caret.center));
    _body.poke(Offset(local.dx, body.size.height), strength);
  }

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final color = widget.color ?? theme.surface;
    final multiline = widget.maxLines != 1;
    final textStyle = theme.textStyle
        .copyWith(fontSize: 14, height: 1.4, color: theme.foreground)
        .merge(widget.style);

    Widget field = EditableText(
      key: editableTextKey,
      controller: _controller,
      focusNode: _focus,
      readOnly: widget.readOnly || !widget.enabled,
      obscureText: widget.obscureText,
      autofocus: widget.autofocus,
      style: textStyle,
      textAlign: widget.textAlign,
      cursorColor: theme.glow ? theme.primary.colors.first : theme.primary.deep,
      cursorWidth: 2,
      cursorRadius: const Radius.circular(2),
      cursorOpacityAnimates: true,
      backgroundCursorColor: theme.mutedForeground,
      selectionColor: theme.focusRing.withValues(
        alpha: theme.glow ? 0.45 : 0.3,
      ),
      maxLines: widget.obscureText ? 1 : widget.maxLines,
      minLines: widget.obscureText ? null : widget.minLines,
      keyboardType:
          widget.keyboardType ??
          (multiline ? TextInputType.multiline : TextInputType.text),
      textInputAction: widget.textInputAction,
      textCapitalization: widget.textCapitalization,
      inputFormatters: [
        if (widget.maxLength != null)
          LengthLimitingTextInputFormatter(widget.maxLength),
        ...?widget.inputFormatters,
      ],
      autofillHints: widget.autofillHints,
      onChanged: widget.onChanged,
      onSubmitted: widget.onSubmitted,
      onEditingComplete: widget.onEditingComplete,
      rendererIgnoresPointer: true,
      enableInteractiveSelection: widget.enabled,
      keyboardAppearance: theme.brightness,
      scrollPadding: const EdgeInsets.all(24),
    );

    final empty = _controller.text.isEmpty;
    if (widget.placeholder != null) {
      field = Stack(
        children: [
          if (empty)
            Positioned.fill(
              child: IgnorePointer(
                child: Text(
                  widget.placeholder!,
                  maxLines: multiline ? null : 1,
                  overflow: multiline ? null : TextOverflow.ellipsis,
                  textAlign: widget.textAlign,
                  style: textStyle.copyWith(
                    color: theme.mutedForeground.withValues(alpha: 0.85),
                  ),
                ),
              ),
            ),
          field,
        ],
      );
    }

    field = Row(
      crossAxisAlignment: multiline
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.center,
      children: [
        if (widget.leading != null) ...[
          IconTheme.merge(
            data: IconThemeData(size: 17, color: theme.mutedForeground),
            child: widget.leading!,
          ),
          const SizedBox(width: 10),
        ],
        Expanded(child: field),
        if (widget.trailing != null) ...[
          const SizedBox(width: 10),
          IconTheme.merge(
            data: IconThemeData(size: 17, color: theme.mutedForeground),
            child: widget.trailing!,
          ),
        ],
      ],
    );

    Widget body = RubberBody(
      key: _bodyKey,
      controller: _body,
      color: color,
      inset: true,
      texture: RubberTexture.none,
      borderRadius: widget.borderRadius ?? theme.radius * 0.75,
      squishiness: 0.45,
      elevation: 0,
      focused: _focused,
      ringColor: widget.invalid
          ? theme.destructive.colors.first
          : (_hovered && !_focused
                ? theme.focusRing.withValues(alpha: 0.25)
                : null),
      ringWidth: widget.invalid ? 1.6 : 1,
      padding:
          widget.padding ??
          EdgeInsets.symmetric(horizontal: 14, vertical: multiline ? 11 : 10),
      child: field,
    );

    body = _gestures.buildGestureDetector(
      behavior: HitTestBehavior.translucent,
      child: body,
    );

    return Semantics(
      label: widget.semanticLabel,
      enabled: widget.enabled,
      child: MouseRegion(
        cursor: widget.enabled
            ? SystemMouseCursors.text
            : SystemMouseCursors.forbidden,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: RubberAnimatedFade(
          opacity: widget.enabled ? 1 : 0.55,
          duration: const Duration(milliseconds: 150),
          child: IgnorePointer(ignoring: !widget.enabled, child: body),
        ),
      ),
    );
  }
}

class _GestureBuilder extends TextSelectionGestureDetectorBuilder {
  _GestureBuilder(this._state) : super(delegate: _state);

  final _RubberInputState _state;

  @override
  void onSingleTapUp(TapDragUpDetails details) {
    super.onSingleTapUp(details);
    editableText.requestKeyboard();
    _state.widget.onTap?.call();
  }
}
