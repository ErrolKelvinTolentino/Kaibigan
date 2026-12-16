import 'package:shared_preferences/shared_preferences.dart';

import '../../core/services/offline_mode.dart';

/// Remembers that the person closed the "What should Kai call you?" prompt,
/// so Home asks for a name only once.
class HomeNamePrompt {
  static String get _key =>
      'home_name_prompt_dismissed_v1_${OfflineMode.scope}';

  static Future<bool> isDismissed() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_key) ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> dismiss() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_key, true);
    } catch (_) {
      // Worst case the prompt shows again next time; nothing is lost.
    }
  }
}
