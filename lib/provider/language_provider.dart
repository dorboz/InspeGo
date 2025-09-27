// lib/controllers/language_provider.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class LanguageProvider extends GetxController {
  // Supported locales
  final List<Locale> supportedLocales = const [
    Locale('fr', 'FR'), // French
    Locale('en', 'US'), // English
    Locale('ar', 'SA'), // Arabic
  ];

  // Map of language codes to emoji representations
  final Map<String, String> languageEmojis = {
    'fr': '🇫🇷',
    'en': '🇬🇧',
    'ar': '🇸🇦',
  };

  // Current locale, default to French
  var currentLocale = const Locale('fr', 'FR').obs;

  @override
  void onInit() {
    super.onInit();
    final systemLocale = WidgetsBinding.instance.window.locale;
    if (supportedLocales.contains(systemLocale)) {
      currentLocale.value = systemLocale;
    }
    updateLocale(currentLocale.value);
  }

  // Change the app's locale
  void updateLocale(Locale locale) {
    if (supportedLocales.contains(locale)) {
      currentLocale.value = locale;
      Get.updateLocale(locale);
    }
  }

  // Alias pour compatibilité avec ton widget
  void setLocale(Locale locale) => updateLocale(locale);

  // Cycle to next language
  void cycleLanguage() {
    final locales = supportedLocales;
    int idx = locales.indexOf(currentLocale.value);
    if (idx == -1) idx = 0;
    idx = (idx + 1) % locales.length;
    updateLocale(locales[idx]);
  }

  // Get emoji for the current locale
  String getCurrentLanguageEmoji() {
    return languageEmojis[currentLocale.value.languageCode] ?? '🇫🇷';
  }

  // Get name for the current locale
  String getCurrentLanguageName() {
    return getLanguageName(currentLocale.value);
  }

  // Get emoji for any locale
  String getLanguageEmoji(Locale locale) {
    return languageEmojis[locale.languageCode] ?? '❓';
  }

  // Get name for any locale
  String getLanguageName(Locale locale) {
    switch (locale.languageCode) {
      case 'fr':
        return 'Français';
      case 'en':
        return 'English';
      case 'ar':
        return 'العربية';
      default:
        return locale.languageCode;
    }
  }
}
