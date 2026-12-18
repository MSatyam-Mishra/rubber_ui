import 'package:flutter/widgets.dart';
import 'package:rubber_ui/rubber_ui.dart';

import '../registry.dart';
import '../settings.dart';
import '../widgets/code_block.dart';
import '../widgets/doc_text.dart';
import '../widgets/doc_widgets.dart';

class DarkModePage extends StatelessWidget {
  const DarkModePage({super.key});

  static const List<DocSectionRef> sections = [
    DocSectionRef('side-by-side', 'Light and dark'),
    DocSectionRef('switching', 'Switching at runtime'),
    DocSectionRef('system', 'Following the system'),
  ];

  @override
  Widget build(BuildContext context) {
    final scope = DocsSettingsScope.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const DocHeader(
          eyebrow: 'Foundations',
          title: 'Dark mode',
          lead:
              'Every scheme comes in light and dark. In the light theme rubber casts a soft colored shadow on '
              'a tinted page; in the dark theme it glows like neon on a night page.',
        ),
        const DocHeading(
          id: 'side-by-side',
          title: 'Light and dark',
          intro: 'The same card in both themes, with the scheme you picked in the top bar.',
        ),
        const _SideBySide(),
        const DocHeading(id: 'switching', title: 'Switching at runtime'),
        const Prose(
          'The theme is just data: keep a flag in state and build `RubberThemeData.light()` or '
          '`RubberThemeData.dark()` from it. Surfaces keep their physics state while their colors change.',
        ),
        const CodeBlock(
          'class MyApp extends StatefulWidget {\n'
          '  const MyApp({super.key});\n'
          '\n'
          '  @override\n'
          '  State<MyApp> createState() => _MyAppState();\n'
          '}\n'
          '\n'
          'class _MyAppState extends State<MyApp> {\n'
          '  bool _dark = false;\n'
          '\n'
          '  @override\n'
          '  Widget build(BuildContext context) {\n'
          '    return RubberApp(\n'
          '      theme: _dark ? RubberThemeData.dark() : RubberThemeData.light(),\n'
          '      home: Center(\n'
          '        child: RubberSwitch(\n'
          '          value: _dark,\n'
          '          onChanged: (v) => setState(() => _dark = v),\n'
          "          label: const Text('Dark mode'),\n"
          '        ),\n'
          '      ),\n'
          '    );\n'
          '  }\n'
          '}',
          title: 'lib/main.dart',
        ),
        const Gap(16),
        RubberCard(
          squishy: false,
          child: RubberSwitch(
            value: scope.settings.dark,
            onChanged: (v) => scope.update((s) => s.copyWith(dark: v)),
            label: const Text('Dark mode'),
            description: const Text('This switch drives the whole site, like the sun / moon button in the top bar.'),
            expand: true,
          ),
        ),
        const DocHeading(id: 'system', title: 'Following the system'),
        const Prose(
          'Read the platform brightness from the binding, and rebuild when the user changes their OS setting '
          '(`didChangePlatformBrightness`).',
        ),
        const CodeBlock(
          'class _MyAppState extends State<MyApp> with WidgetsBindingObserver {\n'
          '  Brightness get _system => WidgetsBinding.instance.platformDispatcher.platformBrightness;\n'
          '\n'
          '  @override\n'
          '  void initState() {\n'
          '    super.initState();\n'
          '    WidgetsBinding.instance.addObserver(this);\n'
          '  }\n'
          '\n'
          '  @override\n'
          '  void dispose() {\n'
          '    WidgetsBinding.instance.removeObserver(this);\n'
          '    super.dispose();\n'
          '  }\n'
          '\n'
          '  @override\n'
          '  void didChangePlatformBrightness() => setState(() {});\n'
          '\n'
          '  @override\n'
          '  Widget build(BuildContext context) => RubberApp(\n'
          '        theme: _system == Brightness.dark ? RubberThemeData.dark() : RubberThemeData.light(),\n'
          '        home: const HomePage(),\n'
          '      );\n'
          '}',
        ),
        const Gap(10),
        const Callout(
          title: 'Tip',
          body:
              'Nest a RubberTheme anywhere to theme one part of a screen differently, like the previews on '
              'this page.',
        ),
      ],
    );
  }
}

class _SideBySide extends StatelessWidget {
  const _SideBySide();

  @override
  Widget build(BuildContext context) {
    final s = DocsSettingsScope.of(context).settings;
    Widget preview(bool dark) {
      final data = s.copyWith(dark: dark).theme;
      return RubberTheme(
        data: data,
        child: DefaultTextStyle(
          style: data.textStyle,
          child: Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: data.background,
              borderRadius: BorderRadius.circular(data.radius + 6),
              border: Border.all(color: data.foreground.withValues(alpha: 0.1)),
            ),
            child: _MiniApp(label: dark ? 'Dark' : 'Light'),
          ),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 640) {
          return Column(children: [preview(false), const SizedBox(height: 16), preview(true)]);
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: preview(false)),
            const SizedBox(width: 16),
            Expanded(child: preview(true)),
          ],
        );
      },
    );
  }
}

class _MiniApp extends StatefulWidget {
  const _MiniApp({required this.label});

  final String label;

  @override
  State<_MiniApp> createState() => _MiniAppState();
}

class _MiniAppState extends State<_MiniApp> {
  bool _on = true;

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(widget.label, style: theme.typography.h4),
            const Spacer(),
            const RubberBadge(variant: RubberBadgeVariant.success, child: Text('Live')),
          ],
        ),
        const SizedBox(height: 4),
        Text('Notifications', style: theme.typography.muted),
        const SizedBox(height: 16),
        RubberSwitch(value: _on, onChanged: (v) => setState(() => _on = v), label: const Text('Push alerts')),
        const SizedBox(height: 16),
        const RubberProgress(value: 0.7),
        const SizedBox(height: 18),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            RubberButton(onPressed: () {}, child: const Text('Save')),
            RubberButton(variant: RubberButtonVariant.outline, onPressed: () {}, child: const Text('Cancel')),
          ],
        ),
      ],
    );
  }
}
