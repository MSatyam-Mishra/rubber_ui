import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../foundation/rubber_body.dart';
import '../foundation/rubber_color.dart';
import '../foundation/rubber_fade.dart';
import '../foundation/rubber_icons.dart';
import '../foundation/rubber_theme.dart';
import 'button.dart';
import 'spinner.dart';

/// What a [RubberSonner] toast is about. Sets its icon (and its rubber when
/// rich colors are on).
enum RubberSonnerType { normal, success, info, warning, error, loading }

/// Corner (or edge centre) of the screen where toasts stack up.
enum RubberSonnerPosition {
  topLeft,
  topCenter,
  topRight,
  bottomLeft,
  bottomCenter,
  bottomRight,
}

/// A button inside a toast. Pressing it also dismisses the toast.
@immutable
class RubberSonnerAction {
  const RubberSonnerAction({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;
}

/// Global settings of the toaster, see [RubberSonner.config].
@immutable
class RubberToasterConfig {
  const RubberToasterConfig({
    this.position = RubberSonnerPosition.bottomRight,
    this.expand = false,
    this.visibleToasts = 3,
    this.duration = const Duration(seconds: 4),
    this.gap = 14,
    this.offset = 24,
    this.width = 356,
    this.richColors = false,
    this.closeButton = false,
  });

  /// Where toasts appear unless a toast asks for another position.
  final RubberSonnerPosition position;

  /// Always show the stack fanned out instead of piled up.
  final bool expand;

  /// How many toasts are visible at once; older ones wait hidden.
  final int visibleToasts;

  /// Default time before a toast dismisses itself.
  final Duration duration;

  /// Space between toasts when the stack is fanned out.
  final double gap;

  /// Distance of the stack from the screen edges.
  final double offset;

  /// Width of a toast (narrower on small screens).
  final double width;

  /// Paint success / info / warning / error toasts in their status rubber.
  final bool richColors;

  /// Show a small close button on every toast.
  final bool closeButton;

  RubberToasterConfig copyWith({
    RubberSonnerPosition? position,
    bool? expand,
    int? visibleToasts,
    Duration? duration,
    double? gap,
    double? offset,
    double? width,
    bool? richColors,
    bool? closeButton,
  }) {
    return RubberToasterConfig(
      position: position ?? this.position,
      expand: expand ?? this.expand,
      visibleToasts: visibleToasts ?? this.visibleToasts,
      duration: duration ?? this.duration,
      gap: gap ?? this.gap,
      offset: offset ?? this.offset,
      width: width ?? this.width,
      richColors: richColors ?? this.richColors,
      closeButton: closeButton ?? this.closeButton,
    );
  }
}

/// Builds the content of a custom toast. Call [dismiss] to close it.
typedef RubberSonnerBuilder = Widget Function(
  BuildContext context,
  VoidCallback dismiss,
);

/// An opinionated toast stack (like sonner) that needs no setup.
///
/// Call [show] (or [success], [error], [info], [warning], [loading],
/// [promise], [custom]) from anywhere with a context. The first call inserts
/// a toaster into the root [Overlay]; each toast uses the [RubberTheme] of the
/// context that showed it.
///
/// Toasts pop in from the edge and land with a splat. They pile up with the
/// newest in front and older ones peeking out behind, scaled down. Hovering
/// the pile fans it out on springs and pauses the timers. Swipe a toast
/// toward the screen edge to throw it away (the rubber stretches as you
/// drag; let go early and it snaps back). Dismissed toasts shrink away.
abstract final class RubberSonner {
  static RubberToasterConfig _config = const RubberToasterConfig();

  /// Global toaster settings (position, expand, visible toasts, ...).
  static RubberToasterConfig get config => _config;
  static set config(RubberToasterConfig value) {
    _config = value;
    _hub.host?.wake();
  }

  /// Pass as `duration` to keep a toast until it is dismissed.
  static const Duration forever = Duration(days: 365);

  /// Shows a toast and returns its id. Passing the [id] of a toast that is
  /// still visible updates it in place (it jiggles).
  static Object show(
    BuildContext context,
    String title, {
    String? description,
    RubberSonnerType type = RubberSonnerType.normal,
    RubberSonnerAction? action,
    RubberSonnerAction? cancel,
    Duration? duration,
    Widget? icon,
    Object? id,
    RubberSonnerPosition? position,
    bool? richColors,
    bool? closeButton,
    bool dismissible = true,
    VoidCallback? onDismissed,
    VoidCallback? onAutoClose,
  }) {
    return _hub.upsert(context, id, position, (t) {
      t
        ..title = title
        ..description = description
        ..type = type
        ..action = action
        ..cancel = cancel
        ..duration = duration
        ..icon = icon
        ..richColors = richColors
        ..closeButton = closeButton
        ..dismissible = dismissible
        ..onDismissed = onDismissed
        ..onAutoClose = onAutoClose
        ..builder = null
        ..color = null
        ..padding = null
        ..width = null;
    });
  }

  /// A toast with a success icon.
  static Object success(
    BuildContext context,
    String title, {
    String? description,
    RubberSonnerAction? action,
    RubberSonnerAction? cancel,
    Duration? duration,
    Widget? icon,
    Object? id,
    RubberSonnerPosition? position,
    bool? richColors,
    bool? closeButton,
    VoidCallback? onDismissed,
  }) => show(
    context,
    title,
    type: RubberSonnerType.success,
    description: description,
    action: action,
    cancel: cancel,
    duration: duration,
    icon: icon,
    id: id,
    position: position,
    richColors: richColors,
    closeButton: closeButton,
    onDismissed: onDismissed,
  );

  /// A toast with an error icon.
  static Object error(
    BuildContext context,
    String title, {
    String? description,
    RubberSonnerAction? action,
    RubberSonnerAction? cancel,
    Duration? duration,
    Widget? icon,
    Object? id,
    RubberSonnerPosition? position,
    bool? richColors,
    bool? closeButton,
    VoidCallback? onDismissed,
  }) => show(
    context,
    title,
    type: RubberSonnerType.error,
    description: description,
    action: action,
    cancel: cancel,
    duration: duration,
    icon: icon,
    id: id,
    position: position,
    richColors: richColors,
    closeButton: closeButton,
    onDismissed: onDismissed,
  );

  /// A toast with an info icon.
  static Object info(
    BuildContext context,
    String title, {
    String? description,
    RubberSonnerAction? action,
    RubberSonnerAction? cancel,
    Duration? duration,
    Widget? icon,
    Object? id,
    RubberSonnerPosition? position,
    bool? richColors,
    bool? closeButton,
    VoidCallback? onDismissed,
  }) => show(
    context,
    title,
    type: RubberSonnerType.info,
    description: description,
    action: action,
    cancel: cancel,
    duration: duration,
    icon: icon,
    id: id,
    position: position,
    richColors: richColors,
    closeButton: closeButton,
    onDismissed: onDismissed,
  );

  /// A toast with a warning icon.
  static Object warning(
    BuildContext context,
    String title, {
    String? description,
    RubberSonnerAction? action,
    RubberSonnerAction? cancel,
    Duration? duration,
    Widget? icon,
    Object? id,
    RubberSonnerPosition? position,
    bool? richColors,
    bool? closeButton,
    VoidCallback? onDismissed,
  }) => show(
    context,
    title,
    type: RubberSonnerType.warning,
    description: description,
    action: action,
    cancel: cancel,
    duration: duration,
    icon: icon,
    id: id,
    position: position,
    richColors: richColors,
    closeButton: closeButton,
    onDismissed: onDismissed,
  );

  /// A toast with a spinner that stays until it is updated (show again with
  /// its id) or dismissed.
  static Object loading(
    BuildContext context,
    String title, {
    String? description,
    Object? id,
    RubberSonnerPosition? position,
    bool? closeButton,
    VoidCallback? onDismissed,
  }) => show(
    context,
    title,
    type: RubberSonnerType.loading,
    description: description,
    id: id,
    position: position,
    closeButton: closeButton,
    onDismissed: onDismissed,
  );

  /// Shows a loading toast while [future] runs, then turns it into a success
  /// toast (titled by [success]) or an error toast (titled by [error]).
  static Object promise<T>(
    BuildContext context,
    Future<T> future, {
    required String loading,
    required String Function(T value) success,
    required String Function(Object error) error,
    String? description,
    RubberSonnerPosition? position,
    Duration? duration,
  }) {
    final id = show(
      context,
      loading,
      type: RubberSonnerType.loading,
      description: description,
      position: position,
    );
    future.then<void>(
      (value) => _hub.update(id, (t) {
        t
          ..title = success(value)
          ..type = RubberSonnerType.success
          ..duration = duration;
      }),
      onError: (Object e, StackTrace _) => _hub.update(id, (t) {
        t
          ..title = error(e)
          ..type = RubberSonnerType.error
          ..duration = duration;
      }),
    );
    return id;
  }

  /// Shows a toast with your own content inside the rubber toast body.
  ///
  /// [color], [padding] and [width] style the body; the toast still stacks,
  /// swipes and times out like any other.
  static Object custom(
    BuildContext context, {
    required RubberSonnerBuilder builder,
    Object? id,
    Duration? duration,
    RubberSonnerPosition? position,
    double? width,
    RubberColor? color,
    EdgeInsetsGeometry? padding,
    bool dismissible = true,
    VoidCallback? onDismissed,
    VoidCallback? onAutoClose,
  }) {
    return _hub.upsert(context, id, position, (t) {
      t
        ..title = ''
        ..description = null
        ..type = RubberSonnerType.normal
        ..action = null
        ..cancel = null
        ..duration = duration
        ..icon = null
        ..richColors = null
        ..closeButton = null
        ..dismissible = dismissible
        ..onDismissed = onDismissed
        ..onAutoClose = onAutoClose
        ..builder = builder
        ..color = color
        ..padding = padding
        ..width = width;
    });
  }

  /// Dismisses the toast with [id], or every toast when [id] is null.
  static void dismiss([Object? id]) => _hub.dismiss(id);

  /// Ids of the toasts currently shown (not counting ones on their way out).
  static List<Object> get ids => [
    for (final t in _hub.toasts)
      if (!t.removing) t.id,
  ];
}

// ---------------------------------------------------------------- internals

final _SonnerHub _hub = _SonnerHub();

/// A damped spring for one animated value.
class _Spring {
  _Spring(double value) : x = value, target = value;

  double x;
  double v = 0;
  double target;

  void step(double dt, double k, double zeta) {
    final c = 2 * math.sqrt(k) * zeta;
    final a = -k * (x - target) - c * v;
    v += a * dt;
    x += v * dt;
  }

  bool settled(double eps) => (x - target).abs() < eps && v.abs() < eps * 20;

  void snap(double value) {
    x = target = value;
    v = 0;
  }
}

class _Toast {
  _Toast(this.id);

  final Object id;

  // Content.
  String title = '';
  String? description;
  RubberSonnerType type = RubberSonnerType.normal;
  RubberSonnerAction? action;
  RubberSonnerAction? cancel;
  Duration? duration;
  Widget? icon;
  bool? richColors;
  bool? closeButton;
  bool dismissible = true;
  VoidCallback? onDismissed;
  VoidCallback? onAutoClose;
  RubberSonnerBuilder? builder;
  RubberColor? color;
  EdgeInsetsGeometry? padding;
  double? width;
  RubberSonnerPosition position = RubberSonnerPosition.bottomRight;
  CapturedThemes? themes;

  // Lifecycle.
  bool removing = false;
  bool flung = false;
  bool swiping = false;
  bool entering = true;
  bool fresh = true;
  Timer? timer;
  Duration remaining = Duration.zero;
  final Stopwatch clock = Stopwatch();
  Widget? card;

  // Physics.
  double? natural;
  double swipeRaw = 0;
  final _Spring y = _Spring(0);
  final _Spring x = _Spring(0);
  final _Spring scale = _Spring(1);
  final _Spring height = _Spring(0);
  final _Spring opacity = _Spring(0);
  final _Spring fade = _Spring(1);
  final ValueNotifier<double> contentOpacity = ValueNotifier<double>(1);
  final RubberController body = RubberController();
}

class _SonnerHub {
  final List<_Toast> toasts = <_Toast>[]; // newest first
  final Set<RubberSonnerPosition> expanded = <RubberSonnerPosition>{};
  OverlayState? overlay;
  OverlayEntry? entry;
  _SonnerHostState? host;
  int _nextId = 1;

  RubberToasterConfig get config => RubberSonner.config;

  _Toast? find(Object id) {
    for (final t in toasts) {
      if (t.id == id && !t.removing) return t;
    }
    return null;
  }

  Object upsert(
    BuildContext context,
    Object? id,
    RubberSonnerPosition? position,
    void Function(_Toast t) apply,
  ) {
    _attach(context);
    var t = id == null ? null : find(id);
    final isNew = t == null;
    t ??= _Toast(id ?? _nextId++);
    t.themes = InheritedTheme.capture(from: context, to: overlay?.context);
    final oldPosition = t.position;
    t.position = position ?? config.position;
    apply(t);
    t.card = null;
    if (isNew) {
      toasts.insert(0, t);
    } else {
      if (oldPosition != t.position) _releaseGroup(oldPosition);
      t.body.jiggle(0.6);
    }
    _restartTimer(t);
    host?.wake();
    return t.id;
  }

  void update(Object id, void Function(_Toast t) apply) {
    final t = find(id);
    if (t == null) return;
    apply(t);
    t.card = null;
    t.body.jiggle(0.7);
    _restartTimer(t);
    host?.wake();
  }

  void dismiss(Object? id) {
    for (final t in List<_Toast>.of(toasts)) {
      if (id == null || t.id == id) remove(t);
    }
  }

  void remove(_Toast t, {bool auto = false}) {
    if (t.removing) return;
    t.removing = true;
    t.timer?.cancel();
    t.timer = null;
    if (auto) {
      t.onAutoClose?.call();
    } else {
      t.onDismissed?.call();
    }
    if (host == null) toasts.remove(t);
    _releaseGroup(t.position);
    host?.wake();
  }

  /// Forgets the hover / touch expansion of a stack that became empty.
  void _releaseGroup(RubberSonnerPosition p) {
    if (!toasts.any((o) => !o.removing && o.position == p)) expanded.remove(p);
  }

  void setExpanded(RubberSonnerPosition p, bool on) {
    final changed = on ? expanded.add(p) : expanded.remove(p);
    if (!changed) return;
    for (final t in toasts) {
      if (t.position == p) _syncTimer(t);
    }
    host?.wake();
  }

  // ---------------------------------------------------------------- timers

  Duration _durationOf(_Toast t) {
    if (t.type == RubberSonnerType.loading) return RubberSonner.forever;
    return t.duration ?? config.duration;
  }

  void _restartTimer(_Toast t) {
    t.timer?.cancel();
    t.timer = null;
    t.clock
      ..stop()
      ..reset();
    t.remaining = _durationOf(t);
    _syncTimer(t);
  }

  /// Runs the toast's countdown unless it is paused (hovered, swiped).
  void _syncTimer(_Toast t) {
    final run =
        !t.removing &&
        t.remaining < RubberSonner.forever &&
        !t.swiping &&
        !expanded.contains(t.position);
    if (run && t.timer == null) {
      t.clock
        ..reset()
        ..start();
      t.timer = Timer(t.remaining, () {
        t.timer = null;
        remove(t, auto: true);
      });
    } else if (!run && t.timer != null) {
      t.timer!.cancel();
      t.timer = null;
      t.clock.stop();
      final left = t.remaining - t.clock.elapsed;
      t.remaining = left < Duration.zero ? Duration.zero : left;
    }
  }

  // --------------------------------------------------------------- overlay

  void _attach(BuildContext context) {
    final target = Overlay.of(context, rootOverlay: true);
    if (overlay == target && entry != null) return;
    // A different overlay (another app, or the old one went away): start over.
    final old = entry;
    host = null;
    if (old != null && old.mounted) old.remove();
    _reset();
    overlay = target;
    final created = OverlayEntry(builder: (context) => _SonnerHost(hub: this));
    entry = created;
    void insert() {
      if (entry == created && target.mounted) target.insert(created);
    }

    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      SchedulerBinding.instance.addPostFrameCallback((_) => insert());
    } else {
      insert();
    }
  }

  void _reset() {
    for (final t in toasts) {
      t.timer?.cancel();
      t.timer = null;
    }
    toasts.clear();
    expanded.clear();
    entry = null;
    overlay = null;
  }

  void _hostDisposed(_SonnerHostState state) {
    if (host != state) return;
    // The overlay (and the app) went away.
    host = null;
    _reset();
  }

  void measured(_Toast t, double h) {
    if (t.natural == h) return;
    final first = t.natural == null;
    t.natural = h;
    if (first) {
      t.height.snap(h);
      if (t.entering) t.y.snap(-(h * 0.75 + config.offset));
    }
    SchedulerBinding.instance.addPostFrameCallback((_) => host?.wake());
  }
}

/// The toaster: one overlay entry that lays out every stack.
class _SonnerHost extends StatefulWidget {
  const _SonnerHost({required this.hub});

