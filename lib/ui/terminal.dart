/// Interactive terminal session buffer widget for pc_mobile_ssh_console.
/// Renders ANSI escape sequences and handles terminal input/output.

import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:pc_mobile_ssh_console/domain/models.dart';
import 'package:pc_mobile_ssh_console/ports/ports.dart';

/// Terminal buffer that stores character cells with ANSI styling.
class TerminalBuffer {
  static const int _defaultCols = 80;
  static const int _defaultRows = 24;
  static const int _maxHistory = 10000;

  final int cols;
  final int rows;
  final List<List<TerminalCell>> _grid;
  final List<List<TerminalCell>> _history;
  int _cursorRow = 0;
  int _cursorCol = 0;
  TerminalAttributes _currentAttrs = TerminalAttributes();

  TerminalBuffer({this.cols = _defaultCols, this.rows = _defaultRows})
    : _grid = List.generate(rows, (_) => List.generate(cols, (_) => TerminalCell())),
      _history = [];

  /// Get the visible grid (including scrolled history)
  List<List<TerminalCell>> get grid => List.unmodifiable(_grid);

  /// Get current cursor position
  TerminalPosition get cursor => TerminalPosition(_cursorRow, _cursorCol);

  /// Current attributes for new cells
  TerminalAttributes get currentAttributes => _currentAttrs;

  /// Write text to the buffer, processing ANSI escape sequences
  void write(String text) {
    final parser = AnsiParser(onPrint: _handlePrint, onControl: _handleControl);
    parser.parse(text);
  }

  /// Write raw bytes to the buffer
  void writeBytes(List<int> bytes) {
    write(String.fromCharCodes(bytes));
  }

  /// Resize the terminal buffer
  void resize(int newCols, int newRows) {
    // Preserve content by copying to new grid
    final newGrid = List.generate(newRows, (_) => List.generate(newCols, (_) => TerminalCell()));
    final copyRows = rows < newRows ? rows : newRows;
    final copyCols = cols < newCols ? cols : newCols;
    for (int r = 0; r < copyRows; r++) {
      for (int c = 0; c < copyCols; c++) {
        newGrid[r][c] = _grid[r][c];
      }
    }
    // Note: In Dart, we can't reassign final fields, so we clear and repopulate
    for (int r = 0; r < newRows; r++) {
      if (r < _grid.length) {
        _grid[r] = newGrid[r];
      } else {
        _grid.add(List.generate(newCols, (_) => TerminalCell()));
      }
    }
    // Adjust cursor if needed
    if (_cursorRow >= newRows) _cursorRow = newRows - 1;
    if (_cursorCol >= newCols) _cursorCol = newCols - 1;
  }

  /// Clear the visible screen
  void clearScreen({bool scrollback = false}) {
    if (scrollback) {
      _moveToHistory();
    }
    for (int r = 0; r < rows; r++) {
      for (int c = 0; c < cols; c++) {
        _grid[r][c] = TerminalCell();
      }
    }
    _cursorRow = 0;
    _cursorCol = 0;
  }

  /// Clear from cursor to end of line
  void clearLineEnd() {
    for (int c = _cursorCol; c < cols; c++) {
      _grid[_cursorRow][c] = TerminalCell();
    }
  }

  /// Clear from cursor to start of line
  void clearLineStart() {
    for (int c = 0; c <= _cursorCol; c++) {
      _grid[_cursorRow][c] = TerminalCell();
    }
  }

  /// Clear entire line
  void clearLine() {
    for (int c = 0; c < cols; c++) {
      _grid[_cursorRow][c] = TerminalCell();
    }
  }

  /// Scroll up by n lines
  void scrollUp(int n) {
    if (n <= 0) return;
    for (int i = 0; i < n; i++) {
      if (_history.length >= _maxHistory) {
        _history.removeAt(0);
      }
      _history.add(_grid.removeAt(0));
      _grid.add(List.generate(cols, (_) => TerminalCell()));
    }
  }

  /// Scroll down by n lines
  void scrollDown(int n) {
    if (n <= 0) return;
    for (int i = 0; i < n; i++) {
      if (_grid.length > rows) {
        final last = _grid.removeLast();
        _grid.insert(0, last);
      }
    }
  }

