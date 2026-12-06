import 'package:flutter/material.dart';

import '../app_state.dart';
import '../models/task_list.dart';
import '../services/list_service.dart';
import 'tamam_dialogs.dart';
import 'tamam_widgets.dart';

// ---------------------------------------------------------------------------
// New list / rename list sheet
// ---------------------------------------------------------------------------

/// The name + color picked in the new list sheet.
class ListDraft {
  const ListDraft({required this.name, required this.color});

  final String name;
  final Color color;
}

/// Bottom sheet for creating a list. Pass [existing] to rename a list
/// instead (the sheet opens filled in, with "Save" instead of "Create list").
///
/// Returns the chosen name + color, or null if the user cancels.
Future<ListDraft?> showNewListSheet(BuildContext context,
    {TaskList? existing}) {
  // names already used by the user's other lists, to block duplicates
  final takenNames = AppState.lists.value
      .where((list) => list.id != existing?.id)
      .map((list) => list.name.trim().toLowerCase())
      .toSet();

  return showModalBottomSheet<ListDraft>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _NewListSheet(takenNames: takenNames, existing: existing),
  );
}

class _NewListSheet extends StatefulWidget {
  const _NewListSheet({required this.takenNames, this.existing});

  final Set<String> takenNames;
  final TaskList? existing;

  @override
  State<_NewListSheet> createState() => _NewListSheetState();
}

class _NewListSheetState extends State<_NewListSheet> {
  final _formKey = GlobalKey<FormState>();
  late final _nameController =
      TextEditingController(text: widget.existing?.name ?? '');
  late Color _color =
      widget.existing?.displayColor ?? colorFromHex(TaskList.colors.first);

  bool get _isRename => widget.existing != null;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  String? _validateName(String? value) {
    final name = value?.trim() ?? '';
    if (name.isEmpty) return 'Please enter a list name';
    if (name.length > TaskList.maxNameLength) {
      return 'Please use ${TaskList.maxNameLength} characters or fewer';
    }
    if (widget.takenNames.contains(name.toLowerCase())) {
      return 'You already have a list with this name';
    }
    return null;
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context)
        .pop(ListDraft(name: _nameController.text.trim(), color: _color));
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final typedName = _nameController.text.trim();

