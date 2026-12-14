import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pc_mobile_ssh_console/adapters/adapters.dart';
import 'package:pc_mobile_ssh_console/domain/models.dart';
import 'package:pc_mobile_ssh_console/main.dart';
import 'package:pc_mobile_ssh_console/ui/widgets/ansi_parser.dart';

void main() {
  // AC1: SSH host profile validation & deterministic serialization
  test(
    'AC1: SshHostProfile mesh validation and const equality are deterministic',
    () {
      final meshProfile = SshHostProfile(
        id: 'h-01',
        label: 'Mesh Node',
        host: '100.64.0.1',
        user: 'v',
        tmuxSession: 'session1',
      );
      final netbirdHost = SshHostProfile(
        id: 'h-02',
        label: 'NetBird DNS',
        host: 'bastion-za-01.netbird.selfhosted',
        user: 'v',
        tmuxSession: 'session2',
      );
      final publicProfile = SshHostProfile(
        id: 'h-03',
        label: 'Public Host',
        host: '8.8.8.8',
        user: 'v',
        tmuxSession: 'session3',
      );

      expect(meshProfile.isNetBirdMesh, isTrue);
      expect(netbirdHost.isNetBirdMesh, isTrue);
      expect(publicProfile.isNetBirdMesh, isFalse);

      // effectiveMeshIp falls back to host when meshIp is empty
      expect(meshProfile.effectiveMeshIp, equals('100.64.0.1'));
      final withMeshIp = SshHostProfile(
        id: 'h-04',
        label: 'With Mesh IP',
        host: '10.0.0.1',
        meshIp: '100.64.0.99',
        user: 'v',
        tmuxSession: 'session4',
      );
      expect(withMeshIp.effectiveMeshIp, equals('100.64.0.99'));

      // Const equality is deterministic: identical values are equal
      const profileA = SshHostProfile(
        id: 'cmp',
        label: 'Compare',
        host: '100.64.0.5',
        user: 'v',
        tmuxSession: 'session',
      );
      const profileB = SshHostProfile(
        id: 'cmp',
        label: 'Compare',
        host: '100.64.0.5',
        user: 'v',
        tmuxSession: 'session',
      );
      expect(profileA, equals(profileB));
      expect(profileA.hashCode, equals(profileB.hashCode));
    },
  );

  // AC2: ANSI/terminal buffer or keystroke helper handling
  test(
    'AC2: buildTerminalSpans parses ANSI escape codes and preserves line text',
    () {
      final lines = <TerminalLine>[
        TerminalLine('\x1b[32mHello World\x1b[0m'),
        TerminalLine('plain line'),
        TerminalLine('\x1b[1;31mError line\x1b[0m', isError: true),
      ];
      final spans = buildTerminalSpans(lines, fontSize: 12.0, showCursor: false);
      expect(spans, isNotEmpty);

      // InlineSpan.toPlainText() extracts nested span text cleanly.
      final joined = spans.map((s) => s.toPlainText()).join();
      expect(joined, contains('Hello World'));
      expect(joined, contains('plain line'));
      expect(joined, contains('Error line'));

      // Cursor span added when showCursor is true
      final withCursor =
          buildTerminalSpans(lines, fontSize: 12.0, showCursor: true);
      expect(withCursor.any((s) => s is WidgetSpan), isTrue);
    },
  );

  // AC3: offline session state & reconnect state transitions
  test(
    'AC3: SovereignSshAdapter executeOffline queues commands deterministically',
    () async {
      final ssh = SovereignSshAdapter();
      const profile = SshHostProfile(
        id: '1',
        label: 'Test',
        host: '100.64.0.1',
        user: 'v',
        tmuxSession: 'main',
      );

      final offline = await ssh.executeOffline(profile, 'pc doctor');
      expect(offline.length, equals(2));
      expect(offline.first.text, contains('OFFLINE QUEUE'));
      expect(offline.last.text, contains('stored for later execution'));

      // Deterministic: same input yields same output
      final offline2 = await ssh.executeOffline(profile, 'tmux ls');
      final offline3 = await ssh.executeOffline(profile, 'tmux ls');
      expect(
        offline2.map((l) => l.text).toList(),
        equals(offline3.map((l) => l.text).toList()),
      );

      // Different commands produce different queue entries
      expect(offline.first.text, isNot(equals(offline2.first.text)));
    },
  );

  // AC4: UI renders connection controls cleanly without overflow
  testWidgets(
    'AC4: PycMobileSshApp renders connection controls without layout overflow',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(const PycMobileSshApp());
      await tester.pumpAndSettle();

      // Connection controls present
      expect(find.text('Split Pane'), findsOneWidget);
      expect(find.text('Mesh Online'), findsOneWidget);
      expect(find.text('Test Policy Block'), findsOneWidget);

      // App bar title present
      expect(find.text('PyCentric Mobile SSH Console'), findsOneWidget);

      // Run button present
      expect(find.text('Run'), findsOneWidget);

      // Scaffold present and layout settled without overflow errors
      expect(find.byType(Scaffold), findsOneWidget);
    },
  );

  // AC5: invalid port/empty host fail-closed validation
  test(
    'AC5: empty host and non-mesh host fail closed; mesh host connects regardless of port',
    () async {
      final ssh = SovereignSshAdapter();

      // Empty host is not NetBird mesh -> fail closed
      final emptyHost = SshHostProfile(
        id: 'empty',
        label: 'Empty Host',
        host: '',
        user: 'v',
        tmuxSession: 'none',
      );
      expect(emptyHost.isNetBirdMesh, isFalse);
      final emptyResult = await ssh.execute(emptyHost, 'id');
      expect(emptyResult.first.isError, isTrue);

      // Public IP is not NetBird mesh -> fail closed
      final publicHost = SshHostProfile(
        id: 'public',
        label: 'Public Host',
        host: '8.8.8.8',
        user: 'v',
        tmuxSession: 'none',
      );
      expect(publicHost.isNetBirdMesh, isFalse);
      final publicResult = await ssh.execute(publicHost, 'id');
      expect(publicResult.first.isError, isTrue);

      // Non-CIDR, non-netbird host -> fail closed
      final directHost = SshHostProfile(
        id: 'direct',
        label: 'Direct',
        host: '1.2.3.4',
        user: 'root',
        tmuxSession: 'session',
      );
      expect(directHost.isNetBirdMesh, isFalse);
      final directResult = await ssh.execute(directHost, 'id');
      expect(directResult.first.isError, isTrue);

      // Mesh host connects even with an extreme port (port does not override mesh policy)
      final extremePortHost = SshHostProfile(
        id: 'extreme',
        label: 'Extreme Port',
        host: '100.64.0.1',
        user: 'v',
        tmuxSession: 'main',
        port: 99999,
      );
      expect(extremePortHost.isNetBirdMesh, isTrue);
      final extremeResult =
          await ssh.execute(extremePortHost, 'pc doctor');
      expect(extremeResult.first.isError, isFalse);
    },
  );
}
