import 'package:flutter/material.dart';

import '../app_state.dart';
import '../routes.dart';
import '../services/tamam_backend.dart';
import '../widgets/tamam_dialogs.dart';
import '../widgets/tamam_widgets.dart';

/// Screen 22: Settings (the Settings tab of the bottom bar).
///
/// Profile, Light / Dark / System theme, data tools and About.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  void _showMessage(BuildContext context, String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _deleteCompleted(BuildContext context) async {
    final confirmed = await showTamamConfirmDialog(
      context,
      icon: Icons.delete_outline_rounded,
      title: 'Delete completed tasks?',
      message:
          'All completed tasks and their subtasks will be deleted. '
          'Active tasks are kept.',
      confirmLabel: 'Delete',
    );
    if (!confirmed || !context.mounted) return;

    final deletedCount = await TaskService.deleteCompletedTasks();
    if (!context.mounted) return;
    if (AppState.currentUserId.value == null) {
      _showMessage(context, 'Completed tasks deleted');
    } else if (deletedCount == 0) {
      _showMessage(context, 'No completed tasks to delete');
    } else {
      _showMessage(
        context,
        'Deleted $deletedCount completed ${deletedCount == 1 ? 'task' : 'tasks'}',
      );
    }
  }

  Future<void> _resetAppData(BuildContext context) async {
    final confirmed = await showTamamConfirmDialog(
      context,
      icon: Icons.restart_alt_rounded,
      title: 'Reset app data?',
      message:
          'This deletes all tasks and lists on this device and '
          'starts fresh with an empty Inbox.',
      confirmLabel: 'Reset',
    );
    if (!confirmed || !context.mounted) return;

    await SettingsService.resetUserData();
    if (!context.mounted) return;
    Navigator.of(context)
        .pushNamedAndRemoveUntil(Routes.splash, (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 16),
              child: Text('Settings', style: textTheme.headlineLarge),
            ),

            // Profile
            ValueListenableBuilder<AppUser>(
              valueListenable: AppState.user,
              builder: (context, user, _) => _SettingsCard(
                onTap: () => Navigator.of(context).pushNamed(Routes.account),
                child: Row(
                  children: [
                    Avatar(initial: user.initial, size: 64),
                    const SizedBox(width: 18),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user.firstName,
                            style: textTheme.titleLarge,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Personalize your planner',
                            style: textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.edit_outlined, color: cs.onSurface),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Appearance
            _SettingsCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Appearance', style: textTheme.titleLarge),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Text('Theme', style: textTheme.bodyLarge),
                      const SizedBox(width: 16),
                      const Expanded(child: _ThemePicker()),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Your data
            _SettingsCard(
              padding: const EdgeInsets.fromLTRB(20, 18, 8, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Your data', style: textTheme.titleLarge),
                  const SizedBox(height: 4),
                  _DataRow(
                    icon: Icons.check_circle_outline_rounded,
                    label: 'Completed tasks',
                    onTap: () =>
                        Navigator.of(context).pushNamed(Routes.completedTasks),
                  ),
                  Divider(height: 1, color: cs.outlineVariant),
                  _DataRow(
                    icon: Icons.download_outlined,
                    label: 'Export report',
                    onTap: () =>
                        Navigator.of(context).pushNamed(Routes.exportReport),
                  ),
                  Divider(height: 1, color: cs.outlineVariant),
                  _DataRow(
                    icon: Icons.delete_outline_rounded,
                    label: 'Delete completed tasks',
                    color: cs.error,
                    onTap: () => _deleteCompleted(context),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Reset
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: cs.error,
                side: BorderSide(color: cs.error.withValues(alpha: 0.7)),
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                textStyle: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
              onPressed: () => _resetAppData(context),
              icon: const Icon(Icons.restart_alt_rounded),
              label: const Text('Reset app data'),
            ),
            const SizedBox(height: 16),

            // About
            _SettingsCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('About', style: textTheme.titleLarge),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color: cs.primary,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.check_rounded,
                          color: Colors.white,
                          size: 36,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'TAMAM',
                              style: textTheme.titleLarge?.copyWith(
                                letterSpacing: 1,
                              ),
                            ),
                            Text(
                              'Student to-do planner',
                              style: textTheme.bodyLarge,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  // TODO(coding team): read the version with package_info_plus
                  // if you want to show it here.
                  Text(
                    'Tasks are saved on this device and synced to your account.',
                    style: textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Light / Dark / System switch. Changes AppState.themeMode, which
/// MaterialApp listens to.
class _ThemePicker extends StatelessWidget {
  const _ThemePicker();

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: AppState.themeMode,
      builder: (context, mode, _) => SegmentedButton<ThemeMode>(
        showSelectedIcon: false,
        style: ButtonStyle(
          visualDensity: VisualDensity.compact,
          backgroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? Theme.of(context).colorScheme.primary
                : Colors.transparent,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? Colors.white
                : Theme.of(context).colorScheme.onSurface,
          ),
        ),
        segments: const [
          ButtonSegment(value: ThemeMode.light, label: Text('Light')),
          ButtonSegment(value: ThemeMode.dark, label: Text('Dark')),
          ButtonSegment(value: ThemeMode.system, label: Text('System')),
        ],
        selected: {mode},
        onSelectionChanged: (selection) {
          SettingsService.saveTheme(selection.first);
        },
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(20),
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: cs.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: cs.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

class _DataRow extends StatelessWidget {
  const _DataRow({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final rowColor = color ?? Theme.of(context).colorScheme.onSurface;
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.only(right: 8),
      leading: Icon(icon, color: rowColor),
      title: Text(
        label,
        style: TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w600,
          color: rowColor,
        ),
      ),
      trailing: Icon(Icons.chevron_right_rounded, color: rowColor),
    );
  }
}
