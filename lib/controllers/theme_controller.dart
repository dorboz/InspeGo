import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/material.dart';

class ThemeController extends GetxController {
  static const _kKey = 'inspego.themeMode'; // 'dark' | 'light' | 'system'
  final Rx<ThemeMode> mode = ThemeMode.dark.obs; // ⬅️ défaut: dark

  @override
  void onInit() {
    super.onInit();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kKey);
    if (raw == 'light') mode.value = ThemeMode.light;
    else if (raw == 'dark') mode.value = ThemeMode.dark;
    else if (raw == 'system') mode.value = ThemeMode.system;
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = switch (mode.value) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
    await prefs.setString(_kKey, raw);
  }

  Future<void> toggle() async {
    mode.value = mode.value == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    Get.changeThemeMode(mode.value);
    await _save();
  }
}
