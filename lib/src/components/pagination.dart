import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../foundation/rubber_body.dart';
import '../foundation/rubber_color.dart';
import '../foundation/rubber_fade.dart';
import '../foundation/rubber_icons.dart';
import '../foundation/rubber_indicator.dart';
import '../foundation/rubber_theme.dart';
import 'button.dart';

/// Page navigation: previous, page numbers with ellipses, next.
///
/// The current page sits under a single rubber blob that slides from number
/// to number like goo (leading edge first, the tail catching up) and wobbles
/// into place. Numbers squash when pressed; previous / next are disabled at
/// the ends. Every control is focusable and activates with Enter or Space.
///
/// Pages are 1-based. [siblingCount] numbers are shown on each side of the
/// current page and [boundaryCount] at each end; the gaps become ellipses.
class RubberPagination extends StatefulWidget {
  const RubberPagination({
    super.key,
    required this.page,
    required this.pageCount,
    this.onChanged,
    this.siblingCount = 1,
    this.boundaryCount = 1,
    this.showPreviousNext = true,
    this.showLabels = true,
    this.previousLabel = 'Previous',
    this.nextLabel = 'Next',
    this.color,
    this.semanticLabel = 'Pagination',
  }) : assert(pageCount >= 0),
       assert(siblingCount >= 0 && boundaryCount >= 0);

  /// The current page (1-based).
  final int page;
  final int pageCount;

  /// Called with the page to go to. Null disables the whole control.
  final ValueChanged<int>? onChanged;

  /// Pages shown on each side of the current page.
  final int siblingCount;

  /// Pages always shown at the start and at the end.
  final int boundaryCount;
  final bool showPreviousNext;

  /// Show "Previous" / "Next" text (hidden automatically when space is short).
  final bool showLabels;
  final String previousLabel;
  final String nextLabel;

  /// Rubber of the current-page blob. Defaults to the theme's primary.
  final RubberColor? color;
  final String semanticLabel;

  /// The page numbers to show, with null for an ellipsis.
  ///
  /// ```dart
  /// RubberPagination.pageItems(page: 10, pageCount: 20) // [1, null, 9, 10, 11, null, 20]
  /// ```
  static List<int?> pageItems({
    required int page,
    required int pageCount,
    int siblingCount = 1,
    int boundaryCount = 1,
  }) {
    if (pageCount <= 0) return const [];
    final count = pageCount;
    final current = page.clamp(1, count);
    List<int> range(int a, int b) => [for (var i = a; i <= b; i++) i];

    final startPages = range(1, math.min(boundaryCount, count));
    final endPages = range(
      math.max(count - boundaryCount + 1, boundaryCount + 1),
      count,
    );
    final siblingsStart = math.max(
      math.min(
        current - siblingCount,
        count - boundaryCount - siblingCount * 2 - 1,
      ),
      boundaryCount + 2,
    );
    final siblingsEnd = math.min(
      math.max(current + siblingCount, boundaryCount + siblingCount * 2 + 2),
      endPages.isNotEmpty ? endPages.first - 2 : count - 1,
    );

    final items = <int?>[...startPages];
    if (siblingsStart > boundaryCount + 2) {
      items.add(null);
    } else if (boundaryCount + 1 < count - boundaryCount) {
      items.add(boundaryCount + 1);
    }
    items.addAll(range(siblingsStart, siblingsEnd));
    if (siblingsEnd < count - boundaryCount - 1) {
      items.add(null);
    } else if (count - boundaryCount > boundaryCount) {
      items.add(count - boundaryCount);
    }
    items.addAll(endPages);

    // Drop duplicates and out-of-range numbers that tiny counts can produce.
    final seen = <int>{};
    final result = <int?>[];
    for (final item in items) {
      if (item == null) {
        if (result.isEmpty || result.last != null) result.add(null);
      } else if (item >= 1 && item <= count && seen.add(item)) {
        result.add(item);
      }
    }
    return result;
  }

  @override
  State<RubberPagination> createState() => _RubberPaginationState();
}

class _RubberPaginationState extends State<RubberPagination> {
  final RubberController _blob = RubberController();

