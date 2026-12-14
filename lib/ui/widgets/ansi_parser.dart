import 'package:flutter/material.dart';
import '../../domain/models.dart';
import '../theme.dart';

List<InlineSpan> buildTerminalSpans(
  List<TerminalLine> lines, {
  required double fontSize,
  required bool showCursor,
}) {
  final spans = <InlineSpan>[];
  for (var i = 0; i < lines.length; i++) {
    final line = lines[i];
    spans.add(_parseAnsiLine(line.text, line.isError, fontSize));
    if (i < lines.length - 1) {
      spans.add(const TextSpan(text: '\n'));
    }
  }
  if (showCursor) {
    spans.add(
      WidgetSpan(
        alignment: PlaceholderAlignment.baseline,
        baseline: TextBaseline.alphabetic,
        child: Container(
          width: 7,
          height: fontSize + 4,
          margin: const EdgeInsets.only(left: 2),
          color: const Color(0xFF7C3AED),
        ),
      ),
    );
  }
  return spans;
}

InlineSpan _parseAnsiLine(String text, bool isError, double fontSize) {
  final spans = <InlineSpan>[];
  final regex = RegExp(r'\x1b\[([\d;]+)m');
  var lastEnd = 0;
  var currentStyle = TextStyle(
    fontFamily: 'monospace',
    fontSize: fontSize,
    height: 1.5,
    fontFeatures: kTabularNums,
    color: isError ? const Color(0xFFF87171) : const Color(0xFFE2E8F0),
  );

  for (final match in regex.allMatches(text)) {
    if (match.start > lastEnd) {
      spans.add(
        TextSpan(
          text: text.substring(lastEnd, match.start),
          style: currentStyle,
        ),
      );
    }
    final codes = match.group(1)!.split(';').map(int.parse).toList();
    currentStyle = _applyAnsiCodes(currentStyle, codes, fontSize);
    lastEnd = match.end;
  }

  if (lastEnd < text.length) {
    spans.add(TextSpan(text: text.substring(lastEnd), style: currentStyle));
  }
  if (spans.isEmpty) {
    return TextSpan(text: text, style: currentStyle);
  }
  return TextSpan(children: spans);
}

TextStyle _applyAnsiCodes(TextStyle base, List<int> codes, double fontSize) {
  Color? color;
  FontWeight? weight;
  var reset = false;

  for (final code in codes) {
    if (code == 0) {
      reset = true;
    } else if (code == 1) {
      weight = FontWeight.w700;
    } else if (code == 2) {
      weight = FontWeight.w300;
    } else if (code >= 30 && code <= 37) {
      color = _ansiColor(code - 30, false);
    } else if (code >= 90 && code <= 97) {
      color = _ansiColor(code - 90, true);
    }
  }

  if (reset) {
    return TextStyle(
      fontFamily: 'monospace',
      fontSize: fontSize,
      height: 1.5,
      fontFeatures: kTabularNums,
      color: const Color(0xFFE2E8F0),
    );
  }
  return base.copyWith(
    color: color ?? base.color,
    fontWeight: weight ?? base.fontWeight,
  );
}

Color _ansiColor(int index, bool bright) {
  const normal = <Color>[
    Color(0xFF334155),
    Color(0xFFF87171),
    Color(0xFF34D399),
    Color(0xFFFBBF24),
    Color(0xFF60A5FA),
    Color(0xFFC084FC),
    Color(0xFF38BDF8),
    Color(0xFFE2E8F0),
  ];
  const brightColors = <Color>[
    Color(0xFF94A3B8),
    Color(0xFFFCA5A5),
    Color(0xFF6EE7B7),
    Color(0xFFFDE68A),
    Color(0xFF93C5FD),
    Color(0xFFD8B4FE),
    Color(0xFF7DD3FC),
    Color(0xFFFFFFFF),
  ];
  return bright ? brightColors[index] : normal[index];
}
