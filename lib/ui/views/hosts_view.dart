import 'package:flutter/material.dart';
import '../../domain/models.dart';
import '../theme.dart';

class HostsInventoryView extends StatefulWidget {
  const HostsInventoryView({
    super.key,
    required this.palette,
    required this.hosts,
    required this.environmentFilter,
    required this.onConnectHost,
    required this.onOpenInSplitPane,
    required this.onAddHost,
    required this.onResetEnvironment,
  });

  final PycPalette palette;
  final List<SshHostProfile> hosts;
  final FleetEnvironment environmentFilter;
  final ValueChanged<SshHostProfile> onConnectHost;
  final ValueChanged<SshHostProfile> onOpenInSplitPane;
  final ValueChanged<SshHostProfile> onAddHost;
  final VoidCallback onResetEnvironment;

  @override
  State<HostsInventoryView> createState() => _HostsInventoryViewState();
}

class _HostsInventoryViewState extends State<HostsInventoryView> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final filtered = widget.hosts.where((h) {
      final envOk = widget.environmentFilter == FleetEnvironment.all ||
          h.environment == widget.environmentFilter;
      if (!envOk) return false;
      if (_query.trim().isEmpty) return true;
      final q = _query.toLowerCase();
      return h.label.toLowerCase().contains(q) ||
          h.host.toLowerCase().contains(q) ||
          h.bastionJump.toLowerCase().contains(q) ||
          h.region.toLowerCase().contains(q);
    }).toList();

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Host Inventory & Bastion Jump Profiles',
                      style: TextStyle(
                        color: p.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'NetBird 100.64.0.0/10 mesh targets routed through audited bastion jump hosts.',
                      style: TextStyle(color: p.textMuted, fontSize: 13),
                    ),
                  ],
                ),
              ),
              FilledButton.icon(
                onPressed: () => _showAddHostDialog(context, p),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Add Host Profile'),
                style: FilledButton.styleFrom(
                  backgroundColor: p.primary,
                  foregroundColor: p.onPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: <Widget>[
              Expanded(
                child: TextField(
                  onChanged: (v) => setState(() => _query = v),
                  style: TextStyle(color: p.textPrimary, fontSize: 13),
                  decoration: InputDecoration(
                    hintText:
                        'Search host label, mesh IP, bastion jump, or region...',
                    hintStyle: TextStyle(color: p.textMuted, fontSize: 13),
                    prefixIcon:
                        Icon(Icons.search, size: 18, color: p.textMuted),
                    filled: true,
                    fillColor: p.surface,
                    isDense: true,
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: p.border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: p.primary),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: p.surface,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: p.border),
                ),
                child: Text(
                  '${filtered.length} of ${widget.hosts.length} nodes',
                  style: TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 12,
                    fontFeatures: kTabularNums,
                    color: p.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: filtered.isEmpty
                ? _buildEmptyState(p)
                : ListView.separated(
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (_, idx) => _buildHostCard(p, filtered[idx]),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(PycPalette p) {
    return Center(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 420),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: p.border, width: p.borderWidth),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(Icons.dns_outlined, size: 36, color: p.textMuted),
            const SizedBox(height: 12),
            Text(
              'No Matching Fleet Hosts',
              style: TextStyle(
                color: p.textPrimary,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'No NetBird mesh hosts match the current environment or search criteria.',
              textAlign: TextAlign.center,
              style: TextStyle(color: p.textMuted, fontSize: 13),
            ),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: () {
                setState(() => _query = '');
                widget.onResetEnvironment();
              },
              child: const Text('Reset Filters'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHostCard(PycPalette p, SshHostProfile host) {
    final isOnline = host.status == 'connected';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: p.border, width: p.borderWidth),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: isOnline ? p.success : p.warning,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Text(
                      host.label,
                      style: TextStyle(
                        color: p.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 10),
                    _Badge(
                      p: p,
                      text: host.environment.shortCode,
                      color: p.primary,
                    ),
                    const SizedBox(width: 6),
                    _Badge(
                      p: p,
                      text: isOnline ? 'ONLINE' : 'DEGRADED',
                      color: isOnline ? p.success : p.warning,
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '${host.user}@${host.effectiveMeshIp}:${host.port}  |  Jump: ${host.bastionJump}  |  tmux:${host.tmuxSession}',
                  style: TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 12,
                    fontFeatures: kTabularNums,
                    color: p.textSecondary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Region: ${host.region}  |  Harness: ${host.agentHarness}  |  Latency: ${host.latencyMs}ms  |  Cert TTL: ${host.certTtlMinutes}m',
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
          const SizedBox(width: 12),
          OutlinedButton(
            onPressed: () => widget.onOpenInSplitPane(host),
            style: OutlinedButton.styleFrom(
              foregroundColor: p.textPrimary,
              side: BorderSide(color: p.borderStrong),
            ),
            child: const Text('Split Pane'),
          ),
          const SizedBox(width: 8),
          FilledButton(
            onPressed: () => widget.onConnectHost(host),
            style: FilledButton.styleFrom(
              backgroundColor: p.primary,
              foregroundColor: p.onPrimary,
            ),
            child: const Text('Connect'),
          ),
        ],
      ),
    );
  }

  Future<void> _showAddHostDialog(BuildContext context, PycPalette p) async {
    final labelCtrl = TextEditingController();
    final ipCtrl = TextEditingController(text: '100.64.0.88');
    final userCtrl = TextEditingController(text: 'ops-admin');
    final tmuxCtrl = TextEditingController(text: 'main');
    String? validationError;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: p.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: BorderSide(color: p.borderStrong),
          ),
          title: Text(
            'Register NetBird Mesh Host',
            style: TextStyle(color: p.textPrimary, fontSize: 16),
          ),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                TextField(
                  controller: labelCtrl,
                  decoration: const InputDecoration(labelText: 'Host Label'),
                ),
                TextField(
                  controller: ipCtrl,
                  decoration: const InputDecoration(
                    labelText: 'NetBird Mesh IP (100.64.x.x)',
                  ),
                ),
                TextField(
                  controller: userCtrl,
                  decoration: const InputDecoration(labelText: 'SSH User'),
                ),
                TextField(
                  controller: tmuxCtrl,
                  decoration: const InputDecoration(labelText: 'Tmux Session'),
                ),
                if (validationError != null) ...<Widget>[
                  const SizedBox(height: 10),
                  Text(
                    validationError!,
                    style: TextStyle(color: p.danger, fontSize: 12),
                  ),
                ],
              ],
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final ip = ipCtrl.text.trim();
                final label = labelCtrl.text.trim();
                if (label.isEmpty) {
                  setDialogState(
                      () => validationError = 'Host label is required.');
                  return;
                }
                if (!ip.startsWith('100.') &&
                    !ip.endsWith('.netbird.selfhosted')) {
                  setDialogState(
                    () => validationError =
                        'Policy violation: Host must use NetBird mesh (100.x) CIDR.',
                  );
                  return;
                }
                widget.onAddHost(
                  SshHostProfile(
                    id: 'h-custom-${DateTime.now().millisecondsSinceEpoch}',
                    label: label,
                    host: ip,
                    meshIp: ip,
                    user: userCtrl.text.trim().isEmpty
                        ? 'v'
                        : userCtrl.text.trim(),
                    tmuxSession: tmuxCtrl.text.trim().isEmpty
                        ? 'main'
                        : tmuxCtrl.text.trim(),
                    latencyMs: 14,
                    status: 'connected',
                    environment: FleetEnvironment.productionZa,
                  ),
                );
                Navigator.of(ctx).pop();
              },
              style: FilledButton.styleFrom(
                backgroundColor: p.primary,
                foregroundColor: p.onPrimary,
              ),
              child: const Text('Save Host'),
            ),
          ],
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.p, required this.text, required this.color});
  final PycPalette p;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontFamily: 'monospace',
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}
