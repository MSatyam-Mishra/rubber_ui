import 'dart:math' as math;

import 'package:flutter/physics.dart';
import 'package:flutter/rendering.dart' show OverflowBoxFit;
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../foundation/rubber_body.dart';
import '../foundation/rubber_color.dart';
import '../foundation/rubber_fade.dart';
import '../foundation/rubber_icons.dart';
import '../foundation/rubber_indicator.dart';
import '../foundation/rubber_layer.dart';
import '../foundation/rubber_theme.dart';
import 'button.dart';

/// Which side of a [RubberSidebarLayout] the sidebar is on.
enum RubberSidebarSide { left, right }

/// Height of a [RubberSidebarItem]: [md] for navigation, [lg] for headers and
/// footers (team switcher, user).
enum RubberSidebarItemSize { md, lg }

/// A sidebar next to the main content, with a collapsed "icon rail" state.
///
/// Toggling [collapsed] (with a [RubberSidebarTrigger] or Ctrl/Cmd+B) springs
/// the sidebar between [width] and [railWidth] like jelly: it overshoots,
/// the rubber's far edge trails behind and wobbles, and item labels fade and
/// slide away. Items without an icon fold away in the rail, and the header
/// and footer keep their full-width layout, clipped. Below [mobileBreakpoint] the sidebar becomes an overlay that
/// springs in over the content.
class RubberSidebarLayout extends StatefulWidget {
  const RubberSidebarLayout({
    super.key,
    required this.sidebar,
    required this.child,
    this.collapsed,
    this.defaultCollapsed = false,
    this.onCollapsedChanged,
    this.side = RubberSidebarSide.left,
    this.width = 256,
    this.railWidth = 64,
    this.mobileBreakpoint = 600,
    this.enableShortcut = true,
  });

  /// Usually a [RubberSidebar].
  final Widget sidebar;

  /// The main content.
  final Widget child;

  /// Controlled collapsed state; leave null to let the layout manage it.
  final bool? collapsed;

  /// Initial state when [collapsed] is null.
  final bool defaultCollapsed;
  final ValueChanged<bool>? onCollapsedChanged;
  final RubberSidebarSide side;
  final double width;
  final double railWidth;

  /// Narrower than this, the sidebar turns into an overlay.
  final double mobileBreakpoint;

  /// Toggle with Ctrl+B (Cmd+B on macOS).
  final bool enableShortcut;

  /// The nearest layout's state, to read or toggle the sidebar.
  static RubberSidebarLayoutState? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_LayoutScope>()?.state;

  static RubberSidebarLayoutState of(BuildContext context) {
    final state = maybeOf(context);
    assert(state != null, 'No RubberSidebarLayout found in context.');
    return state!;
  }

  @override
  State<RubberSidebarLayout> createState() => RubberSidebarLayoutState();
}

