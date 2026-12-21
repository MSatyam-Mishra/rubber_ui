/// One shared heartbeat for everything that moves while nobody touches it
/// (internal).
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';

/// Something with a slow idle animation.
abstract interface class RubberIdler {
  /// Where it is on screen, to skip it while it can't be seen.
  RenderObject? get idleRenderObject;

  /// Advances the idle animation by [dt] seconds.
  void idle(double dt);
}

/// Drives the idle animation of all surfaces together.
///
/// The idle wobble and the twinkle are slow, so about 30 frames a second look
/// the same as 60 and cost half. Surfaces that are scrolled away or hidden are
/// skipped, and when none is visible no frames are drawn at all. On a slow
/// device the clock ticks less often, so that scrolling and touches come first.
abstract final class RubberClock {
  /// The time between two beats, in milliseconds: just under two frames, and
  /// longer on a device that can't keep up.
  static const double _interval = 28, _maxInterval = 140;

  /// Beats between two looks at whether something is on screen.
  static const int _lookEvery = 7;

  static final Map<RubberIdler, _Entry> _idlers = {};
  static Timer? _timer;
  static int? _frame;
  static Duration? _last;
  static int _beat = 0;

  /// How long a frame takes to make lately, in milliseconds.
  static double _work = 0;

  static void add(RubberIdler idler) {
    // A different start for each, so that they don't all look at once.
    if (_idlers.isEmpty) {
      SchedulerBinding.instance.addTimingsCallback(_onTimings);
    }
    _idlers.putIfAbsent(idler, () => _Entry(_beat + _idlers.length % 3));
    _arm();
  }

  static void remove(RubberIdler idler) {
    if (_idlers.remove(idler) == null || _idlers.isNotEmpty) return;
    SchedulerBinding.instance.removeTimingsCallback(_onTimings);
    _timer?.cancel();
    _timer = null;
    if (_frame != null) {
      SchedulerBinding.instance.cancelFrameCallbackWithId(_frame!);
    }
    _frame = null;
    _last = null;
  }

  static void _onTimings(List<FrameTiming> timings) {
    for (final t in timings) {
      final build = t.buildDuration.inMicroseconds / 1000;
      final raster = t.rasterDuration.inMicroseconds / 1000;
      // Browsers do both on the same thread, one after the other.
      final work = kIsWeb ? build + raster : math.max(build, raster);
      _work += (math.min(work, 100) - _work) * 0.2;
    }
  }

  static void _arm() {
    if (_timer != null || _frame != null) return;
    // Leave the device at least as much time for everything else.
    final wait = (_work * 2.2).clamp(_interval, _maxInterval);
    _timer = Timer(Duration(microseconds: (wait * 1000).round()), _tick);
  }

  static void _tick() {
    _timer = null;
    _beat++;
    var any = false;
    for (final MapEntry(key: idler, value: entry) in _idlers.entries) {
      if (_beat >= entry.lookAt) {
        entry
          ..visible = _isVisible(idler.idleRenderObject)
          ..lookAt = _beat + _lookEvery;
      }
      any = any || entry.visible;
    }
    if (any) {
      _frame = SchedulerBinding.instance.scheduleFrameCallback(_onFrame);
    } else {
      _last = null;
      _arm();
    }
  }

  static void _onFrame(Duration now) {
    _frame = null;
    final last = _last;
    _last = now;
    final dt = last == null
        ? 1 / 30
        : ((now - last).inMicroseconds / 1e6).clamp(0.0, 0.2);
    for (final MapEntry(key: idler, value: entry) in _idlers.entries.toList()) {
      if (entry.visible) idler.idle(dt);
    }
    if (_idlers.isNotEmpty) _arm();
  }

  static final Matrix4 _matrix = Matrix4.identity();

  /// Whether any part of [object] can be seen.
  static bool _isVisible(RenderObject? object) {
    if (object is! RenderBox || !object.attached || !object.hasSize) {
      return false;
    }
    // Shadows and glows reach a little further than the box.
    var rect = (Offset.zero & object.size).inflate(24);
    RenderObject child = object;
    for (
      var parent = child.parent;
      parent != null;
      child = parent, parent = parent.parent
    ) {
      if (parent is RenderView) return rect.overlaps(Offset.zero & parent.size);
      if (!parent.paintsChild(child)) return false;
      parent.applyPaintTransform(child, _matrix..setIdentity());
      rect = MatrixUtils.transformRect(_matrix, rect);
      final clip = parent.describeApproximatePaintClip(child);
      if (clip != null) {
        if (!rect.overlaps(clip)) return false;
        rect = rect.intersect(clip);
      }
    }
    return true;
  }
}

class _Entry {
  _Entry(this.lookAt);

  /// The beat of the next visibility check. Until then it counts as visible.
  int lookAt;
  bool visible = true;
}
