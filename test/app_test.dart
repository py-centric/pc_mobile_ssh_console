import 'package:flutter_test/flutter_test.dart';
import 'package:pc_mobile_ssh_console/adapters/adapters.dart';
import 'package:pc_mobile_ssh_console/domain/models.dart';
import 'package:pc_mobile_ssh_console/main.dart';

void main() {
  test('SovereignSshAdapter permits NetBird mesh and blocks public IPs', () async {
    final ssh = SovereignSshAdapter();
    const mesh = SshHostProfile(id: '1', label: 'Mesh', host: '100.64.0.5', user: 'v', tmuxSession: 'main');
    const pub = SshHostProfile(id: '2', label: 'Public', host: '8.8.8.8', user: 'v', tmuxSession: 'main');

    final ok = await ssh.execute(mesh, 'pc doctor');
    expect(ok.any((l) => l.isError), isFalse);

    final blocked = await ssh.execute(pub, 'pc doctor');
    expect(blocked.first.isError, isTrue);
  });

  test('SovereignSshAdapter queues offline commands and preserves host mesh metadata', () async {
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
    expect(profile.latencyMs, 12);
    expect(profile.status, 'connected');

    final offline = await ssh.executeOffline(profile, 'pi --mode rpc');
    expect(offline.first.text, contains('OFFLINE QUEUE'));
    expect(offline.first.text, contains('pi --mode rpc'));
  });

  testWidgets('SSH Console renders profiles and command bar', (tester) async {
    await tester.pumpWidget(const PycMobileSshApp());
    expect(find.text('PyCentric Mobile SSH Console'), findsOneWidget);
    expect(find.text('Run'), findsOneWidget);
  });
}