/// The state of a [RubberSidebarLayout]: read [collapsed], call [toggle].
class RubberSidebarLayoutState extends State<RubberSidebarLayout>
    with TickerProviderStateMixin {
  static final SpringDescription _spring = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 250,
    ratio: 0.5,
  );

  late bool _collapsedLocal = widget.defaultCollapsed;
  late final AnimationController _expand = AnimationController.unbounded(
    vsync: this,
    value: collapsed ? 0 : 1,
  );
  late final AnimationController _overlay = AnimationController.unbounded(
    vsync: this,
  );
  bool _mobile = false;
  bool _mobileOpen = false;
  ModalRoute<Object?>? _route;

  /// Whether the sidebar is collapsed to the icon rail (desktop layout).
  bool get collapsed => widget.collapsed ?? _collapsedLocal;

  /// Whether the layout is narrow and shows the sidebar as an overlay.
  bool get isMobile => _mobile;

  /// Whether the overlay sidebar is open (narrow layout).
  bool get mobileOpen => _mobileOpen;

  /// Whether items should show as icons only.
  bool get rail => !_mobile && collapsed;

  /// 1 when labels are shown, 0 in the rail (overshoots while springing).
  Animation<double> get labelProgress =>
      _mobile ? kAlwaysCompleteAnimation : _expand;

  /// Collapses / expands the sidebar, or opens / closes the overlay.
  void toggle() =>
      _mobile ? setMobileOpen(!_mobileOpen) : setCollapsed(!collapsed);

  void setCollapsed(bool value) {
    if (value == collapsed) return;
    if (widget.collapsed == null) {
      setState(() => _collapsedLocal = value);
      _run(_expand, value ? 0 : 1);
    }
    widget.onCollapsedChanged?.call(value);
  }

  void setMobileOpen(bool value) {
    if (value == _mobileOpen) return;
    setState(() => _mobileOpen = value);
    _run(_overlay, value ? 1 : 0);
  }

  void _run(AnimationController c, double target) {
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      c.value = target;
      return;
    }
    c.animateWith(
      SpringSimulation(_spring, c.value, target, c.velocity, snapToEnd: true),
    );
  }

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_onKey);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _route = ModalRoute.of(context);
  }

  @override
  void didUpdateWidget(RubberSidebarLayout oldWidget) {
    super.didUpdateWidget(oldWidget);
    final was = oldWidget.collapsed ?? _collapsedLocal;
    if (was != collapsed) _run(_expand, collapsed ? 0 : 1);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    _expand.dispose();
    _overlay.dispose();
    super.dispose();
  }

  bool _onKey(KeyEvent event) {
    if (!widget.enableShortcut ||
        event is! KeyDownEvent ||
        event.logicalKey != LogicalKeyboardKey.keyB) {
      return false;
    }
    final keys = HardwareKeyboard.instance;
    if (!(keys.isControlPressed || keys.isMetaPressed) ||
        keys.isAltPressed ||
        keys.isShiftPressed) {
      return false;
    }
    if (!mounted || !(_route?.isCurrent ?? true)) return false;
    toggle();
    return true;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final mobile = constraints.maxWidth < widget.mobileBreakpoint;
        if (mobile != _mobile) {
          _mobile = mobile;
          _mobileOpen = false;
          SchedulerBinding.instance.addPostFrameCallback((_) {
            if (mounted && !_mobileOpen) _overlay.value = 0;
          });
        }
        final left = widget.side == RubberSidebarSide.left;
        Widget body;
        if (!mobile) {
          final sidebar = AnimatedBuilder(
            animation: _expand,
            child: widget.sidebar,
            builder: (context, child) {
              final w =
                  widget.railWidth +
                  (widget.width - widget.railWidth) * _expand.value;
              return SizedBox(
                width: math.max(widget.railWidth - 6, w),
                child: child,
              );
            },
          );
          body = Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: left
                ? [sidebar, Expanded(child: widget.child)]
                : [Expanded(child: widget.child), sidebar],
          );
        } else {
          final theme = RubberTheme.of(context);
          final w = math.min(widget.width + 16, constraints.maxWidth * 0.86);
          body = Stack(
            children: [
              Positioned.fill(child: widget.child),
              AnimatedBuilder(
                animation: _overlay,
                child: widget.sidebar,
                builder: (context, child) {
                  final p = _overlay.value;
                  if (p <= 0.002 && !_mobileOpen) {
                    return const SizedBox.shrink();
                  }
                  final shown = p.clamp(0.0, 1.0);
                  final shift = w * (1 - p);
                  return Stack(
                    children: [
                      Positioned.fill(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => setMobileOpen(false),
                          child: ColoredBox(
                            color: theme.barrierColor.withValues(
                              alpha: theme.barrierColor.a * shown,
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        top: 0,
                        bottom: 0,
                        width: w,
                        left: left ? -shift : null,
                        right: left ? null : -shift,
                        child: child!,
                      ),
                    ],
                  );
                },
              ),
            ],
          );
        }
        return _LayoutScope(
          state: this,
          collapsed: collapsed,
          mobile: mobile,
          mobileOpen: _mobileOpen,
          child: body,
        );
      },
    );
  }
}

class _LayoutScope extends InheritedWidget {
  const _LayoutScope({
    required this.state,
    required this.collapsed,
    required this.mobile,
    required this.mobileOpen,
    required super.child,
  });

  final RubberSidebarLayoutState state;
  final bool collapsed;
  final bool mobile;
  final bool mobileOpen;