  final _SonnerHub hub;

  @override
  State<_SonnerHost> createState() => _SonnerHostState();
}

class _SonnerHostState extends State<_SonnerHost>
    with SingleTickerProviderStateMixin {
  /// How far each older toast peeks out of a collapsed pile.
  static const double _peek = 14;

  late final Ticker _ticker = createTicker(_tick);
  Duration _last = Duration.zero;
  bool _reduceMotion = false;

  _SonnerHub get _hub => widget.hub;

  @override
  void initState() {
    super.initState();
    _hub.host = this;
    _ticker.start();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  }

  @override
  void dispose() {
    _ticker.dispose();
    _hub._hostDisposed(this);
    super.dispose();
  }

  void wake() {
    if (!mounted) return;
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      SchedulerBinding.instance.addPostFrameCallback((_) => wake());
      return;
    }
    if (!_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    }
    setState(() {});
  }

  void _tick(Duration elapsed) {
    var dt = (elapsed - _last).inMicroseconds / 1e6;
    _last = elapsed;
    dt = dt.clamp(0.0, 1 / 30);
    _retarget();
    final settled = _step(dt);
    setState(() {});
    if (settled) _ticker.stop();
  }

  /// Sets every spring's target from the current stacks.
  void _retarget() {
    final cfg = _hub.config;
    for (final p in RubberSonnerPosition.values) {
      final live = [
        for (final t in _hub.toasts)
          if (t.position == p && !t.removing) t,
      ];
      if (live.isEmpty) continue;
      final expanded = cfg.expand || _hub.expanded.contains(p);
      final front = live.first.natural ?? 0;
      var acc = 0.0;
      for (var i = 0; i < live.length; i++) {
        final t = live[i];
        final h = t.natural ?? 0;
        if (expanded) {
          t.y.target = acc;
          t.scale.target = 1;
          t.height.target = h;
          t.fade.target = 1;
          acc += h + cfg.gap;
        } else {
          t.y.target = i * _peek;
          t.scale.target = math.max(0.7, 1 - 0.055 * i);
          t.height.target = i == 0 ? h : front;
          t.fade.target = i == 0 ? 1 : 0;
        }
        t.opacity.target = i < cfg.visibleToasts ? 1 : 0;
        if (!t.swiping) t.x.target = 0;
        if (t.fresh && t.natural != null) {
          // A new toast starts already shaped for its place in the pile.
          t.fresh = false;
          t.scale.snap(t.scale.target);
          t.height.snap(t.height.target);
          t.fade.snap(t.fade.target);
          t.contentOpacity.value = t.fade.x;
        }
      }
    }
    for (final t in _hub.toasts) {
      if (!t.removing) continue;
      t.opacity.target = 0;
      if (!t.flung) t.scale.target = 0.55;
    }
  }

