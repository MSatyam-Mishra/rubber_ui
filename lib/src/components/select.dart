import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/rendering.dart';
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
import 'separator.dart';

/// An entry of a [RubberSelect]: a [RubberSelectItem], a labelled
/// [RubberSelectGroup] or a [RubberSelectSeparator].
@immutable
sealed class RubberSelectEntry<T> {
  const RubberSelectEntry();
}

/// One option of a [RubberSelect].
class RubberSelectItem<T> extends RubberSelectEntry<T> {
  const RubberSelectItem({
    required this.value,
    required this.label,
    this.leading,
    this.child,
    this.enabled = true,
  });

  final T value;

  /// Shown in the list and in the trigger; also used for type-ahead.
  final String label;

  /// Icon (or any small widget) before the label, in the list and trigger.
  final Widget? leading;

  /// Custom content for the list row (the trigger still shows [label]).
  final Widget? child;

  /// Disabled items are dimmed and skipped by the keyboard.
  final bool enabled;
}

/// A titled group of [RubberSelectItem]s.
class RubberSelectGroup<T> extends RubberSelectEntry<T> {
  const RubberSelectGroup({this.label, required this.items});

  /// Muted heading above the items.
  final String? label;
  final List<RubberSelectItem<T>> items;
}

/// A groove between items or groups of a [RubberSelect].
class RubberSelectSeparator extends RubberSelectEntry<Never> {
  const RubberSelectSeparator();
}

/// Picks one value from a list that pops out of a trigger.
///
/// The trigger is a rubber well (like [RubberInput]) showing the selected
/// label or the [placeholder]. The list is a rubber panel at least as wide
/// as the trigger that scrolls when long. One rubber blob marks the
/// highlighted option and slides, goo-like, to whatever the pointer or
/// keyboard highlights; the selected option carries a check.
///
/// Keyboard: Enter, Space or the arrow keys open it; arrows, Home and End
/// move the highlight; Enter or Space picks; Escape closes; typing letters
/// jumps to the matching option (while closed it selects it directly).
/// Focus stays on the trigger.
class RubberSelect<T> extends StatefulWidget {
  const RubberSelect({
    super.key,
    required this.items,
    this.value,
    this.onChanged,
    this.placeholder = 'Select...',
    this.enabled = true,
    this.invalid = false,
    this.width = 180,
    this.maxHeight = 300,
    this.side = RubberSide.bottom,
    this.align = RubberAlign.start,
    this.focusNode,
    this.autofocus = false,
    this.highlightColor,
    this.semanticLabel,
  });

  /// [RubberSelectItem]s, [RubberSelectGroup]s and [RubberSelectSeparator]s.
  final List<RubberSelectEntry<T>> items;

  /// The selected value, or null to show the [placeholder].
  final T? value;

  /// Called with the picked value. Null disables the select.
  final ValueChanged<T>? onChanged;
  final String placeholder;
  final bool enabled;

  /// Draws a destructive ring (validation failed).
  final bool invalid;

  /// Width of the trigger; null fills the available width.
  final double? width;

  /// Maximum height of the list before it scrolls.
  final double maxHeight;
  final RubberSide side;
  final RubberAlign align;
  final FocusNode? focusNode;
  final bool autofocus;

  /// Rubber of the highlight blob. Defaults to the theme's primary.
  final RubberColor? highlightColor;
  final String? semanticLabel;

  @override
  State<RubberSelect<T>> createState() => _RubberSelectState<T>();
}

class _RubberSelectState<T> extends State<RubberSelect<T>> {
  final MenuController _menu = MenuController();
  final RubberController _body = RubberController();
  final RubberController _blob = RubberController();
  final ScrollController _scroll = ScrollController();
  final ValueNotifier<int?> _highlight = ValueNotifier<int?>(null);

  /// False while the panel is still popping open (see [_Settle]).
  final ValueNotifier<bool> _settled = ValueNotifier<bool>(false);
  late final Listenable _panelState = Listenable.merge(<Listenable>[
    _highlight,
    _settled,
  ]);
  final Map<int, GlobalKey> _rowKeys = <int, GlobalKey>{};
  FocusNode? _ownFocus;
  bool _hovered = false;
  bool _focused = false;

