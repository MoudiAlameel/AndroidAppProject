import 'package:flutter/material.dart';

import '../app_state.dart';
import '../theme/tamam_theme.dart';
import 'tamam_widgets.dart';

/// Name and color chosen in the New list sheet.
class ListDraft {
  const ListDraft({required this.name, required this.color});

  final String name;
  final Color color;
}

/// Screen 8: New list (bottom sheet).
///
/// Also used to rename a list: pass [existing] and the sheet opens filled in
/// with "Save" instead of "Create list".
///
/// [takenNames] are the names of the other lists, used to block duplicates.
/// Returns the new name and color, or null if the user cancelled.
Future<ListDraft?> showNewListSheet(
  BuildContext context, {
  required Iterable<String> takenNames,
  TaskList? existing,
}) {
  return showModalBottomSheet<ListDraft>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _NewListSheet(
      takenNames: takenNames
          .map((n) => n.trim().toLowerCase())
          .where((n) => n != existing?.name.trim().toLowerCase())
          .toSet(),
      existing: existing,
    ),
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
  static const int maxNameLength = 30;

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name = TextEditingController(
    text: widget.existing?.name ?? '',
  );
  late Color _color = widget.existing?.color ?? TamamColors.listColors.first;

  bool get _isEdit => widget.existing != null;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  String? _validateName(String? value) {
    final name = value?.trim() ?? '';
    if (name.isEmpty) return 'Please enter a list name';
    if (name.length > maxNameLength) {
      return 'Please use $maxNameLength characters or fewer';
    }
    if (widget.takenNames.contains(name.toLowerCase())) {
      return 'You already have a list with this name';
    }
    return null;
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context)
        .pop(ListDraft(name: _name.text.trim(), color: _color));
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final previewName = _name.text.trim().isEmpty
        ? 'List name'
        : _name.text.trim();

    return Padding(
      // Move the sheet up when the keyboard opens.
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
              Text(
                _isEdit ? 'Rename list' : 'New list',
                style: textTheme.headlineSmall?.copyWith(fontSize: 28),
              ),
              const SizedBox(height: 6),
              Text(
                'Give the list a name and a color.',
                style: textTheme.bodyMedium?.copyWith(fontSize: 16),
              ),
              const SizedBox(height: 20),
              const FieldLabel('List name'),
              TextFormField(
                controller: _name,
                autofocus: !_isEdit,
                validator: _validateName,
                maxLength: maxNameLength,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.done,
                onChanged: (_) => setState(() {}),
                onFieldSubmitted: (_) => _save(),
                style: textTheme.bodyLarge?.copyWith(fontSize: 17),
                decoration: const InputDecoration(
                  hintText: 'e.g. Graduation project',
                ),
              ),
              const SizedBox(height: 8),
              const FieldLabel('Color'),
              ColorPickerRow(
                selected: _color,
                onSelected: (c) => setState(() => _color = c),
              ),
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
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            previewName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.titleMedium,
                          ),
                          Text(
                            '${widget.existing?.activeCount ?? 0} active',
                            style: textTheme.bodyMedium,
                          ),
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
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _save,
                      child: Text(_isEdit ? 'Save' : 'Create list'),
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

/// Row of the six list colors. The selected one has a ring around it.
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
    const count = 6;
    const gap = 8.0;
    return LayoutBuilder(
      builder: (context, constraints) {
        // Shrink the dots on narrow screens so all six fit on one row.
        // Each dot has a 4 px ring around it (8 px in total).
        final fit = (constraints.maxWidth - gap * (count - 1)) / count - 8;
        final dotSize = fit < size ? fit : size;
        return Row(
          children: [
            for (final (i, color) in TamamColors.listColors.indexed) ...[
              if (i > 0) const SizedBox(width: gap),
              _ColorDot(
                color: color,
                size: dotSize,
                selected: color.toARGB32() == selected.toARGB32(),
                onTap: () => onSelected(color),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _ColorDot extends StatelessWidget {
  const _ColorDot({
    required this.color,
    required this.size,
    required this.selected,
    required this.onTap,
  });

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
              color: selected ? color : Colors.transparent,
              width: 2.5,
            ),
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
        ),
      ),
    );
  }
}

/// What the user picked in the List options sheet.
sealed class ListOption {
  const ListOption();
}

class RenameListOption extends ListOption {
  const RenameListOption();
}

class ChangeColorOption extends ListOption {
  const ChangeColorOption(this.color);
  final Color color;
}

class DeleteListOption extends ListOption {
  const DeleteListOption();
}

/// Screen 9: List options (long-press menu on a list).
///
/// Rename, change color or delete. Inbox ([TaskList.isDefault]) cannot be
/// renamed or deleted. Returns null when closed without a choice.
Future<ListOption?> showListOptionsSheet(BuildContext context, TaskList list) {
  return showModalBottomSheet<ListOption>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _ListOptionsSheet(list: list),
  );
}

class _ListOptionsSheet extends StatelessWidget {
  const _ListOptionsSheet({required this.list});

  final TaskList list;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final canEdit = !list.isDefault;

    Widget divider() => Divider(height: 1, color: cs.outlineVariant);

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
                  color: list.color,
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      list.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.headlineSmall,
                    ),
                    Text(
                      '${list.activeCount} active · '
                      '${list.completedCount} completed',
                      style: textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          divider(),
          if (canEdit) ...[
            ListTile(
              contentPadding: EdgeInsets.zero,
              minTileHeight: 64,
              leading: Icon(Icons.edit_outlined, color: cs.onSurface),
              title: const Text('Rename list', style: TextStyle(fontSize: 18)),
              onTap: () => Navigator.of(context).pop(const RenameListOption()),
            ),
            divider(),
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
                  selected: list.color,
                  onSelected: (color) =>
                      Navigator.of(context).pop(ChangeColorOption(color)),
                ),
              ],
            ),
          ),
          divider(),
          if (canEdit)
            ListTile(
              contentPadding: EdgeInsets.zero,
              minTileHeight: 64,
              leading: Icon(Icons.delete_outline_rounded, color: cs.error),
              title: Text(
                'Delete list',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: cs.error,
                ),
              ),
              onTap: () => Navigator.of(context).pop(const DeleteListOption()),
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
              textStyle: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}
