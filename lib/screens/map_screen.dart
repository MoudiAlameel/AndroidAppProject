import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../app_state.dart';
import '../models/task.dart';
import '../models/task_list.dart';
import '../widgets/tamam_map.dart';
import '../widgets/tamam_widgets.dart';
import '../services/task_service.dart';
import 'task_details_screen.dart';

/// Map tab: every task that has a place, as a pin in its list's color.
///
/// Tap a pin (or a row below the map) to see the task, then open it.
/// "Show completed" adds finished tasks too.
class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final _mapController = MapController();
  List<Task> _tasks = [];
  Task? _selected;
  bool _showCompleted = false;
  bool _loading = true;

  // Changes each time the set of pins changes, so the map re-fits them.
  int _fitVersion = 0;

  @override
  void initState() {
    super.initState();
    // same as Today: reload after any task change or a new sign in
    AppState.lists.addListener(_load);
    AppState.currentUser.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    AppState.lists.removeListener(_load);
    AppState.currentUser.removeListener(_load);
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final tasks = await TaskService.getTasksWithLocation(
        includeCompleted: _showCompleted);
    if (!mounted) return;
    final oldIds = _tasks.map((t) => t.id).toSet();
    final newIds = tasks.map((t) => t.id).toSet();
    setState(() {
      _tasks = tasks;
      _selected = tasks.where((t) => t.id == _selected?.id).firstOrNull;
      if (oldIds.length != newIds.length || !oldIds.containsAll(newIds)) {
        _fitVersion++;
      }
      _loading = false;
    });
  }

  void _select(Task task) {
    setState(() => _selected = task);
    _mapController.move(LatLng(task.latitude!, task.longitude!), 16);
  }

  Future<void> _open(Task task) async {
    await TaskDetailsScreen.open(context, task.id);
    await _load();
  }

  Color _colorOf(Task task, ColorScheme cs) =>
      task.listColor == null ? cs.primary : colorFromHex(task.listColor!);

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final points = [
      for (final t in _tasks) LatLng(t.latitude!, t.longitude!),
    ];

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Task map', style: textTheme.headlineLarge),
                  const SizedBox(height: 6),
                  Text('See where your tasks happen.',
                      style: textTheme.bodyMedium?.copyWith(fontSize: 17)),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _tasks.length == 1
                              ? '1 task with a place'
                              : '${_tasks.length} tasks with a place',
                          style: textTheme.titleMedium,
                        ),
                      ),
                      FilterChip(
                        label: const Text('Show completed'),
                        selected: _showCompleted,
                        onSelected: (value) {
                          setState(() => _showCompleted = value);
                          _load();
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                ],
              ),
            ),
            Expanded(
              flex: 3,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: _loading
                      ? const Center(child: CircularProgressIndicator())
                      : Stack(
                          children: [
                            TamamMap(
                              key: ValueKey(_fitVersion),
                              controller: _mapController,
                              fitPoints: points.isEmpty ? null : points,
                              zoom: points.length == 1 ? 16 : 14,
                              onTap: (_) => setState(() => _selected = null),
                              children: [
                                MarkerLayer(markers: [
                                  for (final task in _tasks)
                                    TamamPin.marker(
                                      key: ValueKey('pin-${task.id}'),
                                      point: LatLng(
                                          task.latitude!, task.longitude!),
                                      color: _colorOf(task, cs),
                                      selected: task.id == _selected?.id,
                                      onTap: () => _select(task),
                                    ),
                                ]),
                              ],
                            ),
                            if (points.length > 1)
                              Positioned(
                                right: 10,
                                bottom: 30,
                                child: FloatingActionButton.small(
                                  heroTag: 'map-fit',
                                  tooltip: 'Show all',
                                  onPressed: () => _mapController.fitCamera(
                                    CameraFit.coordinates(
                                      coordinates: points,
                                      padding: const EdgeInsets.all(48),
                                      maxZoom: 16,
                                    ),
                                  ),
                                  child: const Icon(Icons.zoom_out_map_rounded),
                                ),
                              ),
                          ],
                        ),
                ),
              ),
            ),
            Expanded(
              flex: 2,
              child: _tasks.isEmpty && !_loading
                  ? SingleChildScrollView(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        children: [
                          Icon(Icons.map_outlined, size: 48, color: cs.primary),
                          const SizedBox(height: 10),
                          Text('No places yet', style: textTheme.titleLarge),
                          const SizedBox(height: 6),
                          Text(
                            'Add a location when you create or edit a task '
                            'and it will show up here.',
                            textAlign: TextAlign.center,
                            style: textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                      children: [
                        for (final task in _tasks) ...[
                          _PlaceRow(
                            task: task,
                            color: _colorOf(task, cs),
                            selected: task.id == _selected?.id,
                            onTap: () => _select(task),
                            onOpen: () => _open(task),
                          ),
                          const SizedBox(height: 10),
                        ],
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlaceRow extends StatelessWidget {
  const _PlaceRow({
    required this.task,
    required this.color,
    required this.selected,
    required this.onTap,
    required this.onOpen,
  });

  final Task task;
  final Color color;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final details = [
      task.locationLabel,
      if (task.hasDueDate) task.dueLabel,
      if (task.listName != null) task.listName!,
    ].join(' · ');

    return TamamCard(
      onTap: onTap,
      borderColor: selected ? cs.primary : null,
      padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
      child: Row(
        children: [
          Icon(Icons.location_on, color: color, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  task.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleMedium?.copyWith(
                      decoration:
                          task.isCompleted ? TextDecoration.lineThrough : null),
                ),
                const SizedBox(height: 2),
                Text(details,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Open task',
            onPressed: onOpen,
            icon: Icon(Icons.chevron_right_rounded, color: cs.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
