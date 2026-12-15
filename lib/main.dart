import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'adapters/adapters.dart';
import 'domain/models.dart';
import 'domain/seed_data.dart';
import 'ports/ports.dart';
import 'ui/theme.dart';
import 'ui/views/hosts_view.dart';
import 'ui/views/runbooks_view.dart';
import 'ui/views/settings_view.dart';
import 'ui/views/sftp_view.dart';
import 'ui/views/terminal_view.dart';
import 'ui/views/vault_view.dart';
import 'ui/widgets/console_dialogs.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SemanticsBinding.instance.ensureSemantics();
  runApp(const PycMobileSshApp());
}

enum ConsoleSection {
  terminal('Terminal', Icons.terminal_rounded),
  hosts('Hosts', Icons.dns_outlined),
  vault('Key Vault', Icons.vpn_key_outlined),
  runbooks('Runbooks', Icons.menu_book_outlined),
  sftp('SFTP', Icons.folder_copy_outlined),
  settings('Settings', Icons.tune_rounded);

  const ConsoleSection(this.label, this.icon);
  final String label;
  final IconData icon;
}

class PycMobileSshApp extends StatefulWidget {
  const PycMobileSshApp({super.key});

  @override
  State<PycMobileSshApp> createState() => _PycMobileSshAppState();
}

class _PycMobileSshAppState extends State<PycMobileSshApp> {
  PycThemeMode _theme = PycThemeMode.dark;
  bool _calmMode = false;
  ConsoleSection _section = ConsoleSection.terminal;
  FleetEnvironment _environment = FleetEnvironment.all;

  final SshTransportPort _ssh = SovereignSshAdapter();
  final TextEditingController _cmdController = TextEditingController();
  final DateTime _sessionStart = DateTime.now();

  late List<SshHostProfile> _hosts =
      List<SshHostProfile>.of(kInitialHostProfiles);
  late List<VaultCredential> _credentials =
      List<VaultCredential>.of(kInitialVaultCredentials);
  late List<AuditLogEntry> _auditLog = List<AuditLogEntry>.of(kInitialAuditLog);

  late SshHostProfile _primaryHost = _hosts[0];
  late SshHostProfile _secondaryHost = _hosts[1];
  final List<TerminalLine> _primaryLines = <TerminalLine>[];
  final List<TerminalLine> _secondaryLines = <TerminalLine>[];

  final List<String> _tmuxWindows = <String>[
    '0:opencode',
    '1:pc-doctor',
    '2:cordon-audit',
  ];
  int _selectedTmuxWindow = 0;

  bool _splitPaneEnabled = false;
  int _activePaneIndex = 0;
  bool _offlineQueueMode = false;
  bool _isConnecting = false;
  String? _errorBanner;
  String _searchQuery = '';
  double _terminalFontSize = 13.0;
  bool _enforceNetBirdCidr = true;
  bool _requireHardwareTouch = true;

  final List<String> _commandHistory = <String>[
    'pc doctor',
    'cordon doctor',
    'tmux ls',
    'ssh-add -L',
  ];
  int _historyIndex = 4;

  @override
  void initState() {
    super.initState();
    _seedPaneLines(_primaryLines, _primaryHost);
    _seedPaneLines(_secondaryLines, _secondaryHost);
  }

  @override
  void dispose() {
    _cmdController.dispose();
    super.dispose();
  }

  void _seedPaneLines(List<TerminalLine> target, SshHostProfile host) {
    target
      ..clear()
      ..addAll(<TerminalLine>[
        const TerminalLine(
          '\x1b[90m--- PyCentric Enterprise Bastion SSH Console ---\x1b[0m',
        ),
        TerminalLine(
          '\x1b[36m[NetBird] Mesh tunnel established: ${host.user}@${host.effectiveMeshIp} via ${host.bastionJump} (${host.latencyMs}ms)\x1b[0m',
        ),
        TerminalLine(
          '\x1b[32m[Auth] Verified ${host.keyFingerprint} | Short-lived cert TTL ${host.certTtlMinutes}m\x1b[0m',
        ),
        TerminalLine(
          '\x1b[32m[tmux] Attached to session: ${host.tmuxSession}\x1b[0m',
        ),
        const TerminalLine(''),
        const TerminalLine('\x1b[1;33m\$ pc doctor\x1b[0m'),
        const TerminalLine(
            '\x1b[32m  uv 0.6.2                      [OK]\x1b[0m'),
        const TerminalLine(
            '\x1b[32m  python 3.15                   [OK]\x1b[0m'),
        const TerminalLine(
            '\x1b[32m  flutter 3.50                  [OK]\x1b[0m'),
        TerminalLine(
          '\x1b[32m  netbird mesh (${host.effectiveMeshIp})  [CONNECTED]\x1b[0m',
        ),
        const TerminalLine(''),
      ]);
  }