  /// Move cursor to position
  void moveCursor(int row, int col) {
    _cursorRow = row.clamp(0, rows - 1);
    _cursorCol = col.clamp(0, cols - 1);
  }

  /// Move cursor relative
  void moveCursorRelative(int deltaRow, int deltaCol) {
    moveCursor(_cursorRow + deltaRow, _cursorCol + deltaCol);
  }

  /// Save cursor position
  void saveCursor() {
    // In a real implementation, this would save to a stack
  }

  /// Restore cursor position
  void restoreCursor() {
    // In a real implementation, this would restore from stack
  }

  void _handlePrint(String ch) {
    if (_cursorRow >= rows) {
      scrollUp(_cursorRow - rows + 1);
    }
    if (_cursorCol >= cols) {
      _cursorCol = 0;
      _cursorRow++;
      if (_cursorRow >= rows) {
        scrollUp(_cursorRow - rows + 1);
      }
    }
    _grid[_cursorRow][_cursorCol] = TerminalCell(
      char: ch,
      attrs: _currentAttrs,
    );
    _cursorCol++;
  }

  void _handleControl(AnsiControl control) {
    switch (control.type) {
      case AnsiControlType.cursorUp:
        moveCursorRelative(-control.param, 0);
        break;
      case AnsiControlType.cursorDown:
        moveCursorRelative(control.param, 0);
        break;
      case AnsiControlType.cursorForward:
        moveCursorRelative(0, control.param);
        break;
      case AnsiControlType.cursorBackward:
        moveCursorRelative(0, -control.param);
        break;
      case AnsiControlType.cursorNextLine:
        moveCursorRelative(control.param, -_cursorCol);
        break;
      case AnsiControlType.cursorPreviousLine:
        moveCursorRelative(-control.param, -_cursorCol);
        break;
      case AnsiControlType.cursorHorizontalAbsolute:
        moveCursor(_cursorRow, control.param - 1);
        break;
      case AnsiControlType.cursorPosition:
        moveCursor(control.params[0] - 1, control.params[1] - 1);
        break;
      case AnsiControlType.eraseInDisplay:
        if (control.param == 2) {
          clearScreen();
        } else if (control.param == 1) {
          // Clear from start to cursor
        } else {
          // Clear from cursor to end
        }
        break;
      case AnsiControlType.eraseInLine:
        if (control.param == 2) {
          clearLine();
        } else if (control.param == 1) {
          clearLineStart();
        } else {
          clearLineEnd();
        }
        break;
      case AnsiControlType.scrollUp:
        scrollUp(control.param);
        break;
      case AnsiControlType.scrollDown:
        scrollDown(control.param);
        break;
      case AnsiControlType.setGraphicsRendition:
        _currentAttrs = _applySgr(_currentAttrs, control.params);
        break;
      case AnsiControlType.deviceStatusReport:
        // Ignore - would respond with cursor position
        break;
      default:
        break;
    }
  }

