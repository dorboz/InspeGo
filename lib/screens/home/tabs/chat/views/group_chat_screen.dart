import 'dart:async';
import 'dart:ui' show ImageFilter, Paint;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:inspego/controllers/auth_controller.dart';
import 'package:inspego/controllers/theme_controller.dart';
import 'package:inspego/provider/language_provider.dart';
import 'package:inspego/screens/home/tabs/chat/controller/chat_controller.dart';
import 'package:inspego/screens/home/tabs/chat/model/chat_models.dart';

class GroupChatContent extends StatefulWidget {
  final int threadId;
  final String title;

  const GroupChatContent({super.key, required this.threadId, required this.title});

  @override
  State<GroupChatContent> createState() => _GroupChatContentState();
}

class _GroupChatContentState extends State<GroupChatContent> {
  final ctrl = Get.find<ChatController>();
  final input = TextEditingController();
  final focus = FocusNode();
  final authCtrl = Get.find<AuthController>();
  final themeCtrl = Get.find<ThemeController>();
  final langCtrl = Get.find<LanguageProvider>();

  // ⏳ UI only
  bool _bootLoading = true;          // spinner initial court
  bool _initialResolved = false;     // on n’affiche l’état vide qu’après résolution initiale
  late Worker _messagesWorker;

  @override
  void initState() {
    super.initState();
    focus.addListener(() {
      ctrl.setTyping(focus.hasFocus);
    });

    // loading court au démarrage
    Future.delayed(const Duration(milliseconds: 400), () async {
      if (!mounted) return;
      setState(() => _bootLoading = false);

      // après la fin du boot, on attend un court délai pour laisser arriver les messages
      Future.delayed(const Duration(milliseconds: 1200), () {
        if (!mounted) return;
        if (!_initialResolved) {
          // si rien n’est arrivé, on autorise l’état vide
          setState(() => _initialResolved = true);
        }
      });
    });

    // si des messages arrivent, on considère la phase initiale résolue
    _messagesWorker = ever<List>(ctrl.messages, (list) {
      if (!mounted) return;
      if (list.isNotEmpty && !_initialResolved) {
        setState(() => _initialResolved = true);
      }
    });
  }

  @override
  void dispose() {
    ctrl.setTyping(false);
    input.dispose();
    focus.dispose();
    _messagesWorker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final isArabic = Get.locale?.languageCode == 'ar';

    return Column(
      children: [
        // Subtitle
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Text(
              'group_chat_subtitle'.tr,
              style: tt.bodyLarge?.copyWith(
                color: cs.onBackground.withOpacity(0.8),
                fontSize: 16,
                height: 1.4,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: isArabic ? TextAlign.right : TextAlign.left,
            ),
          ),
        ),
        const SizedBox(height: 24),

        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: _bootLoading
                  ? const _BootLoading() // spinner court au démarrage
                  : Obx(() {
                      final items = ctrl.messages; // Rx lu ici

                      // tant que la phase initiale n'est pas résolue et que c'est vide → petit loading secondaire
                      if (!_initialResolved && items.isEmpty) {
                        return const _SecondaryLoading();
                      }

                      // état vide pro UNIQUEMENT quand la phase initiale est résolue ET que c'est encore vide
                      if (_initialResolved && items.isEmpty) {
                        return const _EmptyConversationView();
                      }

                      // sinon, messages
                      return ListView.builder(
                        reverse: true,
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                        itemCount: items.length,
                        itemBuilder: (_, i) {
                          final msg = items[items.length - 1 - i];
                          return FadeTransition(
                            opacity: CurvedAnimation(
                              parent: ModalRoute.of(context)!.animation!,
                              curve: const Interval(0.0, 1.0, curve: Curves.easeOut),
                            ),
                            child: _MessageBubble(msg: msg, isGroup: true),
                          );
                        },
                      );
                    }),
            ),
          ),
        ),

        // Typing indicator
        Obx(() {
          if (ctrl.typingUserIds.isEmpty) return const SizedBox.shrink();
          return AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            padding: const EdgeInsets.only(left: 18, right: 18, bottom: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2, color: cs.secondary),
                ),
                const SizedBox(width: 6),
                Text('typing_indicator'.tr,
                    style: TextStyle(color: cs.onSurfaceVariant, fontStyle: FontStyle.italic),
                    textAlign: Get.locale?.languageCode == 'ar' ? TextAlign.right : TextAlign.left),
              ],
            ),
          );
        }),

        // Composer (inchangé)
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: _Composer(
              controller: input,
              focusNode: focus,
              threadId: widget.threadId,
              onSend: () async {
                final text = input.text.trim();
                if (text.isEmpty) return;
                input.clear();
                await ctrl.send(text);
              },
            ),
          ),
        ),
      ],
    );
  }
}

// ───────── Loadings & Empty State

class _BootLoading extends StatelessWidget {
  const _BootLoading();
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(width: 28, height: 28,
            child: CircularProgressIndicator(strokeWidth: 2.6, color: cs.primary),
          ),
          const SizedBox(height: 12),
          Text('loading_conversation'.tr,
              style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant)),
        ],
      ),
    );
  }
}

class _SecondaryLoading extends StatelessWidget {
  const _SecondaryLoading();
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Center(
      child: SizedBox(
        width: 22,
        height: 22,
        child: CircularProgressIndicator(strokeWidth: 2, color: cs.primary),
      ),
    );
  }
}

// État vide pro (affiché seulement quand _initialResolved == true et liste vide)
class _EmptyConversationView extends StatelessWidget {
  const _EmptyConversationView();

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final isArabic = Get.locale?.languageCode == 'ar';

