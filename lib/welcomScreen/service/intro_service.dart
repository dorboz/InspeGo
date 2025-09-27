// lib/services/intro_service.dart
import 'package:shared_preferences/shared_preferences.dart';

class IntroService {
  static const _key = 'seen_intro';

  static Future<bool> hasSeenIntro() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_key) ?? false;
  }

  static Future<void> setSeen() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_key, true);
  }
}
