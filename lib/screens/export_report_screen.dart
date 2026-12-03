import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_state.dart';
import '../database/db_dates.dart';
import '../services/tamam_backend.dart';
import '../widgets/tamam_widgets.dart';

class ExportReportScreen extends StatefulWidget {
  const ExportReportScreen({super.key});

  @override
  State<ExportReportScreen> createState() => _ExportReportScreenState();
}

class _ExportReportScreenState extends State<ExportReportScreen> {
  String _report = '';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _buildReport();
  }

  Future<void> _buildReport() async {
    final user = AppState.user.value;
    final lists = AppState.lists.value.isNotEmpty
        ? AppState.lists.value
        : await ListService.loadLists();
    final tasks = await TaskService.searchTasks();

    final buf = StringBuffer();
    buf.writeln('TAMAM Task Report (${DbDates.today()})');
    buf.writeln('Student: ${user.name} (${user.email})');
    buf.writeln('----------------------------------------');

    for (final list in lists) {
      buf.writeln();
      buf.writeln(
        '${list.name} (${list.activeCount} active, ${list.completedCount} done)',
      );
      final listTasks = tasks.where((t) => t.listId == list.dbId).toList();
      if (listTasks.isEmpty) {
        buf.writeln('  (no tasks)');
      } else {
        for (final t in listTasks) {
          final mark = t.isCompleted ? 'x' : ' ';
          final due = t.hasDueDate ? ' [${t.dueDate}]' : '';
          buf.writeln('  [$mark] ${t.title}$due');
        }
      }
    }

    if (!mounted) return;
    setState(() {
      _report = buf.toString();
      _loading = false;
    });
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: _report));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Report copied to clipboard')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Export report')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: cs.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: cs.outlineVariant),
                      ),
                      child: SingleChildScrollView(
                        child: SelectableText(
                          _report,
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 13.5,
                            height: 1.45,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  PrimaryButton(
                    label: 'Copy report',
                    onPressed: _copy,
                  ),
                ],
              ),
            ),
    );
  }
}