  bool get _enabled => widget.onChanged != null;

  @override
  void didUpdateWidget(RubberPagination oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.page != widget.page) _blob.jiggle(0.5);
  }

  void _go(int page) {
    final target = math.min(math.max(page, 1), math.max(1, widget.pageCount));
    if (target == widget.page || !_enabled) return;
    widget.onChanged!(target);
  }

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final color = widget.color ?? theme.primary;
    final count = widget.pageCount;
    final page = widget.page;
    final items = RubberPagination.pageItems(
      page: page,
      pageCount: count,
      siblingCount: widget.siblingCount,
      boundaryCount: widget.boundaryCount,
    );
    final canPrev = _enabled && page > 1;
    final canNext = _enabled && page < count;

    return LayoutBuilder(
      builder: (context, constraints) {
        // Measure the row; drop the labels when it would not fit, and scale
        // it down as a last resort.
        final scaler = MediaQuery.textScalerOf(context);
        final numberStyle = theme.textStyle.copyWith(
          fontSize: 14,
          height: 1.2,
          fontWeight: FontWeight.w700,
        );
        final labelStyle = theme.textStyle.copyWith(
          fontSize: 14,
          height: 1.2,
          fontWeight: FontWeight.w600,
        );
        var numbersWidth = 0.0;
        for (var i = 0; i < items.length; i++) {
          final n = items[i];
          numbersWidth +=
              (i > 0 ? 4 : 0) +
              (n == null
                  ? 34
                  : math.max(38, _textWidth('$n', numberStyle, scaler) + 21));
        }
        final labelled = widget.showPreviousNext
            ? 2 * (36 + 16 + 8 + 6) +
                  _textWidth(widget.previousLabel, labelStyle, scaler) +
                  _textWidth(widget.nextLabel, labelStyle, scaler) +
                  2
            : 0.0;
        final compact = widget.showPreviousNext ? 2 * (40 + 6) : 0.0;
        final bounded = constraints.hasBoundedWidth;
        final labels =
            widget.showLabels &&
            (!bounded || numbersWidth + labelled <= constraints.maxWidth);
        final tooWide =
            bounded &&
            numbersWidth + (labels ? labelled : compact) > constraints.maxWidth;

        Widget arrow({required bool next}) {
          final enabled = next ? canNext : canPrev;
          final label = next ? widget.nextLabel : widget.previousLabel;
          final icon = RubberIcon(
            next ? RubberIcons.chevronRight : RubberIcons.chevronLeft,
          );
          void go() => _go(next ? page + 1 : page - 1);
          if (!labels) {
            return RubberButton.icon(
              icon: icon,
              variant: RubberButtonVariant.ghost,
              semanticLabel: next ? 'Go to next page' : 'Go to previous page',
              onPressed: enabled ? go : null,
            );
          }
          return RubberButton(
            variant: RubberButtonVariant.ghost,
            leading: next ? null : icon,
            trailing: next ? icon : null,
            semanticLabel: next ? 'Go to next page' : 'Go to previous page',
            onPressed: enabled ? go : null,
            child: Text(label),
          );
        }

        final numbers = <Widget>[];
        for (var i = 0; i < items.length; i++) {
          final n = items[i];
          if (i > 0) numbers.add(const SizedBox(width: 4));
          if (n == null) {
            numbers.add(const _PaginationEllipsis());
          } else {
            numbers.add(
              RubberIndicatorTarget(
                id: n,
                child: _PageNumber(
                  page: n,
                  selected: n == page,
                  activeInk: color.on,
                  onPressed: _enabled ? () => _go(n) : null,
                ),
              ),
            );
          }
        }

        final row = Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (widget.showPreviousNext) ...[
              arrow(next: false),
              const SizedBox(width: 6),
            ],
            RubberFade(
              opacity: _enabled ? 1 : 0.5,
              child: RubberIndicator(
                active: page >= 1 && page <= count ? page : null,
                controller: _blob,
                color: color,
                borderRadius: math.max(6, theme.radius * 0.7),
                elevation: 0.8,
                child: Row(mainAxisSize: MainAxisSize.min, children: numbers),
              ),
            ),
            if (widget.showPreviousNext) ...[
              const SizedBox(width: 6),
              arrow(next: true),
            ],
          ],
        );

        return Semantics(
          container: true,
          explicitChildNodes: true,
          label: widget.semanticLabel,
          child: tooWide
              ? FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: row,
                )
              : row,
        );
      },
    );
  }
}

