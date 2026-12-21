import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../foundation/rubber_icons.dart';
import '../foundation/rubber_indicator.dart';
import '../foundation/rubber_theme.dart';
import 'button.dart';

/// Drives a [RubberCarousel] from outside and reports its current slide.
///
/// Listen to it to rebuild when the slide changes ("Slide 2 of 5").
class RubberCarouselController extends ChangeNotifier {
  _RubberCarouselState? _state;
  int _page = 0;

  /// Index of the current snap position (the first visible slide).
  int get page => _page;

  /// Number of snap positions (fewer than items when several are visible).
  int get pageCount => _state?._snapCount ?? 0;

  bool get canScrollPrevious => _state?._canPrev ?? false;
  bool get canScrollNext => _state?._canNext ?? false;

  void next() => _state?._step(1);
  void previous() => _state?._step(-1);

  /// Springs over to snap position [index].
  void animateTo(int index) => _state?._animateTo(index);
  void jumpTo(int index) => _state?._jumpTo(index);

  void _setPage(int value) {
    if (value == _page) return;
    _page = value;
    notifyListeners();
  }
}

/// A row (or column) of slides you can swipe, drag with the mouse, step with
/// the arrow buttons or keys, or let play on its own.
///
/// Built on [PageView]. While moving, the slides lean and squash with the
/// scroll velocity like jelly and wobble upright when they land. Pulling past
/// the first or last slide stretches the content like rubber and it springs
/// back with a wobble. The dots below share one rubber blob that slides from
/// dot to dot.
class RubberCarousel extends StatefulWidget {
  const RubberCarousel({
    super.key,
    required this.items,
    this.controller,
    this.axis = Axis.horizontal,
    this.viewportFraction = 1,
    this.spacing = 14,
    this.height,
    this.itemAspectRatio = 1,
    this.loop = false,
    this.autoplay,
    this.pauseOnHover = true,
    this.showArrows = true,
    this.showDots = true,
    this.initialPage = 0,
    this.onPageChanged,
    this.squishiness = 1,
    this.semanticLabel,
  }) : assert(viewportFraction > 0 && viewportFraction <= 1);

  final List<Widget> items;
  final RubberCarouselController? controller;

  /// Horizontal or vertical carousel.
  final Axis axis;

  /// Fraction of the viewport each slide takes (1/3 shows three at once).
  /// Below 1, slides line up from the start edge.
  final double viewportFraction;

  /// Gap between slides.
  final double spacing;

  /// Height of the viewport. Defaults to square slides
  /// ([itemAspectRatio]) for horizontal carousels and 260 for vertical ones.
  final double? height;

  /// Width / height of a slide when [height] is null (horizontal only).
  final double itemAspectRatio;

  /// Wrap around from the last slide to the first.
  final bool loop;

  /// Advance on its own every [autoplay] (null = off).
  final Duration? autoplay;

  /// Pause autoplay while the pointer is over the carousel.
  final bool pauseOnHover;

  /// Round previous / next rubber buttons.
  final bool showArrows;

  /// Dot indicators with a sliding rubber blob.
  final bool showDots;
  final int initialPage;
  final ValueChanged<int>? onPageChanged;

  /// Multiplier for the lean, squash and stretch effects (0 = rigid).
  final double squishiness;
  final String? semanticLabel;

  @override
  State<RubberCarousel> createState() => _RubberCarouselState();
}

class _CarouselStepIntent extends Intent {
  const _CarouselStepIntent(this.delta);

  final int delta;
}

/// The animated lean / stretch values every slide listens to.
class _CarouselFx extends ChangeNotifier {
  double tilt = 0;
  double stretch = 0;
  bool stretchAtEnd = true;
  double extent = 1;

  void update(double tilt, double stretch, bool atEnd) {
    this.tilt = tilt;
    this.stretch = stretch;
    stretchAtEnd = atEnd;
    notifyListeners();
  }
}

