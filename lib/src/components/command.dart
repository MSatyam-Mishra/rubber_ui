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
import '../foundation/rubber_theme.dart';
import 'alert_dialog.dart';
import 'input.dart';
import 'separator.dart';

/// Scores how well [item] matches [query] (already trimmed and lower-cased).
/// Return 0 to hide the item; higher scores sort first.
typedef RubberCommandFilter = double Function(
  RubberCommandItem item,
  String query,
);

/// An entry of a [RubberCommand]: a [RubberCommandItem], a [RubberCommandGroup]
/// or a [RubberCommandSeparator].
@immutable
sealed class RubberCommandEntry {
  const RubberCommandEntry();
}

/// One command of a [RubberCommand].
class RubberCommandItem extends RubberCommandEntry {
  const RubberCommandItem({
    required this.label,
    this.icon,
    this.shortcut,
    this.keywords = const <String>[],
    this.onSelected,
    this.enabled = true,
    this.checked = false,
  });

  /// Shown in the list and matched by the search.
  final String label;

  /// Icon before the label.
  final Widget? icon;

  /// Shortcut hint after the label, usually a [RubberKbd] or [RubberKbdGroup].
  final Widget? shortcut;

  /// Extra words the search matches (synonyms, ids...).
  final List<String> keywords;

  /// Runs when the item is clicked or picked with Enter.
  final VoidCallback? onSelected;

  /// Disabled items are dimmed and skipped by the keyboard.
  final bool enabled;

  /// Shows a check mark at the end (used by pickers such as comboboxes).
  final bool checked;
}

/// A titled group of [RubberCommandItem]s. Hidden while none of its items
/// match the search.
class RubberCommandGroup extends RubberCommandEntry {
  const RubberCommandGroup({this.heading, required this.items});

  /// Muted heading above the items.
  final String? heading;
  final List<RubberCommandItem> items;
}

/// A groove between groups. Hidden while searching.
class RubberCommandSeparator extends RubberCommandEntry {
  const RubberCommandSeparator();
}

/// A command palette: a search field above a filtered list of commands.
///
/// Typing filters the items by label and keywords (case-insensitive
/// substring, falling back to fuzzy in-order letters); groups without
/// matches disappear and [emptyText] shows when nothing matches. One rubber
/// blob marks the highlighted command and slides like goo as the arrow keys
/// or the pointer move it; Enter (or a click) runs the command and squishes
/// the blob.
///
/// Give it a bounded width. For a modal palette use [showRubberCommandDialog].
class RubberCommand extends StatefulWidget {
  const RubberCommand({
    super.key,
    required this.children,
    this.placeholder = 'Type a command or search...',
    this.emptyText = 'No results found.',
    this.empty,
    this.autofocus = false,
    this.maxHeight = 300,
    this.onSelected,
    this.controller,
    this.focusNode,
    this.filter,
    this.loop = false,
    this.decorated = true,
    this.color,
    this.elevation = 1,
    this.highlightColor,
  });

  /// [RubberCommandGroup]s, [RubberCommandItem]s and [RubberCommandSeparator]s.
  final List<RubberCommandEntry> children;

  /// Hint in the search field.
  final String placeholder;

  /// Shown when no command matches.
  final String emptyText;

  /// Custom empty state; replaces [emptyText].
  final Widget? empty;
  final bool autofocus;

  /// Maximum height of the list before it scrolls.
  final double maxHeight;

  /// Called with the chosen item, before the item's own
  /// [RubberCommandItem.onSelected] (e.g. to close a surrounding dialog).
  final ValueChanged<RubberCommandItem>? onSelected;

  /// The search text.
  final TextEditingController? controller;

  /// Focus node of the search field.
  final FocusNode? focusNode;

  /// Custom matching; see [RubberCommandFilter].
  final RubberCommandFilter? filter;

  /// Arrow keys wrap around at the ends.
  final bool loop;

