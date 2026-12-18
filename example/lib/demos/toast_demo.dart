import 'package:flutter/widgets.dart';
import 'package:rubber_ui/rubber_ui.dart';

import '../gallery.dart';

const Demo toastDemo = Demo(
  name: 'Toast',
  group: 'Overlays',
  description:
      'The legacy toast: one wide rubber card at a time in the corner of the screen. '
      'It runs on the Sonner engine, so it splats in, pauses on hover and swipes away the same way.',
  builder: _build,
);

Widget _build(BuildContext context) => const _ToastDemo();

class _ToastDemo extends StatefulWidget {
  const _ToastDemo();

  @override
  State<_ToastDemo> createState() => _ToastDemoState();
}

class _ToastDemoState extends State<_ToastDemo> {
  bool _top = false;

  RubberToastPosition get _position =>
      _top ? RubberToastPosition.topRight : RubberToastPosition.bottomRight;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Padding(
          padding: EdgeInsets.only(bottom: 36),
          child: RubberAlert(
            variant: RubberAlertVariant.info,
            title: Text('Toast is legacy'),
            description: Text(
              'It is kept for apps moving over from older code. For new work prefer Sonner: it stacks several '
              'toasts, has success / error / loading types and promise support.',
            ),
          ),
        ),
        DemoSection(
          title: 'Simple',
          description:
              'Just a description. A new toast replaces the one on screen.',
          child: Align(
            alignment: Alignment.centerLeft,
            child: RubberButton(
              variant: RubberButtonVariant.outline,
              onPressed: () => RubberToast.show(
                context,
                description: 'Your message has been sent.',
                position: _position,
              ),
              child: const Text('Show toast'),
            ),
          ),
        ),
        DemoSection(
          title: 'With title',
          child: Align(
            alignment: Alignment.centerLeft,
            child: RubberButton(
              variant: RubberButtonVariant.outline,
              onPressed: () => RubberToast.show(
                context,
                title: 'Uh oh! Something went wrong.',
                description: 'There was a problem with your request.',
                position: _position,
              ),
              child: const Text('Show toast'),
            ),
          ),
        ),
        DemoSection(
          title: 'With action',
          description: 'The action button closes the toast after running.',
          child: Align(
            alignment: Alignment.centerLeft,
            child: RubberButton(
              variant: RubberButtonVariant.outline,
              onPressed: () => RubberToast.show(
                context,
                title: 'Scheduled: Catch up',
                description: 'Friday, February 10, 2023 at 5:57 PM',
                action: RubberToastAction(
                  label: 'Undo',
                  onPressed: () => RubberToast.show(
                    context,
                    description: 'Catch up was unscheduled.',
                    position: _position,
                  ),
                ),
                position: _position,
              ),
              child: const Text('Add to calendar'),
            ),
          ),
        ),
        DemoSection(
          title: 'Destructive',
          child: Align(
            alignment: Alignment.centerLeft,
            child: RubberButton(
              variant: RubberButtonVariant.outline,
              onPressed: () => RubberToast.show(
                context,
                variant: RubberToastVariant.destructive,
                title: 'Uh oh! Something went wrong.',
                description: 'There was a problem with your request.',
                action: RubberToastAction(label: 'Try again', onPressed: () {}),
                position: _position,
              ),
              child: const Text('Show toast'),
            ),
          ),
        ),
        DemoSection(
          title: 'Position',
          description:
              'Legacy toasts live in the top-right or bottom-right corner.',
          child: Align(
            alignment: Alignment.centerLeft,
            child: RubberCheckbox(
              value: _top,
              onChanged: (v) => setState(() => _top = v ?? false),
              label: const Text('Show at the top right'),
            ),
          ),
        ),
      ],
    );
  }
}
