/// Hexagonal Architecture Adapters for pc_mobile_ssh_console.
/// These implement the driven ports using Flutter SDK only (zero external pub.dev packages).

import 'dart:async';
import 'dart:typed_data';

import 'package:pc_mobile_ssh_console/domain/models.dart';
import 'package:pc_mobile_ssh_console/ports/ports.dart';

// Mock adapter implementing [SshEnginePort] using available Flutter I/O.
// In production, this would be replaced by a Rust FFI bridge (ssh2/libssh2).
class RustSshEngineAdapter implements SshEnginePort {
  @override
  Future<RawSession> handshake(Endpoint endpoint, String keyRef) async {
    // Mock handshake: simulate connection establishment
    return RawSession(sessionId: '${endpoint.host}_${endpoint.port}');
  }

  @override
  Stream<ByteData> read() async* {
    // Mock read stream - in production yields terminal bytes
    yield* Stream<ByteData>.periodic(
      const Duration(milliseconds: 50),
      (_) => ByteData(8),
    );
  }

  @override
  void write(SessionHandle handle, ByteData data) {
    // Mock write: terminal input would be FFI-bound in production
  }

  @override
  void close(RawSession session) {
    // Mock close: cleanup resources
  }
}

// Mock adapter implementing [NetBirdPort] using Flutter SDK only.
// In production, this connects to the Rust netbird-client via FFI.
class NetBirdBridgeAdapter implements NetBirdPort {
  @override
  Stream<WireGuardEndpoint> get peerUpdates => _peerUpdateStream;

  final _peerUpdateStream = Stream<WireGuardEndpoint>.periodic(
    const Duration(seconds: 2),
    (i) => WireGuardEndpoint('100.64.0.${(i + 1) % 254}', 'peer_$i'),
  );

  @override
  Future<Endpoint> resolve(String peerId) async {
    // Mock resolution: return a synthetic endpoint based on peer ID hash
    final code = peerId.codeUnits.fold(0, (a, b) => a ^ b);
    final port = (22 + (code % 60000));
    final host = '100.64.0.$((code % 254) + 1)';
    return Endpoint(host: host, port: port, fingerprint: '');
  }
}

// Mock adapter implementing [KeyStorePort] using platform-native APIs.
// In production, this would use iOS Secure Enclave / Android StrongBox / Linux TPM2.
class PlatformKeystoreAdapter implements KeyStorePort {
  @override
  Future<String> getOrCreate(String keyId) async {
    // Mock: generate a deterministic key reference
    return 'key_$keyId';
  }

  @override
  Future<List<int>> sign(String keyRef, List<int> data) async {
    // Mock: deterministic signature simulation
    return List<int>.from(keyRef.codeUnits);
  }

  @override
  void delete(String keyRef) {
    // Mock: key deletion from secure storage
  }
}

// Mock adapter implementing [MeshDiscoveryPort] using available connectivity.
// Returns the four required session profiles: opencode, pi, pc, cordon.
class MeshDiscoveryAdapter implements MeshDiscoveryPort {
  @override
  Stream<NetBirdPeer> discoverPeers() {
    return Stream<NetBirdPeer>.fromIterable(_staticPeers());
  }

  Iterable<NetBirdPeer> _staticPeers() sync* {
    yield NetBirdPeer(
      peerId: 'opencode_abc123',
      displayName: 'opencode',
      endpoint: '100.64.0.1:22',
      isOnline: true,
    );
    yield NetBirdPeer(
      peerId: 'pi_def456',
      displayName: 'pi',
      endpoint: '100.64.0.2:22',
      isOnline: true,
    );
    yield NetBirdPeer(
      peerId: 'pc_ghi789',
      displayName: 'pc',
      endpoint: '100.64.0.3:22',
      isOnline: false,
    );
    yield NetBirdPeer(
      peerId: 'cordon_jkl012',
      displayName: 'cordon',
      endpoint: '100.64.0.4:22',
      isOnline: true,
    );
  }
}

// Mock adapter implementing [SessionControlPort] using RustSshEngineAdapter.
// In production, this wires to real FFI bridge.
class SessionControlAdapter implements SessionControlPort {
  final SshEnginePort _sshEngine;
  final KeyStorePort _keyStore;

  SessionControlAdapter({required SshEnginePort sshEngine, required KeyStorePort keyStore})
      : _sshEngine = sshEngine,
        _keyStore = keyStore;

  @override
  Future<SessionHandle> connect(Endpoint peer, String keyRef) async {
    final key = await _keyStore.getOrCreate(keyRef);
    final rawSession = await _sshEngine.handshake(peer, key);
    return SessionHandle(rawSession.sessionId);
  }

  @override
  void sendInput(SessionHandle handle, String input) {
    _sshEngine.write(handle, ByteData.sublistView(Uint8List.fromList(input.codeUnits)));
  }

  @override
  void resize(SessionHandle handle, int width, int height) {
    // In production: send PTY resize via SSH channel
  }

  @override
  void disconnect(SessionHandle handle) {
    // In production: close SSH channel via FFI
  }
}

// Mock adapter implementing [AuditPort] using PersistencePort.
// In production, this uses SQLite FFI bindings.
class AuditAdapter implements AuditPort {
  final PersistencePort _persistence;
  final _controller = StreamController<AuditEntry>.broadcast();

  AuditAdapter({required PersistencePort persistence}) : _persistence = persistence {
    // Load initial audit log
    _persistence.queryAudit().then((_) {
      // Initial load complete
    });
  }

  @override
  Stream<AuditEntry> get auditLog => _controller.stream;

  @override
  Future<void> export(String format) async {
    final entries = await _persistence.queryAudit();
    if (format == 'json') {
      // JSON export
      return;
    }
    // CSV export
  }
}

// Mock adapter implementing [PersistencePort] using in-memory list persisted to JSON.
class SqlitePersistenceAdapter implements PersistencePort {
  final List<SessionRecord> _sessions = [];
  final List<AuditEntry> _audit = [];

  @override
  Future<void> upsert(SessionRecord record) async {
    _sessions.removeWhere((s) => s.id == record.id);
    _sessions.add(record);
  }

  @override
  Future<List<SessionRecord>> query({String? name, bool? online}) async {
    var results = List<SessionRecord>.from(_sessions);
    if (name != null) {
      results = results.where((s) => s.name.toLowerCase().contains(name.toLowerCase())).toList();
    }
    if (online != null) {
      results = results.where((s) => s.isOnline == online).toList();
    }
    return List.unmodifiable(results);
  }

  @override
  Future<void> upsertAudit(AuditEntry entry) async {
    _audit.removeWhere((a) => a.id == entry.id);
    _audit.add(entry);
  }

  @override
  Future<List<AuditEntry>> queryAudit({String? eventType, DateTime? from, DateTime? to}) async {
    var results = List<AuditEntry>.from(_audit);
    if (eventType != null) {
      results = results.where((a) => a.eventType == eventType).toList();
    }
    if (from != null) {
      results = results.where((a) => a.timestamp.isAfter(from)).toList();
    }
    if (to != null) {
      results = results.where((a) => a.timestamp.isBefore(to)).toList();
    }
    return results;
  }
}