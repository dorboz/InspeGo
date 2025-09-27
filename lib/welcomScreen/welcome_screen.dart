
import 'package:flutter/material.dart';
import 'package:get/Get.dart';
import 'package:inspego/controllers/auth_controller.dart';
import 'package:inspego/controllers/theme_controller.dart';
import 'package:inspego/provider/language_provider.dart';
import 'package:inspego/routes.dart';
import 'package:inspego/widgets/animated_background.dart';
import 'package:inspego/widgets/brand_logo.dart';
import 'package:inspego/widgets/shared_widgets.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final authCtrl = Get.find<AuthController>();
      if (authCtrl.isLoggedIn.value) {
        Get.offAllNamed(AppRoutes.home);
      }
    });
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
            child: Column(
              children: [
                const SizedBox(height: 24), // More space
                _TopBar(isDark: isDark, colorScheme: cs),
                
                Expanded(
                  child: SingleChildScrollView(
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24.0), // More space
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 600),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const SizedBox(height: 20), // More space
                              
                              // Static Logo
                              const BrandLogo(size: 160, padding: 16), // Larger logo
                              
                              const SizedBox(height: 16),
                              
                              // Title with Neon
                              NeonTitle(
                                text: 'welcome_title'.tr,
                                colors: [cs.primary, cs.secondary],
                                textAlign: TextAlign.center,
                                style: tt.headlineLarge?.copyWith(
                                  fontWeight: FontWeight.w900,
                                  height: 0.95,
                                  letterSpacing: -0.5,
                                  fontSize: 36, // Larger
                                ),
                              ),
                              
                              const SizedBox(height: 8),
                              
                              // Tagline
                              Text(
                                'welcome_tagline'.tr,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: cs.onBackground,
                                  fontSize: 20, // Larger
                                  fontWeight: FontWeight.w500,
                                  height: 1.4,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              
                              const SizedBox(height: 24), // More space
                              
                              // Content Card using Enhanced GlassCard
                              GlassCard(
                                tint: cs.primary,
                                child: Column(
                                  children: [
                                    GestureDetector(
                                      onTap: () => Get.toNamed(AppRoutes.home),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24), // More padding
                                        decoration: BoxDecoration(
                                          color: cs.primary,
                                          borderRadius: BorderRadius.circular(20),
                                          boxShadow: [
                                            BoxShadow(
                                              color: cs.primary.withOpacity(0.3),
                                              blurRadius: 12,
                                              offset: const Offset(0, 6),
                                            ),
                                          ],
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text('📚', style: const TextStyle(fontSize: 24)), // Larger
                                            const SizedBox(width: 12),
                                            Text(
                                              'content_button'.tr,
                                              style: tt.titleMedium?.copyWith(
                                                fontWeight: FontWeight.w700,
                                                color: Colors.white,
                                                fontSize: 18, // Larger
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    
                                    const SizedBox(height: 12),
                                    
                                    Text(
                                      'welcome_content_description'.tr,
                                      textAlign: TextAlign.center,
                                      style: tt.bodyMedium?.copyWith(
                                        color: cs.onBackground,
                                        height: 1.5,
                                        fontSize: 18, // Larger
                                      ),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                              
                              const SizedBox(height: 24), // More space
                              
                              // CTAs using TextLinkCta for style
                              Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Align(
                                    alignment: Alignment.centerLeft,
                                    child: TextLinkCta(
                                      emoji: '✨',
                                      label: 'create_account'.tr,
                                      onTap: () => Get.toNamed(AppRoutes.register),
                                      from: cs.primary,
                                      to: cs.secondary,
                                      disabledColor: cs.onSurface.withOpacity(0.5),
                                      alignEnd: false,
                                      fontSize: 20, // Larger
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: TextLinkCta(
                                      emoji: '🔐',
                                      label: 'already_have_account'.tr,
                                      onTap: () => Get.toNamed(AppRoutes.login),
                                      from: cs.secondary,
                                      to: cs.primary,
                                      disabledColor: cs.onSurface.withOpacity(0.5),
                                      alignEnd: true,
                                      fontSize: 20, // Larger
                                    ),
                                  ),
                                ],
                              ),
                              
                              const SizedBox(height: 20),
                            ],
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

// Enhanced Top Bar with Glass Pill Emoji (reused from Intro)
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
