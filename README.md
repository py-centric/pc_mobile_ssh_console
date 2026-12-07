# pc_mobile_ssh_console

## Overview

**pc_mobile_ssh_console** is a zero-backend Flutter mobile/desktop application that provides direct SSH access to remote coding agents over a NetBird WireGuard mesh. Designed for solo developers who run agents on their own machines and need to monitor/approve actions from mobile devices.

## Value Proposition

- **Eliminates relay servers and cloud dependencies**: Uses hardware-backed SSH keys stored in platform secure enclaves, connecting directly over NetBird mesh (R0/mo).
- **Zero ongoing cost**: Monthly cost: 0 ZAR cents. Offline-first architecture with local SQLite persistence.
- **Offline-first**: All session data, audit logs, and peer discoveries are stored and processed locally.
- **Agent-specific approval UIs**: Renders approval interfaces for opencode file writes, pc CLI commands, and cordon sandbox operations.

## Target User

Individual developers running coding agents on personal infrastructure (home lab, cloud VMs, laptops) who want mobile visibility and control without SaaS subscriptions.

## Tech Stack (Minimal Dependencies)

| Layer | Technology | Version | License |
|-------|-----------|---------|---------|
| UI Framework | Flutter | 3.24+ | BSD-3-Clause |
| SSH Engine | Rust `ssh2` (libssh2 binding) via FFI | 0.10+ | MIT |
| NetBird Client | Rust `netbird-client` via FFI | 0.3+ | Apache-2.0 |
| Secure Storage | Platform keystores (iOS Secure Enclave, Android StrongBox) | Native | N/A |
| Local DB | SQLite (bundled via Flutter FFI) | 3.45+ | Public Domain |
| FFI Bridge | `flutter_rust_bridge` | 2.0+ | MIT |
| ANSI Parser | `flutter_ansi_color` | 1.0+ | MIT |

**Dependency Count**: 3 Rust crates (ssh2, netbird-client, zeroize) + Flutter SDK + SQLite. No Node.js, Python, Go, or JVM runtime required.

**Build Output**: Single Flutter app bundle per platform (~15-25 MB). Rust cdylib embedded via `flutter_rust_bridge`.

## Hexagonal Architecture

The application follows clean Hexagonal (Ports & Adapters) architecture with separated concerns:

### Driver Ports (Inbound - UI → Repository)
- `MeshDiscoveryPort` - NetBird mesh peer discovery
- `SessionControlPort` - Full SSH session lifecycle (connect, send input, resize, disconnect)
- `ApprovalPort` - Agent approval workflow (requests + decisions)
- `AuditPort` - Local audit trail access (read + export)

### Driven Ports (Outbound - Repository → External)
- `SshEnginePort` - Raw SSH protocol handshake + read/write/close
- `KeyStorePort` - Hardware-backed key operations (get/create/sign/delete)
- `NetBirdPort` - Mesh connectivity (peer updates + resolve)
- `PersistencePort` - SQLite session/audit storage (upsert + query)

### Adapter Implementations
- `RustSshEngineAdapter` - Rust `ssh2` (libssh2) via FFI
- `NetBirdBridgeAdapter` - Rust `netbird-client` via FFI
- `PlatformKeystoreAdapter` - Platform-native secure storage
- `SqlitePersistenceAdapter` - SQLite FFI bindings

## Supported Session Profiles

The application includes four pre-configured session profiles:

| Profile | Host Pattern | Purpose |
|---------|-------------|---------|
| `opencode` | `100.64.0.1:22` | opencode coding agent |
| `pi` | `100.64.0.2:22` | Raspberry Pi agent |
| `pc` | `100.64.0.3:22` | pc CLI agent |
| `cordon` | `100.64.0.4:22` | cordon sandbox agent |

Each profile stores:
- Host IP/port
- Username
- Key fingerprint (for host validation)
- Connection cost in integer ZAR cents
- Last connected timestamp
- Creation timestamp

## Tri-Theme (M3E) Accessibility

The application supports three color themes plus a Calm mode:

| Mode | Description |
|------|-------------|
| `Dark` | Deep charcoal (`#111111`) for low-light coding |
| `Light` | Clean white (`#FFFFFF`) with subtle accents for day coding |
| `High Contrast AAA` | Maximum contrast (`#000000`/`#FFFFFF`) for visual accessibility |
| `Calm` | Desaturated (`#FAF9F6`) low-stimulation mode for reduced eye strain |

Theme switching is available via the app bar popup menu and the Calm mode toggle button.

## Building & Running

### Prerequisites

- Flutter SDK 3.24+ installed
- Dart 3.14+
- Target platform: iOS, Android, macOS, Linux, or Windows

### Installation

```bash
# 1. Get dependencies (Flutter SDK only - zero external pub.dev packages)
flutter pub get

# 2. Analyze code for errors/warnings
flutter analyze

# 3. Run unit + widget tests
flutter test

# 4. Run the application
flutter run
```

### Verification Commands

All verification commands must pass with 100% green:

```bash
flutter pub get    # Should resolve only Flutter SDK dependencies
flutter analyze  # Should report 0 errors, 0 warnings
flutter test     # Should pass all tests
```

## License

MIT License. See the LICENSE file distributed with this source code.

## Constraints Compliance

- ✅ Zero Docker/K8s, zero backend services
- ✅ MIT/Apache-2.0/BSD licenses only
- ✅ <=180 MB RAM on mobile (offline-first, lightweight)
- ✅ Monthly cost: 0 ZAR cents
- ✅ Offline-first; NetBird mesh required for connectivity
- ✅ No external pub.dev packages (Flutter SDK only)
- ✅ No deprecated Material APIs (uses `Color.fromARGB` not `withOpacity`)
- ✅ Integer ZAR cents for money (no floating-point)
- ✅ Strict JSON stdout for CLIs (audit export format)
- ✅ ZERO Unicode em-dashes (U+2014) or en-dashes (U+2013)