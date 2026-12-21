import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../foundation/rubber_body.dart';
import '../foundation/rubber_color.dart';
import '../foundation/rubber_fade.dart';
import '../foundation/rubber_surface.dart';
import '../foundation/rubber_theme.dart';
import 'button.dart' show RubberButtonVariant;

/// Where a [RubberInputGroupAddon] sits in its [RubberInputGroup].
enum RubberInputGroupAlign {
  /// Inside the well, before the text.
  inlineStart,

  /// Inside the well, after the text.
  inlineEnd,

  /// A full-width row above the text (e.g. a header or chips).
  blockStart,

  /// A full-width row below the text (e.g. a toolbar under a message box).
  blockEnd,
}

/// Extra content inside a [RubberInputGroup]: text, icons, buttons, a
/// spinner, a keyboard hint, or a whole toolbar row.
class RubberInputGroupAddon extends StatelessWidget {
  const RubberInputGroupAddon({
    super.key,
    required this.child,
    this.align = RubberInputGroupAlign.inlineStart,
    this.padding,
  });

  final Widget child;
  final RubberInputGroupAlign align;

  /// Overrides the default spacing around the addon.
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final pad =
        padding ??
        switch (align) {
          RubberInputGroupAlign.inlineStart => const EdgeInsets.only(left: 6),
          RubberInputGroupAlign.inlineEnd => const EdgeInsets.only(right: 2),
          RubberInputGroupAlign.blockStart => const EdgeInsets.fromLTRB(
            10,
            6,
            10,
            0,
          ),
          RubberInputGroupAlign.blockEnd => const EdgeInsets.fromLTRB(
            4,
            2,
            4,
            2,
          ),
        };
    return Padding(
      padding: pad,
      child: IconTheme.merge(
        data: IconThemeData(size: 16, color: theme.mutedForeground),
        child: DefaultTextStyle.merge(
          style: TextStyle(
            color: theme.mutedForeground,
            fontSize: 13.5,
            height: 1.3,
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Muted text inside an addon, e.g. `https://`, `.com` or `USD`.
class RubberInputGroupText extends StatelessWidget {
  const RubberInputGroupText(this.text, {super.key}) : child = null;

  /// Text with arbitrary content (e.g. an icon and a word).
  const RubberInputGroupText.rich({super.key, required Widget this.child})
    : text = null;

  final String? text;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: text != null ? Text(text!, maxLines: 1, softWrap: false) : child!,
    );
  }
}

/// Size of a [RubberInputGroupButton].
enum RubberInputGroupButtonSize {
  /// 26 px tall, for text.
  xs,

  /// 30 px tall, for text.
  sm,

  /// 26 px square, for an icon.
  iconXs,

  /// 30 px square, for an icon.
  iconSm,
}

/// A compact rubber button that fits inside a [RubberInputGroup] (copy,
/// clear, show password, send...). Ghost by default: no surface until
/// hovered. Squashes when pressed and jiggles on Enter / Space.
class RubberInputGroupButton extends StatefulWidget {
  const RubberInputGroupButton({
    super.key,
    required this.child,
    this.onPressed,
    this.variant = RubberButtonVariant.ghost,
    this.size = RubberInputGroupButtonSize.xs,
    this.leading,
    this.pill = false,
    this.color,
    this.semanticLabel,
  });

  /// An icon-only button; [semanticLabel] describes it.
  const RubberInputGroupButton.icon({
    super.key,
    required Widget icon,
    required String this.semanticLabel,
    this.onPressed,
    this.variant = RubberButtonVariant.ghost,
    this.size = RubberInputGroupButtonSize.iconXs,
    this.pill = false,
    this.color,
  }) : child = icon,
       leading = null;

  final Widget child;

  /// Null disables the button.
  final VoidCallback? onPressed;
  final RubberButtonVariant variant;
  final RubberInputGroupButtonSize size;

  /// Icon before the label.
  final Widget? leading;

  /// Fully rounded ends.
  final bool pill;

  /// Overrides the variant's rubber.
  final RubberColor? color;
  final String? semanticLabel;

  @override
  State<RubberInputGroupButton> createState() => _RubberInputGroupButtonState();
}

class _RubberInputGroupButtonState extends State<RubberInputGroupButton> {
  final RubberController _body = RubberController();
  bool _hovered = false;
  bool _focused = false;

  bool get _enabled => widget.onPressed != null;

  void _press() {
    if (!_enabled) return;
    _body.jiggle(0.8);
    widget.onPressed!();
  }

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final iconOnly =
        widget.size == RubberInputGroupButtonSize.iconXs ||
        widget.size == RubberInputGroupButtonSize.iconSm;
    final small =
        widget.size == RubberInputGroupButtonSize.xs ||
        widget.size == RubberInputGroupButtonSize.iconXs;
    final height = small ? 26.0 : 30.0;
    final iconSize = small ? 15.0 : 16.0;
    final font = small ? 12.5 : 13.0;
    final variant = widget.variant;
    final color =
        widget.color ??
        switch (variant) {
          RubberButtonVariant.primary ||
          RubberButtonVariant.link => theme.primary,
          RubberButtonVariant.secondary ||
          RubberButtonVariant.ghost => theme.secondary,
          RubberButtonVariant.outline => theme.surface,
          RubberButtonVariant.destructive => theme.destructive,
        };
    final ghost =
        variant == RubberButtonVariant.ghost ||
        variant == RubberButtonVariant.link;
    final outline = variant == RubberButtonVariant.outline;
    final quiet = ghost || outline || variant == RubberButtonVariant.secondary;
    final rest = ghost ? 0.0 : (outline ? 0.55 : 1.0);
    final target = _hovered && _enabled && (ghost || outline) ? 1.0 : rest;

    Widget label = DefaultTextStyle.merge(
      style: TextStyle(
        fontSize: font,
        fontWeight: FontWeight.w600,
        height: 1.2,
      ),
      child: IconTheme.merge(
        data: IconThemeData(size: iconSize),
        child: widget.child,
      ),
    );
    if (iconOnly) {
      label = SizedBox.square(
        dimension: iconSize,
        child: Center(child: label),
      );
    } else if (widget.leading != null) {
      label = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconTheme.merge(
            data: IconThemeData(size: iconSize),
            child: widget.leading!,
          ),
          const SizedBox(width: 5),
          Flexible(child: label),
        ],
      );
    }
    final padding = iconOnly
        ? EdgeInsets.all((height - iconSize) / 2)
        : EdgeInsets.symmetric(
            horizontal: small ? 8 : 10,
            vertical: (height - 16) / 2,
          );

    final visual = TweenAnimationBuilder<double>(
      tween: Tween(end: target),
      duration: const Duration(milliseconds: 160),
      builder: (context, opacity, child) => RubberBody(
        controller: _body,
        color: color,
        padding: padding,
        circle: widget.pill,
        borderRadius: theme.radius * 0.5,
        texture: quiet ? RubberTexture.none : null,
        elevation: ghost ? opacity * 0.6 : (outline ? 0.5 : 0.8),
        interactive: _enabled,
        focused: _focused,
        surfaceOpacity: opacity,
        child: child,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: math.max(0, height - padding.vertical),
        ),
        child: Center(widthFactor: 1, heightFactor: 1, child: label),
      ),
    );

