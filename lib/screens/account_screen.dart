import 'package:flutter/material.dart';

import '../app_state.dart';
import '../routes.dart';
import '../utils/validators.dart';
import '../widgets/tamam_dialogs.dart';
import '../widgets/tamam_nav.dart';
import '../widgets/tamam_widgets.dart';

/// Screen 23: Account.
///
/// Profile, sync status, edit profile, change password, sync now, sign out
/// and delete account. Opened from the profile card on Settings.
class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  bool _syncing = false;

  // TODO(coding team): read the real last sync time from the sync service.
  DateTime _lastSynced = DateTime.now().subtract(const Duration(minutes: 2));

  String get _syncLabel {
    if (_syncing) return 'Syncing...';
    final minutes = DateTime.now().difference(_lastSynced).inMinutes;
    if (minutes < 1) return 'Synced · just now';
    if (minutes < 60) return 'Synced · $minutes min ago';
    final hours = minutes ~/ 60;
    if (hours < 24) return 'Synced · $hours h ago';
    return 'Synced · ${hours ~/ 24} d ago';
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _editProfile() async {
    final user = AppState.user.value;
    final newName = await showTextInputDialog(
      context,
      title: 'Edit profile',
      label: 'Full name',
      confirmLabel: 'Save',
      initialValue: user.name,
      validator: Validators.fullName,
      maxLength: 50,
      textCapitalization: TextCapitalization.words,
    );
    if (newName == null || newName == user.name) return;

    // TODO(coding team): save the name in Firebase Auth:
    //   await FirebaseAuth.instance.currentUser!.updateDisplayName(newName);
    AppState.user.value = user.copyWith(name: newName);
    if (mounted) _showMessage('Profile updated');
  }

  Future<void> _changePassword() async {
    final changed = await showDialog<bool>(
      context: context,
      builder: (_) => const _ChangePasswordDialog(),
    );
    if (changed == true && mounted) _showMessage('Password changed');
  }

  Future<void> _syncNow() async {
    if (_syncing) return;
    setState(() => _syncing = true);
    try {
      // TODO(coding team): push local SQLite changes to Firestore and pull
      // remote changes, for example: await SyncService.instance.syncNow();
      await Future<void>.delayed(const Duration(seconds: 1));
      _lastSynced = DateTime.now();
    } catch (e) {
      if (mounted) _showMessage('Sync failed. Check your internet connection.');
    } finally {
      if (mounted) setState(() => _syncing = false);
    }
  }

  Future<void> _signOut() async {
    final confirmed = await showSignOutDialog(context);
    if (!confirmed || !mounted) return;

    // TODO(coding team): finish any pending sync, then sign out:
    //   await FirebaseAuth.instance.signOut();
    //   await GoogleSignIn().signOut(); // if they used Google
    Navigator.of(context)
        .pushNamedAndRemoveUntil(Routes.signIn, (route) => false);
  }

  Future<void> _deleteAccount() async {
    final confirmed = await showTamamConfirmDialog(
      context,
      icon: Icons.delete_outline_rounded,
      title: 'Delete account?',
      message:
          'This deletes your account and the tasks saved in it. '
          'This cannot be undone.',
      confirmLabel: 'Delete',
    );
    if (!confirmed || !mounted) return;

    // TODO(coding team): delete the user's Firestore data, then:
    //   await FirebaseAuth.instance.currentUser!.delete();
    // If it throws 'requires-recent-login', ask the user to sign in again.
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
      body: ValueListenableBuilder<AppUser>(
        valueListenable: AppState.user,
        builder: (context, user, _) => ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            _Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 28),
                child: Column(
                  children: [
                    Avatar(initial: user.initial, size: 96),
                    const SizedBox(height: 16),
                    Text(
                      user.name,
                      textAlign: TextAlign.center,
                      style: textTheme.titleLarge,
                    ),
                    const SizedBox(height: 4),
                    Text(user.email, style: textTheme.bodyMedium),
                    const SizedBox(height: 14),
                    _SyncChip(label: _syncLabel, syncing: _syncing),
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
                    onTap: _editProfile,
                  ),
                  Divider(height: 1, color: cs.outlineVariant),
                  _ActionRow(
                    icon: Icons.lock_outline_rounded,
                    label: 'Change password',
                    onTap: _changePassword,
                  ),
                  Divider(height: 1, color: cs.outlineVariant),
                  _ActionRow(
                    icon: Icons.sync_rounded,
                    label: 'Sync now',
                    onTap: _syncing ? null : _syncNow,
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
              onPressed: _signOut,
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
                onPressed: _deleteAccount,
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
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: cs.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: cs.outlineVariant),
      ),
      child: child,
    );
  }
}

class _SyncChip extends StatelessWidget {
  const _SyncChip({required this.label, required this.syncing});

  final String label;
  final bool syncing;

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
          if (syncing)
            SizedBox(
              width: 12,
              height: 12,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: cs.onPrimaryContainer,
              ),
            )
          else
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: cs.onPrimaryContainer,
                shape: BoxShape.circle,
              ),
            ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              label,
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

/// Change password: current password, new password and confirm.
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
    try {
      // TODO(coding team): re-authenticate, then update the password:
      //   final user = FirebaseAuth.instance.currentUser!;
      //   final cred = EmailAuthProvider.credential(
      //     email: user.email!, password: _current.text);
      //   await user.reauthenticateWithCredential(cred);
      //   await user.updatePassword(_new.text);
      // On 'wrong-password' / 'invalid-credential' set
      //   _error = 'Current password is incorrect.';
      await Future<void>.delayed(const Duration(milliseconds: 600));
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        setState(() => _error = 'Could not change the password. Try again.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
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