  /// Focus arrived with a click: no focus glow until the keyboard is used
  /// (like CSS :focus-visible).
  bool _pointerFocus = false;
  String _typed = '';
  Timer? _typeTimer;
  int _opens = 0;

  FocusNode get _focus =>
      widget.focusNode ?? (_ownFocus ??= FocusNode(debugLabel: 'RubberSelect'));
  bool get _enabled => widget.enabled && widget.onChanged != null;
  bool get _reduceMotion =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  @override
  void initState() {
    super.initState();
    FocusManager.instance.addHighlightModeListener(_highlightModeChanged);
  }

  @override
  void dispose() {
    FocusManager.instance.removeHighlightModeListener(_highlightModeChanged);
    _typeTimer?.cancel();
    _scroll.dispose();
    _highlight.dispose();
    _settled.dispose();
    _ownFocus?.dispose();
    super.dispose();
  }

  void _highlightModeChanged(FocusHighlightMode mode) {
    if (mounted && _focus.hasFocus) setState(() {});
  }

  bool get _showFocus =>
      _focused &&
      !_pointerFocus &&
      FocusManager.instance.highlightMode == FocusHighlightMode.traditional;

  /// Every option in display order (groups flattened).
  List<RubberSelectItem<T>> get _items => <RubberSelectItem<T>>[
    for (final entry in widget.items)
      ...switch (entry) {
        RubberSelectItem<T>() => <RubberSelectItem<T>>[entry],
        RubberSelectGroup<T>(:final items) => items,
        RubberSelectSeparator() => const <Never>[],
      },
  ];

  int _indexOfValue(List<RubberSelectItem<T>> items) => widget.value == null
      ? -1
      : items.indexWhere((item) => item.value == widget.value);

  /// The next enabled index after [from] in direction [dir], or null.
  int? _step(List<RubberSelectItem<T>> items, int from, int dir) {
    for (var i = from + dir; i >= 0 && i < items.length; i += dir) {
      if (items[i].enabled) return i;
    }
    return null;
  }

  // ------------------------------------------------------------- open/close

  void _toggle() {
    if (!_enabled) return;
    if (!_focus.hasFocus) _pointerFocus = true;
    _focus.requestFocus();
    _menu.toggle();
  }

