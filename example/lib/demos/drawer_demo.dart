import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:rubber_ui/rubber_ui.dart';

import '../gallery.dart';

const Demo drawerDemo = Demo(
  name: 'Drawer',
  group: 'Overlays',
  description:
      'A bottom drawer with a grab handle. Flick it down to dismiss; pull it up and the rubber stretches, '
      'then springs back with a wobble. Snap points let it rest half open.',
  builder: _build,
);

Widget _build(BuildContext context) => const _DrawerDemo();

class _DrawerDemo extends StatefulWidget {
  const _DrawerDemo();

  @override
  State<_DrawerDemo> createState() => _DrawerDemoState();
}

class _DrawerDemoState extends State<_DrawerDemo> {
  int _goal = 350;
  String _goalResult = 'Goal: 350 calories/day.';
  final TextEditingController _email = TextEditingController(
    text: 'shadcn@example.com',
  );
  final TextEditingController _username = TextEditingController(
    text: '@shadcn',
  );
  String _profileResult = 'Nothing saved yet.';
  String _track = 'Nothing playing.';

  @override
  void dispose() {
    _email.dispose();
    _username.dispose();
    super.dispose();
  }

  Future<void> _moveGoal() async {
    final goal = await showRubberDrawer<int>(
      context: context,
      builder: (context) => _MoveGoal(initial: _goal),
    );
    if (!mounted) return;
    setState(() {
      if (goal != null) _goal = goal;
      _goalResult = goal == null
          ? 'Cancelled. Goal stays at $_goal.'
          : 'Goal set to $goal calories/day.';
    });
  }

  Future<void> _editProfile({required bool forceDrawer}) async {
    final wide = MediaQuery.sizeOf(context).width >= 768;
    final before = (_email.text, _username.text);
    final bool? saved;
    if (wide && !forceDrawer) {
      saved = await showRubberDialog<bool>(
        context: context,
        builder: (context) => RubberDialog(
          maxWidth: 425,
          title: const Text('Edit profile'),
          description: const Text(
            "Make changes to your profile here. Click save when you're done.",
          ),
          child: _ProfileForm(email: _email, username: _username),
        ),
      );
    } else {
      saved = await showRubberDrawer<bool>(
        context: context,
        builder: (context) => RubberDrawer(
          title: const Text('Edit profile'),
          description: const Text(
            "Make changes to your profile here. Click save when you're done.",
          ),
          actions: const [
            RubberDialogClose(
              variant: RubberButtonVariant.outline,
              child: Text('Cancel'),
            ),
          ],
          child: _ProfileForm(email: _email, username: _username),
        ),
      );
    }
    if (!mounted) return;
    setState(() {
      if (saved == true) {
        _profileResult = 'Saved ${_email.text} (${_username.text}).';
      } else {
        _email.text = before.$1;
        _username.text = before.$2;
        _profileResult = 'Dismissed without saving.';
      }
    });
  }

  Future<void> _playlist() async {
    final track = await showRubberDrawer<String>(
      context: context,
      snapPoints: const [0.45, 0.92],
      builder: (context) {
        final type = RubberTheme.of(context).typography;
        return RubberDrawer(
          title: const Text('Up next'),
          description: const Text(
            'Rests half open. Drag up for the full list, down to put it away.',
          ),
          maxContentWidth: 560,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, (title, artist, length)) in _tracks.indexed)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: RubberButton(
                    variant: RubberButtonVariant.ghost,
                    expand: true,
                    onPressed: () => Navigator.of(context).pop(title),
                    leading: SizedBox(
                      width: 22,
                      child: Text(
                        '${i + 1}',
                        style: type.muted.copyWith(fontSize: 12.5),
                      ),
                    ),
                    trailing: Text(
                      length,
                      style: type.muted.copyWith(fontSize: 12.5),
                    ),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text.rich(
                        TextSpan(
                          text: title,
                          children: [
                            TextSpan(
                              text: '  $artist',
                              style: type.muted.copyWith(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                          ],
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
    if (!mounted || track == null) return;
    setState(() => _track = 'Now playing: $track');
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 768;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DemoSection(
          title: 'Move goal',
          description: 'Round rubber steppers and a chart of rubber bars that jiggle when the goal moves.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              RubberButton(
                variant: RubberButtonVariant.outline,
                onPressed: _moveGoal,
                child: const Text('Open drawer'),
              ),
              const SizedBox(height: 10),
              DemoCaption(_goalResult),
            ],
          ),
        ),
        DemoSection(
          title: 'Responsive form',
          description:
              'A dialog on wide screens and a drawer on narrow ones. '
              'This window is ${wide ? 'wide, so it opens a dialog' : 'narrow, so it opens a drawer'}.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DemoWrap(
                children: [
                  RubberButton(
                    variant: RubberButtonVariant.outline,
                    onPressed: () => _editProfile(forceDrawer: false),
                    child: const Text('Edit profile'),
                  ),
                  RubberButton(
                    variant: RubberButtonVariant.secondary,
                    onPressed: () => _editProfile(forceDrawer: true),
                    child: const Text('Always a drawer'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              DemoCaption(_profileResult),
            ],
          ),
        ),
        DemoSection(
          title: 'Snap points',
          description: 'snapPoints: [0.45, 0.92] opens the drawer at 45% of the screen; a drag up snaps it to 92%.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              RubberButton(
                variant: RubberButtonVariant.secondary,
                leading: const RubberIcon(RubberIcons.layers),
                onPressed: _playlist,
                child: const Text('Show queue'),
              ),
              const SizedBox(height: 10),
              DemoCaption(_track),
            ],
          ),
        ),
      ],
    );
  }
}