  TerminalAttributes _applySgr(TerminalAttributes attrs, List<int> params) {
    var newAttrs = attrs;
    var i = 0;
    while (i < params.length) {
      final param = params[i];
      if (param == 0) {
        newAttrs = TerminalAttributes(); // Reset
      } else if (param == 1) {
        newAttrs = newAttrs.copyWith(bold: true);
      } else if (param == 3) {
        newAttrs = newAttrs.copyWith(italic: true);
      } else if (param == 4) {
        newAttrs = newAttrs.copyWith(underline: true);
      } else if (param == 7) {
        newAttrs = newAttrs.copyWith(reverse: true);
      } else if (param == 22) {
        newAttrs = newAttrs.copyWith(bold: false);
      } else if (param == 23) {
        newAttrs = newAttrs.copyWith(italic: false);
      } else if (param == 24) {
        newAttrs = newAttrs.copyWith(underline: false);
      } else if (param == 27) {
        newAttrs = newAttrs.copyWith(reverse: false);
      } else if (param >= 30 && param <= 37) {
        newAttrs = newAttrs.copyWith(fg: AnsiColor.standard(param - 30));
      } else if (param >= 40 && param <= 47) {
        newAttrs = newAttrs.copyWith(bg: AnsiColor.standard(param - 40));
      } else if (param >= 90 && param <= 97) {
        newAttrs = newAttrs.copyWith(fg: AnsiColor.bright(param - 90));
      } else if (param >= 100 && param <= 107) {
        newAttrs = newAttrs.copyWith(bg: AnsiColor.bright(param - 100));
      } else if (param == 38 || param == 48) {
        // Extended colors (256 or RGB) - simplified
        if (i + 1 < params.length && params[i + 1] == 5) {
          // 256 color
          if (i + 2 < params.length) {
            final colorIdx = params[i + 2];
            if (param == 38) {
              newAttrs = newAttrs.copyWith(fg: AnsiColor.xterm256(colorIdx));
            } else {
              newAttrs = newAttrs.copyWith(bg: AnsiColor.xterm256(colorIdx));
            }
            i += 2;
          }
        } else if (i + 1 < params.length && params[i + 1] == 2) {
          // RGB color
          if (i + 4 < params.length) {
            final color = AnsiColor.rgb(params[i + 2], params[i + 3], params[i + 4]);
            if (param == 38) {
              newAttrs = newAttrs.copyWith(fg: color);
            } else {
              newAttrs = newAttrs.copyWith(bg: color);
            }
            i += 4;
          }
        }
      } else if (param == 39) {
        newAttrs = newAttrs.copyWith(fg: null);
      } else if (param == 49) {
        newAttrs = newAttrs.copyWith(bg: null);
      }
      i++;
    }
    return newAttrs;
  }

  void _moveToHistory() {
    for (final row in _grid) {
      if (_history.length >= _maxHistory) {
        _history.removeAt(0);
      }
      _history.add(row);
    }
  }
}

/// Terminal cell with character and styling attributes.
class TerminalCell {
  final String char;
  final TerminalAttributes attrs;

  TerminalCell({this.char = ' ', TerminalAttributes? attrs})
    : attrs = attrs ?? TerminalAttributes();

  bool get isEmpty => char == ' ' && attrs == TerminalAttributes();
}

/// Terminal text attributes (bold, italic, underline, colors).
class TerminalAttributes {
  final bool bold;
  final bool italic;
  final bool underline;
  final bool reverse;
  final AnsiColor? fg;
  final AnsiColor? bg;

  TerminalAttributes({
    this.bold = false,
    this.italic = false,
    this.underline = false,
    this.reverse = false,
    this.fg,
    this.bg,
  });