  /// Draw its own rubber container. Turn off inside panels and cards.
  final bool decorated;

  /// Rubber of the container. Defaults to the theme's surface.
  final RubberColor? color;
  final double elevation;

  /// Rubber of the highlight blob. Defaults to the theme's primary.
  final RubberColor? highlightColor;

  /// The default matcher: prefix > word start > substring > keyword >
  /// fuzzy (letters in order, fewer gaps score higher).
  static double defaultFilter(RubberCommandItem item, String query) {
    if (query.isEmpty) return 1;
    final label = item.label.toLowerCase();
    if (label.startsWith(query)) return 5;
    if (label.contains(' $query')) return 4;
    if (label.contains(query)) return 3;
    for (final keyword in item.keywords) {
      final k = keyword.toLowerCase();
      if (k.startsWith(query)) return 2.5;
      if (k.contains(query)) return 2;
    }
    return _fuzzy(label, query.replaceAll(' ', ''));
  }

  static double _fuzzy(String text, String query) {
    if (query.isEmpty) return 0;
    var from = 0;
    var gaps = 0;
    int? last;
    for (var i = 0; i < query.length; i++) {
      final at = text.indexOf(query[i], from);
      if (at < 0) return 0;
      if (last != null) gaps += at - last - 1;
      last = at;
      from = at + 1;
    }
    return 1 / (1 + gaps * 0.25);
  }

  @override
  State<RubberCommand> createState() => _RubberCommandState();
}

/// A run of items under one (optional) heading, after filtering.
class _Block {
  _Block(this.heading) : separator = false;
  _Block.separator() : heading = null, separator = true;

  final String? heading;
  final bool separator;
  final List<(int, RubberCommandItem, double)> items = [];
}

class _RubberCommandState extends State<RubberCommand> {
  final ScrollController _scroll = ScrollController();
  final RubberController _blob = RubberController();
  final Map<int, GlobalKey> _rowKeys = <int, GlobalKey>{};
  TextEditingController? _ownText;
  FocusNode? _ownFocus;
  String _query = '';
  int? _active;

  /// False while an ancestor (a popping panel, a dropping dialog) is still
  /// animating its transform; see [_Settle].
  bool _settled = false;

  /// Visible, enabled item ids in display order (rebuilt every build).
  List<int> _order = const [];
  Map<int, RubberCommandItem> _byId = const {};

  TextEditingController get _text =>
      widget.controller ?? (_ownText ??= TextEditingController());
  FocusNode get _focus =>
      widget.focusNode ??
      (_ownFocus ??= FocusNode(debugLabel: 'RubberCommand'));
  bool get _reduceMotion =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  @override
  void initState() {
    super.initState();
    _text.addListener(_queryChanged);
    _query = _text.text;
  }

