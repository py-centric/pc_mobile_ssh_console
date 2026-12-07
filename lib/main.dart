import 'package:flutter/material.dart';
import 'adapters/adapters.dart';
import 'domain/models.dart';
import 'ports/ports.dart';
import 'ui/theme.dart';

void main() => runApp(const PycMobileSshApp());

class PycMobileSshApp extends StatefulWidget {
  const PycMobileSshApp({super.key});
  @override
  State<PycMobileSshApp> createState() => _PycMobileSshAppState();
}

class _PycMobileSshAppState extends State<PycMobileSshApp> {
  PycThemeMode _theme = PycThemeMode.dark;
  final SshTransportPort _ssh = SovereignSshAdapter();
  final List<TerminalLine> _lines = <TerminalLine>[];
  final TextEditingController _cmd = TextEditingController();
  final List<SshHostProfile> _profiles = const <SshHostProfile>[
    SshHostProfile(id: 'p1', label: 'Dev Workstation (opencode)', host: '100.64.0.10', user: 'v', tmuxSession: 'opencode', agentHarness: 'opencode'),
    SshHostProfile(id: 'p2', label: 'Sovereign Node (pi/cordon)', host: '100.64.0.12', user: 'v', tmuxSession: 'pi-agent', agentHarness: 'pi'),
  ];
  late SshHostProfile _selected = _profiles.first;

  @override
  void dispose() {
    _cmd.dispose();
    super.dispose();
  }

  Future<void> _run() async {
    final c = _cmd.text.trim();
    if (c.isEmpty) return;
    _cmd.clear();
    final out = await _ssh.execute(_selected, c);
    setState(() => _lines.addAll(out));
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PyCentric Mobile SSH Console',
      theme: buildPycTheme(_theme),
      home: Scaffold(
        appBar: AppBar(
          title: const Text('PyCentric Mobile SSH Console'),
          actions: <Widget>[
            IconButton(
              icon: const Icon(Icons.contrast),
              onPressed: () => setState(() {
                final v = PycThemeMode.values;
                _theme = v[(_theme.index + 1) % v.length];
              }),
            ),
          ],
        ),
        body: Column(
          children: <Widget>[
            Wrap(
              spacing: 8,
              children: _profiles.map((p) => ChoiceChip(
                label: Text(p.label),
                selected: _selected.id == p.id,
                onSelected: (_) => setState(() => _selected = p),
              )).toList(),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: _lines.length,
                itemBuilder: (_, i) => Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  child: Text(_lines[i].text),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: <Widget>[
                  Expanded(child: TextField(controller: _cmd, decoration: const InputDecoration(hintText: 'tmux / pc / opencode command...'))),
                  const SizedBox(width: 8),
                  ElevatedButton(onPressed: _run, child: const Text('Run')),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
