import 'package:flutter/material.dart';

import '../app_state.dart';
import '../models/task_list.dart';
import '../services/task_service.dart';
import '../theme/tamam_theme.dart';
import '../widgets/tamam_widgets.dart';

/// Insights tab: four number cards (active, done this week, done today,
/// overdue) and a progress bar for each list.
class InsightsScreen extends StatefulWidget {
  const InsightsScreen({super.key});

  @override
  State<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends State<InsightsScreen> {
  int _active = 0;
  int _overdue = 0;
  int _doneThisWeek = 0;
  int _doneToday = 0;
  int _dueToday = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    AppState.lists.addListener(_load); // tasks changed somewhere
    _load();
  }

  @override
  void dispose() {
    AppState.lists.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final active = await TaskService.countActiveTasks();
    final overdue = await TaskService.countOverdueTasks();
    final doneThisWeek = await TaskService.countCompletedThisWeek();
    final today = await TaskService.getDayProgress(DateTime.now());
    if (!mounted) return;
    setState(() {
      _active = active;
      _overdue = overdue;
      _doneThisWeek = doneThisWeek;
      _doneToday = today.done;
      _dueToday = today.total;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _load,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            children: [
              const Align(
                  alignment: Alignment.centerLeft, child: TamamLogo(size: 38)),
              const SizedBox(height: 18),
              Text('Insights', style: textTheme.headlineLarge),
              const SizedBox(height: 6),
              Text('Your study and daily task summary.',
                  style: textTheme.bodyMedium?.copyWith(fontSize: 17)),
              const SizedBox(height: 18),
              if (_loading)
                const Padding(
                  padding: EdgeInsets.only(top: 40),
                  child: Center(child: CircularProgressIndicator()),
                )
              else ...[
                Row(
                  children: [
                    Expanded(
                        child: _StatCard(
                            label: 'Active',
                            value: '$_active',
                            color: cs.primary)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _StatCard(
                          label: 'Done this week',
                          value: '$_doneThisWeek',
                          color: TamamColors.blue),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _StatCard(
                          label: 'Done today',
                          value: '$_doneToday / $_dueToday',
                          color: cs.primary),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _StatCard(
                        label: 'Overdue',
                        value: '$_overdue',
                        color: _overdue > 0 ? cs.error : cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                Text('By list', style: textTheme.titleLarge),
                const SizedBox(height: 12),
                for (final list in AppState.lists.value)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _ListProgressCard(list: list),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard(
      {required this.label, required this.value, required this.color});

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return TamamCard(
      radius: 18,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: textTheme.headlineLarge?.copyWith(color: color)),
          const SizedBox(height: 4),
          Text(label, style: textTheme.bodyMedium),
        ],
      ),
    );
  }
}

class _ListProgressCard extends StatelessWidget {
  const _ListProgressCard({required this.list});

  final TaskList list;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final color = list.displayColor;
    final total = list.totalCount;

    return TamamCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(list.name, style: textTheme.titleMedium),
              Text('${list.completedCount} / $total done',
                  style: textTheme.bodyMedium),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: total == 0 ? 0 : list.completedCount / total,
              minHeight: 7,
              color: color,
              backgroundColor: color.withValues(alpha: 0.16),
            ),
          ),
        ],
      ),
    );
  }
}
