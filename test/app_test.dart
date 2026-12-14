import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pc_mobile_ssh_console/adapters/adapters.dart';
import 'package:pc_mobile_ssh_console/domain/models.dart';
import 'package:pc_mobile_ssh_console/main.dart';
import 'package:pc_mobile_ssh_console/ui/theme.dart';

void main() {
  test('SovereignSshAdapter permits NetBird mesh and blocks public IPs',
      () async {
    final ssh = SovereignSshAdapter();
    const mesh = SshHostProfile(
      id: '1',
      label: 'Mesh',
      host: '100.64.0.5',
      user: 'v',
      tmuxSession: 'main',
    );
    const pub = SshHostProfile(
      id: '2',
      label: 'Public',
      host: '8.8.8.8',
      user: 'v',
      tmuxSession: 'main',
    );

    final ok = await ssh.execute(mesh, 'pc doctor');
    expect(ok.any((l) => l.isError), isFalse);

    final blocked = await ssh.execute(pub, 'pc doctor');
    expect(blocked.first.isError, isTrue);
  });

  test(
      'SovereignSshAdapter supports enterprise diagnostic commands and offline queue',
      () async {
    final ssh = SovereignSshAdapter();
    const profile = SshHostProfile(
      id: '3',
      label: 'Pi Workstation',
      host: '100.64.0.21',
      user: 'v',
      tmuxSession: 'pi',
      agentHarness: 'pi',
      meshIp: '100.64.0.21',
      latencyMs: 12,
      status: 'connected',
    );
    expect(profile.isNetBirdMesh, isTrue);

    final cordon = await ssh.execute(profile, 'cordon doctor');
    expect(cordon.any((l) => l.text.contains('AppArmor 4.0')), isTrue);

    final keys = await ssh.execute(profile, 'ssh-add -L');
    expect(keys.any((l) => l.text.contains('sk-ssh-ed25519')), isTrue);

    final offline = await ssh.executeOffline(profile, 'pi --mode rpc');
    expect(offline.first.text, contains('OFFLINE QUEUE'));
    expect(offline.first.text, contains('pi --mode rpc'));
  });

  test(
      'PycPalette exposes Obsidian Dark, Daylight Ivory, and High Contrast AAA tokens',
      () {
    final dark = PycPalette.of(PycThemeMode.dark);
    final light = PycPalette.of(PycThemeMode.light);
    final hc = PycPalette.of(PycThemeMode.highContrast);

    expect(dark.canvas, const Color(0xFF0B0F19));
    expect(light.canvas, const Color(0xFFF8F7FC));
    expect(hc.canvas, const Color(0xFF000000));
    expect(hc.borderWidth, 2.0);
  });

  testWidgets(
      'SSH Console renders enterprise chrome without Calm Mode and supports all views',
      (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(const PycMobileSshApp());
    await tester.pumpAndSettle();

    expect(find.text('PyCentric Mobile SSH Console'), findsOneWidget);
    expect(find.text('Run'), findsOneWidget);
    expect(find.textContaining('Calm Mode'), findsNothing);

    // Toggle split pane
    await tester.tap(find.text('Split Pane'));
    await tester.pumpAndSettle();
    expect(find.text('Single Pane'), findsOneWidget);

    // Navigate to Hosts Inventory
    await tester.tap(find.text('Hosts'));
    await tester.pumpAndSettle();
    expect(find.text('Host Inventory & Bastion Jump Profiles'), findsOneWidget);

    // Navigate to Key Vault
    await tester.tap(find.text('Key Vault'));
    await tester.pumpAndSettle();
    expect(find.text('Session & Key Vault Management'), findsOneWidget);
    expect(find.text('Immutable Session Audit Log'), findsOneWidget);

    // Navigate to Runbooks
    await tester.tap(find.text('Runbooks'));
    await tester.pumpAndSettle();
    expect(find.text('Snippet & Runbook Library'), findsOneWidget);

    // Navigate to SFTP
    await tester.tap(find.text('SFTP'));
    await tester.pumpAndSettle();
    expect(find.text('SFTP File Browser'), findsOneWidget);

    // Navigate to Settings
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Console & Bastion Settings'), findsOneWidget);

    // Open Keyboard Shortcuts dialog
    await tester.tap(find.text('View Keyboard Shortcuts (?)'));
    await tester.pumpAndSettle();
    expect(find.text('Keyboard Shortcuts'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
  });
}
