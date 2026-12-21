import 'package:flutter/widgets.dart';
import 'package:rubber_ui/rubber_ui.dart';

import '../gallery.dart';

const Demo sonnerDemo = Demo(
  name: 'Sonner',
  group: 'Overlays',
  description:
      'An opinionated toast stack that needs no setup. Toasts splat into a corner pile, fan out on hover '
      '(which also pauses their timers), and stretch like rubber when you swipe them away.',
  builder: _build,
);

Widget _build(BuildContext context) => const _SonnerDemo();

class _SonnerDemo extends StatefulWidget {
  const _SonnerDemo();

  @override
  State<_SonnerDemo> createState() => _SonnerDemoState();
}

class _SonnerDemoState extends State<_SonnerDemo> {
  late final RubberToasterConfig _initialConfig = RubberSonner.config;
  bool _richColors = false;
  bool _closeButton = false;
  bool _expand = false;
  RubberSonnerPosition? _position;
  int _burst = 0;

  @override
  void dispose() {
    // The toaster is global: leave it the way this page found it.
    RubberSonner.config = _initialConfig;
    super.dispose();
  }

  void _show(
    String title, {
    String? description,
    RubberSonnerType type = RubberSonnerType.normal,
    RubberSonnerAction? action,
    RubberSonnerAction? cancel,
    Object? id,
  }) {
    RubberSonner.show(
      context,
      title,
      description: description,
      type: type,
      action: action,
      cancel: cancel,
      id: id,
      position: _position,
      richColors: _richColors,
      closeButton: _closeButton,
    );
  }

  void _loading() {
    final id = RubberSonner.loading(
      context,
      'Uploading avatar.png',
      position: _position,
      closeButton: _closeButton,
    );
    Future<void>.delayed(const Duration(milliseconds: 2200), () {
      if (!mounted || !RubberSonner.ids.contains(id)) return;
      _show(
        'Avatar uploaded',
        description: 'It looks great.',
        type: RubberSonnerType.success,
        id: id,
      );
    });
  }

  void _promise({required bool fail}) {
    RubberSonner.promise<String>(
      context,
      Future<String>.delayed(const Duration(seconds: 2), () {
        if (fail) throw StateError('The server wobbled too hard');
        return 'Sonner';
      }),
      loading: 'Loading...',
      success: (name) => '$name toast has been added',
      error: (error) => 'Something went wrong',
      description: fail ? 'This one is going to fail.' : null,
      position: _position,
    );
  }

  void _burstOf(int count) {
    const types = [
      RubberSonnerType.normal,
      RubberSonnerType.success,
      RubberSonnerType.info,
      RubberSonnerType.warning,
      RubberSonnerType.error,
    ];
    for (var i = 0; i < count; i++) {
      Future<void>.delayed(Duration(milliseconds: 130 * i), () {
        if (!mounted) return;
        _burst++;
        _show(
          'Toast number $_burst',
          description: 'Hover the pile to fan it out.',
          type: types[i % types.length],
        );
      });
    }
  }