  @override
  bool updateShouldNotify(_LayoutScope oldWidget) =>
      oldWidget.state != state ||
      oldWidget.collapsed != collapsed ||
      oldWidget.mobile != mobile ||
      oldWidget.mobileOpen != mobileOpen;
}

/// Which item owns the sidebar's highlight blob.
class _ActiveRegistry {
  final ValueNotifier<Object?> owner = ValueNotifier<Object?>(null);
  final List<Object> _claims = <Object>[];
  bool dead = false;

  void set(Object who, bool claims) {
    if (dead) return;
    _claims.remove(who);
    if (claims) _claims.add(who);
    owner.value = _claims.isEmpty ? null : _claims.last;
  }
}

class _RegistryScope extends InheritedWidget {
  const _RegistryScope({required this.registry, required super.child});

  final _ActiveRegistry registry;

  static _ActiveRegistry? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_RegistryScope>()?.registry;

  @override
  bool updateShouldNotify(_RegistryScope oldWidget) =>
      oldWidget.registry != registry;
}

class _DepthScope extends InheritedWidget {
  const _DepthScope({required this.depth, required super.child});

  final int depth;

  static int of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_DepthScope>()?.depth ?? 0;

  @override
  bool updateShouldNotify(_DepthScope oldWidget) => oldWidget.depth != depth;
}

/// The sidebar itself: a slab of surface rubber with an optional [header],
/// scrollable [children] (usually [RubberSidebarGroup]s) and a [footer].
///
/// The active [RubberSidebarItem] is highlighted by a single rubber blob that
/// slides between items like goo.
class RubberSidebar extends StatefulWidget {
  const RubberSidebar({
    super.key,
    this.header,
    this.footer,
    required this.children,
    this.color,
    this.semanticLabel = 'Sidebar',
  });

  final Widget? header;
  final Widget? footer;
  final List<Widget> children;

  /// Rubber of the sidebar. Defaults to the theme's surface.
  final RubberColor? color;
  final String semanticLabel;

  @override
  State<RubberSidebar> createState() => _RubberSidebarState();
}

class _RubberSidebarState extends State<RubberSidebar> {
  final _ActiveRegistry _registry = _ActiveRegistry();

