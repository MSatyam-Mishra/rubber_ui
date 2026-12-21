import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../foundation/rubber_body.dart';
import '../foundation/rubber_color.dart';
import '../foundation/rubber_fade.dart';
import '../foundation/rubber_icons.dart';
import '../foundation/rubber_indicator.dart';
import '../foundation/rubber_overlay.dart';
import '../foundation/rubber_surface.dart';
import '../foundation/rubber_theme.dart';

/// An entry in a [RubberNativeSelect]: an option or a labelled group.
sealed class RubberNativeSelectEntry<T> {
  const RubberNativeSelectEntry();
}

/// One choice of a [RubberNativeSelect].
class RubberNativeSelectOption<T> extends RubberNativeSelectEntry<T> {
  const RubberNativeSelectOption({
    required this.value,
    required this.label,
    this.enabled = true,
  });

  final T value;
  final String label;
  final bool enabled;
}

/// A labelled group of options (like an HTML `<optgroup>`).
class RubberNativeSelectGroup<T> extends RubberNativeSelectEntry<T> {
  const RubberNativeSelectGroup({required this.label, required this.options});

  final String label;
  final List<RubberNativeSelectOption<T>> options;
}

/// A simple, lightweight select, styled like a text field.
///
/// The trigger is an input well with an up/down chevron; clicking it (or
/// Enter / Space) opens a plain rubber list under it. Like a native
/// select, Arrow Up / Arrow Down on the closed, focused trigger change the
/// value directly, Home / End jump to the first / last option and typing a
/// letter jumps to the next option starting with it.
///
/// For search, rich items or custom triggers use the full select instead.
class RubberNativeSelect<T> extends StatefulWidget {
  const RubberNativeSelect({
    super.key,
    required this.items,
    required this.value,
    required this.onChanged,
    this.placeholder = 'Select an option',
    this.expand = false,
    this.invalid = false,
    this.maxPanelHeight = 300,
    this.color,
    this.focusNode,
    this.autofocus = false,
    this.semanticLabel,
  });

  /// Options and option groups, in order.
  final List<RubberNativeSelectEntry<T>> items;

  /// The selected value, or null to show [placeholder].
  final T? value;

  /// Null disables the select.
  final ValueChanged<T>? onChanged;
  final String? placeholder;

  /// Fill the available width; otherwise as wide as the longest option.
  final bool expand;

  /// Draws a destructive ring (validation failed).
  final bool invalid;

  /// The list scrolls beyond this height.
  final double maxPanelHeight;

  /// Tint of the well. Defaults to the theme's surface.
  final RubberColor? color;
  final FocusNode? focusNode;
  final bool autofocus;
  final String? semanticLabel;

  @override
  State<RubberNativeSelect<T>> createState() => _RubberNativeSelectState<T>();
}

class _RubberNativeSelectState<T> extends State<RubberNativeSelect<T>> {
  final MenuController _menu = MenuController();
  final RubberController _well = RubberController();
  final List<GlobalKey> _keys = [];
  FocusNode? _ownFocus;
  bool _open = false;
  bool _focusVisible = false;
  bool _hovered = false;
  int? _highlight;

  FocusNode get _focus =>
      widget.focusNode ??
      (_ownFocus ??= FocusNode(debugLabel: 'RubberNativeSelect'));
  bool get _enabled => widget.onChanged != null;

  List<RubberNativeSelectOption<T>> get _flat => [
    for (final e in widget.items)
      ...switch (e) {
        RubberNativeSelectOption<T>() => [e],
        RubberNativeSelectGroup<T>() => e.options,
      },
  ];

  int? get _selectedIndex {
    if (widget.value == null) return null;
    final i = _flat.indexWhere((o) => o.value == widget.value);
    return i < 0 ? null : i;
  }

