import 'package:flutter/material.dart';

import '../theme/tamam_theme.dart';
import '../utils/validators.dart';

/// Shows a short message at the bottom of the screen (replacing any old one).
void showSnack(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// The white rounded card with a thin border used all over the app.
/// Pass [onTap] / [onLongPress] to make it tappable.
class TamamCard extends StatelessWidget {
  const TamamCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 16,
    this.borderColor,
    this.onTap,
    this.onLongPress,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color? borderColor;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: cs.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
        side: BorderSide(color: borderColor ?? cs.outlineVariant),
      ),
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// Green check circle + "TAMAM" text.
class TamamLogo extends StatelessWidget {
  const TamamLogo({super.key, this.size = 52});

  final double size;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(color: cs.primary, shape: BoxShape.circle),
          child:
              Icon(Icons.check_rounded, color: Colors.white, size: size * 0.7),
        ),
        SizedBox(width: size * 0.35),
        Text(
          'TAMAM',
          style: TextStyle(
            fontSize: size * 0.62,
            fontWeight: FontWeight.w800,
            letterSpacing: 1,
            color: cs.onSurface,
          ),
        ),
      ],
    );
  }
}

/// Round green avatar with the user's first letter.
class Avatar extends StatelessWidget {
  const Avatar({super.key, required this.initial, this.size = 64});

  final String initial;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primary,
        shape: BoxShape.circle,
      ),
      child: Text(
        initial,
        style: TextStyle(
            color: Colors.white,
            fontSize: size * 0.42,
            fontWeight: FontWeight.w800),
      ),
    );
  }
}

/// Bold label above a text field ("Email", "Password", ...).
class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(text, style: Theme.of(context).textTheme.labelLarge),
    );
  }
}

/// Password field with an eye button to show or hide what you typed.
class PasswordField extends StatefulWidget {
  const PasswordField({
    super.key,
    required this.controller,
    required this.validator,
    this.textInputAction = TextInputAction.next,
    this.onFieldSubmitted,
    this.onChanged,
    this.autofillHints,
    this.extraIcon,
  });

  final TextEditingController controller;
  final FormFieldValidator<String> validator;
  final TextInputAction textInputAction;
  final ValueChanged<String>? onFieldSubmitted;
  final ValueChanged<String>? onChanged;
  final Iterable<String>? autofillHints;

  /// Optional icon before the eye button (e.g. a check mark when the
  /// confirm password matches).
  final Widget? extraIcon;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _hidden = true;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: widget.controller,
      validator: widget.validator,
      obscureText: _hidden,
      enableSuggestions: false,
      autocorrect: false,
      textInputAction: widget.textInputAction,
      onFieldSubmitted: widget.onFieldSubmitted,
      onChanged: widget.onChanged,
      autofillHints: widget.autofillHints,
      style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontSize: 17),
      decoration: InputDecoration(
        suffixIcon: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (widget.extraIcon != null) widget.extraIcon!,
            IconButton(
              tooltip: _hidden ? 'Show password' : 'Hide password',
              icon: Icon(
                _hidden
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                color: TamamColors.textMuted,
              ),
              onPressed: () => setState(() => _hidden = !_hidden),
            ),
          ],
        ),
      ),
    );
  }
}

/// Full-width green button that shows a spinner while [loading] is true.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: loading ? null : onPressed,
      child: loading
          ? const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                  strokeWidth: 2.5, color: Colors.white),
            )
          : Text(label),
    );
  }
}

/// The "Don't have an account? Sign up" row.
class AuthSwitchRow extends StatelessWidget {
  const AuthSwitchRow({
    super.key,
    required this.question,
    required this.action,
    required this.onTap,
  });

  final String question;
  final String action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(question,
            style: const TextStyle(fontSize: 16, color: TamamColors.textMuted)),
        TextButton(
          onPressed: onTap,
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            minimumSize: const Size(0, 40),
            textStyle:
                const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          child: Text(action),
        ),
      ],
    );
  }
}

/// 4 bars + a label showing how strong the password is (sign up).
class PasswordStrengthMeter extends StatelessWidget {
  const PasswordStrengthMeter({super.key, required this.strength});

  final PasswordStrength strength;

  Color get _color {
    switch (strength) {
      case PasswordStrength.none:
        return TamamColors.border;
      case PasswordStrength.weak:
        return TamamColors.error;
      case PasswordStrength.fair:
        return TamamColors.warning;
      case PasswordStrength.strong:
      case PasswordStrength.veryStrong:
        return TamamColors.primary;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (strength == PasswordStrength.none) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              for (var i = 0; i < 4; i++)
                Expanded(
                  child: Container(
                    height: 5,
                    margin: EdgeInsets.only(right: i < 3 ? 6 : 0),
                    decoration: BoxDecoration(
                      color: i < strength.bars ? _color : TamamColors.border,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${strength.label} · at least ${Validators.minPasswordLength} characters',
            style: TextStyle(fontSize: 14, color: _color),
          ),
        ],
      ),
    );
  }
}

/// Picture, title, message and an optional "Add task" button, shown when a
/// list, search or day has no tasks.
class EmptyListState extends StatelessWidget {
  const EmptyListState({
    super.key,
    this.title = 'Nothing here yet',
    this.message = 'Add your first task to this list.',
    this.onAddTask,
  });

  final String title;
  final String message;

  /// Pass null to hide the "Add task" button.
  final VoidCallback? onAddTask;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    // a blank note card on a mint circle, drawn with widgets (no image file)
    Widget line(double width) => Container(
          width: width,
          height: 8,
          decoration: BoxDecoration(
            color: cs.primary.withValues(alpha: 0.3),
            borderRadius: BorderRadius.circular(4),
          ),
        );
    final picture = Container(
      width: 200,
      height: 200,
      alignment: Alignment.center,
      decoration:
          BoxDecoration(color: cs.primaryContainer, shape: BoxShape.circle),
      child: Container(
        width: 100,
        height: 120,
        padding: const EdgeInsets.fromLTRB(18, 22, 18, 18),
        decoration: BoxDecoration(
          color: cs.surface,
          borderRadius: BorderRadius.circular(12),
          border:
              Border.all(color: cs.primary.withValues(alpha: 0.4), width: 3),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            line(64),
            const SizedBox(height: 12),
            line(44),
            const SizedBox(height: 12),
            line(56)
          ],
        ),
      ),
    );

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            picture,
            const SizedBox(height: 28),
            Text(title,
                textAlign: TextAlign.center,
                style: textTheme.headlineSmall?.copyWith(fontSize: 28)),
            const SizedBox(height: 8),
            Text(message,
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium?.copyWith(fontSize: 17)),
            if (onAddTask != null) ...[
              const SizedBox(height: 24),
              SizedBox(
                width: 220,
                child: ElevatedButton.icon(
                  onPressed: onAddTask,
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Add task'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
