/// form validators for sign in / sign up (and a few other forms).
///
/// each one returns null if the value is fine, or an error message that
/// shows up under the field
class Validators {
  Validators._();

  static final RegExp _emailPattern = RegExp(
    r'^[\w.+-]+@[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)*\.[A-Za-z]{2,}$',
  );

  /// min password length. firebase needs 6 but we're doing 8
  static const int minPasswordLength = 8;

  /// max password length so people can't paste in a huge wall of text
  static const int maxPasswordLength = 64;

  /// matches a letter in any language (so arabic names work)
  static final RegExp _letterPattern = RegExp(r'\p{L}', unicode: true);

  /// display name on the welcome screen. it's optional so empty is ok
  static String? optionalName(String? value) {
    final name = value?.trim() ?? '';
    if (name.isEmpty) return null;
    if (name.length > 30) return 'Please use 30 characters or fewer';
    if (!_letterPattern.hasMatch(name)) return 'Name must include letters';
    return null;
  }

  static String? fullName(String? value) {
    final name = value?.trim() ?? '';
    if (name.isEmpty) return 'Please enter your name';
    if (name.length < 2) return 'Name is too short';
    if (name.length > 50) return 'Please use 50 characters or fewer';
    if (!_letterPattern.hasMatch(name)) return 'Name must include letters';
    return null;
  }

  static String? email(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) return 'Please enter your email';
    if (!_emailPattern.hasMatch(email)) return 'Please enter a valid email';
    return null;
  }

  /// for sign in, just checks they actually typed a password
  static String? passwordRequired(String? value) {
    if (value == null || value.isEmpty) return 'Please enter your password';
    return null;
  }

  /// for sign up, makes sure the password is strong enough
  static String? newPassword(String? value) {
    final password = value ?? '';
    if (password.isEmpty) return 'Please enter a password';
    if (password.length < minPasswordLength) {
      return 'Use at least $minPasswordLength characters';
    }
    if (password.length > maxPasswordLength) {
      return 'Use $maxPasswordLength characters or fewer';
    }
    if (!RegExp(r'[A-Za-z]').hasMatch(password) ||
        !RegExp(r'\d').hasMatch(password)) {
      return 'Use both letters and numbers';
    }
    return null;
  }

  static String? confirmPassword(String? value, String password) {
    if (value == null || value.isEmpty) return 'Please confirm your password';
    if (value != password) return 'Passwords do not match';
    return null;
  }
}

/// password strength from 0 (empty) to 4 (very strong), shown as 4 bars
enum PasswordStrength {
  none(0, ''),
  weak(1, 'Weak password'),
  fair(2, 'Fair password'),
  strong(3, 'Strong password'),
  veryStrong(4, 'Very strong password');

  const PasswordStrength(this.bars, this.label);

  final int bars;
  final String label;

  static PasswordStrength of(String password) {
    if (password.isEmpty) return PasswordStrength.none;
    if (password.length < Validators.minPasswordLength) {
      return PasswordStrength.weak;
    }
    var score = 1;
    if (RegExp(r'[a-z]').hasMatch(password) &&
        RegExp(r'[A-Z]').hasMatch(password)) {
      score++;
    }
    if (RegExp(r'\d').hasMatch(password)) score++;
    if (RegExp(r'[^A-Za-z0-9]').hasMatch(password)) score++;
    return PasswordStrength.values[score];
  }
}
