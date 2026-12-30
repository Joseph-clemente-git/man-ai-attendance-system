import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Stores the teacher password as a salted SHA-256 hash in local preferences.
/// Everything stays on the device — no network involved.
class AuthService {
  static const _hashKey = 'teacher_password_hash';
  static const _saltKey = 'teacher_password_salt';

  static String _hash(String password, String salt) =>
      sha256.convert(utf8.encode('$salt::$password')).toString();

  static Future<bool> isPasswordSet() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_hashKey) != null;
  }

  static Future<void> setPassword(String password) async {
    final prefs = await SharedPreferences.getInstance();
    final salt = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
    await prefs.setString(_saltKey, salt);
    await prefs.setString(_hashKey, _hash(password, salt));
  }

  static Future<bool> verifyPassword(String password) async {
    final prefs = await SharedPreferences.getInstance();
    final hash = prefs.getString(_hashKey);
    final salt = prefs.getString(_saltKey) ?? '';
    if (hash == null) return false;
    return _hash(password, salt) == hash;
  }
}
