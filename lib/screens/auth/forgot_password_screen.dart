// lib/screens/auth/forgot_password_screen.dart (updated with GlassCard for glass effect, refined layout for beauty and organization)
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/Get.dart';
import 'package:inspego/controllers/theme_controller.dart';
import 'package:inspego/core/app_colors.dart';
import 'package:inspego/provider/language_provider.dart';
import 'package:inspego/routes.dart';
import 'package:inspego/screens/auth/service/auth_service.dart';
import 'package:inspego/widgets/animated_background.dart';
import 'package:inspego/widgets/brand_logo.dart';
import 'package:inspego/widgets/shared_widgets.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});
  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _code = TextEditingController();
  final _newPass = TextEditingController();
  final _newPass2 = TextEditingController();
  bool _stepReset = false;
  bool _loading = false;

  late final AnimationController _intro = AnimationController(
    vsync: this, duration: const Duration(milliseconds: 900),
  )..forward();

  @override
  void dispose() {
    _intro.dispose();
    _email.dispose();
    _code.dispose();
    _newPass.dispose();
    _newPass2.dispose();
    super.dispose();
  }

  Future<void> _requestOtp() async {
    if (_email.text.trim().isEmpty) {
      Get.snackbar('email_required'.tr, 'enter_email'.tr, snackPosition: SnackPosition.BOTTOM);
      return;
    }
    setState(() => _loading = true);
    final res = await AuthService.forgotPassword(email: _email.text);
    setState(() => _loading = false);
    if (res.isOk) {
      Get.snackbar('otp_sent'.tr, res.data?.message ?? 'check_email'.tr, snackPosition: SnackPosition.BOTTOM);
      setState(() => _stepReset = true);
    } else {
      Get.snackbar('error'.tr, res.error?.message ?? 'otp_failed'.tr, snackPosition: SnackPosition.BOTTOM);
    }
  }

  Future<void> _reset() async {
    if (_newPass.text.length < 6 || _newPass.text != _newPass2.text) {
      Get.snackbar('password'.tr, 'check_fields'.tr, snackPosition: SnackPosition.BOTTOM);
      return;
    }
    setState(() => _loading = true);
    final res = await AuthService.resetPassword(
      email: _email.text,
      code: _code.text,
      password: _newPass.text,
      passwordConfirmation: _newPass2.text,
    );
    setState(() => _loading = false);
    if (res.isOk) {
      Get.snackbar('reset_success'.tr, res.data?.message ?? 'password_changed'.tr, snackPosition: SnackPosition.BOTTOM);
      Get.offAllNamed(AppRoutes.login);
    } else {
      Get.snackbar('error'.tr, res.error?.message ?? 'reset_failed'.tr, snackPosition: SnackPosition.BOTTOM);
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeCtrl = Get.find<ThemeController>();
    return Obx(() {
      final mode = themeCtrl.mode.value;
      final platformDark = MediaQuery.of(context).platformBrightness == Brightness.dark;
      final isDark = (mode == ThemeMode.dark) || (mode == ThemeMode.system && platformDark);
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
                            opacity: CurvedAnimation(parent: _intro, curve: Curves.easeOut),
                            child: SlideTransition(
                              position: Tween(begin: const Offset(0, .06), end: Offset.zero)
                                  .chain(CurveTween(curve: Curves.easeOutCubic))
                                  .animate(_intro),
                              child: GlassCard(
                                tint: isDark ? AppColors.blueDark : cs.primary,
                                radius: 20,
                                padding: const EdgeInsets.fromLTRB(28, 36, 28, 28),
                                child: Form(
                                  key: _formKey,
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const BrandLogo(size: 140, padding: 12),
                                      const SizedBox(height: 20),
                                      NeonTitle(
                                        text: 'forgot_password'.tr,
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
                                        keyboardType: TextInputType.emailAddress,
                                        decoration: InputDecoration(
                                          labelText: 'email'.tr,
                                          prefixIcon: const Padding(
                                            padding: EdgeInsets.all(12),
                                            child: Text('✉️', style: TextStyle(fontSize: 20)),
                                          ),
                                          border: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(12),
                                            borderSide: BorderSide(color: cs.outlineVariant.withOpacity(0.5)),
                                          ),
                                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                                        ),
                                        validator: (v) => (v == null || v.isEmpty) ? 'required'.tr : null,
                                      ),
                                      const SizedBox(height: 16),
                                      if (!_stepReset) ...[
                                        _GradientButton(
                                          text: _loading ? 'please_wait'.tr : 'send_otp'.tr,
                                          onPressed: _loading ? null : _requestOtp,
                                          icon: _loading ? '⏳' : '🔢',
                                          cs: cs,
                                        ),
                                      ] else ...[
                                        TextFormField(
                                          controller: _code,
                                          decoration: InputDecoration(
                                            labelText: 'otp_code'.tr,
                                            prefixIcon: const Padding(
                                              padding: EdgeInsets.all(12),
                                              child: Text('🔢', style: TextStyle(fontSize: 20)),
                                            ),
                                            border: OutlineInputBorder(
                                              borderRadius: BorderRadius.circular(12),
                                              borderSide: BorderSide(color: cs.outlineVariant.withOpacity(0.5)),
                                            ),
                                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                                          ),
                                          validator: (v) => (v == null || v.isEmpty) ? 'required'.tr : null,
                                        ),
                                        const SizedBox(height: 16),
                                        TextFormField(
                                          controller: _newPass,
                                          obscureText: true,
                                          decoration: InputDecoration(
                                            labelText: 'new_password'.tr,
                                            prefixIcon: const Padding(
                                              padding: EdgeInsets.all(12),
                                              child: Text('🔒', style: TextStyle(fontSize: 20)),
                                            ),
                                            border: OutlineInputBorder(
                                              borderRadius: BorderRadius.circular(12),
                                              borderSide: BorderSide(color: cs.outlineVariant.withOpacity(0.5)),
                                            ),
                                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                                          ),
                                        ),
                                        const SizedBox(height: 16),
                                        TextFormField(
                                          controller: _newPass2,
                                          obscureText: true,
                                          decoration: InputDecoration(
                                            labelText: 'confirm_password'.tr,
                                            prefixIcon: const Padding(
                                              padding: EdgeInsets.all(12),
                                              child: Text('🔑', style: TextStyle(fontSize: 20)),
                                            ),
                                            border: OutlineInputBorder(
                                              borderRadius: BorderRadius.circular(12),
                                              borderSide: BorderSide(color: cs.outlineVariant.withOpacity(0.5)),
                                            ),
                                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                                          ),
                                        ),
                                        const SizedBox(height: 16),
                                        _GradientButton(
                                          text: _loading ? 'please_wait'.tr : 'reset_password'.tr,
                                          onPressed: _loading ? null : _reset,
                                          icon: _loading ? '⏳' : '🔄',
                                          cs: cs,
                                        ),
                                      ],
                                      const SizedBox(height: 24),
                                      TextLinkCta(
                                        emoji: '🔐',
                                        label: 'already_have_account'.tr,
                                        onTap: () => Get.offNamed(AppRoutes.login),
                                        from: cs.secondary,
                                        to: cs.primary,
                                        disabledColor: cs.onSurface.withOpacity(0.5),
                                        alignEnd: true,
                                        fontSize: 18,
                                      ),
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
            Text(icon, style: const TextStyle(fontSize: 20, color: Colors.white)),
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

// Enhanced Top Bar with Glass Pill Emoji (reused from Intro/Welcome)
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