  List<SshHostProfile> get _visibleHosts {
    if (_environment == FleetEnvironment.all) return _hosts;
    final filtered =
        _hosts.where((h) => h.environment == _environment).toList();
    return filtered.isEmpty ? _hosts : filtered;
  }

  SshHostProfile get _activeHost =>
      _activePaneIndex == 0 ? _primaryHost : _secondaryHost;

  List<TerminalLine> get _activeLines =>
      _activePaneIndex == 0 ? _primaryLines : _secondaryLines;

  String _formatUptime() {
    final diff = DateTime.now().difference(_sessionStart);
    final h = diff.inHours.toString().padLeft(2, '0');
    final m = (diff.inMinutes % 60).toString().padLeft(2, '0');
    final s = (diff.inSeconds % 60).toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  void _appendAudit(SshHostProfile host, String action, String result) {
    final now = DateTime.now().toUtc();
    final ts =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')} '
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}:${now.second.toString().padLeft(2, '0')} UTC';
    _auditLog.insert(
      0,
      AuditLogEntry(
        id: 'aud-${1043 + _auditLog.length}',
        timestampUtc: ts,
        principal: '${host.user}@pycentric.co.za',
        hostLabel: host.label,
        bastion: host.bastionJump.split('.').first,
        action: action,
        result: result,
        receiptSha: (now.microsecondsSinceEpoch.toRadixString(16))
            .padLeft(10, 'a')
            .substring(0, 10),
      ),
    );
  }

  Future<void> _selectHost(SshHostProfile host,
      {bool intoSecondary = false}) async {
    setState(() {
      _isConnecting = true;
      _errorBanner = null;
      if (intoSecondary) {
        _splitPaneEnabled = true;
        _secondaryHost = host;
        _activePaneIndex = 1;
        _seedPaneLines(_secondaryLines, host);
      } else if (_activePaneIndex == 1 && _splitPaneEnabled) {
        _secondaryHost = host;
        _seedPaneLines(_secondaryLines, host);
      } else {
        _primaryHost = host;
        _seedPaneLines(_primaryLines, host);
      }
      _section = ConsoleSection.terminal;
    });
    await Future<void>.delayed(const Duration(milliseconds: 120));
    if (!mounted) return;
    setState(() {
      _isConnecting = false;
      _appendAudit(host, 'SSH_ATTACH tmux:${host.tmuxSession}', 'ALLOWED');
    });
  }

  Future<void> _runCommand([String? overrideCommand]) async {
    final cmd = (overrideCommand ?? _cmdController.text).trim();
    if (cmd.isEmpty) return;
    if (cmd == 'clear') {
      _clearTerminal();
      _cmdController.clear();
      return;
    }

    final host = _activeHost;
    final targetLines = _activeLines;

    setState(() {
      targetLines.add(TerminalLine('\x1b[1;33m\$ $cmd\x1b[0m'));
      if (overrideCommand == null) _cmdController.clear();
      if (!_commandHistory.contains(cmd)) {
        _commandHistory.add(cmd);
      }
      _historyIndex = _commandHistory.length;
    });

    final result = _offlineQueueMode
        ? await _ssh.executeOffline(host, cmd)
        : await _ssh.execute(host, cmd);

    if (!mounted) return;
    setState(() {
      targetLines.addAll(result);
      _appendAudit(
        host,
        _offlineQueueMode ? 'QUEUE_OFFLINE $cmd' : 'EXEC $cmd',
        result.any((l) => l.isError) ? 'BLOCKED' : 'ALLOWED',
      );
    });
  }

  Future<void> _testPolicyBlock() async {
    const publicHost = SshHostProfile(
      id: 'blocked-public',
      label: 'untrusted-public-ip',
      host: '8.8.8.8',
      user: 'root',
      tmuxSession: 'none',
    );
    final res = await _ssh.execute(publicHost, 'id');
    if (!mounted) return;
    setState(() {
      _errorBanner = res.first.text;
      _activeLines.addAll(res);
      _appendAudit(publicHost, 'DIRECT_SSH_ATTEMPT 8.8.8.8', 'BLOCKED');
    });
  }

