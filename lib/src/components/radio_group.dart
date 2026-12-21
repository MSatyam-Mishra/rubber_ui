import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../foundation/rubber_body.dart';
import '../foundation/rubber_color.dart';
import '../foundation/rubber_fade.dart';
import '../foundation/rubber_indicator.dart';
import '../foundation/rubber_surface.dart';
import '../foundation/rubber_theme.dart';

/// One option of a [RubberRadioGroup].
@immutable
class RubberRadioGroupItem<T> {
  const RubberRadioGroupItem({
    required this.value,
    this.label,
    this.description,
    this.enabled = true,
    this.semanticLabel,
  });

  final T value;

  /// Text next to the radio; tapping it selects the option too.
  final Widget? label;

  /// Muted helper text under the label.
  final Widget? description;
  final bool enabled;
  final String? semanticLabel;
}

/// Builds a custom option (for example a card) around its [radio] well.
///
/// The whole option is tappable; [selected] lets it light up.
typedef RubberRadioGroupItemBuilder<T> = Widget Function(
  BuildContext context,
  RubberRadioGroupItem<T> item,
  bool selected,
  Widget radio,
);

/// A set of mutually exclusive options.
///
/// Each radio is a round well pressed into the page. The selected dot is a
/// single rubber ball: choose another option and it travels over like goo,
/// its leading edge racing ahead while the tail lags, then wobbles into the
/// new well, which jiggles as it lands.
///
/// The group is one Tab stop; the arrow keys move the selection (skipping
/// disabled options) and Space selects the first option when none is.
class RubberRadioGroup<T> extends StatefulWidget {
  const RubberRadioGroup({
    super.key,
    required this.items,
    required this.value,
    required this.onChanged,
    this.direction = Axis.vertical,
    this.spacing = 14,
    this.crossAxisAlignment = CrossAxisAlignment.start,
    this.size = 20,
    this.color,
    this.invalid = false,
    this.itemBuilder,
    this.focusNode,
    this.autofocus = false,
    this.semanticLabel,
  });

  final List<RubberRadioGroupItem<T>> items;

  /// The selected value, or null for none.
  final T? value;

  /// Null disables the whole group.
  final ValueChanged<T>? onChanged;

  /// Vertical stacks the options; horizontal wraps them in rows.
  final Axis direction;
  final double spacing;

  /// How options line up in a vertical group (use stretch for cards).
  final CrossAxisAlignment crossAxisAlignment;

  /// Diameter of each radio well.
  final double size;

  /// Rubber of the ball. Defaults to the theme's primary.
  final RubberColor? color;

  /// Draws destructive rings around the wells.
  final bool invalid;

  /// Replaces the default "radio + label" row of each option.
  final RubberRadioGroupItemBuilder<T>? itemBuilder;
  final FocusNode? focusNode;
  final bool autofocus;
  final String? semanticLabel;

  @override
  State<RubberRadioGroup<T>> createState() => _RubberRadioGroupState<T>();
}

class _RadioMoveIntent extends Intent {
  const _RadioMoveIntent(this.delta);

  final int delta;
}

class _RubberRadioGroupState<T> extends State<RubberRadioGroup<T>> {
  static const Map<ShortcutActivator, Intent> _shortcuts =
      <ShortcutActivator, Intent>{
        SingleActivator(LogicalKeyboardKey.arrowDown): _RadioMoveIntent(1),
        SingleActivator(LogicalKeyboardKey.arrowRight): _RadioMoveIntent(1),
        SingleActivator(LogicalKeyboardKey.arrowUp): _RadioMoveIntent(-1),
        SingleActivator(LogicalKeyboardKey.arrowLeft): _RadioMoveIntent(-1),
      };

  final RubberController _ball = RubberController();
  final List<RubberController> _wells = [];
  bool _focusVisible = false;
  int? _hovered;

  bool get _groupEnabled => widget.onChanged != null;
  bool get _focusable => _groupEnabled && widget.items.any((i) => i.enabled);

  int? get _selected {
    if (widget.value == null) return null;
    final i = widget.items.indexWhere((it) => it.value == widget.value);
    return i < 0 ? null : i;
  }

  /// The option that shows the keyboard focus glow.
  int? get _cursor {
    final s = _selected;
    if (s != null) return s;
    final i = widget.items.indexWhere((it) => it.enabled);
    return i < 0 ? null : i;
  }

  @override
  void initState() {
    super.initState();
    _syncWells();
  }

  @override
  void didUpdateWidget(covariant RubberRadioGroup<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncWells();
    if (oldWidget.value != widget.value) {
      final i = _selected;
      if (i != null) {
        _wells[i].jiggle(0.55);
        _ball.jiggle(0.6);
      }
    }
  }

