// direct_chat_screen.dart - Code complet mis à jour (DirectChatContent)
import 'dart:ui' show ImageFilter, Paint;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:inspego/controllers/auth_controller.dart';
import 'package:inspego/controllers/theme_controller.dart';
import 'package:inspego/provider/language_provider.dart';
import 'package:inspego/screens/home/tabs/chat/controller/chat_controller.dart';
import 'package:inspego/screens/home/tabs/chat/model/chat_models.dart';
import 'package:inspego/screens/home/tabs/chat/model/user_lite.dart';


class DirectChatContent extends StatefulWidget {
  final int threadId;
  final UserLite peer;

  const DirectChatContent({
    super.key,
    required this.threadId,
    required this.peer,
  });

  @override
  State<DirectChatContent> createState() => _DirectChatContentState();
}

class _DirectChatContentState extends State<DirectChatContent> {
  final ctrl = Get.find<ChatController>();
  final input = TextEditingController();
  final focus = FocusNode();
  final authCtrl = Get.find<AuthController>();
  final themeCtrl = Get.find<ThemeController>();
  final langCtrl = Get.find<LanguageProvider>();

  @override
  void initState() {
    super.initState();
    focus.addListener(() {
      if (focus.hasFocus) {
        ctrl.setTyping(true);
      } else {
        ctrl.setTyping(false);
      }
    });
  }

  @override
  void dispose() {
    ctrl.setTyping(false);
    input.dispose();
    focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final isDark = Get.isDarkMode;
    final isArabic = Get.locale?.languageCode == 'ar';

    return Column(
      children: [
        // Subtitle
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Text(
              'direct_chat_subtitle'.tr,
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

        // Messages
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Obx(() {
                final items = ctrl.messages;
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
                        curve: Interval(0.0, 1.0, curve: Curves.easeOut),
                      ),
                      child: _MessageBubble(msg: msg, isGroup: false),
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
                    textAlign: isArabic ? TextAlign.right : TextAlign.left),
              ],
            ),
          );
        }),

        // Input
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
        )
      ],
    );
  }
}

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
        child: Flexible(
          child: CustomPaint(
            painter: MessageBubblePainter(isMine: isMine),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * .78),
              decoration: BoxDecoration(
                color: isMine
                    ? cs.primary.withOpacity(.12)
                    : cs.surfaceVariant.withOpacity(.5),
                border: Border.all(
                  color: cs.outlineVariant.withOpacity(isMine ? 0.0 : .35),
                ),
                boxShadow: [
                  if (isMine)
                    BoxShadow(
                      blurRadius: 18,
                      offset: const Offset(0, 10),
                      color: cs.primary.withOpacity(.12),
                    ),
                ],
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
      ),
    );
  }
}

// CustomPainter pour la queue (tail) - Même que pour group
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
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Emoji picker coming soon! 😊')));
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