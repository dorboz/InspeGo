import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:inspego/controllers/auth_controller.dart';
import 'package:inspego/controllers/theme_controller.dart';
import 'package:inspego/provider/language_provider.dart';
import 'package:inspego/screens/home/tabs/chat/controller/chat_controller.dart';
import 'package:inspego/widgets/animated_background.dart';
import 'package:inspego/widgets/brand_logo.dart';
import 'package:inspego/widgets/shared_widgets.dart';

import 'group_chat_screen.dart'; // For GroupChatContent

class GroupsPane extends StatefulWidget {
  const GroupsPane({super.key});

  @override
  State<GroupsPane> createState() => _GroupsPaneState();
}

class _GroupsPaneState extends State<GroupsPane> {
  final authCtrl = Get.find<AuthController>();
  final themeCtrl = Get.find<ThemeController>();
  final langCtrl = Get.find<LanguageProvider>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final ctrl = Get.find<ChatController>();
      await ctrl.fetchGroupContext();
      try {
        await ctrl.openGroupThread();
      } catch (e) {
        if (mounted) {
          ctrl.errorGroups.value = e.toString();
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.find<ChatController>();
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final isDark = Get.isDarkMode;
    final isArabic = Get.locale?.languageCode == 'ar';

    final userName = authCtrl.fullName.value.isNotEmpty
        ? authCtrl.fullName.value
        : authCtrl.email.value;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AnimatedGradientBackground(
        child: SafeArea(
          child: Padding(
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
                    text: 'groups_title'.tr,
                    colors: [cs.primary, cs.secondary],
                    textAlign: isArabic ? TextAlign.right : TextAlign.left,
                    style: tt.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w900,
                      fontSize: 28,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Subtitle
                  Text(
                    'groups_subtitle'.tr,
                    style: tt.bodyLarge?.copyWith(
                      color: cs.onBackground.withOpacity(0.8),
                      fontSize: 16,
                      height: 1.4,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: isArabic ? TextAlign.right : TextAlign.left,
                  ),
                  const SizedBox(height: 24),

                  Expanded(
                    child: RefreshIndicator(
                      onRefresh: () async {
                        final ctrl = Get.find<ChatController>();
                        await ctrl.fetchGroupContext();
                        try {
                          await ctrl.openGroupThread();
                        } catch (e) {
                          ctrl.errorGroups.value = e.toString();
                        }
                      },
                      child: Obx(() {
                        if (ctrl.loadingGroups.value) return const _ShimmerList();
                        if (ctrl.errorGroups.value != null) {
                          return _ErrorView(
                            message: ctrl.errorGroups.value!,
                            onRetry: () async {
                              await ctrl.fetchGroupContext();
                              try {
                                await ctrl.openGroupThread();
                              } catch (e) {
                                ctrl.errorGroups.value = e.toString();
                              }
                            },
                          );
                        }

                        // Toujours afficher GroupChatContent (pas d'_EmptyView)
                        final title = (ctrl.groupHeader == null)
                            ? 'group_chat'.tr
                            : '${'group'.tr} — ${'institution'.tr} ${ctrl.groupHeader!.institutionId}';

                        final threadId = ctrl.currentChat.value?.threadId ?? 0;
                        return GroupChatContent(threadId: threadId, title: title);
                      }),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------- petits widgets privés à ce fichier ----------------
class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorView({required this.message, required this.onRetry});
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return ListView(
      children: [
        const SizedBox(height: 120),
        Icon(Icons.wifi_off_rounded, size: 42, color: cs.error),
        const SizedBox(height: 12),
        Center(child: Text(message, textAlign: TextAlign.center)),
        const SizedBox(height: 12),
        Center(
          child: ElevatedButton(
            onPressed: onRetry,
            style: ElevatedButton.styleFrom(backgroundColor: cs.primary),
            child: Text('retry'.tr, style: tt.bodyMedium?.copyWith(color: cs.onPrimary)),
          ),
        ),
      ],
    );
  }
}

class _ShimmerList extends StatelessWidget {
  const _ShimmerList();
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: 6,
      itemBuilder: (_, __) => Container(
        height: 64,
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: cs.surfaceVariant.withOpacity(.4),
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    );
  }
}

Color visibleBorderColor(ColorScheme cs, bool isDark) {
  return isDark ? cs.primary.withOpacity(0.3) : cs.primary.withOpacity(0.2);
}
