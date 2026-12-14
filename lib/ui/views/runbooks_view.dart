import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../domain/models.dart';
import '../theme.dart';

class RunbooksLibraryView extends StatefulWidget {
  const RunbooksLibraryView({
    super.key,
    required this.palette,
    required this.runbooks,
    required this.onRunInTerminal,
  });

  final PycPalette palette;
  final List<RunbookSnippet> runbooks;
  final ValueChanged<RunbookSnippet> onRunInTerminal;

  @override
  State<RunbooksLibraryView> createState() => _RunbooksLibraryViewState();
}

class _RunbooksLibraryViewState extends State<RunbooksLibraryView> {
  String _selectedCategory = 'All';
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    const categories = <String>[
      'All',
      'Diagnostics',
      'Security',
      'Operations',
      'Deployment',
    ];

    final filtered = widget.runbooks.where((rb) {
      final catOk =
          _selectedCategory == 'All' || rb.category == _selectedCategory;
      if (!catOk) return false;
      if (_query.trim().isEmpty) return true;
      final q = _query.toLowerCase();
      return rb.title.toLowerCase().contains(q) ||
          rb.command.toLowerCase().contains(q) ||
          rb.description.toLowerCase().contains(q);
    }).toList();

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Snippet & Runbook Library',
            style: TextStyle(
              color: p.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Pre-approved, audited operational commands for instant execution across active SSH sessions.',
            style: TextStyle(color: p.textMuted, fontSize: 13),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              ...categories.map((cat) {
                final selected = _selectedCategory == cat;
                return ChoiceChip(
                  label: Text(cat),
                  selected: selected,
                  onSelected: (_) => setState(() => _selectedCategory = cat),
                  selectedColor: p.primarySoft,
                  backgroundColor: p.surface,
                  side: BorderSide(color: selected ? p.primary : p.border),
                  labelStyle: TextStyle(
                    color: selected ? p.primary : p.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                );
              }),
              const SizedBox(width: 8),
              SizedBox(
                width: 280,
                height: 36,
                child: TextField(
                  onChanged: (v) => setState(() => _query = v),
                  style: TextStyle(color: p.textPrimary, fontSize: 12),
                  decoration: InputDecoration(
                    hintText: 'Filter runbooks...',
                    hintStyle: TextStyle(color: p.textMuted, fontSize: 12),
                    prefixIcon:
                        Icon(Icons.search, size: 16, color: p.textMuted),
                    filled: true,
                    fillColor: p.surface,
                    isDense: true,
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
          const SizedBox(height: 16),
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Text(
                      'No runbooks match the selected filter.',
                      style: TextStyle(color: p.textMuted, fontSize: 13),
                    ),
                  )
                : ListView.separated(
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (ctx, idx) {
                      final rb = filtered[idx];
                      return Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: p.surface,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: p.border,
                            width: p.borderWidth,
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: <Widget>[
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Row(
                                    children: <Widget>[
                                      Text(
                                        rb.title,
                                        style: TextStyle(
                                          color: p.textPrimary,
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 7,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: p.primarySoft,
                                          borderRadius:
                                              BorderRadius.circular(4),
                                        ),
                                        child: Text(
                                          rb.category.toUpperCase(),
                                          style: TextStyle(
                                            fontFamily: 'monospace',
                                            fontSize: 10,
                                            fontWeight: FontWeight.w700,
                                            color: p.primary,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    rb.description,
                                    style: TextStyle(
                                      color: p.textSecondary,
                                      fontSize: 12,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: p.terminalBg,
                                      borderRadius: BorderRadius.circular(6),
                                      border: Border.all(color: p.border),
                                    ),
                                    child: Text(
                                      '\$ ${rb.command}',
                                      style: const TextStyle(
                                        fontFamily: 'monospace',
                                        fontSize: 12,
                                        color: Color(0xFF34D399),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 14),
                            OutlinedButton(
                              onPressed: () {
                                Clipboard.setData(
                                    ClipboardData(text: rb.command));
                                ScaffoldMessenger.of(ctx).showSnackBar(
                                  SnackBar(
                                    content: Text('Copied "${rb.command}"'),
                                    duration: const Duration(seconds: 2),
                                  ),
                                );
                              },
                              child: const Text('Copy'),
                            ),
                            const SizedBox(width: 8),
                            FilledButton.icon(
                              onPressed: () => widget.onRunInTerminal(rb),
                              icon: const Icon(Icons.play_arrow_rounded,
                                  size: 16),
                              label: const Text('Execute'),
                              style: FilledButton.styleFrom(
                                backgroundColor: p.primary,
                                foregroundColor: p.onPrimary,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