  @override
  void dispose() {
    _registry.dead = true;
    _registry.owner.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final c = widget.color ?? theme.surface;
    // Clipped so the blob never pokes out of the rubber while it shrinks.
    final scroll = ScrollConfiguration(
      behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
      child: SingleChildScrollView(
        clipBehavior: Clip.none,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        child: RubberContentLayer(
          child: ValueListenableBuilder<Object?>(
            valueListenable: _registry.owner,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: widget.children,
            ),
            builder: (context, owner, child) => RubberIndicator(
              active: owner,
              color: theme.primary,
              borderRadius: theme.radius * 0.7,
              elevation: 0.8,
              child: child!,
            ),
          ),
        ),
      ),
    );
    return _RegistryScope(
      registry: _registry,
      child: Semantics(
        container: true,
        explicitChildNodes: true,
        label: widget.semanticLabel,
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: RubberBody(
            color: c,
            borderRadius: theme.radius + 4,
            elevation: 1.3,
            squishiness: 0.3,
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: DefaultTextStyle.merge(
              style: theme.textStyle.copyWith(color: c.on),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (widget.header != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(8, 0, 8, 6),
                      child: _MinWidth(
                        minWidth: 200,
                        slack: 8,
                        child: widget.header!,
                      ),
                    ),
                  Expanded(child: ClipRect(child: scroll)),
                  if (widget.footer != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(8, 6, 8, 0),
                      child: _MinWidth(
                        minWidth: 200,
                        slack: 8,
                        child: widget.footer!,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Lays [child] out at least [minWidth] wide and clips it to the space it
/// actually has (plus [slack] on each side, so shadows can show), so rows
/// never squeeze or overflow while the sidebar shrinks to the icon rail.
class _MinWidth extends StatelessWidget {
  const _MinWidth({
    required this.minWidth,
    required this.child,
    this.slack = 0,
  });

  final double minWidth;
  final double slack;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = math.max(constraints.maxWidth, minWidth);
        if (w == constraints.maxWidth) return child;
        return ClipRect(
          clipper: _SideClip(slack),
          child: OverflowBox(
            alignment: AlignmentDirectional.centerStart,
            minWidth: w,
            maxWidth: w,
            fit: OverflowBoxFit.deferToChild,
            child: child,
          ),
        );
      },
    );
  }
}

/// Clips only the sides, [slack] outside the box.
class _SideClip extends CustomClipper<Rect> {
  const _SideClip(this.slack);

  final double slack;

  @override
  Rect getClip(Size size) =>
      Rect.fromLTRB(-slack, -1e4, size.width + slack, size.height + 1e4);

  @override
  bool shouldReclip(_SideClip oldClipper) => oldClipper.slack != slack;
}

void _spring(AnimationController c, double target, BuildContext context) {
  if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
    c.value = target;
    return;
  }
  c.animateWith(
    SpringSimulation(
      SpringDescription.withDampingRatio(mass: 1, stiffness: 300, ratio: 0.55),
      c.value,
      target,
      c.velocity,
      snapToEnd: true,
    ),
  );
}

/// A titled group of [RubberSidebarItem]s. When [collapsible], tapping the
/// label springs the group open and shut. In the icon rail the label folds
/// away.
class RubberSidebarGroup extends StatefulWidget {
  const RubberSidebarGroup({
    super.key,
    this.label,
    required this.children,
    this.collapsible = false,
    this.initiallyExpanded = true,
    this.action,
  });

  final String? label;
  final List<Widget> children;
  final bool collapsible;
  final bool initiallyExpanded;

  /// A small widget at the end of the label row (e.g. an add button).
  final Widget? action;

  @override
  State<RubberSidebarGroup> createState() => _RubberSidebarGroupState();
}

class _RubberSidebarGroupState extends State<RubberSidebarGroup>
    with SingleTickerProviderStateMixin {
  late bool _open = widget.initiallyExpanded || !widget.collapsible;
  late final AnimationController _anim = AnimationController.unbounded(
    vsync: this,
    value: _open ? 1 : 0,
  );
  bool _hover = false;
  bool _focused = false;

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  void _toggle() {
    if (!widget.collapsible) return;
    setState(() => _open = !_open);
    _spring(_anim, _open ? 1 : 0, context);
  }

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final layout = RubberSidebarLayout.maybeOf(context);
    final progress = layout?.labelProgress ?? kAlwaysCompleteAnimation;
    final muted = theme.foreground.withValues(
      alpha: _hover && widget.collapsible ? 0.85 : 0.6,
    );

    Widget? label;
    if (widget.label != null) {
      Widget row = SizedBox(
        height: 30,
        child: _MinWidth(
          minWidth: 160,
          child: Row(
            children: [
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  widget.label!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.2,
                    color: muted,
                  ),
                ),
              ),
              if (widget.collapsible)
                AnimatedBuilder(
                  animation: _anim,
                  builder: (context, _) => Transform.rotate(
                    angle: _anim.value.clamp(0.0, 1.2) * math.pi / 2,
                    child: RubberIcon(
                      RubberIcons.chevronRight,
                      size: 14,
                      color: muted,
                    ),
                  ),
                ),
              if (widget.action != null) ...[
                const SizedBox(width: 4),
                IconTheme.merge(
                  data: IconThemeData(size: 15, color: muted),
                  child: widget.action!,
                ),
              ],
              const SizedBox(width: 6),
            ],
          ),
        ),
      );
      if (widget.collapsible) {
        row = Semantics(
          button: true,
          expanded: _open,
          child: FocusableActionDetector(
            mouseCursor: SystemMouseCursors.click,
            onShowHoverHighlight: (v) => setState(() => _hover = v),
            onShowFocusHighlight: (v) => setState(() => _focused = v),
            actions: <Type, Action<Intent>>{
              ActivateIntent: CallbackAction<ActivateIntent>(
                onInvoke: (_) {
                  _toggle();
                  return null;
                },
              ),
            },
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _toggle,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(theme.radius * 0.6),
                  border: _focused
                      ? Border.all(color: theme.focusRing, width: 2)
                      : null,
                ),
                child: row,
              ),
            ),
          ),
        );
      }
      label = AnimatedBuilder(
        animation: progress,
        child: row,
        builder: (context, child) {
          final p = progress.value.clamp(0.0, 1.0);
          if (p <= 0.001) return const SizedBox.shrink();
          return ClipRect(
            clipBehavior: p >= 0.999 ? Clip.none : Clip.hardEdge,
            child: Align(
              alignment: Alignment.bottomLeft,
              heightFactor: p,
              child: RubberFade(opacity: p, child: child),
            ),
          );
        },
      );
    }

    Widget items = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: widget.children,
    );
    if (widget.collapsible) {
      items = AnimatedBuilder(
        animation: Listenable.merge([_anim, progress]),
        child: items,
        builder: (context, child) {
          // The rail hides the label, the only way to unfold the group, so
          // the items show there however the group is folded.
          final p = progress.value.clamp(0.0, 1.0);
          final f = math.max(0.0, 1 - (1 - _anim.value) * p);
          if (f <= 0.001) return const SizedBox.shrink();
          return ClipRect(
            clipBehavior: f >= 0.999 && f <= 1.001 ? Clip.none : Clip.hardEdge,
            child: Align(
              alignment: Alignment.topLeft,
              heightFactor: f,
              child: RubberFade(opacity: f.clamp(0.0, 1.0), child: child),
            ),
          );
        },
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [?label, items],
      ),
    );
  }
}

