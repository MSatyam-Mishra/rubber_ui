import 'package:flutter/widgets.dart';
import 'package:rubber_ui/rubber_ui.dart';

import '../registry.dart';
import '../shell/docs_nav.dart';
import '../widgets/code_block.dart';
import '../widgets/doc_text.dart';
import '../widgets/doc_widgets.dart';

class InstallationPage extends StatelessWidget {
  const InstallationPage({super.key});

  static const List<DocSectionRef> sections = [
    DocSectionRef('requirements', 'Requirements'),
    DocSectionRef('add-the-package', '1. Add the package'),
    DocSectionRef('import', '2. Import it'),
    DocSectionRef('wrap-your-app', '3. Wrap your app'),
    DocSectionRef('existing-app', 'Using your own WidgetsApp'),
    DocSectionRef('first-component', '4. Add a component'),
    DocSectionRef('run-the-docs', 'Run these docs locally'),
  ];

  @override
  Widget build(BuildContext context) {
    final nav = DocsNav.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const DocHeader(
          eyebrow: 'Getting started',
          title: 'Installation',
          lead:
              'Add rubber_ui to a Flutter app, wrap the app in a RubberApp and start pouring rubber. '
              'No other packages, fonts or icon sets are needed.',
        ),
        const DocHeading(id: 'requirements', title: 'Requirements'),
        const _Requirements(),
        const DocHeading(
          id: 'add-the-package',
          title: '1. Add the package',
          intro: 'Add rubber_ui to the dependencies in your pubspec.yaml. From a local checkout:',
        ),
        const CodeBlock(
          'dependencies:\n  flutter:\n    sdk: flutter\n  rubber_ui:\n    path: ../rubber_ui',
          language: 'yaml',
          title: 'pubspec.yaml',
        ),
        const Gap(12),
        const Prose('Or straight from your git repository:'),
        const CodeBlock(
          'dependencies:\n  rubber_ui:\n    git:\n      url: https://github.com/<you>/rubber_ui.git\n      ref: main',
          language: 'yaml',
          title: 'pubspec.yaml',
        ),
        const Gap(12),
        const Prose('Then fetch it:'),
        const CodeBlock('flutter pub get', language: 'shell', title: 'Terminal'),
        const DocHeading(
          id: 'import',
          title: '2. Import it',
          intro: 'One import gives you every component, the theme, the physics and the icons.',
        ),
        const CodeBlock("import 'package:flutter/widgets.dart';\nimport 'package:rubber_ui/rubber_ui.dart';"),
        const Gap(8),
        const Callout(
          title: 'No Material needed',
          body:
              'Import package:flutter/widgets.dart, not material.dart. You can still mix Rubber UI into a '
              'Material app, but nothing in the library depends on it.',
        ),
        const DocHeading(
          id: 'wrap-your-app',
          title: '3. Wrap your app',
          intro:
              'RubberApp is a WidgetsApp set up for rubber: it provides the RubberTheme, default text and icon '
              'styles, the page background, a Navigator and an Overlay (needed by dialogs, menus and toasts).',
        ),
        const CodeBlock(
          'void main() => runApp(\n'
          '      RubberApp(\n'
          "        title: 'My squishy app',\n"
          '        theme: RubberThemeData.light(scheme: RubberScheme.cobalt),\n'
          '        home: const HomePage(),\n'
          '      ),\n'
          '    );',
          title: 'lib/main.dart',
        ),
        const DocHeading(
          id: 'existing-app',
          title: 'Using your own WidgetsApp',
          level: 3,
          intro:
              'Already have an app shell? Put a RubberTheme above it instead. Dialogs need an Overlay and a '
              'Navigator, which every WidgetsApp (and MaterialApp) provides.',
        ),
        const CodeBlock(
          'RubberTheme(\n'
          '  data: RubberThemeData.dark(),\n'
          '  child: WidgetsApp(\n'
          '    color: const Color(0xFF8C7CFF),\n'
          '    builder: (context, child) => child!,\n'
          '    home: const HomePage(),\n'
          '  ),\n'
          ')',
        ),
        const DocHeading(
          id: 'first-component',
          title: '4. Add a component',
          intro: 'Components are plain widgets. This one is live:',
        ),
        const _FirstComponent(),
        const Gap(16),
        const CodeBlock(
          'RubberButton(\n'
          '  leading: const RubberIcon(RubberIcons.sparkles),\n'
          "  onPressed: () => RubberSonner.success(context, 'Hello, rubber!'),\n"
          "  child: const Text('Say hello'),\n"
          ')',
        ),
        const Gap(14),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            RubberButton(
              variant: RubberButtonVariant.outline,
              onPressed: () => nav.go('components'),
              trailing: const RubberIcon(RubberIcons.arrowRight),
              child: const Text('Browse components'),
            ),
            RubberButton(
              variant: RubberButtonVariant.ghost,
              onPressed: () => nav.go('theming'),
              child: const Text('Set up a theme'),
            ),
          ],
        ),
        const DocHeading(
          id: 'run-the-docs',
          title: 'Run these docs locally',
          intro:
              'The documentation lives in the documentation/ folder of the repository. It is a Flutter web '
              'app; the examples come from example/lib/demos.',
        ),
        const CodeBlock(
          'cd documentation\n'
          'flutter pub get\n'
          '# Regenerate code snippets and API tables after changing lib/ or a demo:\n'
          'dart run tool/generate.dart\n'
          'flutter run -d chrome',
          language: 'shell',
          title: 'Terminal',
        ),
      ],
    );
  }
}

class _Requirements extends StatelessWidget {
  const _Requirements();

  @override
  Widget build(BuildContext context) {
    return const RubberTable(
      columns: [
        RubberTableColumn(header: Text('Requirement'), flex: 3),
        RubberTableColumn(header: Text('Version'), flex: 2),
        RubberTableColumn(header: Text('Notes'), flex: 5),
      ],
      rows: [
        RubberTableRow(cells: [Text('Flutter'), Text('3.27 or newer'), Text('Any platform: web, desktop and mobile.')]),
        RubberTableRow(cells: [Text('Dart SDK'), Text('^3.14.0'), Text('Uses records and patterns.')]),
        RubberTableRow(
          cells: [Text('Dependencies'), Text('none'), Text('Only the Flutter SDK. Icons are drawn with paths.')],
        ),
      ],
    );
  }
}

class _FirstComponent extends StatelessWidget {
  const _FirstComponent();

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(theme.radius + 4),
        border: Border.all(color: theme.foreground.withValues(alpha: 0.09)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Center(
          child: RubberButton(
            leading: const RubberIcon(RubberIcons.sparkles),
            onPressed: () => RubberSonner.success(context, 'Hello, rubber!'),
            child: const Text('Say hello'),
          ),
        ),
      ),
    );
  }
}