  TerminalAttributes copyWith({
    bool? bold,
    bool? italic,
    bool? underline,
    bool? reverse,
    AnsiColor? fg,
    AnsiColor? bg,
  }) {
    return TerminalAttributes(
      bold: bold ?? this.bold,
      italic: italic ?? this.italic,
      underline: underline ?? this.underline,
      reverse: reverse ?? this.reverse,
      fg: fg ?? this.fg,
      bg: bg ?? this.bg,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TerminalAttributes &&
          runtimeType == other.runtimeType &&
          bold == other.bold &&
          italic == other.italic &&
          underline == other.underline &&
          reverse == other.reverse &&
          fg == other.fg &&
          bg == other.bg;

  @override
  int get hashCode =>
      bold.hashCode ^
      italic.hashCode ^
      underline.hashCode ^
      reverse.hashCode ^
      fg.hashCode ^
      bg.hashCode;
}

/// ANSI color representation.
class AnsiColor {
  final int r;
  final int g;
  final int b;

  const AnsiColor(this.r, this.g, this.b);

  factory AnsiColor.standard(int idx) {
    const colors = [
      AnsiColor(0, 0, 0),       // Black
      AnsiColor(205, 49, 49),   // Red
      AnsiColor(13, 188, 121),  // Green
      AnsiColor(229, 229, 16),  // Yellow
      AnsiColor(36, 114, 200),  // Blue
      AnsiColor(188, 63, 188),  // Magenta
      AnsiColor(17, 168, 205),  // Cyan
      AnsiColor(229, 229, 229), // White
    ];
    return colors[idx.clamp(0, 7)];
  }

  factory AnsiColor.bright(int idx) {
    const colors = [
      AnsiColor(102, 102, 102), // Bright Black
      AnsiColor(241, 76, 76),   // Bright Red
      AnsiColor(35, 209, 139),  // Bright Green
      AnsiColor(245, 245, 67),  // Bright Yellow
      AnsiColor(59, 142, 234),  // Bright Blue
      AnsiColor(214, 112, 214), // Bright Magenta
      AnsiColor(41, 184, 219),  // Bright Cyan
      AnsiColor(255, 255, 255), // Bright White
    ];
    return colors[idx.clamp(0, 7)];
  }

  factory AnsiColor.xterm256(int idx) {
    // Simplified 256-color mapping
    if (idx < 16) {
      return idx < 8 ? AnsiColor.standard(idx) : AnsiColor.bright(idx - 8);
    }
    // Grayscale ramp (232-255)
    if (idx >= 232) {
      final gray = 8 + (idx - 232) * 10;
      return AnsiColor(gray, gray, gray);
    }
    // Color cube (16-231)
    final idx6 = idx - 16;
    final r = idx6 ~/ 36;
    final g = (idx6 % 36) ~/ 6;
    final b = idx6 % 6;
    return AnsiColor(
      r == 0 ? 0 : r * 40 + 55,
      g == 0 ? 0 : g * 40 + 55,
      b == 0 ? 0 : b * 40 + 55,
    );
  }

  factory AnsiColor.rgb(int r, int g, int b) {
    return AnsiColor(r.clamp(0, 255), g.clamp(0, 255), b.clamp(0, 255));
  }

  Color toColor() => Color.fromARGB(255, r, g, b);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AnsiColor && runtimeType == other.runtimeType && r == other.r && g == other.g && b == other.b;

  @override
  int get hashCode => r.hashCode ^ g.hashCode ^ b.hashCode;

  @override
  String toString() => 'AnsiColor($r, $g, $b)';
}

/// Terminal cursor position.
class TerminalPosition {
  final int row;
  final int col;

  TerminalPosition(this.row, this.col);

  @override
  String toString() => 'TerminalPosition(row: $row, col: $col)';
}

/// ANSI escape sequence parser.
class AnsiParser {
  final void Function(String) onPrint;
  final void Function(AnsiControl) onControl;

  AnsiParser({required this.onPrint, required this.onControl});

  void parse(String text) {
    var i = 0;
    while (i < text.length) {
      final ch = text[i];
      if (ch == '\x1b' && i + 1 < text.length && text[i + 1] == '[') {
        // CSI sequence
        i += 2;
        final params = <int>[];
        var currentParam = '';
        var privateMarker = '';
        while (i < text.length) {
          final c = text[i];
          if (c.codeUnitAt(0) >= '0'.codeUnitAt(0) && c.codeUnitAt(0) <= '9'.codeUnitAt(0)) {
            currentParam += c;
          } else if (c == ';') {
            params.add(int.tryParse(currentParam) ?? 0);
            currentParam = '';
          } else if (c == '?' || c == '>') {
            privateMarker += c;
          } else {
            if (currentParam.isNotEmpty) {
              params.add(int.tryParse(currentParam) ?? 0);
            }
            final type = _parseControlType(c, privateMarker);
            if (type != AnsiControlType.unknown) {
              onControl(AnsiControl(type, params, privateMarker));
            }
            i++;
            break;
          }
          i++;
        }
      } else if (ch == '\x1b' && i + 1 < text.length && text[i + 1] == ']') {
        // OSC sequence - skip for now
        i += 2;
        while (i < text.length && text[i] != '\x07' && text[i] != '\x1b') {
          i++;
        }
        if (i < text.length) i++;
      } else {
        // Regular character
        onPrint(ch);
        i++;
      }
    }
  }

  AnsiControlType _parseControlType(String finalChar, String privateMarker) {
    if (privateMarker == '?') {
      // DEC private modes - ignore for now
      return AnsiControlType.unknown;
    }
    switch (finalChar) {
      case 'A':
        return AnsiControlType.cursorUp;
      case 'B':
        return AnsiControlType.cursorDown;
      case 'C':
        return AnsiControlType.cursorForward;
      case 'D':
        return AnsiControlType.cursorBackward;
      case 'E':
        return AnsiControlType.cursorNextLine;
      case 'F':
        return AnsiControlType.cursorPreviousLine;
      case 'G':
        return AnsiControlType.cursorHorizontalAbsolute;
      case 'H':
      case 'f':
        return AnsiControlType.cursorPosition;
      case 'J':
        return AnsiControlType.eraseInDisplay;
      case 'K':
        return AnsiControlType.eraseInLine;
      case 'S':
        return AnsiControlType.scrollUp;
      case 'T':
        return AnsiControlType.scrollDown;
      case 'm':
        return AnsiControlType.setGraphicsRendition;
      case 'n':
        return AnsiControlType.deviceStatusReport;
      default:
        return AnsiControlType.unknown;
    }
  }
}

/// ANSI control sequence.
class AnsiControl {
  final AnsiControlType type;
  final List<int> params;
  final String privateMarker;

  AnsiControl(this.type, this.params, this.privateMarker);

  int get param => params.isNotEmpty ? params[0] : 0;
}

/// ANSI control sequence types.
enum AnsiControlType {
  unknown,
  cursorUp,
  cursorDown,
  cursorForward,
  cursorBackward,
  cursorNextLine,
  cursorPreviousLine,
  cursorHorizontalAbsolute,
  cursorPosition,
  eraseInDisplay,
  eraseInLine,
  scrollUp,
  scrollDown,
  setGraphicsRendition,
  deviceStatusReport,
}

/// Terminal widget that renders the buffer.
class TerminalWidget extends StatefulWidget {
  final TerminalBuffer buffer;
  final ValueChanged<String>? onInput;
  final TextStyle? style;

  const TerminalWidget({
    required this.buffer,
    this.onInput,
    this.style,
    Key? key,
  }) : super(key: key);

  @override
  State<TerminalWidget> createState() => _TerminalWidgetState();
}

class _TerminalWidgetState extends State<TerminalWidget> {
  late final TextPainter _painter;
  late final TextStyle _defaultStyle;
  double _cellWidth = 0;
  double _cellHeight = 0;
  bool _showCursor = true;
  Timer? _cursorTimer;

  @override
  void initState() {
    super.initState();
    _defaultStyle = widget.style ?? const TextStyle(
      fontFamily: 'monospace',
      fontSize: 14,
      height: 1.0,
    );
    _painter = TextPainter(textDirection: TextDirection.ltr);
    _cursorTimer = Timer.periodic(const Duration(milliseconds: 500), (_) {
      if (mounted) setState(() => _showCursor = !_showCursor);
    });
  }

  @override
  void dispose() {
    _cursorTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Calculate cell dimensions
        _painter.text = TextSpan(text: 'M', style: _defaultStyle);
        _painter.layout();
        _cellWidth = _painter.width;
        _cellHeight = _painter.height;

        return GestureDetector(
          onTap: () => _requestFocus(),
          child: CustomPaint(
            size: constraints.biggest,
            painter: _TerminalPainter(
              buffer: widget.buffer,
              cellWidth: _cellWidth,
              cellHeight: _cellHeight,
              defaultStyle: _defaultStyle,
              showCursor: _showCursor,
            ),
          ),
        );
      },
    );
  }

