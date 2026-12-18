import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../foundation/rubber_body.dart';
import '../foundation/rubber_color.dart';
import '../foundation/rubber_icons.dart';
import '../foundation/rubber_surface.dart';
import '../foundation/rubber_theme.dart';
import 'badge.dart';
import 'button.dart';
import 'scroll_area.dart';

/// Languages [RubberCodeBlock] can highlight.
enum RubberCodeLanguage {
  dart('dart'),
  yaml('yaml'),
  json('json'),
  shell('shell'),

  /// No highlighting.
  plain('text');

  const RubberCodeLanguage(this.label);

  /// The short name shown in a code block's header.
  final String label;
}

/// Monospace font stack of [RubberCodeBlock] (the same one as
/// `RubberInlineCode`). On the web, bundle a font and pass it as `style`.
const TextStyle _monoStyle = TextStyle(
  fontFamily: 'Consolas',
  fontFamilyFallback: [
    'Cascadia Mono',
    'Menlo',
    'SF Mono',
    'Roboto Mono',
    'Courier New',
    'monospace',
  ],
  fontSize: 13,
  height: 1.6,
);

/// Colors of highlighted code.
///
/// [RubberCodePalette.of] derives them from the theme: keywords and types
/// take the hues of the primary gradient, so code re-colors with the color
/// scheme, and every color is stepped until it reads against the block.
@immutable
class RubberCodePalette {
  const RubberCodePalette({
    required this.plain,
    required this.keyword,
    required this.type,
    required this.string,
    required this.number,
    required this.comment,
    required this.annotation,
    required this.punctuation,
  });

  /// A palette for code on [background] (by default the theme's surface).
  factory RubberCodePalette.of(RubberThemeData theme, {Color? background}) {
    final page = background ?? theme.surface.base;
    final dark = page.computeLuminance() < 0.18;
    final stops = [for (final c in theme.primary.colors) HSLColor.fromColor(c)]
      ..sort((a, b) => b.saturation.compareTo(a.saturation));
    // A grey scheme borrows a violet so keywords still stand out.
    final keywordHue = stops.first.saturation < 0.18 ? 262.0 : stops.first.hue;
    // The second voice: the stop whose hue is furthest from the first; a
    // one-hue gradient takes a neighbouring hue instead.
    HSLColor? far;
    for (final s in stops.where((s) => s.saturation >= 0.18)) {
      if (far == null ||
          _hueDistance(s.hue, keywordHue) > _hueDistance(far.hue, keywordHue)) {
        far = s;
      }
    }
    final typeHue = far != null && _hueDistance(far.hue, keywordHue) >= 35
        ? far.hue
        : (keywordHue + 300) % 360;
    // Strings and numbers keep their own hues, away from the scheme's.
    double awayFrom(List<double> candidates, List<double> taken) {
      double best = candidates.first, bestGap = -1;
      for (final c in candidates) {
        final gap = taken
            .map((t) => _hueDistance(c, t))
            .reduce((a, b) => a < b ? a : b);
        if (gap > bestGap) (best, bestGap) = (c, gap);
      }
      return best;
    }

    final stringHue = awayFrom([150, 45, 185], [keywordHue, typeHue]);
    final numberHue = awayFrom(
      [28, 330, 95, 200],
      [keywordHue, typeHue, stringHue],
    );
    Color voice(double hue, double saturation) => _readable(
      HSLColor.fromAHSL(1, hue % 360, saturation, dark ? 0.76 : 0.4).toColor(),
      page,
      4.6,
    );
    return RubberCodePalette(
      plain: _readable(theme.foreground, page, 7),
      keyword: voice(keywordHue, 0.78),
      type: voice(typeHue, 0.72),
      string: voice(stringHue, 0.55),
      number: voice(numberHue, 0.75),
      comment: _readable(theme.mutedForeground, page, 4),
      annotation: voice(keywordHue - 40, 0.7),
      punctuation: _readable(
        theme.foreground.withValues(alpha: 1),
        page,
        4.5,
      ).withValues(alpha: 0.72),
    );
  }

  final Color plain,
      keyword,
      type,
      string,
      number,
      comment,
      annotation,
      punctuation;

  /// [code] split into colored spans.
  List<TextSpan> highlight(String code, RubberCodeLanguage language) =>
      switch (language) {
        RubberCodeLanguage.dart => _dart(code),
        RubberCodeLanguage.yaml => _yaml(code),
        RubberCodeLanguage.json => _json(code),
        RubberCodeLanguage.shell => _shell(code),
        RubberCodeLanguage.plain => [
          TextSpan(
            text: code,
            style: TextStyle(color: plain),
          ),
        ],
      };

