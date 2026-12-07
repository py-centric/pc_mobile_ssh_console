/// Core domain models for pc_mobile_ssh_console.
/// Defines DTOs for sessions, peers, approvals, audit entries, and currency.
/// Uses integer ZAR cents for offline-first money handling.

/// Represents a saved SSH session profile.
class SessionRecord {
  final String id;
  final String name;
  final String host;
  final int port;
  final String username;
  final String keyFingerprint;
  final int connectionZARcents; // cost in integer cents (offline-first)
  final DateTime lastConnected;
  final DateTime createdAt;
  final bool isOnline;

  SessionRecord({
    required this.id,
    required this.name,
    required this.host,
    required this.port,
    required this.username,
    required this.keyFingerprint,
    required this.connectionZARcents,
    required this.lastConnected,
    required this.createdAt,
    this.isOnline = false,
  });

  factory SessionRecord.fromMap(Map<String, dynamic> map) {
    return SessionRecord(
      id: map['id'] as String,
      name: map['name'] as String,
      host: map['host'] as String,
      port: map['port'] as int,
      username: map['username'] as String,
      keyFingerprint: map['keyFingerprint'] as String,
      connectionZARcents: map['connectionZARcents'] as int,
      lastConnected: DateTime.parse(map['lastConnected'] as String),
      createdAt: DateTime.parse(map['createdAt'] as String),
      isOnline: map['isOnline'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'host': host,
      'port': port,
      'username': username,
      'keyFingerprint': keyFingerprint,
      'connectionZARcents': connectionZARcents,
      'lastConnected': lastConnected.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
      'isOnline': isOnline,
    };
  }

  @override
  String toString() => 'SessionRecord(id: $name, host: $host, cents: $connectionZARcents)';
}

/// Represents a NetBird mesh peer for discovery.
class NetBirdPeer {
  final String peerId;
  final String displayName;
  final String endpoint;
  final bool isOnline;

  NetBirdPeer({
    required this.peerId,
    required this.displayName,
    required this.endpoint,
    required this.isOnline,
  });

  factory NetBirdPeer.fromMap(Map<String, dynamic> map) {
    return NetBirdPeer(
      peerId: map['peerId'] as String,
      displayName: map['displayName'] as String,
      endpoint: map['endpoint'] as String,
      isOnline: map['isOnline'] as bool,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'peerId': peerId,
      'displayName': displayName,
      'endpoint': endpoint,
      'isOnline': isOnline,
    };
  }

  @override
  String toString() => 'NetBirdPeer(peerId: $peerId, name: $displayName, online: $isOnline)';
}

/// Represents an approval request from a remote agent.
class ApprovalRequest {
  final String requestId;
  final String agentName; // opencode | pc | cordon
  final String action; // file_write | command_execute | sandbox_op
  final String payloadSummary;
  final DateTime timestamp;

  ApprovalRequest({
    required this.requestId,
    required this.agentName,
    required this.action,
    required this.payloadSummary,
    required this.timestamp,
  });

  factory ApprovalRequest.fromMap(Map<String, dynamic> map) {
    return ApprovalRequest(
      requestId: map['requestId'] as String,
      agentName: map['agentName'] as String,
      action: map['action'] as String,
      payloadSummary: map['payloadSummary'] as String,
      timestamp: DateTime.parse(map['timestamp'] as String),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'requestId': requestId,
      'agentName': agentName,
      'action': action,
      'payloadSummary': payloadSummary,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  @override
  String toString() =>
      'ApprovalRequest(id: $requestId, agent: $agentName, action: $action)';
}

/// Approval decision for agent actions.
enum ApprovalDecision { approve, reject, defer }

/// Audit log entry for compliance and debugging.
class AuditEntry {
  final String id;
  final String sessionId;
  final String eventType; // connect | disconnect | command | file_write | approval
  final String details;
  final int zARcents; // cost impact in integer cents
  final DateTime timestamp;

  AuditEntry({
    required this.id,
    required this.sessionId,
    required this.eventType,
    required this.details,
    required this.zARcents,
    required this.timestamp,
  });

  factory AuditEntry.fromMap(Map<String, dynamic> map) {
    return AuditEntry(
      id: map['id'] as String,
      sessionId: map['sessionId'] as String,
      eventType: map['eventType'] as String,
      details: map['details'] as String,
      zARcents: map['zARcents'] as int,
      timestamp: DateTime.parse(map['timestamp'] as String),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'sessionId': sessionId,
      'eventType': eventType,
      'details': details,
      'zARcents': zARcents,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  @override
  String toString() => 'AuditEntry(event: $eventType, cents: $zARcents, ts: $timestamp)';
}

/// South African Rand in integer cents for offline-first money handling.
/// 1 ZAR = 100 cents, stored as int to avoid floating-point issues.
class ZARcents {
  final int value; // always non-negative, represents cents

  ZARcents(this.value);

  factory ZARcents.fromDouble(double dollars) {
    final cents = (dollars * 100).round();
    return ZARcents(cents < 0 ? 0 : cents);
  }

  double toDouble() => value / 100.0;

  ZARcents add(ZARcents other) => ZARcents(value + other.value);
  ZARcents subtract(ZARcents other) => ZARcents(value - other.value < 0 ? 0 : value - other.value);
  bool get isZero => value == 0;

  @override
  String toString() => 'R\$ ${value / 100.0}';
}

/// SSH endpoint identifier for host validation.
class Endpoint {
  final String host;
  final int port;
  final String fingerprint;

  Endpoint({required this.host, required this.port, required this.fingerprint});

  factory Endpoint.fromString(String spec) {
    final parts = spec.split(':');
    final host = parts[0];
    final port = parts.length > 1 ? int.parse(parts[1]) : 22;
    final fingerprint = parts.length > 2 ? parts[2] : '';
    return Endpoint(host: host, port: port, fingerprint: fingerprint);
  }

  @override
  String toString() => '$host:$port';
}

/// Session handle reference for in-progress connections.
class SessionHandle {
  final String id;
  SessionHandle(this.id);
  @override
  String toString() => 'SessionHandle<$id>';
}

/// WireGuard connection endpoint resolved from a NetBird peer.
class WireGuardEndpoint {
  final String address;
  final String peerId;
  WireGuardEndpoint(this.address, this.peerId);
  @override
  String toString() => 'WireGuardEndpoint($address->$peerId)';
}

/// Raw session for SSH engine adapter.
class RawSession {
  final String sessionId;
  RawSession({required this.sessionId});
  @override
  String toString() => 'RawSession<$sessionId>';
}