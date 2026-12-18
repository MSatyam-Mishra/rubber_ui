import 'package:flutter/widgets.dart';
import 'package:rubber_ui/rubber_ui.dart';

import '../gallery.dart';

const Demo alertDialogDemo = Demo(
  name: 'Alert Dialog',
  group: 'Overlays',
  description:
      'A modal dialog that interrupts the user with important content and expects a response. It drops in, '
      'lands with a rubber bounce and pops away on close. Escape also closes it.',
  builder: _build,
);

Widget _build(BuildContext context) => const _DialogDemo();

class _DialogDemo extends StatefulWidget {
  const _DialogDemo();

  @override
  State<_DialogDemo> createState() => _DialogDemoState();
}

class _DialogDemoState extends State<_DialogDemo> {
  String _result = 'No dialog opened yet.';

  Future<void> _confirm() async {
    final ok = await showRubberAlertDialog<bool>(
      context: context,
      builder: (context) => const RubberAlertDialog(
        title: Text('Are you absolutely sure?'),
        description: Text(
          'This action cannot be undone. This will permanently delete your account '
          'and remove your data from our servers.',
        ),
        actions: [
          RubberAlertDialogCancel(child: Text('Cancel')),
          RubberAlertDialogAction(child: Text('Continue')),
        ],
      ),
    );
    if (mounted) {
      setState(
        () => _result =
            'Account dialog: ${ok == true ? 'continued' : 'cancelled'}.',
      );
    }
  }

  Future<void> _delete() async {
    final ok = await showRubberAlertDialog<bool>(
      context: context,
      builder: (context) {
        final theme = RubberTheme.of(context);
        return RubberAlertDialog(
          icon: RubberIcon(RubberIcons.trash, color: theme.destructive.deep),
          title: const Text('Delete "Rubber Duck" project?'),
          description: const Text(
            'All 59 squishy components and their springs will be gone for good.',
          ),
          actions: const [
            RubberAlertDialogCancel(child: Text('Keep it')),
            RubberAlertDialogAction(
              destructive: true,
              child: Text('Delete project'),
            ),
          ],
        );
      },
    );
    if (mounted) {
      setState(
        () => _result = 'Delete dialog: ${ok == true ? 'deleted' : 'kept'}.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return DemoSection(
      title: 'Confirm and destructive',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DemoWrap(
            children: [
              RubberButton(
                onPressed: _confirm,
                child: const Text('Show Dialog'),
              ),
              RubberButton(
                variant: RubberButtonVariant.destructive,
                leading: const RubberIcon(RubberIcons.trash),
                onPressed: _delete,
                child: const Text('Delete project'),
              ),
            ],
          ),
          const SizedBox(height: 14),
          DemoCaption(_result),
        ],
      ),
    );
  }
}
