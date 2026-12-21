import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../foundation/rubber_body.dart';
import '../foundation/rubber_fade.dart';
import '../foundation/rubber_icons.dart';
import '../foundation/rubber_overlay.dart';
import '../foundation/rubber_surface.dart';
import '../foundation/rubber_theme.dart';
import 'command.dart';

/// One option of a [RubberCombobox].
@immutable
class RubberComboboxItem<T> {
  const RubberComboboxItem({
    required this.value,
    required this.label,
    this.icon,
    this.keywords = const <String>[],
    this.enabled = true,
  });

  final T value;

  /// Shown in the list and the trigger, and matched by the search.
  final String label;

  /// Icon before the label (also shown in the trigger when selected).
  final Widget? icon;

  /// Extra words the search matches.
  final List<String> keywords;

  /// Disabled items are dimmed and cannot be picked.
  final bool enabled;
}

/// A searchable picker: a rubber trigger that pops open a panel with a
/// search field and a filtered list (a [RubberCommand]).
///
/// Type to filter, move the highlight blob with the arrow keys and press
/// Enter (or click) to pick. The picked option shows a check. In single mode
/// the panel closes after picking (picking the selected option again clears
/// it when [deselectable]); [RubberCombobox.multiple] keeps the panel open
/// and shows the picks as small rubber chips with a remove button in the
/// trigger. Focus returns to the trigger when the panel closes.
class RubberCombobox<T> extends StatefulWidget {
  /// Picks a single value.
  const RubberCombobox({
    super.key,
    required this.items,
    this.value,
    this.onChanged,
    this.placeholder = 'Select...',
    this.searchPlaceholder = 'Search...',
    this.emptyText = 'No results found.',
    this.width = 220,
    this.panelWidth,
    this.maxHeight = 260,
    this.side = RubberSide.bottom,
    this.align = RubberAlign.start,
    this.enabled = true,
    this.invalid = false,
    this.deselectable = true,
    this.heading,
    this.focusNode,
    this.semanticLabel,
  }) : multiple = false,
       values = const [],
       onValuesChanged = null;

  /// Picks any number of values, shown as chips in the trigger.
  const RubberCombobox.multiple({
    super.key,
    required this.items,
    this.values = const [],
    this.onValuesChanged,
    this.placeholder = 'Select...',
    this.searchPlaceholder = 'Search...',
    this.emptyText = 'No results found.',
    this.width = 220,
    this.panelWidth,
    this.maxHeight = 260,
    this.side = RubberSide.bottom,
    this.align = RubberAlign.start,
    this.enabled = true,
    this.invalid = false,
    this.heading,
    this.focusNode,
    this.semanticLabel,
  }) : multiple = true,
       value = null,
       onChanged = null,
       deselectable = true;

  final List<RubberComboboxItem<T>> items;

  /// Single mode: the picked value (null shows the [placeholder]).
  final T? value;

  /// Single mode: called with the new value (null when cleared). Null
  /// disables the combobox.
  final ValueChanged<T?>? onChanged;

  /// Multiple mode: the picked values, in the order they were picked.
  final List<T> values;

  /// Multiple mode: called with the new list. Null disables the combobox.
  final ValueChanged<List<T>>? onValuesChanged;

  /// Whether this is a multiple-value combobox (see [RubberCombobox.multiple]).
  final bool multiple;

  /// Trigger text while nothing is picked.
  final String placeholder;

  /// Hint in the search field.
  final String searchPlaceholder;

  /// Shown when the search matches nothing.
  final String emptyText;

  /// Width of the trigger; null fills the available width.
  final double? width;

  /// Width of the panel. Defaults to the trigger width (at least 200).
  final double? panelWidth;

  /// Maximum height of the list before it scrolls.
  final double maxHeight;
  final RubberSide side;
  final RubberAlign align;
  final bool enabled;

  /// Draws a destructive ring (validation failed).
  final bool invalid;

  /// Single mode: picking the selected option again clears it.
  final bool deselectable;

  /// Optional muted heading above the options.
  final String? heading;
  final FocusNode? focusNode;
  final String? semanticLabel;

  @override
  State<RubberCombobox<T>> createState() => _RubberComboboxState<T>();
}

class _RubberComboboxState<T> extends State<RubberCombobox<T>> {
  final MenuController _menu = MenuController();
  final RubberController _body = RubberController();
  final FocusScopeNode _panelScope = FocusScopeNode(
    debugLabel: 'RubberCombobox panel',
  );
  FocusNode? _ownFocus;
  bool _hovered = false;
  bool _focused = false;

  /// Focus arrived with a click: no focus glow until the keyboard is used.
  bool _pointerFocus = false;

