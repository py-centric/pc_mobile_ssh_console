import 'package:flutter/material.dart';
import 'adapters/adapters.dart';
import 'domain/models.dart';
import 'ports/ports.dart';
import 'ui/theme.dart';

void main() => runApp(const PycMobileSshApp());

class PycMobileSshApp extends StatefulWidget {
  const PycMobileSshApp({super.key});
  @override
  State<PycMobileSshApp> createState() => _PycMobileSshAppState();
}

class _PycMobileSshAppState extends State<PycMobileSshApp>
    with TickerProviderStateMixin {
  PycThemeMode _theme = PycThemeMode.dark;
  bool _calmMode = false;
  final SshTransportPort _ssh = SovereignSshAdapter();
  final List<TerminalLine> _lines = <TerminalLine>[];
  final TextEditingController _cmd = TextEditingController();
  final List<SshHostProfile> _profiles = const <SshHostProfile>[
    SshHostProfile(
      id: 'p1',
      label: 'pycentric-node-01',
      host: '100.64.0.14',
      user: 'v',
      tmuxSession: 'opencode',
      agentHarness: 'opencode',
    ),
    SshHostProfile(
      id: 'p2',
      label: 'afrihost-cpanel-za',
      host: '100.64.0.22',
      user: 'v',
      tmuxSession: 'pc-doctor',
      agentHarness: 'pc',
    ),
    SshHostProfile(
      id: 'p3',
      label: 'hetzner-edge-cpt',
      host: '100.64.0.31',
      user: 'v',
      tmuxSession: 'logs',
      agentHarness: 'opencode',
    ),
  ];
  late SshHostProfile _selected = _profiles.first;
  final List<String> _tmuxWindows = const <String>[
    '0:opencode',
    '1:pc-doctor',
    '2:logs',
  ];
  int _selectedTmuxWindow = 0;
  late final AnimationController _cursorController;
  bool _cursorVisible = true;
  late final AnimationController _historyController;
  DateTime _sessionStart = DateTime.now();
  // Command history
  final List<String> _commandHistory = <String>[];
  int _historyIndex = -1;
  final List<String> _outputHistory = <String>[];
  String _searchFilter = '';
  // Quick-action macro commands
  final List<QuickCommand> _macroCommands = const <QuickCommand>[    QuickCommand(label: 'pi --mode rpc', command: 'pi --mode rpc'),    QuickCommand(label: 'opencode --standalone', command: 'opencode --standalone'),    QuickCommand(label: 'tmux ls', command: 'tmux ls'),    QuickCommand(label: 'cordon doctor', command: 'cordon doctor'),    QuickCommand(label: 'git status', command: 'git status'),  ];

  @override
  void initState() {
    super.initState();
    _cursorController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 530),
    )..repeat(reverse: true);
    _cursorController.addListener(() {
    _historyController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
      if (mounted) setState(() => _cursorVisible = !_cursorVisible);
    });
    _seedTerminal();
  }

  void _seedTerminal() {
    final host = _selected.host;
    final user = _selected.user;
    final session = _selected.tmuxSession;
    _lines.addAll([
      TerminalLine(
        '\x1b[90m--- PyCentric SSH Console initialized ---\x1b[0m',
      ),
      TerminalLine(
        '\x1b[36m[NetBird] Connected to mesh: $user@$host (latency 12ms)\x1b[0m',
      ),
      TerminalLine(
        '\x1b[32m[tmux] Attached to session: $session\x1b[0m',
      ),
      TerminalLine(''),
      TerminalLine(
        '\x1b[1;33m\$ pc doctor\x1b[0m',
      ),
      TerminalLine(
        '\x1b[32m  uv 0.6.2                    [OK]\x1b[0m',
      ),
      TerminalLine(
        '\x1b[32m  python 3.15                 [OK]\x1b[0m',
      ),
      TerminalLine(
        '\x1b[32m  flutter 3.47                [OK]\x1b[0m',
      ),
      TerminalLine(
        '\x1b[32m  netbird mesh                [CONNECTED]\x1b[0m',
      ),
      TerminalLine(''),
      TerminalLine(
        '\x1b[1;33m\$ opencode run --model nemotron-3-ultra\x1b[0m',
      ),
      TerminalLine(
        '\x1b[90m  > Initializing agent harness...\x1b[0m',
      ),
      TerminalLine(
        '\x1b[90m  > Loading model weights (550B params)...\x1b[0m',
      ),
      TerminalLine(
        '\x1b[32m  > Agent ready. Awaiting task.\x1b[0m',
      ),
      TerminalLine(''),
    ]);
    // Seed command history
    _commandHistory.addAll(['pc doctor', 'opencode run --model nemotron-3-ultra']);
    _outputHistory.addAll(_lines.map((l) => l.text).whereType<String>().toList());
  }

  @override
  void dispose() {
    _cursorController.dispose();
    _historyController.dispose();
    _cmd.dispose();
    super.dispose();
  }

  Future<void> _run() async {
    final c = _cmd.text.trim();
    if (c.isEmpty) return;
    final inputLine = '\x1b[1;33m\$ $c\x1b[0m';
    setState(() => _lines.add(TerminalLine(inputLine)));
    _cmd.clear();
    if (!_commandHistory.contains(c)) {
      setState(() {
        _commandHistory.add(c);
        _historyIndex = _commandHistory.length;
      });
    }
    final out = await _ssh.execute(_selected, c);
    if (mounted) {
      setState(() => _lines.addAll(out));
    }
  }

  void _clearTerminal() {
    setState(() {
    _searchFilter = '';
      _lines.clear();
      _seedTerminal();
    });
  }

  void _toggleCalmMode() {
    setState(() => _calmMode = !_calmMode);
  }

  void _selectHost(SshHostProfile p) {
    setState(() {
      _selected = p;
      _lines.clear();
      _seedTerminal();
    });
  }

  void _selectTmuxWindow(int index) {
    setState(() => _selectedTmuxWindow = index);
  }

  void _newTmuxWindow() {
    // In a real app this would create a new tmux window
  }

  String _formatUptime() {
    final diff = DateTime.now().difference(_sessionStart);
    final h = diff.inHours.toString().padLeft(2, '0');
    final m = (diff.inMinutes % 60).toString().padLeft(2, '0');
    final s = (diff.inSeconds % 60).toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? const Color(0xFF0B1020) : const Color(0xFFF8FAFC);
    final textPrimary = isDark ? const Color(0xFFE2E8F0) : const Color(0xFF0F172A);
    final textMuted = isDark ? const Color(0xFF64748B) : const Color(0xFF64748B);
    final borderColor = isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0);

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'PyCentric SSH Console',
      theme: buildPycTheme(_theme),
      home: Scaffold(
        backgroundColor: surface,
        appBar: AppBar(
          title: const Text('PyCentric Mobile SSH Console'),
          backgroundColor: surface,
          foregroundColor: textPrimary,
          elevation: 0,
          surfaceTintColor: Colors.transparent,
          actions: <Widget>[
            // NetBird Host Status Badge
            Container(
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFF10B981).withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFF10B981).withValues(alpha: 0.4)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: Color(0xFF10B981),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'v@${_selected.label}  ${_selected.host}  12ms',
                    style: TextStyle(
                      fontSize: 11,
                      fontFamily: 'monospace',
                      color: const Color(0xFF10B981),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            // Tri-Theme Toggle
            PopupMenuButton<PycThemeMode>(
              tooltip: 'Theme',
              icon: Icon(
                _theme == PycThemeMode.dark
                    ? Icons.dark_mode
                    : _theme == PycThemeMode.light
                        ? Icons.light_mode
                        : Icons.contrast,
                color: textPrimary,
              ),
              onSelected: (mode) => setState(() => _theme = mode),
              itemBuilder: (_) => <PopupMenuEntry<PycThemeMode>>[
                const PopupMenuItem(
                  value: PycThemeMode.dark,
                  child: Row(
                    children: <Widget>[
                      Icon(Icons.dark_mode, size: 20),
                      SizedBox(width: 12),
                      Text('Dark'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: PycThemeMode.light,
                  child: Row(
                    children: <Widget>[
                      Icon(Icons.light_mode, size: 20),
                      SizedBox(width: 12),
                      Text('Light'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: PycThemeMode.highContrast,
                  child: Row(
                    children: <Widget>[
                      Icon(Icons.contrast, size: 20),
                      SizedBox(width: 12),
                      Text('High Contrast AAA'),
                    ],
                  ),
                ),
              ],
            ),
            // Calm Mode Toggle
            IconButton(
              tooltip: _calmMode ? 'Calm Mode ON' : 'Calm Mode OFF',
              icon: Icon(
                _calmMode ? Icons.visibility_off : Icons.visibility,
                color: _calmMode ? cs.primary : textMuted,
              ),
              onPressed: _toggleCalmMode,
            ),
          ],
        ),
        body: Column(
          children: <Widget>[
            // Host & tmux Session Bar
            Container(
              color: surface,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  // Host Switcher Chips
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: _profiles.map((p) {
                        final selected = _selected.id == p.id;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(
                              p.label,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                                color: selected
                                    ? (isDark ? Colors.white : Colors.black)
                                    : textPrimary,
                              ),
                            ),
                            selected: selected,
                            onSelected: (_) => _selectHost(p),
                            selectedColor: cs.primary,
                            backgroundColor: surface,
                            side: BorderSide(color: borderColor),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 8),
                  // tmux Window Tabs
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: <Widget>[
                        ..._tmuxWindows.asMap().entries.map((e) {
                          final i = e.key;
                          final w = e.value;
                          final selected = _selectedTmuxWindow == i;
                          return Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: GestureDetector(
                              onTap: () => _selectTmuxWindow(i),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 150),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: selected
                                      ? cs.primary.withValues(alpha: 0.2)
                                      : surface,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: selected
                                        ? cs.primary
                                        : borderColor,
                                    width: selected ? 2 : 1,
                                  ),
                                ),
                                child: Text(
                                  w,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontFamily: 'monospace',
                                    fontWeight: selected
                                        ? FontWeight.w600
                                        : FontWeight.w400,
                                    color: selected ? cs.primary : textPrimary,
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                        // New Window Button
                        GestureDetector(
                          onTap: _newTmuxWindow,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: surface,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: borderColor,
                                style: BorderStyle.solid,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                Icon(
                                  Icons.add,
                                  size: 16,
                                  color: textMuted,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  'New',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    color: textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            // Terminal Divider
            Container(height: 1, color: borderColor),
            // Rich Monospace Terminal Viewport
            Expanded(
              child: Container(
                color: const Color(0xFF0B1020),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return SingleChildScrollView(
                      controller: ScrollController(),
                      padding: const EdgeInsets.all(12),
                      child: SelectableText.rich(
                        TextSpan(
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 13,
                            height: 1.5,
                            color: Color(0xFFE2E8F0),
                          ),
                          children: _buildTerminalSpans(_lines, _cursorVisible),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            // Terminal Divider
            Container(height: 1, color: borderColor),
            // Interactive Ergonomic Mobile Keybar
            Container(
              color: surface,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    _KeyButton(label: 'Ctrl', onTap: () => _insertKey('\x03')),
                    _KeyButton(label: 'Esc', onTap: () => _insertKey('\x1b')),
                    _KeyButton(label: 'Tab', onTap: () => _insertKey('\t')),
                    _KeyButton(label: '|', onTap: () => _insertKey('|')),
                    _KeyButton(label: '/', onTap: () => _insertKey('/')),
                    _KeyButton(label: '~', onTap: () => _insertKey('~')),
                    _KeyButton(
                      icon: Icons.keyboard_arrow_up,
                      onTap: () => _insertKey('\x1b[A'),
                    ),
                    _KeyButton(
                      icon: Icons.keyboard_arrow_down,
                      onTap: () => _insertKey('\x1b[B'),
                    ),
                    _KeyButton(
                      label: 'Split',
                      onTap: () => _insertKey('tmux split-window -h'),
                      isAction: true,
                    ),
                    _KeyButton(
                      label: 'Clear',
                      onTap: _clearTerminal,
                      isAction: true,
                    ),
                  ],
                ),
              ),
            ),
            // Command Input Bar
            Container(
              color: surface,
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              child: Row(
                children: <Widget>[
                  Text(
                    '\$ ',
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: cs.primary,
                    ),
                  ),
                  Expanded(
                    child: TextField(
                      controller: _cmd,
                      style: TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 14,
                        color: textPrimary,
                      ),
                      decoration: InputDecoration(
                        hintText: 'tmux / pc / opencode command...',
                        hintStyle: TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 14,
                          color: textMuted.withValues(alpha: 0.6),
                        ),
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: EdgeInsets.zero,
                      ),
                      onSubmitted: (_) => _run(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: _run,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: cs.primary,
                      foregroundColor: cs.onPrimary,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      minimumSize: const Size(0, 44),
                    ),
                    child: const Text(
                      'Run',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
            // Bottom Status Strip
            Container(
              color: surface,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  // SSH Key Fingerprint
                  Row(
                    children: <Widget>[
                      Icon(Icons.key, size: 14, color: textMuted),
                      const SizedBox(width: 6),
                      Text(
                        'ED25519 SHA256:9xK2...',
                        style: TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 11,
                          color: textMuted,
                        ),
                      ),
                    ],
                  ),
                  // Session Uptime
                  Row(
                    children: <Widget>[
                      Icon(Icons.access_time, size: 14, color: textMuted),
                      const SizedBox(width: 6),
                      Text(
                        _formatUptime(),
                        style: TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 11,
                          color: textMuted,
                        ),
                      ),
                    ],
                  ),
                  // Zero-Telemetry Badge
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: const Color(0xFF10B981).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(
                        color: const Color(0xFF10B981).withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(
                          Icons.privacy_tip,
                          size: 12,
                          color: const Color(0xFF10B981),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Zero Telemetry',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF10B981),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<InlineSpan> _buildTerminalSpans(List<TerminalLine> lines, bool cursorOn) {
    final spans = <InlineSpan>[];
    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      spans.add(_parseAnsiLine(line.text, line.isError));
      if (i < lines.length - 1) {
        spans.add(const TextSpan(text: '\n'));
      }
    }
    // Add blinking cursor at end if calm mode is off
    if (!_calmMode && cursorOn) {
      spans.add(
        WidgetSpan(
          alignment: PlaceholderAlignment.baseline,
          baseline: TextBaseline.alphabetic,
          child: Container(
            width: 8,
            height: 19,
            color: const Color(0xFF10B981),
          ),
        ),
      );
    }
    return spans;
  }

  InlineSpan _parseAnsiLine(String text, bool isError) {
    // Simple ANSI parsing for basic colors
    final spans = <InlineSpan>[];
    final regex = RegExp(r'\x1b\[([\d;]+)m');
    int lastEnd = 0;
    TextStyle currentStyle = TextStyle(
      fontFamily: 'monospace',
      fontSize: 13,
      height: 1.5,
      color: isError ? const Color(0xFFF87171) : const Color(0xFFE2E8F0),
    );

    for (final match in regex.allMatches(text)) {
      if (match.start > lastEnd) {
        spans.add(TextSpan(text: text.substring(lastEnd, match.start), style: currentStyle));
      }
      final codes = match.group(1)!.split(';').map(int.parse).toList();
      currentStyle = _applyAnsiCodes(currentStyle, codes);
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

  TextStyle _applyAnsiCodes(TextStyle base, List<int> codes) {
    Color? color;
    FontWeight? weight;
    bool reset = false;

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
      } else if (code >= 40 && code <= 47) {
        // Background colors - ignore for now
      }
    }

    if (reset) {
      return TextStyle(
        fontFamily: 'monospace',
        fontSize: 13,
        height: 1.5,
        color: const Color(0xFFE2E8F0),
      );
    }

    return base.copyWith(
      color: color ?? base.color,
      fontWeight: weight ?? base.fontWeight,
    );
  }

  Color _ansiColor(int index, bool bright) {
    const normal = [
      Color(0xFF1E1E1E), // black
      Color(0xFFE06C75), // red
      Color(0xFF98C379), // green
      Color(0xFFE5C07B), // yellow
      Color(0xFF61AFEF), // blue
      Color(0xFFC678DD), // magenta
      Color(0xFF56B6C2), // cyan
      Color(0xFFDCDCDC), // white
    ];
    const brightColors = [
      Color(0xFF5C6370),
      Color(0xFFE06C75),
      Color(0xFF98C379),
      Color(0xFFE5C07B),
      Color(0xFF61AFEF),
      Color(0xFFC678DD),
      Color(0xFF56B6C2),
      Color(0xFFFFFFFF),
    ];
    return bright ? brightColors[index] : normal[index];
  }

  void _insertKey(String key) {
    _cmd.text += key;
    _cmd.selection = TextSelection.collapsed(offset: _cmd.text.length);
  // Execute a macro command (prefill and optionally execute)
  void _executeMacroCommand(String command) {
    setState(() {
      _commandHistory.add(command);
      _historyIndex = _commandHistory.length;
    });
    _cmd.text = command;
    _cmd.selection = TextSelection.collapsed(offset: _cmd.text.length);
    Future.delayed(const Duration(milliseconds: 100), () {
      if (mounted) _run();
    });
  }
  // Recall previous/next command from history
  void _recallHistory(bool up) {
    setState(() {
      if (up) {
        if (_historyIndex > 1) {
          _historyIndex--;
        }
      } else {
        if (_historyIndex < _commandHistory.length - 1) {
          _historyIndex++;
        }
      }
      _cmd.text = _commandHistory[_historyIndex];
      _cmd.selection = TextSelection.collapsed(offset: _cmd.text.length);
    });
  }
  // Copy terminal output to clipboard
  void _copyOutput() {
    final allText = _lines.map((l) => l.text).join('\n');
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Output copied to clipboard'),
        duration: Duration(seconds: 2),
      ),
    );
  }
  }
}

class _KeyButton extends StatelessWidget {
  const _KeyButton({
    this.label,
    this.icon,
    required this.onTap,
    this.isAction = false,
  });

  final String? label;
  final IconData? icon;
  final VoidCallback onTap;
  final bool isAction;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isAction
        ? cs.primary.withValues(alpha: 0.15)
        : (isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9));
    final fg = isAction ? cs.primary : (isDark ? const Color(0xFFE2E8F0) : const Color(0xFF0F172A));
    final border = isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);

    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: border),
            ),
            child: icon != null
                ? Icon(icon, size: 18, color: fg)
                : Text(
                    label!,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: fg,
                      fontFamily: label == 'Ctrl' || label == 'Esc' || label == 'Tab'
                          ? 'monospace'
                          : null,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
class QuickCommand {
  const QuickCommand({required this.label, required this.command});
  final String label;
  final String command;
}
