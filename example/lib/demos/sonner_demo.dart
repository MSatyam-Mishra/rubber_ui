import 'package:flutter/widgets.dart';
import 'package:slime_ui/slime_ui.dart';

import '../gallery.dart';

const Demo sonnerDemo = Demo(
  name: 'Sonner',
  group: 'Overlays',
  description: 'An opinionated toast stack that needs no setup. Toasts splat into a corner pile, fan out on hover '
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
  late final SlimeToasterConfig _initialConfig = SlimeSonner.config;
  bool _richColors = false;
  bool _closeButton = false;
  bool _expand = false;
  SlimeSonnerPosition? _position;
  int _burst = 0;

  @override
  void dispose() {
    // The toaster is global: leave it the way this page found it.
    SlimeSonner.config = _initialConfig;
    super.dispose();
  }

  void _show(
    String title, {
    String? description,
    SlimeSonnerType type = SlimeSonnerType.normal,
    SlimeSonnerAction? action,
    SlimeSonnerAction? cancel,
    Object? id,
  }) {
    SlimeSonner.show(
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
    final id = SlimeSonner.loading(context, 'Uploading avatar.png', position: _position, closeButton: _closeButton);
    Future<void>.delayed(const Duration(milliseconds: 2200), () {
      if (!mounted || !SlimeSonner.ids.contains(id)) return;
      _show('Avatar uploaded', description: 'It looks great.', type: SlimeSonnerType.success, id: id);
    });
  }

  void _promise({required bool fail}) {
    SlimeSonner.promise<String>(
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
      SlimeSonnerType.normal,
      SlimeSonnerType.success,
      SlimeSonnerType.info,
      SlimeSonnerType.warning,
      SlimeSonnerType.error,
    ];
    for (var i = 0; i < count; i++) {
      Future<void>.delayed(Duration(milliseconds: 130 * i), () {
        if (!mounted) return;
        _burst++;
        _show('Toast number $_burst', description: 'Hover the pile to fan it out.', type: types[i % types.length]);
      });
    }
  }

  void _custom() {
    SlimeSonner.custom(
      context,
      position: _position,
      duration: const Duration(seconds: 6),
      builder: (context, dismiss) {
        final type = SlimeTheme.of(context).typography;
        return Row(
          children: [
            const SlimeAvatar(name: 'Pedro Duarte', size: 36, interactive: false),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Pedro Duarte', style: type.body.copyWith(fontWeight: FontWeight.w600, fontSize: 13.5)),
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
            SlimeButton(size: SlimeButtonSize.sm, onPressed: dismiss, child: const Text('Reply')),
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
          description: 'Call SlimeSonner.show (or success, info, warning, error, loading) from anywhere.',
          child: DemoWrap(
            children: [
              SlimeButton(
                variant: SlimeButtonVariant.outline,
                onPressed: () => _show('Event has been created'),
                child: const Text('Default'),
              ),
              SlimeButton(
                variant: SlimeButtonVariant.outline,
                onPressed: () => _show('Changes saved', type: SlimeSonnerType.success),
                child: const Text('Success'),
              ),
              SlimeButton(
                variant: SlimeButtonVariant.outline,
                onPressed: () =>
                    _show('Be at the area 10 minutes before the event time', type: SlimeSonnerType.info),
                child: const Text('Info'),
              ),
              SlimeButton(
                variant: SlimeButtonVariant.outline,
                onPressed: () => _show('Event start time cannot be earlier than 8am', type: SlimeSonnerType.warning),
                child: const Text('Warning'),
              ),
              SlimeButton(
                variant: SlimeButtonVariant.outline,
                onPressed: () => _show('Event has not been created', type: SlimeSonnerType.error),
                child: const Text('Error'),
              ),
              SlimeButton(
                variant: SlimeButtonVariant.outline,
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
              SlimeButton(
                variant: SlimeButtonVariant.outline,
                onPressed: () => _show(
                  'Event has been created',
                  description: 'Sunday, December 03, 2023 at 9:00 AM',
                  action: SlimeSonnerAction(
                    label: 'Undo',
                    onPressed: () => _show('Event removed', type: SlimeSonnerType.info),
                  ),
                ),
                child: const Text('With action'),
              ),
              SlimeButton(
                variant: SlimeButtonVariant.outline,
                onPressed: () => _show(
                  'Delete 3 files?',
                  description: 'They will be gone for good.',
                  action: SlimeSonnerAction(
                    label: 'Delete',
                    onPressed: () => _show('Files deleted', type: SlimeSonnerType.success),
                  ),
                  cancel: SlimeSonnerAction(label: 'Cancel', onPressed: () {}),
                ),
                child: const Text('Action and cancel'),
              ),
              SlimeButton(variant: SlimeButtonVariant.outline, onPressed: _custom, child: const Text('Custom content')),
            ],
          ),
        ),
        DemoSection(
          title: 'Promise',
          description: 'A loading toast that turns into a success or an error toast when the future completes.',
          child: DemoWrap(
            children: [
              SlimeButton(
                variant: SlimeButtonVariant.outline,
                onPressed: () => _promise(fail: false),
                child: const Text('Resolve'),
              ),
              SlimeButton(
                variant: SlimeButtonVariant.outline,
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
              SlimeButton(onPressed: () => _burstOf(5), child: const Text('Fire five')),
              SlimeButton(
                variant: SlimeButtonVariant.secondary,
                onPressed: () => SlimeSonner.dismiss(),
                child: const Text('Dismiss all'),
              ),
            ],
          ),
        ),
        DemoSection(
          title: 'Options',
          description: 'Per-toast options and global SlimeSonner.config. They apply to toasts shown from this page.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DemoWrap(
                spacing: 22,
                children: [
                  SlimeCheckbox(
                    value: _richColors,
                    onChanged: (v) => setState(() => _richColors = v ?? false),
                    label: const Text('Rich colors'),
                  ),
                  SlimeCheckbox(
                    value: _closeButton,
                    onChanged: (v) => setState(() => _closeButton = v ?? false),
                    label: const Text('Close button'),
                  ),
                  SlimeCheckbox(
                    value: _expand,
                    onChanged: (v) {
                      setState(() => _expand = v ?? false);
                      SlimeSonner.config = SlimeSonner.config.copyWith(expand: _expand);
                    },
                    label: const Text('Always expanded'),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              DemoWrap(
                spacing: 10,
                children: [
                  for (final p in SlimeSonnerPosition.values)
                    SlimeButton(
                      size: SlimeButtonSize.sm,
                      variant: (_position ?? _initialConfig.position) == p
                          ? SlimeButtonVariant.primary
                          : SlimeButtonVariant.secondary,
                      onPressed: () {
                        setState(() => _position = p);
                        final way = p.name.endsWith('Left') ? 'left' : 'right';
                        _show('Hello from ${_label(p)}', description: 'Swipe me $way to dismiss.');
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

String _label(SlimeSonnerPosition p) => switch (p) {
      SlimeSonnerPosition.topLeft => 'Top left',
      SlimeSonnerPosition.topCenter => 'Top center',
      SlimeSonnerPosition.topRight => 'Top right',
      SlimeSonnerPosition.bottomLeft => 'Bottom left',
      SlimeSonnerPosition.bottomCenter => 'Bottom center',
      SlimeSonnerPosition.bottomRight => 'Bottom right',
    };
