/// Hexagonal Architecture Ports for pc_mobile_ssh_console.
/// Driver (inbound) ports: UI -> Repository
/// Driven (outbound) ports: Repository -> external systems

import 'dart:typed_data';

import 'package:pc_mobile_ssh_console/domain/models.dart';

// Driver port: NetBird mesh peer discovery.
abstract class MeshDiscoveryPort {
  /// Exposes NetBird mesh peer list to UI as a stream.
  Stream<NetBirdPeer> discoverPeers();
}

// Driver port: Full SSH session lifecycle control.
abstract class SessionControlPort {
  /// Establish SSH connection to a peer with key reference.
  Future<SessionHandle> connect(Endpoint peer, String keyRef);
  /// Send terminal input to an active session.
  void sendInput(SessionHandle handle, String input);
  /// Resize terminal buffer dimensions.
  void resize(SessionHandle handle, int width, int height);
  /// Gracefully disconnect an active session.
  void disconnect(SessionHandle handle);
}

// Driver port: Agent approval workflow UI.
abstract class ApprovalPort {
  /// Stream of approval requests from remote agents.
  Stream<ApprovalRequest> get approvalRequests;
  /// Respond to an approval request (approve/reject/defer).
  Future<void> respond(ApprovalRequest req, ApprovalDecision decision);
}

// Driver port: Local audit trail access.
abstract class AuditPort {
  /// Stream of audit entries from local storage.
  Stream<AuditEntry> get auditLog;
  /// Export audit log to a format (JSON/CSV).
  Future<void> export(String format);
}

// Driven port: Raw SSH protocol implementation.
abstract class SshEnginePort {
  /// Perform SSH handshake to establish a raw session.
  Future<RawSession> handshake(Endpoint endpoint, String keyRef);
  /// Read stream of byte data from the session.
  Stream<ByteData> read();
  /// Write byte data to the SSH session.
  void write(SessionHandle handle, ByteData data);
  /// Close the SSH session and release resources.
  void close(RawSession session);
}

// Driven port: Hardware-backed key operations.
abstract class KeyStorePort {
  /// Get or create a hardware-backed key reference by ID.
  Future<String> getOrCreate(String keyId);
  /// Sign data with a hardware-backed key.
  Future<List<int>> sign(String keyRef, List<int> data);
  /// Delete a key reference from the keystore.
  void delete(String keyRef);
}

// Driven port: Mesh connectivity (NetBird resolution/updates).
abstract class NetBirdPort {
  /// Stream of peer info updates from the WireGuard mesh.
  Stream<WireGuardEndpoint> get peerUpdates;
  /// Resolve a NetBird peer ID to a connection endpoint.
  Future<Endpoint> resolve(String peerId);
}

// Driven port: SQLite session/audit persistence.
abstract class PersistencePort {
  /// Upsert a session record into local SQLite.
  Future<void> upsert(SessionRecord record);
  /// Query session records filtered by name/state.
  Future<List<SessionRecord>> query({String? name, bool? online});
  /// Upsert an audit entry into local SQLite.
  Future<void> upsertAudit(AuditEntry entry);
  /// Query audit entries filtered by type/range.
  Future<List<AuditEntry>> queryAudit({String? eventType, DateTime? from, DateTime? to});
}