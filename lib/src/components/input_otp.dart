import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../foundation/rubber_body.dart';
import '../foundation/rubber_fade.dart';
import '../foundation/rubber_surface.dart';
import '../foundation/rubber_theme.dart';

/// A one-time-code field: a row of small rubber wells, one per character.
///
/// A hidden [EditableText] takes the input, so typing, Backspace, paste
/// (it fills every slot at once), IME and one-time-code autofill all work.
/// The active slot glows and shows a blinking caret; each character pops
/// into its slot, which jiggles as it lands. When [invalid] turns on the
/// slots shake their head.
///
/// Split the slots into groups with [groups] (e.g. `[3, 3]`); a small
/// groove (or [separator]) sits between groups.
class RubberInputOtp extends StatefulWidget {
  const RubberInputOtp({
    super.key,
    this.length = 6,
    this.groups,
    this.controller,
    this.focusNode,
    this.onChanged,
    this.onCompleted,
    this.alphanumeric = false,
    this.obscureText = false,
    this.invalid = false,
    this.enabled = true,
    this.autofocus = false,
    this.slotSize = const Size(42, 48),
    this.gap = 8,
    this.separator,
    this.semanticLabel,
  }) : assert(length > 0);

  /// Number of characters.
  final int length;

  /// Slots per group, e.g. `[3, 3]`; should add up to [length].
  final List<int>? groups;
  final TextEditingController? controller;
  final FocusNode? focusNode;

  /// Called whenever the user changes the code.
  final ValueChanged<String>? onChanged;

  /// Called when every slot is filled.
  final ValueChanged<String>? onCompleted;

  /// Accept letters as well as digits (digits only by default).
  final bool alphanumeric;

  /// Show dots instead of the characters.
  final bool obscureText;

  /// Rings the slots in red; turning it on shakes them.
  final bool invalid;
  final bool enabled;
  final bool autofocus;

  /// Size of one slot.
  final Size slotSize;

  /// Space between slots in a group.
  final double gap;

  /// Shown between groups. Defaults to a short groove.
  final Widget? separator;
  final String? semanticLabel;

  @override
  State<RubberInputOtp> createState() => _RubberInputOtpState();
}

