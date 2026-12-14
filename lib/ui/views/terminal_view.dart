import 'package:flutter/material.dart';
import '../../domain/models.dart';
import '../theme.dart';
import '../widgets/ansi_parser.dart';

class TerminalConsoleView extends StatelessWidget {
  const TerminalConsoleView({
    super.key,
    required this.palette,
    required this.profiles,
    required this.primaryHost,
    required this.secondaryHost,
    required this.primaryLines,
    required this.secondaryLines,
    required this.splitPaneEnabled,
    required this.activePaneIndex,
    required this.tmuxWindows,
    required this.selectedTmuxWindow,
    required this.offlineQueueMode,
    required this.isConnecting,
    required this.errorBanner,
    required this.terminalFontSize,
    required this.searchQuery,
    required this.cmdController,
    required this.uptimeText,
    required this.onSelectHost,
    required this.onSelectTmuxWindow,
    required this.onNewTmuxWindow,
    required this.onToggleSplitPane,
    required this.onFocusPane,
    required this.onToggleOfflineMode,
    required this.onTestPolicyBlock,
    required this.onDismissError,
    required this.onSearchChanged,
    required this.onInsertKey,
    required this.onRecallHistory,
    required this.onClear,
    required this.onRunCommand,
  });

  final PycPalette palette;
  final List<SshHostProfile> profiles;
  final SshHostProfile primaryHost;
  final SshHostProfile secondaryHost;
  final List<TerminalLine> primaryLines;
  final List<TerminalLine> secondaryLines;
  final bool splitPaneEnabled;
  final int activePaneIndex;
  final List<String> tmuxWindows;
  final int selectedTmuxWindow;
  final bool offlineQueueMode;
  final bool isConnecting;
  final String? errorBanner;
  final double terminalFontSize;
  final String searchQuery;
  final TextEditingController cmdController;
  final String uptimeText;
  final ValueChanged<SshHostProfile> onSelectHost;
  final ValueChanged<int> onSelectTmuxWindow;
  final VoidCallback onNewTmuxWindow;
  final VoidCallback onToggleSplitPane;
  final ValueChanged<int> onFocusPane;
  final VoidCallback onToggleOfflineMode;
  final VoidCallback onTestPolicyBlock;
  final VoidCallback onDismissError;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<String> onInsertKey;
  final ValueChanged<bool> onRecallHistory;
  final VoidCallback onClear;
  final VoidCallback onRunCommand;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final activeHost = activePaneIndex == 0 ? primaryHost : secondaryHost;

