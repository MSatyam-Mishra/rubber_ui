import 'dart:async';

import 'package:flutter/widgets.dart';

import '../foundation/rubber_color.dart';
import '../foundation/rubber_overlay.dart';

/// A rich preview card that pops out of a trigger when it is hovered.
///
/// The card opens after the pointer rests on [child] for [openDelay] (or
/// when [child] gets keyboard focus), stays open while the pointer is over
/// the trigger or the card, and closes [closeDelay] after it leaves both.
/// It grows out of the trigger as rubber, overshoots and wobbles into
/// place; it also closes on an outside tap or Escape.
///
/// ```dart
/// RubberHoverCard(
///   content: const Text('The cross-platform UI toolkit.'),
///   child: RubberButton(variant: RubberButtonVariant.link, onPressed: () {}, child: const Text('@flutterdev')),
/// )
/// ```
class RubberHoverCard extends StatefulWidget {
  const RubberHoverCard({
    super.key,
    required this.child,
    required this.content,
    this.openDelay = const Duration(milliseconds: 600),
    this.closeDelay = const Duration(milliseconds: 300),
    this.side = RubberSide.bottom,
    this.align = RubberAlign.center,
    this.gap = 8,
    this.width = 320,
    this.padding = const EdgeInsets.all(18),
    this.color,
    this.enabled = true,
    this.controller,
    this.onOpenChanged,
  });

  /// The trigger (a link, avatar, mention...).
  final Widget child;

  /// What the card shows.
  final Widget content;

  /// How long the pointer must rest on the trigger before the card opens.
  final Duration openDelay;

  /// How long the card stays after the pointer leaves the trigger and card.
  final Duration closeDelay;
  final RubberSide side;
  final RubberAlign align;

  /// Space between the trigger and the card.
  final double gap;

  /// Card width; null sizes it to the content.
  final double? width;
  final EdgeInsetsGeometry padding;

  /// Rubber of the card. Defaults to the theme's surface.
  final RubberColor? color;

  /// When false the card never opens.
  final bool enabled;

  /// Opens and closes the card from outside.
  final MenuController? controller;

  /// Called with true when the card opens and false when it closes.
  final ValueChanged<bool>? onOpenChanged;

  @override
  State<RubberHoverCard> createState() => _RubberHoverCardState();
}

class _RubberHoverCardState extends State<RubberHoverCard> {
  MenuController? _ownController;
  Timer? _timer;
  bool _overTrigger = false;
  bool _overCard = false;
  bool _focused = false;
  bool _closing = false;

  MenuController get _menu =>
      widget.controller ?? (_ownController ??= MenuController());

  bool get _wanted => _overTrigger || _overCard || _focused;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _cancelTimer() {
    _timer?.cancel();
    _timer = null;
  }

  void _scheduleOpen() {
    _cancelTimer();
    if (!widget.enabled) return;
    if (_menu.isOpen) {
      // Coming back while it shrinks away: turn it around right away.
      if (_closing) _open();
      return;
    }
    if (widget.openDelay <= Duration.zero) {
      _open();
    } else {
      _timer = Timer(widget.openDelay, () {
        _timer = null;
        if (mounted && _wanted) _open();
      });
    }
  }

  void _open() {
    _closing = false;
    _menu.open();
  }

  void _scheduleClose() {
    _cancelTimer();
    if (!_menu.isOpen) return;
    _timer = Timer(widget.closeDelay, () {
      _timer = null;
      if (mounted && !_wanted && _menu.isOpen) {
        _closing = true;
        _menu.close();
      }
    });
  }

  void _focusChanged(bool focused) {
    if (focused == _focused) return;
    _focused = focused;
    if (focused) {
      if (!_overTrigger &&
          FocusManager.instance.highlightMode ==
              FocusHighlightMode.traditional) {
        _scheduleOpen();
      }
    } else if (!_overTrigger && !_overCard) {
      _scheduleClose();
    }
  }

  @override
  Widget build(BuildContext context) {
    return RubberAnchor(
      controller: _menu,
      side: widget.side,
      align: widget.align,
      gap: widget.gap,
      onOpen: () {
        _closing = false;
        widget.onOpenChanged?.call(true);
      },
      onClose: () {
        _closing = false;
        _overCard = false;
        widget.onOpenChanged?.call(false);
      },
      overlayBuilder: (context, controller) => MouseRegion(
        onEnter: (_) {
          _overCard = true;
          if (_closing) {
            _open();
          } else {
            _cancelTimer();
          }
        },
        onExit: (_) {
          _overCard = false;
          if (!_overTrigger) _scheduleClose();
        },
        child: Semantics(
          container: true,
          explicitChildNodes: true,
          child: RubberPanel(
            width: widget.width,
            color: widget.color,
            padding: widget.padding,
            child: widget.content,
          ),
        ),
      ),
      child: Focus(
        canRequestFocus: false,
        skipTraversal: true,
        includeSemantics: false,
        onFocusChange: _focusChanged,
        child: MouseRegion(
          onEnter: (_) {
            _overTrigger = true;
            _scheduleOpen();
          },
          onExit: (_) {
            _overTrigger = false;
            if (_menu.isOpen) {
              if (!_overCard) _scheduleClose();
            } else {
              _cancelTimer();
            }
          },
          child: widget.child,
        ),
      ),
    );
  }
}