  @override
  void didUpdateWidget(RubberCommand oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      (oldWidget.controller ?? _ownText)?.removeListener(_queryChanged);
      _text.addListener(_queryChanged);
      _query = _text.text;
    }
  }

  @override
  void dispose() {
    _text.removeListener(_queryChanged);
    _ownText?.dispose();
    _ownFocus?.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _queryChanged() {
    final q = _text.text;
    if (q == _query) return;
    setState(() {
      _query = q;
      _active = null; // re-highlights the best match
    });
    if (_scroll.hasClients && _scroll.offset != 0) _scroll.jumpTo(0);
  }

  // --------------------------------------------------------------- actions

  void _run(int id) {
    final item = _byId[id];
    if (item == null || !item.enabled) return;
    setState(() => _active = id);
    _blob.splat(0.6);
    widget.onSelected?.call(item);
    item.onSelected?.call();
  }

  void _move(int dir) {
    if (_order.isEmpty) return;
    final at = _active == null ? -1 : _order.indexOf(_active!);
    var next = at < 0 ? (dir > 0 ? 0 : _order.length - 1) : at + dir;
    if (next < 0 || next >= _order.length) {
      if (!widget.loop) return;
      next = (next + _order.length) % _order.length;
    }
    final id = _order[next];
    setState(() => _active = id);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _reveal(id);
    });
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.arrowDown) {
      _move(1);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowUp) {
      _move(-1);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.pageDown && _order.isNotEmpty) {
      setState(() => _active = _order.last);
      WidgetsBinding.instance.addPostFrameCallback((_) => _reveal(_order.last));
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.pageUp && _order.isNotEmpty) {
      setState(() => _active = _order.first);
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _reveal(_order.first),
      );
      return KeyEventResult.handled;
    }
    if ((key == LogicalKeyboardKey.enter ||
            key == LogicalKeyboardKey.numpadEnter) &&
        event is KeyDownEvent) {
      if (_active != null) _run(_active!);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  /// Scrolls the list (and only the list) so the row is visible.
  void _reveal(int id) {
    if (!mounted) return;
    final box = _rowKeys[id]?.currentContext?.findRenderObject();
    if (box == null || !box.attached || !_scroll.hasClients) return;
    final viewport = RenderAbstractViewport.maybeOf(box);
    if (viewport == null) return;
    final position = _scroll.position;
    final top = viewport.getOffsetToReveal(box, 0).offset;
    final bottom = viewport.getOffsetToReveal(box, 1).offset;
    double target;
    if (position.pixels > top) {
      target = top;
    } else if (position.pixels < bottom) {
      target = bottom;
    } else {
      return;
    }
    target = target.clamp(position.minScrollExtent, position.maxScrollExtent);
    if (_reduceMotion) {
      position.jumpTo(target);
    } else {
      position.animateTo(
        target,
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOutCubic,
      );
    }
  }

  // ----------------------------------------------------------------- model

  List<_Block> _filter() {
    final q = _query.trim().toLowerCase();
    final score = widget.filter ?? RubberCommand.defaultFilter;
    final blocks = <_Block>[];
    var id = 0;
    _Block? loose;
    void add(_Block block, RubberCommandItem item) {
      final s = q.isEmpty ? 1.0 : score(item, q);
      if (s > 0) block.items.add((id, item, s));
      id++;
    }

    for (final entry in widget.children) {
      switch (entry) {
        case RubberCommandItem():
          if (loose == null) {
            loose = _Block(null);
            blocks.add(loose);
          }
          add(loose, entry);
        case RubberCommandGroup():
          loose = null;
          final block = _Block(entry.heading);
          for (final item in entry.items) {
            add(block, item);
          }
          blocks.add(block);
        case RubberCommandSeparator():
          loose = null;
          blocks.add(_Block.separator());
      }
    }
    if (q.isNotEmpty) {
      for (final block in blocks) {
        // Best matches first; ties keep their order (List.sort is not stable).
        final indexed = block.items.indexed.toList()
          ..sort((a, b) {
            final c = b.$2.$3.compareTo(a.$2.$3);
            return c != 0 ? c : a.$1.compareTo(b.$1);
          });
        block.items
          ..clear()
          ..addAll(indexed.map((e) => e.$2));
      }
    }
    // Drop empty groups, and separators that would not sit between two
    // visible groups (all separators while searching).
    final visible = <_Block>[];
    for (final block in blocks) {
      if (block.separator) {
        if (q.isEmpty && visible.isNotEmpty && !visible.last.separator) {
          visible.add(block);
        }
      } else if (block.items.isNotEmpty) {
        visible.add(block);
      }
    }
    while (visible.isNotEmpty && visible.last.separator) {
      visible.removeLast();
    }
    return visible;
  }

  // ----------------------------------------------------------------- build

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final surface = widget.color ?? theme.surface;
    final blob = widget.highlightColor ?? theme.primary;
    final blocks = _filter();

    final order = <int>[];
    final byId = <int, RubberCommandItem>{};
    for (final block in blocks) {
      for (final (id, item, _) in block.items) {
        byId[id] = item;
        if (item.enabled) order.add(id);
      }
    }
    _order = order;
    _byId = byId;
    if (_active == null || !order.contains(_active)) {
      _active = order.isEmpty ? null : order.first;
    }

    final rows = <Widget>[];
    for (final block in blocks) {
      if (block.separator) {
        rows.add(
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 2, vertical: 2),
            child: RubberSeparator(interactive: false),
          ),
        );
        continue;
      }
      if (block.heading != null) {
        rows.add(
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 4),
            child: Text(
              block.heading!,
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
      for (final (id, item, _) in block.items) {
        rows.add(
          _CommandRow(
            key: _rowKeys.putIfAbsent(id, GlobalKey.new),
            id: id,
            item: item,
            active: _settled && id == _active,
            color: surface.on,
            activeColor: blob.on,
            mutedColor: theme.mutedForeground,
            onHover: (id) {
              if (_active != id) setState(() => _active = id);
            },
            onTap: _run,
          ),
        );
      }
    }

    final Widget list;
    if (rows.isEmpty) {
      list = Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 22),
        child:
            widget.empty ??
            Text(
              widget.emptyText,
              textAlign: TextAlign.center,
              style: theme.textStyle.copyWith(
                color: theme.mutedForeground,
                fontSize: 13.5,
              ),
            ),
      );
    } else {
      list = ConstrainedBox(
        constraints: BoxConstraints(maxHeight: widget.maxHeight),
        child: SingleChildScrollView(
          controller: _scroll,
          padding: const EdgeInsets.only(top: 2),
          child: RubberIndicator(
            // A placeholder id until things settle, so the blob plops in on
            // the right row afterwards.
            active: _settled ? _active : -1,
            controller: _blob,
            color: blob,
            borderRadius: theme.radius * 0.6,
            elevation: 0.7,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: rows,
            ),
          ),
        ),
      );
    }

    final search = Focus(
      canRequestFocus: false,
      skipTraversal: true,
      includeSemantics: false,
      onKeyEvent: _onKey,
      child: RubberInput(
        controller: _text,
        focusNode: _focus,
        autofocus: widget.autofocus,
        placeholder: widget.placeholder,
        semanticLabel: widget.placeholder,
        leading: const RubberIcon(RubberIcons.search),
        textInputAction: TextInputAction.go,
        // Soft keyboards: "Go" runs the highlighted command and keeps focus.
        onEditingComplete: () {},
        onSubmitted: (_) {
          if (_active != null) _run(_active!);
        },
      ),
    );

    Widget body = LayoutBuilder(
      builder: (context, constraints) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          search,
          const SizedBox(height: 6),
          if (constraints.hasBoundedHeight) Flexible(child: list) else list,
        ],
      ),
    );
    body = DefaultTextStyle.merge(
      style: TextStyle(color: surface.on, fontSize: 14, height: 1.4),
      child: _Settle(
        onSettled: () {
          if (mounted) setState(() => _settled = true);
        },
        child: body,
      ),
    );

    if (!widget.decorated) return body;
    return RubberBody(
      color: surface,
      elevation: widget.elevation,
      borderRadius: theme.radius,
      squishiness: 0.5,
      padding: const EdgeInsets.all(7),
      child: body,
    );
  }
}

