import 'package:flutter/material.dart';

import '../routes.dart';
import '../theme/tamam_theme.dart';
import '../utils/validators.dart';
import '../widgets/tamam_widgets.dart';

/// Screen 2: Welcome (first launch).
///
/// Short intro, an optional display name and the "Let's plan" button.
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _letsPlan() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);
    final name = _nameController.text.trim();

    // TODO(coding team): save the name and remember that Welcome was seen:
    //   final prefs = await SharedPreferences.getInstance();
    //   if (name.isNotEmpty) await prefs.setString('display_name', name);
    //   await prefs.setBool('seen_welcome', true);
    debugPrint('Welcome name: "$name"');

    if (!mounted) return;
    setState(() => _saving = false);
    Navigator.of(context).pushReplacementNamed(Routes.signIn);
  }

  @override
  Widget build(BuildContext context) {
    // The start-up screens always use the light design.
    return Theme(
      data: TamamTheme.light,
      child: Scaffold(
        backgroundColor: TamamColors.background,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const TamamLogo(size: 44),
                  const SizedBox(height: 28),
                  Text(
                    'A little structure.\nA lighter day.',
                    style: TamamTheme.light.textTheme.headlineLarge?.copyWith(
                      fontSize: 36,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Plan your study and everyday tasks in one place.',
                    style: TextStyle(
                      fontSize: 18,
                      color: TamamColors.textMuted,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 24),
                  const _WelcomeIllustration(),
                  const SizedBox(height: 24),
                  const Text(
                    'What should we call you?',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: TamamColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _nameController,
                    validator: Validators.optionalName,
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.done,
                    autofillHints: const [AutofillHints.givenName],
                    onFieldSubmitted: (_) => _letsPlan(),
                    style: const TextStyle(
                      fontSize: 17,
                      color: TamamColors.textDark,
                    ),
                    decoration: const InputDecoration(
                      hintText: 'Your name',
                      suffixIcon: Padding(
                        padding: EdgeInsets.only(right: 16),
                        child: Align(
                          widthFactor: 1,
                          child: Text(
                            'Optional',
                            style: TextStyle(color: TamamColors.textMuted),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  PrimaryButton(
                    label: 'Let’s plan',
                    loading: _saving,
                    onPressed: _letsPlan,
                  ),
                  const SizedBox(height: 12),
                  const Center(
                    child: Text(
                      'Your tasks stay on this device.',
                      style: TextStyle(
                        fontSize: 14,
                        color: TamamColors.textMuted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Three tilted task cards on a mint blob, drawn with widgets (no image file).
class _WelcomeIllustration extends StatelessWidget {
  const _WelcomeIllustration();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 270,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: -40,
            right: -60,
            top: 20,
            bottom: 0,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: TamamColors.mint.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(160),
              ),
            ),
          ),
          const Positioned(
            left: 16,
            top: 10,
            right: 40,
            child: _IllustrationCard(angle: -0.04, icon: Icons.school_rounded),
          ),
          const Positioned(
            left: 44,
            top: 100,
            right: 16,
            child: _IllustrationCard(
              angle: -0.02,
              icon: Icons.menu_book_outlined,
            ),
          ),
          const Positioned(
            left: 64,
            top: 186,
            right: 0,
            child: _IllustrationCard(
              angle: -0.04,
              icon: Icons.event_note_outlined,
            ),
          ),
        ],
      ),
    );
  }
}

class _IllustrationCard extends StatelessWidget {
  const _IllustrationCard({required this.angle, required this.icon});

  final double angle;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    Widget line(double width) => Container(
      width: width,
      height: 8,
      decoration: BoxDecoration(
        color: TamamColors.border,
        borderRadius: BorderRadius.circular(4),
      ),
    );

    return Transform.rotate(
      angle: angle,
      child: Container(
        height: 76,
        padding: const EdgeInsets.symmetric(horizontal: 18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: TamamColors.border),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: const BoxDecoration(
                color: TamamColors.primary,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_rounded,
                color: Colors.white,
                size: 22,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FractionallySizedBox(widthFactor: 0.85, child: line(0)),
                  const SizedBox(height: 8),
                  FractionallySizedBox(widthFactor: 0.6, child: line(0)),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Icon(icon, color: TamamColors.blue, size: 36),
          ],
        ),
      ),
    );
  }
}
