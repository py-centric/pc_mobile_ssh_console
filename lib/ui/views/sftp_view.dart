import 'package:flutter/material.dart';
import '../../domain/models.dart';
import '../../domain/seed_data.dart';
import '../theme.dart';

class SftpBrowserView extends StatefulWidget {
  const SftpBrowserView({
    super.key,
    required this.palette,
    required this.activeHost,
  });

  final PycPalette palette;
  final SshHostProfile activeHost;

  @override
  State<SftpBrowserView> createState() => _SftpBrowserViewState();
}

class _SftpBrowserViewState extends State<SftpBrowserView> {
  String _currentPath = '/home/v/workspace';
  SftpEntry? _selectedFile;
  bool _loading = false;

  List<SftpEntry> get _entries =>
      kSftpFilesystem[_currentPath] ?? const <SftpEntry>[];

  Future<void> _navigate(String targetPath) async {
    setState(() {
      _loading = true;
      _selectedFile = null;
    });
    await Future<void>.delayed(const Duration(milliseconds: 120));
    if (!mounted) return;
    setState(() {
      _currentPath = targetPath;
      _loading = false;
    });
  }

  void _goUp() {
    if (_currentPath == '/home/v/workspace') return;
    final idx = _currentPath.lastIndexOf('/');
    final parent =
        idx > 0 ? _currentPath.substring(0, idx) : '/home/v/workspace';
    _navigate(parent);
  }

  String _formatSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    return '${(bytes / 1024).toStringAsFixed(1)} KB';
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;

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
                      'SFTP File Browser',
                      style: TextStyle(
                        color: p.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Encrypted SFTP subsystem on ${widget.activeHost.user}@${widget.activeHost.label} (${widget.activeHost.effectiveMeshIp}).',
                      style: TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12,
                        fontFeatures: kTabularNums,
                        color: p.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              OutlinedButton.icon(
                onPressed: _currentPath == '/home/v/workspace' ? null : _goUp,
                icon: const Icon(Icons.arrow_upward_rounded, size: 16),
                label: const Text('Parent Dir'),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: () => _navigate(_currentPath),
                icon: const Icon(Icons.refresh_rounded, size: 16),
                label: const Text('Refresh'),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: p.border, width: p.borderWidth),
            ),
            child: Row(
              children: <Widget>[
                Icon(Icons.folder_open_outlined, size: 16, color: p.primary),
                const SizedBox(width: 8),
                Text(
                  _currentPath,
                  style: TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: p.textPrimary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Expanded(
                  flex: 3,
                  child: Container(
                    decoration: BoxDecoration(
                      color: p.surface,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: p.border, width: p.borderWidth),
                    ),
                    child: _loading
                        ? Center(
                            child: CircularProgressIndicator(color: p.primary),
                          )
                        : _entries.isEmpty
                            ? Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: <Widget>[
                                    Icon(
                                      Icons.folder_off_outlined,
                                      size: 32,
                                      color: p.textMuted,
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      'Directory is empty',
                                      style: TextStyle(
                                        color: p.textPrimary,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    TextButton(
                                      onPressed: _goUp,
                                      child: const Text('Return to Parent'),
                                    ),
                                  ],
                                ),
                              )
                            : Material(
                                type: MaterialType.transparency,
                                child: ListView.separated(
                                  itemCount: _entries.length,
                                  separatorBuilder: (_, __) =>
                                      Divider(height: 1, color: p.border),
                                  itemBuilder: (_, idx) {
                                    final e = _entries[idx];
                                    final selected =
                                        _selectedFile?.path == e.path;
                                    return ListTile(
                                      selected: selected,
                                      selectedTileColor: p.primarySoft,
                                      leading: Icon(
                                        e.isDirectory
                                            ? Icons.folder_rounded
                                            : Icons.description_outlined,
                                        color: e.isDirectory
                                            ? p.primary
                                            : p.textSecondary,
                                      ),
                                      title: Text(
                                        e.name,
                                        style: TextStyle(
                                          fontFamily: 'monospace',
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: p.textPrimary,
                                        ),
                                      ),
                                      subtitle: Text(
                                        '${e.permissions}   ${e.owner}   ${e.modifiedAt}',
                                        style: TextStyle(
                                          fontFamily: 'monospace',
                                          fontSize: 11,
                                          fontFeatures: kTabularNums,
                                          color: p.textMuted,
                                        ),
                                      ),
                                      trailing: Text(
                                        e.isDirectory
                                            ? 'DIR'
                                            : _formatSize(e.sizeBytes),
                                        style: TextStyle(
                                          fontFamily: 'monospace',
                                          fontSize: 11,
                                          fontFeatures: kTabularNums,
                                          color: p.textSecondary,
                                        ),
                                      ),
                                      onTap: () {
                                        if (e.isDirectory) {
                                          _navigate(e.path);
                                        } else {
                                          setState(() => _selectedFile = e);
                                        }
                                      },
                                    );
                                  },
                                ),
                              ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  flex: 2,
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: p.surface,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: p.border, width: p.borderWidth),
                    ),
                    child: _selectedFile == null
                        ? Center(
                            child: Text(
                              'Select a remote file to inspect its contents.',
                              style:
                                  TextStyle(color: p.textMuted, fontSize: 13),
                            ),
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                _selectedFile!.name,
                                style: TextStyle(
                                  fontFamily: 'monospace',
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: p.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${_selectedFile!.permissions} | ${_formatSize(_selectedFile!.sizeBytes)} | ${_selectedFile!.modifiedAt}',
                                style: TextStyle(
                                  fontFamily: 'monospace',
                                  fontSize: 11,
                                  fontFeatures: kTabularNums,
                                  color: p.textMuted,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Expanded(
                                child: Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: p.terminalBg,
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(color: p.border),
                                  ),
                                  child: SingleChildScrollView(
                                    child: SelectableText(
                                      _selectedFile!.previewContent,
                                      style: const TextStyle(
                                        fontFamily: 'monospace',
                                        fontSize: 12,
                                        height: 1.5,
                                        color: Color(0xFFE2E8F0),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
