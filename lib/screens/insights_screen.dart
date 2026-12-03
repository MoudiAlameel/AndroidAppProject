import 'package:flutter/material.dart';

import '../app_state.dart';
import '../services/tamam_backend.dart';
import '../theme/tamam_theme.dart';
import '../widgets/tamam_widgets.dart';

class InsightsScreen extends StatefulWidget {
  const InsightsScreen({super.key});

  @override
  State<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends State<InsightsScreen> {
  int _active = 0;
  int _overdue = 0;
  int _weekDone = 0;
  int _todayDone = 0;
  int _todayTotal = 0;
  List<TaskList> _lists = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    AppState.lists.addListener(_onListsChanged);
    AppState.currentUserId.addListener(_onListsChanged);
    _load();
  }

  @override
  void dispose() {
    AppState.lists.removeListener(_onListsChanged);
    AppState.currentUserId.removeListener(_onListsChanged);
    super.dispose();
  }

  void _onListsChanged() {
    if (mounted) _load();
  }

  Future<void> _load() async {
    if (AppState.currentUserId.value == null) {
      if (mounted) setState(() => _loading = false);
      return;
    }

    final active = await TaskService.countActiveTasks();
    final overdue = await TaskService.countOverdueTasks();
    final weekDone = await TaskService.countCompletedThisWeek();
    final today = await TaskService.getTodayProgress();
    final lists = AppState.lists.value.isNotEmpty
        ? AppState.lists.value
        : await ListService.loadLists();

    if (!mounted) return;
    setState(() {
      _active = active;
      _overdue = overdue;
      _weekDone = weekDone;
      _todayDone = today.done;
      _todayTotal = today.total;
      _lists = lists;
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
                alignment: Alignment.centerLeft,
                child: TamamLogo(size: 38),
              ),
              const SizedBox(height: 18),
              Text('Insights', style: textTheme.headlineLarge),
              const SizedBox(height: 6),
              Text(
                'Your study and daily task summary.',
                style: textTheme.bodyMedium?.copyWith(fontSize: 17),
              ),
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
                        color: cs.primary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _StatCard(
                        label: 'Done this week',
                        value: '$_weekDone',
                        color: TamamColors.blue,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _StatCard(
                        label: 'Done today',
                        value: '$_todayDone / $_todayTotal',
                        color: cs.primary,
                      ),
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
                for (final list in _lists) ...[
                  _ListProgressCard(list: list),
                  const SizedBox(height: 10),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: textTheme.headlineLarge?.copyWith(color: color),
          ),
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
    final cs = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final total = list.activeCount + list.completedCount;
    final ratio = total == 0 ? 0.0 : list.completedCount / total;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(list.name, style: textTheme.titleMedium),
              Text(
                '${list.completedCount} / $total done',
                style: textTheme.bodyMedium,
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 7,
              color: list.color,
              backgroundColor: list.color.withValues(alpha: 0.16),
            ),
          ),
        ],
      ),
    );
  }
}