/// A navigation entry of a [RubberSidebar]: icon, label, optional subtitle,
/// badge and trailing widget. Give it [items] (more [RubberSidebarItem]s) to
/// make a collapsible sub-menu that springs open.
///
/// When [active] it is highlighted by the sidebar's blob. A parent whose
/// sub-menu is closed (or hidden in the icon rail) takes over the highlight
/// of its active child.
class RubberSidebarItem extends StatefulWidget {
  const RubberSidebarItem({
    super.key,
    required this.label,
    this.icon,
    this.subtitle,
    this.badge,
    this.trailing,
    this.active = false,
    this.onPressed,
    this.items = const <Widget>[],
    this.initiallyOpen = false,
    this.size = RubberSidebarItemSize.md,
    this.enabled = true,
  });

  final String label;

  /// Leading icon (18 px for [RubberSidebarItemSize.md], 32 px for lg).
  final Widget? icon;

  /// Second line (lg items: team plan, user email).
  final String? subtitle;

  /// A small count or tag at the end of the row.
  final String? badge;
  final Widget? trailing;
  final bool active;
  final VoidCallback? onPressed;

  /// Sub-items shown in a collapsible sub-menu.
  final List<Widget> items;
  final bool initiallyOpen;
  final RubberSidebarItemSize size;
  final bool enabled;

  bool get _hasActiveChild => items.any(
    (w) => w is RubberSidebarItem && (w.active || w._hasActiveChild),
  );

  @override
  State<RubberSidebarItem> createState() => _RubberSidebarItemState();
}

