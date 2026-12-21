/// A repaint boundary that is only there when it pays off (internal).
library;

import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// Keeps [child] from being painted again each time something around it
/// moves: the rubber it sits on, a blob sliding behind it, a scroll view.
///
/// Like a [RepaintBoundary], that takes a layer, and every layer takes time
/// on every frame. For a label or an icon it is cheaper to paint them again,
/// so only larger content gets one.
class RubberContentLayer extends SingleChildRenderObjectWidget {
  const RubberContentLayer({super.key, this.enabled = true, super.child});

  /// False when nothing around [child] can move.
  final bool enabled;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      RenderRubberContentLayer(enabled);

  @override
  void updateRenderObject(
    BuildContext context,
    RenderRubberContentLayer renderObject,
  ) => renderObject.enabled = enabled;
}

class RenderRubberContentLayer extends RenderProxyBox {
  RenderRubberContentLayer(this._enabled);

  /// Content with more render objects than this gets a layer.
  static const int _few = 16;

  bool _enabled;
  set enabled(bool value) {
    if (value == _enabled) return;
    _enabled = value;
    markNeedsCompositingBitsUpdate();
    markNeedsPaint();
  }

  bool _large = false;

  // Never without a child: a new render object must not start out as one, or
  // it couldn't change its mind before it is first painted.
  @override
  bool get isRepaintBoundary => child != null && _enabled && _large;

  @override
  void performLayout() {
    super.performLayout();
    _update();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    super.paint(context, offset);
    // Content in a box of a fixed size can grow without a layout up here.
    if (_isLarge() == _large) return;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (attached) _update();
    });
  }

  bool _isLarge() {
    var left = _few;
    void count(RenderObject child) {
      // Content with layers of its own can't share one anyway.
      left -= child.isRepaintBoundary ? _few : 1;
      if (left > 0) child.visitChildren(count);
    }

    visitChildren(count);
    return left <= 0;
  }

  void _update() {
    final large = _isLarge();
    if (large == _large) return;
    _large = large;
    markNeedsCompositingBitsUpdate();
    markNeedsPaint();
  }
}
