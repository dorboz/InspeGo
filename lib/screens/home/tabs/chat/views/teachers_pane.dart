// teachers_pane.dart - Code complet mis à jour (UI polish only)
import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // ← haptics
import 'package:get/get.dart';
import 'package:inspego/controllers/auth_controller.dart';
import 'package:inspego/controllers/theme_controller.dart';
import 'package:inspego/provider/language_provider.dart';
import 'package:inspego/screens/home/tabs/chat/controller/chat_controller.dart';
import 'package:inspego/screens/home/tabs/chat/model/user_lite.dart';
import 'package:inspego/widgets/animated_background.dart';
import 'package:inspego/widgets/brand_logo.dart';
import 'package:inspego/widgets/shared_widgets.dart';

import 'direct_chat_screen.dart';

class TeachersPane extends StatelessWidget {
  const TeachersPane({super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.find<ChatController>();
    final authCtrl = Get.find<AuthController>();
    final themeCtrl = Get.find<ThemeController>();
    final langCtrl = Get.find<LanguageProvider>();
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
                    text: 'teachers_title'.tr,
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
                    'teachers_subtitle'.tr,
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
                      onRefresh: ctrl.fetchTeachers,
                      color: cs.primary,
                      child: Obx(() {
                        // 🔁 Transition avancée List ↔ Chat
                        final chat = ctrl.currentChat.value;
                        Widget child;
                        Key key;

                        if (chat != null && chat.type == ChatType.direct) {
                          child = DirectChatContent(
                            threadId: chat.threadId,
                            peer: chat.peer!,
                          );
                          key = const ValueKey('direct-chat');
                        } else if (ctrl.loadingTeachers.value) {
                          child = const _ShimmerList();
                          key = const ValueKey('loading');
                        } else if (ctrl.errorTeachers.value != null) {
                          child = _ErrorView(
                            message: ctrl.errorTeachers.value!,
                            onRetry: ctrl.fetchTeachers,
                          );
                          key = const ValueKey('error');
                        } else {
                          final list = ctrl.teachers;
                          child = list.isEmpty
                              ? _EmptyView(text: 'no_teachers_linked'.tr)
                              : _TeachersList(list: list);
                          key = const ValueKey('list');
                        }

                        return AnimatedSwitcher(
                          duration: const Duration(milliseconds: 320),
                          switchInCurve: Curves.easeOutCubic,
                          switchOutCurve: Curves.easeInCubic,
                          transitionBuilder: (w, anim) {
                            final slide = Tween<Offset>(
                              begin: const Offset(0.05, 0.04),
                              end: Offset.zero,
                            ).animate(anim);
                            return FadeTransition(
                              opacity: anim,
                              child: SlideTransition(position: slide, child: w),
                            );
                          },
                          child: KeyedSubtree(key: key, child: child),
                        );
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

class _TeachersList extends StatelessWidget {
  final List<UserLite> list;
  const _TeachersList({required this.list});

  Future<void> _openWithEffects(
  BuildContext context,
  ChatController ctrl,
  UserLite peer,
) async {
  // 💥 haptic
  HapticFeedback.selectionClick();

  // ⏳ Afficher le dialog de chargement (NON-BLOQUANT)
  showGeneralDialog(
    context: context,
    barrierDismissible: false,
    barrierLabel: 'opening',
    barrierColor: Colors.black.withOpacity(0.15),
    pageBuilder: (_, __, ___) => const SizedBox.shrink(),
    transitionBuilder: (ctx, a1, a2, _) {
      return Opacity(
        opacity: a1.value,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 18),
              decoration: BoxDecoration(
                color: Theme.of(ctx).colorScheme.surface.withOpacity(.9),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: Theme.of(ctx).colorScheme.primary.withOpacity(.2),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Theme.of(ctx).colorScheme.primary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'opening_conversation'.tr,
                    style: Theme.of(ctx).textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    },
    transitionDuration: const Duration(milliseconds: 160),
  );

  try {
    // ⚙️ ouvre le thread (met à jour ctrl.currentChat)
    await ctrl.openDirectThread(peer);
  } catch (_) {
    if (context.mounted) {
      // Ferme le dialog si ouvert
      await Navigator.of(context, rootNavigator: true).maybePop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('cannot_open_conversation'.tr)),
      );
    }
    return;
  }

  // ✅ Ferme le dialog (succès) → Obx/AnimatedSwitcher switch vers DirectChatContent
  if (context.mounted) {
    await Navigator.of(context, rootNavigator: true).maybePop();
  }
}

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final ctrl = Get.find<ChatController>();
    final auth = Get.find<AuthController>();
    final isArabic = Get.locale?.languageCode == 'ar';

    UserLite? findById(List<UserLite> l, int? id) {
      if (id == null || id <= 0) return null;
      try { return l.firstWhere((u) => u.id == id); } catch (_) { return null; }
    }
    UserLite? findByName(List<UserLite> l, String? name) {
      if (name == null || name.trim().isEmpty) return null;
      final n = name.trim();
      try { return l.firstWhere((u) => u.name.trim() == n); } catch (_) { return null; }
    }

    return Obx(() {
      final bool isTeacher = auth.role.value == UserRole.teacher;

      final String inspectorName = auth.chosenInspector.value;

      final int inspectorId =
          (ctrl.groupHeader?.inspectorId ?? ctrl.effectiveInspectorId);

      final bool showInspectorBanner = isTeacher && inspectorName.isNotEmpty;

      UserLite? inspectorUser;
      inspectorUser ??= findById(ctrl.groupTeachers, inspectorId);
      inspectorUser ??= findById(list, inspectorId);
      inspectorUser ??= findByName(list, inspectorName);

      if (inspectorUser == null && inspectorId > 0) {
        inspectorUser = UserLite(
          id: inspectorId,
          name: inspectorName.isNotEmpty ? inspectorName : 'inspector'.tr,
          email: '',
          institutionId: ctrl.myInstitutionId,
          avatarUrl: null,
          inspectorId: null,
          online: false,
        );
      }

      Future<void> openInspectorChat() async {
        if (inspectorUser == null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('inspector_not_found'.tr)),
          );
          return;
        }
        await _openWithEffects(context, ctrl, inspectorUser!);
      }

      return ListView(
        padding: const EdgeInsets.fromLTRB(0, 0, 0, 24),
        children: [
          if (showInspectorBanner)
            Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: openInspectorChat,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  margin: const EdgeInsets.only(bottom: 10),
                  decoration: BoxDecoration(
                    color: cs.surface.withOpacity(.6),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: cs.outlineVariant.withOpacity(.35)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.verified_user_rounded, size: 18, color: cs.secondary),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${'inspector'.tr} $inspectorName',
                          style: tt.labelLarge?.copyWith(fontWeight: FontWeight.w700),
                          textAlign: isArabic ? TextAlign.right : TextAlign.left,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(Icons.chevron_right_rounded, size: 18, color: cs.onSurfaceVariant),
                    ],
                  ),
                ),
              ),
            ),

          NeonTitle(
            text: 'connected_teachers'.tr,
            colors: [cs.primary, cs.secondary],
            textAlign: isArabic ? TextAlign.right : TextAlign.left,
            style: tt.titleLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),

          SizedBox(
            height: 130,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount: list.length,
              separatorBuilder: (_, __) => const SizedBox(width: 14),
              itemBuilder: (_, i) => _TeacherCard(
                item: list[i],
                onOpen: () => _openWithEffects(context, ctrl, list[i]),
              ),
            ),
          ),

