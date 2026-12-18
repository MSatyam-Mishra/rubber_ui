import 'package:flutter/widgets.dart';
import 'package:slime_ui/slime_ui.dart';

import '../gallery.dart';

const Demo dialogDemo = Demo(
  name: 'Dialog',
  group: 'Overlays',
  description: 'A window overlaid on the page that drops in, squashes and wobbles. Close it with the corner button, '
      'Escape or a tap on the blurred backdrop; long content scrolls inside the rubber.',
  builder: _build,
);

Widget _build(BuildContext context) => const _DialogDemo();

class _DialogDemo extends StatefulWidget {
  const _DialogDemo();

  @override
  State<_DialogDemo> createState() => _DialogDemoState();
}

class _DialogDemoState extends State<_DialogDemo> {
  final TextEditingController _name = TextEditingController(text: 'Pedro Duarte');
  final TextEditingController _username = TextEditingController(text: '@peduarte');
  String _profileResult = 'Nothing saved yet.';
  String _termsResult = 'Terms not accepted yet.';
  String _shareResult = 'Link not copied yet.';

  @override
  void dispose() {
    _name.dispose();
    _username.dispose();
    super.dispose();
  }

  Future<void> _editProfile() async {
    final before = (_name.text, _username.text);
    final saved = await showSlimeDialog<bool>(
      context: context,
      builder: (context) => SlimeDialog(
        title: const Text('Edit profile'),
        description: const Text("Make changes to your profile here. Click save when you're done."),
        actions: [
          const SlimeDialogClose(child: Text('Cancel')),
          SlimeButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Save changes'),
          ),
        ],
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _Field(label: 'Name', controller: _name, autofocus: true),
              const SizedBox(height: 12),
              _Field(label: 'Username', controller: _username),
            ],
          ),
        ),
      ),
    );
    if (!mounted) return;
    setState(() {
      if (saved == true) {
        _profileResult = 'Saved ${_name.text} (${_username.text}).';
      } else {
        _name.text = before.$1;
        _username.text = before.$2;
        _profileResult = 'Dismissed without saving.';
      }
    });
  }

  Future<void> _terms() async {
    final accepted = await showSlimeDialog<bool>(
      context: context,
      builder: (context) {
        final type = SlimeTheme.of(context).typography;
        return SlimeDialog(
          maxWidth: 520,
          title: const Text('Terms of service'),
          description: const Text('Please read them all the way to the bottom. Or at least scroll a bit.'),
          actions: [
            const SlimeDialogClose(result: false, child: Text('Decline')),
            SlimeButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Accept')),
          ],
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (i, (title, text)) in _termsText.indexed) ...[
                if (i > 0) const SizedBox(height: 14),
                Text('${i + 1}. $title', style: type.large.copyWith(fontSize: 14.5)),
                const SizedBox(height: 4),
                Text(text, style: type.muted.copyWith(height: 1.5)),
              ],
            ],
          ),
        );
      },
    );
    if (!mounted) return;
    setState(() => _termsResult = switch (accepted) {
          true => 'Accepted. The rubber thanks you.',
          false => 'Declined.',
          null => 'Closed without answering.',
        });
  }

  Future<void> _share() async {
    final copied = await showSlimeDialog<bool>(
      context: context,
      builder: (context) => SlimeDialog(
        showCloseButton: false,
        maxWidth: 440,
        title: const Text('Share link'),
        description: const Text('Anyone who has this link will be able to view this.'),
        actions: const [SlimeDialogClose(child: Text('Close'))],
        child: Row(
          children: [
            Expanded(
              child: SlimeInput(
                readOnly: true,
                controller: TextEditingController(text: 'https://slime.ui/docs/installation'),
              ),
            ),
            const SizedBox(width: 10),
            SlimeButton.icon(
              icon: const SlimeIcon(SlimeIcons.copy),
              semanticLabel: 'Copy link',
              onPressed: () => Navigator.of(context).pop(true),
            ),
          ],
        ),
      ),
    );
    if (!mounted) return;
    setState(() => _shareResult = copied == true ? 'Copied the link (pretend).' : 'Closed with the footer button.');
  }

  Future<void> _locked() async {
    await showSlimeDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => const SlimeDialog(
        maxWidth: 400,
        title: Text('Hold on'),
        description: Text('Backdrop taps are ignored here. Use the corner button, Escape or Got it.'),
        actions: [SlimeDialogClose(variant: SlimeButtonVariant.primary, autofocus: true, child: Text('Got it'))],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DemoSection(
          title: 'Edit profile',
          description: 'Inputs inside a dialog. Save returns a value; the backdrop, Escape and the x cancel.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SlimeButton(
                variant: SlimeButtonVariant.outline,
                onPressed: _editProfile,
                child: const Text('Edit profile'),
              ),
              const SizedBox(height: 10),
              DemoCaption(_profileResult),
            ],
          ),
        ),
        DemoSection(
          title: 'Scrollable content',
          description: 'Long bodies scroll between a fixed header and footer.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SlimeButton(
                variant: SlimeButtonVariant.secondary,
                onPressed: _terms,
                child: const Text('Read the terms'),
              ),
              const SizedBox(height: 10),
              DemoCaption(_termsResult),
            ],
          ),
        ),
        DemoSection(
          title: 'Custom close button',
          description: 'Hide the corner button and close from the footer instead.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SlimeButton(
                variant: SlimeButtonVariant.outline,
                leading: const SlimeIcon(SlimeIcons.link),
                onPressed: _share,
                child: const Text('Share'),
              ),
              const SizedBox(height: 10),
              DemoCaption(_shareResult),
            ],
          ),
        ),
        DemoSection(
          title: 'Ignore backdrop taps',
          description: 'Pass barrierDismissible: false when an answer is required.',
          child: Align(
            alignment: Alignment.centerLeft,
            child: SlimeButton(
              variant: SlimeButtonVariant.secondary,
              onPressed: _locked,
              child: const Text('Open sticky dialog'),
            ),
          ),
        ),
      ],
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({required this.label, required this.controller, this.autofocus = false});

  final String label;
  final TextEditingController controller;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final input = SlimeInput(controller: controller, autofocus: autofocus);
        if (constraints.maxWidth < 300) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [SlimeLabel(label), const SizedBox(height: 6), input],
          );
        }
        return Row(
          children: [
            SizedBox(width: 92, child: SlimeLabel(label)),
            Expanded(child: input),
          ],
        );
      },
    );
  }
}

