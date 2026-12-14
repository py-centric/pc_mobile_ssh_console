import 'package:flutter/material.dart';
import '../../domain/models.dart';
import '../theme.dart';

class VaultManagementView extends StatelessWidget {
  const VaultManagementView({
    super.key,
    required this.palette,
    required this.credentials,
    required this.auditLog,
    required this.onRenewCredential,
    required this.onRevokeCredential,
  });

  final PycPalette palette;
  final List<VaultCredential> credentials;
  final List<AuditLogEntry> auditLog;
  final ValueChanged<String> onRenewCredential;
  final ValueChanged<String> onRevokeCredential;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final activeCount = credentials
        .where((c) => c.status == 'Active' || c.status == 'Valid')
        .length;
    final hardwareCount = credentials.where((c) => c.hardwareBacked).length;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Session & Key Vault Management',
            style: TextStyle(
              color: p.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Hardware-backed Ed25519-SK posture, short-lived Bastion CA certificates, and immutable session audit trail.',
            style: TextStyle(color: p.textMuted, fontSize: 13),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: <Widget>[
              _PostureCard(
                p: p,
                title: 'Active Credentials',
                value: '$activeCount / ${credentials.length}',
                subtitle: 'Zero standing static RSA keys',
                accent: p.primary,
              ),
              _PostureCard(
                p: p,
                title: 'Hardware-Backed Keys',
                value: '$hardwareCount YubiKey',
                subtitle: 'FIDO2 physical touch enforced',
                accent: p.success,
              ),
              _PostureCard(
                p: p,
                title: 'CA Cert Max TTL',
                value: '08h 00m',
                subtitle: 'Auto-expiring Bastion SSH CA',
                accent: p.info,
              ),
              _PostureCard(
                p: p,
                title: 'Audited Sessions',
                value: '${auditLog.length} events',
                subtitle: 'SHA-256 tamper-evident receipts',
                accent: p.warning,
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            'Keys & Short-Lived Certificates',
            style: TextStyle(
              color: p.textPrimary,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          ...credentials.map((cred) => _buildCredentialRow(p, cred)),
          const SizedBox(height: 22),
          Text(
            'Immutable Session Audit Log',
            style: TextStyle(
              color: p.textPrimary,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: p.border, width: p.borderWidth),
            ),
            child: Column(
              children: auditLog.asMap().entries.map((entry) {
                final idx = entry.key;
                final item = entry.value;
                final isBlocked = item.result == 'BLOCKED';
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    border: idx == auditLog.length - 1
                        ? null
                        : Border(bottom: BorderSide(color: p.border)),
                  ),
                  child: Row(
                    children: <Widget>[
                      SizedBox(
                        width: 170,
                        child: Text(
                          item.timestampUtc,
                          style: TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 11,
                            fontFeatures: kTabularNums,
                            color: p.textMuted,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              '${item.action}  (${item.hostLabel})',
                              style: TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: p.textPrimary,
                              ),
                            ),
                            Text(
                              'Principal: ${item.principal}  |  Bastion: ${item.bastion}  |  SHA: ${item.receiptSha}',
                              style: TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 11,
                                fontFeatures: kTabularNums,
                                color: p.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: (isBlocked ? p.danger : p.success)
                              .withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(
                            color: isBlocked ? p.danger : p.success,
                          ),
                        ),
                        child: Text(
                          item.result,
                          style: TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: isBlocked ? p.danger : p.success,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCredentialRow(PycPalette p, VaultCredential cred) {
    final isRevoked = cred.status == 'Revoked';
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: p.border, width: p.borderWidth),
      ),
      child: Row(
        children: <Widget>[
          Icon(
            cred.hardwareBacked ? Icons.usb_rounded : Icons.badge_outlined,
            color: isRevoked ? p.danger : p.primary,
            size: 22,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Text(
                      cred.name,
                      style: TextStyle(
                        color: p.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: (isRevoked ? p.danger : p.success)
                            .withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        cred.status.toUpperCase(),
                        style: TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: isRevoked ? p.danger : p.success,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${cred.algorithm}  |  ${cred.fingerprint}',
                  style: TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 11,
                    fontFeatures: kTabularNums,
                    color: p.textSecondary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Scope: ${cred.scope}  |  TTL: ${cred.expiresIn}  |  Touch: ${cred.touchRequired ? "Required" : "Optional"}',
                  style: TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 11,
                    fontFeatures: kTabularNums,
                    color: p.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          OutlinedButton(
            onPressed: () => onRenewCredential(cred.id),
            style: OutlinedButton.styleFrom(
              foregroundColor: p.primary,
              side: BorderSide(color: p.primary),
            ),
            child: const Text('Renew Cert'),
          ),
          const SizedBox(width: 8),
          TextButton(
            onPressed: isRevoked ? null : () => onRevokeCredential(cred.id),
            child: Text(
              'Revoke',
              style: TextStyle(color: isRevoked ? p.textMuted : p.danger),
            ),
          ),
        ],
      ),
    );
  }
}

class _PostureCard extends StatelessWidget {
  const _PostureCard({
    required this.p,
    required this.title,
    required this.value,
    required this.subtitle,
    required this.accent,
  });

  final PycPalette p;
  final String title;
  final String value;
  final String subtitle;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 240,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: p.border, width: p.borderWidth),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            title,
            style: TextStyle(
              color: p.textMuted,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              color: accent,
              fontSize: 20,
              fontWeight: FontWeight.w700,
              fontFeatures: kTabularNums,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: TextStyle(color: p.textSecondary, fontSize: 11),
          ),
        ],
      ),
    );
  }
}
