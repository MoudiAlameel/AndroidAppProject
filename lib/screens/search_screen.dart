import 'package:flutter/material.dart';

import '../models/task.dart';
import '../services/task_service.dart';
import '../widgets/tamam_widgets.dart';
import '../widgets/task_tile.dart';
import 'task_details_screen.dart';

/// Search every task by title or notes, with status and priority filters.
/// Results update as you type.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _searchController = TextEditingController();
  TaskStatus _status = TaskStatus.all;
  bool _highPriorityOnly = false;
  List<Task> _results = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _search();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final results = await TaskService.searchTasks(
      text: _searchController.text,
      status: _status,
      priority: _highPriorityOnly ? Task.priorityHigh : null,
    );
    if (!mounted) return;
    setState(() {
      _results = results;
      _loading = false;
    });
  }

  Future<void> _openTask(Task task) async {
    await TaskDetailsScreen.open(context, task.id);
    await _search();
  }

  @override
  Widget build(BuildContext context) {
    const statusLabels = {
      TaskStatus.all: 'All',
      TaskStatus.active: 'Active',
      TaskStatus.completed: 'Completed'
    };

    Widget results;
    if (_loading) {
      results = const Center(child: CircularProgressIndicator());
    } else if (_results.isEmpty) {
      results = const EmptyListState(
          title: 'No matching tasks',
          message: 'Try a different keyword or filter.');
    } else {
      results = ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        itemCount: _results.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, i) {
          final task = _results[i];
          return TaskTile(
            task: task,
            onToggle: () async {
              await toggleTaskWithPrompt(context, task);
              await _search();
            },
            onTap: () => _openTask(task),
          );
        },
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Search tasks')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _searchController,
                  autofocus: true,
                  onChanged: (_) => _search(),
                  decoration: InputDecoration(
                    hintText: 'Search title or notes...',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _searchController.text.isEmpty
                        ? null
                        : IconButton(
                            onPressed: () {
                              _searchController.clear();
                              _search();
                            },
                            icon: const Icon(Icons.close_rounded),
                          ),
                  ),
                ),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final status in TaskStatus.values) ...[
                        ChoiceChip(
                          label: Text(statusLabels[status]!),
                          selected: _status == status,
                          onSelected: (_) {
                            setState(() => _status = status);
                            _search();
                          },
                        ),
                        const SizedBox(width: 8),
                      ],
                      const SizedBox(width: 4),
                      ChoiceChip(
                        label: const Text('High priority'),
                        selected: _highPriorityOnly,
                        onSelected: (selected) {
                          setState(() => _highPriorityOnly = selected);
                          _search();
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(child: results),
        ],
      ),
    );
  }
}