  List<TextSpan> _dart(String code) {
    final out = _Runs();
    final styles = (
      plain: TextStyle(color: plain),
      keyword: TextStyle(color: keyword, fontWeight: FontWeight.w600),
      type: TextStyle(color: type),
      string: TextStyle(color: string),
      number: TextStyle(color: number),
      annotation: TextStyle(color: annotation),
      punctuation: TextStyle(color: punctuation),
      comment: TextStyle(color: comment, fontStyle: FontStyle.italic),
    );
    var i = 0;
    while (i < code.length) {
      Match? m;
      if ((m = _space.matchAsPrefix(code, i)) != null) {
        out.space(m![0]!, styles.plain);
      } else if ((m = _comment.matchAsPrefix(code, i)) != null) {
        out.add(m![0]!, styles.comment);
      } else if ((m = _string.matchAsPrefix(code, i)) != null) {
        out.add(m![0]!, styles.string);
      } else if ((m = _annotation.matchAsPrefix(code, i)) != null) {
        out.add(m![0]!, styles.annotation);
      } else if ((m = _number.matchAsPrefix(code, i)) != null) {
        out.add(m![0]!, styles.number);
      } else if ((m = _word.matchAsPrefix(code, i)) != null) {
        final w = m![0]!;
        out.add(
          w,
          _dartKeywords.contains(w)
              ? styles.keyword
              : (_typeName.hasMatch(w) ? styles.type : styles.plain),
        );
      } else {
        out.add(code[i], styles.punctuation);
        i++;
        continue;
      }
      i = m.end;
    }
    return out.spans;
  }

  List<TextSpan> _json(String code) {
    final out = _Runs();
    var i = 0;
    while (i < code.length) {
      Match? m;
      if ((m = _space.matchAsPrefix(code, i)) != null) {
        out.space(m![0]!, TextStyle(color: plain));
      } else if ((m = _jsonString.matchAsPrefix(code, i)) != null) {
        // A string followed by a colon is a key.
        final isKey = _colon.matchAsPrefix(code, m!.end) != null;
        out.add(m[0]!, TextStyle(color: isKey ? keyword : string));
      } else if ((m = _number.matchAsPrefix(code, i)) != null) {
        out.add(m![0]!, TextStyle(color: number));
      } else if ((m = _jsonLiteral.matchAsPrefix(code, i)) != null) {
        out.add(m![0]!, TextStyle(color: type));
      } else {
        out.add(code[i], TextStyle(color: punctuation));
        i++;
        continue;
      }
      i = m.end;
    }
    return out.spans;
  }

  List<TextSpan> _yaml(String code) {
    final out = _Runs();
    final lines = code.split('\n');
    for (var n = 0; n < lines.length; n++) {
      final line = lines[n];
      final hash = line.indexOf(RegExp(r'(^|\s)#'));
      final body = hash >= 0 ? line.substring(0, hash) : line;
      final note = hash >= 0 ? line.substring(hash) : '';
      final key = RegExp(r'^(\s*-?\s*)([\w.-]+)(:)').firstMatch(body);
      if (key != null) {
        out.add(key[1]!, TextStyle(color: punctuation));
        out.add(key[2]!, TextStyle(color: keyword));
        out.add(key[3]!, TextStyle(color: punctuation));
        final value = body.substring(key.end);
        final isNumber = RegExp(r'^\s*[\d.^~<>=]+\s*$').hasMatch(value);
        out.add(value, TextStyle(color: isNumber ? number : string));
      } else {
        out.add(body, TextStyle(color: plain));
      }
      if (note.isNotEmpty) {
        out.add(note, TextStyle(color: comment, fontStyle: FontStyle.italic));
      }
      if (n < lines.length - 1) out.add('\n', TextStyle(color: plain));
    }
    return out.spans;
  }

  List<TextSpan> _shell(String code) {
    final out = _Runs();
    final lines = code.split('\n');
    for (var n = 0; n < lines.length; n++) {
      final line = lines[n];
      if (line.trimLeft().startsWith('#')) {
        out.add(line, TextStyle(color: comment, fontStyle: FontStyle.italic));
      } else {
        final parts = line.split(' ');
        var command = true;
        for (var k = 0; k < parts.length; k++) {
          final p = parts[k];
          final color = p.isEmpty
              ? plain
              : command
              ? keyword
              : (p.startsWith('-')
                    ? annotation
                    : (RegExp(r'''^["']''').hasMatch(p) ? string : plain));
          if (p.isNotEmpty && command) command = false;
          if (p == '&&' || p == '|' || p == ';') command = true;
          out.add(k == 0 ? p : ' $p', TextStyle(color: color));
        }
      }
      if (n < lines.length - 1) out.add('\n', TextStyle(color: plain));
    }
    return out.spans;
  }

