import 'package:flutter/material.dart';

import '../routes.dart';
import '../theme/tamam_theme.dart';
import '../utils/validators.dart';
import '../widgets/tamam_widgets.dart';

/// Screen 3: Sign in.
///
/// Email and password, and a link to Sign up.
class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _loading = false;
  bool _submitted = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    FocusScope.of(context).unfocus();
    setState(() => _submitted = true);
    if (!_formKey.currentState!.validate()) return;

    setState(() => _loading = true);
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    try {
      // TODO(coding team): sign in with Firebase Auth:
      //   await FirebaseAuth.instance.signInWithEmailAndPassword(
      //     email: email,
      //     password: password,
      //   );
      // Then start the Firestore sync of this user's tasks.
      debugPrint('Sign in: $email (${password.length} chars)');
      await Future<void>.delayed(const Duration(milliseconds: 600));

      if (!mounted) return;
      _goHome();
    } catch (e) {
      // TODO(coding team): catch FirebaseAuthException and show a clear
      // message from e.code, for example:
      //   'invalid-credential' / 'wrong-password' / 'user-not-found'
      //       -> 'Email or password is incorrect.'
      //   'too-many-requests' -> 'Too many tries. Please wait and try again.'
      //   'network-request-failed' -> 'No internet connection.'
      _showError('Could not sign in. Please try again.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _goHome() {
    Navigator.of(context)
        .pushNamedAndRemoveUntil(Routes.home, (route) => false);
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = TamamTheme.light.textTheme;

    return Theme(
      data: TamamTheme.light,
      child: Scaffold(
        backgroundColor: TamamColors.background,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
            child: AutofillGroup(
              child: Form(
                key: _formKey,
                autovalidateMode: _submitted
                    ? AutovalidateMode.onUserInteraction
                    : AutovalidateMode.disabled,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: TamamLogo(),
                    ),
                    const SizedBox(height: 32),
                    Text('Welcome back', style: textTheme.headlineLarge),
                    const SizedBox(height: 8),
                    const Text(
                      'Sign in to see your tasks on any device.',
                      style: TextStyle(
                        fontSize: 17,
                        color: TamamColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 24),
                    const FieldLabel('Email'),
                    TextFormField(
                      controller: _emailController,
                      validator: Validators.email,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      autocorrect: false,
                      autofillHints: const [AutofillHints.email],
                      style: textTheme.bodyLarge?.copyWith(fontSize: 17),
                      decoration: const InputDecoration(
                        hintText: 'you@student.edu',
                      ),
                    ),
                    const SizedBox(height: 20),
                    const FieldLabel('Password'),
                    PasswordField(
                      controller: _passwordController,
                      validator: Validators.passwordRequired,
                      textInputAction: TextInputAction.done,
                      autofillHints: const [AutofillHints.password],
                      onFieldSubmitted: (_) => _signIn(),
                    ),
                    const SizedBox(height: 28),
                    PrimaryButton(
                      label: 'Sign in',
                      loading: _loading,
                      onPressed: _signIn,
                    ),
                    const SizedBox(height: 20),
                    AuthSwitchRow(
                      question: 'Don’t have an account?',
                      action: 'Sign up',
                      onTap: () =>
                          Navigator.of(context).pushNamed(Routes.signUp),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
