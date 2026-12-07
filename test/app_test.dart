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

  testWidgets('SSH Console renders profiles and command bar', (tester) async {
    await tester.pumpWidget(const PycMobileSshApp());
    expect(find.text('PyCentric Mobile SSH Console'), findsOneWidget);
    expect(find.text('Run'), findsOneWidget);
  });
}
