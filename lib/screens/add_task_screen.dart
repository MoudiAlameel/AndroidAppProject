import 'package:flutter/material.dart';

import '../app_state.dart';
import '../database/db_dates.dart';
import '../models/subtask.dart';
import '../models/task.dart';
import '../services/tamam_backend.dart';
import '../widgets/tamam_widgets.dart';

class AddTaskScreen extends StatefulWidget {
  const AddTaskScreen({super.key, this.initialList, this.existingTask});

  final TaskList? initialList;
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

  List<TaskList> _lists = const [];
  int? _selectedListId;
  DateTime? _dueDate;
  TimeOfDay? _dueTime;
  int _priority = Task.priorityNormal;
  final List<Subtask> _subtasks = [];
  bool _saving = false;

  // due date/time the task had when we opened it for editing. old tasks can
  // keep a past date, but a new or changed date has to be in the future
  DateTime? _originalDueDate;
  TimeOfDay? _originalDueTime;

  bool get _isEdit => widget.existingTask != null;

  @override
  void initState() {
    super.initState();
    _setup();
  }

  Future<void> _setup() async {
    var lists = AppState.lists.value;
    if (lists.isEmpty && AppState.currentUserId.value != null) {
      lists = await ListService.loadLists();
    }

    if (!mounted) return;
    setState(() {
      _lists = lists;
      if (widget.existingTask != null) {
        final t = widget.existingTask!;
        _titleController.text = t.title;
        _notesController.text = t.notes ?? '';
        _selectedListId = t.listId;
        _priority = t.priority;
        if (t.dueDate != null && t.dueDate!.isNotEmpty) {
          _dueDate = DateTime.tryParse(t.dueDate!);
        }
        if (t.dueTime != null && t.dueTime!.contains(':')) {
          final parts = t.dueTime!.split(':');
          final h = int.tryParse(parts[0]);
          final m = int.tryParse(parts[1]);
          if (h != null && m != null) {
            _dueTime = TimeOfDay(hour: h, minute: m);
          }
        }
        _originalDueDate = _dueDate;
        _originalDueTime = _dueTime;
      } else {
        _selectedListId = widget.initialList?.dbId;
        if (_selectedListId == null && lists.isNotEmpty) {
          final inbox = lists.where((l) => l.isDefault).toList();
          _selectedListId = inbox.isNotEmpty ? inbox.first.dbId : lists.first.dbId;
        }
      }
    });

    if (widget.existingTask != null) {
      final loadedSubtasks = await TaskService.getSubtasks(widget.existingTask!.id);
      if (mounted) {
        setState(() {
          _subtasks
            ..clear()
            ..addAll(loadedSubtasks);
        });
      }
    }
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
    // new tasks can't be due in the past. when editing, the task's own date
    // stays pickable (even if it's past) so you can keep it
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
    if (picked != null && mounted) {
      setState(() => _dueDate = picked);
    }
  }

  Future<void> _pickTime() async {
    if (_dueDate == null) {
      await _pickDate();
      if (_dueDate == null || !mounted) return;
    }
    final picked = await showTimePicker(
      context: context,
      initialTime: _dueTime ?? const TimeOfDay(hour: 18, minute: 0),
    );
    if (picked != null && mounted) {
      setState(() => _dueTime = picked);
    }
  }

  void _addSubtaskRow() {
    final text = _subtaskController.text.trim();
    if (text.isEmpty) return;
    setState(() {
      _subtasks.add(Subtask(title: text, position: _subtasks.length));
      _subtaskController.clear();
    });
  }

  bool get _dueChanged =>
      _dueDate != _originalDueDate || _dueTime != _originalDueTime;

