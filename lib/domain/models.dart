enum FleetEnvironment {
  all('All Fleets', 'ALL'),
  productionZa('Production-ZA', 'PROD-ZA'),
  stagingEu('Staging-EU', 'STG-EU'),
  edgeCpt('Edge-CPT', 'EDGE-CPT');

  const FleetEnvironment(this.label, this.shortCode);
  final String label;
  final String shortCode;
}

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
    this.status = 'connected',
    this.environment = FleetEnvironment.productionZa,
    this.bastionJump = 'bastion-za-01.netbird.selfhosted',
    this.region = 'af-south-1',
    this.keyFingerprint = 'ED25519-SK SHA256:9xK2vP8mQ4rL1zT7wN3c',
    this.certTtlMinutes = 412,
    this.tags = const <String>[],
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
  final FleetEnvironment environment;
  final String bastionJump;
  final String region;
  final String keyFingerprint;
  final int certTtlMinutes;
  final List<String> tags;

  bool get isNetBirdMesh =>
      host.startsWith('100.') || host.endsWith('.netbird.selfhosted');

  String get effectiveMeshIp => meshIp.isNotEmpty ? meshIp : host;
}

class TerminalLine {
  const TerminalLine(this.text, {this.isError = false, this.timestamp});
  final String text;
  final bool isError;
  final String? timestamp;
}

class VaultCredential {
  const VaultCredential({
    required this.id,
    required this.name,
    required this.algorithm,
    required this.fingerprint,
    required this.hardwareBacked,
    required this.touchRequired,
    required this.status,
    required this.expiresIn,
    required this.scope,
  });

  final String id;
  final String name;
  final String algorithm;
  final String fingerprint;
  final bool hardwareBacked;
  final bool touchRequired;
  final String status;
  final String expiresIn;
  final String scope;

  VaultCredential copyWith({String? status, String? expiresIn}) {
    return VaultCredential(
      id: id,
      name: name,
      algorithm: algorithm,
      fingerprint: fingerprint,
      hardwareBacked: hardwareBacked,
      touchRequired: touchRequired,
      status: status ?? this.status,
      expiresIn: expiresIn ?? this.expiresIn,
      scope: scope,
    );
  }
}

class AuditLogEntry {
  const AuditLogEntry({
    required this.id,
    required this.timestampUtc,
    required this.principal,
    required this.hostLabel,
    required this.bastion,
    required this.action,
    required this.result,
    required this.receiptSha,
  });

  final String id;
  final String timestampUtc;
  final String principal;
  final String hostLabel;
  final String bastion;
  final String action;
  final String result;
  final String receiptSha;
}

class RunbookSnippet {
  const RunbookSnippet({
    required this.id,
    required this.title,
    required this.category,
    required this.command,
    required this.description,
    required this.riskLevel,
  });

  final String id;
  final String title;
  final String category;
  final String command;
  final String description;
  final String riskLevel;
}

class SftpEntry {
  const SftpEntry({
    required this.name,
    required this.path,
    required this.isDirectory,
    required this.permissions,
    required this.owner,
    required this.sizeBytes,
    required this.modifiedAt,
    this.previewContent = '',
  });

  final String name;
  final String path;
  final bool isDirectory;
  final String permissions;
  final String owner;
  final int sizeBytes;
  final String modifiedAt;
  final String previewContent;
}
