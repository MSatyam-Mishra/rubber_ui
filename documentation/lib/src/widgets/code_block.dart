import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:rubber_ui/rubber_ui.dart';

/// Font for code everywhere on the site (bundled, see assets/fonts).
const String monoFamily = 'Roboto Mono';
const List<String> monoFallback = ['Cascadia Mono', 'Menlo', 'Consolas', 'monospace'];

TextStyle monoStyle(RubberThemeData theme, {double size = 13, Color? color, FontWeight? weight}) => TextStyle(
  fontFamily: monoFamily,
  fontFamilyFallback: monoFallback,
  fontSize: size,
  height: 1.6,
  color: color ?? theme.foreground,
  fontWeight: weight,
);

/// Copies [text] and pops a toast.
Future<void> copyToClipboard(BuildContext context, String text, {String message = 'Copied to clipboard'}) async {
  await Clipboard.setData(ClipboardData(text: text));
  if (!context.mounted) return;
  RubberSonner.success(context, message, duration: const Duration(milliseconds: 1600));
}

/// The site's code block: a [RubberCodeBlock] set in the bundled mono font,
/// popping a toast when copied. It wears the theme picked in the top bar.
class CodeBlock extends StatelessWidget {
  const CodeBlock(
    this.code, {
    super.key,
    this.language = 'dart',
    this.title,
    this.collapsedLines = 22,
    this.showCopy = true,
    this.lineNumbers = false,
  });

  final String code;

  /// `dart`, `yaml`, `json`, `shell` or `text`.
  final String language;

  /// A file name or caption shown above the code.
  final String? title;

  /// Longer code starts folded to this many lines. Null never folds.
  final int? collapsedLines;
  final bool showCopy;
  final bool lineNumbers;

  static RubberCodeLanguage languageOf(String name) => switch (name) {
    'dart' => RubberCodeLanguage.dart,
    'yaml' || 'yml' => RubberCodeLanguage.yaml,
    'json' => RubberCodeLanguage.json,
    'shell' || 'sh' || 'bash' || 'powershell' => RubberCodeLanguage.shell,
    _ => RubberCodeLanguage.plain,
  };

  @override
  Widget build(BuildContext context) {
    return RubberCodeBlock(
      code,
      language: languageOf(language),
      title: title,
      collapsedLines: collapsedLines,
      copyable: showCopy,
      lineNumbers: lineNumbers,
      style: const TextStyle(fontFamily: monoFamily, fontFamilyFallback: monoFallback, fontSize: 13, height: 1.6),
      onCopied: () =>
          RubberSonner.success(context, 'Copied to clipboard', duration: const Duration(milliseconds: 1600)),
    );
  }
}
