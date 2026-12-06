import 'dart:convert';
import 'dart:isolate';
import 'dart:math';

import 'package:crypto/crypto.dart';

/// hashes passwords with a salt so we never save the real password.
/// uses PBKDF2 with HMAC-SHA256, 10,000 rounds, 16 byte salt,
/// 32 byte result (RFC 8018)
class PasswordUtils {
  PasswordUtils._();

  static const int _iterations = 10000;
  static const int _keyLengthBytes = 32;
  static const int _saltBytes = 16;

  /// new random salt as base64, different for every user
  static String newSalt() {
    final random = Random.secure();
    final salt = List<int>.generate(_saltBytes, (_) => random.nextInt(256));
    return base64.encode(salt);
  }

  /// the hash we save in users.password_hash
  static String hash(String password, String salt) {
    final key = _pbkdf2(utf8.encode(password), base64.decode(salt));
    return base64.encode(key);
  }

  /// checks the password against the saved hash. compares every byte so
  /// it takes the same time either way (no timing attacks)
  static bool verify(String password, String salt, String storedHash) {
    final attempt = utf8.encode(hash(password, salt));
    final expected = utf8.encode(storedHash);
    if (attempt.length != expected.length) {
      return false;
    }
    var difference = 0;
    for (var i = 0; i < attempt.length; i++) {
      difference |= attempt[i] ^ expected[i];
    }
    return difference == 0;
  }

  /// hash() but on a background isolate so the 10k rounds don't freeze the ui
  static Future<String> hashAsync(String password, String salt) =>
      Isolate.run(() => hash(password, salt));

  /// verify() on a background isolate
  static Future<bool> verifyAsync(
          String password, String salt, String storedHash) =>
      Isolate.run(() => verify(password, salt, storedHash));

  // PBKDF2-HMAC-SHA256. 32 byte key = exactly one SHA-256 block so we only
  // need block 1:
  // U1 = HMAC(password, salt || 00 00 00 01), Un = HMAC(password, Un-1),
  // key = U1 xor U2 xor ... xor U10000
  static List<int> _pbkdf2(List<int> password, List<int> salt) {
    final hmac = Hmac(sha256, password);
    var u = hmac.convert([...salt, 0, 0, 0, 1]).bytes;
    final result = List<int>.from(u);
    for (var i = 1; i < _iterations; i++) {
      u = hmac.convert(u).bytes;
      for (var j = 0; j < result.length; j++) {
        result[j] ^= u[j];
      }
    }
    return result.sublist(0, _keyLengthBytes);
  }
}