  void _syncWells() {
    while (_wells.length < widget.items.length) {
      _wells.add(RubberController());
    }
    if (_wells.length > widget.items.length) {
      _wells.removeRange(widget.items.length, _wells.length);
    }
  }

  void _select(int i) {
    final item = widget.items[i];
    if (widget.onChanged == null || !item.enabled) return;
    if (i != _selected) widget.onChanged!(item.value);
  }

  void _move(int delta) {
    final n = widget.items.length;
    if (n == 0 || !_groupEnabled) return;
    var i = _selected ?? (delta > 0 ? -1 : n);
    for (var k = 0; k < n; k++) {
      i = (i + delta) % n;
      if (widget.items[i].enabled) {
        _select(i);
        return;
      }
    }
  }

  Widget _buildRadio(RubberThemeData theme, int i, bool enabled) {
    final s = widget.size;
    return SizedBox.square(
      dimension: s,
      child: Stack(
        children: [
          Positioned.fill(
            child: RubberBody(
              controller: _wells[i],
              inset: true,
              circle: true,
              interactive: false,
              texture: RubberTexture.none,
              elevation: 0,
              squishiness: 0.9,
              focused: _focusVisible && i == _cursor,
              ringColor: widget.invalid
                  ? theme.destructive.colors.first
                  : (_hovered == i && enabled
                        ? theme.focusRing.withValues(alpha: 0.4)
                        : null),
              ringWidth: widget.invalid ? 1.5 : 1,
            ),
          ),
          Center(
            child: RubberIndicatorTarget(
              id: i,
              child: SizedBox.square(dimension: s * 0.58),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildItem(
    BuildContext context,
    RubberThemeData theme,
    int i,
    bool selected,
  ) {
    final item = widget.items[i];
    final enabled = _groupEnabled && item.enabled;
    final radio = _buildRadio(theme, i, enabled);
    Widget content;
    if (widget.itemBuilder != null) {
      content = widget.itemBuilder!(context, item, selected, radio);
    } else if (item.label == null && item.description == null) {
      content = radio;
    } else {
      content = Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          radio,
          const SizedBox(width: 10),
          Flexible(
            child: Padding(
              padding: EdgeInsets.only(
                top: math.max(0, (widget.size - 19) / 2),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (item.label != null)
                    DefaultTextStyle.merge(
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        height: 1.35,
                      ),
                      child: item.label!,
                    ),
                  if (item.description != null) ...[
                    const SizedBox(height: 3),
                    DefaultTextStyle.merge(
                      style: theme.typography.small.copyWith(
                        color: theme.mutedForeground,
                        fontWeight: FontWeight.w400,
                      ),
                      child: item.description!,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      );
    }
    return MergeSemantics(
      child: Semantics(
        inMutuallyExclusiveGroup: true,
        checked: selected,
        enabled: enabled,
        label: item.semanticLabel,
        child: MouseRegion(
          cursor: enabled
              ? SystemMouseCursors.click
              : SystemMouseCursors.forbidden,
          onEnter: (_) => setState(() => _hovered = i),
          onExit: (_) {
            if (_hovered == i) setState(() => _hovered = null);
          },
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: enabled ? () => _select(i) : null,
            child: RubberFade(opacity: item.enabled ? 1 : 0.5, child: content),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final selected = _selected;
    final children = <Widget>[
      for (var i = 0; i < widget.items.length; i++)
        _buildItem(context, theme, i, i == selected),
    ];

    Widget layout;
    if (widget.direction == Axis.vertical) {
      layout = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: widget.crossAxisAlignment,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) SizedBox(height: widget.spacing),
            children[i],
          ],
        ],
      );
    } else {
      layout = Wrap(
        spacing: widget.spacing * 1.6,
        runSpacing: widget.spacing,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: children,
      );
    }

    layout = RubberIndicator(
      active: selected,
      circle: true,
      color: widget.color ?? theme.primary,
      foreground: true,
      elevation: 0.7,
      stiffness: 300,
      lag: 0.35,
      controller: _ball,
      child: layout,
    );

    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: widget.semanticLabel,
      child: FocusableActionDetector(
        enabled: _focusable,
        focusNode: widget.focusNode,
        autofocus: widget.autofocus,
        onShowFocusHighlight: (v) => setState(() => _focusVisible = v),
        shortcuts: _shortcuts,
        actions: <Type, Action<Intent>>{
          _RadioMoveIntent: CallbackAction<_RadioMoveIntent>(
            onInvoke: (intent) {
              _move(intent.delta);
              return null;
            },
          ),
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              final c = _cursor;
              if (c != null) _select(c);
              return null;
            },
          ),
        },
        child: RubberFade(opacity: _groupEnabled ? 1 : 0.5, child: layout),
      ),
    );
  }
}