    return Semantics(
      button: true,
      enabled: _enabled,
      label: widget.semanticLabel,
      child: FocusableActionDetector(
        enabled: _enabled,
        mouseCursor: _enabled
            ? SystemMouseCursors.click
            : SystemMouseCursors.forbidden,
        onShowFocusHighlight: (v) => setState(() => _focused = v),
        onShowHoverHighlight: (v) => setState(() => _hovered = v),
        actions: <Type, Action<Intent>>{
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              _press();
              return null;
            },
          ),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _enabled ? widget.onPressed : null,
          child: RubberAnimatedFade(
            opacity: _enabled ? 1 : 0.5,
            duration: const Duration(milliseconds: 150),
            child: visual,
          ),
        ),
      ),
    );
  }
}

/// A text field with addons moulded into the same rubber well: prefixes and
/// suffixes (`https://`, `.com`), icons, inline buttons (copy, clear, show
/// password, send), a spinner, a keyboard hint, or toolbar rows above and
/// below a multi-line field.
///
/// ```dart
/// RubberInputGroup(
///   placeholder: 'example.com',
///   addons: const [
///     RubberInputGroupAddon(child: RubberInputGroupText('https://')),
///     RubberInputGroupAddon(align: RubberInputGroupAlign.inlineEnd, child: RubberInputGroupText('.com')),
///   ],
/// )
/// ```
///
/// Like [RubberInput] it is built on [EditableText]; the whole well glows
/// when the text is focused, jiggles on focus and dimples under the caret
/// as you type. Tapping anywhere on the well (except a button) focuses it.
class RubberInputGroup extends StatefulWidget {
  const RubberInputGroup({
    super.key,
    this.addons = const <RubberInputGroupAddon>[],
    this.controller,
    this.focusNode,
    this.placeholder,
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
    this.invalid = false,
    this.style,
    this.textAlign = TextAlign.start,
    this.color,
    this.borderRadius,
    this.semanticLabel,
  });

