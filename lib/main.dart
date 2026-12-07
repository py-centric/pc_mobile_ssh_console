/// Main entry point for pc_mobile_ssh_console.
/// Wire-frame application demonstrating Hexagonal Architecture with mock adapters
/// (zero external pub.dev packages - Flutter SDK only).

import 'package:flutter/material.dart';
import 'package:pc_mobile_ssh_console/pc_mobile_ssh_console.dart';

// Root application widget that sets up the Hexagonal Architecture layer.
class PcMobileSshConsole extends StatefulWidget {
  const PcMobileSshConsole({super.key});

  @override
  State<PcMobileSshConsole> createState() => _PcMobileSshConsoleState();
}

class _PcMobileSshConsoleState extends State<PcMobileSshConsole> {
  late TriThemeMode _currentTheme;
  late SessionControlPort _sessionPort;
  late AuditPort _auditPort;
  late PersistencePort _persistencePort;

  // Session state
  final List<SessionRecord> _savedSessions = [];

  @override
  void initState() {
    super.initState();
    _initializePorts();
    _currentTheme = TriThemeMode.dark;
  }

  void _initializePorts() {
    // Driver ports wired to mock adapters (production would use real FFI bridges)
    _persistencePort = SqlitePersistenceAdapter();
    _sessionPort = SessionControlAdapter(
      sshEngine: RustSshEngineAdapter(),
      keyStore: PlatformKeystoreAdapter(),
    );
    _auditPort = AuditAdapter(persistence: _persistencePort);

    // Load saved session profiles on startup
    _loadSavedProfiles();
  }

  void _loadSavedProfiles() {
    // Initialize with the four required session profiles
    final opencode = SessionRecord(
      id: 'opencode',
      name: 'opencode',
      host: '100.64.0.1',
      port: 22,
      username: 'developer',
      keyFingerprint: 'SHA256:abc123...',
      connectionZARcents: ZARcents.fromDouble(0.00).value,
      lastConnected: DateTime.now().subtract(const Duration(days: 1)),
      createdAt: DateTime.now().subtract(const Duration(days: 30)),
      isOnline: true,
    );
    final pi = SessionRecord(
      id: 'pi',
      name: 'pi',
      host: '100.64.0.2',
      port: 22,
      username: 'pi',
      keyFingerprint: 'SHA256:def456...',
      connectionZARcents: ZARcents.fromDouble(0.50).value,
      lastConnected: DateTime.now().subtract(const Duration(days: 2)),
      createdAt: DateTime.now().subtract(const Duration(days: 60)),
      isOnline: true,
    );
    final pcSession = SessionRecord(
      id: 'pc',
      name: 'pc',
      host: '100.64.0.3',
      port: 22,
      username: 'user',
      keyFingerprint: 'SHA256:ghi789...',
      connectionZARcents: ZARcents.fromDouble(1.00).value,
      lastConnected: DateTime.now().subtract(const Duration(days: 5)),
      createdAt: DateTime.now().subtract(const Duration(days: 90)),
      isOnline: false,
    );
    final cordon = SessionRecord(
      id: 'cordon',
      name: 'cordon',
      host: '100.64.0.4',
      port: 22,
      username: 'agent',
      keyFingerprint: 'SHA256:jkl012...',
      connectionZARcents: ZARcents.fromDouble(0.25).value,
      lastConnected: DateTime.now().subtract(const Duration(days: 3)),
      createdAt: DateTime.now().subtract(const Duration(days: 45)),
      isOnline: true,
    );

    _persistencePort.upsert(opencode);
    _persistencePort.upsert(pi);
    _persistencePort.upsert(pcSession);
    _persistencePort.upsert(cordon);

    _savedSessions.addAll([opencode, pi, pcSession, cordon]);
  }

  // --- Widget build ---

  @override
  Widget build(BuildContext context) {
    final tri = TriTheme.of(_currentTheme);

    return MaterialApp(
      title: 'pc_mobile_ssh_Console',
      theme: tri.toThemeData(),
      darkTheme: tri.toThemeData(),
      themeMode: ThemeMode.values[_currentTheme.index],
      home: _ConsoleDashboard(
        savedSessions: _savedSessions,
        sessionPort: _sessionPort,
        auditPort: _auditPort,
        onThemeChanged: (mode) => setState(() => _currentTheme = mode),
        currentTheme: _currentTheme,
      ),
    );
  }
}

/// Console dashboard with session profile grid and quick controls.
class _ConsoleDashboard extends StatefulWidget {
  final List<SessionRecord> savedSessions;
  final SessionControlPort sessionPort;
  final AuditPort auditPort;
  final ValueChanged<TriThemeMode> onThemeChanged;
  final TriThemeMode currentTheme;

  const _ConsoleDashboard({
    required this.savedSessions,
    required this.sessionPort,
    required this.auditPort,
    required this.onThemeChanged,
    required this.currentTheme,
  });