  /// Whether the last input inside the open panel was a pointer.
  bool _pointerInPanel = true;
  int _opens = 0;

  FocusNode get _focus =>
      widget.focusNode ??
      (_ownFocus ??= FocusNode(debugLabel: 'RubberCombobox'));

  bool get _enabled =>
      widget.enabled &&
      (widget.multiple
          ? widget.onValuesChanged != null
          : widget.onChanged != null);

  bool get _showFocus =>
      _focused &&
      !_pointerFocus &&
      FocusManager.instance.highlightMode == FocusHighlightMode.traditional;

  @override
  void initState() {
    super.initState();
    FocusManager.instance.addHighlightModeListener(_highlightModeChanged);
  }

  @override
  void dispose() {
    FocusManager.instance.removeHighlightModeListener(_highlightModeChanged);
    _panelScope.dispose();
    _ownFocus?.dispose();
    super.dispose();
  }

  void _highlightModeChanged(FocusHighlightMode mode) {
    if (mounted && _focused) setState(() {});
  }

  bool _isSelected(T value) =>
      widget.multiple ? widget.values.contains(value) : widget.value == value;

  RubberComboboxItem<T>? _itemFor(T value) {
    for (final item in widget.items) {
      if (item.value == value) return item;
    }
    return null;
  }

  void _toggle() {
    if (!_enabled) return;
    if (!_focus.hasFocus) _pointerFocus = true;
    _focus.requestFocus();
    _menu.toggle();
  }

  void _pick(T value) {
    if (widget.multiple) {
      final next = List<T>.of(widget.values);
      if (!next.remove(value)) next.add(value);
      _body.jiggle(0.4);
      widget.onValuesChanged?.call(next);
      return;
    }
    final next = widget.value == value && widget.deselectable ? null : value;
    _menu.close();
    if (next != widget.value) {
      _body.jiggle(0.6);
      widget.onChanged?.call(next);
    }
  }

  void _remove(T value) {
    if (!_enabled) return;
    final next = List<T>.of(widget.values)..remove(value);
    _body.jiggle(0.35);
    widget.onValuesChanged?.call(next);
  }