class _RubberCarouselState extends State<RubberCarousel>
    with SingleTickerProviderStateMixin {
  static const _loopBase = 10000;

  late PageController _pages;
  late final Ticker _ticker = createTicker(_tick);
  final _CarouselFx _fx = _CarouselFx();
  Timer? _autoplay;

  int _index = 0;
  bool _hovering = false;
  bool _dragging = false;
  bool _scrolling = false;
  bool _focused = false;

  Duration _last = Duration.zero;
  double? _lastPixels;
  double _vel = 0;
  double _tilt = 0, _tiltV = 0;
  double _stretch = 0, _stretchV = 0;
  bool _stretchAtEnd = true;
  bool _holding = false;

  int get _n => widget.items.length;

  int get _snapCount {
    if (_n == 0) return 0;
    final f = widget.viewportFraction;
    if (widget.loop || f >= 0.999) return _n;
    return ((_n - 1 / f).round() + 1).clamp(1, _n);
  }

  bool get _canPrev => _n > 1 && (widget.loop || _index > 0);
  bool get _canNext => _n > 1 && (widget.loop || _index < _snapCount - 1);
  bool get _reduceMotion =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  @override
  void initState() {
    super.initState();
    _index = _n == 0
        ? 0
        : widget.initialPage.clamp(0, math.max(0, _snapCount - 1));
    _pages = _createPages(_index);
    widget.controller?._state = this;
    widget.controller?._setPage(_index);
    _restartAutoplay();
  }

  PageController _createPages(int index) => PageController(
    viewportFraction: widget.viewportFraction,
    initialPage: widget.loop ? _loopBase * math.max<int>(1, _n) + index : index,
  );

  @override
  void didUpdateWidget(RubberCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      if (oldWidget.controller?._state == this) {
        oldWidget.controller?._state = null;
      }
      widget.controller?._state = this;
      widget.controller?._setPage(_index);
    }
    if (oldWidget.viewportFraction != widget.viewportFraction ||
        oldWidget.loop != widget.loop ||
        oldWidget.items.length != widget.items.length) {
      _index = _n == 0 ? 0 : _index.clamp(0, math.max(0, _snapCount - 1));
      final old = _pages;
      _pages = _createPages(_index);
      SchedulerBinding.instance.addPostFrameCallback((_) => old.dispose());
    }
    if (oldWidget.autoplay != widget.autoplay) _restartAutoplay();
  }

  @override
  void dispose() {
    _autoplay?.cancel();
    if (widget.controller?._state == this) widget.controller?._state = null;
    _ticker.dispose();
    _fx.dispose();
    _pages.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------- navigation

  int get _currentPage =>
      _pages.hasClients ? (_pages.page ?? 0).round() : _pages.initialPage;

  void _goToPage(int page) {
    if (!_pages.hasClients) return;
    if (_reduceMotion) {
      _pages.jumpToPage(page);
    } else {
      _pages.animateToPage(
        page,
        duration: const Duration(milliseconds: 560),
        curve: Curves.easeOutBack,
      );
    }
  }

  void _step(int delta) {
    if (_n == 0) return;
    if (widget.loop) {
      _goToPage(_currentPage + delta);
    } else {
      final target = (_index + delta).clamp(0, _snapCount - 1);
      if (target == _index) {
        _bump(delta > 0);
        return;
      }
      _goToPage(target);
    }
    _restartAutoplay();
  }

  void _animateTo(int index) {
    if (_n == 0) return;
    final target = index.clamp(0, _snapCount - 1);
    if (widget.loop) {
      final cur = _currentPage;
      var d = target - cur % _n;
      if (d > _n / 2) d -= _n;
      if (d < -_n / 2) d += _n;
      _goToPage(cur + d);
    } else {
      _goToPage(target);
    }
    _restartAutoplay();
  }

  void _jumpTo(int index) {
    if (_n == 0 || !_pages.hasClients) return;
    final target = index.clamp(0, _snapCount - 1);
    _pages.jumpToPage(
      widget.loop ? _currentPage - _currentPage % _n + target : target,
    );
  }

  void _pageChanged(int page) {
    final real = widget.loop ? page % _n : page.clamp(0, _snapCount - 1);
    if (real == _index) return;
    setState(() => _index = real);
    widget.controller?._setPage(real);
    widget.onPageChanged?.call(real);
  }

  void _restartAutoplay() {
    _autoplay?.cancel();
    final every = widget.autoplay;
    if (every == null) return;
    _autoplay = Timer.periodic(every, (_) {
      if (!mounted || _dragging || (widget.pauseOnHover && _hovering)) return;
      if (!widget.loop && _index >= _snapCount - 1) {
        _goToPage(0);
      } else {
        _goToPage(widget.loop ? _currentPage + 1 : _index + 1);
      }
    });
  }

  // -------------------------------------------------------------- physics

  /// Rubber feedback when trying to go past the ends with the keyboard.
  void _bump(bool atEnd) {
    if (_reduceMotion || widget.squishiness <= 0) return;
    if (_stretch.abs() < 0.5) _stretchAtEnd = atEnd;
    _stretchV += _fx.extent * 0.9;
    _wake();
  }

  bool _onScroll(ScrollNotification n) {
    if (n.depth != 0) return false;
    if (n is ScrollStartNotification) {
      _scrolling = true;
      _dragging = n.dragDetails != null;
      _wake();
    } else if (n is ScrollUpdateNotification) {
      if (n.dragDetails != null) _dragging = true;
      final delta = n.scrollDelta ?? 0;
      if (_holding &&
          _stretch > 0 &&
          ((_stretchAtEnd && delta < 0) || (!_stretchAtEnd && delta > 0))) {
        _stretch = math.max(0, _stretch - delta.abs());
      }
      _wake();
    } else if (n is OverscrollNotification) {
      _overscroll(n);
    } else if (n is ScrollEndNotification) {
      _scrolling = false;
      _dragging = false;
      _release();
    }
    return false;
  }

  void _overscroll(OverscrollNotification n) {
    if (widget.loop || _reduceMotion || widget.squishiness <= 0) return;
    final atEnd = n.overscroll > 0;
    if (_stretch.abs() < 0.5) _stretchAtEnd = atEnd;
    if (atEnd != _stretchAtEnd) return;
    final maxStretch = _fx.extent * 0.3 * widget.squishiness;
    if (n.dragDetails != null) {
      _holding = true;
      final resist = (1 - _stretch / math.max(1, maxStretch)).clamp(0.0, 1.0);
      _stretch = (_stretch + n.overscroll.abs() * 0.6 * resist).clamp(
        0.0,
        maxStretch,
      );
      _stretchV = 0;
    } else {
      _stretchV += n.overscroll.abs() * 30 + n.velocity.abs() * 0.12;
    }
    _wake();
  }

  void _release() {
    if (!_holding) return;
    _holding = false;
    _wake();
  }

  void _wake() {
    if (!_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    }
  }

  void _tick(Duration elapsed) {
    var dt = (elapsed - _last).inMicroseconds / 1e6;
    _last = elapsed;
    if (dt <= 0) return;
    dt = math.min(dt, 1 / 30);
    if (_pages.hasClients && _pages.positions.length == 1) {
      final p = _pages.position.pixels;
      if (_lastPixels != null) {
        _vel = _vel * 0.45 + (p - _lastPixels!) / dt * 0.55;
      }
      _lastPixels = p;
    }
    final reduce = _reduceMotion;
    final target = reduce
        ? 0.0
        : (-_vel / 2200).clamp(-1.0, 1.0) * widget.squishiness;
    const k = 260.0, ks = 300.0;
    final c = 2 * math.sqrt(k) * 0.28;
    final cs = 2 * math.sqrt(ks) * 0.3;
    final steps = (dt * 240).ceil();
    final h = dt / steps;
    for (var i = 0; i < steps; i++) {
      _tiltV += (-k * (_tilt - target) - c * _tiltV) * h;
      _tilt += _tiltV * h;
      if (!_holding) {
        _stretchV += (-ks * _stretch - cs * _stretchV) * h;
        _stretch += _stretchV * h;
      }
    }
    if (reduce) _stretch = _stretchV = 0;
    final settled =
        !_scrolling &&
        !_holding &&
        target.abs() < 0.002 &&
        _tilt.abs() < 0.002 &&
        _tiltV.abs() < 0.01 &&
        _stretch.abs() < 0.2 &&
        _stretchV.abs() < 1;
    if (settled) {
      _tilt = _tiltV = _stretch = _stretchV = _vel = 0;
      _lastPixels = null;
      _ticker.stop();
    }
    _fx.update(_tilt, _stretch, _stretchAtEnd);
  }

  // ---------------------------------------------------------------- build

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final horizontal = widget.axis == Axis.horizontal;
    return LayoutBuilder(
      builder: (context, constraints) {
        const arrow = 40.0, arrowGap = 10.0, crossPad = 10.0;
        final arrows = widget.showArrows && _n > 1;
        final double viewW, viewH;
        if (horizontal) {
          final maxW = constraints.maxWidth.isFinite
              ? constraints.maxWidth
              : 600.0;
          viewW = math.max(40.0, maxW - (arrows ? 2 * (arrow + arrowGap) : 0));
          final slide = viewW * widget.viewportFraction - widget.spacing;
          viewH =
              widget.height ??
              (math.max(20.0, slide) / widget.itemAspectRatio + 2 * crossPad);
        } else {
          final maxW = constraints.maxWidth.isFinite
              ? constraints.maxWidth
              : 400.0;
          viewW = math.max(40.0, maxW - (widget.showDots ? 30 : 0));
          viewH = widget.height ?? 260;
        }
        _fx.extent = horizontal ? viewW : viewH;

        final slidePadding = horizontal
            ? EdgeInsets.symmetric(
                horizontal: widget.spacing / 2,
                vertical: crossPad,
              )
            : EdgeInsets.symmetric(
                vertical: widget.spacing / 2,
                horizontal: crossPad,
              );

        Widget pages = PageView.builder(
          controller: _pages,
          scrollDirection: widget.axis,
          padEnds: widget.viewportFraction >= 0.999,
          physics: const ClampingScrollPhysics(),
          onPageChanged: _n == 0 ? null : _pageChanged,
          itemCount: widget.loop ? null : _n,
          itemBuilder: (context, i) {
            if (_n == 0) return const SizedBox.shrink();
            final real = widget.loop ? i % _n : i;
            return _CarouselSlide(
              fx: _fx,
              axis: widget.axis,
              padding: slidePadding,
              semanticLabel: 'Slide ${real + 1} of $_n',
              child: widget.items[real],
            );
          },
        );
        pages = ScrollConfiguration(
          behavior: ScrollConfiguration.of(context).copyWith(
            dragDevices: PointerDeviceKind.values.toSet(),
            scrollbars: false,
            overscroll: false,
          ),
          child: NotificationListener<ScrollNotification>(
            onNotification: _onScroll,
            child: pages,
          ),
        );
        pages = Listener(
          onPointerUp: (_) => _release(),
          onPointerCancel: (_) => _release(),
          child: pages,
        );
        // Overscroll stretches everything away from the edge being pulled.
        pages = ClipRect(
          child: AnimatedBuilder(
            animation: _fx,
            builder: (context, child) {
              // Always a Transform (identity at rest) so the PageView is never
              // re-parented, which would drop an ongoing drag.
              final s = _fx.stretch / math.max(1, _fx.extent);
              final along = 1 + s, across = 1 - s * 0.3;
              final alignment = horizontal
                  ? (_fx.stretchAtEnd
                        ? Alignment.centerRight
                        : Alignment.centerLeft)
                  : (_fx.stretchAtEnd
                        ? Alignment.bottomCenter
                        : Alignment.topCenter);
              return Transform(
                alignment: alignment,
                transform: Matrix4.diagonal3Values(
                  horizontal ? along : across,
                  horizontal ? across : along,
                  1,
                ),
                child: child,
              );
            },
            child: pages,
          ),
        );
        pages = SizedBox(width: viewW, height: viewH, child: pages);
        if (_focused) {
          pages = DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(theme.radius),
              border: Border.all(
                color: theme.focusRing.withValues(alpha: 0.8),
                width: 2,
              ),
            ),
            child: pages,
          );
        }

        pages = FocusableActionDetector(
          onShowFocusHighlight: (v) => setState(() => _focused = v),
          shortcuts: horizontal
              ? const <ShortcutActivator, Intent>{
                  SingleActivator(LogicalKeyboardKey.arrowLeft):
                      _CarouselStepIntent(-1),
                  SingleActivator(LogicalKeyboardKey.arrowRight):
                      _CarouselStepIntent(1),
                }
              : const <ShortcutActivator, Intent>{
                  SingleActivator(LogicalKeyboardKey.arrowUp):
                      _CarouselStepIntent(-1),
                  SingleActivator(LogicalKeyboardKey.arrowDown):
                      _CarouselStepIntent(1),
                },
          actions: <Type, Action<Intent>>{
            _CarouselStepIntent: CallbackAction<_CarouselStepIntent>(
              onInvoke: (intent) {
                _step(intent.delta);
                return null;
              },
            ),
          },
          child: pages,
        );

        Widget button(int delta) => RubberButton.icon(
          variant: RubberButtonVariant.outline,
          pill: true,
          semanticLabel: delta < 0 ? 'Previous slide' : 'Next slide',
          onPressed: (delta < 0 ? _canPrev : _canNext)
              ? () => _step(delta)
              : null,
          icon: RubberIcon(
            horizontal
                ? (delta < 0
                      ? RubberIcons.chevronLeft
                      : RubberIcons.chevronRight)
                : (delta < 0 ? RubberIcons.chevronUp : RubberIcons.chevronDown),
          ),
        );

        final dots = widget.showDots && _snapCount > 1
            ? _CarouselDots(
                count: _snapCount,
                active: _index,
                axis: widget.axis,
                onTap: _animateTo,
              )
            : null;

        Widget result;
        if (horizontal) {
          result = Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (arrows) ...[button(-1), const SizedBox(width: arrowGap)],
                  pages,
                  if (arrows) ...[const SizedBox(width: arrowGap), button(1)],
                ],
              ),
              if (dots != null) ...[const SizedBox(height: 10), dots],
            ],
          );
        } else {
          result = Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (arrows) ...[button(-1), const SizedBox(height: 6)],
                  pages,
                  if (arrows) ...[const SizedBox(height: 6), button(1)],
                ],
              ),
              if (dots != null) ...[const SizedBox(width: 8), dots],
            ],
          );
        }

        return Semantics(
          container: true,
          label: widget.semanticLabel ?? 'Carousel',
          value: _n == 0 ? null : 'Slide ${_index + 1} of $_snapCount',
          child: MouseRegion(
            onEnter: (_) => _hovering = true,
            onExit: (_) => _hovering = false,
            child: result,
          ),
        );
      },
    );
  }
}