  /// Advances the springs; returns true when everything is at rest.
  bool _step(double dt) {
    var settled = true;
    final n = math.max(1, (dt * 240).ceil());
    final h = dt / n;
    for (final t in List<_Toast>.of(_hub.toasts)) {
      if (t.natural == null) {
        settled = false;
        continue;
      }
      if (_reduceMotion) {
        for (final s in [t.y, t.scale, t.height, t.opacity, t.fade]) {
          s.snap(s.target);
        }
        if (!t.swiping) t.x.snap(t.x.target);
      } else {
        for (var i = 0; i < n; i++) {
          t.y.step(h, 330, 0.55);
          t.scale.step(h, 380, 0.6);
          t.height.step(h, 420, 0.72);
          t.opacity.step(h, t.removing ? 260 : 420, 1);
          t.fade.step(h, 520, 1);
          if (!t.swiping) t.x.step(h, 380, 0.5);
        }
      }
      t.contentOpacity.value = t.fade.x.clamp(0.0, 1.0);
      if (t.entering && t.y.x >= t.y.target - 0.5) {
        t.entering = false;
        if (!_reduceMotion) t.body.splat(0.75);
      }
      if (t.removing && t.opacity.x < 0.02) {
        _hub.toasts.remove(t);
        continue;
      }
      if (t.entering ||
          t.swiping ||
          !t.y.settled(0.3) ||
          !t.x.settled(0.3) ||
          !t.scale.settled(0.002) ||
          !t.height.settled(0.3) ||
          !t.opacity.settled(0.01) ||
          !t.fade.settled(0.01)) {
        settled = false;
      }
    }
    return settled;
  }

