import 'package:flutter/material.dart';

import '../routes.dart';
import '../theme/tamam_theme.dart';
import '../utils/validators.dart';
import '../widgets/tamam_widgets.dart';

/// Screen 5: Forgot password.
///
/// Sends a reset link to the user's email and confirms it was sent.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  bool _loading = false;
  bool _submitted = false;

  /// The email the link was sent to. Null until a link is sent.
  String? _sentTo;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _sendLink() async {
    FocusScope.of(context).unfocus();
    setState(() => _submitted = true);
    if (!_formKey.currentState!.validate()) return;

    setState(() => _loading = true);
    final email = _emailController.text.trim();

    try {
      // TODO(coding team): send the reset email with Firebase Auth:
      //   await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      // For privacy, show the same success message even if no account
      // uses this email ('user-not-found').
      await Future<void>.delayed(const Duration(milliseconds: 600));

      if (!mounted) return;
      setState(() => _sentTo = email);
    } catch (e) {
      // TODO(coding team): map FirebaseAuthException codes, for example
      //   'invalid-email' -> 'Please enter a valid email.'
      //   'network-request-failed' -> 'No internet connection.'
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Could not send the link. Please try again.'),
          ),
        );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _backToSignIn() {
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
    } else {
      navigator.pushReplacementNamed(Routes.signIn);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = TamamTheme.light.textTheme;

    return Theme(
      data: TamamTheme.light,
      child: Scaffold(
        backgroundColor: TamamColors.background,
        appBar: AppBar(
          leading: IconButton(
            tooltip: 'Back',
            icon: const Icon(Icons.arrow_back),
            onPressed: _backToSignIn,
          ),
        ),
        body: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
            child: Form(
              key: _formKey,
              autovalidateMode: _submitted
                  ? AutovalidateMode.onUserInteraction
                  : AutovalidateMode.disabled,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      width: 76,
                      height: 76,
                      decoration: BoxDecoration(
                        color: TamamColors.mint,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Icon(
                        Icons.key_rounded,
                        size: 40,
                        color: Color(0xFFE5A92B),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text('Forgot password?', style: textTheme.headlineLarge),
                  const SizedBox(height: 10),
                  const Text(
                    'Enter the email you signed up with. We will send you a '
                    'link to set a new password.',
                    style: TextStyle(
                      fontSize: 17,
                      height: 1.4,
                      color: TamamColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 24),
                  const FieldLabel('Email'),
                  TextFormField(
                    controller: _emailController,
                    validator: Validators.email,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.done,
                    autocorrect: false,
                    autofillHints: const [AutofillHints.email],
                    onFieldSubmitted: (_) => _sendLink(),
                    style: textTheme.bodyLarge?.copyWith(fontSize: 17),
                    decoration: const InputDecoration(
                      hintText: 'you@student.edu',
                    ),
                  ),
                  const SizedBox(height: 24),
                  PrimaryButton(
                    label: _sentTo == null ? 'Send reset link' : 'Send again',
                    loading: _loading,
                    onPressed: _sendLink,
                  ),
                  if (_sentTo != null) ...[
                    const SizedBox(height: 24),
                    _SentNotice(email: _sentTo!),
                  ],
                  const SizedBox(height: 20),
                  Center(
                    child: TextButton(
                      onPressed: _backToSignIn,
                      child: const Text(
                        'Back to sign in',
                        style: TextStyle(fontSize: 17),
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

/// Green "Check your email" box shown after the link is sent.
class _SentNotice extends StatelessWidget {
  const _SentNotice({required this.email});

  final String email;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: TamamColors.mint,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: TamamColors.primary.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: const BoxDecoration(
              color: TamamColors.primary,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.check_rounded, color: Colors.white),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Check your email',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: TamamColors.textDark,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'A reset link was sent to $email. It expires in 1 hour.',
                  style: const TextStyle(
                    fontSize: 15,
                    height: 1.4,
                    color: TamamColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