    return Column(
      children: [
        const SizedBox(height: 48),
        Expanded(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.chat_bubble_outline_rounded,
                    size: 56, color: cs.onSurfaceVariant.withOpacity(.8)),
                const SizedBox(height: 12),
                Text(
                  'no_messages_yet'.tr,
                  style: tt.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: cs.onSurface,
                  ),
                  textAlign: isArabic ? TextAlign.right : TextAlign.center,
                ),
                const SizedBox(height: 6),
                Text(
                  'start_the_conversation'.tr,
                  style: tt.bodyMedium?.copyWith(
                    color: cs.onSurfaceVariant,
                    height: 1.35,
                  ),
                  textAlign: isArabic ? TextAlign.right : TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// ───────── Bubbles (inchangé fonctionnellement)
class _MessageBubble extends StatelessWidget {
  final Message msg;
  final bool isGroup;
  const _MessageBubble({required this.msg, required this.isGroup});

  String _formatTime(DateTime dt) {
    final hour = dt.hour.toString().padLeft(2, '0');
    final minute = dt.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isMine = msg.mine;
    final isArabic = Get.locale?.languageCode == 'ar';

    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (!isMine) ...[
              const SizedBox(width: 40),
              if (isGroup)
                CircleAvatar(
                  radius: 16,
                  backgroundColor: cs.primary.withOpacity(0.2),
                  child: Icon(Icons.person, size: 16, color: cs.primary),
                ),
              const SizedBox(width: 8),
            ],
            Flexible(
              child: CustomPaint(
                painter: MessageBubblePainter(isMine: isMine),
                child: Container(
                  margin: EdgeInsets.only(left: isMine ? 0 : 0, right: isMine ? 0 : 0),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * .78),
                  decoration: BoxDecoration(
                    color: isMine ? cs.primary.withOpacity(.12) : cs.surfaceVariant.withOpacity(.5),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: cs.outlineVariant.withOpacity(isMine ? 0.0 : .35)),
                  ),
                  child: Column(
                    crossAxisAlignment: isMine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        msg.body,
                        style: TextStyle(
                          fontWeight: FontWeight.w500,
                          color: isMine ? cs.primary : cs.onSurface,
                        ),
                        textAlign: isArabic ? TextAlign.right : TextAlign.left,
                        textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _formatTime(msg.createdAt),
                        style: TextStyle(
                          fontSize: 11,
                          color: cs.onSurface.withOpacity(0.6),
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (isMine) ...[
              const SizedBox(width: 8),
              if (isGroup)
                CircleAvatar(
                  radius: 16,
                  backgroundColor: cs.primary.withOpacity(0.2),
                  child: Icon(Icons.person, size: 16, color: cs.primary),
                ),
              const SizedBox(width: 40),
            ],
          ],
        ),
      ),
    );
  }
}

class MessageBubblePainter extends CustomPainter {
  final bool isMine;
  MessageBubblePainter({required this.isMine});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = isMine ? Colors.blue.withOpacity(0.12) : Colors.grey.withOpacity(0.5)
      ..style = PaintingStyle.fill;

    final path = Path();
    if (isMine) {
      path.moveTo(0, size.height - 10);
      path.lineTo(0, 10);
      path.lineTo(10, 10);
      path.close();
    } else {
      path.moveTo(size.width, size.height - 10);
      path.lineTo(size.width, 10);
      path.lineTo(size.width - 10, 10);
      path.close();
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// Composer (repris tel quel)
class _Composer extends StatefulWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final int threadId;
  final Future<void> Function() onSend;

  const _Composer({
    required this.controller,
    required this.focusNode,
    required this.threadId,
    required this.onSend,
  });

  @override
  State<_Composer> createState() => _ComposerState();
}

class _ComposerState extends State<_Composer> {
  bool _sending = false;
  final isArabic = Get.locale?.languageCode == 'ar';

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final isDark = Get.isDarkMode;

    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          decoration: BoxDecoration(
            color: cs.surface.withOpacity(.8),
            border: Border.all(color: visibleBorderColor(cs, isDark)),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Row(
            children: [
              IconButton(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Emoji picker coming soon! 😊')),
                  );
                },
                icon: const Icon(Icons.emoji_emotions_outlined),
                color: cs.primary,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: TextField(
                  controller: widget.controller,
                  focusNode: widget.focusNode,
                  minLines: 1,
                  maxLines: 4,
                  onChanged: (_) => Get.find<ChatController>().setTyping(true),
                  decoration: InputDecoration(
                    hintText: 'type_message'.tr,
                    hintStyle: tt.bodyMedium?.copyWith(
                      color: cs.onSurface.withOpacity(0.6),
                    ),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                  style: tt.bodyMedium?.copyWith(color: cs.onSurface),
                  textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
                ),
              ),
              const SizedBox(width: 4),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: _sending
                    ? Padding(
                        padding: const EdgeInsets.all(10),
                        key: const ValueKey('loading'),
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: cs.primary),
                        ),
                      )
                    : IconButton(
                        key: const ValueKey('send'),
                        onPressed: () async {
                          if (_sending) return;
                          setState(() => _sending = true);
                          widget.focusNode.unfocus();
                          try {
                            await widget.onSend();
                          } finally {
                            if (mounted) setState(() => _sending = false);
                          }
                        },
                        icon: const Icon(Icons.send_rounded),
                        color: cs.primary,
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Color visibleBorderColor(ColorScheme cs, bool isDark) {
  return isDark ? cs.primary.withOpacity(0.3) : cs.primary.withOpacity(0.2);
}