  void _custom() {
    RubberSonner.custom(
      context,
      position: _position,
      duration: const Duration(seconds: 6),
      builder: (context, dismiss) {
        final type = RubberTheme.of(context).typography;
        return Row(
          children: [
            const RubberAvatar(
              name: 'Pedro Duarte',
              size: 36,
              interactive: false,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Pedro Duarte',
                    style: type.body.copyWith(
                      fontWeight: FontWeight.w600,
                      fontSize: 13.5,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Is the new dialog supposed to bounce like that?',
                    style: type.muted.copyWith(fontSize: 12.5),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            RubberButton(
              size: RubberButtonSize.sm,
              onPressed: dismiss,
              child: const Text('Reply'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DemoSection(
          title: 'Types',
          description: 'Call RubberSonner.show (or success, info, warning, error, loading) from anywhere.',
          child: DemoWrap(
            children: [
              RubberButton(
                variant: RubberButtonVariant.outline,
                onPressed: () => _show('Event has been created'),
                child: const Text('Default'),
              ),
              RubberButton(
                variant: RubberButtonVariant.outline,
                onPressed: () =>
                    _show('Changes saved', type: RubberSonnerType.success),
                child: const Text('Success'),
              ),
              RubberButton(
                variant: RubberButtonVariant.outline,
                onPressed: () => _show(
                  'Be at the area 10 minutes before the event time',
                  type: RubberSonnerType.info,
                ),
                child: const Text('Info'),
              ),
              RubberButton(
                variant: RubberButtonVariant.outline,
                onPressed: () => _show(
                  'Event start time cannot be earlier than 8am',
                  type: RubberSonnerType.warning,
                ),
                child: const Text('Warning'),
              ),
              RubberButton(
                variant: RubberButtonVariant.outline,
                onPressed: () => _show(
                  'Event has not been created',
                  type: RubberSonnerType.error,
                ),
                child: const Text('Error'),
              ),
              RubberButton(
                variant: RubberButtonVariant.outline,
                onPressed: _loading,
                child: const Text('Loading'),
              ),
            ],
          ),
        ),
        DemoSection(
          title: 'Description and action',
          description: 'Actions run their callback and close the toast. Swipe a toast right to throw it away.',
          child: DemoWrap(
            children: [
              RubberButton(
                variant: RubberButtonVariant.outline,
                onPressed: () => _show(
                  'Event has been created',
                  description: 'Sunday, December 03, 2023 at 9:00 AM',
                  action: RubberSonnerAction(
                    label: 'Undo',
                    onPressed: () =>
                        _show('Event removed', type: RubberSonnerType.info),
                  ),
                ),
                child: const Text('With action'),
              ),
              RubberButton(
                variant: RubberButtonVariant.outline,
                onPressed: () => _show(
                  'Delete 3 files?',
                  description: 'They will be gone for good.',
                  action: RubberSonnerAction(
                    label: 'Delete',
                    onPressed: () =>
                        _show('Files deleted', type: RubberSonnerType.success),
                  ),
                  cancel: RubberSonnerAction(label: 'Cancel', onPressed: () {}),
                ),
                child: const Text('Action and cancel'),
              ),
              RubberButton(
                variant: RubberButtonVariant.outline,
                onPressed: _custom,
                child: const Text('Custom content'),
              ),
            ],
          ),
        ),
        DemoSection(
          title: 'Promise',
          description: 'A loading toast that turns into a success or an error toast when the future completes.',
          child: DemoWrap(
            children: [
              RubberButton(
                variant: RubberButtonVariant.outline,
                onPressed: () => _promise(fail: false),
                child: const Text('Resolve'),
              ),
              RubberButton(
                variant: RubberButtonVariant.outline,
                onPressed: () => _promise(fail: true),
                child: const Text('Reject'),
              ),
            ],
          ),
        ),
        DemoSection(
          title: 'Burst',
          description: 'Newest in front; older toasts peek out behind, scaled down. Only three are visible at a time.',
          child: DemoWrap(
            children: [
              RubberButton(
                onPressed: () => _burstOf(5),
                child: const Text('Fire five'),
              ),
              RubberButton(
                variant: RubberButtonVariant.secondary,
                onPressed: () => RubberSonner.dismiss(),
                child: const Text('Dismiss all'),
              ),
            ],
          ),
        ),
        DemoSection(
          title: 'Options',
          description: 'Per-toast options and global RubberSonner.config. They apply to toasts shown from this page.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DemoWrap(
                spacing: 22,
                children: [
                  RubberCheckbox(
                    value: _richColors,
                    onChanged: (v) => setState(() => _richColors = v ?? false),
                    label: const Text('Rich colors'),
                  ),
                  RubberCheckbox(
                    value: _closeButton,
                    onChanged: (v) => setState(() => _closeButton = v ?? false),
                    label: const Text('Close button'),
                  ),
                  RubberCheckbox(
                    value: _expand,
                    onChanged: (v) {
                      setState(() => _expand = v ?? false);
                      RubberSonner.config = RubberSonner.config.copyWith(
                        expand: _expand,
                      );
                    },
                    label: const Text('Always expanded'),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              DemoWrap(
                spacing: 10,
                children: [
                  for (final p in RubberSonnerPosition.values)
                    RubberButton(
                      size: RubberButtonSize.sm,
                      variant: (_position ?? _initialConfig.position) == p
                          ? RubberButtonVariant.primary
                          : RubberButtonVariant.secondary,
                      onPressed: () {
                        setState(() => _position = p);
                        final way = p.name.endsWith('Left') ? 'left' : 'right';
                        _show(
                          'Hello from ${_label(p)}',
                          description: 'Swipe me $way to dismiss.',
                        );
                      },
                      child: Text(_label(p)),
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

String _label(RubberSonnerPosition p) => switch (p) {
  RubberSonnerPosition.topLeft => 'Top left',
  RubberSonnerPosition.topCenter => 'Top center',
  RubberSonnerPosition.topRight => 'Top right',
  RubberSonnerPosition.bottomLeft => 'Bottom left',
  RubberSonnerPosition.bottomCenter => 'Bottom center',
  RubberSonnerPosition.bottomRight => 'Bottom right',
};