  void _handleOpen() {
    final items = _items;
    final selected = _indexOfValue(items);
    final start = selected >= 0 && items[selected].enabled
        ? selected
        : _step(items, -1, 1);
    _highlight.value = start;
    _settled.value = false;
    _opens++;
    _body.jiggle(0.45);
    if (start != null) {
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (mounted) _reveal(start, center: true);
      });
    }
  }

  void _handleClose() {
    _typed = '';
    if (mounted &&
        SchedulerBinding.instance.schedulerPhase !=
            SchedulerPhase.persistentCallbacks) {
      setState(() {});
    }
  }

  void _choose(int index) {
    final items = _items;
    if (index < 0 || index >= items.length || !items[index].enabled) return;
    final value = items[index].value;
    _blob.jiggle(0.8);
    _menu.close();
    _focus.requestFocus();
    if (value != widget.value) {
      _body.jiggle(0.6);
      widget.onChanged?.call(value);
    }
  }

  void _move(int dir) {
    final items = _items;
    final current = _highlight.value;
    final next = current == null
        ? _step(items, dir > 0 ? -1 : items.length, dir)
        : _step(items, current, dir);
    if (next != null) _highlightAt(next);
  }

  void _highlightAt(int index) {
    _highlight.value = index;
    _reveal(index);
  }

  /// Scrolls the list (and only the list) so row [index] is visible.
  void _reveal(int index, {bool center = false}) {
    final box = _rowKeys[index]?.currentContext?.findRenderObject();
    if (box == null || !box.attached || !_scroll.hasClients) return;
    final viewport = RenderAbstractViewport.maybeOf(box);
    if (viewport == null) return;
    final position = _scroll.position;
    double? target;
    if (center) {
      target = viewport.getOffsetToReveal(box, 0.5).offset;
    } else {
      final top = viewport.getOffsetToReveal(box, 0).offset;
      final bottom = viewport.getOffsetToReveal(box, 1).offset;
      if (position.pixels > top) {
        target = top;
      } else if (position.pixels < bottom) {
        target = bottom;
      }
    }
    if (target == null) return;
    target = target.clamp(position.minScrollExtent, position.maxScrollExtent);
    if ((target - position.pixels).abs() < 0.5) return;
    if (center || _reduceMotion) {
      position.jumpTo(target);
    } else {
      position.animateTo(
        target,
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOutCubic,
      );
    }
  }

  // --------------------------------------------------------------- keyboard

  String? _printable(KeyEvent event) {
    final keyboard = HardwareKeyboard.instance;
    if (keyboard.isControlPressed ||
        keyboard.isMetaPressed ||
        keyboard.isAltPressed) {
      return null;
    }
    var c = event.character;
    if (c == null || c.isEmpty) {
      final label = event.logicalKey.keyLabel;
      if (label.length == 1) c = label;
    }
    if (c == null || c.isEmpty) return null;
    final code = c.codeUnitAt(0);
    if (code < 0x20 || code == 0x7f) return null;
    return c;
  }

  /// Jumps to the next option whose label starts with what was typed.
  void _typeAhead(String char) {
    final items = _items;
    _typeTimer?.cancel();
    _typed += char.toLowerCase();
    _typeTimer = Timer(const Duration(milliseconds: 900), () => _typed = '');
    if (items.isEmpty) return;
    // Repeating one letter cycles through the options starting with it.
    final same = _typed.split('').every((c) => c == _typed[0]);
    final search = same ? _typed[0] : _typed;
    final open = _menu.isOpen;
    final current = open ? (_highlight.value ?? -1) : _indexOfValue(items);
    final start = current < 0 ? 0 : (same ? current + 1 : current);
    for (var k = 0; k < items.length; k++) {
      final i = (start + k) % items.length;
      final item = items[i];
      if (!item.enabled || !item.label.toLowerCase().startsWith(search)) {
        continue;
      }
      if (open) {
        _highlightAt(i);
      } else if (item.value != widget.value) {
        _body.jiggle(0.5);
        widget.onChanged?.call(item.value);
      }
      return;
    }
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (_pointerFocus) setState(() => _pointerFocus = false);
    if (!_enabled || (event is! KeyDownEvent && event is! KeyRepeatEvent)) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    final open = _menu.isOpen;
    final enter =
        key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter;
    if (!open) {
      if (enter ||
          key == LogicalKeyboardKey.space ||
          key == LogicalKeyboardKey.arrowDown ||
          key == LogicalKeyboardKey.arrowUp) {
        _menu.open();
        return KeyEventResult.handled;
      }
    } else {
      final items = _items;
      if (key == LogicalKeyboardKey.arrowDown) {
        _move(1);
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.arrowUp) {
        _move(-1);
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.home || key == LogicalKeyboardKey.pageUp) {
        final first = _step(items, -1, 1);
        if (first != null) _highlightAt(first);
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.end || key == LogicalKeyboardKey.pageDown) {
        final last = _step(items, items.length, -1);
        if (last != null) _highlightAt(last);
        return KeyEventResult.handled;
      }
      if (enter || (key == LogicalKeyboardKey.space && _typed.isEmpty)) {
        final index = _highlight.value;
        if (index != null) {
          _choose(index);
        } else {
          _menu.close();
        }
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.escape) {
        _menu.close();
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.tab) {
        _menu.close();
        return KeyEventResult.ignored;
      }
    }
    final char = _printable(event);
    if (char != null && (char != ' ' || _typed.isNotEmpty)) {
      _typeAhead(char);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _focusChanged(bool focused) {
    if (focused == _focused) return;
    setState(() {
      _focused = focused;
      if (!focused) _pointerFocus = false;
    });
    if (!focused && _menu.isOpen) _menu.close();
  }

  // ------------------------------------------------------------------ build

  @override
  Widget build(BuildContext context) {
    return RubberAnchor(
      controller: _menu,
      side: widget.side,
      align: widget.align,
      gap: 6,
      matchAnchorWidth: true,
      childFocusNode: _focus,
      onOpen: _handleOpen,
      onClose: _handleClose,
      overlayBuilder: _buildPanel,
      builder: _buildTrigger,
    );
  }

  Widget _buildTrigger(
    BuildContext context,
    MenuController menu,
    Widget? child,
  ) {
    final theme = RubberTheme.of(context);
    final items = _items;
    final index = _indexOfValue(items);
    final selected = index >= 0 ? items[index] : null;
    final open = menu.isOpen;
    final textStyle = theme.textStyle.copyWith(fontSize: 14, height: 1.4);

    final content = Row(
      children: [
        if (selected?.leading != null) ...[
          IconTheme.merge(
            data: IconThemeData(size: 16, color: theme.foreground),
            child: selected!.leading!,
          ),
          const SizedBox(width: 9),
        ],
        Expanded(
          child: Text(
            selected?.label ?? widget.placeholder,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textStyle.copyWith(
              color: selected == null
                  ? theme.mutedForeground.withValues(alpha: 0.9)
                  : theme.foreground,
            ),
          ),
        ),
        const SizedBox(width: 8),
        RubberIcon(
          RubberIcons.chevronsUpDown,
          size: 16,
          color: theme.mutedForeground,
        ),
      ],
    );

    Color? ring;
    if (widget.invalid) {
      ring = theme.destructive.colors.first;
    } else if (!_showFocus && (open || (_hovered && _enabled))) {
      ring = theme.focusRing.withValues(alpha: open ? 0.55 : 0.25);
    }

    Widget body = RubberBody(
      controller: _body,
      color: theme.surface,
      inset: true,
      texture: RubberTexture.none,
      borderRadius: theme.radius * 0.75,
      squishiness: 0.45,
      elevation: 0,
      interactive: _enabled,
      focused: _showFocus,
      ringColor: ring,
      ringWidth: widget.invalid ? 1.6 : 1,
      padding: const EdgeInsets.fromLTRB(14, 10, 12, 10),
      child: content,
    );
    if (widget.width != null) body = SizedBox(width: widget.width, child: body);

    return Semantics(
      button: true,
      enabled: _enabled,
      expanded: open,
      label: widget.semanticLabel,
      value: selected?.label ?? widget.placeholder,
      child: Focus(
        focusNode: _focus,
        autofocus: widget.autofocus,
        canRequestFocus: _enabled,
        includeSemantics: true,
        onKeyEvent: _onKey,
        onFocusChange: _focusChanged,
        child: MouseRegion(
          cursor: _enabled
              ? SystemMouseCursors.click
              : SystemMouseCursors.forbidden,
          onEnter: (_) => setState(() => _hovered = true),
          onExit: (_) => setState(() => _hovered = false),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _enabled ? _toggle : null,
            child: RubberAnimatedFade(
              opacity: _enabled ? 1 : 0.55,
              duration: const Duration(milliseconds: 150),
              child: body,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPanel(BuildContext context, MenuController menu) {
    final theme = RubberTheme.of(context);
    final blob = widget.highlightColor ?? theme.primary;
    return Semantics(
      container: true,
      explicitChildNodes: true,
      child: RubberPanel(
        padding: const EdgeInsets.all(5),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: widget.maxHeight),
          child: SingleChildScrollView(
            controller: _scroll,
            child: _Settle(
              key: ValueKey<int>(_opens),
              onSettled: () => _settled.value = true,
              child: IntrinsicWidth(
                child: ListenableBuilder(
                  listenable: _panelState,
                  builder: (context, _) {
                    final settled = _settled.value;
                    final highlighted = settled ? _highlight.value : null;
                    return RubberIndicator(
                      // A placeholder id until the panel stops popping, so
                      // the blob plops in on the right row afterwards.
                      active: settled ? highlighted : -1,
                      controller: _blob,
                      color: blob,
                      borderRadius: theme.radius * 0.6,
                      elevation: 0.7,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: _buildRows(context, highlighted, blob),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildRows(
    BuildContext context,
    int? highlighted,
    RubberColor blob,
  ) {
    final theme = RubberTheme.of(context);
    final rows = <Widget>[];
    var index = 0;
    void addItem(RubberSelectItem<T> item) {
      rows.add(
        _SelectRow(
          key: _rowKeys.putIfAbsent(index, GlobalKey.new),
          index: index,
          item: item,
          highlighted: highlighted == index,
          selected: widget.value != null && item.value == widget.value,
          color: theme.surface.on,
          highlightColor: blob.on,
          onHover: (i) => _highlight.value = i,
          onTap: _choose,
        ),
      );
      index++;
    }

    for (final entry in widget.items) {
      switch (entry) {
        case RubberSelectItem<T>():
          addItem(entry);
        case RubberSelectGroup<T>():
          if (entry.label != null) {
            rows.add(
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 7, 10, 4),
                child: Text(
                  entry.label!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.typography.small.copyWith(
                    color: theme.mutedForeground,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.2,
                  ),
                ),
              ),
            );
          }
          entry.items.forEach(addItem);
        case RubberSelectSeparator():
          rows.add(
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 4, vertical: 1),
              child: RubberSeparator(interactive: false),
            ),
          );
      }
    }
    return rows;
  }
}

/// One option row of the select list. Cheap: plain text over the shared
/// highlight blob, no rubber of its own.
class _SelectRow<T> extends StatelessWidget {
  const _SelectRow({
    super.key,
    required this.index,
    required this.item,
    required this.highlighted,
    required this.selected,
    required this.color,
    required this.highlightColor,
    required this.onHover,
    required this.onTap,
  });

  final int index;
  final RubberSelectItem<T> item;
  final bool highlighted;
  final bool selected;
  final Color color;
  final Color highlightColor;
  final ValueChanged<int> onHover;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = item.enabled;
    Widget row = Padding(
      padding: const EdgeInsets.fromLTRB(10, 7, 9, 7),
      child: Row(
        children: [
          if (item.leading != null) ...[
            IconTheme.merge(
              data: const IconThemeData(size: 16),
              child: item.leading!,
            ),
            const SizedBox(width: 9),
          ],
          Expanded(
            child:
                item.child ??
                Text(item.label, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 16,
            child: selected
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
    row = TweenAnimationBuilder<Color?>(
      tween: ColorTween(end: highlighted ? highlightColor : color),
      duration: const Duration(milliseconds: 140),
      builder: (context, c, child) => DefaultTextStyle.merge(
        style: TextStyle(
          color: c,
          fontSize: 14,
          height: 1.4,
          fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
        ),
        child: IconTheme.merge(
          data: IconThemeData(color: c),
          child: child!,
        ),
      ),
      child: row,
    );
    if (!enabled) row = RubberFade(opacity: 0.45, child: row);

    return Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      label: item.label,
      excludeSemantics: true,
      onTap: enabled ? () => onTap(index) : null,
      child: MouseRegion(
        cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
        onHover: enabled ? (_) => onHover(index) : null,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: enabled ? () => onTap(index) : null,
          child: RubberIndicatorTarget(id: index, child: row),
        ),
      ),
    );
  }
}

/// Calls [onSettled] once the transforms above it stop changing.
///
/// [RubberIndicator] measures its targets in global coordinates, so while a
/// panel is still scaled by its pop-open animation (or a dialog by its drop
/// transition) the blob would land in the wrong place. The blob is held back
/// until the ancestors have settled (or a short timeout passed).
class _Settle extends StatefulWidget {
  const _Settle({super.key, required this.onSettled, required this.child});

  final VoidCallback onSettled;
  final Widget child;

  @override
  State<_Settle> createState() => _SettleState();
}

class _SettleState extends State<_Settle> with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tick);
  List<double>? _last;
  int _stable = 0;

  @override
  void initState() {
    super.initState();
    _ticker.start();
  }

  void _tick(Duration elapsed) {
    final box = context.findRenderObject();
    if (box is RenderBox && box.attached && box.hasSize) {
      final m = box.getTransformTo(null).storage;
      final now = <double>[m[0], m[1], m[4], m[5]];
      final last = _last;
      _last = now;
      if (last != null) {
        var diff = 0.0;
        for (var i = 0; i < now.length; i++) {
          diff = math.max(diff, (now[i] - last[i]).abs());
        }
        _stable = diff < 2e-4 ? _stable + 1 : 0;
      }
    }
    if (_stable >= 2 || elapsed >= const Duration(milliseconds: 750)) {
      _ticker.stop();
      widget.onSettled();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