  void _clearTerminal() {
    setState(() {
      _searchQuery = '';
      _seedPaneLines(_activeLines, _activeHost);
    });
  }

  void _insertKey(String token) {
    if (token == 'pc doctor' || token == 'cordon doctor') {
      _runCommand(token);
      return;
    }
    _cmdController.text = '${_cmdController.text}$token';
    _cmdController.selection =
        TextSelection.collapsed(offset: _cmdController.text.length);
  }

  void _recallHistory(bool up) {
    if (_commandHistory.isEmpty) return;
    setState(() {
      if (up) {
        _historyIndex =
            (_historyIndex - 1).clamp(0, _commandHistory.length - 1);
      } else {
        _historyIndex =
            (_historyIndex + 1).clamp(0, _commandHistory.length - 1);
      }
      _cmdController.text = _commandHistory[_historyIndex];
      _cmdController.selection =
          TextSelection.collapsed(offset: _cmdController.text.length);
    });
  }

  void _newTmuxWindow() {
    setState(() {
      final idx = _tmuxWindows.length;
      _tmuxWindows.add('$idx:shell-$idx');
      _selectedTmuxWindow = idx;
      _activeLines.add(
        TerminalLine('\x1b[36m[tmux] Created window $idx:shell-$idx\x1b[0m'),
      );
    });
  }

  void _renewCredential(String id) {
    setState(() {
      _credentials = _credentials
          .map(
            (c) => c.id == id
                ? c.copyWith(status: 'Valid', expiresIn: '08h 00m')
                : c,
          )
          .toList();
      _appendAudit(_primaryHost, 'VAULT_CERT_RENEW $id', 'ALLOWED');
    });
  }

