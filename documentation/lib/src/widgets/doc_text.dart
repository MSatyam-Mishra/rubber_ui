import 'package:flutter/widgets.dart';
import 'package:rubber_ui/rubber_ui.dart';

import 'code_block.dart';

/// Renders doc-comment style text: paragraphs (blank-line separated),
/// `- ` bullet lists, ``` fenced code, `inline code`, [References] and
/// **bold**.
class DocText extends StatelessWidget {
  const DocText(this.text, {super.key, this.style, this.compact = false});

  final String text;
  final TextStyle? style;

  /// Tighter spacing, for table cells.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final base = style ?? theme.typography.body.copyWith(height: 1.65, fontSize: 15);
    final blocks = <Widget>[];
    final lines = text.split('\n');
    var i = 0;
    final para = <String>[];

    void flushParagraph() {
      if (para.isEmpty) return;
      blocks.add(Text.rich(TextSpan(children: inlineSpans(context, para.join(' '), base)), style: base));
      para.clear();
    }

    while (i < lines.length) {
      final line = lines[i];
      final trimmed = line.trim();
      if (trimmed.startsWith('```')) {
        flushParagraph();
        final lang = trimmed.substring(3).trim();
        final code = <String>[];
        i++;
        while (i < lines.length && !lines[i].trim().startsWith('```')) {
          code.add(lines[i]);
          i++;
        }
        i++;
        blocks.add(CodeBlock(code.join('\n'), language: lang.isEmpty ? 'dart' : lang, collapsedLines: null));
        continue;
      }
      if (trimmed.startsWith('- ') || trimmed.startsWith('* ')) {
        flushParagraph();
        final item = StringBuffer(trimmed.substring(2));
        i++;
        while (i < lines.length &&
            lines[i].startsWith('  ') &&
            !lines[i].trim().startsWith('- ') &&
            lines[i].trim().isNotEmpty) {
          item.write(' ${lines[i].trim()}');
          i++;
        }
        blocks.add(
          Padding(
            padding: EdgeInsets.only(left: compact ? 2 : 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: EdgeInsets.only(top: (base.fontSize ?? 15) * 0.62, right: 10),
                  child: Container(
                    width: 5,
                    height: 5,
                    decoration: BoxDecoration(color: theme.primary.base, shape: BoxShape.circle),
                  ),
                ),
                Expanded(
                  child: Text.rich(TextSpan(children: inlineSpans(context, item.toString(), base)), style: base),
                ),
              ],
            ),
          ),
        );
        continue;
      }
      if (trimmed.isEmpty) {
        flushParagraph();
      } else {
        para.add(trimmed);
      }
      i++;
    }
    flushParagraph();
    if (blocks.length == 1) return blocks.single;
    final gap = compact ? 6.0 : 12.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var k = 0; k < blocks.length; k++) ...[if (k > 0) SizedBox(height: gap), blocks[k]],
      ],
    );
  }
}

final RegExp _inline = RegExp(r'`([^`]+)`|\[([A-Za-z_][\w.<>]*)\]|\*\*([^*]+)\*\*');

/// Inline markup of one paragraph as spans.
List<InlineSpan> inlineSpans(BuildContext context, String text, TextStyle base) {
  final theme = RubberTheme.of(context);
  final spans = <InlineSpan>[];
  var last = 0;
  final codeSize = (base.fontSize ?? 15) * 0.88;
  for (final m in _inline.allMatches(text)) {
    if (m.start > last) spans.add(TextSpan(text: text.substring(last, m.start)));
    if (m[1] != null) {
      spans.add(
        RubberInlineCode.span(
          m[1]!,
          style: TextStyle(fontFamily: monoFamily, fontFamilyFallback: monoFallback, fontSize: codeSize),
        ),
      );
    } else if (m[2] != null) {
      spans.add(
        TextSpan(
          text: m[2],
          style: TextStyle(
            fontFamily: monoFamily,
            fontFamilyFallback: monoFallback,
            fontSize: codeSize,
            color: theme.focusRing,
            fontWeight: FontWeight.w500,
          ),
        ),
      );
    } else {
      spans.add(
        TextSpan(
          text: m[3],
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      );
    }
    last = m.end;
  }
  if (last < text.length) spans.add(TextSpan(text: text.substring(last)));
  return spans;
}

/// A paragraph of prose with inline markup.
class Prose extends StatelessWidget {
  const Prose(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: DocText(text, style: theme.typography.body.copyWith(fontSize: 15.5, height: 1.7)),
    );
  }
}
