import 'package:flutter/widgets.dart';
import 'package:slime_ui/slime_ui.dart';

import '../gallery.dart';

const Demo alertDialogDemo = Demo(
  name: 'Alert Dialog',
  group: 'Overlays',
  description: 'A modal dialog that interrupts the user with important content and expects a response. It drops in, '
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
    final ok = await showSlimeAlertDialog<bool>(
      context: context,
      builder: (context) => const SlimeAlertDialog(
        title: Text('Are you absolutely sure?'),
        description: Text(
          'This action cannot be undone. This will permanently delete your account '
          'and remove your data from our servers.',
        ),
        actions: [
          SlimeAlertDialogCancel(child: Text('Cancel')),
          SlimeAlertDialogAction(child: Text('Continue')),
        ],
      ),
    );
    if (mounted) setState(() => _result = 'Account dialog: ${ok == true ? 'continued' : 'cancelled'}.');
  }

  Future<void> _delete() async {
    final ok = await showSlimeAlertDialog<bool>(
      context: context,
      builder: (context) {
        final theme = SlimeTheme.of(context);
        return SlimeAlertDialog(
          icon: SlimeIcon(SlimeIcons.trash, color: theme.destructive.deep),
          title: const Text('Delete "Rubber Duck" project?'),
          description: const Text('All 59 squishy components and their springs will be gone for good.'),
          actions: const [
            SlimeAlertDialogCancel(child: Text('Keep it')),
            SlimeAlertDialogAction(destructive: true, child: Text('Delete project')),
          ],
        );
      },
    );
    if (mounted) setState(() => _result = 'Delete dialog: ${ok == true ? 'deleted' : 'kept'}.');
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
              SlimeButton(onPressed: _confirm, child: const Text('Show Dialog')),
              SlimeButton(
                variant: SlimeButtonVariant.destructive,
                leading: const SlimeIcon(SlimeIcons.trash),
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