  @override
  bool operator ==(Object other) =>
      other is RubberCodePalette &&
      other.plain == plain &&
      other.keyword == keyword &&
      other.type == type &&
      other.string == string &&
      other.number == number &&
      other.comment == comment &&
      other.annotation == annotation &&
      other.punctuation == punctuation;

  @override
  int get hashCode => Object.hash(
    plain,
    keyword,
    type,
    string,
    number,
    comment,
    annotation,
    punctuation,
  );
}

/// A block of highlighted code, set in a sunken piece of rubber that wears
/// the theme: its texture, finish and color scheme (keywords and types take
/// the primary gradient's hues).
///
/// ```dart
/// RubberCodeBlock(
///   "RubberButton(onPressed: save, child: Text('Save'))",
///   title: 'main.dart',
///   lineNumbers: true,
/// )
/// ```
///
/// Long code folds behind a "Show all N lines" button ([collapsedLines]),
/// wide code scrolls sideways, and the copy button puts the code on the
/// clipboard.
class RubberCodeBlock extends StatefulWidget {
  const RubberCodeBlock(
    this.code, {
    super.key,
    this.language = RubberCodeLanguage.dart,
    this.title,
    this.lineNumbers = false,
    this.highlightedLines = const {},
    this.copyable = true,
    this.onCopied,
    this.collapsedLines,
    this.color,
    this.texture,
    this.finish,
    this.palette,
    this.style,
  });

  /// The source to show. Trailing newlines are ignored.
  final String code;

  final RubberCodeLanguage language;

  /// A file name or caption in a header above the code, next to the
  /// language. Without one the copy button floats at the top right.
  final String? title;

  /// Numbers every line in a gutter on the left.
  final bool lineNumbers;

  /// Lines to emphasize, counted from 1.
  final Set<int> highlightedLines;

  /// Shows a button that copies [code] to the clipboard.
  final bool copyable;

  /// Called after the code was copied (to show a toast, say).
  final VoidCallback? onCopied;

  /// Code longer than this many lines starts folded, with a button to
  /// unfold it. Null never folds.
  final int? collapsedLines;

  /// The rubber of the block. Defaults to the theme's surface.
  final RubberColor? color;

  /// Pattern inside the rubber. Defaults to the theme's.
  final RubberTexture? texture;

  /// Shine of the rubber. Defaults to the theme's.
  final RubberFinish? finish;

  /// Syntax colors. Defaults to [RubberCodePalette.of] the theme.
  final RubberCodePalette? palette;

  /// Merged into the monospace text style (font, size, line height).
  final TextStyle? style;

  @override
  State<RubberCodeBlock> createState() => _RubberCodeBlockState();
}

class _RubberCodeBlockState extends State<RubberCodeBlock> {
  static const double _padTop = 16, _padBottom = 18;

  bool _expanded = false;
  bool _copied = false;
  Timer? _copiedTimer;

  String get _code => widget.code.replaceAll(RegExp(r'\s+$'), '');