    return Column(
      children: <Widget>[
        _buildSessionToolbar(p),
        if (isConnecting)
          LinearProgressIndicator(
            minHeight: 2,
            color: p.primary,
            backgroundColor: p.border,
          ),
        if (offlineQueueMode) _buildOfflineBanner(p),
        if (errorBanner != null) _buildErrorBanner(p, errorBanner!),
        Expanded(
          child: splitPaneEnabled
              ? Row(
                  children: <Widget>[
                    Expanded(
                      child: _buildPane(
                        p: p,
                        paneIndex: 0,
                        host: primaryHost,
                        lines: primaryLines,
                        focused: activePaneIndex == 0,
                      ),
                    ),
                    Container(width: 1, color: p.borderStrong),
                    Expanded(
                      child: _buildPane(
                        p: p,
                        paneIndex: 1,
                        host: secondaryHost,
                        lines: secondaryLines,
                        focused: activePaneIndex == 1,
                      ),
                    ),
                  ],
                )
              : _buildPane(
                  p: p,
                  paneIndex: 0,
                  host: primaryHost,
                  lines: primaryLines,
                  focused: true,
                ),
        ),
        Container(height: p.borderWidth, color: p.border),
        _buildKeybar(p),
        _buildCommandInput(p, activeHost),
        Container(height: p.borderWidth, color: p.border),
        _buildStatusStrip(p, activeHost),
      ],
    );
  }

  Widget _buildSessionToolbar(PycPalette p) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: p.surface,
        border: Border(
          bottom: BorderSide(color: p.border, width: p.borderWidth),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              ...profiles.map((host) {
                final selected = (activePaneIndex == 0
                        ? primaryHost.id
                        : secondaryHost.id) ==
                    host.id;
                return _HostTabChip(
                  p: p,
                  host: host,
                  selected: selected,
                  onTap: () => onSelectHost(host),
                );
              }),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: onToggleSplitPane,
                icon: Icon(
                  splitPaneEnabled
                      ? Icons.view_stream_outlined
                      : Icons.vertical_split_outlined,
                  size: 16,
                ),
                label: Text(splitPaneEnabled ? 'Single Pane' : 'Split Pane'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: splitPaneEnabled ? p.primary : p.textPrimary,
                  side: BorderSide(
                    color: splitPaneEnabled ? p.primary : p.borderStrong,
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  textStyle: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              OutlinedButton.icon(
                onPressed: onToggleOfflineMode,
                icon: Icon(
                  offlineQueueMode
                      ? Icons.cloud_off_outlined
                      : Icons.cloud_done_outlined,
                  size: 16,
                ),
                label: Text(
                  offlineQueueMode ? 'Offline Queue ON' : 'Mesh Online',
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: offlineQueueMode ? p.warning : p.success,
                  side: BorderSide(
                    color: offlineQueueMode ? p.warning : p.borderStrong,
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  textStyle: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              OutlinedButton.icon(
                onPressed: onTestPolicyBlock,
                icon: const Icon(Icons.gpp_maybe_outlined, size: 16),
                label: const Text('Test Policy Block'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: p.textSecondary,
                  side: BorderSide(color: p.borderStrong),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  textStyle: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: <Widget>[
                      Text(
                        'TMUX',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                          color: p.textMuted,
                        ),
                      ),
                      const SizedBox(width: 8),
                      ...tmuxWindows.asMap().entries.map((entry) {
                        final idx = entry.key;
                        final label = entry.value;
                        final isSelected = selectedTmuxWindow == idx;
                        return Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: InkWell(
                            onTap: () => onSelectTmuxWindow(idx),
                            borderRadius: BorderRadius.circular(6),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? p.primarySoft
                                    : p.surfaceElevated,
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: isSelected ? p.primary : p.border,
                                  width: p.borderWidth,
                                ),
                              ),
                              child: Text(
                                label,
                                style: TextStyle(
                                  fontFamily: 'monospace',
                                  fontSize: 12,
                                  fontFeatures: kTabularNums,
                                  fontWeight: isSelected
                                      ? FontWeight.w600
                                      : FontWeight.w400,
                                  color:
                                      isSelected ? p.primary : p.textSecondary,
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                      InkWell(
                        onTap: onNewTmuxWindow,
                        borderRadius: BorderRadius.circular(6),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: p.surfaceElevated,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: p.border),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Icon(Icons.add, size: 14, color: p.textMuted),
                              const SizedBox(width: 4),
                              Text(
                                'Window',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: p.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: 220,
                height: 32,
                child: TextField(
                  onChanged: onSearchChanged,
                  style: TextStyle(
                    fontSize: 12,
                    fontFamily: 'monospace',
                    color: p.textPrimary,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Filter output...',
                    hintStyle: TextStyle(fontSize: 12, color: p.textMuted),
                    prefixIcon:
                        Icon(Icons.search, size: 15, color: p.textMuted),
                    filled: true,
                    fillColor: p.surfaceElevated,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 6),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(6),
                      borderSide: BorderSide(color: p.border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(6),
                      borderSide: BorderSide(color: p.primary),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildOfflineBanner(PycPalette p) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      color: p.warning.withValues(alpha: 0.14),
      child: Row(
        children: <Widget>[
          Icon(Icons.cloud_off, size: 16, color: p.warning),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Offline Queue Active: Commands are signed locally and queued for deterministic replay upon NetBird mesh reconnect.',
              style: TextStyle(
                color: p.warning,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorBanner(PycPalette p, String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      color: p.danger.withValues(alpha: 0.14),
      child: Row(
        children: <Widget>[
          Icon(Icons.error_outline, size: 16, color: p.danger),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: p.danger,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          TextButton(
            onPressed: onDismissError,
            child: Text('Dismiss', style: TextStyle(color: p.danger)),
          ),
        ],
      ),
    );
  }

  Widget _buildPane({
    required PycPalette p,
    required int paneIndex,
    required SshHostProfile host,
    required List<TerminalLine> lines,
    required bool focused,
  }) {
    final filtered = searchQuery.trim().isEmpty
        ? lines
        : lines
            .where(
              (l) => l.text.toLowerCase().contains(searchQuery.toLowerCase()),
            )
            .toList();

    return GestureDetector(
      onTap: () => onFocusPane(paneIndex),
      child: Container(
        color: p.terminalBg,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: focused
                    ? p.primary.withValues(alpha: 0.16)
                    : p.surfaceElevated,
                border: Border(
                  bottom: BorderSide(
                    color: focused ? p.primary : p.border,
                    width: 1,
                  ),
                ),
              ),
              child: Row(
                children: <Widget>[
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: host.status == 'connected' ? p.success : p.warning,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'PANE ${paneIndex + 1} | ${host.user}@${host.label} (${host.effectiveMeshIp})',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        fontFeatures: kTabularNums,
                        color: focused ? p.textPrimary : p.textMuted,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'via ${host.bastionJump} | ${host.latencyMs}ms',
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.end,
                      style: TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 11,
                        fontFeatures: kTabularNums,
                        color: p.textMuted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: filtered.isEmpty
                  ? Center(
                      child: Text(
                        'No terminal lines match "$searchQuery".',
                        style: TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 13,
                          color: p.textMuted,
                        ),
                      ),
                    )
                  : SingleChildScrollView(
                      padding: const EdgeInsets.all(14),
                      child: SelectableText.rich(
                        TextSpan(
                          children: buildTerminalSpans(
                            filtered,
                            fontSize: terminalFontSize,
                            showCursor: focused && searchQuery.isEmpty,
                          ),
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildKeybar(PycPalette p) {
    return Container(
      color: p.surface,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: <Widget>[
            _ErgonomicKey(
                p: p, label: 'Ctrl+C', onTap: () => onInsertKey('^C')),
            _ErgonomicKey(p: p, label: 'Esc', onTap: () => onInsertKey('ESC')),
            _ErgonomicKey(p: p, label: 'Tab', onTap: () => onInsertKey('  ')),
            _ErgonomicKey(p: p, label: '|', onTap: () => onInsertKey('|')),
            _ErgonomicKey(p: p, label: '/', onTap: () => onInsertKey('/')),
            _ErgonomicKey(p: p, label: '~', onTap: () => onInsertKey('~')),
            _ErgonomicKey(
              p: p,
              label: 'Prev',
              onTap: () => onRecallHistory(true),
            ),
            _ErgonomicKey(
              p: p,
              label: 'Next',
              onTap: () => onRecallHistory(false),
            ),
            _ErgonomicKey(
              p: p,
              label: 'pc doctor',
              isPrimary: true,
              onTap: () => onInsertKey('pc doctor'),
            ),
            _ErgonomicKey(
              p: p,
              label: 'cordon doctor',
              isPrimary: true,
              onTap: () => onInsertKey('cordon doctor'),
            ),
            _ErgonomicKey(
              p: p,
              label: 'Clear',
              onTap: onClear,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCommandInput(PycPalette p, SshHostProfile activeHost) {
    return Container(
      color: p.surface,
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 10),
      child: Row(
        children: <Widget>[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
              color: p.surfaceElevated,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: p.border),
            ),
            child: Text(
              '${activeHost.user}@${activeHost.label} \$',
              style: TextStyle(
                fontFamily: 'monospace',
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: p.primary,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Semantics(
              label: 'SSH Command Input',
              textField: true,
              child: TextField(
                controller: cmdController,
                style: TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 13,
                  color: p.textPrimary,
                ),
                decoration: InputDecoration(
                  hintText:
                      'Enter command (pc doctor, tmux ls, cordon doctor, ssh-add -L)...',
                  hintStyle: TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 13,
                    color: p.textMuted,
                  ),
                  filled: true,
                  fillColor: p.surfaceElevated,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 11,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(6),
                    borderSide: BorderSide(color: p.border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(6),
                    borderSide: BorderSide(color: p.primary, width: 1.5),
                  ),
                ),
                onSubmitted: (_) => onRunCommand(),
              ),
            ),
          ),
          const SizedBox(width: 10),
          FilledButton.icon(
            onPressed: onRunCommand,
            icon: const Icon(Icons.play_arrow_rounded, size: 18),
            label: const Text('Run'),
            style: FilledButton.styleFrom(
              backgroundColor: p.primary,
              foregroundColor: p.onPrimary,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(6),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusStrip(PycPalette p, SshHostProfile activeHost) {
    return Container(
      color: p.surfaceElevated,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      child: Wrap(
        spacing: 18,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: <Widget>[
          _StatusItem(
            p: p,
            icon: Icons.vpn_key_outlined,
            text: activeHost.keyFingerprint,
          ),
          _StatusItem(
            p: p,
            icon: Icons.verified_user_outlined,
            text: 'Cert TTL ${activeHost.certTtlMinutes}m',
          ),
          _StatusItem(
            p: p,
            icon: Icons.lock_outline,
            text: 'ChaCha20-Poly1305',
          ),
          _StatusItem(
            p: p,
            icon: Icons.schedule_outlined,
            text: 'Uptime $uptimeText',
          ),
          _StatusItem(
            p: p,
            icon: Icons.shield_outlined,
            text: 'Zero-Telemetry Bastion',
            accent: p.success,
          ),
        ],
      ),
    );
  }
}

class _HostTabChip extends StatelessWidget {
  const _HostTabChip({
    required this.p,
    required this.host,
    required this.selected,
    required this.onTap,
  });

  final PycPalette p;
  final SshHostProfile host;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? p.primarySoft : p.surfaceElevated,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: selected ? p.primary : p.border,
            width: p.borderWidth,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: host.status == 'connected' ? p.success : p.warning,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              host.label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? p.textPrimary : p.textSecondary,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              '${host.latencyMs}ms',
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
    );
  }
}

class _ErgonomicKey extends StatelessWidget {
  const _ErgonomicKey({
    required this.p,
    required this.label,
    required this.onTap,
    this.isPrimary = false,
  });

  final PycPalette p;
  final String label;
  final VoidCallback onTap;
  final bool isPrimary;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(5),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: isPrimary ? p.primarySoft : p.surfaceElevated,
            borderRadius: BorderRadius.circular(5),
            border: Border.all(
              color: isPrimary ? p.primary : p.border,
              width: p.borderWidth,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontFamily: 'monospace',
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: isPrimary ? p.primary : p.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusItem extends StatelessWidget {
  const _StatusItem({
    required this.p,
    required this.icon,
    required this.text,
    this.accent,
  });

  final PycPalette p;
  final IconData icon;
  final String text;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final c = accent ?? p.textMuted;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(icon, size: 13, color: c),
        const SizedBox(width: 5),
        Text(
          text,
          style: TextStyle(
            fontFamily: 'monospace',
            fontSize: 11,
            fontFeatures: kTabularNums,
            color: c,
            fontWeight: accent != null ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      ],
    );
  }
}