  /// Inline and block addons, laid out by their [RubberInputGroupAddon.align]
  /// in list order.
  final List<RubberInputGroupAddon> addons;
  final TextEditingController? controller;
  final FocusNode? focusNode;

  /// Hint shown while the field is empty.
  final String? placeholder;
  final bool obscureText;
  final bool enabled;
  final bool readOnly;
  final bool autofocus;

  /// 1 for a single line; null (or more than 1) for a growing text area.
  final int? maxLines;
  final int? minLines;

  /// Maximum number of characters (enforced).
  final int? maxLength;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final TextCapitalization textCapitalization;
  final List<TextInputFormatter>? inputFormatters;
  final Iterable<String>? autofillHints;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onEditingComplete;

  /// Draws a destructive ring (validation failed).
  final bool invalid;
  final TextStyle? style;
  final TextAlign textAlign;

  /// Tint of the well. Defaults to the theme's surface.
  final RubberColor? color;
  final double? borderRadius;
  final String? semanticLabel;

  @override
  State<RubberInputGroup> createState() => _RubberInputGroupState();
}

class _RubberInputGroupState extends State<RubberInputGroup>
    implements TextSelectionGestureDetectorBuilderDelegate {
  @override
  final GlobalKey<EditableTextState> editableTextKey =
      GlobalKey<EditableTextState>();
  final GlobalKey _bodyKey = GlobalKey();
  final RubberController _body = RubberController();
  late final _GroupGestureBuilder _gestures = _GroupGestureBuilder(this);

  TextEditingController? _ownController;
  FocusNode? _ownFocus;
  bool _focused = false;
  bool _hovered = false;
  String _lastText = '';

  TextEditingController get _controller =>
      widget.controller ?? (_ownController ??= TextEditingController());
  FocusNode get _focus =>
      widget.focusNode ??
      (_ownFocus ??= FocusNode(debugLabel: 'RubberInputGroup'));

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
  void didUpdateWidget(RubberInputGroup oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      (oldWidget.focusNode ?? _ownFocus)?.removeListener(_focusChanged);
      _focus.addListener(_focusChanged);
      _focused = _focus.hasFocus;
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
    if (_focused) _body.jiggle(0.35);
  }

  void _textChanged() {
    final text = _controller.text;
    if (text == _lastText) return;
    final grew = text.length > _lastText.length;
    _lastText = text;
    setState(() {});
    if (_focused) _dimpleAtCaret(grew ? 0.22 : -0.16);
  }

  /// Pokes the well under the caret, so it reacts to each keystroke.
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

  void _focusField() {
    if (!widget.enabled) return;
    if (!_focus.hasFocus) _focus.requestFocus();
    editableTextKey.currentState?.requestKeyboard();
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

    if (widget.placeholder != null) {
      field = Stack(
        children: [
          if (_controller.text.isEmpty)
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

    final starts = [
      for (final a in widget.addons)
        if (a.align == RubberInputGroupAlign.inlineStart) a,
    ];
    final ends = [
      for (final a in widget.addons)
        if (a.align == RubberInputGroupAlign.inlineEnd) a,
    ];
    final tops = [
      for (final a in widget.addons)
        if (a.align == RubberInputGroupAlign.blockStart) a,
    ];
    final bottoms = [
      for (final a in widget.addons)
        if (a.align == RubberInputGroupAlign.blockEnd) a,
    ];

    field = _gestures.buildGestureDetector(
      behavior: HitTestBehavior.translucent,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          starts.isEmpty ? 10 : 6,
          multiline ? 7 : 6,
          ends.isEmpty ? 10 : 6,
          multiline ? 7 : 6,
        ),
        child: field,
      ),
    );

    Widget content = Row(
      crossAxisAlignment: multiline
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.center,
      children: [
        ...starts,
        Expanded(child: field),
        ...ends,
      ],
    );
    if (tops.isNotEmpty || bottoms.isNotEmpty) {
      content = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [...tops, content, ...bottoms],
      );
    }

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
      padding: const EdgeInsets.all(4),
      child: IconTheme.merge(
        data: IconThemeData(size: 16, color: theme.mutedForeground),
        child: content,
      ),
    );

    body = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _focusField,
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

class _GroupGestureBuilder extends TextSelectionGestureDetectorBuilder {
  _GroupGestureBuilder(_RubberInputGroupState state) : super(delegate: state);

  @override
  void onSingleTapUp(TapDragUpDetails details) {
    super.onSingleTapUp(details);
    editableText.requestKeyboard();
  }
}
