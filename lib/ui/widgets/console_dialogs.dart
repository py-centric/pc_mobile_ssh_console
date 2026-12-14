import 'package:flutter/material.dart';
import '../theme.dart';

Future<void> showShortcutsDialog(BuildContext context, PycPalette p) {
  const shortcuts = <List<String>>[
    <String>['?', 'Open Keyboard Shortcuts reference'],
    <String>['Alt + 1', 'Switch to SSH Terminal Console'],
    <String>['Alt + 2', 'Switch to Host Inventory & Bastion Profiles'],
    <String>['Alt + 3', 'Switch to Session & Key Vault'],
    <String>['Alt + 4', 'Switch to Snippet & Runbook Library'],
    <String>['Alt + 5', 'Switch to SFTP File Browser'],
    <String>['Alt + 6', 'Switch to Console Settings'],
    <String>['Ctrl + \\', 'Toggle Side-by-Side Split Pane'],
    <String>['Ctrl + L', 'Clear active terminal viewport'],
    <String>['Esc', 'Close active modal or dialog'],
  ];

  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: p.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: p.borderStrong, width: p.borderWidth),
      ),
      title: Row(
        children: <Widget>[
          Icon(Icons.keyboard_outlined, color: p.primary, size: 20),
          const SizedBox(width: 10),
          Text(
            'Keyboard Shortcuts',
            style: TextStyle(
              color: p.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: shortcuts.map((row) {
              return Container(
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: p.border, width: 1),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        row[1],
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: p.textSecondary, fontSize: 13),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: p.surfaceElevated,
                        borderRadius: BorderRadius.circular(5),
                        border: Border.all(color: p.borderStrong),
                      ),
                      child: Text(
                        row[0],
                        style: TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          fontFeatures: kTabularNums,
                          color: p.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: Text('Close', style: TextStyle(color: p.primary)),
        ),
      ],
    ),
  );
}

Future<void> showOnboardingDialog(
  BuildContext context,
  PycPalette p, {
  required VoidCallback onJumpToVault,
  required VoidCallback onJumpToHosts,
}) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: p.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: p.borderStrong, width: p.borderWidth),
      ),
      title: Row(
        children: <Widget>[
          Icon(Icons.shield_outlined, color: p.primary, size: 22),
          const SizedBox(width: 10),
          Text(
            'Bastion Fleet Quickstart',
            style: TextStyle(
              color: p.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 520,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'Zero-trust SSH access across NetBird mesh fleets with hardware-backed Ed25519 keys and short-lived certificates.',
              style:
                  TextStyle(color: p.textSecondary, fontSize: 13, height: 1.5),
            ),
            const SizedBox(height: 16),
            _OnboardingStep(
              p: p,
              step: '01',
              title: 'Verify Hardware Key & Certificate TTL',
              subtitle:
                  'Inspect YubiKey 5C Ed25519-SK posture and Bastion CA certificates in Key Vault.',
            ),
            const SizedBox(height: 10),
            _OnboardingStep(
              p: p,
              step: '02',
              title: 'Select NetBird Mesh Host & Bastion Jump',
              subtitle:
                  'Filter Production-ZA, Staging-EU, or Edge-CPT nodes enforcing 100.64.0.0/10 policy.',
            ),
            const SizedBox(height: 10),
            _OnboardingStep(
              p: p,
              step: '03',
              title: 'Operate Split-Pane Terminal, Runbooks & SFTP',
              subtitle:
                  'Run audited commands side-by-side, inspect remote files, or queue commands offline.',
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () {
            Navigator.of(ctx).pop();
            onJumpToVault();
          },
          child: Text('Inspect Key Vault',
              style: TextStyle(color: p.textSecondary)),
        ),
        TextButton(
          onPressed: () {
            Navigator.of(ctx).pop();
            onJumpToHosts();
          },
          child: Text('Browse Hosts', style: TextStyle(color: p.textSecondary)),
        ),
        FilledButton(
          onPressed: () => Navigator.of(ctx).pop(),
          style: FilledButton.styleFrom(
            backgroundColor: p.primary,
            foregroundColor: p.onPrimary,
          ),
          child: const Text('Start Session'),
        ),
      ],
    ),
  );
}

class _OnboardingStep extends StatelessWidget {
  const _OnboardingStep({
    required this.p,
    required this.step,
    required this.title,
    required this.subtitle,
  });

  final PycPalette p;
  final String step;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: p.surfaceElevated,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: p.border, width: p.borderWidth),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: p.primarySoft,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: p.primary),
            ),
            child: Text(
              step,
              style: TextStyle(
                fontFamily: 'monospace',
                fontSize: 12,
                fontWeight: FontWeight.w700,
                fontFeatures: kTabularNums,
                color: p.primary,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style:
                      TextStyle(color: p.textMuted, fontSize: 12, height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