class _RubberInputOtpState extends State<RubberInputOtp>
    with TickerProviderStateMixin {
  final GlobalKey<EditableTextState> _editable = GlobalKey<EditableTextState>();
  late final AnimationController _blink = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1050),
  );
  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 560),
  );
  TextEditingController? _ownController;
  FocusNode? _ownFocus;
  bool _focused = false;
  bool _hovered = false;
  String _last = '';

  /// When several characters arrive at once (paste, autofill), the index of
  /// the first new one, so the slots can fill in a quick ripple.
  int? _burstFrom;

  TextEditingController get _controller =>
      widget.controller ?? (_ownController ??= TextEditingController());
  FocusNode get _focus =>
      widget.focusNode ??
      (_ownFocus ??= FocusNode(debugLabel: 'RubberInputOtp'));

  RegExp get _allowed =>
      widget.alphanumeric ? RegExp(r'[A-Za-z0-9]') : RegExp(r'[0-9]');

  @override
  void initState() {
    super.initState();
    _focus.addListener(_focusChanged);
    _controller.addListener(_textChanged);
    _last = _controller.text;
    _focused = _focus.hasFocus;
  }

  @override
  void didUpdateWidget(RubberInputOtp oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      (oldWidget.focusNode ?? _ownFocus)?.removeListener(_focusChanged);
      _focus.addListener(_focusChanged);
      _focused = _focus.hasFocus;
    }
    if (oldWidget.controller != widget.controller) {
      (oldWidget.controller ?? _ownController)?.removeListener(_textChanged);
      _controller.addListener(_textChanged);
      _last = _controller.text;
    }
    if (widget.invalid &&
        !oldWidget.invalid &&
        !(MediaQuery.maybeDisableAnimationsOf(context) ?? false)) {
      _shake.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _focus.removeListener(_focusChanged);
    _controller.removeListener(_textChanged);
    _ownController?.dispose();
    _ownFocus?.dispose();
    _blink.dispose();
    _shake.dispose();
    super.dispose();
  }

  void _focusChanged() {
    if (_focus.hasFocus == _focused) return;
    setState(() => _focused = _focus.hasFocus);
    if (_focused) {
      _restartBlink();
      _caretToEnd();
    } else {
      _blink.stop();
    }
  }

  void _restartBlink() {
    if (!_focused) return;
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _blink.value = 0;
      return;
    }
    _blink
      ..value = 0
      ..repeat();
  }

  void _textChanged() {
    final text = _controller.text;
    _caretToEnd();
    if (text == _last) return;
    final before = _last.characters.toList(), now = text.characters.toList();
    var common = 0;
    while (common < before.length &&
        common < now.length &&
        before[common] == now[common]) {
      common++;
    }
    _burstFrom = now.length - common > 1 ? common : null;
    _last = text;
    setState(() {});
    _restartBlink();
  }

  /// The caret always sits after the last character, like the slots show.
  void _caretToEnd() {
    final end = _controller.text.length;
    final sel = _controller.selection;
    if (_focused && (!sel.isCollapsed || sel.baseOffset != end)) {
      _controller.selection = TextSelection.collapsed(offset: end);
    }
  }

  void _tap() {
    if (!widget.enabled) return;
    if (!_focus.hasFocus) {
      _focus.requestFocus();
    } else {
      _caretToEnd();
    }
    _editable.currentState?.requestKeyboard();
  }

  void _userChanged(String text) {
    widget.onChanged?.call(text);
    if (text.characters.length == widget.length) widget.onCompleted?.call(text);
  }

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final chars = _controller.text.characters.toList();
    final active = _focused ? math.min(chars.length, widget.length - 1) : -1;
    final groups = _groups;

    final row = <Widget>[];
    var index = 0;
    for (var g = 0; g < groups.length; g++) {
      if (g > 0) row.add(widget.separator ?? const _OtpGroove());
      final slots = <Widget>[];
      for (var k = 0; k < groups[g] && index < widget.length; k++, index++) {
        if (k > 0) slots.add(SizedBox(width: widget.gap));
        slots.add(
          _OtpSlot(
            key: ValueKey<int>(index),
            char: index < chars.length ? chars[index] : null,
            active: index == active,
            caret: index == active && chars.length < widget.length,
            blink: _blink,
            obscure: widget.obscureText,
            invalid: widget.invalid,
            hovered: _hovered && widget.enabled,
            size: widget.slotSize,
            delay: _burstFrom != null && index >= _burstFrom!
                ? Duration(milliseconds: 45 * (index - _burstFrom!))
                : Duration.zero,
          ),
        );
      }
      row.add(Row(mainAxisSize: MainAxisSize.min, children: slots));
    }

    final slots = AnimatedBuilder(
      animation: _shake,
      builder: (context, child) {
        final v = _shake.value;
        final dx = _shake.isAnimating
            ? 9 * math.sin(v * math.pi * 8) * math.pow(1 - v, 1.5)
            : 0.0;
        return Transform.translate(offset: Offset(dx, 0), child: child);
      },
      child: Row(mainAxisSize: MainAxisSize.min, children: row),
    );

    final field = EditableText(
      key: _editable,
      controller: _controller,
      focusNode: _focus,
      readOnly: !widget.enabled,
      autofocus: widget.autofocus,
      obscureText: widget.obscureText,
      showCursor: false,
      style: theme.textStyle.copyWith(
        color: const Color(0x00000000),
        fontSize: 16,
        height: 1.2,
      ),
      cursorColor: const Color(0x00000000),
      backgroundCursorColor: const Color(0x00000000),
      selectionColor: const Color(0x00000000),
      maxLines: 1,
      keyboardType: widget.alphanumeric
          ? TextInputType.visiblePassword
          : TextInputType.number,
      textCapitalization: widget.alphanumeric
          ? TextCapitalization.characters
          : TextCapitalization.none,
      autocorrect: false,
      enableSuggestions: false,
      autofillHints: const [AutofillHints.oneTimeCode],
      inputFormatters: [_OtpFormatter(widget.length, _allowed)],
      onChanged: _userChanged,
      rendererIgnoresPointer: true,
      keyboardAppearance: theme.brightness,
    );

    return Semantics(
      label:
          widget.semanticLabel ?? 'One-time code, ${widget.length} characters',
      enabled: widget.enabled,
      child: ExcludeFocus(
        excluding: !widget.enabled,
        child: MouseRegion(
          cursor: widget.enabled
              ? SystemMouseCursors.text
              : SystemMouseCursors.forbidden,
          onEnter: (_) => setState(() => _hovered = true),
          onExit: (_) => setState(() => _hovered = false),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _tap,
            child: RubberAnimatedFade(
              opacity: widget.enabled ? 1 : 0.55,
              duration: const Duration(milliseconds: 150),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: IgnorePointer(child: ClipRect(child: field)),
                  ),
                  ExcludeSemantics(child: slots),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<int> get _groups {
    final g = widget.groups;
    if (g == null || g.isEmpty) return [widget.length];
    final total = g.fold<int>(0, (a, b) => a + b);
    if (total >= widget.length) return g;
    return [...g, widget.length - total];
  }
}

/// Keeps only allowed characters, caps the length and lets a pasted code
/// replace the whole value.
class _OtpFormatter extends TextInputFormatter {
  _OtpFormatter(this.length, this.allowed);

  final int length;
  final RegExp allowed;

  String _filter(String s) =>
      s.characters.where((c) => allowed.hasMatch(c)).join();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final old = oldValue.text, now = newValue.text;
    // What was inserted: strip the common prefix and suffix.
    var start = 0;
    while (start < old.length &&
        start < now.length &&
        old[start] == now[start]) {
      start++;
    }
    var endOld = old.length, endNow = now.length;
    while (endOld > start &&
        endNow > start &&
        old[endOld - 1] == now[endNow - 1]) {
      endOld--;
      endNow--;
    }
    final inserted = _filter(now.substring(start, endNow));
    String text;
    if (inserted.characters.length >= length) {
      // A whole code was pasted: it replaces what was there.
      text = inserted.characters.take(length).join();
    } else {
      text = _filter(now).characters.take(length).join();
    }
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

/// The default divider between groups: a short groove.
class _OtpGroove extends StatelessWidget {
  const _OtpGroove();

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Container(
        width: 12,
        height: 4,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(2),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              theme.mutedForeground.withValues(alpha: theme.glow ? 0.55 : 0.45),
              theme.mutedForeground.withValues(alpha: theme.glow ? 0.3 : 0.2),
            ],
          ),
        ),
      ),
    );
  }
}