  // -------------------------------------------------------------- swiping

  double _rubber(double x) => 40 * (1 - 1 / (x * 0.55 / 40 + 1));

  void _swipeStart(_Toast t) {
    if (!t.dismissible || t.removing) return;
    t.swiping = true;
    t.swipeRaw = math.max(0, t.x.x);
    _hub._syncTimer(t);
    wake();
  }

  void _swipeUpdate(_Toast t, double delta) {
    if (!t.swiping) return;
    t.swipeRaw += delta;
    t.x.snap(t.swipeRaw >= 0 ? t.swipeRaw : -_rubber(-t.swipeRaw));
    wake();
  }

  void _swipeEnd(_Toast t, double velocity, double width) {
    if (!t.swiping) return;
    t.swiping = false;
    if (t.x.x > width * 0.4 || (velocity > 650 && t.x.x > 6)) {
      t.flung = true;
      t.x.target = width * 1.3 + 40;
      t.x.v = math.max(velocity, 900);
      _hub.remove(t);
    } else {
      t.x.target = 0;
      t.x.v = velocity;
      t.body.jiggle(0.45);
      _hub._syncTimer(t);
    }
    wake();
  }

  // ---------------------------------------------------------------- build

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final safe = MediaQuery.paddingOf(context);
    final cfg = _hub.config;
    final groups = <Widget>[];
    for (final p in RubberSonnerPosition.values) {
      final members = [
        for (final t in _hub.toasts)
          if (t.position == p) t,
      ];
      if (members.isNotEmpty) groups.add(_group(p, members, size, safe, cfg));
    }
    return Stack(clipBehavior: Clip.none, children: groups);
  }

  Widget _group(
    RubberSonnerPosition p,
    List<_Toast> members,
    Size size,
    EdgeInsets safe,
    RubberToasterConfig cfg,
  ) {
    final top =
        p == RubberSonnerPosition.topLeft ||
        p == RubberSonnerPosition.topCenter ||
        p == RubberSonnerPosition.topRight;
    final align = switch (p) {
      RubberSonnerPosition.topLeft || RubberSonnerPosition.bottomLeft => -1,
      RubberSonnerPosition.topCenter || RubberSonnerPosition.bottomCenter => 0,
      _ => 1,
    };
    final offset = size.width < 500 ? math.min(cfg.offset, 16.0) : cfg.offset;
    final maxW = math.max(0.0, size.width - 2 * offset - safe.horizontal);
    double widthOf(_Toast t) => math.min(t.width ?? cfg.width, maxW);
    final groupW = members.map(widthOf).fold(0.0, math.max);

    var extent = 1.0;
    for (final t in members) {
      if (t.removing || t.natural == null || t.opacity.target == 0) continue;
      extent = math.max(extent, t.y.x + t.height.x);
    }

    final children = <Widget>[
      const Positioned.fill(child: Listener(behavior: HitTestBehavior.opaque)),
    ];
    for (final t in members.reversed) {
      children.add(_toast(t, p, top, align, groupW, widthOf(t)));
    }

    return Positioned(
      left: align < 0
          ? offset + safe.left
          : (align == 0 ? (size.width - groupW) / 2 : null),
      right: align > 0 ? offset + safe.right : null,
      top: top ? offset + safe.top : null,
      bottom: top ? null : offset + safe.bottom,
      width: groupW,
      height: extent,
      child: Semantics(
        container: true,
        label: 'Notifications',
        child: MouseRegion(
          onEnter: (_) => _hub.setExpanded(p, true),
          onExit: (_) => _hub.setExpanded(p, false),
          child: Stack(clipBehavior: Clip.none, children: children),
        ),
      ),
    );
  }

  Widget _toast(
    _Toast t,
    RubberSonnerPosition p,
    bool top,
    int align,
    double groupW,
    double w,
  ) {
    final dir = align < 0 ? -1.0 : 1.0;
    final sx = t.x.x;
    final pull = (sx.abs() / math.max(1, w)).clamp(0.0, 1.0);
    final opacity =
        (t.opacity.x * (1 - (sx.abs() / (w * 1.15))).clamp(0.0, 1.0)).clamp(
          0.0,
          1.0,
        );
    final hiddenNow = opacity < 0.04;

    Widget card = t.card ??= _card(t);
    if (t.natural != null) {
      card = SizedBox(height: math.max(0.0, t.height.x), child: card);
    }

    // The stack scale: older toasts shrink toward the side that peeks out.
    card = Transform.scale(
      scale: math.max(0.0, t.scale.x),
      alignment: t.removing && !t.flung
          ? Alignment.center
          : (top ? Alignment.bottomCenter : Alignment.topCenter),
      child: card,
    );
    // Swipe: the leading edge follows the pointer, the trailing edge lags,
    // so the rubber stretches.
    final outward = sx * dir >= 0;
    card = Transform.translate(
      offset: Offset(sx * 0.75 * dir, 0),
      child: Transform(
        alignment: outward == (dir > 0)
            ? Alignment.centerLeft
            : Alignment.centerRight,
        transform: Matrix4.diagonal3Values(1 + 0.25 * pull, 1 - 0.07 * pull, 1),
        child: card,
      ),
    );
    card = RubberFade(opacity: opacity, child: card);

    card = GestureDetector(
      onHorizontalDragStart: t.dismissible ? (_) => _swipeStart(t) : null,
      onHorizontalDragUpdate: t.dismissible
          ? (d) => _swipeUpdate(t, d.delta.dx * dir)
          : null,
      onHorizontalDragEnd: t.dismissible
          ? (d) => _swipeEnd(t, d.velocity.pixelsPerSecond.dx * dir, w)
          : null,
      onHorizontalDragCancel: t.dismissible ? () => _swipeEnd(t, 0, w) : null,
      onTapUp: (d) {
        if (d.kind == PointerDeviceKind.touch) {
          _hub.setExpanded(p, !_hub.expanded.contains(p));
        }
      },
      child: IgnorePointer(ignoring: hiddenNow || t.removing, child: card),
    );

    final double? left = switch (align) {
      < 0 => 0,
      0 => (groupW - w) / 2,
      _ => null,
    };
    return Positioned(
      key: ObjectKey(t),
      left: left,
      right: align > 0 ? 0 : null,
      width: w,
      top: top ? t.y.x : null,
      bottom: top ? null : t.y.x,
      child: card,
    );
  }

  Widget _card(_Toast t) {
    final card = _SonnerCard(toast: t, hub: _hub);
    return t.themes?.wrap(card) ?? card;
  }
}