    return Padding(
      // push the sheet up when the keyboard opens
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(_isRename ? 'Rename list' : 'New list',
                  style: textTheme.headlineSmall?.copyWith(fontSize: 28)),
              const SizedBox(height: 6),
              Text('Give the list a name and a color.',
                  style: textTheme.bodyMedium?.copyWith(fontSize: 16)),
              const SizedBox(height: 20),
              const FieldLabel('List name'),
              TextFormField(
                controller: _nameController,
                autofocus: !_isRename,
                validator: _validateName,
                maxLength: TaskList.maxNameLength,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.done,
                onChanged: (_) => setState(() {}), // update the preview
                onFieldSubmitted: (_) => _save(),
                style: textTheme.bodyLarge?.copyWith(fontSize: 17),
                decoration:
                    const InputDecoration(hintText: 'e.g. Graduation project'),
              ),
              const SizedBox(height: 8),
              const FieldLabel('Color'),
              ColorPickerRow(
                  selected: _color,
                  onSelected: (c) => setState(() => _color = c)),
              const SizedBox(height: 20),
              const FieldLabel('Preview'),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: _color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _color.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                          color: _color,
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            typedName.isEmpty ? 'List name' : typedName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.titleMedium,
                          ),
                          Text('${widget.existing?.activeCount ?? 0} active',
                              style: textTheme.bodyMedium),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: cs.primary,
                        side: BorderSide(color: cs.primary),
                        textStyle: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w700),
                      ),
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _save,
                      child: Text(_isRename ? 'Save' : 'Create list'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A row of the 6 list colors. The selected one gets a ring around it.
class ColorPickerRow extends StatelessWidget {
  const ColorPickerRow({
    super.key,
    required this.selected,
    required this.onSelected,
    this.size = 48,
  });

  final Color selected;
  final ValueChanged<Color> onSelected;
  final double size;

  @override
  Widget build(BuildContext context) {
    const gap = 8.0;
    final colors = TaskList.colors.map(colorFromHex).toList();

    return LayoutBuilder(
      builder: (context, constraints) {
        // shrink the dots on narrow screens so all 6 fit on one row
        // (each dot also has a 4px ring around it, 8px in total)
        final fit =
            (constraints.maxWidth - gap * (colors.length - 1)) / colors.length -
                8;
        final dotSize = fit < size ? fit : size;

        return Row(
          children: [
            for (var i = 0; i < colors.length; i++) ...[
              if (i > 0) const SizedBox(width: gap),
              _ColorDot(
                color: colors[i],
                size: dotSize,
                selected: colors[i].toARGB32() == selected.toARGB32(),
                onTap: () => onSelected(colors[i]),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _ColorDot extends StatelessWidget {
  const _ColorDot(
      {required this.color,
      required this.size,
      required this.selected,
      required this.onTap});

  final Color color;
  final double size;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: 'List color',
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: size + 8,
          height: size + 8,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
                color: selected ? color : Colors.transparent, width: 2.5),
          ),
          child: DecoratedBox(
              decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// List options sheet (long press a list, or the ⋮ button on a list)
// ---------------------------------------------------------------------------

/// Shows the options sheet for [list] and does whatever the user picks:
/// rename, change color, or delete (after asking to confirm).
///
/// Returns true if the list was deleted, so a screen showing that list
/// knows to close.
Future<bool> showListOptions(BuildContext context, TaskList list) async {
  final choice = await showModalBottomSheet<_ListOptionChoice>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _ListOptionsSheet(list: list),
  );
  if (choice == null || !context.mounted) return false;

  switch (choice.action) {
    case _ListAction.changeColor:
      await ListService.changeListColor(list, choice.color!);
      return false;

    case _ListAction.rename:
      final draft = await showNewListSheet(context, existing: list);
      if (draft == null) return false;
      final ok = await ListService.updateList(list,
          name: draft.name, color: draft.color);
      if (!ok && context.mounted) showSnack(context, 'Could not update list.');
      return false;

    case _ListAction.delete:
      final confirmed = await showTamamConfirmDialog(
        context,
        icon: Icons.delete_outline_rounded,
        title: 'Delete "${list.name}"?',
        message: list.totalCount == 0
            ? 'This list is empty.'
            : 'Its ${list.totalCount} tasks will move to Inbox, so no task is lost.',
        confirmLabel: 'Delete',
      );
      if (!confirmed) return false;
      final deleted = await ListService.deleteList(list);
      if (context.mounted) {
        showSnack(
            context,
            deleted
                ? 'List deleted. Its tasks moved to Inbox.'
                : 'Could not delete list.');
      }
      return deleted;
  }
}

enum _ListAction { rename, changeColor, delete }

/// What the user tapped in the options sheet ([color] is only set for changeColor).
class _ListOptionChoice {
  const _ListOptionChoice(this.action, [this.color]);

  final _ListAction action;
  final Color? color;
}

class _ListOptionsSheet extends StatelessWidget {
  const _ListOptionsSheet({required this.list});

  final TaskList list;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final canEdit = !list.isInbox; // Inbox can't be renamed or deleted
    final divider = Divider(height: 1, color: cs.outlineVariant);
    void choose(_ListOptionChoice choice) => Navigator.of(context).pop(choice);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                    color: list.displayColor,
                    borderRadius: BorderRadius.circular(14)),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(list.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.headlineSmall),
                    Text(
                        '${list.activeCount} active · ${list.completedCount} completed',
                        style: textTheme.bodyMedium),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          divider,
          if (canEdit) ...[
            ListTile(
              contentPadding: EdgeInsets.zero,
              minTileHeight: 64,
              leading: Icon(Icons.edit_outlined, color: cs.onSurface),
              title: const Text('Rename list', style: TextStyle(fontSize: 18)),
              onTap: () => choose(const _ListOptionChoice(_ListAction.rename)),
            ),
            divider,
          ],
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.palette_outlined, color: cs.onSurface),
                    const SizedBox(width: 16),
                    const Text('Change color', style: TextStyle(fontSize: 18)),
                  ],
                ),
                const SizedBox(height: 12),
                ColorPickerRow(
                  size: 30,
                  selected: list.displayColor,
                  onSelected: (color) =>
                      choose(_ListOptionChoice(_ListAction.changeColor, color)),
                ),
              ],
            ),
          ),
          divider,
          if (canEdit)
            ListTile(
              contentPadding: EdgeInsets.zero,
              minTileHeight: 64,
              leading: Icon(Icons.delete_outline_rounded, color: cs.error),
              title: Text(
                'Delete list',
                style: TextStyle(
                    fontSize: 18, fontWeight: FontWeight.w700, color: cs.error),
              ),
              onTap: () => choose(const _ListOptionChoice(_ListAction.delete)),
            ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).scaffoldBackgroundColor,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              'Deleting a list moves its tasks to Inbox, so no task is lost. '
              'Inbox cannot be renamed or deleted.',
              style: textTheme.bodyMedium?.copyWith(height: 1.4),
            ),
          ),
          const SizedBox(height: 20),
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              foregroundColor: cs.primary,
              side: BorderSide(color: cs.primary),
              textStyle:
                  const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}
