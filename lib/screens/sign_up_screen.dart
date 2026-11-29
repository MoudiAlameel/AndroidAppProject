import 'package:flutter/material.dart';

import '../routes.dart';
import '../theme/tamam_theme.dart';
import '../utils/validators.dart';
import '../widgets/tamam_widgets.dart';

/// Screen 4: Sign up (Create account).
///
/// Full name, email, password with a strength meter, confirm password and
/// the terms checkbox.
class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  PasswordStrength _strength = PasswordStrength.none;
  bool _agreed = false;
  bool _showTermsError = false;
  bool _submitted = false;
  bool _loading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  bool get _passwordsMatch =>
      _confirmController.text.isNotEmpty &&
      _confirmController.text == _passwordController.text;

  Future<void> _createAccount() async {
    FocusScope.of(context).unfocus();
    final formValid = _formKey.currentState!.validate();
    setState(() {
      _submitted = true;
      _showTermsError = !_agreed;
    });
    if (!formValid || !_agreed) return;

    setState(() => _loading = true);
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    try {
      // TODO(coding team): create the account with Firebase Auth:
      //   final cred = await FirebaseAuth.instance
      //       .createUserWithEmailAndPassword(email: email, password: password);
      //   await cred.user!.updateDisplayName(name);
      // Optionally create users/{uid} in Firestore and upload local tasks.
      debugPrint('Sign up: $name <$email> (${password.length} chars)');
      await Future<void>.delayed(const Duration(milliseconds: 600));

      if (!mounted) return;
      Navigator.of(context)
          .pushNamedAndRemoveUntil(Routes.home, (route) => false);
    } catch (e) {
      // TODO(coding team): catch FirebaseAuthException and use e.code:
      //   'email-already-in-use' -> 'An account with this email already exists.'
      //   'invalid-email'        -> 'Please enter a valid email.'
      //   'weak-password'        -> 'Please choose a stronger password.'
      //   'network-request-failed' -> 'No internet connection.'
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Could not create the account. Please try again.'),
          ),
        );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _goToSignIn() {
    // Sign up is opened from Sign in, so going back returns there.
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
    final inputStyle = textTheme.bodyLarge?.copyWith(fontSize: 17);

    return Theme(
      data: TamamTheme.light,
      child: Scaffold(
        backgroundColor: TamamColors.background,
        appBar: AppBar(
          leading: IconButton(
            tooltip: 'Back',
            icon: const Icon(Icons.arrow_back),
            onPressed: _goToSignIn,
          ),
        ),
        body: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            child: AutofillGroup(
              child: Form(
                key: _formKey,
                autovalidateMode: _submitted
                    ? AutovalidateMode.onUserInteraction
                    : AutovalidateMode.disabled,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Create account', style: textTheme.headlineLarge),
                    const SizedBox(height: 8),
                    const Text(
                      'Start planning in less than a minute.',
                      style: TextStyle(
                        fontSize: 17,
                        color: TamamColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 24),
                    const FieldLabel('Full name'),
                    TextFormField(
                      controller: _nameController,
                      validator: Validators.fullName,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.name],
                      style: inputStyle,
                      decoration: const InputDecoration(
                        hintText: 'Your full name',
                      ),
                    ),
                    const SizedBox(height: 20),
                    const FieldLabel('Email'),
                    TextFormField(
                      controller: _emailController,
                      validator: Validators.email,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      autocorrect: false,
                      autofillHints: const [AutofillHints.email],
                      style: inputStyle,
                      decoration: const InputDecoration(
                        hintText: 'you@student.edu',
                      ),
                    ),
                    const SizedBox(height: 20),
                    const FieldLabel('Password'),
                    PasswordField(
                      controller: _passwordController,
                      validator: Validators.newPassword,
                      autofillHints: const [AutofillHints.newPassword],
                      onChanged: (value) => setState(
                        () => _strength = PasswordStrength.of(value),
                      ),
                    ),
                    PasswordStrengthMeter(strength: _strength),
                    const SizedBox(height: 20),
                    const FieldLabel('Confirm password'),
                    PasswordField(
                      controller: _confirmController,
                      validator: (value) => Validators.confirmPassword(
                        value,
                        _passwordController.text,
                      ),
                      textInputAction: TextInputAction.done,
                      onChanged: (_) => setState(() {}),
                      onFieldSubmitted: (_) => _createAccount(),
                      trailingWhenHidden: _passwordsMatch
                          ? const Icon(
                              Icons.check_rounded,
                              color: TamamColors.primary,
                              semanticLabel: 'Passwords match',
                            )
                          : null,
                    ),
                    const SizedBox(height: 16),
                    _TermsCheckbox(
                      value: _agreed,
                      showError: _showTermsError,
                      onChanged: (value) => setState(() {
                        _agreed = value;
                        if (value) _showTermsError = false;
                      }),
                    ),
                    const SizedBox(height: 20),
                    PrimaryButton(
                      label: 'Create account',
                      loading: _loading,
                      onPressed: _createAccount,
                    ),
                    const SizedBox(height: 16),
                    AuthSwitchRow(
                      question: 'Already have an account?',
                      action: 'Sign in',
                      onTap: _goToSignIn,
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

class _TermsCheckbox extends StatelessWidget {
  const _TermsCheckbox({
    required this.value,
    required this.showError,
    required this.onChanged,
  });

  final bool value;
  final bool showError;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: () => onChanged(!value),
          child: Row(
            children: [
              Checkbox(
                value: value,
                onChanged: (v) => onChanged(v ?? false),
                side: BorderSide(
                  color: showError ? TamamColors.error : TamamColors.border,
                  width: 1.5,
                ),
              ),
              const Expanded(
                child: Text(
                  'I agree to the Terms of Use and Privacy Policy.',
                  style: TextStyle(fontSize: 15, color: TamamColors.textMuted),
                ),
              ),
            ],
          ),
        ),
        if (showError)
          const Padding(
            padding: EdgeInsets.only(left: 12, top: 2),
            child: Text(
              'Please accept the terms to continue',
              style: TextStyle(fontSize: 12, color: TamamColors.error),
            ),
          ),
      ],
    );
  }
}