/// The rubber body of one toast.
class _SonnerCard extends StatelessWidget {
  const _SonnerCard({required this.toast, required this.hub});

  final _Toast toast;
  final _SonnerHub hub;

  @override
  Widget build(BuildContext context) {
    final t = toast;
    final theme = RubberTheme.of(context);
    final cfg = hub.config;
    final rich = t.richColors ?? cfg.richColors;
    final status = switch (t.type) {
      RubberSonnerType.success => theme.success,
      RubberSonnerType.info => theme.info,
      RubberSonnerType.warning => theme.warning,
      RubberSonnerType.error => theme.destructive,
      _ => null,
    };
    final c = t.color ?? (rich && status != null ? status : theme.surface);

    Widget content;
    final builder = t.builder;
    if (builder != null) {
      content = Padding(
        padding: t.padding ?? EdgeInsets.zero,
        child: Builder(
          builder: (context) => builder(context, () => hub.remove(t)),
        ),
      );
    } else {
      content = _defaultContent(
        context,
        t,
        theme,
        c,
        status,
        rich,
        t.closeButton ?? cfg.closeButton,
      );
    }
    content = ValueListenableBuilder<double>(
      valueListenable: t.contentOpacity,
      child: content,
      builder: (context, v, child) => RubberFade(opacity: v, child: child),
    );

    return Semantics(
      container: true,
      liveRegion: true,
      child: RubberBody(
        controller: t.body,
        color: c,
        borderRadius: theme.radius * 0.9,
        elevation: 1.6,
        squishiness: 0.8,
        child: DefaultTextStyle.merge(
          style: theme.textStyle.copyWith(color: c.on),
          child: _NaturalHeight(
            onNatural: (h) => hub.measured(t, h),
            child: content,
          ),
        ),
      ),
    );
  }

