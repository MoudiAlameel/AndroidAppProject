import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../app_state.dart';
import '../database/db_dates.dart';
import '../models/subtask.dart';
import '../models/task.dart';
import '../models/task_list.dart';
import '../services/task_service.dart';
import '../widgets/tamam_widgets.dart';
import 'location_picker_screen.dart';

/// The form for adding a new task, or editing one when [existingTask] is set.
///
/// Pops with `true` after saving.
class AddTaskScreen extends StatefulWidget {
  const AddTaskScreen({super.key, this.initialList, this.existingTask});

  /// List to pre-select for a new task (Inbox if null).
  final TaskList? initialList;

  /// The task to edit, or null to add a new one.
  final Task? existingTask;

  @override
  State<AddTaskScreen> createState() => _AddTaskScreenState();
}

class _AddTaskScreenState extends State<AddTaskScreen> {
  static const int maxTitleLength = 80;
  static const int maxNotesLength = 500;
  static const int maxSubtaskLength = 80;

  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _notesController = TextEditingController();
  final _subtaskController = TextEditingController();

  final List<TaskList> _lists = AppState.lists.value;
  int? _listId;
  DateTime? _dueDate;
  TimeOfDay? _dueTime;
  int _priority = Task.priorityNormal;
  final List<Subtask> _subtasks = [];
  PickedLocation? _location;
  bool _saving = false;

  // The due date/time the task had before editing. An old task may keep a
  // date in the past, but a new or changed date must be in the future.
  DateTime? _originalDueDate;
  TimeOfDay? _originalDueTime;

  bool get _isEdit => widget.existingTask != null;

  @override
  void initState() {
    super.initState();
    final task = widget.existingTask;
    if (task == null) {
      // new task: use the list we came from, otherwise the Inbox
      _listId = widget.initialList?.id ??
          _lists.where((l) => l.isInbox).firstOrNull?.id ??
          _lists.firstOrNull?.id;
    } else {
      // editing: fill the form with the task's current values
      _titleController.text = task.title;
      _notesController.text = task.notes ?? '';
      _listId = task.listId;
      _priority = task.priority;
      if (task.hasDueDate) _dueDate = DateTime.parse(task.dueDate!);
      if (task.dueTime != null) {
        final parts = task.dueTime!.split(':');
        _dueTime =
            TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
      }
      if (task.hasLocation) {
        _location = PickedLocation(
            name: task.locationName,
            point: LatLng(task.latitude!, task.longitude!));
      }
      _originalDueDate = _dueDate;
      _originalDueTime = _dueTime;
      _loadSubtasks(task.id);
    }
  }

  Future<void> _loadSubtasks(int taskId) async {
    final subtasks = await TaskService.getSubtasks(taskId);
    if (mounted) setState(() => _subtasks.addAll(subtasks));
  }