  /// true if the picked due date (and time if there is one) already passed
  bool get _dueIsInPast {
    if (_dueDate == null) return false;
    final now = DateTime.now();
    final d = _dueDate!;
    if (_dueTime == null) {
      return DateTime(d.year, d.month, d.day)
          .isBefore(DateTime(now.year, now.month, now.day));
    }
    final due =
        DateTime(d.year, d.month, d.day, _dueTime!.hour, _dueTime!.minute);
    return due.isBefore(now);
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    // if they typed a subtask but didn't hit +, add it instead of losing it
    _addSubtaskRow();
    if (!_formKey.currentState!.validate()) return;
    if (_dueChanged && _dueIsInPast) {
      _showSnack('The due date and time can\'t be in the past.');
      return;
    }
    if (_selectedListId == null) {
      _showSnack('Please choose a list first.');
      return;
    }

    setState(() => _saving = true);

    final dueDateText =
        _dueDate == null ? null : DbDates.formatDate(_dueDate!);
    final dueTimeText = _dueTime == null
        ? null
        : '${_dueTime!.hour.toString().padLeft(2, '0')}:'
            '${_dueTime!.minute.toString().padLeft(2, '0')}';

    var ok = false;
    if (_isEdit) {
      final t = widget.existingTask!;
      t.listId = _selectedListId!;
      t.title = _titleController.text.trim();
      t.notes = _notesController.text.trim().isEmpty
          ? null
          : _notesController.text.trim();
      t.dueDate = dueDateText;
      t.dueTime = dueDateText == null ? null : dueTimeText;
      t.priority = _priority;
      ok = await TaskService.updateTask(t, subtasks: _subtasks);
    } else {
      final newId = await TaskService.addTask(
        listId: _selectedListId!,
        title: _titleController.text.trim(),
        notes: _notesController.text.trim().isEmpty
            ? null
            : _notesController.text.trim(),
        dueDate: dueDateText,
        dueTime: dueDateText == null ? null : dueTimeText,
        priority: _priority,
        subtasks: _subtasks,
      );
      ok = newId != -1;
    }

    if (!mounted) return;
    setState(() => _saving = false);

    if (ok) {
      Navigator.of(context).pop(true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save task. Try again.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Edit task' : 'Add task'),
      ),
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
              validator: (v) {
                if (v == null || v.trim().isEmpty) {
                  return 'Please enter a task title';
                }
                if (v.trim().length > maxTitleLength) {
                  return 'Please use $maxTitleLength characters or fewer';
                }
                return null;
              },
              decoration: const InputDecoration(
                hintText: 'e.g. Finish mobile lab 7',
              ),
            ),
            const SizedBox(height: 18),
            const FieldLabel('Notes'),
            TextFormField(
              controller: _notesController,
              minLines: 2,
              maxLines: 4,
              maxLength: maxNotesLength,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                hintText: 'Optional details...',
              ),
            ),
            const SizedBox(height: 18),
            const FieldLabel('List'),
            if (_lists.isNotEmpty)
              DropdownButtonFormField<int>(
                initialValue: _selectedListId,
                items: [
                  for (final list in _lists)
                    if (list.dbId != null)
                      DropdownMenuItem<int>(
                        value: list.dbId!,
                        child: Text(list.name),
                      ),
                ],
                onChanged: (value) => setState(() => _selectedListId = value),
              ),
            const SizedBox(height: 18),
            const FieldLabel('Due date & time'),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickDate,
                    icon: const Icon(Icons.calendar_today_outlined),
                    label: Text(
                      _dueDate == null
                          ? 'Pick date'
                          : DbDates.formatDate(_dueDate!),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickTime,
                    icon: const Icon(Icons.access_time_rounded),
                    label: Text(
                      _dueTime == null
                          ? 'Pick time'
                          : _dueTime!.format(context),
                    ),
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
            const FieldLabel('Priority'),
            SegmentedButton<int>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: Task.priorityLow, label: Text('Low')),
                ButtonSegment(value: Task.priorityNormal, label: Text('Normal')),
                ButtonSegment(value: Task.priorityHigh, label: Text('High')),
              ],
              selected: {_priority},
              onSelectionChanged: (s) => setState(() => _priority = s.first),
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
                    onSubmitted: (_) => _addSubtaskRow(),
                    decoration: const InputDecoration(
                      hintText: 'Add a step...',
                      counterText: '',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: _addSubtaskRow,
                  icon: const Icon(Icons.add_rounded),
                ),
              ],
            ),
            const SizedBox(height: 8),
            for (var i = 0; i < _subtasks.length; i++)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Checkbox(
                  value: _subtasks[i].isDone,
                  onChanged: (v) {
                    setState(() => _subtasks[i].isDone = v ?? false);
                  },
                ),
                title: Text(_subtasks[i].title, style: textTheme.bodyLarge),
                trailing: IconButton(
                  icon: Icon(Icons.delete_outline_rounded, color: cs.error),
                  onPressed: () => setState(() => _subtasks.removeAt(i)),
                ),
              ),
            const SizedBox(height: 24),
            PrimaryButton(
              label: _isEdit ? 'Save changes' : 'Save task',
              loading: _saving,
              onPressed: _save,
            ),
          ],
        ),
      ),
    );
  }
}
