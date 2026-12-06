import 'package:flutter/material.dart';

import '../app_state.dart';
import '../models/user.dart';
import '../routes.dart';
import '../services/auth_service.dart';
import '../utils/validators.dart';
import '../widgets/tamam_dialogs.dart';
import '../widgets/tamam_nav.dart';
import '../widgets/tamam_widgets.dart';

/// Account: your name and email, edit profile, change password, sign out
/// and delete account.
class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key});

  Future<void> _editProfile(BuildContext context) async {
    final user = AppState.currentUser.value!;
    final newName = await showTextInputDialog(
      context,
      title: 'Edit profile',
      label: 'Full name',
      confirmLabel: 'Save',
      initialValue: user.fullName,
      validator: Validators.fullName,
      maxLength: 50,
      textCapitalization: TextCapitalization.words,
    );
    if (newName == null || newName == user.fullName) return;

    final ok = await AuthService.updateFullName(newName);
    if (!context.mounted) return;
    showSnack(context, ok ? 'Profile updated' : 'Could not update profile.');
  }

  Future<void> _changePassword(BuildContext context) async {
    final changed = await showDialog<bool>(
      context: context,
      builder: (_) => const _ChangePasswordDialog(),
    );
    if (changed == true && context.mounted)
      showSnack(context, 'Password changed');
  }

  Future<void> _signOut(BuildContext context) async {
    final confirmed = await showSignOutDialog(context);
    if (!confirmed) return;
    await AuthService.signOut();
    if (!context.mounted) return;
    Navigator.of(context)
        .pushNamedAndRemoveUntil(Routes.signIn, (route) => false);
  }

  Future<void> _deleteAccount(BuildContext context) async {
    final confirmed = await showTamamConfirmDialog(
      context,
      icon: Icons.delete_outline_rounded,
      title: 'Delete account?',
      message: 'This deletes your account and the tasks saved in it. '
          'This cannot be undone.',
      confirmLabel: 'Delete',
    );
    if (!confirmed) return;
    await AuthService.deleteAccount();
    if (!context.mounted) return;
    Navigator.of(context)
        .pushNamedAndRemoveUntil(Routes.signIn, (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        leading: const BackButton(),
        titleSpacing: 0,
        title: const Text('Account'),
      ),
      bottomNavigationBar: const TamamBottomNav(
        selectedIndex: TamamBottomNav.settings,
      ),
      body: ValueListenableBuilder<User?>(
        valueListenable: AppState.currentUser,
        builder: (context, user, _) => ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            _Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 28),
                child: Column(
                  children: [
                    Avatar(initial: user?.initial ?? '?', size: 96),
                    const SizedBox(height: 16),
                    Text(
                      user?.fullName ?? '',
                      textAlign: TextAlign.center,
                      style: textTheme.titleLarge,
                    ),
                    const SizedBox(height: 4),
                    Text(user?.email ?? '', style: textTheme.bodyMedium),
                    const SizedBox(height: 14),
                    const _LocalStorageChip(),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            _Card(
              child: Column(
                children: [
                  _ActionRow(
                    icon: Icons.edit_outlined,
                    label: 'Edit profile',
                    onTap: () => _editProfile(context),
                  ),
                  Divider(height: 1, color: cs.outlineVariant),
                  _ActionRow(
                    icon: Icons.lock_outline_rounded,
                    label: 'Change password',
                    onTap: () => _changePassword(context),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: cs.error,
                side: BorderSide(color: cs.error, width: 1.5),
                textStyle: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              onPressed: () => _signOut(context),
              child: const Text('Sign out'),
            ),
            const SizedBox(height: 8),
            Center(
              child: TextButton(
                style: TextButton.styleFrom(
                  foregroundColor: cs.onSurfaceVariant,
                  textStyle: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                onPressed: () => _deleteAccount(context),
                child: const Text('Delete account'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TamamCard(radius: 18, padding: EdgeInsets.zero, child: child);
  }
}

class _LocalStorageChip extends StatelessWidget {
  const _LocalStorageChip();

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: cs.primaryContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.phone_android, size: 15, color: cs.onPrimaryContainer),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              'Saved on this device',
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 15, color: cs.onPrimaryContainer),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({required this.icon, required this.label, this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ListTile(
      onTap: onTap,
      enabled: onTap != null,
      minTileHeight: 64,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20),
      leading: Icon(icon, color: cs.onSurface),
      title: Text(label, style: const TextStyle(fontSize: 18)),
      trailing: Icon(Icons.chevron_right_rounded, color: cs.onSurfaceVariant),
    );
  }
}

/// Change password dialog: current, new, and confirm.
class _ChangePasswordDialog extends StatefulWidget {
  const _ChangePasswordDialog();

  @override
  State<_ChangePasswordDialog> createState() => _ChangePasswordDialogState();
}

class _ChangePasswordDialogState extends State<_ChangePasswordDialog> {
  final _formKey = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _new = TextEditingController();
  final _confirm = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _current.dispose();
    _new.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    final error = await AuthService.changePassword(_current.text, _new.text);
    if (!mounted) return;
    if (error == null) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _error = error;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Change password'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const FieldLabel('Current password'),
              PasswordField(
                controller: _current,
                validator: Validators.passwordRequired,
              ),
              const SizedBox(height: 16),
              const FieldLabel('New password'),
              PasswordField(
                controller: _new,
                validator: (value) {
                  final error = Validators.newPassword(value);
                  if (error != null) return error;
                  if (value == _current.text) {
                    return 'Use a different password';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              const FieldLabel('Confirm new password'),
              PasswordField(
                controller: _confirm,
                textInputAction: TextInputAction.done,
                validator: (value) =>
                    Validators.confirmPassword(value, _new.text),
                onFieldSubmitted: (_) => _save(),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _loading ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: _loading ? null : _save,
          child: _loading
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Save'),
        ),
      ],
    );
  }
}
