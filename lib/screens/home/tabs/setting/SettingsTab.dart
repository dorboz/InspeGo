import 'package:flutter/material.dart';
import 'package:get/Get.dart';
import 'package:inspego/controllers/auth_controller.dart';
import 'package:inspego/controllers/theme_controller.dart';
import 'package:inspego/provider/language_provider.dart';

import 'package:inspego/screens/home/tabs/setting/Document/CreateDocumentScreen.dart';
import 'package:inspego/screens/home/tabs/setting/Document/ShowDocumentScreen.dart';
import 'package:inspego/screens/home/tabs/setting/article/CreateArtcile.dart';
import 'package:inspego/screens/home/tabs/setting/article/ShowArtcile.dart';
import 'package:inspego/screens/home/tabs/setting/chat_bot_screens/chatbot_screen.dart';
import 'package:inspego/widgets/animated_background.dart';
import 'package:inspego/widgets/brand_logo.dart';
import 'package:inspego/widgets/shared_widgets.dart';

class SettingsTab extends StatelessWidget {
  const SettingsTab({super.key});

  @override
  Widget build(BuildContext context) {
    final authCtrl = Get.find<AuthController>();
    final themeCtrl = Get.find<ThemeController>();
    final langCtrl = Get.find<LanguageProvider>();

    return Obx(() {
      final userName = authCtrl.fullName.value.isNotEmpty
          ? authCtrl.fullName.value
          : authCtrl.email.value;
      final mode = themeCtrl.mode.value;
      final platformDark = MediaQuery.of(context).platformBrightness == Brightness.dark;
      final isDark = (mode == ThemeMode.dark) || (mode == ThemeMode.system && platformDark);
      final cs = Theme.of(context).colorScheme;
      final tt = Theme.of(context).textTheme;

      final bool createDocLocked = authCtrl.role.value == UserRole.teacher;
      final bool showDocLocked = authCtrl.role.value == UserRole.inspector;
      final bool createArtLocked = authCtrl.role.value == UserRole.inspector;

      return Scaffold(
        backgroundColor: Colors.transparent,
        body: AnimatedGradientBackground(
          child: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header with Logo and User Info
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const BrandLogo(size: 48, padding: 8),
                        Row(
                          children: [
                            GlassPillEmoji(
                              emoji: '👤',
                              tooltip: userName,
                              bg: cs.surface.withOpacity(0.5),
                              border: visibleBorderColor(cs, isDark),
                              textColor: cs.onSurface,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              userName,
                              style: tt.bodyMedium?.copyWith(
                                color: cs.onSurface,
                                fontWeight: FontWeight.w600,
                              ),
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1,
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // Title
                    NeonTitle(
                      text: 'settings_title'.tr,
                      colors: [cs.primary, cs.secondary],
                      textAlign: Get.locale?.languageCode == 'ar' ? TextAlign.right : TextAlign.left,
                      style: tt.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w900,
                        fontSize: 28,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 8),

                    // Subtitle
                    Text(
                      'settings_subtitle'.tr,
                      style: tt.bodyLarge?.copyWith(
                        color: cs.onBackground.withOpacity(0.8),
                        fontSize: 16,
                        height: 1.4,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: Get.locale?.languageCode == 'ar' ? TextAlign.right : TextAlign.left,
                    ),
                    const SizedBox(height: 24),

                    // Settings Card
                    GlassCard(
                      tint: cs.primary.withOpacity(0.1),
                      child: Column(
                        children: [
                          // Language Selector
                          _buildSettingTile(
                            context: context,
                            icon: Icons.language,
                            title: 'language'.tr,
                            trailing: PopupMenuButton<Locale>(
                              tooltip: langCtrl.getCurrentLanguageName(),
                              onSelected: (locale) {
                                langCtrl.updateLocale(locale);
                                Get.forceAppUpdate();
                              },
                              itemBuilder: (_) => langCtrl.supportedLocales.map((locale) {
                                return PopupMenuItem<Locale>(
                                  value: locale,
                                  child: Text(
                                    '${langCtrl.getLanguageEmoji(locale)}  ${langCtrl.getLanguageName(locale)}',
                                    style: tt.bodyMedium?.copyWith(fontSize: 16),
                                    textDirection: Get.locale?.languageCode == 'ar' ? TextDirection.rtl : TextDirection.ltr,
                                  ),
                                );
                              }).toList(),
                              child: GlassPillEmoji(
                                emoji: langCtrl.getCurrentLanguageEmoji(),
                                bg: cs.surface.withOpacity(0.5),
                                border: visibleBorderColor(cs, isDark),
                                textColor: cs.onSurface,
                              ),
                            ),
                          ),

                          // Theme Toggle
                          _buildSettingTile(
                            context: context,
                            icon: Icons.brightness_6,
                            title: 'theme'.tr,
                            trailing: GestureDetector(
                              onTap: () => themeCtrl.toggle(),
                              child: GlassPillEmoji(
                                emoji: isDark ? '☀️' : '🌙',
                                tooltip: isDark ? 'switch_to_light'.tr : 'switch_to_dark'.tr,
                                bg: cs.surface.withOpacity(0.5),
                                border: visibleBorderColor(cs, isDark),
                                textColor: cs.onSurface,
                              ),
                            ),
                          ),

                          const Divider(height: 32, thickness: 1),

                          // Document Creation
                          _buildSettingTile(
                            context: context,
                            icon: Icons.add,
                            title: 'create_document'.tr,
                            isLocked: createDocLocked,
                            onTap: createDocLocked ? null : () => Get.to(() => const CreateDocumentScreen()),
                          ),

                          // Document Show
                          _buildSettingTile(
                            context: context,
                            icon: Icons.visibility,
                            title: 'show_document'.tr,
                            isLocked: showDocLocked,
                            onTap: showDocLocked ? null : () => Get.to(() => const ShowDocumentScreen()),
                          ),

                          // Article Creation
                          _buildSettingTile(
                            context: context,
                            icon: Icons.article_outlined,
                            title: 'create_article'.tr,
                            isLocked: createArtLocked,
                            onTap: createArtLocked ? null : () => Get.to(() => const CreateArticleScreen()),
                          ),

                       

                          // Chatbot
                          _buildSettingTile(
                            context: context,
                            icon: Icons.smart_toy,
                            title: 'chatbot'.tr,
                            onTap: () => Get.to(() => const ChatbotScreen()),
                          ),

                          const Divider(height: 32, thickness: 1),

                          // Logout
                          _buildSettingTile(
                            context: context,
                            icon: Icons.logout,
                            title: 'logout'.tr,
                            titleStyle: tt.bodyLarge?.copyWith(
                              color: Colors.red,
                              fontWeight: FontWeight.bold,
                            ),
                            onTap: () => authCtrl.logout(),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    });
  }

  Widget _buildSettingTile({
    required BuildContext context,
    required IconData icon,
    required String title,
    Widget? trailing,
    TextStyle? titleStyle,
    VoidCallback? onTap,
    bool isLocked = false,
  }) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final Color iconColor = isLocked ? cs.onSurface.withOpacity(0.5) : cs.primary;
    final Color textColor = isLocked ? cs.onSurface.withOpacity(0.5) : cs.onSurface;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 8),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: cs.surface.withOpacity(0.7),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: visibleBorderColor(cs, Get.isDarkMode),
            width: 1,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, color: iconColor, size: 28),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                title,
                style: titleStyle?.copyWith(color: titleStyle?.color ?? textColor) ??
                    tt.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                      color: textColor,
                    ),
                textAlign: Get.locale?.languageCode == 'ar' ? TextAlign.right : TextAlign.left,
              ),
            ),
            if (isLocked) Text('🔒', style: TextStyle(fontSize: 24, color: cs.error)),
            if (trailing != null) trailing,
          ],
        ),
      ),
    );
  }

  Color visibleBorderColor(ColorScheme cs, bool isDark) {
    return isDark ? cs.primary.withOpacity(0.3) : cs.primary.withOpacity(0.2);
  }
}