  @override
  void didUpdateWidget(covariant RubberNativeSelect<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_enabled && _open) _menu.close();
  }

  @override
  void dispose() {
    _ownFocus?.dispose();
    super.dispose();
  }

  // ------------------------------------------------------------- navigation

  int? _firstEnabled(List<RubberNativeSelectOption<T>> flat) {
    final i = flat.indexWhere((o) => o.enabled);
    return i < 0 ? null : i;
  }

  int? _lastEnabled(List<RubberNativeSelectOption<T>> flat) {
    final i = flat.lastIndexWhere((o) => o.enabled);
    return i < 0 ? null : i;
  }

  /// The next enabled option after [from] in [delta]'s direction (no wrap).
  int? _step(List<RubberNativeSelectOption<T>> flat, int? from, int delta) {
    if (from == null) {
      return delta > 0 ? _firstEnabled(flat) : _lastEnabled(flat);
    }
    for (var i = from + delta; i >= 0 && i < flat.length; i += delta) {
      if (flat[i].enabled) return i;
    }
    return null;
  }

  /// The next enabled option whose label starts with [char], after [from].
  int? _typeahead(
    List<RubberNativeSelectOption<T>> flat,
    int? from,
    String char,
  ) {
    final c = char.toLowerCase();
    final n = flat.length;
    final start = from ?? -1;
    for (var k = 1; k <= n; k++) {
      final i = (start + k) % n;
      final o = flat[i];
      if (o.enabled && o.label.toLowerCase().startsWith(c)) return i;
    }
    return null;
  }

  void _choose(int i) {
    final flat = _flat;
    if (i < 0 || i >= flat.length || !flat[i].enabled || !_enabled) return;
    _menu.close();
    _well.jiggle(0.45);
    if (flat[i].value != widget.value) widget.onChanged!(flat[i].value);
    _focus.requestFocus();
  }

  void _setValue(int? i) {
    final flat = _flat;
    if (i == null || i == _selectedIndex) {
      _well.jiggle(0.2);
      return;
    }
    _well.jiggle(0.35);
    widget.onChanged!(flat[i].value);
  }

  void _openPanel() {
    if (!_enabled) return;
    final flat = _flat;
    setState(() => _highlight = _selectedIndex ?? _firstEnabled(flat));
    _well.jiggle(0.35);
    _menu.open();
    _scrollToHighlight(jump: true);
  }

  void _togglePanel() {
    if (!_enabled) return;
    _focus.requestFocus();
    if (_menu.isOpen) {
      _menu.close();
    } else {
      _openPanel();
    }
  }

  void _moveHighlight(int? to) {
    if (to == null) return;
    final down = _highlight == null || to >= _highlight!;
    setState(() => _highlight = to);
    _scrollToHighlight(down: down);
  }

  /// Keeps the highlighted option in view: centred when the list opens,
  /// just inside the edge it moved towards otherwise.
  void _scrollToHighlight({bool jump = false, bool down = true}) {
    SchedulerBinding.instance.addPostFrameCallback((_) {
      final i = _highlight;
      if (!mounted || i == null || i >= _keys.length) return;
      final ctx = _keys[i].currentContext;
      if (ctx == null) return;
      Scrollable.ensureVisible(
        ctx,
        alignment: jump ? 0.5 : 0,
        alignmentPolicy: jump
            ? ScrollPositionAlignmentPolicy.explicit
            : (down
                  ? ScrollPositionAlignmentPolicy.keepVisibleAtEnd
                  : ScrollPositionAlignmentPolicy.keepVisibleAtStart),
        duration: jump ? Duration.zero : const Duration(milliseconds: 120),
      );
    });
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (!_enabled || event is KeyUpEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    final flat = _flat;
    if (_menu.isOpen) {
      if (key == LogicalKeyboardKey.arrowDown) {
        _moveHighlight(_step(flat, _highlight, 1));
      } else if (key == LogicalKeyboardKey.arrowUp) {
        _moveHighlight(_step(flat, _highlight, -1));
      } else if (key == LogicalKeyboardKey.home ||
          key == LogicalKeyboardKey.pageUp) {
        _moveHighlight(_firstEnabled(flat));
      } else if (key == LogicalKeyboardKey.end ||
          key == LogicalKeyboardKey.pageDown) {
        _moveHighlight(_lastEnabled(flat));
      } else if (key == LogicalKeyboardKey.enter ||
          key == LogicalKeyboardKey.numpadEnter ||
          key == LogicalKeyboardKey.space) {
        final h = _highlight;
        if (h != null) {
          _choose(h);
        } else {
          _menu.close();
        }
      } else if (key == LogicalKeyboardKey.escape) {
        _menu.close();
      } else if (key == LogicalKeyboardKey.tab) {
        _menu.close();
        return KeyEventResult.ignored;
      } else if (_isTypeahead(event)) {
        _moveHighlight(_typeahead(flat, _highlight, event.character!));
      } else {
        return KeyEventResult.ignored;
      }
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowDown) {
      if (HardwareKeyboard.instance.isAltPressed) {
        _openPanel();
      } else {
        _setValue(_step(flat, _selectedIndex, 1));
      }
    } else if (key == LogicalKeyboardKey.arrowUp) {
      _setValue(_step(flat, _selectedIndex, -1));
    } else if (key == LogicalKeyboardKey.home) {
      _setValue(_firstEnabled(flat));
    } else if (key == LogicalKeyboardKey.end) {
      _setValue(_lastEnabled(flat));
    } else if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter ||
        key == LogicalKeyboardKey.space) {
      if (event is KeyDownEvent) _openPanel();
    } else if (_isTypeahead(event)) {
      final i = _typeahead(flat, _selectedIndex, event.character!);
      if (i != null) _setValue(i);
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  bool _isTypeahead(KeyEvent event) {
    final c = event.character;
    if (c == null || c.length != 1 || c == ' ') return false;
    final hw = HardwareKeyboard.instance;
    if (hw.isControlPressed || hw.isMetaPressed || hw.isAltPressed) {
      return false;
    }
    return RegExp(r'[\p{L}\p{N}]', unicode: true).hasMatch(c);
  }

  // ------------------------------------------------------------------ build

  Widget _buildPanel(RubberThemeData theme) {
    final flat = _flat;
    while (_keys.length < flat.length) {
      _keys.add(GlobalKey());
    }
    final selected = _selectedIndex;
    final rows = <Widget>[];
    var index = 0;

    Widget option(RubberNativeSelectOption<T> o, int i) {
      final isSelected = i == selected;
      final highlighted = i == _highlight;
      Widget row = Padding(
        padding: const EdgeInsets.fromLTRB(10, 7, 8, 7),
        child: Row(
          children: [
            Expanded(
              child: Text(
                o.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                softWrap: false,
              ),
            ),
            const SizedBox(width: 12),
            SizedBox.square(
              dimension: 15,
              child: isSelected
                  ? const RubberIcon(
                      RubberIcons.check,
                      size: 15,
                      strokeWidth: 2.4,
                    )
                  : null,
            ),
          ],
        ),
      );
      row = AnimatedDefaultTextStyle(
        duration: const Duration(milliseconds: 120),
        style: theme.textStyle.copyWith(
          fontSize: 14,
          height: 1.35,
          fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
          color: highlighted ? theme.secondary.on : theme.foreground,
        ),
        child: IconTheme.merge(
          data: IconThemeData(
            color: highlighted ? theme.secondary.on : theme.foreground,
          ),
          child: row,
        ),
      );
      return Semantics(
        key: _keys[i],
        button: true,
        selected: isSelected,
        enabled: o.enabled,
        child: MouseRegion(
          cursor: o.enabled
              ? SystemMouseCursors.click
              : SystemMouseCursors.forbidden,
          onEnter: o.enabled ? (_) => setState(() => _highlight = i) : null,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: o.enabled ? () => _choose(i) : null,
            child: RubberFade(
              opacity: o.enabled ? 1 : 0.45,
              child: RubberIndicatorTarget(id: i, child: row),
            ),
          ),
        ),
      );
    }

    for (final e in widget.items) {
      switch (e) {
        case RubberNativeSelectOption<T>():
          rows.add(option(e, index++));
        case RubberNativeSelectGroup<T>():
          rows.add(
            Padding(
              padding: EdgeInsets.fromLTRB(10, rows.isEmpty ? 6 : 12, 10, 4),
              child: Text(
                e.label,
                style: theme.typography.small.copyWith(
                  color: theme.mutedForeground,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          );
          for (final o in e.options) {
            rows.add(option(o, index++));
          }
      }
    }

    return Semantics(
      container: true,
      explicitChildNodes: true,
      child: RubberPanel(
        padding: const EdgeInsets.all(5),
        child: IntrinsicWidth(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: widget.maxPanelHeight),
            child: SingleChildScrollView(
              child: RubberIndicator(
                active: _highlight,
                color: theme.secondary,
                texture: RubberTexture.none,
                elevation: 0.35,
                borderRadius: theme.radius * 0.5,
                stiffness: 420,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: rows,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTrigger(RubberThemeData theme) {
    final flat = _flat;
    final selected = _selectedIndex;
    final textStyle = theme.textStyle.copyWith(
      fontSize: 14,
      height: 1.4,
      color: theme.foreground,
    );
    final shown = selected != null
        ? Text(
            flat[selected].label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            softWrap: false,
            style: textStyle,
          )
        : Text(
            widget.placeholder ?? '',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            softWrap: false,
            style: textStyle.copyWith(
              color: theme.mutedForeground.withValues(alpha: 0.85),
            ),
          );

    Widget row(bool bounded) {
      Widget label;
      if (widget.expand && bounded) {
        label = Expanded(child: shown);
      } else {
        // Like a native select: as wide as its longest option.
        label = Stack(
          children: [
            for (final o in flat)
              ExcludeSemantics(
                child: RubberFade(
                  opacity: 0,
                  child: Text(
                    o.label,
                    maxLines: 1,
                    softWrap: false,
                    style: textStyle,
                  ),
                ),
              ),
            if (widget.placeholder != null)
              ExcludeSemantics(
                child: RubberFade(
                  opacity: 0,
                  child: Text(
                    widget.placeholder!,
                    maxLines: 1,
                    softWrap: false,
                    style: textStyle,
                  ),
                ),
              ),
            Positioned.fill(
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: shown,
              ),
            ),
          ],
        );
        if (bounded) label = Flexible(child: label);
      }
      return Row(
        mainAxisSize: widget.expand && bounded
            ? MainAxisSize.max
            : MainAxisSize.min,
        children: [
          label,
          const SizedBox(width: 10),
          RubberIcon(
            RubberIcons.chevronsUpDown,
            size: 16,
            color: theme.mutedForeground,
          ),
        ],
      );
    }

    return RubberBody(
      controller: _well,
      color: widget.color ?? theme.surface,
      inset: true,
      texture: RubberTexture.none,
      borderRadius: theme.radius * 0.75,
      squishiness: 0.45,
      elevation: 0,
      focused: _focusVisible || _open,
      ringColor: widget.invalid
          ? theme.destructive.colors.first
          : (_hovered && _enabled && !_open
                ? theme.focusRing.withValues(alpha: 0.25)
                : null),
      ringWidth: widget.invalid ? 1.6 : 1,
      padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
      child: LayoutBuilder(
        builder: (context, constraints) => row(constraints.hasBoundedWidth),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final selected = _selectedIndex;
    return RubberAnchor(
      controller: _menu,
      matchAnchorWidth: true,
      gap: 6,
      childFocusNode: _focus,
      onOpen: () => setState(() => _open = true),
      onClose: () {
        if (mounted) setState(() => _open = false);
      },
      overlayBuilder: (context, controller) => _buildPanel(theme),
      builder: (context, controller, child) => Semantics(
        button: true,
        enabled: _enabled,
        expanded: _open,
        label: widget.semanticLabel,
        value: selected != null ? _flat[selected].label : null,
        hint: selected == null ? widget.placeholder : null,
        child: Focus(
          canRequestFocus: false,
          skipTraversal: true,
          includeSemantics: false,
          onKeyEvent: _onKey,
          child: FocusableActionDetector(
            enabled: _enabled,
            focusNode: _focus,
            autofocus: widget.autofocus,
            mouseCursor: _enabled
                ? SystemMouseCursors.click
                : SystemMouseCursors.forbidden,
            onShowFocusHighlight: (v) => setState(() => _focusVisible = v),
            onShowHoverHighlight: (v) => setState(() => _hovered = v),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _enabled ? _togglePanel : null,
              child: RubberAnimatedFade(
                opacity: _enabled ? 1 : 0.5,
                duration: const Duration(milliseconds: 150),
                child: _buildTrigger(theme),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