const List<(String, String)> _termsText = [
  (
    'Acceptance',
    'By poking, squishing or otherwise touching any Slime UI component you agree that it may wobble back at you. '
        'Wobbling is a feature, not a defect, and cannot be returned for a refund.'
  ),
  (
    'Elasticity',
    'Components stretch within reasonable limits. Stretching beyond those limits engages rubber-band resistance. '
        'We are not responsible for components that snap back faster than expected.'
  ),
  (
    'Textures',
    'Holographic, glitter and other textures are provided as is. Sparkle levels may vary between light and dark '
        'themes and between finishes. Matte surfaces are less shiny by design.'
  ),
  (
    'Motion',
    'If your platform asks for reduced motion, the rubber calms down. It still feels squishy, it just stops '
        'bouncing around on its own.'
  ),
  (
    'Overlays',
    'Dialogs, sheets and drawers may splat onto the screen. You may dismiss them with Escape, a tap on the '
        'backdrop or a confident flick. Some dialogs insist on an answer.'
  ),
  (
    'Notifications',
    'Toasts pile up in a corner. Hovering a pile fans it out and pauses its timers. Swiping a toast away is '
        'final; it will not come back to apologise.'
  ),
  (
    'Changes',
    'These terms may change whenever the rubber feels like it. Continued squishing means you accept the changes.'
  ),
];
