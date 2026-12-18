import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:rubber_ui/rubber_ui.dart';

import 'highlight.dart';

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

/// A sunken rubber well with highlighted code, a copy button and, for long
/// code, a "Show more" fold.
class CodeBlock extends StatefulWidget {
  const CodeBlock(
    this.code, {
    super.key,
    this.language = 'dart',
    this.title,
    this.collapsedLines = 22,
    this.showCopy = true,
  });

  final String code;

  /// `dart`, `yaml`, `shell` or `text`.
  final String language;

  /// A file name or caption shown above the code.
  final String? title;

  /// Longer code starts folded to this many lines. Null never folds.
  final int? collapsedLines;
  final bool showCopy;

  @override
  State<CodeBlock> createState() => _CodeBlockState();
}

class _CodeBlockState extends State<CodeBlock> {
  bool _expanded = false;
  bool _copied = false;
  Timer? _copiedTimer;

  @override
  void dispose() {
    _copiedTimer?.cancel();
    super.dispose();
  }

  Future<void> _copy() async {
    await copyToClipboard(context, widget.code);
    if (!mounted) return;
    setState(() => _copied = true);
    _copiedTimer?.cancel();
    _copiedTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final style = monoStyle(theme, size: 13);
    final lineHeight = style.fontSize! * style.height!;
    final lines = '\n'.allMatches(widget.code).length + 1;
    final foldAt = widget.collapsedLines;
    final foldable = foldAt != null && lines > foldAt + 4;
    final folded = foldable && !_expanded;
    final palette = CodePalette.of(theme.brightness, theme.foreground);

    // Without a header the copy button sits in a column of its own beside
    // the code, so it never covers a long first line.
    final sideCopy = widget.title == null && widget.showCopy;
    Widget code = Padding(
      padding: EdgeInsets.fromLTRB(20, 16, sideCopy ? 6 : 20, 18),
      child: Text.rich(
        TextSpan(children: highlight(widget.code, palette, language: widget.language)),
        style: style,
        softWrap: false,
      ),
    );
    code = RubberScrollArea(scrollDirection: Axis.horizontal, thickness: 8, child: code);
    if (folded) {
      code = ClipRect(
        child: SizedBox(
          height: foldAt * lineHeight + 16,
          child: OverflowBox(alignment: Alignment.topLeft, maxHeight: double.infinity, child: code),
        ),
      );
    }

    final copyButton = Padding(
      padding: const EdgeInsets.all(6),
      child: RubberTooltip(
        message: _copied ? 'Copied!' : 'Copy code',
        child: RubberButton.icon(
          icon: RubberIcon(_copied ? RubberIcons.check : RubberIcons.copy, size: 16),
          variant: RubberButtonVariant.ghost,
          semanticLabel: 'Copy code',
          onPressed: _copy,
        ),
      ),
    );

    final header = widget.title == null
        ? null
        : Row(
            children: [
              const SizedBox(width: 16),
              RubberIcon(
                widget.language == 'shell' ? RubberIcons.terminal : RubberIcons.file,
                size: 14,
                color: theme.mutedForeground,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  widget.title!,
                  overflow: TextOverflow.ellipsis,
                  style: monoStyle(theme, size: 12, color: theme.mutedForeground),
                ),
              ),
              if (widget.showCopy) copyButton else const SizedBox(height: 44),
            ],
          );

    return RubberBody(
      inset: true,
      interactive: false,
      texture: RubberTexture.none,
      color: theme.surface,
      clipChild: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (header != null) ...[header, Container(height: 1, color: theme.foreground.withValues(alpha: 0.07))],
          if (sideCopy)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: code),
                copyButton,
              ],
            )
          else
            code,
          if (foldable)
            Padding(
              padding: const EdgeInsets.only(bottom: 14, top: 2),
              child: Center(
                child: RubberButton(
                  size: RubberButtonSize.sm,
                  variant: RubberButtonVariant.secondary,
                  pill: true,
                  trailing: RubberIcon(_expanded ? RubberIcons.chevronUp : RubberIcons.chevronDown),
                  onPressed: () => setState(() => _expanded = !_expanded),
                  child: Text(_expanded ? 'Show less' : 'Show all $lines lines'),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