/// One command row: icon, label, shortcut and check over the shared blob.
class _CommandRow extends StatelessWidget {
  const _CommandRow({
    super.key,
    required this.id,
    required this.item,
    required this.active,
    required this.color,
    required this.activeColor,
    required this.mutedColor,
    required this.onHover,
    required this.onTap,
  });

  final int id;
  final RubberCommandItem item;
  final bool active;
  final Color color;
  final Color activeColor;
  final Color mutedColor;
  final ValueChanged<int> onHover;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = item.enabled;
    Widget row = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 38),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 5, 9, 5),
        child: Row(
          children: [
            if (item.icon != null) ...[
              IconTheme.merge(
                data: const IconThemeData(size: 16),
                child: item.icon!,
              ),
              const SizedBox(width: 10),
            ],
            Expanded(
              child: Text(
                item.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (item.shortcut != null) ...[
              const SizedBox(width: 12),
              item.shortcut!,
            ],
            if (item.checked) ...[
              const SizedBox(width: 10),
              const RubberIcon(RubberIcons.check, size: 15, strokeWidth: 2.4),
            ],
          ],
        ),
      ),
    );
    row = TweenAnimationBuilder<Color?>(
      tween: ColorTween(end: active ? activeColor : color),
      duration: const Duration(milliseconds: 140),
      builder: (context, c, child) => DefaultTextStyle.merge(
        style: TextStyle(color: c),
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
      enabled: enabled,
      selected: active,
      checked: item.checked ? true : null,
      label: item.label,
      onTap: enabled ? () => onTap(id) : null,
      child: MouseRegion(
        cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
        onHover: enabled ? (_) => onHover(id) : null,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: enabled ? () => onTap(id) : null,
          child: RubberIndicatorTarget(
            id: id,
            child: ExcludeSemantics(child: row),
          ),
        ),
      ),
    );
  }
}