class _ProfileForm extends StatelessWidget {
  const _ProfileForm({required this.email, required this.username});

  final TextEditingController email;
  final TextEditingController username;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 4),
        const RubberLabel('Email'),
        const SizedBox(height: 6),
        RubberInput(
          controller: email,
          keyboardType: TextInputType.emailAddress,
        ),
        const SizedBox(height: 14),
        const RubberLabel('Username'),
        const SizedBox(height: 6),
        RubberInput(controller: username),
        const SizedBox(height: 18),
        RubberButton(
          onPressed: () => Navigator.of(context).pop(true),
          expand: true,
          child: const Text('Save changes'),
        ),
      ],
    );
  }
}

/// The shadcn "Move Goal" drawer, in rubber.
class _MoveGoal extends StatefulWidget {
  const _MoveGoal({required this.initial});

  final int initial;

  @override
  State<_MoveGoal> createState() => _MoveGoalState();
}

class _MoveGoalState extends State<_MoveGoal> {
  late int _goal = widget.initial;

  void _step(int by) => setState(() => _goal = (_goal + by).clamp(200, 400));

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final type = theme.typography;
    return RubberDrawer(
      maxContentWidth: 400,
      title: const Text('Move goal'),
      description: const Text('Set your daily activity goal.'),
      actions: [
        RubberButton(
          onPressed: () => Navigator.of(context).pop(_goal),
          child: const Text('Submit'),
        ),
        const RubberDialogClose(
          variant: RubberButtonVariant.outline,
          child: Text('Cancel'),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 8),
          Row(
            children: [
              RubberButton.icon(
                icon: const RubberIcon(RubberIcons.minus),
                semanticLabel: 'Decrease',
                variant: RubberButtonVariant.outline,
                pill: true,
                onPressed: _goal <= 200 ? null : () => _step(-10),
              ),
              Expanded(
                child: Column(
                  children: [
                    Text(
                      '$_goal',
                      style: type.h1.copyWith(
                        fontSize: 68,
                        height: 1,
                        letterSpacing: -2.5,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'CALORIES/DAY',
                      style: type.muted.copyWith(
                        fontSize: 11.5,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ],
                ),
              ),
              RubberButton.icon(
                icon: const RubberIcon(RubberIcons.plus),
                semanticLabel: 'Increase',
                variant: RubberButtonVariant.outline,
                pill: true,
                onPressed: _goal >= 400 ? null : () => _step(10),
              ),
            ],
          ),
          const SizedBox(height: 20),
          _RubberBars(values: _goalHistory, goal: _goal),
          const SizedBox(height: 6),
        ],
      ),
    );
  }
}

const List<int> _goalHistory = [
  400,
  300,
  200,
  300,
  200,
  278,
  189,
  239,
  300,
  200,
  278,
  189,
  349,
];

/// A small bar chart whose bars are painted as glossy rubber. Bars that meet
/// the goal are fully saturated, the rest are faded. They all jiggle
/// (stretching thinner as they grow taller) whenever the goal changes.
class _RubberBars extends StatefulWidget {
  const _RubberBars({required this.values, required this.goal});

  final List<int> values;
  final int goal;

  @override
  State<_RubberBars> createState() => _RubberBarsState();
}

class _RubberBarsState extends State<_RubberBars>
    with SingleTickerProviderStateMixin {
  late final AnimationController _jiggle = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
    value: 1,
  );

  @override
  void didUpdateWidget(_RubberBars oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.goal != widget.goal &&
        !(MediaQuery.maybeDisableAnimationsOf(context) ?? false)) {
      _jiggle.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _jiggle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    return Semantics(
      label: 'Daily calories for the last ${widget.values.length} days',
      child: RepaintBoundary(
        child: SizedBox(
          height: 120,
          width: double.infinity,
          child: CustomPaint(
            painter: _BarsPainter(
              values: widget.values,
              goal: widget.goal,
              jiggle: _jiggle,
              met: theme.primary,
              rest: theme.mutedForeground,
              line: theme.foreground,
              dark: theme.brightness == Brightness.dark,
            ),
          ),
        ),
      ),
    );
  }
}