          const SizedBox(height: 18),
          NeonTitle(
            text: 'all_teachers'.tr,
            colors: [cs.primary, cs.secondary],
            textAlign: isArabic ? TextAlign.right : TextAlign.left,
            style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),

          ...list.map((t) => _TeacherTile(
                item: t,
                onTap: () => _openWithEffects(context, ctrl, t),
              )),
        ],
      );
    });
  }
}

class _TeacherCard extends StatelessWidget {
  final UserLite item;
  final VoidCallback onOpen;
  const _TeacherCard({required this.item, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return SizedBox(
      width: 210,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onOpen,
          borderRadius: BorderRadius.circular(18),
          splashFactory: InkRipple.splashFactory,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
              child: Container(
                decoration: BoxDecoration(
                  color: cs.surface.withOpacity(.5),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: cs.outlineVariant.withOpacity(.35)),
                  boxShadow: [
                    BoxShadow(
                      blurRadius: 18,
                      offset: const Offset(0, 12),
                      color: cs.primary.withOpacity(.08),
                    )
                  ],
                ),
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Stack(
                      children: [
                        Hero(
                          tag: 'peer-${item.id}',
                          child: CircleAvatar(
                            radius: 26,
                            backgroundImage: (item.avatarUrl != null)
                                ? NetworkImage(item.avatarUrl!)
                                : null,
                            child: (item.avatarUrl == null)
                                ? Text(item.name.isEmpty ? '?' : item.name[0].toUpperCase())
                                : null,
                          ),
                        ),
                        if (item.online)
                          Positioned(
                            bottom: 0,
                            right: 0,
                            child: Container(
                              width: 12,
                              height: 12,
                              decoration: BoxDecoration(
                                color: Colors.greenAccent,
                                shape: BoxShape.circle,
                                border: Border.all(color: cs.surface, width: 2),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DefaultTextStyle(
                        style: tt.bodyMedium!,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(item.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: tt.bodyLarge?.copyWith(fontWeight: FontWeight.w700)),
                            const SizedBox(height: 4),
                            Text(item.email,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
                            const Spacer(),
                            Row(
                              children: [
                                Icon(Icons.circle,
                                    size: 10,
                                    color: item.online ? Colors.greenAccent : cs.outline),
                                const SizedBox(width: 6),
                                Text(item.online ? 'online'.tr : 'offline'.tr,
                                    style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
                              ],
                            )
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TeacherTile extends StatelessWidget {
  final UserLite item;
  final VoidCallback onTap;
  const _TeacherTile({required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: ListTile(
        leading: Stack(
          children: [
            Hero(
              tag: 'peer-${item.id}',
              child: CircleAvatar(
                radius: 22,
                backgroundImage: (item.avatarUrl != null) ? NetworkImage(item.avatarUrl!) : null,
                child: (item.avatarUrl == null)
                    ? Text(item.name.isEmpty ? '?' : item.name[0].toUpperCase())
                    : null,
              ),
            ),
            if (item.online)
              Positioned(
                bottom: 0,
                right: 0,
                child: Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: Colors.greenAccent,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 1.5),
                  ),
                ),
              ),
          ],
        ),
        title: Text(item.name, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text(item.email, maxLines: 1, overflow: TextOverflow.ellipsis),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap, // ripple + loading + transition gérés plus haut
      ),
    );
  }
}

class _EmptyView extends StatelessWidget {
  final String text;
  const _EmptyView({required this.text});
  @override
  Widget build(BuildContext context) => ListView(
        children: [
          const SizedBox(height: 120),
          Icon(Icons.school_outlined, size: 64, color: Theme.of(context).colorScheme.onSurfaceVariant),
          const SizedBox(height: 16),
          Center(child: Text(text, style: Theme.of(context).textTheme.titleMedium)),
        ],
      );
}

class _ErrorView extends StatelessWidget {
  final String message;
  final Future<void> Function() onRetry;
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
        Center(child: ElevatedButton(
          onPressed: () async { await onRetry(); },
          style: ElevatedButton.styleFrom(backgroundColor: cs.primary),
          child: Text('retry'.tr, style: tt.bodyMedium?.copyWith(color: cs.onPrimary)),
        )),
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