  @override
  State<_ConsoleDashboard> createState() => _ConsoleDashboardState();
}

class _ConsoleDashboardState extends State<_ConsoleDashboard> {
  late TriThemeMode _mode;
  late ScrollController _scroll;

  @override
  void initState() {
    super.initState();
    _mode = widget.currentTheme;
    _scroll = ScrollController();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tri = TriTheme.of(_mode);
    final Color bg = tri.background;
    final Color onBg = tri.onBackground;

    return Scaffold(
      appBar: AppBar(
        title: const Text('pc_mobile_ssh_Console'),
        actions: [
          // Tri-theme selector
          PopupMenuButton<TriThemeMode>(
            initialValue: _mode,
            onSelected: (mode) {
              setState(() => _mode = mode);
              widget.onThemeChanged(mode);
            },
            itemBuilder: (_) => [
              const PopupMenuItem(
                value: TriThemeMode.dark,
                child: Text('Dark'),
              ),
              const PopupMenuItem(
                value: TriThemeMode.light,
                child: Text('Light'),
              ),
              const PopupMenuItem(
                value: TriThemeMode.highContrastAAA,
                child: Text('High Contrast AAA'),
              ),
              const PopupMenuItem(
                value: TriThemeMode.calm,
                child: Text('Calm Mode'),
              ),
            ],
          ),
          // Calm mode toggle
          CalmModeToggle(
            onModeChanged: (mode) {
              setState(() => _mode = mode);
              widget.onThemeChanged(mode);
            },
          ),
        ],
      ),
      body: ColoredContainer(
        color: bg,
        child: SingleChildScrollView(
          controller: _scroll,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Saved session profiles grid
              Text(
                'Saved Sessions (${widget.savedSessions.length})',
                style: TextStyle(
                  color: onBg,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: widget.savedSessions.map((session) => _SessionCard(
                  session: session,
                  onConnect: _onConnect,
                  theme: tri,
                )).toList(),
              ),
              const SizedBox(height: 24),
              // ZAR costs summary
              Text(
                'Total connection cost: ${widget.savedSessions.fold(
                    ZARcents(0), (sum, s) => sum.add(ZARcents(s.connectionZARcents))).value} cents',
                style: TextStyle(color: tri.onPrimary),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _onConnect(SessionRecord session) async {
    await widget.sessionPort.connect(
      Endpoint(
        host: session.host,
        port: session.port,
        fingerprint: session.keyFingerprint,
      ),
      session.id,
    );
    // Audit the connection event
    await widget.auditPort.export('json');
  }
}

/// Individual session profile card.
class _SessionCard extends StatelessWidget {
  final SessionRecord session;
  final Future<void> Function(SessionRecord) onConnect;
  final TriTheme theme;

  const _SessionCard({
    required this.session,
    required this.onConnect,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    final tri = theme;
    final Color cardBg = tri.surface;
    final Color onCard = tri.onScaffold;
    final Color accent = tri.primary;

    return Card(
      color: cardBg,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            // Session icon/profiling
            CircleAvatar(
              backgroundColor: accent,
              child: Text(
                session.name[0].toUpperCase(),
                style: TextStyle(color: cardBg),
              ),
            ),
            const SizedBox(width: 12),
            // Session details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    session.name,
                    style: TextStyle(
                      color: onCard,
                      fontWeight: FontWeight.w500,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${session.host}:${session.port}',
                    style: TextStyle(
                      color: onCard.withValues(alpha: 0.6),
                      fontSize: 11,
                    ),
                  ),
                  const SizedBox(height: 2),
                  // Connection cost badge
                  Chip(
                    label: Text(
                      '${session.connectionZARcents}¢',
                      style: TextStyle(color: cardBg, fontSize: 10),
                    ),
                    backgroundColor: accent,
                  ),
                ],
              ),
            ),
            // Connect button
            ElevatedButton.icon(
              onPressed: () => onConnect(session),
              icon: const Icon(Icons.link, size: 16),
              label: const Text('Connect'),
              style: ElevatedButton.styleFrom(
                backgroundColor: accent,
                foregroundColor: tri.onPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Mock approval port implementation.
class _MockApprovalPort implements ApprovalPort {
  int _counter = 0;

  @override
  Stream<ApprovalRequest> get approvalRequests => _requestStream;

  late final _requestStream = Stream<ApprovalRequest>.periodic(
    const Duration(seconds: 5),
    (_) {
      final idx = _counter++;
      return ApprovalRequest(
        requestId: 'req_$idx',
        agentName: ['opencode', 'pc', 'cordon'][idx % 3],
        action: ['file_write', 'command_execute', 'sandbox_op'][idx % 3],
        payloadSummary: 'Agent request payload summary $idx',
        timestamp: DateTime.now(),
      );
    },
  );

  @override
  Future<void> respond(ApprovalRequest req, ApprovalDecision decision) async {
    // Mock response
  }
}