  @override
  void dispose() {
    _copiedTimer?.cancel();
    super.dispose();
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: _code));
    if (!mounted) return;
    setState(() => _copied = true);
    widget.onCopied?.call();
    _copiedTimer?.cancel();
    _copiedTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final rubber = theme.resolve(widget.color ?? theme.surface);
    final palette =
        widget.palette ?? RubberCodePalette.of(theme, background: rubber.base);
    final style = _monoStyle.copyWith(color: palette.plain).merge(widget.style);
    final lineHeight = style.fontSize! * (style.height ?? 1.6);
    final strut = StrutStyle.fromTextStyle(style, forceStrutHeight: true);
    final code = _code;
    final lines = '\n'.allMatches(code).length + 1;
    final foldAt = widget.collapsedLines;
    final foldable = foldAt != null && lines > foldAt + 3;
    final folded = foldable && !_expanded;
    final hasHeader = widget.title != null;
    final sideCopy = widget.copyable && !hasHeader;

    final copyButton = Padding(
      padding: const EdgeInsets.all(6),
      child: RubberButton.icon(
        icon: RubberIcon(
          _copied ? RubberIcons.check : RubberIcons.copy,
          size: 16,
        ),
        variant: RubberButtonVariant.ghost,
        semanticLabel: _copied ? 'Copied' : 'Copy code',
        tooltip: _copied ? 'Copied!' : 'Copy code',
        onPressed: _copy,
      ),
    );

    Widget body = RubberScrollArea(
      scrollDirection: Axis.horizontal,
      thickness: 8,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          widget.lineNumbers ? 14 : 20,
          _padTop,
          sideCopy ? 6 : 20,
          _padBottom,
        ),
        child: Text.rich(
          TextSpan(children: palette.highlight(code, widget.language)),
          style: style,
          strutStyle: strut,
          softWrap: false,
        ),
      ),
    );
    body = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.lineNumbers)
          Container(
            padding: const EdgeInsets.fromLTRB(14, _padTop, 12, _padBottom),
            decoration: BoxDecoration(
              border: Border(
                right: BorderSide(color: palette.plain.withValues(alpha: 0.1)),
              ),
            ),
            child: Text(
              [for (var n = 1; n <= lines; n++) '$n'].join('\n'),
              textAlign: TextAlign.right,
              style: style.copyWith(
                color: palette.comment.withValues(alpha: 0.8),
              ),
              strutStyle: strut,
            ),
          ),
        Expanded(child: body),
        if (sideCopy) copyButton,
      ],
    );
    if (widget.highlightedLines.isNotEmpty) {
      body = CustomPaint(
        painter: _LineHighlightPainter(
          lines: widget.highlightedLines,
          top: _padTop,
          lineHeight: lineHeight,
          color: theme.primary.colors.first,
          dark: theme.glow,
        ),
        child: body,
      );
    }
    if (folded) {
      body = ClipRect(
        child: SizedBox(
          height: _padTop + foldAt * lineHeight + 4,
          child: OverflowBox(
            alignment: Alignment.topLeft,
            maxHeight: double.infinity,
            child: body,
          ),
        ),
      );
    }

    return Semantics(
      container: true,
      label: widget.title == null ? 'Code' : 'Code: ${widget.title}',
      child: RubberBody(
        inset: true,
        interactive: false,
        clipChild: true,
        color: rubber,
        texture: widget.texture,
        finish: widget.finish,
        elevation: 0.6,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (hasHeader) ...[
              Padding(
                padding: const EdgeInsets.only(left: 16),
                child: Row(
                  children: [
                    RubberIcon(
                      widget.language == RubberCodeLanguage.shell
                          ? RubberIcons.terminal
                          : RubberIcons.file,
                      size: 14,
                      color: palette.comment,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        widget.title!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: style.copyWith(
                          fontSize: (style.fontSize ?? 13) - 1,
                          color: palette.comment,
                          height: 1.2,
                        ),
                      ),
                    ),
                    if (widget.language != RubberCodeLanguage.plain) ...[
                      const SizedBox(width: 8),
                      RubberBadge(
                        variant: RubberBadgeVariant.primary,
                        child: Text(
                          widget.language.label,
                          style: const TextStyle(fontSize: 11),
                        ),
                      ),
                    ],
                    if (widget.copyable)
                      copyButton
                    else
                      const SizedBox(width: 12, height: 44),
                  ],
                ),
              ),
              Container(
                height: 1,
                color: palette.plain.withValues(alpha: 0.08),
              ),
            ],
            body,
            if (foldable)
              Padding(
                padding: const EdgeInsets.only(bottom: 14, top: 2),
                child: Center(
                  child: RubberButton(
                    size: RubberButtonSize.sm,
                    variant: RubberButtonVariant.secondary,
                    pill: true,
                    trailing: RubberIcon(
                      _expanded
                          ? RubberIcons.chevronUp
                          : RubberIcons.chevronDown,
                    ),
                    onPressed: () => setState(() => _expanded = !_expanded),
                    child: Text(
                      _expanded ? 'Show less' : 'Show all $lines lines',
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// A tinted band behind each highlighted line, with an accent bar.
class _LineHighlightPainter extends CustomPainter {
  _LineHighlightPainter({
    required this.lines,
    required this.top,
    required this.lineHeight,
    required this.color,
    required this.dark,
  });

  final Set<int> lines;
  final double top;
  final double lineHeight;
  final Color color;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final band = Paint()..color = color.withValues(alpha: dark ? 0.16 : 0.13);
    final bar = Paint()..color = color.withValues(alpha: 0.9);
    for (final n in lines) {
      if (n < 1) continue;
      final y = top + (n - 1) * lineHeight;
      if (y > size.height) continue;
      canvas.drawRect(Rect.fromLTWH(0, y, size.width, lineHeight), band);
      canvas.drawRect(Rect.fromLTWH(0, y, 3, lineHeight), bar);
    }
  }

  @override
  bool shouldRepaint(_LineHighlightPainter old) =>
      old.lineHeight != lineHeight ||
      old.color != color ||
      old.dark != dark ||
      !_sameSet(old.lines, lines);

  static bool _sameSet(Set<int> a, Set<int> b) =>
      a.length == b.length && a.containsAll(b);
}

/// Accumulates runs of text that share a style; whitespace joins the run
/// before it.
class _Runs {
  final List<(StringBuffer, TextStyle)> _runs = [];

  void add(String text, TextStyle style) {
    if (text.isEmpty) return;
    if (_runs.isNotEmpty && _runs.last.$2 == style) {
      _runs.last.$1.write(text);
    } else {
      _runs.add((StringBuffer(text), style));
    }
  }

  void space(String text, TextStyle fallback) =>
      _runs.isEmpty ? add(text, fallback) : _runs.last.$1.write(text);

  List<TextSpan> get spans => [
    for (final (text, style) in _runs)
      TextSpan(text: text.toString(), style: style),
  ];
}

double _hueDistance(double a, double b) {
  final d = (a - b).abs() % 360;
  return d > 180 ? 360 - d : d;
}

/// [ink] stepped darker (on a light [page]) or lighter (on a dark one) until
/// their contrast reaches [ratio].
Color _readable(Color ink, Color page, double ratio) {
  double contrast(Color a, Color b) {
    final la = a.computeLuminance(), lb = b.computeLuminance();
    return (la > lb ? la + 0.05 : lb + 0.05) /
        (la > lb ? lb + 0.05 : la + 0.05);
  }

  final lighten = page.computeLuminance() < 0.18;
  var hsl = HSLColor.fromColor(ink.withValues(alpha: 1));
  for (var i = 0; i < 60 && contrast(hsl.toColor(), page) < ratio; i++) {
    final l = (hsl.lightness + (lighten ? 0.015 : -0.015)).clamp(0.0, 1.0);
    if (l == hsl.lightness) break;
    hsl = hsl.withLightness(l);
  }
  return hsl.toColor();
}

const Set<String> _dartKeywords = {
  'abstract',
  'as',
  'assert',
  'async',
  'await',
  'base',
  'break',
  'case',
  'catch',
  'class',
  'const',
  'continue',
  'covariant',
  'default',
  'deferred',
  'do',
  'dynamic',
  'else',
  'enum',
  'export',
  'extends',
  'extension',
  'external',
  'factory',
  'false',
  'final',
  'finally',
  'for',
  'Function',
  'get',
  'hide',
  'if',
  'implements',
  'import',
  'in',
  'interface',
  'is',
  'late',
  'library',
  'mixin',
  'new',
  'null',
  'on',
  'operator',
  'part',
  'required',
  'rethrow',
  'return',
  'sealed',
  'set',
  'show',
  'static',
  'super',
  'switch',
  'sync',
  'this',
  'throw',
  'true',
  'try',
  'typedef',
  'var',
  'void',
  'when',
  'while',
  'with',
  'yield',
};

final RegExp _comment = RegExp(r'//[^\n]*|/\*[\s\S]*?\*/');
final RegExp _string = RegExp(
  [
    r"r?'''[\s\S]*?'''",
    r'r?"""[\s\S]*?"""',
    r"r?'(?:[^'\\\n]|\\.)*'",
    r'r?"(?:[^"\\\n]|\\.)*"',
  ].join('|'),
);
final RegExp _jsonString = RegExp(r'"(?:[^"\\\n]|\\.)*"');
final RegExp _jsonLiteral = RegExp(r'true|false|null');
final RegExp _colon = RegExp(r'\s*:');
final RegExp _number = RegExp(
  r'0x[0-9a-fA-F]+|-?\d+(?:\.\d+)?(?:[eE][+-]?\d+)?',
);
final RegExp _word = RegExp(r'[A-Za-z_$][A-Za-z0-9_$]*');
final RegExp _annotation = RegExp(r'@[A-Za-z_]\w*');
final RegExp _space = RegExp(r'\s+');
final RegExp _typeName = RegExp(r'^_?[A-Z]');
