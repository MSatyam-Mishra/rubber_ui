import 'package:flutter/widgets.dart';
import 'package:slime_ui/slime_ui.dart';

import '../gallery.dart';

const Demo inputDemo = Demo(
  name: 'Input',
  group: 'Forms',
  description: 'A text field pressed into the rubber like a well. It jiggles when focused and dimples under the '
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
          const DemoSection(title: 'Default', child: SlimeInput(placeholder: 'Email')),
          DemoSection(
            title: 'With icons',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SlimeInput(placeholder: 'Search components...', leading: SlimeIcon(SlimeIcons.search)),
                const SizedBox(height: 12),
                SlimeInput(
                  placeholder: 'Password',
                  obscureText: _obscure,
                  leading: const SlimeIcon(SlimeIcons.lock),
                  trailing: GestureDetector(
                    onTap: () => setState(() => _obscure = !_obscure),
                    child: MouseRegion(
                      cursor: SystemMouseCursors.click,
                      child: SlimeIcon(_obscure ? SlimeIcons.eye : SlimeIcons.eyeOff, semanticLabel: 'Show password'),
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
                SlimeInput(
                  placeholder: 'you@example.com',
                  invalid: invalid,
                  onChanged: (v) => setState(() => _email = v),
                ),
                const SizedBox(height: 8),
                DemoCaption(invalid ? 'Please enter a valid email address.' : 'Looks good so far.'),
              ],
            ),
          ),
          const DemoSection(
            title: 'Disabled',
            child: SlimeInput(placeholder: 'You cannot type here', enabled: false),
          ),
          const DemoSection(
            title: 'Multi-line',
            child: SlimeInput(placeholder: 'Tell us about your rubber...', maxLines: 5, minLines: 3),
          ),
        ],
      ),
    );
  }
}
