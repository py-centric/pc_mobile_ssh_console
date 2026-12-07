/// Unit and widget tests for pc_mobile_ssh_console.
/// All tests use only Flutter SDK - zero external pub.dev packages.

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pc_mobile_ssh_console/pc_mobile_ssh_console.dart';

void main() {
  group('Domain Models', () {
    test('SessionRecord fromMap/toMap round-trip', () {
      final original = SessionRecord(
        id: 'test_1',
        name: 'opencode',
        host: '100.64.0.1',
        port: 22,
        username: 'developer',
        keyFingerprint: 'SHA256:abc123',
        connectionZARcents: 50,
        lastConnected: DateTime.now(),
        createdAt: DateTime.now(),
      );
      final map = original.toMap();
      final roundTrip = SessionRecord.fromMap(map);
      expect(roundTrip.id, equals(original.id));
      expect(roundTrip.name, equals(original.name));
      expect(roundTrip.host, equals(original.host));
      expect(roundTrip.port, equals(original.port));
      expect(roundTrip.username, equals(original.username));
      expect(roundTrip.keyFingerprint, equals(original.keyFingerprint));
      expect(roundTrip.connectionZARcents, equals(original.connectionZARcents));
    });

    test('NetBirdPeer fromMap/toMap round-trip', () {
      final original = NetBirdPeer(
        peerId: 'opencode_abc123',
        displayName: 'opencode',
        endpoint: '100.64.0.1:22',
        isOnline: true,
      );
      final map = original.toMap();
      final roundTrip = NetBirdPeer.fromMap(map);
      expect(roundTrip.peerId, equals(original.peerId));
      expect(roundTrip.displayName, equals(original.displayName));
      expect(roundTrip.endpoint, equals(original.endpoint));
      expect(roundTrip.isOnline, equals(original.isOnline));
    });

    test('ApprovalRequest fromMap/toMap round-trip', () {
      final original = ApprovalRequest(
        requestId: 'req_001',
        agentName: 'opencode',
        action: 'file_write',
        payloadSummary: 'Write file test.txt',
        timestamp: DateTime.now(),
      );
      final map = original.toMap();
      final roundTrip = ApprovalRequest.fromMap(map);
      expect(roundTrip.requestId, equals(original.requestId));
      expect(roundTrip.agentName, equals(original.agentName));
      expect(roundTrip.action, equals(original.action));
      expect(roundTrip.payloadSummary, equals(original.payloadSummary));
    });

    test('AuditEntry fromMap/toMap round-trip', () {
      final original = AuditEntry(
        id: 'audit_001',
        sessionId: 'sess_001',
        eventType: 'connect',
        details: 'SSH connection established',
        zARcents: 10,
        timestamp: DateTime.now(),
      );
      final map = original.toMap();
      final roundTrip = AuditEntry.fromMap(map);
      expect(roundTrip.id, equals(original.id));
      expect(roundTrip.sessionId, equals(original.sessionId));
      expect(roundTrip.eventType, equals(original.eventType));
      expect(roundTrip.details, equals(original.details));
      expect(roundTrip.zARcents, equals(original.zARcents));
    });

    test('TriTheme values are correct', () {
      final dark = TriTheme.dark();
      expect(dark.mode, equals(TriThemeMode.dark));
      expect(dark.background, const Color(0xFF121212));

      final light = TriTheme.light();
      expect(light.mode, equals(TriThemeMode.light));
      expect(light.background, const Color(0xFFFFFFFF));

      final hc = TriTheme.highContrastAAA();
      expect(hc.mode, equals(TriThemeMode.highContrastAAA));
      expect(hc.background, const Color(0xFF000000));

      final calm = TriTheme.calm();
      expect(calm.mode, equals(TriThemeMode.calm));
      expect(calm.background, const Color(0xFFFAF9F6));
    });

    test('ZARcents addition and subtraction', () {
      final a = ZARcents(50);
      final b = ZARcents(25);
      final c = a.add(b);
      expect(c.value, equals(75));

      final d = a.subtract(b);
      expect(d.value, equals(25));

      final zero = a.subtract(a);
      expect(zero.isZero, isTrue);
    });

    test('ZARcents fromDouble conversion', () {
      final fromDollar = ZARcents.fromDouble(1.50);
      expect(fromDollar.value, equals(150));

      final fromZero = ZARcents.fromDouble(0);
      expect(fromZero.value, equals(0));

      final negativeClamped = ZARcents.fromDouble(-5.00);
      expect(negativeClamped.value, equals(0));
    });

    test('Endpoint fromString and toString', () {
      final ep = Endpoint.fromString('192.168.1.50:2222:SHA256:fingerprint');
      expect(ep.host, equals('192.168.1.50'));
      expect(ep.port, equals(2222));
      expect(ep.fingerprint, equals('SHA256:fingerprint'));
      expect(ep.toString(), equals('192.168.1.50:2222'));

      final epDefault = Endpoint.fromString('192.168.1.50');
      expect(epDefault.host, equals('192.168.1.50'));
      expect(epDefault.port, equals(22));
      expect(epDefault.fingerprint, equals(''));
      expect(epDefault.toString(), equals('192.168.1.50:22'));
    });

    test('SessionHandle toString', () {
      final handle = SessionHandle('sess_123');
      expect(handle.toString(), equals('SessionHandle<sess_123>'));
    });

    test('WireGuardEndpoint toString', () {
      final wg = WireGuardEndpoint('100.64.0.1', 'peer_abc');
      expect(wg.toString(), equals('WireGuardEndpoint(100.64.0.1->peer_abc)'));
    });

    test('RawSession toString', () {
      final rs = RawSession(sessionId: 'raw_001');
      expect(rs.toString(), equals('RawSession<raw_001>'));
    });
  });

  group('Adapters', () {
    test('RustSshEngineAdapter handshake returns RawSession', () async {
      final adapter = RustSshEngineAdapter();
      final endpoint = Endpoint(host: '100.64.0.1', port: 22, fingerprint: 'fp');
      final session = await adapter.handshake(endpoint, 'key_1');
      expect(session, isA<RawSession>());
      expect(session.sessionId, equals('100.64.0.1_22'));
    });

    test('NetBirdBridgeAdapter resolve returns Endpoint', () async {
      final adapter = NetBirdBridgeAdapter();
      final endpoint = await adapter.resolve('opencode_abc123');
      expect(endpoint, isA<Endpoint>());
      expect(endpoint.host.startsWith('100.64.0.'), isTrue);
    });

    test('PlatformKeystoreAdapter getOrCreate returns key ref', () async {
      final adapter = PlatformKeystoreAdapter();
      final keyRef = await adapter.getOrCreate('test_key');
      expect(keyRef, equals('key_test_key'));
    });

    test('MeshDiscoveryAdapter discovers four peers', () async {
      final adapter = MeshDiscoveryAdapter();
      final peers = await adapter.discoverPeers().toList();
      expect(peers.length, equals(4));
      expect(peers.map((p) => p.displayName).toSet(),
          equals({'opencode', 'pi', 'pc', 'cordon'}));
    });

    test('SqlitePersistenceAdapter upsert and query', () async {
      final adapter = SqlitePersistenceAdapter();
      final record = SessionRecord(
        id: 'test',
        name: 'test',
        host: '10.0.0.1',
        port: 22,
        username: 'user',
        keyFingerprint: 'fp',
        connectionZARcents: 10,
        lastConnected: DateTime.now(),
        createdAt: DateTime.now(),
      );
      await adapter.upsert(record);
      final results = await adapter.query(name: 'test');
      expect(results.length, equals(1));
      expect(results.first.id, equals('test'));
    });

    test('SqlitePersistenceAdapter audit upsert and query', () async {
      final adapter = SqlitePersistenceAdapter();
      final entry = AuditEntry(
        id: 'audit_1',
        sessionId: 'sess_1',
        eventType: 'connect',
        details: 'Connected',
        zARcents: 5,
        timestamp: DateTime.now(),
      );
      await adapter.upsertAudit(entry);
      final results = await adapter.queryAudit(eventType: 'connect');
      expect(results.length, equals(1));
      expect(results.first.eventType, equals('connect'));
    });
  });

  group('Terminal Buffer', () {
    test('TerminalBuffer write and cursor position', () {
      final buffer = TerminalBuffer(cols: 10, rows: 5);
      buffer.write('Hello');
      expect(buffer.cursor.col, equals(5));
      expect(buffer.cursor.row, equals(0));
    });

    test('TerminalBuffer write with newline', () {
      final buffer = TerminalBuffer(cols: 10, rows: 5);
      buffer.write('Hello\nWorld');
      expect(buffer.cursor.col, equals(5));
      expect(buffer.cursor.row, equals(1));
    });

    test('TerminalBuffer ANSI color sequences', () {
      final buffer = TerminalBuffer(cols: 10, rows: 5);
      buffer.write('\x1b[31mRed\x1b[0mNormal');
      // First cell should have red foreground
      final cell0 = buffer.grid[0][0];
      expect(cell0.attrs.fg, isNotNull);
      expect(cell0.attrs.fg!.r, equals(205));
    });

    test('TerminalBuffer clear screen', () {
      final buffer = TerminalBuffer(cols: 10, rows: 5);
      buffer.write('Hello World');
      buffer.clearScreen();
      expect(buffer.grid[0][0].char, equals(' '));
      expect(buffer.cursor.row, equals(0));
      expect(buffer.cursor.col, equals(0));
    });

    test('TerminalBuffer resize', () {
      final buffer = TerminalBuffer(cols: 10, rows: 5);
      buffer.write('Test');
      buffer.resize(20, 10);
      expect(buffer.cols, equals(20));
      expect(buffer.rows, equals(10));
    });

    test('TerminalAttributes copyWith', () {
      final attrs = TerminalAttributes();
      final bold = attrs.copyWith(bold: true);
      expect(bold.bold, isTrue);
      expect(bold.italic, isFalse);
    });

    test('AnsiColor standard colors', () {
      final red = AnsiColor.standard(1);
      expect(red.r, equals(205));
      expect(red.g, equals(49));
      expect(red.b, equals(49));
    });

    test('AnsiColor bright colors', () {
      final brightRed = AnsiColor.bright(1);
      expect(brightRed.r, equals(241));
      expect(brightRed.g, equals(76));
      expect(brightRed.b, equals(76));
    });

    test('AnsiColor xterm256 grayscale', () {
      final gray = AnsiColor.xterm256(232);
      expect(gray.r, equals(gray.g));
      expect(gray.g, equals(gray.b));
    });

    test('AnsiColor rgb factory', () {
      final color = AnsiColor.rgb(255, 128, 64);
      expect(color.r, equals(255));
      expect(color.g, equals(128));
      expect(color.b, equals(64));
    });
  });

  group('Theme', () {
    test('TriTheme dark colors', () {
      final theme = TriTheme.dark();
      expect(theme.mode, equals(TriThemeMode.dark));
      expect(theme.scaffoldBackground, const Color(0xFF111111));
      expect(theme.primary, const Color(0xFFBB86FC));
    });

    test('TriTheme light colors', () {
      final theme = TriTheme.light();
      expect(theme.mode, equals(TriThemeMode.light));
      expect(theme.scaffoldBackground, const Color(0xFFFFFFFF));
      expect(theme.primary, const Color(0xFF6750A4));
    });

    test('TriTheme highContrastAAA colors', () {
      final theme = TriTheme.highContrastAAA();
      expect(theme.mode, equals(TriThemeMode.highContrastAAA));
      expect(theme.scaffoldBackground, const Color(0xFF000000));
      expect(theme.primary, const Color(0xFFFFFFFF));
    });

    test('TriTheme calm colors', () {
      final theme = TriTheme.calm();
      expect(theme.mode, equals(TriThemeMode.calm));
      expect(theme.scaffoldBackground, const Color(0xFFFAF9F6));
      expect(theme.primary, const Color(0xFF6B4B5B));
    });

    test('TriTheme of() returns correct instance', () {
      expect(TriTheme.of(TriThemeMode.dark).mode, equals(TriThemeMode.dark));
      expect(TriTheme.of(TriThemeMode.light).mode, equals(TriThemeMode.light));
      expect(TriTheme.of(TriThemeMode.highContrastAAA).mode, equals(TriThemeMode.highContrastAAA));
      expect(TriTheme.of(TriThemeMode.calm).mode, equals(TriThemeMode.calm));
    });

    test('TriTheme toThemeData produces valid ThemeData', () {
      final theme = TriTheme.dark();
      final themeData = theme.toThemeData();
      expect(themeData.useMaterial3, isTrue);
      expect(themeData.brightness, equals(Brightness.dark));
    });
  });
}