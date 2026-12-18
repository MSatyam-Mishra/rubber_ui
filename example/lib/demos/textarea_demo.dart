import 'package:flutter/widgets.dart';
import 'package:rubber_ui/rubber_ui.dart';

import '../gallery.dart';

const Demo textareaDemo = Demo(
  name: 'Textarea',
  group: 'Forms',
  description:
      'A multi-line text field pressed into the rubber. It grows line by line as you type, dimples '
      'under the caret, and its character counter jiggles when you hit the limit.',
  builder: _build,
);

Widget _build(BuildContext context) => const _TextareaDemo();

class _TextareaDemo extends StatefulWidget {
  const _TextareaDemo();

  @override
  State<_TextareaDemo> createState() => _TextareaDemoState();
}

class _TextareaDemoState extends State<_TextareaDemo> {
  final TextEditingController _message = TextEditingController();
  final FocusNode _messageFocus = FocusNode();
  final FocusNode _feedbackFocus = FocusNode();
  String _feedback = '';
  String? _sent;

  @override
  void dispose() {
    _message.dispose();
    _messageFocus.dispose();
    _feedbackFocus.dispose();
    super.dispose();
  }

  void _send() {
    final text = _message.text.trim();
    if (text.isEmpty) return;
    setState(() => _sent = text);
    _message.clear();
  }

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final tooShort = _feedback.isNotEmpty && _feedback.trim().length < 10;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 460),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const DemoSection(
            title: 'Default',
            description: 'Starts three lines tall and grows (up to eight lines here) as you type.',
            child: RubberTextarea(
              placeholder: 'Type your message here.',
              maxLines: 8,
            ),
          ),
          DemoSection(
            title: 'With label and helper text',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                RubberLabel('Feedback', focusNode: _feedbackFocus),
                const SizedBox(height: 8),
                RubberTextarea(
                  focusNode: _feedbackFocus,
                  placeholder: 'What could be bouncier?',
                  invalid: tooShort,
                  onChanged: (v) => setState(() => _feedback = v),
                ),
                const SizedBox(height: 8),
                Text(
                  tooShort
                      ? 'Please write at least 10 characters.'
                      : 'Your feedback goes straight to the rubber lab.',
                  style: theme.typography.small.copyWith(
                    fontWeight: FontWeight.w400,
                    color: tooShort
                        ? (theme.glow
                              ? theme.destructive.colors.first
                              : theme.destructive.deep)
                        : theme.mutedForeground,
                  ),
                ),
              ],
            ),
          ),
          const DemoSection(
            title: 'With a character counter',
            description: 'Keep typing past 80 characters and the counter shakes its head.',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                RubberLabel('Bio'),
                SizedBox(height: 8),
                RubberTextarea(
                  placeholder: 'Tell us a little bit about yourself.',
                  maxLength: 80,
                  minLines: 2,
                ),
              ],
            ),
          ),
          DemoSection(
            title: 'With a button',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                RubberTextarea(
                  controller: _message,
                  focusNode: _messageFocus,
                  placeholder: 'Type your message here.',
                  maxLines: 6,
                ),
                const SizedBox(height: 12),
                RubberButton(
                  expand: true,
                  leading: const RubberIcon(RubberIcons.mail),
                  onPressed: _send,
                  child: const Text('Send message'),
                ),
                if (_sent != null) ...[
                  const SizedBox(height: 10),
                  DemoCaption('Sent: "$_sent"'),
                ],
              ],
            ),
          ),
          const DemoSection(
            title: 'Disabled',
            child: RubberTextarea(
              placeholder: 'Comments are closed.',
              enabled: false,
            ),
          ),
        ],
      ),
    );
  }
}
