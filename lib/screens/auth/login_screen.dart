// lib/screens/auth/login_screen.dart (updated: add check in initState to redirect to home if already logged in)
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:inspego/controllers/theme_controller.dart';
import 'package:inspego/core/app_colors.dart';
import 'package:inspego/provider/language_provider.dart';
import 'package:inspego/routes.dart';
import 'package:inspego/screens/auth/service/auth_service.dart';
import 'package:inspego/controllers/auth_controller.dart';
import 'package:inspego/widgets/animated_background.dart';
import 'package:inspego/widgets/brand_logo.dart';
import 'package:inspego/widgets/shared_widgets.dart';
import 'package:flutter/foundation.dart'; 

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _remember = true;
  bool _loading = false;
  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..forward();
  @override
  void initState() {
    super.initState();
    // Check if already logged in and redirect to home
    final authCtrl = Get.find<AuthController>();
    Future.microtask(() {
      if (authCtrl.isLoggedIn.value) {
        Get.offAllNamed(AppRoutes.home);
      }
    });
    // Listen for login state change (in case load finishes after init)
    ever(authCtrl.isLoggedIn, (bool logged) {
      if (logged && mounted) {
        // Check if widget still mounted
        Get.offAllNamed(AppRoutes.home);
      }
    });
  }

  @override
  void dispose() {
    _intro.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

Future<void> _doLogin() async {
  if (!_formKey.currentState!.validate()) return;

  setState(() => _loading = true);
  final res = await AuthService.login(email: _email.text, password: _password.text);
  setState(() => _loading = false);

  if (!res.isOk || res.data == null) {
    Get.snackbar('Erreur', res.error?.message ?? 'Login failed',
        snackPosition: SnackPosition.BOTTOM);
    return;
  }

  // ===== Payload typé: AuthSuccess (user = Map<String, dynamic>)
  final ok = res.data!;                 // AuthSuccess
  final token = ok.token ?? '';
  final u = ok.user ?? const <String, dynamic>{};

  // champs utilisateur depuis le Map
  final roleStr = (u['role'] ?? '').toString();
  final name    = (u['name'] ?? '').toString();
  final email   = (u['email'] ?? '').toString();
  final id      = int.tryParse('${u['id']}') ?? 0;
  final instId  = int.tryParse('${u['institution_id']}') ?? 0;
  final inspId  = int.tryParse('${u['inspector_id']}') ?? 0; // ⬅️ NEW

  // 1) stocker le token global
  AuthService.sessionToken = token;

  // 2) notifier AuthController avec les VRAIS IDs (+ inspector_id si teacher)
  final auth = Get.find<AuthController>();
  auth.loginAs(
    asRole: (roleStr == 'inspector') ? UserRole.inspector : UserRole.teacher,
    name:  name,
    mail:  email,
    id:    id,
    institutionId: instId,
    inspectorIdParam: inspId, // ⬅️ NEW
  );

  // 3) go home
  Get.snackbar('Bienvenue', 'Connexion réussie ✨',
      snackPosition: SnackPosition.BOTTOM);
  Get.offAllNamed(AppRoutes.home);
}

  @override
  Widget build(BuildContext context) {
    final themeCtrl = Get.find<ThemeController>();
    return Obx(() {
      final mode = themeCtrl.mode.value;
      final platformDark =
          MediaQuery.of(context).platformBrightness == Brightness.dark;
      final isDark =
          (mode == ThemeMode.dark) ||
          (mode == ThemeMode.system && platformDark);
      final _ = Get.find<LanguageProvider>().currentLocale.value;
      final cs = Theme.of(context).colorScheme;
      final tt = Theme.of(context).textTheme;
      return Scaffold(
        backgroundColor: Colors.transparent,
        body: AnimatedGradientBackground(
          child: SafeArea(
            bottom: false,
            child: Column(
              children: [
                const SizedBox(height: 24),
                _TopBar(isDark: isDark, colorScheme: cs),
                Expanded(
                  child: SingleChildScrollView(
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24.0),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 600),
                          child: FadeTransition(
                            opacity: CurvedAnimation(
                              parent: _intro,
                              curve: Curves.easeOut,
                            ),
                            child: SlideTransition(
                              position:
                                  Tween(
                                        begin: const Offset(0, .06),
                                        end: Offset.zero,
                                      )
                                      .chain(
                                        CurveTween(curve: Curves.easeOutCubic),
                                      )
                                      .animate(_intro),
                              child: GlassCard(
                                tint: isDark ? AppColors.blueDark : cs.primary,
                                radius: 20,
                                padding: const EdgeInsets.fromLTRB(
                                  28,
                                  36,
                                  28,
                                  28,
                                ),
                                child: Form(
                                  key: _formKey,
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const BrandLogo(size: 140, padding: 12),
                                      const SizedBox(height: 20),
                                      NeonTitle(
                                        text: 'log_in'.tr,
                                        colors: [cs.primary, cs.secondary],
                                        textAlign: TextAlign.center,
                                        style: tt.headlineSmall?.copyWith(
                                          fontWeight: FontWeight.w900,
                                          height: 0.95,
                                          letterSpacing: -0.5,
                                          fontSize: 28,
                                        ),
                                      ),
                                      const SizedBox(height: 20),
                                      TextFormField(
                                        controller: _email,
                                        keyboardType:
                                            TextInputType.emailAddress,
                                        decoration: InputDecoration(
                                          labelText: 'email'.tr,
                                          prefixIcon: const Padding(
                                            padding: EdgeInsets.all(12),
                                            child: Text(
                                              '✉️',
                                              style: TextStyle(fontSize: 20),
                                            ),
                                          ),
                                          border: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                            borderSide: BorderSide(
                                              color: cs.outlineVariant
                                                  .withOpacity(0.5),
                                            ),
                                          ),
                                          contentPadding:
                                              const EdgeInsets.symmetric(
                                                horizontal: 16,
                                                vertical: 16,
                                              ),
                                        ),
                                        validator: (v) =>
                                            (v == null || v.isEmpty)
                                            ? 'required'.tr
                                            : null,
                                      ),
                                      const SizedBox(height: 16),
                                      TextFormField(
                                        controller: _password,
                                        obscureText: true,
                                        decoration: InputDecoration(
                                          labelText: 'password'.tr,
                                          prefixIcon: const Padding(
                                            padding: EdgeInsets.all(12),
                                            child: Text(
                                              '🔒',
                                              style: TextStyle(fontSize: 20),
                                            ),
                                          ),
                                          border: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                            borderSide: BorderSide(
                                              color: cs.outlineVariant
                                                  .withOpacity(0.5),
                                            ),
                                          ),
                                          contentPadding:
                                              const EdgeInsets.symmetric(
                                                horizontal: 16,
                                                vertical: 16,
                                              ),
                                        ),
                                        validator: (v) =>
                                            (v == null || v.length < 6)
                                            ? 'min_6_chars'.tr
                                            : null,
                                      ),
                                      const SizedBox(height: 12),
                                      Row(
                                        children: [
                                          Checkbox(
                                            value: _remember,
                                            onChanged: (v) => setState(
                                              () => _remember = v ?? false,
                                            ),
                                            materialTapTargetSize:
                                                MaterialTapTargetSize
                                                    .shrinkWrap,
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text('remember_me'.tr),
                                          ),
                                          TextLinkCta(
                                            emoji: '',
                                            label: 'forgot_password'.tr,
                                            onTap: () =>
                                                Get.toNamed(AppRoutes.forgot),
                                            from: cs.primary,
                                            to: cs.secondary,
                                            disabledColor: cs.onSurface
                                                .withOpacity(0.5),
                                            alignEnd: false,
                                            fontSize: 16,
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 16),
                                      _GradientButton(
                                        text: _loading
                                            ? 'please_wait'.tr
                                            : 'log_in'.tr,
                                        onPressed: _loading ? null : _doLogin,
                                        icon: _loading ? '⏳' : '🔐',
                                        cs: cs,
                                      ),
                                      const SizedBox(height: 20),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Divider(
                                              color: cs.outlineVariant
                                                  .withOpacity(0.5),
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Text(
                                            'dont_have_account'.tr,
                                            style: tt.bodySmall?.copyWith(
                                              color: cs.onSurface.withOpacity(
                                                0.7,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Divider(
                                              color: cs.outlineVariant
                                                  .withOpacity(0.5),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 16),
                                      TextLinkCta(
                                        emoji: '✨',
                                        label: 'sign_up'.tr,
                                        onTap: () =>
                                            Get.toNamed(AppRoutes.register),
                                        from: cs.primary,
                                        to: cs.secondary,
                                        disabledColor: cs.onSurface.withOpacity(
                                          0.5,
                                        ),
                                        alignEnd: true,
                                        fontSize: 18,
                                      ),
                                      const SizedBox(height: 24),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    });
  }
}

class _GradientButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final String icon;
  final ColorScheme cs;

  const _GradientButton({
    required this.text,
    required this.onPressed,
    required this.icon,
    required this.cs,
  });

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [cs.primary, cs.secondary],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(999),
          boxShadow: [
            BoxShadow(
              color: cs.primary.withOpacity(0.3),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              icon,
              style: const TextStyle(fontSize: 20, color: Colors.white),
            ),
            const SizedBox(width: 8),
            Text(
              text,
              style: tt.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: Colors.white,
                fontSize: 18,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  final bool isDark;
  final ColorScheme colorScheme;

  const _TopBar({required this.isDark, required this.colorScheme});

  @override
  Widget build(BuildContext context) {
    final themeCtrl = Get.find<ThemeController>();
    final langCtrl = Get.find<LanguageProvider>();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Dark/Light Mode
          GestureDetector(
            onTap: () => themeCtrl.toggle(),
            child: GlassPillEmoji(
              emoji: isDark ? '☀️' : '🌙',
              tooltip: isDark ? 'switch_to_light'.tr : 'switch_to_dark'.tr,
              bg: colorScheme.surface.withOpacity(0.5),
              border: visibleBorderColor(colorScheme, isDark),
              textColor: colorScheme.onSurface,
            ),
          ),

          // Language Picker
          PopupMenuButton<Locale>(
            tooltip: langCtrl.getCurrentLanguageName(),
            onSelected: (locale) => langCtrl.updateLocale(locale),
            itemBuilder: (_) => langCtrl.supportedLocales.map((locale) {
              return PopupMenuItem<Locale>(
                value: locale,
                child: Text(
                  '${langCtrl.getLanguageEmoji(locale)}  ${langCtrl.getLanguageName(locale)}',
                  style: TextStyle(fontSize: 18),
                ),
              );
            }).toList(),
            child: GlassPillEmoji(
              emoji: langCtrl.getCurrentLanguageEmoji(),
              tooltip: langCtrl.getCurrentLanguageName(),
              bg: colorScheme.surface.withOpacity(0.5),
              border: visibleBorderColor(colorScheme, isDark),
              textColor: colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}