  Widget _defaultContent(
    BuildContext context,
    _Toast t,
    RubberThemeData theme,
    RubberColor c,
    RubberColor? status,
    bool rich,
    bool closeButton,
  ) {
    final iconColor = rich || status == null
        ? c.on
        : (theme.glow ? status.colors.first : status.deep);
    final Widget? icon =
        t.icon ??
        switch (t.type) {
          RubberSonnerType.success => const RubberIcon(RubberIcons.circleCheck),
          RubberSonnerType.info => const RubberIcon(RubberIcons.info),
          RubberSonnerType.warning => const RubberIcon(
            RubberIcons.triangleAlert,
          ),
          RubberSonnerType.error => const RubberIcon(RubberIcons.circleAlert),
          RubberSonnerType.loading => RubberSpinner(
            size: 17,
            color: theme.primary,
          ),
          RubberSonnerType.normal => null,
        };
    final action = t.action;
    final cancel = t.cancel;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 14, closeButton ? 10 : 14, 14),
      child: Row(
        children: [
          if (icon != null) ...[
            IconTheme.merge(
              data: IconThemeData(size: 18, color: iconColor),
              child: icon,
            ),
            const SizedBox(width: 11),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  t.title,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    height: 1.35,
                  ),
                ),
                if (t.description != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    t.description!,
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.4,
                      color: c.on.withValues(alpha: 0.72),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (cancel != null) ...[
            const SizedBox(width: 8),
            RubberButton(
              size: RubberButtonSize.sm,
              variant: RubberButtonVariant.secondary,
              onPressed: () {
                cancel.onPressed();
                hub.remove(t);
              },
              child: Text(cancel.label),
            ),
          ],
          if (action != null) ...[
            const SizedBox(width: 8),
            RubberButton(
              size: RubberButtonSize.sm,
              onPressed: () {
                action.onPressed();
                hub.remove(t);
              },
              child: Text(action.label),
            ),
          ],
          if (closeButton) ...[
            const SizedBox(width: 6),
            _CloseDot(color: c.on, onPressed: () => hub.remove(t)),
          ],
        ],
      ),
    );
  }
}

