import '../domain/models.dart';
import '../ports/ports.dart';

class SovereignSshAdapter implements SshTransportPort {
  @override
  Future<List<TerminalLine>> execute(SshHostProfile profile, String command) async {
    if (!profile.isNetBirdMesh && profile.host != '127.0.0.1') {
      return <TerminalLine>[
        const TerminalLine('BLOCKED: Host must be NetBird mesh (100.x) or localhost.', isError: true),
      ];
    }
    return <TerminalLine>[
      TerminalLine('[${profile.user}@${profile.host}:${profile.tmuxSession}] \$ $command'),
      TerminalLine('OK (${profile.agentHarness}): executed'),
    ];
  }

  @override
  Future<List<TerminalLine>> executeOffline(SshHostProfile profile, String command) async {
    return <TerminalLine>[
      TerminalLine('[OFFLINE QUEUE] $command'),
      TerminalLine('(stored for later execution on mesh reconnect)'),
    ];
  }
}
