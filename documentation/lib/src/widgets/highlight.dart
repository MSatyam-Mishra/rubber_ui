import 'package:flutter/widgets.dart';

/// Colors for syntax highlighting.
@immutable
class CodePalette {
  const CodePalette({
    required this.plain,
    required this.keyword,
    required this.type,
    required this.string,
    required this.number,
    required this.comment,
    required this.annotation,
    required this.punctuation,
  });

  final Color plain, keyword, type, string, number, comment, annotation, punctuation;

  static CodePalette of(Brightness brightness, Color foreground) => brightness == Brightness.dark
      ? CodePalette(
          plain: foreground,
          keyword: const Color(0xFFC9B2FF),
          type: const Color(0xFF8FD0FF),
          string: const Color(0xFF86E6C4),
          number: const Color(0xFFFFC98A),
          comment: const Color(0xFF8A86A8),
          annotation: const Color(0xFFF5A8F0),
          punctuation: foreground.withValues(alpha: 0.7),
        )
      : CodePalette(
          plain: foreground,
          keyword: const Color(0xFF7438D8),
          type: const Color(0xFF1F63D6),
          string: const Color(0xFF0D7A62),
          number: const Color(0xFFB2560B),
          comment: const Color(0xFF8A8AA3),
          annotation: const Color(0xFFB5249E),
          punctuation: foreground.withValues(alpha: 0.65),
        );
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
  [r"r?'''[\s\S]*?'''", r'r?"""[\s\S]*?"""', r"r?'(?:[^'\\\n]|\\.)*'", r'r?"(?:[^"\\\n]|\\.)*"'].join('|'),
);
final RegExp _number = RegExp(r'0x[0-9a-fA-F]+|\d+(?:\.\d+)?(?:e[+-]?\d+)?');
final RegExp _word = RegExp(r'[A-Za-z_$][A-Za-z0-9_$]*');
final RegExp _annotation = RegExp(r'@[A-Za-z_]\w*');
final RegExp _space = RegExp(r'\s+');
final RegExp _typeName = RegExp(r'^_?[A-Z]');

/// Splits [code] into colored spans. [language] is `dart`, `yaml` or
/// anything else (plain).
List<TextSpan> highlight(String code, CodePalette p, {String language = 'dart'}) {
  return switch (language) {
    'dart' => _dart(code, p),
    'yaml' => _yaml(code, p),
    'shell' => _shell(code, p),
    _ => [
      TextSpan(
        text: code,
        style: TextStyle(color: p.plain),
      ),
    ],
  };
}

List<TextSpan> _dart(String code, CodePalette p) {
  // Runs of text with one style; neighbours with the same style are merged.
  final runs = <(StringBuffer, TextStyle)>[];
  void push(String text, TextStyle style) {
    if (runs.isNotEmpty && runs.last.$2 == style) {
      runs.last.$1.write(text);
    } else {
      runs.add((StringBuffer(text), style));
    }
  }

  final plain = TextStyle(color: p.plain);
  final keyword = TextStyle(color: p.keyword);
  final type = TextStyle(color: p.type);
  final string = TextStyle(color: p.string);
  final number = TextStyle(color: p.number);
  final annotation = TextStyle(color: p.annotation);
  final punctuation = TextStyle(color: p.punctuation);
  final comment = TextStyle(color: p.comment, fontStyle: FontStyle.italic);

  var i = 0;
  while (i < code.length) {
    Match? m;
    if ((m = _space.matchAsPrefix(code, i)) != null) {
      // Whitespace joins whatever came before it.
      if (runs.isEmpty) {
        push(m![0]!, plain);
      } else {
        runs.last.$1.write(m![0]!);
      }
    } else if ((m = _comment.matchAsPrefix(code, i)) != null) {
      push(m![0]!, comment);
    } else if ((m = _string.matchAsPrefix(code, i)) != null) {
      push(m![0]!, string);
    } else if ((m = _annotation.matchAsPrefix(code, i)) != null) {
      push(m![0]!, annotation);
    } else if ((m = _number.matchAsPrefix(code, i)) != null) {
      push(m![0]!, number);
    } else if ((m = _word.matchAsPrefix(code, i)) != null) {
      final w = m![0]!;
      push(w, _dartKeywords.contains(w) ? keyword : (_typeName.hasMatch(w) ? type : plain));
    } else {
      push(code[i], punctuation);
      i++;
      continue;
    }
    i = m.end;
  }
  return [for (final (text, style) in runs) TextSpan(text: text.toString(), style: style)];
}

List<TextSpan> _yaml(String code, CodePalette p) {
  final spans = <TextSpan>[];
  final lines = code.split('\n');
  for (var n = 0; n < lines.length; n++) {
    final line = lines[n];
    final hash = line.indexOf('#');
    final body = hash >= 0 ? line.substring(0, hash) : line;
    final comment = hash >= 0 ? line.substring(hash) : '';
    final key = RegExp(r'^(\s*-?\s*)([\w.-]+)(:)').firstMatch(body);
    if (key != null) {
      spans.add(
        TextSpan(
          text: key[1],
          style: TextStyle(color: p.punctuation),
        ),
      );
      spans.add(
        TextSpan(
          text: key[2],
          style: TextStyle(color: p.keyword),
        ),
      );
      spans.add(
        TextSpan(
          text: key[3],
          style: TextStyle(color: p.punctuation),
        ),
      );
      spans.add(
        TextSpan(
          text: body.substring(key.end),
          style: TextStyle(color: p.string),
        ),
      );
    } else {
      spans.add(
        TextSpan(
          text: body,
          style: TextStyle(color: p.plain),
        ),
      );
    }
    if (comment.isNotEmpty) {
      spans.add(
        TextSpan(
          text: comment,
          style: TextStyle(color: p.comment, fontStyle: FontStyle.italic),
        ),
      );
    }
    if (n < lines.length - 1) spans.add(const TextSpan(text: '\n'));
  }
  return spans;
}

List<TextSpan> _shell(String code, CodePalette p) {
  final spans = <TextSpan>[];
  final lines = code.split('\n');
  for (var n = 0; n < lines.length; n++) {
    final line = lines[n];
    final parts = line.split(' ');
    if (line.trimLeft().startsWith('#')) {
      spans.add(
        TextSpan(
          text: line,
          style: TextStyle(color: p.comment, fontStyle: FontStyle.italic),
        ),
      );
    } else {
      for (var k = 0; k < parts.length; k++) {
        final color = k == 0 ? p.keyword : (parts[k].startsWith('-') ? p.annotation : p.plain);
        spans.add(
          TextSpan(
            text: k == 0 ? parts[k] : ' ${parts[k]}',
            style: TextStyle(color: color),
          ),
        );
      }
    }
    if (n < lines.length - 1) spans.add(const TextSpan(text: '\n'));
  }
  return spans;
}