  void _requestFocus() {
    // In a real app, this would request focus for keyboard input
  }
}

class _TerminalPainter extends CustomPainter {
  final TerminalBuffer buffer;
  final double cellWidth;
  final double cellHeight;
  final TextStyle defaultStyle;
  final bool showCursor;

  _TerminalPainter({
    required this.buffer,
    required this.cellWidth,
    required this.cellHeight,
    required this.defaultStyle,
    required this.showCursor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final grid = buffer.grid;
    final rows = grid.length;
    final cols = grid.isNotEmpty ? grid[0].length : 0;

    // Paint background
    final bgPaint = Paint()..color = const Color(0xFF1E1E1E);
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), bgPaint);

    // Paint cells
    for (int r = 0; r < rows; r++) {
      for (int c = 0; c < cols; c++) {
        final cell = grid[r][c];
        final x = c * cellWidth;
        final y = r * cellHeight;

        // Determine colors
        Color fgColor = const Color(0xFFFFFFFF);
        Color bgColor = const Color(0xFF1E1E1E);

        if (cell.attrs.reverse) {
          final temp = fgColor;
          fgColor = bgColor;
          bgColor = temp;
        }
        if (cell.attrs.fg != null) {
          fgColor = cell.attrs.fg!.toColor();
        }
        if (cell.attrs.bg != null) {
          bgColor = cell.attrs.bg!.toColor();
        }

        // Paint cell background
        if (cell.attrs.bg != null || cell.attrs.reverse) {
          final cellPaint = Paint()..color = bgColor;
          canvas.drawRect(Rect.fromLTWH(x, y, cellWidth, cellHeight), cellPaint);
        }

        // Paint character
        if (cell.char != ' ') {
          final style = defaultStyle.copyWith(
            color: fgColor,
            fontWeight: cell.attrs.bold ? FontWeight.bold : FontWeight.normal,
            fontStyle: cell.attrs.italic ? FontStyle.italic : FontStyle.normal,
          );
          final painter = TextPainter(
            text: TextSpan(text: cell.char, style: style),
            textDirection: TextDirection.ltr,
          );
          painter.layout();
          painter.paint(canvas, Offset(x, y));
        }

        // Paint underline
        if (cell.attrs.underline) {
          final linePaint = Paint()
            ..color = fgColor
            ..strokeWidth = 1.0;
          canvas.drawLine(
            Offset(x, y + cellHeight - 1),
            Offset(x + cellWidth, y + cellHeight - 1),
            linePaint,
          );
        }
      }
    }