  @override
  void dispose() {
    _titleController.dispose();
    _notesController.dispose();
    _subtaskController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    // new dates can't be in the past, but when editing, the task's own
    // (maybe past) date stays pickable so you can keep it
    var firstDate = today;
    if (_originalDueDate != null && _originalDueDate!.isBefore(today)) {
      firstDate = _originalDueDate!;
    }
    var initialDate = _dueDate ?? today;
    if (initialDate.isBefore(firstDate)) initialDate = today;

    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: DateTime(now.year + 5),
    );
    if (picked != null && mounted) setState(() => _dueDate = picked);
  }

  Future<void> _pickTime() async {
    if (_dueDate == null) {
      await _pickDate(); // a time needs a date first
      if (_dueDate == null || !mounted) return;
    }
    final picked = await showTimePicker(
      context: context,
      initialTime: _dueTime ?? const TimeOfDay(hour: 18, minute: 0),
    );
    if (picked != null && mounted) setState(() => _dueTime = picked);
  }

  Future<void> _pickLocation() async {
    final picked = await LocationPickerScreen.open(context, initial: _location);
    if (picked != null && mounted) setState(() => _location = picked);
  }

  void _addSubtask() {
    final text = _subtaskController.text.trim();
    if (text.isEmpty) return;
    setState(() {
      _subtasks.add(Subtask(title: text));
      _subtaskController.clear();
    });
  }

  /// True if the picked due date (and time, if any) has already passed.
  bool get _dueIsInPast {
    final date = _dueDate;
    if (date == null) return false;
    final now = DateTime.now();
    if (_dueTime == null) {
      return date.isBefore(DateTime(now.year, now.month, now.day));
    }
    return DateTime(
            date.year, date.month, date.day, _dueTime!.hour, _dueTime!.minute)
        .isBefore(now);
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    _addSubtask(); // if they typed a subtask but didn't press +, keep it
    if (!_formKey.currentState!.validate()) return;

    final dueChanged =
        _dueDate != _originalDueDate || _dueTime != _originalDueTime;
    if (dueChanged && _dueIsInPast) {
      showSnack(context, 'The due date and time can\'t be in the past.');
      return;
    }
    if (_listId == null) {
      showSnack(context, 'Please choose a list first.');
      return;
    }

    // copy the form into a Task (the existing one when editing)
    final task = widget.existingTask ?? Task(listId: _listId!, title: '');
    task
      ..listId = _listId!
      ..title = _titleController.text.trim()
      ..notes = _notesController.text.trim().isEmpty
          ? null
          : _notesController.text.trim()
      ..dueDate = _dueDate == null ? null : DbDates.formatDate(_dueDate!)
      ..dueTime = _dueDate == null || _dueTime == null
          ? null
          : DbDates.formatTime(
              DateTime(0, 1, 1, _dueTime!.hour, _dueTime!.minute))
      ..priority = _priority
      ..locationName = _location?.name
      ..latitude = _location?.point.latitude
      ..longitude = _location?.point.longitude;

    setState(() => _saving = true);
    final ok = _isEdit
        ? await TaskService.updateTask(task, _subtasks)
        : await TaskService.addTask(task, _subtasks) != -1;
    if (!mounted) return;
    setState(() => _saving = false);

    if (ok) {
      Navigator.of(context).pop(true);
    } else {
      showSnack(context, 'Could not save task. Try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit task' : 'Add task')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            const FieldLabel('Task title'),
            TextFormField(
              controller: _titleController,
              textCapitalization: TextCapitalization.sentences,
              maxLength: maxTitleLength,
              validator: (value) {
                if (value == null || value.trim().isEmpty)
                  return 'Please enter a task title';
                if (value.trim().length > maxTitleLength)
                  return 'Please use $maxTitleLength characters or fewer';
                return null;
              },
              decoration:
                  const InputDecoration(hintText: 'e.g. Finish mobile lab 7'),
            ),
            const SizedBox(height: 18),
            const FieldLabel('Notes'),
            TextFormField(
              controller: _notesController,
              minLines: 2,
              maxLines: 4,
              maxLength: maxNotesLength,
              textCapitalization: TextCapitalization.sentences,
              decoration:
                  const InputDecoration(hintText: 'Optional details...'),
            ),
            const SizedBox(height: 18),
            const FieldLabel('List'),
            if (_lists.isNotEmpty)
              DropdownButtonFormField<int>(
                initialValue: _listId,
                items: [
                  for (final list in _lists)
                    DropdownMenuItem(value: list.id, child: Text(list.name)),
                ],
                onChanged: (value) => setState(() => _listId = value),
              ),
            const SizedBox(height: 18),
            const FieldLabel('Due date & time'),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickDate,
                    icon: const Icon(Icons.calendar_today_outlined),
                    label: Text(_dueDate == null
                        ? 'Pick date'
                        : DbDates.formatDate(_dueDate!)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickTime,
                    icon: const Icon(Icons.access_time_rounded),
                    label: Text(_dueTime == null
                        ? 'Pick time'
                        : _dueTime!.format(context)),
                  ),
                ),
                if (_dueDate != null)
                  IconButton(
                    tooltip: 'Clear date',
                    onPressed: () => setState(() {
                      _dueDate = null;
                      _dueTime = null;
                    }),
                    icon: const Icon(Icons.close_rounded),
                  ),
              ],
            ),
            const SizedBox(height: 18),
            const FieldLabel('Location'),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickLocation,
                    icon: const Icon(Icons.place_outlined),
                    label: Text(
                      _location == null
                          ? 'Add location'
                          : (_location!.name ?? 'Pinned location'),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                if (_location != null)
                  IconButton(
                    tooltip: 'Remove location',
                    onPressed: () => setState(() => _location = null),
                    icon: const Icon(Icons.close_rounded),
                  ),
              ],
            ),
            const SizedBox(height: 18),
            const FieldLabel('Priority'),
            SegmentedButton<int>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: Task.priorityLow, label: Text('Low')),
                ButtonSegment(
                    value: Task.priorityNormal, label: Text('Normal')),
                ButtonSegment(value: Task.priorityHigh, label: Text('High')),
              ],
              selected: {_priority},
              onSelectionChanged: (selection) =>
                  setState(() => _priority = selection.first),
            ),
            const SizedBox(height: 20),
            const FieldLabel('Subtasks'),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _subtaskController,
                    textCapitalization: TextCapitalization.sentences,
                    maxLength: maxSubtaskLength,
                    onSubmitted: (_) => _addSubtask(),
                    decoration: const InputDecoration(
                        hintText: 'Add a step...', counterText: ''),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                    onPressed: _addSubtask,
                    icon: const Icon(Icons.add_rounded)),
              ],
            ),
            const SizedBox(height: 8),
            for (final subtask in _subtasks)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Checkbox(
                  value: subtask.isDone,
                  onChanged: (done) =>
                      setState(() => subtask.isDone = done ?? false),
                ),
                title: Text(subtask.title, style: textTheme.bodyLarge),
                trailing: IconButton(
                  icon: Icon(Icons.delete_outline_rounded, color: cs.error),
                  onPressed: () => setState(() => _subtasks.remove(subtask)),
                ),
              ),
            const SizedBox(height: 24),
            PrimaryButton(
                label: _isEdit ? 'Save changes' : 'Save task',
                loading: _saving,
                onPressed: _save),
          ],
        ),
      ),
    );
  }
}