  void _revokeCredential(String id) {
    setState(() {
      _credentials = _credentials
          .map(
            (c) => c.id == id
                ? c.copyWith(status: 'Revoked', expiresIn: 'Expired')
                : c,
          )
          .toList();
      _appendAudit(_primaryHost, 'VAULT_CERT_REVOKE $id', 'ALLOWED');
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = PycPalette.of(_theme);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'PyCentric Mobile SSH Console',
      theme: buildPycTheme(_theme),
      home: Builder(
        builder: (innerCtx) => CallbackShortcuts(
          bindings: <ShortcutActivator, VoidCallback>{
            const SingleActivator(LogicalKeyboardKey.slash, shift: true): () =>
                showShortcutsDialog(innerCtx, palette),
            const SingleActivator(LogicalKeyboardKey.backslash, control: true):
                () => setState(() => _splitPaneEnabled = !_splitPaneEnabled),
            const SingleActivator(LogicalKeyboardKey.keyL, control: true):
                _clearTerminal,
            const SingleActivator(LogicalKeyboardKey.digit1, alt: true): () =>
                setState(() => _section = ConsoleSection.terminal),
            const SingleActivator(LogicalKeyboardKey.digit2, alt: true): () =>
                setState(() => _section = ConsoleSection.hosts),
            const SingleActivator(LogicalKeyboardKey.digit3, alt: true): () =>
                setState(() => _section = ConsoleSection.vault),
            const SingleActivator(LogicalKeyboardKey.digit4, alt: true): () =>
                setState(() => _section = ConsoleSection.runbooks),
            const SingleActivator(LogicalKeyboardKey.digit5, alt: true): () =>
                setState(() => _section = ConsoleSection.sftp),
            const SingleActivator(LogicalKeyboardKey.digit6, alt: true): () =>
                setState(() => _section = ConsoleSection.settings),
          },
          child: Focus(
            autofocus: true,
            child: LayoutBuilder(
              builder: (ctx, constraints) {
                final isWide = constraints.maxWidth >= 880;
                return TickerMode(
                  enabled: !_calmMode,
                  child: Scaffold(
                    backgroundColor: palette.canvas,
                    appBar: _buildAppBar(innerCtx, palette, isWide),
                    bottomNavigationBar: isWide
                        ? null
                        : NavigationBar(
                            backgroundColor: palette.surface,
                            selectedIndex: _section.index,
                            onDestinationSelected: (i) => setState(
                              () => _section = ConsoleSection.values[i],
                            ),
                            destinations: ConsoleSection.values
                                .map(
                                  (s) => NavigationDestination(
                                    icon: Icon(s.icon),
                                    label: s.label,
                                  ),
                                )
                                .toList(),
                          ),
                    body: Row(
                      children: <Widget>[
                        if (isWide) _buildSidebar(palette),
                        Expanded(child: _buildActiveView(innerCtx, palette)),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(
    BuildContext context,
    PycPalette p,
    bool isWide,
  ) {
    return AppBar(
      backgroundColor: p.surface,
      foregroundColor: p.textPrimary,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      bottom: PreferredSize(
        preferredSize: Size.fromHeight(p.borderWidth),
        child: Container(height: p.borderWidth, color: p.border),
      ),
      title: Row(
        children: <Widget>[
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: p.primary,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Icon(Icons.terminal_rounded, size: 17, color: p.onPrimary),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              isWide ? 'PyCentric Mobile SSH Console' : 'SSH Console',
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: p.textPrimary,
                fontSize: 15,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.2,
              ),
            ),
          ),
          if (isWide) ...<Widget>[
            const SizedBox(width: 18),
            Container(
              height: 30,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: p.surfaceElevated,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: p.border, width: p.borderWidth),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<FleetEnvironment>(
                  value: _environment,
                  dropdownColor: p.surface,
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                  icon: Icon(Icons.expand_more, size: 16, color: p.textMuted),
                  onChanged: (env) {
                    if (env != null) setState(() => _environment = env);
                  },
                  items: FleetEnvironment.values
                      .map(
                        (e) => DropdownMenuItem<FleetEnvironment>(
                          value: e,
                          child: Text(e.label),
                        ),
                      )
                      .toList(),
                ),
              ),
            ),
          ],
        ],
      ),
      actions: <Widget>[
        if (isWide)
          Container(
            margin: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: p.success.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: p.success.withValues(alpha: 0.45)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: p.success,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  '${_activeHost.user}@${_activeHost.label}  ${_activeHost.effectiveMeshIp}  ${_activeHost.latencyMs}ms',
                  style: TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    fontFeatures: kTabularNums,
                    color: p.success,
                  ),
                ),
              ],
            ),
          ),
        IconButton(
          tooltip: 'Bastion Quickstart',
          icon: Icon(Icons.shield_outlined, color: p.textSecondary, size: 20),
          onPressed: () => showOnboardingDialog(
            context,
            p,
            onJumpToVault: () =>
                setState(() => _section = ConsoleSection.vault),
            onJumpToHosts: () =>
                setState(() => _section = ConsoleSection.hosts),
          ),
        ),
        IconButton(
          tooltip: 'Keyboard Shortcuts (?)',
          icon: Icon(Icons.help_outline_rounded,
              color: p.textSecondary, size: 20),
          onPressed: () => showShortcutsDialog(context, p),
        ),
        IconButton(
          tooltip: _calmMode ? 'Exit Calm Mode' : 'Enter Calm Mode',
          icon: Icon(
            _calmMode ? Icons.self_improvement : Icons.bolt,
            color: _calmMode ? p.primary : p.textSecondary,
            size: 20,
          ),
          onPressed: () => setState(() => _calmMode = !_calmMode),
        ),
        PopupMenuButton<PycThemeMode>(
          tooltip: 'Switch Theme',
          icon: Icon(
            _theme == PycThemeMode.dark
                ? Icons.dark_mode_outlined
                : _theme == PycThemeMode.light
                    ? Icons.light_mode_outlined
                    : Icons.contrast,
            color: p.textPrimary,
            size: 20,
          ),
          onSelected: (mode) => setState(() => _theme = mode),
          itemBuilder: (_) => PycThemeMode.values
              .map(
                (m) => PopupMenuItem<PycThemeMode>(
                  value: m,
                  child: Text(m.label),
                ),
              )
              .toList(),
        ),
        const SizedBox(width: 8),
      ],
    );
  }

  Widget _buildSidebar(PycPalette p) {
    return Container(
      width: 210,
      decoration: BoxDecoration(
        color: p.surface,
        border: Border(
          right: BorderSide(color: p.border, width: p.borderWidth),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
            child: Text(
              'FLEET WORKSPACE',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.0,
                color: p.textMuted,
              ),
            ),
          ),
          ...ConsoleSection.values.map((sec) {
            final selected = _section == sec;
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
              child: InkWell(
                onTap: () => setState(() => _section = sec),
                borderRadius: BorderRadius.circular(6),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: selected ? p.primarySoft : Colors.transparent,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: selected ? p.primary : Colors.transparent,
                      width: p.borderWidth,
                    ),
                  ),
                  child: Row(
                    children: <Widget>[
                      Icon(
                        sec.icon,
                        size: 18,
                        color: selected ? p.primary : p.textMuted,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        sec.label,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w500,
                          color: selected ? p.textPrimary : p.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
          const Spacer(),
          Container(
            margin: const EdgeInsets.all(12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: p.surfaceElevated,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: p.border, width: p.borderWidth),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'BASTION POSTURE',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                    color: p.textMuted,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'NetBird 100.64.0.0/10',
                  style: TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 11,
                    fontFeatures: kTabularNums,
                    color: p.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'YubiKey Ed25519-SK',
                  style: TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 11,
                    color: p.success,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActiveView(BuildContext context, PycPalette p) {
    switch (_section) {
      case ConsoleSection.terminal:
        return TerminalConsoleView(
          palette: p,
          profiles: _visibleHosts,
          primaryHost: _primaryHost,
          secondaryHost: _secondaryHost,
          primaryLines: _primaryLines,
          secondaryLines: _secondaryLines,
          splitPaneEnabled: _splitPaneEnabled,
          activePaneIndex: _activePaneIndex,
          tmuxWindows: _tmuxWindows,
          selectedTmuxWindow: _selectedTmuxWindow,
          offlineQueueMode: _offlineQueueMode,
          isConnecting: _isConnecting,
          errorBanner: _errorBanner,
          terminalFontSize: _terminalFontSize,
          searchQuery: _searchQuery,
          cmdController: _cmdController,
          uptimeText: _formatUptime(),
          onSelectHost: (h) => _selectHost(h),
          onSelectTmuxWindow: (i) => setState(() => _selectedTmuxWindow = i),
          onNewTmuxWindow: _newTmuxWindow,
          onToggleSplitPane: () =>
              setState(() => _splitPaneEnabled = !_splitPaneEnabled),
          onFocusPane: (i) => setState(() => _activePaneIndex = i),
          onToggleOfflineMode: () =>
              setState(() => _offlineQueueMode = !_offlineQueueMode),
          onTestPolicyBlock: _testPolicyBlock,
          onDismissError: () => setState(() => _errorBanner = null),
          onSearchChanged: (q) => setState(() => _searchQuery = q),
          onInsertKey: _insertKey,
          onRecallHistory: _recallHistory,
          onClear: _clearTerminal,
          onRunCommand: () => _runCommand(),
        );
      case ConsoleSection.hosts:
        return HostsInventoryView(
          palette: p,
          hosts: _hosts,
          environmentFilter: _environment,
          onConnectHost: (h) => _selectHost(h),
          onOpenInSplitPane: (h) => _selectHost(h, intoSecondary: true),
          onAddHost: (h) => setState(() {
            _hosts = <SshHostProfile>[..._hosts, h];
            _appendAudit(h, 'HOST_REGISTERED ${h.effectiveMeshIp}', 'ALLOWED');
          }),
          onResetEnvironment: () =>
              setState(() => _environment = FleetEnvironment.all),
        );
      case ConsoleSection.vault:
        return VaultManagementView(
          palette: p,
          credentials: _credentials,
          auditLog: _auditLog,
          onRenewCredential: _renewCredential,
          onRevokeCredential: _revokeCredential,
        );
      case ConsoleSection.runbooks:
        return RunbooksLibraryView(
          palette: p,
          runbooks: kInitialRunbooks,
          onRunInTerminal: (rb) {
            setState(() => _section = ConsoleSection.terminal);
            _runCommand(rb.command);
          },
        );
      case ConsoleSection.sftp:
        return SftpBrowserView(palette: p, activeHost: _activeHost);
      case ConsoleSection.settings:
        return ConsoleSettingsView(
          palette: p,
          themeMode: _theme,
          terminalFontSize: _terminalFontSize,
          enforceNetBirdCidr: _enforceNetBirdCidr,
          requireHardwareTouch: _requireHardwareTouch,
          offlineQueueMode: _offlineQueueMode,
          onThemeChanged: (m) => setState(() => _theme = m),
          onFontSizeChanged: (v) => setState(() => _terminalFontSize = v),
          onEnforceCidrChanged: (v) => setState(() => _enforceNetBirdCidr = v),
          onRequireTouchChanged: (v) =>
              setState(() => _requireHardwareTouch = v),
          onOfflineQueueChanged: (v) => setState(() => _offlineQueueMode = v),
          onOpenOnboarding: () => showOnboardingDialog(
            context,
            p,
            onJumpToVault: () =>
                setState(() => _section = ConsoleSection.vault),
            onJumpToHosts: () =>
                setState(() => _section = ConsoleSection.hosts),
          ),
          onOpenShortcuts: () => showShortcutsDialog(context, p),
        );
    }
  }
}