    // Paint cursor
    if (showCursor) {
      final cursor = buffer.cursor;
      final cursorX = cursor.col * cellWidth;
      final cursorY = cursor.row * cellHeight;
      final cursorPaint = Paint()..color = const Color(0xFFFFFFFF);
      canvas.drawRect(
        Rect.fromLTWH(cursorX, cursorY, cellWidth, cellHeight),
        cursorPaint,
      );
    }
  }

  @override
  bool shouldRepaint(_TerminalPainter oldDelegate) {
    return oldDelegate.buffer != buffer ||
        oldDelegate.cellWidth != cellWidth ||
        oldDelegate.cellHeight != cellHeight ||
        oldDelegate.showCursor != showCursor;
  }
}

/// Terminal session view that combines buffer, input handling, and SSH connection.
class TerminalSessionView extends StatefulWidget {
  final SessionRecord session;
  final SessionControlPort sessionPort;
  final VoidCallback? onDisconnect;

  const TerminalSessionView({
    required this.session,
    required this.sessionPort,
    this.onDisconnect,
    Key? key,
  }) : super(key: key);

  @override
  State<TerminalSessionView> createState() => _TerminalSessionViewState();
}

class _TerminalSessionViewState extends State<TerminalSessionView> {
  late final TerminalBuffer _buffer;
  late final SessionHandle _handle;
  final TextEditingController _inputController = TextEditingController();
  bool _connected = false;

  @override
  void initState() {
    super.initState();
    _buffer = TerminalBuffer(cols: 80, rows: 24);
    _connect();
  }

  Future<void> _connect() async {
    try {
      _handle = await widget.sessionPort.connect(
        Endpoint(
          host: widget.session.host,
          port: widget.session.port,
          fingerprint: widget.session.keyFingerprint,
        ),
        widget.session.id,
      );
      setState(() => _connected = true);
      _startReading();
    } catch (e) {
      _buffer.write('\r\nConnection failed: $e\r\n');
      setState(() => _connected = false);
    }
  }

  void _startReading() {
    // In production, this would read from the SSH session stream
    // For now, simulate with periodic updates
  }

  void _sendInput(String input) {
    if (!_connected) return;
    widget.sessionPort.sendInput(_handle, input);
  }

  @override
  void dispose() {
    if (_connected) {
      widget.sessionPort.disconnect(_handle);
    }
    _inputController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Terminal display
        Expanded(
          child: TerminalWidget(
            buffer: _buffer,
            onInput: _sendInput,
          ),
        ),
        // Input bar
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.8),
            border: Border(top: BorderSide(color: Colors.grey[800]!)),
          ),
          child: Row(
            children: [
              Text(
                '${widget.session.name}\$ ',
                style: const TextStyle(fontFamily: 'monospace', color: Colors.green),
              ),
              Expanded(
                child: TextField(
                  controller: _inputController,
                  style: const TextStyle(fontFamily: 'monospace', color: Colors.white),
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                  ),
                  onSubmitted: (value) {
                    _sendInput('$value\r\n');
                    _inputController.clear();
                  },
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}