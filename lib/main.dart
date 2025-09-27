// lib/main.dart (updated: change initialRoute to login for direct auth check)
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:inspego/provider/language_provider.dart';
import 'package:inspego/routes.dart';
import 'package:inspego/screens/auth/service/auth_service.dart';
import 'package:inspego/screens/home/home_shell.dart';
import 'package:inspego/translation/lang.dart';
import 'package:inspego/welcomScreen/welcome_screen.dart';
import 'widgets/app_theme.dart';
import 'controllers/auth_controller.dart';
import 'controllers/theme_controller.dart'; // ⬅️


void main() {
  WidgetsFlutterBinding.ensureInitialized();
  Get.put(AuthController());
  Get.put(ThemeController());
  Get.put(LanguageProvider());
  Get.put(AuthService());

  runApp(const InspeGoApp());
}

class InspeGoApp extends StatelessWidget {
  const InspeGoApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeCtrl = Get.find<ThemeController>();
    final langProv = Get.find<LanguageProvider>();
    final authCtrl = Get.find<AuthController>();

    return Obx(
      () => GetMaterialApp(
        title: 'InspeGo',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: themeCtrl.mode.value,
        getPages: AppRoutes.pages,
        defaultTransition: Transition.cupertino,
        translations: AppTranslations(),
        locale: langProv.currentLocale.value,
        fallbackLocale: const Locale('fr', 'FR'),
        textDirection: langProv.currentLocale.value.languageCode == 'ar'
            ? TextDirection.rtl
            : TextDirection.ltr,
        // 🔹 ici on choisit dynamiquement la page de départ
        home: authCtrl.isLoading.value
            ? const Scaffold(body: Center(child: CircularProgressIndicator()))
            : (authCtrl.isLoggedIn.value
                  ? const HomeShell()
                  : const WelcomeScreen()),
      ),
    );
  }
}
