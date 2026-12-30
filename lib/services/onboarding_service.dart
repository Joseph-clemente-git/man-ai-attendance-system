import 'package:shared_preferences/shared_preferences.dart';

/// Tracks which first-time "how this screen works" intros the teacher has
/// already dismissed, so each one shows automatically only once — unless
/// they're explicitly replayed from Settings.
class OnboardingService {
  static const _prefix = 'intro_seen_';

  static Future<bool> hasSeen(String moduleKey) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('$_prefix$moduleKey') ?? false;
  }

  static Future<void> markSeen(String moduleKey) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('$_prefix$moduleKey', true);
  }

  /// Clears every module's "seen" flag so intros show again — used by the
  /// "Show tutorials again" action in Settings.
  static Future<void> resetAll() async {
    final prefs = await SharedPreferences.getInstance();
    for (final key in prefs.getKeys()) {
      if (key.startsWith(_prefix)) {
        await prefs.remove(key);
      }
    }
  }
}
