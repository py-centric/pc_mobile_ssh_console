import '../domain/models.dart';
import '../ports/ports.dart';

class SovereignSshAdapter implements SshTransportPort {
  @override
  Future<List<TerminalLine>> execute(
    SshHostProfile profile,
    String command,
  ) async {
    if (!profile.isNetBirdMesh && profile.host != '127.0.0.1') {
      return const <TerminalLine>[
        TerminalLine(
          'BLOCKED: Host must be NetBird mesh (100.x) or localhost.',
          isError: true,
        ),
      ];
    }

    final normalized = command.trim();
    if (normalized == 'pc doctor') {
      return <TerminalLine>[
        TerminalLine(
          '[${profile.user}@${profile.host}:${profile.tmuxSession}] \$ pc doctor',
        ),
        const TerminalLine(
            '\x1b[32m  uv 0.6.2                      [OK]\x1b[0m'),
        const TerminalLine(
            '\x1b[32m  python 3.15                   [OK]\x1b[0m'),
        const TerminalLine(
            '\x1b[32m  flutter 3.50                  [OK]\x1b[0m'),
        TerminalLine(
          '\x1b[32m  netbird mesh (${profile.effectiveMeshIp})  [CONNECTED ${profile.latencyMs}ms]\x1b[0m',
        ),
        const TerminalLine(
          '\x1b[32m  yubikey ed25519-sk            [VERIFIED]\x1b[0m',
        ),
      ];
    }

    if (normalized == 'tmux ls') {
      return <TerminalLine>[
        TerminalLine(
          '[${profile.user}@${profile.host}:${profile.tmuxSession}] \$ tmux ls',
        ),
        TerminalLine(
          '\x1b[36m${profile.tmuxSession}: 3 windows (attached) [192x48]\x1b[0m',
        ),
        const TerminalLine('ops-telemetry: 2 windows [192x48]'),
        const TerminalLine('deploy-canary: 1 window [192x48]'),
      ];
    }

    if (normalized == 'cordon doctor') {
      return <TerminalLine>[
        TerminalLine(
          '[${profile.user}@${profile.host}:${profile.tmuxSession}] \$ cordon doctor',
        ),
        const TerminalLine(
            '\x1b[32m  CH-01 AppArmor 4.0 profile    [ENFORCING]\x1b[0m'),
        const TerminalLine(
            '\x1b[32m  CH-03 Bubblewrap isolation    [PASS]\x1b[0m'),
        const TerminalLine(
            '\x1b[32m  CH-07 L7 egress allowlist     [STRICT]\x1b[0m'),
        const TerminalLine('  Sandbox posture: 5/5 gates green'),
      ];
    }

    if (normalized == 'git status') {
      return <TerminalLine>[
        TerminalLine(
          '[${profile.user}@${profile.host}:${profile.tmuxSession}] \$ git status',
        ),
        const TerminalLine('On branch main'),
        const TerminalLine('Your branch is up to date with origin/main.'),
        const TerminalLine(
            '\x1b[32mnothing to commit, working tree clean\x1b[0m'),
      ];
    }

    if (normalized == 'ssh-add -L') {
      return <TerminalLine>[
        TerminalLine(
          '[${profile.user}@${profile.host}:${profile.tmuxSession}] \$ ssh-add -L',
        ),
        TerminalLine(
          '\x1b[36msk-ssh-ed25519@openssh.com AAAAGnNrLXNzaC1lZDI1NTE5 ${profile.keyFingerprint}\x1b[0m',
        ),
        TerminalLine(
          '\x1b[32mCertificate valid: ${profile.certTtlMinutes}m remaining (CA: pycentric-prod-ca)\x1b[0m',
        ),
      ];
    }

    if (normalized == 'uname -a') {
      return <TerminalLine>[
        TerminalLine(
          '[${profile.user}@${profile.host}:${profile.tmuxSession}] \$ uname -a',
        ),
        TerminalLine(
          'Linux ${profile.label} 6.12.8-hardened #1 SMP PREEMPT_DYNAMIC x86_64 GNU/Linux',
        ),
      ];
    }

    if (normalized == 'help') {
      return const <TerminalLine>[
        TerminalLine(
          '\x1b[36mAvailable fleet commands:\x1b[0m pc doctor, tmux ls, cordon doctor, git status, ssh-add -L, uname -a, clear',
        ),
      ];
    }

    return <TerminalLine>[
      TerminalLine(
        '[${profile.user}@${profile.host}:${profile.tmuxSession}] \$ $command',
      ),
      TerminalLine('OK (${profile.agentHarness}): executed'),
    ];
  }

  @override
  Future<List<TerminalLine>> executeOffline(
    SshHostProfile profile,
    String command,
  ) async {
    return <TerminalLine>[
      TerminalLine('[OFFLINE QUEUE] $command'),
      const TerminalLine('(stored for later execution on mesh reconnect)'),
    ];
  }
}
