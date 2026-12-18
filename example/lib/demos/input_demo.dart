import 'package:flutter/widgets.dart';
import 'package:rubber_ui/rubber_ui.dart';

import '../gallery.dart';

const Demo inputDemo = Demo(
  name: 'Input',
  group: 'Forms',
  description:
      'A text field pressed into the rubber like a well. It jiggles when focused and dimples under the '
      'caret as you type. Built on EditableText: selection, undo, IME and autofill all work.',
  builder: _build,
);

Widget _build(BuildContext context) => const _InputDemo();

class _InputDemo extends StatefulWidget {
  const _InputDemo();

  @override
  State<_InputDemo> createState() => _InputDemoState();
}

class _InputDemoState extends State<_InputDemo> {
  bool _obscure = true;
  String _email = '';

  @override
  Widget build(BuildContext context) {
    final invalid = _email.isNotEmpty && !_email.contains('@');
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 420),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const DemoSection(
            title: 'Default',
            child: RubberInput(placeholder: 'Email'),
          ),
          DemoSection(
            title: 'With icons',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const RubberInput(
                  placeholder: 'Search components...',
                  leading: RubberIcon(RubberIcons.search),
                ),
                const SizedBox(height: 12),
                RubberInput(
                  placeholder: 'Password',
                  obscureText: _obscure,
                  leading: const RubberIcon(RubberIcons.lock),
                  trailing: GestureDetector(
                    onTap: () => setState(() => _obscure = !_obscure),
                    child: MouseRegion(
                      cursor: SystemMouseCursors.click,
                      child: RubberIcon(
                        _obscure ? RubberIcons.eye : RubberIcons.eyeOff,
                        semanticLabel: 'Show password',
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          DemoSection(
            title: 'Validation',
            description: 'Type something without an @.',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                RubberInput(
                  placeholder: 'you@example.com',
                  invalid: invalid,
                  onChanged: (v) => setState(() => _email = v),
                ),
                const SizedBox(height: 8),
                DemoCaption(
                  invalid
                      ? 'Please enter a valid email address.'
                      : 'Looks good so far.',
                ),
              ],
            ),
          ),
          const DemoSection(
            title: 'Disabled',
            child: RubberInput(
              placeholder: 'You cannot type here',
              enabled: false,
            ),
          ),
          const DemoSection(
            title: 'Multi-line',
            child: RubberInput(
              placeholder: 'Tell us about your rubber...',
              maxLines: 5,
              minLines: 3,
            ),
          ),
        ],
      ),
    );
  }
}
