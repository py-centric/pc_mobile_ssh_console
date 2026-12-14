import 'package:flutter/material.dart';
import '../theme.dart';

class ConsoleSettingsView extends StatelessWidget {
  const ConsoleSettingsView({
    super.key,
    required this.palette,
    required this.themeMode,
    required this.terminalFontSize,
    required this.enforceNetBirdCidr,
    required this.requireHardwareTouch,
    required this.offlineQueueMode,
    required this.onThemeChanged,
    required this.onFontSizeChanged,
    required this.onEnforceCidrChanged,
    required this.onRequireTouchChanged,
    required this.onOfflineQueueChanged,
    required this.onOpenOnboarding,
    required this.onOpenShortcuts,
  });

  final PycPalette palette;
  final PycThemeMode themeMode;
  final double terminalFontSize;
  final bool enforceNetBirdCidr;
  final bool requireHardwareTouch;
  final bool offlineQueueMode;
  final ValueChanged<PycThemeMode> onThemeChanged;
  final ValueChanged<double> onFontSizeChanged;
  final ValueChanged<bool> onEnforceCidrChanged;
  final ValueChanged<bool> onRequireTouchChanged;
  final ValueChanged<bool> onOfflineQueueChanged;
  final VoidCallback onOpenOnboarding;
  final VoidCallback onOpenShortcuts;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Console & Bastion Settings',
            style: TextStyle(
              color: p.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Configure appearance, cryptographic transport posture, NetBird CIDR policy, and operator ergonomics.',
            style: TextStyle(color: p.textMuted, fontSize: 13),
          ),
          const SizedBox(height: 18),
          _SectionCard(
            p: p,
            title: 'Appearance & Typography',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Enterprise Color Theme',
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: PycThemeMode.values.map((mode) {
                    final selected = themeMode == mode;
                    return ChoiceChip(
                      label: Text(mode.label),
                      selected: selected,
                      onSelected: (_) => onThemeChanged(mode),
                      selectedColor: p.primarySoft,
                      backgroundColor: p.surfaceElevated,
                      side: BorderSide(color: selected ? p.primary : p.border),
                      labelStyle: TextStyle(
                        color: selected ? p.primary : p.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                Row(
                  children: <Widget>[
                    Text(
                      'Terminal Font Size: ${terminalFontSize.toInt()} px',
                      style: TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 13,
                        fontFeatures: kTabularNums,
                        color: p.textPrimary,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Slider(
                        value: terminalFontSize,
                        min: 11,
                        max: 17,
                        divisions: 6,
                        activeColor: p.primary,
                        onChanged: onFontSizeChanged,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _SectionCard(
            p: p,
            title: 'Security & Mesh Transport Policy',
            child: Column(
              children: <Widget>[
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    'Enforce NetBird Mesh CIDR (100.64.0.0/10)',
                    style: TextStyle(color: p.textPrimary, fontSize: 13),
                  ),
                  subtitle: Text(
                    'Blocks direct SSH connections to public IPv4 addresses.',
                    style: TextStyle(color: p.textMuted, fontSize: 12),
                  ),
                  value: enforceNetBirdCidr,
                  activeThumbColor: p.primary,
                  onChanged: onEnforceCidrChanged,
                ),
                Divider(color: p.border),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    'Require YubiKey FIDO2 Physical Touch',
                    style: TextStyle(color: p.textPrimary, fontSize: 13),
                  ),
                  subtitle: Text(
                    'Enforces Ed25519-SK hardware confirmation on every bastion jump.',
                    style: TextStyle(color: p.textMuted, fontSize: 12),
                  ),
                  value: requireHardwareTouch,
                  activeThumbColor: p.primary,
                  onChanged: onRequireTouchChanged,
                ),
                Divider(color: p.border),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    'Offline Command Queue Mode',
                    style: TextStyle(color: p.textPrimary, fontSize: 13),
                  ),
                  subtitle: Text(
                    'Buffers signed commands locally when NetBird mesh connectivity is intermittent.',
                    style: TextStyle(color: p.textMuted, fontSize: 12),
                  ),
                  value: offlineQueueMode,
                  activeThumbColor: p.primary,
                  onChanged: onOfflineQueueChanged,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _SectionCard(
            p: p,
            title: 'Operator Guides & Reference',
            child: Wrap(
              spacing: 12,
              runSpacing: 12,
              children: <Widget>[
                OutlinedButton.icon(
                  onPressed: onOpenOnboarding,
                  icon: const Icon(Icons.shield_outlined, size: 16),
                  label: const Text('Launch Bastion Quickstart'),
                ),
                OutlinedButton.icon(
                  onPressed: onOpenShortcuts,
                  icon: const Icon(Icons.keyboard_outlined, size: 16),
                  label: const Text('View Keyboard Shortcuts (?)'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.p,
    required this.title,
    required this.child,
  });

  final PycPalette p;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: p.border, width: p.borderWidth),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              title,
              style: TextStyle(
                color: p.textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}