  void _handleClose() {
    // Hand focus back to the trigger, unless the user moved it elsewhere
    // (e.g. clicked into another field, which also closed the panel).
    final primary = FocusManager.instance.primaryFocus;
    if (_panelScope.hasFocus || primary == null || primary == _focus) {
      _pointerFocus = _pointerInPanel;
      _focus.requestFocus();
    }
    if (mounted &&
        SchedulerBinding.instance.schedulerPhase !=
            SchedulerPhase.persistentCallbacks) {
      setState(() {});
    }
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (_pointerFocus) setState(() => _pointerFocus = false);
    if (!_enabled || event is! KeyDownEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    if (!_menu.isOpen &&
        (key == LogicalKeyboardKey.enter ||
            key == LogicalKeyboardKey.numpadEnter ||
            key == LogicalKeyboardKey.space ||
            key == LogicalKeyboardKey.arrowDown)) {
      _menu.open();
      return KeyEventResult.handled;
    }
    if (_menu.isOpen && key == LogicalKeyboardKey.escape) {
      _menu.close();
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
  }

  @override
  Widget build(BuildContext context) {
    return RubberAnchor(
      controller: _menu,
      side: widget.side,
      align: widget.align,
      gap: 6,
      matchAnchorWidth: true,
      childFocusNode: _focus,
      onOpen: () {
        _opens++;
        _pointerInPanel = _pointerFocus;
        _body.jiggle(0.45);
      },
      onClose: _handleClose,
      overlayBuilder: _buildPanel,
      builder: _buildTrigger,
    );
  }

  Widget _buildPanel(BuildContext context, MenuController menu) {
    final width =
        widget.panelWidth ?? math.max(widget.width ?? 0, 200).toDouble();
    return FocusScope(
      node: _panelScope,
      onKeyEvent: (node, event) {
        _pointerInPanel = false;
        return KeyEventResult.ignored;
      },
      child: Listener(
        onPointerDown: (_) => _pointerInPanel = true,
        child: RubberPanel(
          width: width,
          padding: const EdgeInsets.all(5),
          child: RubberCommand(
            // A fresh list (search text, highlight) every time it opens.
            key: ValueKey<int>(_opens),
            decorated: false,
            autofocus: true,
            placeholder: widget.searchPlaceholder,
            emptyText: widget.emptyText,
            maxHeight: widget.maxHeight,
            children: [
              RubberCommandGroup(
                heading: widget.heading,
                items: [
                  for (final item in widget.items)
                    RubberCommandItem(
                      label: item.label,
                      icon: item.icon,
                      keywords: item.keywords,
                      enabled: item.enabled,
                      checked: _isSelected(item.value),
                      onSelected: () => _pick(item.value),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTrigger(
    BuildContext context,
    MenuController menu,
    Widget? child,
  ) {
    final theme = RubberTheme.of(context);
    final open = menu.isOpen;
    final enabled = _enabled;
    final muted = theme.mutedForeground;
    final textStyle = theme.textStyle.copyWith(
      fontSize: 14,
      height: 1.4,
      fontWeight: FontWeight.w500,
    );

    Widget content;
    String? semanticValue;
    final chips = widget.multiple && widget.values.isNotEmpty;
    if (chips) {
      final picked = [for (final v in widget.values) (v, _itemFor(v))];
      semanticValue = picked.map((p) => p.$2?.label ?? '${p.$1}').join(', ');
      content = Wrap(
        spacing: 5,
        runSpacing: 5,
        children: [
          for (final (value, item) in picked)
            _Chip(
              key: ValueKey<Object?>(value),
              label: item?.label ?? '$value',
              onRemove: enabled ? () => _remove(value) : null,
            ),
        ],
      );
    } else {
      final item = widget.multiple || widget.value == null
          ? null
          : _itemFor(widget.value as T);
      semanticValue = item?.label;
      content = Row(
        children: [
          if (item?.icon != null) ...[
            IconTheme.merge(
              data: const IconThemeData(size: 16),
              child: item!.icon!,
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Text(
              item?.label ?? widget.placeholder,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: item == null
                  ? textStyle.copyWith(color: muted)
                  : textStyle,
            ),
          ),
        ],
      );
    }

    final row = Row(
      children: [
        Expanded(child: content),
        const SizedBox(width: 8),
        RubberIcon(RubberIcons.chevronsUpDown, size: 16, color: muted),
      ],
    );

    Widget body = TweenAnimationBuilder<double>(
      tween: Tween<double>(end: enabled && (_hovered || open) ? 1.0 : 0.55),
      duration: const Duration(milliseconds: 170),
      builder: (context, opacity, child) => RubberBody(
        controller: _body,
        color: theme.surface,
        texture: RubberTexture.none,
        elevation: 0.6,
        surfaceOpacity: opacity,
        borderRadius: theme.radius * 0.75,
        interactive: enabled,
        focused: _showFocus,
        ringColor: widget.invalid ? theme.destructive.colors.first : null,
        ringWidth: widget.invalid ? 1.6 : 0,
        padding: EdgeInsets.fromLTRB(
          chips ? 7 : 14,
          chips ? 7 : 10,
          12,
          chips ? 7 : 10,
        ),
        child: child,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 20),
        child: row,
      ),
    );
    if (widget.width != null) body = SizedBox(width: widget.width, child: body);

    return Semantics(
      button: true,
      enabled: enabled,
      expanded: open,
      label: widget.semanticLabel,
      value: semanticValue ?? widget.placeholder,
      child: Focus(
        focusNode: _focus,
        canRequestFocus: enabled,
        onKeyEvent: _onKey,
        onFocusChange: _focusChanged,
        child: MouseRegion(
          cursor: enabled
              ? SystemMouseCursors.click
              : SystemMouseCursors.forbidden,
          onEnter: (_) => setState(() => _hovered = true),
          onExit: (_) => setState(() => _hovered = false),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: enabled ? _toggle : null,
            child: RubberAnimatedFade(
              opacity: enabled ? 1 : 0.5,
              duration: const Duration(milliseconds: 150),
              child: body,
            ),
          ),
        ),
      ),
    );
  }
}

/// A small rubber badge for a picked value, with a remove button. It pops in
/// with an elastic overshoot when added.
class _Chip extends StatelessWidget {
  const _Chip({super.key, required this.label, required this.onRemove});

  final String label;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: reduceMotion ? 1 : 0.4, end: 1),
      duration: const Duration(milliseconds: 560),
      curve: Curves.elasticOut,
      builder: (context, scale, child) =>
          Transform.scale(scale: scale, child: child),
      child: RubberBody(
        color: theme.secondary,
        texture: RubberTexture.none,
        borderRadius: 8,
        elevation: 0.6,
        squishiness: 0.8,
        entrance: RubberEntrance.jiggle,
        padding: const EdgeInsets.fromLTRB(8, 2, 3, 2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 12.5,
                height: 1.4,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(width: 2),
            Semantics(
              button: true,
              label: 'Remove $label',
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onRemove,
                child: MouseRegion(
                  cursor: onRemove != null
                      ? SystemMouseCursors.click
                      : SystemMouseCursors.basic,
                  child: const Padding(
                    padding: EdgeInsets.all(3),
                    child: RubberIcon(
                      RubberIcons.close,
                      size: 12,
                      strokeWidth: 2.2,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