double _textWidth(String text, TextStyle style, TextScaler scaler) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
    textScaler: scaler,
    maxLines: 1,
  )..layout();
  final width = painter.width;
  painter.dispose();
  return width;
}

/// A page number: highlighted by the shared blob when current, a soft
/// painted wash on hover, squashes when pressed.
class _PageNumber extends StatefulWidget {
  const _PageNumber({
    required this.page,
    required this.selected,
    required this.activeInk,
    required this.onPressed,
  });

  final int page;
  final bool selected;
  final Color activeInk;
  final VoidCallback? onPressed;

  @override
  State<_PageNumber> createState() => _PageNumberState();
}

class _PageNumberState extends State<_PageNumber> {
  bool _hovered = false;
  bool _focused = false;
  bool _pressed = false;

  bool get _enabled => widget.onPressed != null;

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final radius = math.max(6.0, theme.radius * 0.7);
    final ink = widget.selected
        ? widget.activeInk
        : (_hovered && _enabled
              ? theme.foreground
              : theme.foreground.withValues(alpha: 0.8));
    final wash = _hovered && _enabled && !widget.selected;

    Widget number = AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      constraints: const BoxConstraints(minWidth: 38, minHeight: 38),
      padding: const EdgeInsets.symmetric(horizontal: 10),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        color: wash
            ? theme.secondary.base.withValues(alpha: theme.glow ? 0.5 : 0.65)
            : const Color(0x00000000),
        border: _focused
            ? Border.all(color: theme.focusRing, width: 1.8)
            : null,
      ),
      child: AnimatedDefaultTextStyle(
        duration: const Duration(milliseconds: 160),
        style: theme.textStyle.copyWith(
          fontSize: 14,
          height: 1.2,
          fontWeight: widget.selected ? FontWeight.w700 : FontWeight.w500,
          color: ink,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
        child: Text('${widget.page}'),
      ),
    );

    // Squash on press, spring back with an elastic overshoot on release.
    number = TweenAnimationBuilder<double>(
      tween: Tween<double>(end: _pressed ? 1 : 0),
      duration: Duration(milliseconds: _pressed ? 90 : 520),
      curve: _pressed ? Curves.easeOut : Curves.elasticOut,
      builder: (context, v, child) => Transform(
        alignment: Alignment.center,
        transform: Matrix4.diagonal3Values(1 + 0.08 * v, 1 - 0.14 * v, 1),
        child: child,
      ),
      child: number,
    );

    return Semantics(
      button: true,
      selected: widget.selected,
      enabled: _enabled,
      label: widget.selected
          ? 'Page ${widget.page}, current page'
          : 'Page ${widget.page}',
      excludeSemantics: true,
      onTap: widget.onPressed,
      child: FocusableActionDetector(
        enabled: _enabled,
        mouseCursor: _enabled
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        onShowFocusHighlight: (v) => setState(() => _focused = v),
        onShowHoverHighlight: (v) => setState(() => _hovered = v),
        actions: <Type, Action<Intent>>{
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              widget.onPressed?.call();
              return null;
            },
          ),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: _enabled ? (_) => setState(() => _pressed = true) : null,
          onTapUp: _enabled ? (_) => setState(() => _pressed = false) : null,
          onTapCancel: _enabled ? () => setState(() => _pressed = false) : null,
          onTap: widget.onPressed,
          child: number,
        ),
      ),
    );
  }
}

class _PaginationEllipsis extends StatelessWidget {
  const _PaginationEllipsis();

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    return Semantics(
      label: 'More pages',
      child: SizedBox(
        width: 34,
        height: 38,
        child: Center(
          child: RubberIcon(
            RubberIcons.moreHorizontal,
            size: 16,
            color: theme.mutedForeground,
          ),
        ),
      ),
    );
  }
}
