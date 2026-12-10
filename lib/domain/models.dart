class SshHostProfile {
  const SshHostProfile({
    required this.id,
    required this.label,
    required this.host,
    required this.user,
    required this.tmuxSession,
    this.port = 22,
    this.agentHarness = 'opencode',
    this.meshIp = '',
    this.latencyMs = 0,
    this.status = 'disconnected',
  });

  final String id;
  final String label;
  final String host;
  final String user;
  final String tmuxSession;
  final int port;
  final String agentHarness;
  final String meshIp;
  final int latencyMs;
  final String status;

  bool get isNetBirdMesh => host.startsWith('100.') || host.endsWith('.netbird.selfhosted');
}

class TerminalLine {
  const TerminalLine(this.text, {this.isError = false});
  final String text;
  final bool isError;
}