/// Shows a [RubberCommand] palette in a modal rubber dialog.
///
/// The dialog drops in like the other Rubber dialogs and focuses the search
/// field. Picking a command closes it first and then runs the command;
/// Escape or a tap on the barrier closes it too. Completes with the picked
/// item, or null when dismissed.
Future<RubberCommandItem?> showRubberCommandDialog({
  required BuildContext context,
  required List<RubberCommandEntry> children,
  String placeholder = 'Type a command or search...',
  String emptyText = 'No results found.',
  RubberCommandFilter? filter,
  double width = 540,
  double maxHeight = 340,
  bool useRootNavigator = true,
  RouteSettings? routeSettings,
}) {
  final navigator = Navigator.of(context, rootNavigator: useRootNavigator);
  final themes = InheritedTheme.capture(from: context, to: navigator.context);
  final theme = RubberTheme.of(context);
  return navigator.push<RubberCommandItem>(
    RubberDialogRoute<RubberCommandItem>(
      themes: themes,
      barrierColor: theme.barrierColor,
      barrierDismissible: true,
      barrierLabel: 'Close command palette',
      settings: routeSettings,
      builder: (context) => _CommandDialog(
        width: width,
        maxHeight: maxHeight,
        placeholder: placeholder,
        emptyText: emptyText,
        filter: filter,
        children: children,
      ),
    ),
  );
}

class _CommandDialog extends StatelessWidget {
  const _CommandDialog({
    required this.width,
    required this.maxHeight,
    required this.placeholder,
    required this.emptyText,
    required this.filter,
    required this.children,
  });

  final double width;
  final double maxHeight;
  final String placeholder;
  final String emptyText;
  final RubberCommandFilter? filter;
  final List<RubberCommandEntry> children;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: const Alignment(0, -0.45),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: width),
          child: Semantics(
            scopesRoute: true,
            namesRoute: true,
            explicitChildNodes: true,
            label: 'Command palette',
            child: CallbackShortcuts(
              bindings: <ShortcutActivator, VoidCallback>{
                const SingleActivator(LogicalKeyboardKey.escape): () =>
                    Navigator.of(context).maybePop(),
              },
              child: RubberCommand(
                autofocus: true,
                elevation: 2.2,
                maxHeight: maxHeight,
                placeholder: placeholder,
                emptyText: emptyText,
                filter: filter,
                onSelected: (item) => Navigator.of(context).pop(item),
                children: children,
              ),
            ),
          ),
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
  const _Settle({required this.onSettled, required this.child});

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
    if (_stable >= 2 || elapsed >= const Duration(milliseconds: 800)) {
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
