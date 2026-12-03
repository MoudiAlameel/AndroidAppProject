import 'package:flutter/material.dart';

import '../database/database_helper.dart';
import '../models/task.dart';
import '../services/tamam_backend.dart';
import '../widgets/task_tile.dart';
import 'empty_list_screen.dart';
import 'task_details_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _searchController = TextEditingController();
  int _status = DatabaseHelper.statusAll;
  int _priority = DatabaseHelper.priorityAny;
  List<Task> _results = const [];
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
      priority: _priority,
    );
    if (!mounted) return;
    setState(() {
      _results = results;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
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
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            onPressed: () {
                              _searchController.clear();
                              _search();
                            },
                            icon: const Icon(Icons.close_rounded),
                          )
                        : null,
                  ),
                ),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      ChoiceChip(
                        label: const Text('All'),
                        selected: _status == DatabaseHelper.statusAll,
                        onSelected: (_) {
                          setState(() => _status = DatabaseHelper.statusAll);
                          _search();
                        },
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: const Text('Active'),
                        selected: _status == DatabaseHelper.statusActive,
                        onSelected: (_) {
                          setState(() => _status = DatabaseHelper.statusActive);
                          _search();
                        },
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: const Text('Completed'),
                        selected: _status == DatabaseHelper.statusCompleted,
                        onSelected: (_) {
                          setState(
                            () => _status = DatabaseHelper.statusCompleted,
                          );
                          _search();
                        },
                      ),
                      const SizedBox(width: 12),
                      ChoiceChip(
                        label: const Text('High priority'),
                        selected: _priority == Task.priorityHigh,
                        onSelected: (selected) {
                          setState(() {
                            _priority = selected
                                ? Task.priorityHigh
                                : DatabaseHelper.priorityAny;
                          });
                          _search();
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _results.isEmpty
                ? const EmptyListState(
                    title: 'No matching tasks',
                    message: 'Try a different keyword or filter.',
                  )
                : ListView.separated(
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
                        onTap: () async {
                          await Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => TaskDetailsScreen(taskId: task.id),
                            ),
                          );
                          await _search();
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