/// A small round close button.
class _CloseDot extends StatefulWidget {
  const _CloseDot({required this.color, required this.onPressed});

  final Color color;
  final VoidCallback onPressed;

  @override
  State<_CloseDot> createState() => _CloseDotState();
}

class _CloseDotState extends State<_CloseDot> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Close',
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onPressed,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: widget.color.withValues(alpha: _hover ? 0.16 : 0.07),
            ),
            child: Center(
              child: RubberIcon(
                RubberIcons.close,
                size: 11,
                color: widget.color,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Lays its child out at its natural height, takes the height its parent
/// allows (clipping the child when that is less) and reports the natural
/// height, so collapsed toasts can match the front toast's height.
class _NaturalHeight extends SingleChildRenderObjectWidget {
  const _NaturalHeight({required this.onNatural, super.child});

  final ValueChanged<double> onNatural;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderNaturalHeight(onNatural);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderNaturalHeight renderObject,
  ) {
    renderObject.onNatural = onNatural;
  }
}

class _RenderNaturalHeight extends RenderProxyBox {
  _RenderNaturalHeight(this.onNatural);

  ValueChanged<double> onNatural;
  final LayerHandle<ClipRectLayer> _clip = LayerHandle<ClipRectLayer>();
  bool _overflows = false;

  BoxConstraints _childConstraints(BoxConstraints c) =>
      BoxConstraints(minWidth: c.minWidth, maxWidth: c.maxWidth);

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final child = this.child;
    if (child == null) return constraints.smallest;
    return constraints.constrain(
      child.getDryLayout(_childConstraints(constraints)),
    );
  }

  @override
  void performLayout() {
    final child = this.child;
    if (child == null) {
      size = constraints.smallest;
      return;
    }
    child.layout(_childConstraints(constraints), parentUsesSize: true);
    size = constraints.constrain(child.size);
    _overflows = child.size.height > size.height + 0.5;
    onNatural(child.size.height);
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final child = this.child;
    if (child == null) return;
    if (!_overflows) {
      _clip.layer = null;
      context.paintChild(child, offset);
      return;
    }
    _clip.layer = context.pushClipRect(
      needsCompositing,
      offset,
      Offset.zero & size,
      (context, offset) => context.paintChild(child, offset),
      oldLayer: _clip.layer,
    );
  }

  @override
  void dispose() {
    _clip.layer = null;
    super.dispose();
  }
}