class _OtpSlot extends StatefulWidget {
  const _OtpSlot({
    super.key,
    required this.char,
    required this.active,
    required this.caret,
    required this.blink,
    required this.obscure,
    required this.invalid,
    required this.hovered,
    required this.size,
    required this.delay,
  });

  final String? char;
  final bool active;
  final bool caret;
  final Animation<double> blink;
  final bool obscure;
  final bool invalid;
  final bool hovered;
  final Size size;

  /// Wait this long before popping a new character in.
  final Duration delay;

  @override
  State<_OtpSlot> createState() => _OtpSlotState();
}

class _OtpSlotState extends State<_OtpSlot>
    with SingleTickerProviderStateMixin {
  static const int _popMs = 520;

  late final AnimationController _pop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: _popMs),
    value: 1,
  )..addListener(_landed);
  final RubberController _well = RubberController();

  /// Fraction of [_pop] spent waiting before the character drops in.
  double _wait = 0;
  bool _pendingHit = false;

  /// Local progress of the drop (0..1) once the wait is over.
  double get _drop =>
      _wait >= 1 ? 1 : ((_pop.value - _wait) / (1 - _wait)).clamp(0.0, 1.0);

  void _landed() {
    if (_pendingHit && _pop.value >= _wait) {
      _pendingHit = false;
      _well.jiggle(0.75);
    }
  }

  @override
  void didUpdateWidget(_OtpSlot oldWidget) {
    super.didUpdateWidget(oldWidget);
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (widget.char != null && widget.char != oldWidget.char) {
      // A character drops in: the well takes the hit.
      if (reduce) {
        _well.jiggle(0.5);
      } else {
        final total = _popMs + widget.delay.inMilliseconds;
        _wait = widget.delay.inMilliseconds / total;
        _pop.duration = Duration(milliseconds: total);
        _pendingHit = true;
        _pop.forward(from: 0);
      }
    } else if (widget.char == null && oldWidget.char != null) {
      _well.jiggle(0.35);
    }
    if (widget.invalid && !oldWidget.invalid) _well.jiggle(0.6);
  }

  @override
  void dispose() {
    _pop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final s = widget.size;
    final ink = theme.glow ? theme.primary.colors.first : theme.primary.deep;

    Widget? inside;
    if (widget.char != null) {
      final glyph = widget.obscure
          ? Container(
              width: 11,
              height: 11,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  center: const Alignment(-0.35, -0.4),
                  colors: [
                    Color.lerp(
                      theme.foreground,
                      const Color(0xFFFFFFFF),
                      0.35,
                    )!,
                    theme.foreground,
                  ],
                ),
              ),
            )
          : Text(
              widget.char!,
              style: theme.textStyle.copyWith(
                fontSize: s.height * 0.42,
                fontWeight: FontWeight.w700,
                height: 1,
              ),
            );
      inside = AnimatedBuilder(
        animation: _pop,
        builder: (context, child) {
          if (!_pop.isAnimating) return child!;
          final v = _drop;
          if (v <= 0) return RubberFade(opacity: 0, child: child);
          // Drops in from above, lands with an elastic squash.
          final scale = 1 - math.exp(-6 * v) * math.cos(12 * v) * (1 - v) * 0.7;
          final dy = -s.height * 0.25 * math.exp(-9 * v);
          return RubberFade(
            opacity: (v * 5).clamp(0.0, 1.0),
            child: Transform.translate(
              offset: Offset(0, dy),
              child: Transform.scale(scale: scale, child: child),
            ),
          );
        },
        child: glyph,
      );
    } else if (widget.caret) {
      inside = FadeTransition(
        opacity: _BlinkAnimation(widget.blink),
        child: Container(
          width: 2,
          height: s.height * 0.42,
          decoration: BoxDecoration(
            color: ink,
            borderRadius: BorderRadius.circular(1),
          ),
        ),
      );
    }

    return SizedBox.fromSize(
      size: s,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: RubberBody(
              controller: _well,
              inset: true,
              interactive: false,
              texture: RubberTexture.none,
              elevation: 0,
              borderRadius: math.min(12, s.shortestSide * 0.28),
              squishiness: 0.9,
              focused: widget.active,
              ringColor: widget.invalid
                  ? theme.destructive.colors.first
                  : (widget.hovered && !widget.active
                        ? theme.focusRing.withValues(alpha: 0.25)
                        : null),
              ringWidth: widget.invalid ? 1.6 : 1,
            ),
          ),
          if (inside != null) Center(child: inside),
        ],
      ),
    );
  }
}

/// Mostly visible, with a short fade out and back in.
class _BlinkAnimation extends Animation<double>
    with AnimationWithParentMixin<double> {
  _BlinkAnimation(this.parent);

  @override
  final Animation<double> parent;

  @override
  double get value {
    final v = parent.value;
    return ((math.cos(v * 2 * math.pi) + 1) * 1.4).clamp(0.0, 1.0);
  }
}