/// One slide: leans and squashes with the scroll velocity.
class _CarouselSlide extends StatelessWidget {
  const _CarouselSlide({
    required this.fx,
    required this.axis,
    required this.padding,
    required this.semanticLabel,
    required this.child,
  });

  final _CarouselFx fx;
  final Axis axis;
  final EdgeInsets padding;
  final String semanticLabel;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: semanticLabel,
      child: AnimatedBuilder(
        animation: fx,
        builder: (context, child) {
          final t = fx.tilt;
          final a = t.abs();
          final horizontal = axis == Axis.horizontal;
          final m = Matrix4.diagonal3Values(
            horizontal ? 1 + 0.06 * a : 1 - 0.045 * a,
            horizontal ? 1 - 0.045 * a : 1 + 0.06 * a,
            1,
          );
          if (horizontal) {
            m.setEntry(0, 1, t * 0.09);
          } else {
            m.setEntry(1, 0, t * 0.09);
          }
          return Transform(
            alignment: Alignment.center,
            transform: m,
            child: child,
          );
        },
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// Dots pressed into the page; one rubber blob slides between them.
class _CarouselDots extends StatelessWidget {
  const _CarouselDots({
    required this.count,
    required this.active,
    required this.axis,
    required this.onTap,
  });

  final int count;
  final int active;
  final Axis axis;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final horizontal = axis == Axis.horizontal;
    final dots = [
      for (var i = 0; i < count; i++)
        RubberIndicatorTarget(
          id: i,
          child: Semantics(
            button: true,
            selected: i == active,
            label: 'Go to slide ${i + 1}',
            excludeSemantics: true,
            onTap: () => onTap(i),
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onTap(i),
                child: Padding(
                  padding: const EdgeInsets.all(5),
                  child: CustomPaint(
                    size: const Size.square(8),
                    painter: _DotPainter(
                      // Dark pages need a lifted floor, or the wells vanish.
                      fill: theme.glow
                          ? theme.surface.rim.withValues(alpha: 0.2)
                          : theme.surface.deep.withValues(alpha: 0.16),
                      light: theme.glow
                          ? theme.surface.rim.withValues(alpha: 0.45)
                          : const Color(0xF2FFFFFF),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
    ];
    return RubberIndicator(
      active: active,
      color: theme.primary,
      circle: true,
      elevation: 0.6,
      inflate: horizontal
          ? const EdgeInsets.symmetric(horizontal: 3, vertical: 0.5)
          : const EdgeInsets.symmetric(horizontal: 0.5, vertical: 3),
      child: horizontal
          ? Row(mainAxisSize: MainAxisSize.min, children: dots)
          : Column(mainAxisSize: MainAxisSize.min, children: dots),
    );
  }
}

/// A tiny well pressed into the page.
class _DotPainter extends CustomPainter {
  const _DotPainter({required this.fill, required this.light});

  final Color fill;
  final Color light;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    canvas.drawCircle(c, r, Paint()..color = fill);
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r - 0.3),
      0.35,
      math.pi - 0.7,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = light,
    );
  }

  @override
  bool shouldRepaint(_DotPainter old) => old.fill != fill || old.light != light;
}