class _BarsPainter extends CustomPainter {
  _BarsPainter({
    required this.values,
    required this.goal,
    required this.jiggle,
    required this.met,
    required this.rest,
    required this.line,
    required this.dark,
  }) : super(repaint: jiggle);

  final List<int> values;
  final int goal;
  final Animation<double> jiggle;
  final RubberColor met;
  final Color rest;
  final Color line;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    final top = values.reduce(math.max).toDouble();
    const gap = 6.0;
    final slot = (size.width - gap * (values.length - 1)) / values.length;
    final usable = size.height - 10;
    final t = jiggle.value;
    final decay = t >= 1 ? 0.0 : math.exp(-4.2 * t) * (1 - t);

    for (var i = 0; i < values.length; i++) {
      final v = values[i];
      final wave = decay * math.sin(t * 26 - i * 0.62) * 0.16;
      final h = math.max(6.0, v / top * usable * (1 + wave));
      // Keep the "volume" roughly constant: taller bars get thinner.
      final w = slot / (1 + wave * 0.7);
      final cx = i * (slot + gap) + slot / 2;
      final rect = Rect.fromLTWH(cx - w / 2, size.height - h, w, h);
      final r = math.min(w / 2, 9.0);
      final shape = RRect.fromRectAndCorners(
        rect,
        topLeft: Radius.circular(r),
        topRight: Radius.circular(r),
        bottomLeft: const Radius.circular(3),
        bottomRight: const Radius.circular(3),
      );
      final reached = v >= goal;

      // Soft contact shadow.
      canvas.drawRRect(
        shape.shift(const Offset(0, 2)),
        Paint()
          ..color = const Color(0xFF000000)
              .withValues(alpha: dark ? 0.35 : 0.14)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
      );

      // Body.
      final a = reached ? 1.0 : (dark ? 0.34 : 0.42);
      final colors = <Color>[
        for (final c in [
          met.colors.first,
          met.colors[met.colors.length ~/ 2],
          met.colors.last,
        ])
          Color.alphaBlend(
            c.withValues(alpha: a),
            rest.withValues(alpha: reached ? 0 : 0.12),
          ),
      ];
      canvas.drawRRect(
        shape,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: colors,
          ).createShader(rect),
      );

      // Rim on the far side and a glossy stripe on the near side.
      canvas.drawRRect(
        shape.deflate(0.5),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = met.rim.withValues(alpha: reached ? 0.55 : 0.22),
      );
      final gloss = Rect.fromLTWH(
        rect.left + w * 0.18,
        rect.top + 3,
        w * 0.22,
        math.max(0, h - 8),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(gloss, Radius.circular(gloss.width / 2)),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              const Color(0xFFFFFFFF).withValues(alpha: reached ? 0.55 : 0.28),
              const Color(0xFFFFFFFF).withValues(alpha: 0),
            ],
          ).createShader(gloss),
      );
    }

    // Dashed goal line.
    final y = size.height - goal / top * usable;
    final dash = Paint()
      ..color = line.withValues(alpha: 0.45)
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;
    for (var x = 0.0; x < size.width; x += 9) {
      canvas.drawLine(
        Offset(x, y),
        Offset(math.min(size.width, x + 4), y),
        dash,
      );
    }
  }

  @override
  bool shouldRepaint(_BarsPainter oldDelegate) =>
      oldDelegate.goal != goal ||
      oldDelegate.values != values ||
      oldDelegate.met != met ||
      oldDelegate.rest != rest ||
      oldDelegate.line != line ||
      oldDelegate.dark != dark;
}

const List<(String, String, String)> _tracks = [
  ('Bouncy Castle', 'The Elastics', '3:12'),
  ('Gloss Over', 'Satin Finish', '2:48'),
  ('Wobble Theory', 'Jelly Physics', '4:05'),
  ('Rubber Band Man', 'Spring Constant', '3:31'),
  ('Holographic', 'Nebula Drift', '5:02'),
  ('Squash & Stretch', 'Twelve Principles', '2:59'),
  ('Overshoot', 'Damping Ratio', '3:44'),
  ('Snap Back', 'The Elastics', '2:21'),
  ('Glitter Rain', 'Frost & Lilac', '4:18'),
  ('Soft Body', 'Jelly Physics', '3:07'),
  ('Matte Black', 'Satin Finish', '3:55'),
  ('Splat', 'Spring Constant', '1:58'),
];