class _RubberSidebarItemState extends State<RubberSidebarItem>
    with SingleTickerProviderStateMixin {
  late bool _open = widget.initiallyOpen || widget._hasActiveChild;
  late final AnimationController _openAnim = AnimationController.unbounded(
    vsync: this,
    value: _open ? 1 : 0,
  );
  bool _hover = false;
  bool _focused = false;
  bool _reported = false;
  _ActiveRegistry? _registry;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final registry = _RegistryScope.maybeOf(context);
    if (registry != _registry) {
      final old = _registry;
      if (old != null && _reported) _post(() => old.set(this, false));
      _registry = registry;
      if (_reported && registry != null) _post(() => registry.set(this, true));
    }
  }

  @override
  void dispose() {
    final registry = _registry;
    if (_reported && registry != null) {
      _reported = false;
      _post(() => registry.set(this, false));
    }
    _openAnim.dispose();
    super.dispose();
  }

  void _post(VoidCallback f) =>
      SchedulerBinding.instance.addPostFrameCallback((_) => f());

  /// Tells the sidebar (after this frame) whether this item wants the blob.
  void _report(bool claims) {
    if (_reported == claims) return;
    _reported = claims;
    final registry = _registry;
    if (registry == null) return;
    _post(() {
      if (_reported == claims) registry.set(this, claims);
    });
  }

  void _setOpen(bool value) {
    setState(() => _open = value);
    _spring(_openAnim, value ? 1 : 0, context);
  }

  void _activate() {
    if (!widget.enabled) return;
    if (widget.items.isNotEmpty) _setOpen(!_open);
    widget.onPressed?.call();
  }

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final layout = RubberSidebarLayout.maybeOf(context);
    final rail = layout?.rail ?? false;
    final progress = layout?.labelProgress ?? kAlwaysCompleteAnimation;
    final depth = _DepthScope.of(context);
    final sub = depth > 0;
    final hasItems = widget.items.isNotEmpty;

    // A top-level item with no icon has nothing to show in the icon rail, so
    // it folds away there.
    final folds = !sub && widget.icon == null && layout != null;
    final claims = sub
        ? (widget.active || (widget._hasActiveChild && !_open)) && !rail
        : (widget.active || (widget._hasActiveChild && (!_open || rail))) &&
              !(rail && folds);
    _report(claims);

    final lg = widget.size == RubberSidebarItemSize.lg && !sub;
    final height = sub ? 30.0 : (lg ? 48.0 : 36.0);
    final iconBox = lg ? 32.0 : 18.0;
    final padL = sub ? 10.0 : (36 - iconBox) / 2;
    final base = DefaultTextStyle.of(context).style.color ?? theme.foreground;
    final fg = claims
        ? theme.primary.on
        : (_hover ? base : base.withValues(alpha: sub ? 0.72 : 0.84));

    Widget labelArea = Row(
      children: [
        if (widget.icon != null || !sub) const SizedBox(width: 10),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: sub ? 13 : 13.5,
                  height: 1.3,
                  fontWeight: claims || lg ? FontWeight.w600 : FontWeight.w500,
                  color: fg,
                ),
              ),
              if (widget.subtitle != null)
                Text(
                  widget.subtitle!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.3,
                    color: fg.withValues(alpha: 0.7),
                  ),
                ),
            ],
          ),
        ),
        if (widget.badge != null) ...[
          const SizedBox(width: 6),
          _Badge(text: widget.badge!, color: fg),
        ],
        if (widget.trailing != null) ...[
          const SizedBox(width: 6),
          IconTheme.merge(
            data: IconThemeData(size: 16, color: fg.withValues(alpha: 0.75)),
            child: widget.trailing!,
          ),
        ],
        if (hasItems) ...[
          const SizedBox(width: 6),
          AnimatedBuilder(
            animation: _openAnim,
            builder: (context, _) => Transform.rotate(
              angle: _openAnim.value.clamp(0.0, 1.2) * math.pi / 2,
              child: RubberIcon(
                RubberIcons.chevronRight,
                size: 15,
                color: fg.withValues(alpha: 0.7),
              ),
            ),
          ),
        ],
        const SizedBox(width: 9),
      ],
    );
    labelArea = AnimatedBuilder(
      animation: progress,
      child: labelArea,
      builder: (context, child) {
        final p = progress.value.clamp(0.0, 1.0);
        return RubberFade(
          opacity: p,
          child: Transform.translate(
            offset: Offset(-10 * (1 - p), 0),
            child: child,
          ),
        );
      },
    );

    Widget row = Row(
      children: [
        SizedBox(width: padL),
        if (widget.icon != null)
          SizedBox.square(
            dimension: iconBox,
            child: Center(
              child: IconTheme.merge(
                data: IconThemeData(size: iconBox, color: fg),
                child: widget.icon!,
              ),
            ),
          ),
        Expanded(child: labelArea),
      ],
    );
    row = SizedBox(
      height: height,
      child: _MinWidth(minWidth: 160, child: row),
    );

    final hoverOn = _hover && !claims && widget.enabled;
    row = TweenAnimationBuilder<double>(
      tween: Tween<double>(end: hoverOn ? 1 : 0),
      duration: const Duration(milliseconds: 140),
      child: row,
      builder: (context, v, child) => DecoratedBox(
        decoration: BoxDecoration(
          color: base.withValues(alpha: 0.07 * v),
          borderRadius: BorderRadius.circular(theme.radius * 0.7),
          border: _focused
              ? Border.all(color: theme.focusRing, width: 2)
              : null,
        ),
        child: child,
      ),
    );

    Widget item = Semantics(
      button: true,
      selected: claims,
      expanded: hasItems ? _open : null,
      enabled: widget.enabled,
      child: FocusableActionDetector(
        enabled: widget.enabled,
        mouseCursor: widget.enabled
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        onShowHoverHighlight: (v) => setState(() => _hover = v),
        onShowFocusHighlight: (v) => setState(() => _focused = v),
        actions: <Type, Action<Intent>>{
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              _activate();
              return null;
            },
          ),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.enabled ? _activate : null,
          child: RubberFade(opacity: widget.enabled ? 1 : 0.5, child: row),
        ),
      ),
    );
    item = Padding(
      padding: EdgeInsets.symmetric(vertical: sub ? 1 : 1.5),
      child: RubberIndicatorTarget(id: this, child: item),
    );
    if (!hasItems) return folds ? _fold(item, progress, rail) : item;

    final guide = base.withValues(alpha: 0.16);
    final subList = AnimatedBuilder(
      animation: Listenable.merge([_openAnim, progress]),
      child: _DepthScope(
        depth: depth + 1,
        child: Padding(
          padding: EdgeInsets.only(left: sub ? 14 : 17),
          child: CustomPaint(
            painter: _GuidePainter(guide),
            child: Padding(
              padding: const EdgeInsets.only(left: 9, top: 2, bottom: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: widget.items,
              ),
            ),
          ),
        ),
      ),
      builder: (context, child) {
        final p = progress.value.clamp(0.0, 1.0);
        final f = math.max(0.0, _openAnim.value) * p;
        if (f <= 0.001) return const SizedBox.shrink();
        return ClipRect(
          clipBehavior: f >= 0.999 && f <= 1.001 ? Clip.none : Clip.hardEdge,
          child: Align(
            alignment: Alignment.topLeft,
            heightFactor: f,
            child: RubberFade(opacity: f.clamp(0.0, 1.0), child: child),
          ),
        );
      },
    );
    final result = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [item, subList],
    );
    return folds ? _fold(result, progress, rail) : result;
  }

  /// Shrinks [child] to nothing as the sidebar becomes the icon rail.
  static Widget _fold(Widget child, Animation<double> progress, bool rail) {
    return ExcludeFocus(
      excluding: rail,
      child: AnimatedBuilder(
        animation: progress,
        child: child,
        builder: (context, child) {
          final p = progress.value.clamp(0.0, 1.0);
          return ClipRect(
            clipBehavior: p >= 0.999 ? Clip.none : Clip.hardEdge,
            child: Align(
              alignment: Alignment.topLeft,
              heightFactor: p,
              child: RubberFade(opacity: p, child: child),
            ),
          );
        },
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1.5),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            height: 1.3,
            color: color,
          ),
        ),
      ),
    );
  }
}

/// The thin line along the left of a sub-menu.
class _GuidePainter extends CustomPainter {
  _GuidePainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.height < 8) return;
    canvas.drawLine(
      const Offset(0, 4),
      Offset(0, size.height - 4),
      Paint()
        ..color = color
        ..strokeWidth = 1.5
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_GuidePainter oldDelegate) => oldDelegate.color != color;
}

/// A button that toggles the nearest [RubberSidebarLayout] (collapses it to
/// the icon rail, or opens the overlay on narrow layouts).
class RubberSidebarTrigger extends StatelessWidget {
  const RubberSidebarTrigger({
    super.key,
    this.variant = RubberButtonVariant.ghost,
    this.icon,
    this.semanticLabel = 'Toggle sidebar',
  });

  final RubberButtonVariant variant;

  /// Defaults to [RubberIcons.panelLeft].
  final Widget? icon;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final layout = RubberSidebarLayout.maybeOf(context);
    return RubberButton.icon(
      variant: variant,
      icon: icon ?? const RubberIcon(RubberIcons.panelLeft),
      semanticLabel: semanticLabel,
      onPressed: layout?.toggle,
    );
  }
}
