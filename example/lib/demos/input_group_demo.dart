import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:rubber_ui/rubber_ui.dart';

import '../gallery.dart';

const Demo inputGroupDemo = Demo(
  name: 'Input Group',
  group: 'Forms',
  description:
      'A text field with extras moulded into the same rubber well: prefixes and suffixes, icons, inline '
      'buttons, spinners, keyboard hints and whole toolbars. The well glows, jiggles on focus and dimples under '
      'the caret like a plain input.',
  builder: _build,
);

Widget _build(BuildContext context) => const _InputGroupDemo();

class _InputGroupDemo extends StatefulWidget {
  const _InputGroupDemo();

  @override
  State<_InputGroupDemo> createState() => _InputGroupDemoState();
}

class _InputGroupDemoState extends State<_InputGroupDemo> {
  final TextEditingController _search = TextEditingController();
  final TextEditingController _link = TextEditingController(
    text: 'https://rubber.dev/c/abc123',
  );
  final TextEditingController _chat = TextEditingController();
  bool _obscure = true;
  bool _copied = false;
  bool _searching = false;
  String _mode = 'Auto';
  final List<String> _messages = [];

  static const _modes = ['Auto', 'Agent', 'Manual'];

  @override
  void dispose() {
    _search.dispose();
    _link.dispose();
    _chat.dispose();
    super.dispose();
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: _link.text));
    if (!mounted) return;
    setState(() => _copied = true);
    await Future<void>.delayed(const Duration(milliseconds: 1600));
    if (mounted) setState(() => _copied = false);
  }

  Future<void> _runSearch(String query) async {
    if (query.trim().isEmpty) return;
    setState(() => _searching = true);
    await Future<void>.delayed(const Duration(milliseconds: 1400));
    if (mounted) setState(() => _searching = false);
  }

  void _send() {
    final text = _chat.text.trim();
    if (text.isEmpty) return;
    setState(() => _messages.add(text));
    _chat.clear();
  }

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 480),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const DemoSection(
            title: 'Prefix and suffix',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                RubberInputGroup(
                  placeholder: 'example',
                  semanticLabel: 'Website',
                  addons: [
                    RubberInputGroupAddon(
                      child: RubberInputGroupText('https://'),
                    ),
                    RubberInputGroupAddon(
                      align: RubberInputGroupAlign.inlineEnd,
                      child: RubberInputGroupText('.com'),
                    ),
                  ],
                ),
                SizedBox(height: 12),
                RubberInputGroup(
                  placeholder: '0.00',
                  semanticLabel: 'Amount',
                  keyboardType: TextInputType.numberWithOptions(decimal: true),
                  addons: [
                    RubberInputGroupAddon(child: RubberInputGroupText(r'$')),
                    RubberInputGroupAddon(
                      align: RubberInputGroupAlign.inlineEnd,
                      child: RubberInputGroupText('USD'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          DemoSection(
            title: 'Search with a keyboard hint',
            description:
                'Press Enter to search; a spinner shows while it runs.',
            child: RubberInputGroup(
              controller: _search,
              placeholder: 'Search components...',
              semanticLabel: 'Search',
              textInputAction: TextInputAction.search,
              onSubmitted: _runSearch,
              addons: [
                const RubberInputGroupAddon(
                  child: RubberIcon(RubberIcons.search),
                ),
                RubberInputGroupAddon(
                  align: RubberInputGroupAlign.inlineEnd,
                  padding: const EdgeInsets.only(right: 6),
                  child: _searching
                      ? const RubberSpinner(size: 16)
                      : const RubberKbd('Ctrl K'),
                ),
              ],
            ),
          ),
          DemoSection(
            title: 'Password with a toggle',
            child: RubberInputGroup(
              placeholder: 'Password',
              semanticLabel: 'Password',
              obscureText: _obscure,
              addons: [
                const RubberInputGroupAddon(
                  child: RubberIcon(RubberIcons.lock),
                ),
                RubberInputGroupAddon(
                  align: RubberInputGroupAlign.inlineEnd,
                  child: RubberInputGroupButton.icon(
                    icon: RubberIcon(
                      _obscure ? RubberIcons.eye : RubberIcons.eyeOff,
                    ),
                    semanticLabel: _obscure ? 'Show password' : 'Hide password',
                    onPressed: () => setState(() => _obscure = !_obscure),
                  ),
                ),
              ],
            ),
          ),
          DemoSection(
            title: 'Copy and clear',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                RubberInputGroup(
                  controller: _link,
                  readOnly: true,
                  semanticLabel: 'Share link',
                  addons: [
                    const RubberInputGroupAddon(
                      child: RubberIcon(RubberIcons.link),
                    ),
                    RubberInputGroupAddon(
                      align: RubberInputGroupAlign.inlineEnd,
                      child: RubberInputGroupButton.icon(
                        icon: RubberIcon(
                          _copied ? RubberIcons.check : RubberIcons.copy,
                        ),
                        semanticLabel: 'Copy link',
                        onPressed: _copy,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ListenableBuilder(
                  listenable: _search,
                  builder: (context, _) => RubberInputGroup(
                    controller: _search,
                    placeholder: 'Type, then clear me',
                    semanticLabel: 'Clearable',
                    addons: [
                      if (_search.text.isNotEmpty)
                        RubberInputGroupAddon(
                          align: RubberInputGroupAlign.inlineEnd,
                          child: RubberInputGroupButton.icon(
                            icon: const RubberIcon(RubberIcons.close),
                            semanticLabel: 'Clear',
                            onPressed: _search.clear,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const DemoSection(
            title: 'With a trailing button',
            child: RubberInputGroup(
              placeholder: 'you@example.com',
              semanticLabel: 'Email',
              keyboardType: TextInputType.emailAddress,
              addons: [
                RubberInputGroupAddon(child: RubberIcon(RubberIcons.mail)),
                RubberInputGroupAddon(
                  align: RubberInputGroupAlign.inlineEnd,
                  child: RubberInputGroupButton(
                    variant: RubberButtonVariant.primary,
                    size: RubberInputGroupButtonSize.sm,
                    onPressed: _noop,
                    child: Text('Subscribe'),
                  ),
                ),
              ],
            ),
          ),
          DemoSection(
            title: 'Chat box with a toolbar',
            description: 'Block addons above and below a growing text area.',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final m in _messages)
                  Align(
                    alignment: Alignment.centerRight,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: RubberBody(
                        color: theme.primary,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 7,
                        ),
                        child: Text(m),
                      ),
                    ),
                  ),
                RubberInputGroup(
                  controller: _chat,
                  maxLines: 6,
                  minLines: 2,
                  placeholder: 'Ask, search or chat...',
                  semanticLabel: 'Message',
                  addons: [
                    RubberInputGroupAddon(
                      align: RubberInputGroupAlign.blockStart,
                      child: Row(
                        children: [
                          const RubberIcon(RubberIcons.file, size: 14),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              'gallery.dart',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.typography.small,
                            ),
                          ),
                        ],
                      ),
                    ),
                    RubberInputGroupAddon(
                      align: RubberInputGroupAlign.blockEnd,
                      child: Row(
                        children: [
                          RubberInputGroupButton.icon(
                            icon: const RubberIcon(RubberIcons.plus),
                            semanticLabel: 'Attach',
                            variant: RubberButtonVariant.outline,
                            pill: true,
                            onPressed: _noop,
                          ),
                          const SizedBox(width: 4),
                          RubberInputGroupButton(
                            onPressed: () => setState(
                              () => _mode =
                                  _modes[(_modes.indexOf(_mode) + 1) %
                                      _modes.length],
                            ),
                            child: Text(_mode),
                          ),
                          const Spacer(),
                          Text(
                            '52% used',
                            style: theme.typography.small.copyWith(
                              color: theme.mutedForeground,
                            ),
                          ),
                          const SizedBox(width: 8),
                          RubberInputGroupButton.icon(
                            icon: const RubberIcon(RubberIcons.arrowUp),
                            semanticLabel: 'Send',
                            variant: RubberButtonVariant.primary,
                            size: RubberInputGroupButtonSize.iconSm,
                            pill: true,
                            onPressed: _send,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const DemoSection(
            title: 'Invalid and disabled',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                RubberInputGroup(
                  placeholder: 'username',
                  invalid: true,
                  semanticLabel: 'Username',
                  addons: [
                    RubberInputGroupAddon(child: RubberInputGroupText('@')),
                    RubberInputGroupAddon(
                      align: RubberInputGroupAlign.inlineEnd,
                      child: RubberIcon(RubberIcons.circleAlert),
                    ),
                  ],
                ),
                SizedBox(height: 12),
                RubberInputGroup(
                  placeholder: 'Locked',
                  enabled: false,
                  addons: [
                    RubberInputGroupAddon(child: RubberIcon(RubberIcons.lock)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

void _noop() {}
